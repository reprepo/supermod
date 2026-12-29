"""Grapple Teleport: aito bank_9B ($9BC80F) teleportti umpinaisen seinän ja piikkikuopan läpi maaliin sekä virheneuvo."""
import unittest

import grappleteleport
import tgapu
import tg
from mallitekija import Nauhoitin

HUONE = tg.TEKNIIKAT.index("grappleteleport") * tg.TASOJA


class GrappleTeleport(unittest.TestCase):
    def test_taso_1_ja_2_aito_grapple_teleport_seinan_lapi(self):
        # Vapaa taso
        n1 = Nauhoitin(tgapu.lista(), HUONE)
        grappleteleport.taso_1(n1)
        self.assertGreater(n1.x, 340)
        self.assertEqual(n1.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n1.peli), "GRAPPLE TELEPORT")

        # Haastetaso: teleportti umpinaisen seinän ja piikkikuopan yli maaliin
        n2 = Nauhoitin(tgapu.lista(), HUONE + 1)
        sram_ennen = n2.peli.sram()
        grappleteleport.taso_2(n2)
        self.assertTrue(n2.maalissa)
        self.assertEqual(n2.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n2.peli), "GRAPPLE TELEPORT")
        self.assertEqual(n2.peli.sram(), sram_ennen)

    def test_ilman_grapplea_seina_pysayttaa_ja_neuvoo(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 1)
        n.aja(160, "oikea")
        self.assertFalse(n.maalissa)
        self.assertLess(n.x, 304)
        self.assertIn("SWING INTO WALL", tgapu.palaute(n.peli))


if __name__ == "__main__":
    unittest.main()
