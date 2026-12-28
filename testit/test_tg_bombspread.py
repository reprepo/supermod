"""Bomb spread: saman heiton osumat, pidon pituus, tavalliset pommit ja neuvot."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import bombspread               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, LATTIA, KORKEA, SARJA = (tg.TEKNIIKAT.index("bombspread") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class BombSpread(unittest.TestCase):
    def heitto(self, huone, x, pito):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        bombspread.paikalle(self.n, x)
        bombspread.heita(self.n, pito)
        self.n.aja(140)
        return self.n.lue("TGP_Auki"), tgapu.palaute(self.n.peli)

    def test_paikalla_on_varaa(self):
        for huone, pito in ((LATTIA, bombspread.LYHYT), (KORKEA, bombspread.TAYSI)):
            for x, auki in ((224, 0), (240, 1), (248, 1), (252, 1), (276, 0)):
                with self.subTest(huone=huone, x=x):
                    self.assertEqual(self.heitto(huone, x, pito)[0], auki)

    def test_korkealle_vain_taydella_pidolla(self):
        for pito, tulos in ((6, (0, "HOLD DOWN LONGER")), (128, (0, "HOLD DOWN LONGER")), (200, (1, ""))):
            with self.subTest(pito=pito):
                self.assertEqual(self.heitto(KORKEA, 248, pito), tulos)

    def test_huti_kerrotaan(self):
        self.assertEqual(self.heitto(LATTIA, 300, bombspread.LYHYT), (0, "NOT ALL ORBS WERE HIT"))

    def test_tavalliset_pommit_eivat_kelpaa(self):
        n, tila = viivalla(LATTIA)
        n.lataa(tila)
        for x in (200, 248, 296):
            bombspread.paikalle(n, x)
            for _ in range(2):
                n.aja(3, "alas")
                n.aja(8)
            n.aja(1, "x")
            n.aja(4)
            self.assertEqual(tgapu.palaute(n.peli), "CHARGE FULLY BEFORE ROLLING")
            n.aja(80)
            for _ in range(2):
                n.aja(3, "ylos")
                n.aja(10)
        self.assertEqual((n.lue("TGP_Taulut"), n.lue("TGP_Auki")), (0, 0))

    def test_vajaa_lataus_kerrotaan_heti_palloksi_mentaessa(self):
        n, tila = viivalla(LATTIA)
        for lataus, neuvo in ((0, ""), (3, "CHARGE FULLY BEFORE ROLLING"), (44, "CHARGE FULLY BEFORE ROLLING"), (70, "")):
            with self.subTest(lataus=lataus):
                n.lataa(tila)
                napit = ("x",) if lataus else ()
                n.aja(max(lataus, 1), *napit)
                n.aja(3, "alas", *napit)
                n.aja(5, *napit)
                self.assertEqual(tgapu.palaute(n.peli), "")
                n.aja(3, "alas", *napit)
                n.kunnes(lambda: n.liike == 4, *napit, enintaan=20)
                n.aja(2, *napit)
                self.assertEqual(tgapu.palaute(n.peli), neuvo)

    def test_sarjassa_huti_ei_vie_aiempia_vaiheita(self):
        self.heitto(SARJA, 184, bombspread.LYHYT)
        self.assertEqual(self.n.lue("TGP_Esilla"), 0x38)
        bombspread.odota_ja_nouse(self.n)
        bombspread.paikalle(self.n, 328)
        bombspread.heita(self.n, bombspread.LYHYT)
        self.n.aja(140)
        self.assertEqual((self.n.lue("TGP_Esilla"), self.n.lue("TGP_Taulut"), self.n.lue("TGP_Auki")), (0x38, 0, 0))

    def test_ennen_viivaa_heitetty_ei_kelpaa(self):
        n = Nauhoitin(tgapu.lista(), LATTIA)
        n.aja(70, "x")
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "x")
        self.assertEqual(n.lue("SamusProjectile_FlareCounter"), 0)


if __name__ == "__main__":
    unittest.main()
