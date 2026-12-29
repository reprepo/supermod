"""Suitless Maridia: vedenalainen juoksuhiekka (AreaIndex=4), hiekkapommitus, jäädytetty Ripper ja palautteet."""
import unittest

import tgapu
from ajuri import Peli  # noqa: F401
import tg
import mallitekija
from mallit import suitless as sm


def _huone(taso):
    peli = tgapu.lista()
    numero = tg.huoneen_numero(f"suitless_{taso}")
    tgapu.huoneeseen(peli, numero)
    return peli, mallitekija.Nauhoitin(peli, numero)


class Suitless(unittest.TestCase):
    def test_juoksuhiekka_aktivoituu_ja_vapaa_taso_kasvattaa_putkea(self):
        peli, n = _huone(1)
        self.assertEqual(peli.lue("AreaIndex"), 4, "Maridia-alue aktivoi pelin juoksuhiekan")
        n.kunnes(lambda: n.lue("SamusInQuicksand") != 0, "oikea", enintaan=300)
        self.assertEqual(peli.lue("SM_Hiekassa"), 1)
        sm.ylitse_hiekan(n, 21 * 16)
        n.kunnes(lambda: peli.lue("TG_Putki") >= 1, "oikea", enintaan=150)
        self.assertEqual(peli.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(peli), "SAND CLEARED")

    def test_uppoaminen_hiekkaan_antaa_neuvon(self):
        peli, n = _huone(1)
        n.kunnes(lambda: n.lue("SamusInQuicksand") != 0, "oikea", enintaan=300)
        # Seisotaan juoksuhiekassa 95 ruutua hyppäämättä
        n.aja(95)
        self.assertEqual(tgapu.palaute(peli), "JUMP FASTER IN QUICKSAND")

    def test_nelostason_pylvas_vaatii_jaadytetyn_ripperin_ja_neuvoo(self):
        peli, n = _huone(4)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=250)
        peli.kirjoita("SM_Hiekassa", 1)
        # Siirretään ylätasanteelle pylvään eteen ilman Ripperillä seisomista
        peli.kirjoita("SamusXPosition", 39 * 16)
        peli.kirjoita("SamusYPosition", 16 * 16 - 21)
        peli.aja(5)
        self.assertEqual(peli.lue("TGP_Auki"), 0)
        self.assertEqual(tgapu.palaute(peli), "FREEZE THE RIPPER TO CLIMB")
        # Ripperillä seisominen + hiekassa käynti avaa pylvään
        peli.kirjoita("SM_Ripper", 1)
        peli.aja(3)
        self.assertEqual(peli.lue("TGP_Auki"), 1)


if __name__ == "__main__":
    unittest.main()
