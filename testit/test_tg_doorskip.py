"""Doorskip: Shinespark tauolta kirkastumisen viimeiselle ruudulle kumoaa ovisiirtymän, 1 ruudun ikkuna ja palaute."""
import unittest

import doorskip
import tgapu
import tg
from mallitekija import Nauhoitin

HUONE = tg.TEKNIIKAT.index("doorskip") * tg.TASOJA


class Doorskip(unittest.TestCase):
    def test_doorskip_1_ruudun_ikkuna_ja_ajoituspalkki(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 1)
        doorskip.valmistele(n)
        tila = n.peli.tallenna()

        # 1 ruutu liian aikaisin -> EARLY ja kirkkaus palautuu täydeksi ($0F)
        n.peli.lataa(tila)
        n.aja(6, "a")
        n.aja(40, "a", "oikea")
        self.assertFalse(n.maalissa)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "EARLY")
        self.assertEqual(n.lue("DP_Brightness") & 0x0F, 0x0F)

        # Täsmälleen oikea ruutu -> DOORSKIP, ovi ohittuu, Samus maaliin!
        n.peli.lataa(tila)
        n.aja(1)
        n.aja(6, "a")
        n.aja(40, "a", "oikea")
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "DOORSKIP")
        self.assertTrue(n.maalissa)

        # 1 ruutu liian myöhään -> LATE
        n.peli.lataa(tila)
        n.aja(2)
        n.aja(6, "a")
        n.aja(40, "a", "oikea")
        self.assertFalse(n.maalissa)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "LATE")

        # 2 ruutua liian myöhään -> LATE
        n.peli.lataa(tila)
        n.aja(3)
        n.aja(6, "a")
        n.aja(40, "a", "oikea")
        self.assertFalse(n.maalissa)
        self.assertEqual(tgapu.palaute(n.peli), "LATE")

    def test_ilman_taukoa_ovi_palauttaa_ja_neuvoo(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 1)
        n.kunnes(lambda: n.x >= 560, "oikea", "b")
        n.aja(20, "oikea", "b")
        self.assertFalse(n.maalissa)
        self.assertLess(n.x, 560)
        self.assertEqual(tgapu.palaute(n.peli), "UNPAUSE INTO THE DOOR")
        self.assertEqual(n.lue("DP_Brightness") & 0x0F, 0x0F)

    def test_vapaa_taso_toimii(self):
        n = Nauhoitin(tgapu.lista(), HUONE)
        doorskip.taso_1(n)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "DOORSKIP")


if __name__ == "__main__":
    unittest.main()
