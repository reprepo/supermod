"""Rakentaa modin: rakennus/supermod.sfc (ROM), supermod.bps (patch) ja supermod.sym (modin nimet).

Alkuperäistä ROMia ei muuteta: asar ajetaan sen kopioon.
"""
import hashlib
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PAAKOPIO = Path(os.environ.get("SUPERMOD_PAAKOPIO", "/home/reino/dev/supermod"))
ALKUP_ROM = PAAKOPIO / "ROM/Super Metroid (Japan, USA) (En,Ja).sfc"
ALKUP_SHA1 = "da957f0d63d14cb441d215462904c4fa8519c613"
DISASSEMBLY = PAAKOPIO / "tools/src/sm_disassembly"
ASAR = DISASSEMBLY / "tools/asar-standalone"  # 1.81; tools/bin/asar on 1.91 eikä käy
FLIPS = PAAKOPIO / "tools/bin/flips"

RAKENNUS = REPO / "rakennus"
GENEROITU = RAKENNUS / "generoitu"  # asarin include-polku
ROM = RAKENNUS / "supermod.sfc"
BPS = RAKENNUS / "supermod.bps"
SYM = RAKENNUS / "supermod.sym"
ALKUP_SYM = RAKENNUS / "alkup.sym"
ALKUP_ASM = GENEROITU / "alkup.asm"


class RakennusVirhe(Exception):
    pass


def sha1(polku):
    return hashlib.sha1(Path(polku).read_bytes()).hexdigest()


def aja(*komento):
    tulos = subprocess.run([str(k) for k in komento], capture_output=True, text=True)
    tuloste = (tulos.stdout + tulos.stderr).strip()
    if tulos.returncode:
        raise RakennusVirhe(f"{Path(str(komento[0])).name} epäonnistui:\n{tuloste}")
    return tuloste


def lue_symbolit(polku):
    """Lukee asarin wla-symbolitiedoston: nimi -> 24-bittinen osoite."""
    symbolit = {}
    for rivi in Path(polku).read_text(encoding="utf-8").splitlines():
        osuma = re.fullmatch(r"([0-9A-Fa-f]{2}):([0-9A-Fa-f]{4}) ([A-Za-z_][\w.]*)", rivi)
        if osuma:
            symbolit[osuma[3]] = int(osuma[1] + osuma[2], 16)
    return symbolit


def tee_alkuperaiset_nimet():
    """Kokoaa disassemblyn kerran ja tekee sen nimistä asar-tiedoston."""
    if ALKUP_ASM.exists() and ALKUP_SYM.exists():
        return
    valiaikainen = RAKENNUS / "alkup.sfc"
    valiaikainen.write_bytes(b"\xff" * 0x300000)
    try:
        aja(ASAR, "--no-title-check", "--symbols=wla", f"--symbols-path={ALKUP_SYM}",
            DISASSEMBLY / "src/main.asm", valiaikainen)
        if sha1(valiaikainen) != ALKUP_SHA1:
            raise RakennusVirhe("Disassembly ei tuota alkuperäistä ROMia, joten sen nimiin ei voi luottaa.")
    except RakennusVirhe:
        ALKUP_SYM.unlink(missing_ok=True)
        raise
    finally:
        valiaikainen.unlink(missing_ok=True)
    rivit = [f"{nimi.replace('.', '_')} = ${osoite:06X}" for nimi, osoite in lue_symbolit(ALKUP_SYM).items()]
    # Valmis nimi vasta lopuksi: keskeytyneestä kirjoituksesta jäänyt vajaa tiedosto rikkoisi kaikki seuraavat rakennukset.
    kesken = ALKUP_ASM.with_suffix(".kesken")
    kesken.write_text("\n".join(rivit) + "\n", encoding="utf-8")
    kesken.replace(ALKUP_ASM)


