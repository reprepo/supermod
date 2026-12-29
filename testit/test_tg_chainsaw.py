"""Chainsaw Beam: Charge ja Ice pois + Spazer/Plasma yhtä aikaa ($000D), pikasarja avaa esteen ja SRAM/ennätykset säilyvät."""
import unittest

import chainsaw
import tgapu
import tg
from mallitekija import Nauhoitin

HUONE = tg.TEKNIIKAT.index("chainsaw") * tg.TASOJA


class ChainsawBeam(unittest.TestCase):
    def test_chainsaw_avaa_esteen_ja_sailyttaa_tallennukset(self):
        n = Nauhoitin(tgapu.lista(), HUONE)
        sram_ennen = n.peli.sram()
        ennatykset_ennen = n.peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA)
        n.kunnes(lambda: n.x >= 160, "oikea")
        self.assertEqual(n.lue("EquippedBeams"), 0x1007)
        chainsaw.kytke_chainsaw(n)
        self.assertEqual(n.lue("EquippedBeams") & 0x100F, 0x000D)
        for _ in range(3):
            n.aja(2, "x")
            n.aja(4)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertEqual(tgapu.palaute(n.peli), "CHAINSAW BEAM")
        # Kriittinen sääntö: tallennusten (SRAM) ja ennätysten on säilyttävä koskemattomina!
        self.assertEqual(n.peli.sram(), sram_ennen)
        self.assertEqual(n.peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA), ennatykset_ennen)
        n.kunnes(lambda: n.maalissa, "oikea")
        self.assertTrue(n.maalissa)

    def test_neuvot_charge_ice_wave_ja_saappaat(self):
        # Charge päällä
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.x >= 160, "oikea")
        n.aja(2, "x")
        n.aja(4)
        self.assertEqual(tgapu.palaute(n.peli), "TURN CHARGE OFF")

        # Charge pois, Ice yhä päällä
        n.peli.kirjoita("EquippedBeams", 0x0007)
        n.aja(2, "x")
        n.aja(4)
        self.assertEqual(tgapu.palaute(n.peli), "TURN ICE OFF")

        # Charge ja Ice pois, Wave pois
        n.peli.kirjoita("EquippedBeams", 0x000C)
        n.aja(2, "x")
        n.aja(4)
        self.assertEqual(tgapu.palaute(n.peli), "TURN WAVE ON")

        # Charge ja Ice pois, Wave päällä, mutta Spazer+Plasma ei yhdessä
        n.peli.kirjoita("EquippedBeams", 0x0005)
        n.aja(2, "x")
        n.aja(4)
        self.assertIn("AT BOOTS PRESS", tgapu.palaute(n.peli))


if __name__ == "__main__":
    unittest.main()
