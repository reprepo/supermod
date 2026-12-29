"""R-Mode: automaattinen varatankki + X-Ray pohjassa yli täytön (TimeIsFrozenFlag=1, PLM_Flag=0), kyykkykäännös ja neuvot."""
import unittest

import rmode
import tgapu
import tg
from mallitekija import Nauhoitin

HUONE = tg.TEKNIIKAT.index("rmode") * tg.TASOJA


class RMode(unittest.TestCase):
    def test_taso_1_ja_2_aito_rmode_ja_este(self):
        # Vapaa taso
        n1 = Nauhoitin(tgapu.lista(), HUONE)
        rmode.aktivoi(n1)
        self.assertEqual(n1.lue("GameState"), 8)
        self.assertEqual(n1.lue("TimeIsFrozenFlag"), 1)
        self.assertEqual(n1.lue("PLM_Flag"), 0)
        self.assertEqual(n1.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n1.peli), "R MODE")

        # Helppo taso: este avautuu ja maaliin pääsee, PLM:t palautuvat normaaliksi
        n2 = Nauhoitin(tgapu.lista(), HUONE + 1)
        rmode.taso_2(n2)
        self.assertTrue(n2.maalissa)
        self.assertEqual(n2.lue("TG_Putki"), 1)
        self.assertEqual(n2.lue("PLM_Flag"), 0x8000)

    def test_taso_3_rmode_kyykkykaannos_ja_neuvot(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 2)
        rmode.taso_3(n)
        self.assertTrue(n.maalissa)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "R MODE STANDUP")

        # Irrotus liian aikaisin (G-Mode-ikkunassa) -> palauttaa PLM:t + neuvo
        n2 = Nauhoitin(tgapu.lista(), HUONE + 1)
        n2.kunnes(lambda: n2.x >= 162, "oikea")
        n2.aja(2, "b")
        n2.aja(27, "b")
        n2.aja(12)
        self.assertEqual(n2.lue("PLM_Flag"), 0x8000)
        self.assertEqual(tgapu.palaute(n2.peli), "HOLD X RAY PAST REFILL")

        # Ei pitänyt X-Rayta kynnyksellä -> neuvo
        n3 = Nauhoitin(tgapu.lista(), HUONE + 1)
        n3.kunnes(lambda: n3.x >= 162, "oikea")
        n3.aja(70)
        self.assertEqual(tgapu.palaute(n3.peli), "HOLD X RAY AT THE LINE")


if __name__ == "__main__":
    unittest.main()
