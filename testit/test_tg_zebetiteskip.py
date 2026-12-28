"""Zebetite skip: vino shinespark ulkoneman alta seinän sisään, kyykkyhyppy läpi, diagnoosi ja esteen pitävyys."""
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import zebetiteskip as malli

Z1, Z2, Z3 = (tg.huoneen_numero(f"zebetiteskip_{t}") for t in (1, 2, 3))


class ZebetiteSkip(unittest.TestCase):
    def test_taso_1_kasvattaa_putkea_ja_palauttaa_alkuun(self):
        n = Nauhoitin(tgapu.lista(), Z1)
        malli.lataa_suoralla(n)
        malli.clip_lapi(n)
        n.kunnes(lambda: n.lue("TG_Putki") >= 1, "oikea", enintaan=60)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "ZEBETITE SKIPPED")
        # Automaattinen paluu alkuun estää jumiutumisen seinän oikealle puolelle
        n.peli.aja_kunnes(lambda: n.peli.lue("SamusXPosition") < 100, 120)
        self.assertLess(n.peli.lue("SamusXPosition"), 100)

    def test_taso_2_kyykkyvihje_ja_lapi_ilman_ohjuksia(self):
        n = Nauhoitin(tgapu.lista(), Z2)
        self.assertEqual(n.lue("MaxMissiles"), 0)
        malli.lataa_suoralla(n)
        n.kunnes(lambda: n.x >= 811, "oikea", "b", enintaan=220)
        n.aja(4, "oikea")
        n.aja(6, "a")
        n.aja(25, "a", "r")
        n.kunnes(lambda: n.lue("Pose") != 0xCD, "alas", enintaan=90)
        n.aja(4, "alas")
        self.assertEqual(n.lue("ZS_Sisalla"), 2)
        self.assertIn("WITH DOWN", tgapu.palaute(n.peli))
        self.assertIn("JUMP R", tgapu.palaute(n.peli))
        n.aja(3, "alas", "a")
        n.aja(2, "alas")
        n.aja(25, "oikea", "a")
        n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)
        self.assertTrue(n.maalissa)
        self.assertEqual(n.lue("SRAMMirror_Event") & 0x0038, 0)

    def test_ilman_alas_pitoa_kertoo_syy_ja_palauttaa_alkuun(self):
        """Jos pelaaja ei pidä alas pohjassa törmäyksen lopussa tai hyppää ilman alas-nappia, hän ei jää jumiin seinään."""
        for tap_a in (False, True):
            with self.subTest(tap_a=tap_a):
                n = Nauhoitin(tgapu.lista(), Z2)
                malli.lataa_suoralla(n)
                n.kunnes(lambda: n.x >= 811, "oikea", "b", enintaan=220)
                n.aja(4, "oikea")
                n.aja(6, "a")
                n.aja(25, "a", "r")
                if tap_a:
                    n.kunnes(lambda: n.lue("Pose") != 0xCD, "alas", enintaan=90)
                    n.aja(4, "alas")
                    n.aja(3, "a")                       # hyppy ilman alas-nappia -> Pose=$27, Y=154
                    n.aja(35)
                else:
                    n.kunnes(lambda: n.lue("Pose") != 0xCD, enintaan=90)
                    n.aja(40)
                self.assertEqual(tgapu.palaute(n.peli), "HOLD DOWN AS SPARK ENDS")
                n.peli.aja_kunnes(lambda: n.peli.lue("SamusXPosition") < 100, 120)
                self.assertLess(n.peli.lue("SamusXPosition"), 100)

    def test_haamu_ohitetaan_ja_sekoitus_suodattaa_glitchin(self):
        self.assertIn("zebetiteskip", tg.GLITCHIT)
        p = tgapu.harjoitus(Z2)
        self.assertEqual(p.lue("Haamu_Piirtyy"), 0)

    def test_ilman_shinesparkia_ei_paase_zebetiten_lapi(self):
        n = Nauhoitin(tgapu.lista(), Z2)
        n.kunnes(lambda: n.x >= 780, "oikea", "b", enintaan=200)
        n.aja(16, "oikea", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", enintaan=60)
        n.aja(20, "oikea")
        n.aja(25, "oikea", "a")
        n.aja(25, "oikea")
        self.assertLessEqual(n.x, 811)
        self.assertFalse(n.maalissa)

    def test_taso_3_lapi_piikkikuopan_yli_ja_rinkan_alta(self):
        n = Nauhoitin(tgapu.lista(), Z3)
        malli.taso_3(n)
        self.assertTrue(n.maalissa)
        self.assertEqual(n.lue("SRAMMirror_Event") & 0x0038, 0)


if __name__ == "__main__":
    unittest.main()
