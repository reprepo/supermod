"""Etsii kävelyreitin maaliovelta huoneen alkuun: paluureitti.py [huone ...], esim. walljump_4. Ilman nimiä kaikki huoneet.

Liikkeet alkavat aina maasta, eikä niissä ole seinähyppyä, pommeja tai vauhtia: reitti on siis kuljettavissa ilman tekniikoita.
Tulos on tiedostossa testit/paluureitit.json, ja test_tg_ovet ajaa sen uudestaan. Hae reitti uudestaan, kun huone muuttuu.
"""
import heapq
import json
import os
import re
import subprocess
import sys
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import ajuri
import tgapu                    # lisää tyokalut-kansion polkuun
import tg

REITIT = Path(__file__).with_name("paluureitit.json")
ENINTAAN = 2500                 # kokeiltuja paikkoja
MAAHAN = -1                     # nappi on pohjassa, kunnes Samus on maassa
LAHELLA = 40                    # pikseliä aloituspaikasta
PALLONA = 4, 8, 0x11, 0x12, 0x13

# Liike on lista (ruutuja, napit). Sen jälkeen odotetaan, että Samus on maassa.
LIIKKEET = {
    "V": [(40, "vasen")], "v": [(8, "vasen")], "O": [(40, "oikea")], "o": [(8, "oikea")], "vv": [(3, "vasen")],
    "Hv": [(30, "vasen a"), (20, "vasen")], "hv": [(8, "vasen a"), (12, "vasen")],
    "Ho": [(30, "oikea a"), (20, "oikea")], "ho": [(8, "oikea a"), (12, "oikea")],
    "Yv": [(24, "a"), (30, "vasen a")], "Yo": [(24, "a"), (30, "oikea a")],
    "Lv": [(30, "vasen a"), (MAAHAN, "vasen")], "lv": [(14, "vasen a"), (MAAHAN, "vasen")],
    "Jv": [(30, "vasen a b"), (MAAHAN, "vasen b")], "jv": [(14, "vasen a b"), (MAAHAN, "vasen b")],
    "P": [(4, "alas"), (12, ""), (4, "alas"), (14, "")], "N": [(4, "ylos"), (14, ""), (4, "ylos"), (12, "")],
    "x": [(4, "x"), (40, "")],
}
PORTTILIIKKEET = {"S": [(4, "select"), (10, "")], "d": [(14, "a"), (4, "a x"), (90, "")],
                  "U": [(10, "ylos"), (4, "ylos x"), (90, "")], "kU": [(14, "oikea"), (8, ""), (10, "ylos"), (4, "ylos x"), (90, "")]}


def numero(nimi):
    tekniikka, taso = nimi.split("_")
    return tg.TEKNIIKAT.index(tekniikka) * tg.TASOJA + int(taso) - 1


def maaliovelle(peli, huone):
    """Samaan tilaan kuin seuraavan tason ovesta tai maaliin päästyä."""
    peli.kirjoita("TG_Kohde", huone | tg.MAALIOVELLE)
    peli.kirjoita("TG_Siirto", 1)
    tgapu.odota_huone(peli)
    peli.aja(60)                # esteet ehtivät aueta


def liiku(peli, liike):
    """Palauttaa False, jos Samus kuoli, sai osuman, teki seinähypyn tai ei pysähtynyt."""
    energia = peli.lue("Energy")
    askeleet = (LIIKKEET | PORTTILIIKKEET)[liike]
    if askeleet[-1][0] == MAAHAN:
        askeleet = askeleet[:-1] + [(1, askeleet[-1][1])] * 150
    else:
        askeleet = askeleet + [(1, "")] * 150
    for k, (ruutuja, napit) in enumerate(askeleet):
        if ruutuja == 1 and k and peli.lue("SamusYDirection") == 0:
            break
        for _ in range(ruutuja):
            peli.aja(1, *napit.split())
            if peli.lue("Energy") < energia or peli.lue("TG_Siirto") or peli.lue("MovementType") & 0xFF == 0x14:
                return False
    else:
        return False
    peli.aja(6)
    return peli.lue("SamusYDirection") == 0


