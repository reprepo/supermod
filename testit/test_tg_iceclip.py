"""Ice clip eli X-Ray climbin tasot 6 ja 7: seinän sisään jäätyneen Ripperin avulla, jäädytyksen ikkuna ja poispääsy."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
from iceclip import PINTA, YLAREUNA, ripperin_reuna, sisaan  # mallitekija lisää kansion testit/mallit polkuun
from xrayclimb import XRAY, nouse
import tg

JAASSA, LIIKKUU = (tg.TEKNIIKAT.index("iceclip") * tg.TASOJA + k for k in range(2))
SAMUKSEN_SADE = 5


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 80, "oikea")
    n.aja(10)
    return n, n.tallenna()


class IceClip(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)

    def syvyys(self):
        return self.n.x + SAMUKSEN_SADE - PINTA

    def test_valmiiksi_jaatynyt_paastaa_sisaan_kavellen_ja_juosten(self):
        for napit in (("oikea",), ("oikea", "b")):
            with self.subTest(napit):
                self.alku(JAASSA)
                self.n.aja(400)
                self.assertEqual(ripperin_reuna(self.n), 1, "Ripper pysyy jäässä paikallaan")
                self.n.aja(50, *napit)
                self.assertEqual((self.syvyys(), self.n.lue("TGP_Kiinni")), (1, 1))

    def test_ilman_ripperia_seina_pysayttaa(self):
        self.alku(JAASSA)
        self.n.peli.kirjoita("Enemy_YPosition", 60)
        self.n.aja(50, "oikea", "b")
        self.assertEqual((self.syvyys(), self.n.lue("TGP_Kiinni")), (0, 0))

    def test_seinasta_paasee_kavellen_pois(self):
        self.alku(JAASSA)
        sisaan(self.n)
        self.n.aja(20, "vasen")
        self.assertLess(self.n.x, 110)
        self.assertEqual(self.n.lue("TGP_Kiinni"), 0)

    def test_kesken_nousun_paasee_pois(self):
        self.alku(JAASSA)
        sisaan(self.n)
        self.n.aja(2, "select")
        self.n.kunnes(lambda: self.n.lue("SelectedHUDItem") == XRAY)
        nouse(self.n, lambda: self.n.y < 386)
        self.n.aja(20)
        self.n.aja(60, "vasen")
        self.assertLess(self.n.x, 110)
        self.assertEqual(self.n.y, 427)

    def test_jaadytyksen_ikkuna_on_kolme_pikselia(self):
        for reuna, palaute in ((-3, "IT STICKS OUT TOO MUCH"), (0, "IT STICKS OUT TOO MUCH"), (1, "GOOD"), (3, "GOOD"), (4, "IT IS TOO DEEP")):
            with self.subTest(reuna=reuna):
                self.alku(LIIKKUU)
                self.n.peli.kirjoita("TG_Putki", 0)
                self.n.peli.kirjoita("Enemy_XPosition", PINTA + 8 + reuna)
                self.n.peli.kirjoita("Enemy_XSubPosition", 0)
                self.n.peli.kirjoita("Enemy_freezeTimer", 400)
                self.n.peli.kirjoita("Enemy_AI", 4)
                self.n.aja(2)
                self.assertEqual((tgapu.palaute(self.n.peli), self.n.lue("TG_Putki")), (palaute, int(palaute == "GOOD")))
                self.n.aja(60)
                self.assertEqual(self.n.lue("Enemy_freezeTimer") > 0, palaute == "GOOD", "väärässä kohdassa jää sulaa pian")

    def test_sade_ylettyy_koloon_ja_ripper_kulkee_edestakaisin(self):
        self.alku(LIIKKUU)
        reunat = []
        for _ in range(300):
            self.n.aja(1)
            reunat.append(ripperin_reuna(self.n))
        self.assertEqual((min(reunat), max(reunat)), (-8, 8))
        self.n.kunnes(lambda: ripperin_reuna(self.n) == 1)
        self.n.aja(2, "x")
        self.n.aja(14)
        self.assertGreater(self.n.lue("Enemy_freezeTimer"), 300)

    def test_viiva_palauttaa_ripperin_liikkeelle(self):
        self.alku(LIIKKUU)
        self.n.peli.kirjoita("Enemy_freezeTimer", 400)
        self.n.peli.kirjoita("Enemy_AI", 4)
        self.n.kunnes(lambda: self.n.x < 56, "vasen")
        self.n.kunnes(lambda: self.n.x > 80, "oikea")
        ennen = ripperin_reuna(self.n)
        self.n.aja(20)
        self.assertEqual(self.n.lue("Enemy_freezeTimer"), 0)
        self.assertNotEqual(ripperin_reuna(self.n), ennen)

    def test_seinan_paalle_ei_paase_hyppaamalla(self):
        ylin = 999
        for vauhti in range(0, 24, 3):
            self.alku(JAASSA)
            self.n.peli.kirjoita("SamusXPosition", 70)
            self.n.aja(vauhti, "oikea", "b")
            for _ in range(70):
                self.n.aja(1, "a", "oikea", "b")
                ylin = min(ylin, self.n.y)
        self.assertGreater(ylin, YLAREUNA - 21, "jalat jäävät yläreunan alle")


if __name__ == "__main__":
    unittest.main()
