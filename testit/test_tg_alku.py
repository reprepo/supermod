"""Huoneen alku kertoo totuuden: ammukset ovat samat ennen lähtöviivaa ja sen jälkeen, ja X-Rayn valinta neuvotaan."""
import unittest

import tgapu
from tg import TASOJA, TEKNIIKAT

AMMUKSET = ("Missiles", "SuperMissiles", "PowerBombs", "MaxSuperMissiles", "MaxPowerBombs")


class Ammukset(unittest.TestCase):
    def tarkista(self, tekniikka):
        for huone in range(TASOJA * tekniikka, TASOJA * (tekniikka + 1)):
            with self.subTest(huone=huone):
                peli = tgapu.harjoitus(huone)
                peli.aja(5)
                alussa = [peli.lue(nimi) for nimi in AMMUKSET]
                peli.kirjoita("TG_Kesken", 0)
                peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")
                self.assertEqual([peli.lue(nimi) for nimi in AMMUKSET], alussa)

    def test_crystal_flash(self):
        self.tarkista(list(TEKNIIKAT).index("crystalflash"))

    def test_charge(self):
        self.tarkista(list(TEKNIIKAT).index("charge"))


class Xray(unittest.TestCase):
    def test_neuvoo_valitsemaan_xrayn(self):
        for valittu in (0, 5):
            peli = tgapu.harjoitus(list(TEKNIIKAT).index("xrayclimb") * TASOJA)
            peli.aja(30)
            peli.kirjoita("SelectedHUDItem", valittu)
            peli.aja(30, "alas")
            self.assertEqual(peli.lue("MovementType") & 0xFF, 5)
            peli.aja(2)
            peli.aja(2, "b")
            self.assertEqual(peli.lue("TG_PalkkiAika") > 0, valittu == 0)


if __name__ == "__main__":
    unittest.main()
