"""X-Ray climb: palkin ikkuna on sama kuin pelissä, ja seinästä pääsee aina kävelemällä pois."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
from yksiseina import kiipea        # mallitekija lisää kansion testit/mallit polkuun

HUONE, OVI = 45, 9 * 16                 # vapaa taso ja oviaukon vasen reuna
LATTIALLA, ASKEL = 171, 5
SUUNNAT = ("vasen", "oikea")


@functools.cache
def ovessa():
    """Ovi on sulkeutunut Samuksen päälle, ja X-Ray on valittu."""
    n = Nauhoitin(tgapu.lista(), HUONE)
    n.aja(2, "select")
    n.kunnes(lambda: n.x >= OVI + 3, "oikea")
    n.kunnes(lambda: n.lue("TGP_Kiinni"), enintaan=60)
    n.aja(12)
    return n, n.tallenna()


class XrayClimb(unittest.TestCase):
    def setUp(self):
        self.n, tila = ovessa()
        self.n.lataa(tila)

    def askel(self, kerta=0, viive=0):
        """viive = ruutuja X-Rayn irrotuksesta käännösnapin painallukseen."""
        self.n.aja(3, "alas")
        self.n.aja(6)
        for ruutu in range(-15, 14):
            napit = (["b"] if ruutu < 0 else []) + ([SUUNNAT[kerta % 2]] if viive <= ruutu <= viive + 1 else [])
            self.n.aja(1, *napit)

    def test_ikkuna_on_sama_kuin_pelissa(self):
        for viive in range(-6, 8):
            with self.subTest(viive=viive):
                self.setUp()
                self.n.peli.kirjoita("TG_Putki", 5)
                self.askel(viive=viive)
                nousi = self.n.y == LATTIALLA - ASKEL
                self.assertEqual(nousi, -2 <= viive <= 2)
                self.assertEqual(self.n.lue("TG_Putki"), 6 if nousi else 0)
                self.assertEqual(self.n.lue("TG_PalkkiTulos"), 1 if nousi else 0 if viive < 0 else 2)
                if nousi:
                    self.assertEqual(self.n.lue("TG_PalkkiArvo"), viive + 2)

    def test_seinasta_paasee_kavelemalla_ja_ovi_sulkeutuu_uudestaan(self):
        for askelia in (0, 1, 2, 3, 7):
            with self.subTest(askelia=askelia):
                self.setUp()
                for kerta in range(askelia):
                    self.askel(kerta)
                self.n.aja(90, "vasen")
                self.assertEqual((self.n.y, self.n.lue("TGP_Kiinni"), self.n.lue("TG_Putki")), (LATTIALLA, 0, 0))
                self.n.kunnes(lambda: self.n.lue("TGP_Kiinni"), "oikea", enintaan=150)
                self.n.aja(12)
                self.askel()
                self.assertEqual(self.n.y, LATTIALLA - ASKEL)

    def test_seinasta_paasee_myos_kyykysta(self):
        for askelia in (0, 1, 2, 3, 7):
            for esineet in (None, 0):                       # huoneen omat, ilman mitään
                with self.subTest(askelia=askelia, esineet=esineet):
                    self.setUp()
                    for kerta in range(askelia):
                        self.askel(kerta)
                    if esineet is not None:
                        self.n.peli.kirjoita("EquippedItems", esineet)
                    self.n.aja(3, "alas")
                    self.n.aja(10)
                    self.assertEqual(self.n.liike, 5)
                    self.n.aja(130, "vasen")
                    self.assertEqual((self.n.y, self.n.lue("TGP_Kiinni")), (LATTIALLA, 0))
                    self.assertLess(self.n.x, OVI - 16)

    def test_lyhyt_kaannos_kyykyssa_ei_siirra_ulos(self):
        self.n.aja(3, "alas")
        self.n.aja(10)
        self.n.aja(8, "vasen")
        self.n.aja(20)
        self.assertEqual((self.n.lue("TGP_Kiinni"), self.n.liike), (1, 5))


class Ohitus(unittest.TestCase):
    """Seinän ohi pääsee yhden seinän wall jumpeilla sen yläpuolelle, mutta pylväs seinän päällä aukeaa vain X-Raylla."""

    def tarkista(self, huone, hyppyja, ylareuna):
        n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(huone))
        n.kunnes(lambda: n.x >= 78, "oikea")
        n.aja(20, "oikea", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea")
        n.kunnes(lambda: n.x <= 100, "vasen")               # vauhtia seinää kohti
        tila, korkein = n.tallenna(), n.y
        for pois in (8, 11, 14):
            with self.subTest(pois=pois):
                n.lataa(tila)
                try:
                    kiipea(n, hyppyja, pois=pois)
                except TimeoutError:                        # seinä loppui kesken
                    pass
                korkein = min(korkein, n.y)
                n.aja(60, "oikea")
                self.assertLess(n.x, OVI + 4)
                self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertLess(korkein, ylareuna * 16)

    def test_taso_3(self):
        self.tarkista("xrayclimb_3", 6, 14)

    def test_taso_4(self):
        self.tarkista("xrayclimb_4", 9, 16)

    def test_taso_5(self):
        self.tarkista("xrayclimb_5", 5, 18)

    def test_lopputason_osa_2(self):
        self.tarkista("lopputricks_2", 7, 26)


if __name__ == "__main__":
    unittest.main()
