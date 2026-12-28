"""Tason 2 tai vaikeamman läpi ei pääse pitämällä samoja nappeja pohjassa eikä pomppimalla.

Tavat kokeillaan huoneen alusta. Jos jokin niistä vie maaliin, huone ei vaadi tekniikkaa."""
import unittest

import tgapu
import tg

RUUTUJA = 700
JUMISSA = 130                   # yli kolme pomppua ilman, että Samus pääsee kauemmas mihinkään suuntaan
TAVAT = {"eteen": (), "juoksu": ("b",), "hyppy": ("a",), "juoksuhyppy": ("b", "a"), "pomppiminen": (), "juoksu ja pomppiminen": ("b",)}


def ohitukset(huone):
    """Tavat, joilla Samus pääsi maaliin."""
    peli = tgapu.lista()
    tgapu.huoneeseen(peli, huone)
    alku, loydot = peli.tallenna(), []
    for tapa, napit in TAVAT.items():
        peli.lataa(alku)
        rajat, paikallaan = None, 0
        for ruutu in range(RUUTUJA):
            pomppu = ("a",) if "pomppi" in tapa and ruutu % 40 < 28 else ()
            peli.aja(1, "oikea", *napit, *pomppu)
            if peli.lue("TG_Maalissa"):
                loydot.append(tapa)
                break
            x, y = peli.lue("SamusXPosition"), peli.lue("SamusYPosition")
            uudet = (min(x, rajat[0]), max(x, rajat[1]), min(y, rajat[2]), max(y, rajat[3])) if rajat else (x, x, y, y)
            paikallaan = paikallaan + 1 if uudet == rajat else 0
            rajat = uudet
            if paikallaan > JUMISSA:
                break
    return loydot


class Ohitus(unittest.TestCase):
    pass


def lisaa(nimi):
    def testi(self):
        self.assertEqual(ohitukset(tg.huoneen_numero(nimi)), [], f"{nimi}: maaliin pääsee ilman tekniikkaa")
    setattr(Ohitus, f"test_{nimi}", testi)


for polku in sorted(tgapu.KARTAT.glob("[a-z]*_[2-9].txt")):
    lisaa(polku.stem)


if __name__ == "__main__":
    unittest.main()
