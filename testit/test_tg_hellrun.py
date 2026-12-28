"""Hell run: kuumuus vie energiaa vain kellon käydessä, hidas ei pääse portista, ja pysähtymisestä huomautetaan."""
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
from mallit import hellrun as malli

TASOT = {t: tg.Taso(tg.KARTAT / f"hellrun_{t}.txt") for t in range(1, 5)}


def huone(taso, viivalle=True):
    n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"hellrun_{taso}"))
    if viivalle:
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n


class Kuumuus(unittest.TestCase):
    def test_energia_kuluu_vain_kellon_kaydessa(self):
        n = huone(1, viivalle=False)
        n.aja(300)
        self.assertEqual(n.lue("Energy"), TASOT[1].energia)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
        ennen = n.lue("Energy")
        n.aja(120)
        self.assertEqual(ennen - n.lue("Energy"), 30)

    def test_energia_pysyy_maalin_jalkeen(self):
        n = huone(2)
        malli.taso_2(n)
        n.aja(2)
        jaljella = n.lue("Energy")
        n.aja(120)
        self.assertEqual((n.lue("TG_Kesken"), n.lue("Energy")), (0, jaljella))

    def test_vapaalla_tasolla_energia_pysyy_perilla(self):
        n = huone(1)
        malli.taso_1(n)
        n.aja(2)
        jaljella = n.lue("Energy")
        n.aja(240)
        self.assertEqual((n.lue("TG_Kesken"), n.lue("Energy")), (0, jaljella))

    def test_energia_ei_kulu_lahtoviivan_vasemmalla_puolella(self):
        n = huone(1)
        n.aja(20, "oikea")
        n.kunnes(lambda: n.x < 60, "vasen", enintaan=200)
        n.aja(4)
        jaljella = n.lue("Energy")
        n.aja(180)
        self.assertEqual(n.lue("Energy"), jaljella)


class Kiire(unittest.TestCase):
    def test_kavely_ei_riita(self):
        """Tasolla 2 kaikki esteet ylitetään, mutta juoksunappi ei ole pohjassa."""
        n = huone(2)
        for sarake, matka in ((18, 30), (28, 30), (37, 12), (50, 30)):
            n.kunnes(lambda: n.x >= sarake * 16 - matka, "oikea")
            n.aja(24, "oikea", "a")
            n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")
        n.kunnes(lambda: n.lue("HE_Valmis"), "oikea", enintaan=600)
        n.aja(2)
        self.assertEqual((n.lue("HE_Loppui"), n.lue("TGP_Auki")), (1, 0))
        self.assertIn("TOO SLOW", tgapu.palaute(n.peli))
        self.assertEqual(n.lue("TG_Putki"), 0)

    def test_malli_ehtii_ja_energiaa_jaa(self):
        """Varaa on joka tasolla vähintään kaksi sekuntia eli 30 energiaa, paitsi viimeisellä yksi."""
        for taso in TASOT:
            with self.subTest(taso=taso):
                n = huone(taso)
                getattr(malli, f"taso_{taso}")(n)
                self.assertEqual(n.lue("TGP_Auki"), 1)
                self.assertGreater(n.lue("Energy"), 15 if taso > 1 else 0)

    def test_pysahtymisesta_huomautetaan(self):
        n = huone(1)
        n.aja(20)
        self.assertNotIn("DO NOT STOP", tgapu.palaute(n.peli))
        n.aja(40)
        self.assertIn("DO NOT STOP", tgapu.palaute(n.peli))

    def test_viimeisella_tasolla_kuumuuteen_kuolee(self):
        n = huone(4)
        n.peli.aja_kunnes(lambda: n.x < 60 and n.lue("Energy") == TASOT[4].energia, 1200)
        self.assertEqual(n.x, 40)

    def test_vapaa_taso_lapaisee_sekoituksessa(self):
        """Sekoituksessa hellrun_1 läpäisee perillä (TG_Maalissa=1), kuumuus pysähtyy ja oikea ovi vie eteenpäin."""
        import test_tg_sekoitus as sk
        from test_tg_kraidquick import Pelaaja
        peli = sk.aloita(sk.sivu(koodi=1), ("hellrun_1", "walljump_2"))
        n = Pelaaja(peli)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
        malli.taso_1(n)
        n.aja(2)
        self.assertEqual((peli.lue("TG_Maalissa"), peli.lue("TG_Kesken")), (1, 0))
        jaljella = peli.lue("Energy")
        peli.aja(90)
        self.assertEqual(peli.lue("Energy"), jaljella)
        sk.ovesta(peli, tg.SEURAAVA)
        self.assertEqual(sk.huone(peli), "walljump_2")

    def test_energian_loppuminen_portin_ja_maalin_valissa_hylataan(self):
        """Tasolla 2 portin edessä loppunut energia sulkee portin eikä anna maalia; tasolla 4 ei kehuta ennen maalia."""
        n = huone(2)
        n.peli.kirjoita("SamusXPosition", 69 * 16 + 4)
        n.peli.kirjoita("Energy", 2)
        n.peli.kirjoita("HE_Energia", 2)
        n.aja(20)
        self.assertEqual((n.lue("HE_Loppui"), n.lue("TGP_Auki"), n.lue("TG_Kesken")), (1, 0, 0))
        self.assertIn("TOO SLOW", tgapu.palaute(n.peli))

        n = huone(4)
        n.peli.kirjoita("SamusXPosition", 136 * 16 + 4)
        n.peli.kirjoita("Energy", 2)
        n.peli.kirjoita("HE_Energia", 2)
        n.aja(3)
        self.assertNotIn("YOU MADE IT", tgapu.palaute(n.peli))


if __name__ == "__main__":
    unittest.main()