class Matka:
    def __init__(self, peli, nimi):
        self.peli = peli
        x, y = tg.Taso(tg.KARTAT / f"{nimi}.txt").alku
        self.x, self.y = x * 16 + 8, y * 16

    def paikka(self):
        return self.peli.lue("SamusXPosition"), self.peli.lue("SamusYPosition"), self.pallona()

    def pallona(self):
        return self.peli.lue("MovementType") & 0xFF in PALLONA

    def perilla(self):
        x, y, pallona = self.paikka()
        return not pallona and abs(x - self.x) <= LAHELLA and abs(y + tg.LATTIASTA - self.y) <= 4

    def etaisyys(self):
        x, y, _ = self.paikka()
        return abs(x - self.x) + abs(y - self.y)


def hae(nimi):
    peli = tgapu.lista()
    tgapu.huoneeseen(peli, numero(nimi))
    maaliovelle(peli, numero(nimi))
    matka = Matka(peli, nimi)
    if matka.perilla():
        return ""
    jono, nahty, k, lahin = [(matka.etaisyys(), 0, 0, "", zlib.compress(peli.tallenna(), 1))], set(), 0, (9999, None)
    liikkeet = LIIKKEET | (PORTTILIIKKEET if nimi.startswith("gateglitch") else {})
    while jono and k < ENINTAAN:
        _, _, kulunut, reitti, tila = heapq.heappop(jono)
        tila = zlib.decompress(tila)
        for liike in liikkeet:
            peli.lataa(tila)
            if (liike == "P") == matka.pallona() and liike in "PN" or len(re.findall("[xUd]", reitti)) > 2 and liike in ("x", "U", "d", "kU"):
                continue
            alku = peli.ruutu
            if not liiku(peli, liike):
                continue
            uusi = f"{reitti} {liike}".strip()
            if matka.perilla():
                return uusi
            x, y, pallona = matka.paikka()
            avain = x // 8, y // 8, pallona, len(re.findall("[xUd]", uusi)), peli.lue("SelectedHUDItem"), \
                peli.lue_tavut("PLM_PreInstructions", 80) if nimi.startswith("gateglitch") else None        # portit auki vai kiinni
            if avain in nahty:
                continue
            nahty.add(avain)
            k += 1
            lahin = min(lahin, (matka.etaisyys(), (x, y)))
            heapq.heappush(jono, (matka.etaisyys() + (kulunut + peli.ruutu - alku) // 4, k, kulunut + peli.ruutu - alku, uusi,
                                  zlib.compress(peli.tallenna(), 1)))
    raise SystemExit(f"{nimi}: reittiä ei löytynyt, {k} paikkaa, lähin {lahin}, alku {matka.x}, {matka.y - tg.LATTIASTA}")


def main():
    if sys.argv[1:2] == ["--yksi"]:
        print(hae(sys.argv[2]))
        return
    nimet = sys.argv[1:] or [f"{t}_{n}" for t in tg.TEKNIIKAT if t not in tg.LOPUT for n in range(1, tg.TASOJA + 1) if (tg.KARTAT / f"{t}_{n}.txt").is_file()]
    reitit = json.loads(REITIT.read_text(encoding="utf-8")) if REITIT.is_file() else {}

    def yksi(nimi):
        return nimi, subprocess.run([sys.executable, __file__, "--yksi", nimi], capture_output=True, text=True)
    ajuri.rakenna.rakenna()                 # kerran: rinnakkaiset haut rikkoisivat toistensa rakennuksen
    os.environ[ajuri.VALMIIKSI_RAKENNETTU] = "1"
    with ThreadPoolExecutor(6) as ajot:
        for nimi, ajo in ajot.map(yksi, nimet):
            if ajo.returncode:
                print("EI", (ajo.stderr.strip().splitlines() or ["?"])[-1], flush=True)
            else:
                reitit[nimi] = ajo.stdout.splitlines()[0]
                print(nimi, reitit[nimi], flush=True)
    REITIT.write_text(json.dumps(dict(sorted(reitit.items())), indent=0) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
