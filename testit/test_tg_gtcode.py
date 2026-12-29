"""GT Code: tarkalleen A+B+X+Y antaa 700 energiaa, 300 varatankkia, esineet $F337 ja säteet $100F, väärä syöte neuvoo."""
import unittest

import tgapu
from mallitekija import Nauhoitin
import tg

HUONE = tg.TEKNIIKAT.index("gtcode") * tg.TASOJA


class GTCode(unittest.TestCase):
    def kynnyksella(self):
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.lue("GT_Vaihe") == 1, "oikea")
        return n

    def test_abxy_antaa_varusteet_ja_avaa_esteen(self):
        n = self.kynnyksella()
        n.aja(28, "a", "b", "x", "y")
        self.assertEqual(n.lue("Energy"), 700)
        self.assertEqual(n.lue("MaxEnergy"), 700)
        self.assertEqual(n.lue("ReserveEnergy"), 300)
        self.assertEqual(n.lue("EquippedItems"), 0xF337)
        self.assertEqual(n.lue("EquippedBeams"), 0x100F)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "GT CODE")
        n.kunnes(lambda: n.maalissa, "oikea")
        self.assertTrue(n.maalissa)

    def test_vaara_syote_ei_avaa_estetta_ja_neuvoo(self):
        for nimi, napit, odotus in (
            ("suunta pohjassa", ("oikea", "a", "b", "x", "y"), "RELEASE D PAD"),
            ("nappi puuttuu", ("a", "b", "x"), "HOLD A B X Y"),
            ("ylimaarainen L", ("a", "b", "x", "y", "l"), "HOLD ONLY A B X Y"),
        ):
            with self.subTest(nimi):
                n = self.kynnyksella()
                n.aja(28, *napit)
                self.assertEqual(n.lue("EquippedItems"), 0)
                self.assertEqual(n.lue("TGP_Auki"), 0)
                self.assertEqual(tgapu.palaute(n.peli), odotus)


if __name__ == "__main__":
    unittest.main()
