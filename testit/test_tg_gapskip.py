"""Gap skip: alas-napin ikkuna, askeleen vaihe, neuvot ja rakojen järjestys."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import gapskip                  # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, KAPEA, LEVEA, SARJA = (tg.TEKNIIKAT.index("gapskip") * tg.TASOJA + k for k in range(4))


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
        for huone, viive in ((KAPEA, 3), (LEVEA, 3), (LEVEA, 10)):
            for juoksu in range(80, 101, 4):
                with self.subTest(huone=huone, viive=viive, juoksu=juoksu):
                    self.assertEqual(self.rako(huone, viive, 16, juoksu), (1, ""))

    def test_ilman_alasta_putoaa(self):
        for huone in (KAPEA, LEVEA):
            for juoksu in range(80, 101, 4):                                # leveän yli pääsee joskus, mutta se ei kelpaa
                with self.subTest(huone=huone, juoksu=juoksu):
                    self.assertEqual(self.rako(huone, None, 0, juoksu), (0, "HOLD AFTER THE EDGE"))

    def test_neuvot(self):
        self.assertEqual(self.rako(KAPEA, 0, 3), (0, "HOLD LONGER"))
        self.assertEqual(self.rako(LEVEA, 3, 16, juoksu=380), (0, "RUN LONGER BEFORE THE EDGE"))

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


if __name__ == "__main__":
    unittest.main()
