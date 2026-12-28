"""Slope spark: aito pelin tila (Pose $C8 + Normal MovementHandler), ajastimen ylitys, neuvot ja pylväs."""
import unittest

import tgapu
from mallitekija import Nauhoitin
import slopespark               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, NORMAALI, VAIKEA = (tg.huoneen_numero(f"slopespark_{t}") for t in (1, 2, 3))


class SlopeSpark(unittest.TestCase):
    def test_aito_slope_spark_ja_laukaisu_ajastimen_jalkeen(self):
        n = Nauhoitin(tgapu.lista(), VAPAA)
        norm = n.lue("MovementHandler")
        slopespark.tee_slopespark(n, pida=100)
        self.assertEqual(n.lue("Pose"), 0xC8)
        self.assertEqual(n.lue("MovementHandler"), norm)
        self.assertEqual(n.lue("SpecialPaletteTimer"), 0)
        self.assertEqual(n.lue("SL_Tila"), 2)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "NOW PRESS UP AND JUMP")
        y0 = n.y
        slopespark.laukaise_ylos(n)
        self.assertLess(n.y, y0 - 150)
        self.assertEqual(n.lue("TG_Putki"), 1)

    def test_liian_pitka_painallus_laukaisee_vaakasparkin(self):
        n = Nauhoitin(tgapu.lista(), VAPAA)
        n.kunnes(lambda: n.lue("SamusInvincibilityTimer") > 0, "oikea", enintaan=300)
        n.aja(6, "vasen", "a")
        n.aja(2)
        self.assertEqual(n.lue("SL_Tila"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "LET GO SOONER AFTER LANDING")

    def test_liian_aikainen_irrotus_antaa_tavallisen_tuulen(self):
        n = Nauhoitin(tgapu.lista(), VAPAA)
        n.kunnes(lambda: n.lue("SamusInvincibilityTimer") > 0, "oikea", enintaan=300)
        n.aja(1, "vasen", "a")
        n.aja(3)
        self.assertEqual(n.lue("SL_Tila"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "HOLD BACK AND JUMP LONGER")

    def test_liian_aikainen_laukaisu_ei_avaa_pylvasta(self):
        n = Nauhoitin(tgapu.lista(), NORMAALI)
        slopespark.tee_slopespark(n, pida=15)
        self.assertEqual(n.lue("SL_Tila"), 1)
        slopespark.laukaise_ylos(n)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "WAIT UNTIL FLASHING STOPS")
        n.kunnes(lambda: n.x >= 39 * 16 and n.liike in (0, 1), "oikea", enintaan=250)
        n.aja(10, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, 0))
        self.assertEqual(tgapu.palaute(n.peli), "USE A SLOPE SPARK FIRST")

    def test_pidetty_slope_spark_avaa_pylvaan_tasoilla_2_ja_3(self):
        for huone, f in ((NORMAALI, slopespark.taso_2), (VAIKEA, slopespark.taso_3)):
            with self.subTest(huone=huone):
                n = Nauhoitin(tgapu.lista(), huone)
                f(n)
                self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (1, 1))


if __name__ == "__main__":
    unittest.main()
