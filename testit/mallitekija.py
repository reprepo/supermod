"""Tekee mallisuoritukset pelaamalla ne: mallitekija.py <tekniikka> [taso ...]

Jokaisella tekniikalla on tiedosto testit/mallit/<tekniikka>.py, ja siinä funktio taso_<N>(n) jokaiselle tasolle. Funktio ohjaa
peliä Nauhoitin-olion kautta ja saa lukea muistia. Tulos on nauha mallit/<tekniikka>_<taso>.txt. Kun huonetta muutetaan, malli
tehdään uudestaan tällä. Vaihtoehto --kuvat <kansio> tallentaa kuvan 30 ruudun välein.
"""
import argparse
import functools
import importlib.util
import sys
from pathlib import Path

import tgapu
from ajuri import Peli
import rakenna  # noqa: F401  (lisää tyokalut-kansion polkuun ajurin kautta)
import tg

VASTAKKAINEN = {"vasen": "oikea", "oikea": "vasen"}
PELI_KULKEE = (8, 0xC, 0x12)              # GameState: peli, himmenee taukoon, kirkastuu tauolta
MALLIEN_KOODI = Path(__file__).parent / "mallit"
sys.path.insert(0, str(MALLIEN_KOODI))      # mallit voivat käyttää toistensa liikkeitä


class Nauhoitin:
    """Ohjaa Samusta mallin tapaan ja pitää kirjaa jokaisen pelin ruudun napeista (pelin oletusasetukset)."""

    def __init__(self, peli, huone, kuvat=None):
        self.peli, self.huone, self.kuvat = peli, huone, kuvat
        self.ruudut = []
        tgapu.huoneeseen(peli, huone)
        peli.kirjoita("TG_MalliOhjaus", 1)
        peli.kirjoita("TG_MalliPyynto", 1)
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 600)
        peli.aja_kunnes(lambda: peli.lue("TG_MalliViive") == 0, 300)

    def lue(self, nimi):
        return self.peli.lue(nimi)

    @property
    def x(self):
        return self.lue("SamusXPosition")

    @property
    def y(self):
        return self.lue("SamusYPosition")

    @property
    def liike(self):
        """MovementType: 0 seisoo, 1 juoksee, 2 hyppää, 3 pyörii, 4 on pallona maassa, 6 putoaa, $14 wall jump."""
        return self.lue("MovementType") & 0xFF

    @property
    def maalissa(self):
        return self.lue("TG_Maalissa") != 0

    def aja(self, ruutuja, *napit):
        for _ in range(ruutuja):
            peli = self.peli
            peli.kirjoita("TG_MalliNapit", tg.napit_biteiksi(napit))
            peli.kirjoita("TG_MalliViive", 256)                 # vähenee aina, kun peli lukee nauhaa, myös tauolla
            ennen = peli.lue("TG_Ruudut")
            for _ in range(200):
                peli.aja(1)
                luettu = 256 - peli.lue("TG_MalliViive")
                if luettu and (peli.lue("TG_Ruudut") != ennen or peli.lue("GameState") not in PELI_KULKEE):
                    break
            else:
                raise TimeoutError(f"peli ei etene: {peli.tilanne()}, x {self.x}, y {self.y}")
            self.ruudut += [frozenset(napit)] * luettu
            if self.kuvat and len(self.ruudut) % 30 == 0:
                peli.kuva(Path(self.kuvat) / f"{self.huone:02d}_{len(self.ruudut):04d}.png")

    def kunnes(self, ehto, *napit, enintaan=300):
        """Pitää napit pohjassa, kunnes ehto() on tosi. Palauttaa ruudut."""
        for kulunut in range(enintaan):
            if ehto():
                return kulunut
            self.aja(1, *napit)
        raise TimeoutError(f"ehto ei täyttynyt {enintaan} ruudussa: x {self.x}, y {self.y}, liike {self.liike:02X}")

    def kunnes_pysahtyy(self, suunta, enintaan=300):
        """Hyppää suuntaan, kunnes seinä pysäyttää Samuksen."""
        ennen = None

        def pysahtyi():
            nonlocal ennen
            nyt = self.x
            osui, ennen = nyt == ennen, nyt
            return osui
        self.kunnes(pysahtyi, suunta, "a", enintaan=enintaan)

    def tallenna(self):
        return self.peli.tallenna(), len(self.ruudut)

    def lataa(self, tila):
        self.peli.lataa(tila[0])
        del self.ruudut[tila[1]:]

    def kokeile(self, vaihtoehdot, onnistuiko):
        """Kokeilee funktioita samasta tilanteesta ja jää ensimmäiseen, jonka jälkeen onnistuiko() on tosi."""
        tila = self.tallenna()
        for k, vaihtoehto in enumerate(vaihtoehdot):
            try:
                vaihtoehto()
                if onnistuiko():
                    return k
            except TimeoutError:
                pass
            self.lataa(tila)
        raise TimeoutError(f"mikään vaihtoehto ei onnistunut: x {self.x}, y {self.y}")

    def seinahyppy(self, suunta, viive=4):
        """Samus pyörii ilmassa suuntaan (vasen tai oikea). Seinän vieressä ohjaa poispäin ja hyppää. Hyppynappi jää pohjaan."""
        pois = VASTAKKAINEN[suunta]
        self.aja(8, suunta, "a")                                # edellisen seinän vieressä Samus on hetken paikallaan
        self.kunnes_pysahtyy(suunta, enintaan=90)
        self.aja(viive, pois)
        self.kunnes(lambda: self.liike == 0x14, pois, "a", enintaan=3)


@functools.cache
def viivalla(huone):
    """Nauhoitin ja tilatallennus heti lähtöviivan ylityksen jälkeen."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


def nimet(argumentit):
    polku = MALLIEN_KOODI / f"{argumentit.tekniikka}.py"
    maaritys = importlib.util.spec_from_file_location(polku.stem, polku)
    koodi = importlib.util.module_from_spec(maaritys)
    maaritys.loader.exec_module(koodi)
    for taso in argumentit.tasot or range(1, tg.TASOJA + 1):
        if hasattr(koodi, f"taso_{taso}"):
            yield taso, getattr(koodi, f"taso_{taso}")


def main():
    parseri = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parseri.add_argument("tekniikka", choices=tg.TEKNIIKAT)
    parseri.add_argument("tasot", nargs="*", type=int)
    parseri.add_argument("--kuvat")
    argumentit = parseri.parse_args()
    sys.stdout.reconfigure(line_buffering=True)
    for taso, malli in nimet(argumentit):
        n = Nauhoitin(tgapu.lista(), tg.TEKNIIKAT.index(argumentit.tekniikka) * tg.TASOJA + taso - 1, argumentit.kuvat)
        try:
            malli(n)
        except Exception:
            if argumentit.kuvat:
                n.peli.kuva(Path(argumentit.kuvat) / f"{n.huone:02d}_virhe.png")
            raise
        if taso > 1 and not n.maalissa:
            raise SystemExit(f"{argumentit.tekniikka} {taso}: malli ei päässyt maaliin (x {n.x}, y {n.y})")
        polku = tg.MALLIT / f"{argumentit.tekniikka}_{taso}.txt"
        tg.kirjoita_nauha(polku, n.ruudut, "Tehty: testit/mallitekija.py")
        print(f"{polku.name}: {len(n.ruudut)} ruutua, aika {n.lue('TG_Aika')}, putki {n.lue('TG_Putki')}")


if __name__ == "__main__":
    main()