def tarkista_lohkot(teksti):
    """src/muisti.asm jakaa vapaan ROM-tilan. Osat tarkistavat vain oman loppunsa, joten päällekkäisyys huomataan täällä."""
    rajat = {}
    for nimi, raja, osoite in re.findall(r"^!(ROM_\w+)_(Alku|Loppu)\s*=\s*\$([0-9A-Fa-f]{6})", teksti, re.M):
        rajat.setdefault(nimi, {})[raja] = int(osoite, 16)
    puuttuu = [nimi for nimi, r in rajat.items() if len(r) != 2 or r["Alku"] > r["Loppu"]]
    if puuttuu:
        raise RakennusVirhe(f"src/muisti.asm: ROM-lohkon alku tai loppu puuttuu tai ne ovat väärin päin: {', '.join(puuttuu)}")
    lohkot = sorted((r["Alku"], r["Loppu"], nimi) for nimi, r in rajat.items())
    for (_, loppu, eka), (alku, _, toka) in zip(lohkot, lohkot[1:]):
        if alku <= loppu:
            raise RakennusVirhe(f"src/muisti.asm: ROM-lohkot {eka} ja {toka} menevät päällekkäin kohdassa ${alku:06X}")


def rakenna():
    for vanha in (ROM, BPS, SYM):       # ennen tarkistuksia: epäonnistunut rakennus ei saa jättää vanhaa tulosta
        vanha.unlink(missing_ok=True)
    for tarvittava in (ALKUP_ROM, ASAR, DISASSEMBLY / "src/main.asm", FLIPS):
        if not tarvittava.is_file():
            raise RakennusVirhe(f"Tiedosto puuttuu: {tarvittava}")
    if sha1(ALKUP_ROM) != ALKUP_SHA1:
        raise RakennusVirhe(f"Väärä alkuperäinen ROM: {ALKUP_ROM}")
    tarkista_lohkot((REPO / "src/muisti.asm").read_text(encoding="utf-8"))
    GENEROITU.mkdir(parents=True, exist_ok=True)
    tee_alkuperaiset_nimet()

    aja(sys.executable, REPO / "tyokalut/huoneet.py", "--rom", ALKUP_ROM, "--ulos", GENEROITU)
    aja(sys.executable, REPO / "tyokalut/tg.py", "--ulos", GENEROITU)
    aja(sys.executable, REPO / "tyokalut/luuranko.py", "--rom", ALKUP_ROM, "--sym", ALKUP_SYM, "--ulos", GENEROITU)

    # Keskeneräinen ROM ei saa jäädä valmiin nimelle, jos jokin vaihe epäonnistuu.
    tyo = RAKENNUS / "kesken.sfc"
    shutil.copyfile(ALKUP_ROM, tyo)
    tyo.chmod(0o644)
    tuloste = aja(ASAR, "--symbols=wla", f"--symbols-path={SYM}", f"-I{GENEROITU}", f"-I{REPO / 'src'}",
                  REPO / "src/paa.asm", tyo)

    tyo_bps = RAKENNUS / "kesken.bps"
    aja(FLIPS, "--create", "--bps", ALKUP_ROM, tyo, tyo_bps)
    tarkistus = RAKENNUS / "tarkistus.sfc"
    aja(FLIPS, "--apply", tyo_bps, ALKUP_ROM, tarkistus)
    sama = sha1(tarkistus) == sha1(tyo)
    tarkistus.unlink()
    if not sama:
        raise RakennusVirhe("BPS-patch ei tuota samaa ROMia kuin rakennus.")
    tyo_bps.replace(BPS)
    tyo.replace(ROM)
    return tuloste


if __name__ == "__main__":
    try:
        tuloste = rakenna()
    except RakennusVirhe as virhe:
        sys.exit(str(virhe))
    if tuloste:
        print(tuloste)
    print(f"ROM:   {ROM}  (sha1 {sha1(ROM)})\nPatch: {BPS}  ({BPS.stat().st_size} tavua, tarkistettu)")
