"""Charge-hyökkäykset: vaiheet ja taulut, huti, neuvot ja power bombien loppuminen."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin

VAPAA, HELPPO, NORMAALI, VAIKEIN = 55, 56, 57, 59
JAA, AALTO = 0x1002, 0x1001


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 66, "oikea")
    n.aja(2, "select")
    n.aja(2)
    return n, n.tallenna()


class Charge(unittest.TestCase):
    def alku(self, huone, x):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        self.n.peli.kirjoita("SamusXPosition", x)
        self.n.aja(4)

    def hyokkaa(self):
        pommeja = self.n.lue("PowerBombs")
        ruutuja = self.n.kunnes(lambda: self.n.lue("PowerBombs") < pommeja, "x", enintaan=200)
        self.n.aja(3)
        return ruutuja

    def loppuun(self):
        self.n.kunnes(lambda: not self.n.lue("TGP_Hyokkays"), enintaan=320)
        self.n.aja(2)

    def test_osuma_kaikkiin_vaihtaa_sateen_ja_kasvattaa_putkea_kerran(self):
        self.alku(VAPAA, 136)
        self.assertEqual(self.n.lue("EquippedBeams"), JAA)
        self.hyokkaa()
        self.loppuun()
        self.assertEqual((self.n.lue("EquippedBeams"), self.n.lue("TG_Putki"), self.n.lue("TGP_Taulut")), (AALTO, 1, 0))
        self.assertEqual(self.n.lue("PowerBombs"), 5)

    def test_vaarasta_paikasta_tulee_huti_ja_vaihe_pysyy(self):
        self.alku(HELPPO, 160)
        self.n.peli.kirjoita("TG_Putki", 5)
        self.hyokkaa()
        self.loppuun()
        self.assertEqual((self.n.lue("TG_Putki"), self.n.lue("TGP_Taulut"), self.n.lue("TGP_Auki")), (0, 0, 0))
        self.assertGreater(self.n.lue("TG_PalkkiAika"), 0)

    def test_oikeasta_paikasta_pylvas_aukeaa(self):
        self.alku(HELPPO, 104)
        self.hyokkaa()
        self.n.aja(60)
        self.assertEqual(self.n.lue("TGP_Auki"), 1)

    def test_liian_lyhyt_lataus_ja_vaara_ase_neuvovat(self):
        self.alku(VAPAA, 136)
        self.n.aja(100, "x")
        self.assertEqual(self.n.lue("TG_PalkkiAika"), 0)
        self.n.aja(4)
        self.assertEqual(self.n.lue("PowerBombs"), 5)
        self.assertGreater(self.n.lue("TG_PalkkiAika"), 0)
        self.alku(VAPAA, 136)
        self.n.aja(2, "select")
        self.n.aja(2)
        self.assertEqual(self.n.lue("SelectedHUDItem"), 0)
        self.n.aja(140, "x")
        self.assertEqual(self.n.lue("PowerBombs"), 5)
        self.assertGreater(self.n.lue("TG_PalkkiAika"), 0)

    def test_ennen_viivaa_ammuttu_hyokkays_ei_kelpaa(self):
        n = self.n = Nauhoitin(tgapu.lista(), VAPAA)
        n.aja(2, "select")
        self.hyokkaa()
        self.assertEqual(n.lue("CH_Vaihe"), 0)
        n.kunnes(lambda: n.lue("CH_Vaihe"), "oikea")
        n.aja(4)
        self.assertEqual((n.lue("CH_Laukesi"), n.lue("SamusProjectile_Types"), n.lue("PowerBombs")), (0, 0, 5))

    def test_monta_sadetta_neuvoo_eika_kehota_pitamaan_pidempaan(self):
        self.alku(VAPAA, 136)
        for sateet, neuvo in ((0x1002, False), (0x100B, True), (0x1000, True)):
            with self.subTest(sateet=hex(sateet)):
                self.n.peli.kirjoita("EquippedBeams", sateet)
                self.n.peli.kirjoita("TG_PalkkiAika", 0)
                self.n.aja(125, "x")
                self.assertEqual(self.n.lue("TG_PalkkiAika") > 0, neuvo)
                self.assertEqual(self.n.lue("PowerBombs"), 5 if neuvo else 4)
                if neuvo:
                    self.n.peli.kirjoita("TG_PalkkiAika", 0)
                    self.n.aja(10)
                    self.assertEqual(self.n.lue("TG_PalkkiAika"), 0, "ei KEEP HOLDING IT")
                else:
                    self.loppuun()

    def test_maaliin_paasee_avaamatta_ovea(self):
        for huone, x, lattia in ((NORMAALI, 11, 12), (VAIKEIN, 13, 8)):
            with self.subTest(huone=huone):
                self.alku(huone, 100)
                self.n.peli.kirjoita("TGP_Auki", 1)
                self.n.aja(40)
                self.n.peli.kirjoita("SamusXPosition", x * 16 + 8)
                self.n.peli.kirjoita("SamusYPosition", lattia * 16 - 21)
                self.n.aja(120, "oikea")
                self.assertEqual((self.n.lue("GameState"), self.n.lue("TG_Siirto"), self.n.maalissa), (8, 0, True))
                self.assertLess(self.n.x, 14 * 16)

    def test_pommien_loppuminen_aloittaa_huoneen_alusta(self):
        self.alku(NORMAALI, 100)
        self.n.peli.kirjoita("PowerBombs", 0)
        self.n.aja(3)
        self.assertGreater(self.n.lue("CH_Loppu"), 0)
        self.n.peli.aja_kunnes(lambda: self.n.lue("SamusXPosition") < 64, 400)
        self.assertEqual(self.n.lue("CH_Vaihe"), 0)


if __name__ == "__main__":
    unittest.main()
