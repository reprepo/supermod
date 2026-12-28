"""Gap skip: alas-napin ikkuna, askeleen vaihe, neuvot ja rakojen järjestys."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import gapskip                  # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, KAPEA, KAKSI, SARJA = (tg.TEKNIIKAT.index("gapskip") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class GapSkip(unittest.TestCase):
    def rako(self, huone, viive, pito, juoksu=0):
        """Ensimmäinen rako. Alas painetaan viive ruutua reunan jälkeen, None = ei ollenkaan."""
        self.n, tila = viivalla(huone)
        n = self.n
        n.lataa(tila)
        n.kunnes(lambda: n.x >= juoksu, "oikea", enintaan=400)              # tähän asti kävellen
        n.kunnes(lambda: n.x >= 396, "oikea", "b", enintaan=400)
        n.kunnes(lambda: n.liike == 6, "oikea", "b", enintaan=30)
        if viive is not None:
            n.aja(viive, "oikea", "b")
            n.aja(pito, "alas", "b")
        n.aja(45, "oikea", "b")
        return n.lue("TGP_Auki"), " ".join(tgapu.palaute(n.peli).split())

    def test_onnistuu_joka_askeleesta(self):
        for viive in (0, 4):
            for juoksu in range(80, 101, 4):
                with self.subTest(viive=viive, juoksu=juoksu):
                    self.assertEqual(self.rako(KAPEA, viive, 16, juoksu), (1, ""))

    def test_kaksi_rakoa_joka_askeleesta(self):
        n = Nauhoitin(tgapu.lista(), KAKSI)                                 # lähtöviiva on kaukana: juoksu alkaa jo ennen sitä
        tila = n.tallenna()
        for viive in (0, 4):
            for juoksu in range(44, 101, 4):
                with self.subTest(viive=viive, juoksu=juoksu):
                    n.lataa(tila)
                    n.kunnes(lambda: n.x >= juoksu, "oikea", enintaan=400)
                    gapskip.yli(n, 416, 448, viive=viive, pito=8)
                    self.assertEqual(n.lue("TGP_Auki"), 0)
                    gapskip.yli(n, 560, 592, viive=viive, pito=10)
                    n.aja(2)
                    self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_ilman_alasta_putoaa(self):
        for huone in (KAPEA, KAKSI):
            for juoksu in range(80, 101, 4):
                with self.subTest(huone=huone, juoksu=juoksu):
                    self.assertEqual(self.rako(huone, None, 0, juoksu), (0, "HOLD AFTER THE EDGE"))

    def test_neuvot(self):
        self.assertEqual(self.rako(KAPEA, 0, 3), (0, "HOLD LONGER"))
        self.assertEqual(self.rako(KAPEA, 3, 16, juoksu=416), (0, "RUN LONGER BEFORE THE EDGE"))
        for juoksu in (0, 350):                                             # lyhyt juoksu ei ole vika, myöhästyminen on
            self.assertEqual(self.rako(KAPEA, 7, 16, juoksu), (0, "PRESS EARLIER"))

    def test_alas_ja_oikea_yhdessa(self):
        """Yhdessä ne tähtäävät vinoon, eikä Samus lyhene."""
        n, tila = viivalla(KAPEA)
        n.lataa(tila)
        n.kunnes(lambda: n.x >= 396, "oikea", "b", enintaan=400)
        n.kunnes(lambda: n.liike == 6, "oikea", "b", enintaan=30)
        n.aja(50, "alas", "oikea", "b")
        self.assertEqual((n.lue("TGP_Auki"), " ".join(tgapu.palaute(n.peli).split())), (0, "LET GO OF AS YOU PRESS"))

    def test_sarjassa_putoaminen_aloittaa_alusta(self):
        n, tila = viivalla(SARJA)
        n.lataa(tila)
        gapskip.yli(n, 416, 448, pito=10)
        gapskip.yli(n, 624, 688)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki")), (0, 2))
        n.kunnes(lambda: n.y > 13 * 16 - 10, "oikea", enintaan=200)         # viimeiseen rakoon
        for _ in range(4):
            n.aja(20, "oikea", "a")                                         # ja kuopasta ylös
            n.aja(20, "oikea")
        self.assertGreater(n.x, 900)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki")), (0, 0))

    def test_ohitettu_rako_kerrotaan(self):
        """Ensimmäiseen rakoon pudonnut jatkaa eteenpäin: toinen rako ei avaa mitään, ja syy kerrotaan."""
        n, tila = viivalla(SARJA)
        n.lataa(tila)
        n.kunnes(lambda: n.y > 12 * 16, "oikea", enintaan=500)
        for _ in range(3):
            n.aja(20, "oikea", "a")
            n.aja(16, "oikea")
        n.kunnes(lambda: n.x <= 470, "vasen", enintaan=300)
        gapskip.yli(n, 624, 688)
        n.aja(2)
        self.assertEqual((n.lue("GS_Tehty"), n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, 0, "START AGAIN AT THE FIRST GAP"))

    def test_saman_raon_toistaminen_ei_ole_virhe(self):
        n, tila = viivalla(SARJA)
        n.lataa(tila)
        gapskip.yli(n, 416, 448, pito=10)
        n.kunnes(lambda: n.x <= 455, "vasen", enintaan=300)
        n.aja(12, "vasen", "a")
        n.kunnes(lambda: n.x <= 200, "vasen", enintaan=400)
        gapskip.yli(n, 416, 448, pito=10)
        n.aja(2)
        self.assertEqual((n.lue("GS_Tehty"), n.lue("TG_Putki"), tgapu.palaute(n.peli)), (6, 1, ""))

    def test_maalin_puolelta_takaisin_ei_kelpaa(self):
        """Kuopasta pääsee hyppäämällä maalin puolelle. Rako vasemmalle ylitettynä ei avaa pylvästä, oikealle ylitettynä avaa."""
        n, tila = viivalla(KAPEA)
        n.lataa(tila)
        n.peli.kirjoita("SamusXPosition", 600)
        n.aja(10)
        maalissa, ylityksia = n.tallenna(), 0
        for viive in range(5):
            n.lataa(maalissa)
            n.kunnes(lambda: n.liike == 6, "vasen", "b", enintaan=200)
            n.aja(viive, "vasen", "b")
            n.aja(10, "alas", "b")
            n.aja(20, "vasen", "b")
            ylityksia += n.x < 410 and n.lue("SamusYDirection") == 0
            self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertGreater(ylityksia, 2)
        n.kunnes(lambda: n.x <= 200, "vasen", enintaan=400)
        gapskip.yli(n, 416, 448, pito=10)
        n.aja(2)
        self.assertEqual(n.lue("TGP_Auki"), 1)


if __name__ == "__main__":
    unittest.main()
