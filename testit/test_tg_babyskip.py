"""Baby skip: spin-hypyn torjuntaraja, Speed Booster -loppukiri, paluureitti ja haamun paletti 3."""
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import babyskip as malli

B1, B2, B3 = (tg.huoneen_numero(f"babyskip_{t}") for t in (1, 2, 3))


class BabySkip(unittest.TestCase):
    def test_suora_juoksu_jaa_kiinni(self):
        """Ilman spin-hyppyä Baby saa Samuksen kiinni jokaisella tasolla ja aloittaa uuden yrityksen."""
        for nro in (B1, B2, B3):
            with self.subTest(huone=nro):
                n = Nauhoitin(tgapu.lista(), nro)
                n.kunnes(lambda: n.lue("BK_Kiinni") == 1 or n.maalissa, "oikea", "b", enintaan=220)
                self.assertEqual(n.lue("BK_Kiinni"), 1)
                self.assertEqual(tgapu.palaute(n.peli), "CAUGHT BY THE BABY")
                n.peli.aja_kunnes(lambda: n.peli.lue("BK_Kiinni") == 0 and n.peli.lue("SamusXPosition") < 100, 120)
                self.assertEqual(n.lue("BK_Kiinni"), 0)
                self.assertLess(n.x, 100)

    def test_taso_1_kasvattaa_putkea_ja_palauttaa_alkuun(self):
        n = Nauhoitin(tgapu.lista(), B1)
        malli.taso_1(n)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "BABY SKIPPED")
        n.peli.aja_kunnes(lambda: n.peli.lue("SamusXPosition") < 100, 120)
        self.assertLess(n.x, 100)

    def test_sokea_space_jump_merkin_ohi_jaa_kiinni(self):
        """Torjuntarajan (merkin) jälkeen spin-hyppy ei enää torju Babya tasoilla 2 ja 3."""
        for nro in (B2, B3):
            with self.subTest(huone=nro):
                n = Nauhoitin(tgapu.lista(), nro)
                malli._torju_ja_juokse(n, lopeta_x=700, eka_juoksu=12, eka_hyppy=16, sj_alas=16, sj_ylos=12)
                self.assertEqual(n.lue("BK_Kiinni"), 1)
                self.assertFalse(n.maalissa)

    def test_tasot_2_ja_3_lapi_ja_paluu_piilottaa_babyn(self):
        for nro, suorita in ((B2, malli.taso_2), (B3, malli.taso_3)):
            with self.subTest(huone=nro):
                n = Nauhoitin(tgapu.lista(), nro)
                suorita(n)
                self.assertTrue(n.maalissa)
                n.aja(2)
                # Maalissa ja paluulla Baby on piilotettu eikä voi napata
                self.assertNotEqual(n.lue("Enemy_properties") & 0x0500, 0)
                self.assertEqual(n.lue("BabyMetroid_function"), n.peli.osoite("Function_BabyMetroid_Disappeared") & 0xFFFF)

    def test_haamu_kayttaa_palettia_3(self):
        """Haamu käyttää palettia 3 ($0600), jottei se sotke Baby Metroidin omaa palettia 2."""
        p = tgapu.lista()
        p.kirjoita("TG_Haamu", 1)
        tgapu.huoneeseen(p, B2)
        self.assertEqual(p.lue("Haamu_Piirtyy"), 1)
        self.assertEqual(p.lue("Varjo_Maareet") & 0x0E00, 0x0600)
