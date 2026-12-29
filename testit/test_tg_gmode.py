"""G-Mode: 3 ruudun irrotusikkuna (TimeIsFrozenFlag=0, PLM_Flag=0), Ripper-herätys, vedenalaiset murtuvat sillat ja PLM-turva."""
import unittest

import gmode
import tgapu
import tg
from mallitekija import Nauhoitin

HUONE = tg.TEKNIIKAT.index("gmode") * tg.TASOJA


class GMode(unittest.TestCase):
    def test_3_ruudun_ikkuna_early_gmode_late(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 1)
        n.kunnes(lambda: n.x >= 162, "oikea")
        n.aja(2, "b")
        tila = n.peli.tallenna()

        # Liian aikaisin (hold=25) -> EARLY
        n.peli.lataa(tila)
        n.aja(25, "b")
        n.aja(10)
        self.assertEqual(n.lue("PLM_Flag"), 0x8000)
        self.assertEqual(tgapu.palaute(n.peli), "EARLY")

        # 3 ruudun ikkuna (hold=26, 27, 28) -> aito G-Mode (TF=0, PLM_Flag=0)
        for hold in (26, 27, 28):
            n.peli.lataa(tila)
            n.aja(hold, "b")
            n.aja(10)
            self.assertEqual(n.lue("GameState"), 8)
            self.assertEqual(n.lue("TimeIsFrozenFlag"), 0)
            self.assertEqual(n.lue("PLM_Flag"), 0)
            self.assertEqual(tgapu.palaute(n.peli), "G MODE")

        # Liian myöhään (hold=29) -> LATE
        n.peli.lataa(tila)
        n.aja(29, "b")
        n.aja(10)
        self.assertEqual(tgapu.palaute(n.peli), "LATE")

    def test_taso_1_2_3_ja_plm_palautus_maalissa(self):
        n1 = Nauhoitin(tgapu.lista(), HUONE)
        gmode.taso_1(n1)
        self.assertEqual(n1.lue("PLM_Flag"), 0)
        self.assertEqual(n1.lue("TG_Putki"), 1)

        n2 = Nauhoitin(tgapu.lista(), HUONE + 1)
        sram_ennen = n2.peli.sram()
        gmode.taso_2(n2)
        n2.aja(3)
        self.assertTrue(n2.maalissa)
        self.assertEqual(n2.lue("PLM_Flag"), 0x8000)
        self.assertEqual(n2.peli.sram(), sram_ennen)

        n3 = Nauhoitin(tgapu.lista(), HUONE + 2)
        gmode.taso_3(n3)
        n3.aja(3)
        self.assertTrue(n3.maalissa)
        self.assertEqual(n3.lue("PLM_Flag"), 0x8000)

    def test_ilman_gmodea_murtuva_silta_putoaa(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 1)
        n.kunnes(lambda: n.x >= 100, "oikea")
        n.peli.kirjoita("SelectedHUDItem", 0)
        n.aja(260, "oikea", "b")
        self.assertFalse(n.maalissa)
        self.assertEqual(tgapu.palaute(n.peli), "ACTIVATE G MODE FIRST")


if __name__ == "__main__":
    unittest.main()
