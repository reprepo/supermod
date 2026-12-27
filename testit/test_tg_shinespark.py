"""Shinesparkin tunnistus: lento on onnistuminen, loppunut lataus ja liian aikainen alas ovat virheitä."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
from shinespark import lataa, lenna

HUONE = 15


@functools.cache
def alussa():
    n = Nauhoitin(tgapu.lista(), HUONE)
    return n, n.tallenna()


class Lento(unittest.TestCase):
    def setUp(self):
        self.n, tila = alussa()
        self.n.lataa(tila)

    def test_suunnat(self):
        n = self.n
        lataa(n)
        n.aja(8)
        tila, x, y = n.tallenna(), n.x, n.y
        for napit, sivulle, ylos in ((("ylos",), False, True), (("oikea",), True, False), (("r",), True, True)):
            with self.subTest(napit):
                n.lataa(tila)
                lenna(n, *napit)
                self.assertEqual((n.x - x > 64, y - n.y > 64), (sivulle, ylos))
                self.assertEqual(n.lue("TG_Putki"), 1)

    def test_loppunut_lataus_on_virhe(self):
        n = self.n
        lataa(n)
        n.peli.kirjoita("TG_Putki", 3)
        n.aja(170)
        self.assertEqual((n.lue("TG_Putki"), n.lue("TG_PalkkiAika")), (3, 0))
        n.aja(20)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertGreater(n.lue("TG_PalkkiAika"), 0)

    def test_liian_aikainen_alas_on_virhe(self):
        n = self.n
        n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 3, "oikea", "b")
        n.peli.kirjoita("TG_Putki", 3)
        n.aja(2, "alas")
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertGreater(n.lue("TG_PalkkiAika"), 0)

    def test_kyykky_juoksusta_ladattuna_ei_ole_virhe(self):
        n = self.n
        lataa(n)
        n.peli.kirjoita("TG_Putki", 3)
        n.aja(8)
        n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 2, "oikea", "b")
        n.aja(4, "alas")
        self.assertEqual((n.lue("SpecialSamusPaletteType"), n.liike), (1, 5))
        self.assertEqual((n.lue("TG_Putki"), n.lue("TG_PalkkiAika")), (3, 0))


class Paluu(unittest.TestCase):
    def test_kuilusta_paasee_kavellen_alkuun(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 2)
        n.kunnes(lambda: n.y > 500, "oikea")
        n.aja(40)
        n.kunnes(lambda: n.x <= 88, "vasen", enintaan=600)
        tgapu.nouse_askelmat(n, 27)
        self.assertEqual(n.lue("Energy"), 199)


if __name__ == "__main__":
    unittest.main()
