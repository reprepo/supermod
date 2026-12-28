"""Arm pumping: pelkkä juoksu ei ehdi merkille, painelu ehtii, ja vapaan tason putki laskee painallukset."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import armpump                  # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, LYHYT, PITKA = (tg.TEKNIIKAT.index("armpump") * tg.TASOJA + k for k in range(3))
MERKIT = {LYHYT: 1064, PITKA: 1336}


@functools.cache
def alussa(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    return n, n.tallenna()


class ArmPump(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = alussa(huone)
        self.n.lataa(tila)
        return self.n

    def merkille(self, huone, jakso):
        n = self.alku(huone)
        merkki = MERKIT[huone] + 8
        if jakso:
            armpump.pumppaa(n, lambda: n.x >= merkki, jakso)
        else:
            n.kunnes(lambda: n.x >= merkki, "oikea", "b", enintaan=400)
        return n.lue("TGP_Auki"), tgapu.palaute(n.peli)

    def test_pelkka_juoksu_ei_ehdi(self):
        for huone in MERKIT:
            with self.subTest(huone=huone):
                self.assertEqual(self.merkille(huone, 0), (0, "TAP FASTER TO BE IN TIME"))

    def test_painelu_ehtii(self):
        for huone, jakso in ((LYHYT, 14), (LYHYT, 6), (PITKA, 8), (PITKA, 4)):
            with self.subTest(huone=huone, jakso=jakso):
                self.assertEqual(self.merkille(huone, jakso), (1, ""))

    def test_lahtopaikka_ei_vaikuta_aikaan(self):
        """Kello käy merkiltä toiselle, joten myös viivan takaa paikaltaan lähtenyt ehtii."""
        n = self.alku(LYHYT)
        n.kunnes(lambda: n.x >= 56, "oikea")
        n.aja(20)
        armpump.pumppaa(n, lambda: n.x >= MERKIT[LYHYT] + 8, 8)
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_pitkalla_tasolla_hidas_painelu_ei_riita(self):
        self.assertEqual(self.merkille(PITKA, 12)[0], 0)

    def test_vapaan_tason_putki_laskee_painallukset_ja_irrotukset(self):
        n = self.alku(VAPAA)
        n.kunnes(lambda: n.x >= 200, "oikea", "b")
        for _ in range(5):
            n.aja(4, "oikea", "b", "r")
            n.aja(4, "oikea", "b")
        self.assertEqual(n.lue("TG_Putki"), 10)
        n.aja(40)
        self.assertEqual(n.lue("TG_Putki"), 10, "pysähtyminen ei katkaise putkea")

    def test_painelun_lopettaminen_juostessa_katkaisee_putken(self):
        n = self.alku(VAPAA)
        armpump.pumppaa(n, lambda: n.x >= 400, 8)
        n.aja(14, "oikea", "b")
        self.assertEqual((n.lue("TG_Putki"), tgapu.palaute(n.peli)), (0, "KEEP TAPPING"))
