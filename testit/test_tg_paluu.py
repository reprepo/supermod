"""Epäonnistumisen jälkeen huoneen alkuun pääsee takaisin pelkillä tavallisilla hypyillä."""
import unittest

import tgapu
import tg


class Kuilu(unittest.TestCase):
    """Mockballin tasot 2 ja 3: hidas pallo putoaa lattian läpi, ja alhaalta noustaan vasemman reunan kuilusta."""

    def nouse(self, taso):
        peli = tgapu.harjoitus(tg.TEKNIIKAT.index("mockball") * tg.TASOJA + taso - 1)
        peli.aja(45)
        x, y = lambda: peli.lue("SamusXPosition"), lambda: peli.lue("SamusYPosition")
        ylhaalla = y()

        def pida(ehto, *napit):
            peli.aja_kunnes(ehto, 300, *napit)

        def hyppaa(suunta, korkeus):
            """Hyppy, jossa ohjataan sivulle, kun Samus on korkeuden yläpuolella."""
            peli.aja(10)
            for _ in range(90):
                peli.aja(1, "a", *((suunta,) if y() < korkeus else ()))
            peli.aja(30)
        pida(lambda: y() > ylhaalla + 40, "vasen")
        pida(lambda: x() >= 90, "oikea")
        peli.aja(60)
        pohjalla = y()
        self.assertGreater(pohjalla, ylhaalla + 120)
        pida(lambda: x() <= 60, "vasen")
        hyppaa("vasen", pohjalla - 82)
        self.assertLess(y(), pohjalla, "askelmalle ei päässyt")
        hyppaa("oikea", pohjalla)            # kuilun yli lattian reunalle
        self.assertEqual(y(), ylhaalla)

    def test_mockball_2(self):
        self.nouse(2)

    def test_mockball_3(self):
        self.nouse(3)


if __name__ == "__main__":
    unittest.main()
