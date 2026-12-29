"""Spacetime beam: Wave pois + Spazer/Plasma yhtä aikaa tauolta, lataamaton laukaus vasemmalle ja SRAMin/ennätysten säilyminen."""
import unittest

import tgapu
from mallitekija import Nauhoitin
import spacetime
import tg

HUONE = tg.TEKNIIKAT.index("spacetime") * tg.TASOJA


class SpacetimeBeam(unittest.TestCase):
    def test_spacetime_avaa_esteen_ja_sailyttaa_tallennukset(self):
        n = Nauhoitin(tgapu.lista(), HUONE)
        sram_ennen = n.peli.sram()
        ennatykset_ennen = n.peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA)
        n.kunnes(lambda: n.x >= 160, "oikea")
        self.assertEqual(n.lue("EquippedBeams"), 0x1007)
        spacetime.kytke_spacetime(n)
        self.assertEqual(n.lue("EquippedBeams"), 0x100E)
        n.aja(10, "vasen")
        n.aja(2, "x")
        n.aja(15)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "SPACETIME BEAM")
        # Kriittinen sääntö: tallennusten (SRAM) ja ennätysten on säilyttävä koskemattomina!
        self.assertEqual(n.peli.sram(), sram_ennen)
        self.assertEqual(n.peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA), ennatykset_ennen)
        n.kunnes(lambda: n.maalissa, "oikea")
        self.assertTrue(n.maalissa)

    def test_neuvot_wave_saappaat_ja_suunta(self):
        # Wave päällä
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.x >= 160, "oikea")
        n.aja(10, "vasen")
        n.aja(2, "x")
        n.aja(6)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "TURN OFF WAVE BEAM")

        # Wave pois mutta Plasma puuttuu
        n.peli.kirjoita("EquippedBeams", 0x1006)
        n.aja(45)
        n.aja(2, "x")
        n.aja(6)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertIn("BOOTS", tgapu.palaute(n.peli))

        # Oikea yhdistelmä mutta oikealle
        n.peli.kirjoita("EquippedBeams", 0x100E)
        n.aja(45)
        n.aja(10, "oikea")
        n.aja(2, "x")
        n.aja(6)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "SHOOT STRAIGHT LEFT")


if __name__ == "__main__":
    unittest.main()
