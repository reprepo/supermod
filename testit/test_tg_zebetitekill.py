"""10-missile Zebetite kill: ruudun ulkopuolelta 10 ohjusta riittää, suoraan ampuen ei, ja parantumisesta varoitetaan."""
import unittest

import paluureitti
import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
from mallit import zebetitekill as malli


def huone(taso):
    return Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"zebetitekill_{taso}"))


class ZebetiteKill(unittest.TestCase):
    def test_suora_ampuminen_ei_riita(self):
        """Suoraan ruudulta ammutut 10 ohjusta eivät riitä, koska Zebetite ehtii parantua osumien välissä."""
        n = huone(2)
        n.kunnes(lambda: n.x >= 21 * 16, "oikea", "b")
        n.aja(18, "oikea", "b", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b")
        n.aja(1, "select")
        n.aja(5)
        n.kunnes(lambda: n.x >= 49 * 16, "oikea")
        for _ in range(10):
            n.aja(1, "x")
            n.aja(12)
        n.aja(40)
        self.assertEqual(n.lue("Missiles"), 0)
        self.assertEqual(n.lue("Enemy_ID"), n.peli.osoite("EnemyHeaders_Zebetite") & 0xFFFF)
        self.assertGreater(n.lue("Enemy_health"), 0)
        self.assertIn("OUT OF MISSILES", tgapu.palaute(n.peli))

    def test_vapaalla_tasolla_puhdas_osuma_kasvattaa_putkea_ja_parantuminen_nollaa(self):
        n = huone(1)
        malli._alusta(n)
        malli._laukaus(n)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(n.lue("Enemy_health"), 900)
        malli._laukaus(n)
        self.assertEqual(n.lue("TG_Putki"), 2)
        self.assertEqual(n.lue("Enemy_health"), 800)
        # Astutaan ruudulle niin pitkäksi aikaa, että Zebetite ehtii parantua
        n.kunnes(lambda: n.lue("Enemy_health") > 800, "oikea", enintaan=60)
        n.aja(2)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertIn("HEALED", tgapu.palaute(n.peli))
        # Peruutetaan takaisin merkille: parantumisen jälkeinen ensimmäinen puhdas osuma lasketaan heti
        n.kunnes(lambda: n.x <= 40 * 16 + 8, "vasen", enintaan=120)
        n.aja(2, "oikea")
        malli._laukaus(n)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertIn("CLEAN HIT", tgapu.palaute(n.peli))

    def test_lahilaukaus_ei_kasvata_putkea_ja_ohjukset_tayttyvat(self):
        n = huone(1)
        n.kunnes(lambda: n.x >= 21 * 16, "oikea", "b")
        n.aja(18, "oikea", "b", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b")
        n.aja(1, "select")
        n.aja(5)
        n.kunnes(lambda: n.x >= 49 * 16, "oikea")
        n.aja(1, "x")
        n.aja(20)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertIn("HEALED", tgapu.palaute(n.peli))
        self.assertEqual(n.lue("Missiles"), n.lue("MaxMissiles"))
        self.assertEqual(n.lue("Haamu_Piirtyy"), 0)

    def test_tapahtumabitit_sailyvat_nollina_tuhoamisen_jalkeen(self):
        n = huone(2)
        malli.taso_2(n)
        self.assertTrue(n.maalissa)
        self.assertEqual(n.lue("Enemy_ID"), 0)
        self.assertEqual(n.lue("SRAMMirror_Event") & 0x38, 0)

    def test_paluureitilla_viholliset_ovat_poissa(self):
        for taso in (2, 3):
            with self.subTest(taso=taso):
                h = tg.huoneen_numero(f"zebetitekill_{taso}")
                p = tgapu.harjoitus(h)
                paluureitti.maaliovelle(p, h)
                p.aja(5)
                self.assertEqual(p.lue("Enemy_ID"), 0)
                if taso == 3:
                    self.assertEqual(p.lue(p.osoite("Enemy_ID") + 0x40), 0)


if __name__ == "__main__":
    unittest.main()
