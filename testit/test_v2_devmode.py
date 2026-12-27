"""Devmode ja vaikeutetut pomot: DIFFICULTY-rivi, taistelu täydellä kunnolla ja raivon aloitus suoraan."""
import unittest

from kierros import CROCOMIRE, DRAYGON, GOLDEN_TORIZO, KRAID, POMOT, SPORE_SPAWN, siirra
from test_devmode import (BOMB_TORIZO, BOTWOON, KUOLEMATON, PHANTOON, RAIVO, RIDLEY, VAIKEUS, odota_lista, pomolista,
                          taisteluun)
from test_v2_crocomire import LENTAA, OHJUS, osu, tila
from test_v2_golden_torizo import alakertaan

RAIVO_ALLE = {BOMB_TORIZO: 1000, SPORE_SPAWN: 700, KRAID: 1200, PHANTOON: 1400, DRAYGON: 2600, GOLDEN_TORIZO: 8000,
              BOTWOON: 1600, RIDLEY: 9000}  # asetukset.asm


class Vaikeat(unittest.TestCase):
    def raivo_alkaa(self, numero):
        peli = pomolista()
        taisteluun(peli, numero, VAIKEUS, KUOLEMATON, RAIVO)
        self.assertEqual((peli.lue("BR_Vaikea"), peli.lue("BR_Pomo")), (1, numero))
        if numero == GOLDEN_TORIZO:
            alakertaan(peli)
        if numero == DRAYGON:
            siirra(peli, 0x80, 0x1B0)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 2, 4000)
        self.assertEqual(peli.lue("Enemy_health"), RAIVO_ALLE[numero] - 1)
        peli.aja(120)
        self.assertEqual(peli.lue("V2_Vaihe"), 2, POMOT[numero][0])

    def test_bomb_torizo(self):
        self.raivo_alkaa(BOMB_TORIZO)

    def test_spore_spawn(self):
        self.raivo_alkaa(SPORE_SPAWN)

    def test_kraid(self):
        self.raivo_alkaa(KRAID)

    def test_phantoon(self):
        self.raivo_alkaa(PHANTOON)

    def test_botwoon(self):
        self.raivo_alkaa(BOTWOON)

    def test_draygon(self):
        self.raivo_alkaa(DRAYGON)

    def test_golden_torizo(self):
        self.raivo_alkaa(GOLDEN_TORIZO)

    def test_ridley(self):
        self.raivo_alkaa(RIDLEY)

    def test_crocomiren_raivo_alkaa_luurangosta(self):
        peli = pomolista()
        taisteluun(peli, CROCOMIRE, VAIKEUS, KUOLEMATON, RAIVO)
        vaihe = lambda: peli.lue("Crocomire_deathSequenceIndex")
        peli.aja_kunnes(lambda: vaihe() == 0x3E, 120)
        siirra(peli, 0x260, 0x9B)
        peli.aja_kunnes(lambda: vaihe() == 0x48, 1000)
        self.assertEqual((peli.lue("V2_Vaihe"), peli.lue("Enemy_health")), (2, 8000))
        peli.aja(300)
        self.assertEqual((vaihe(), peli.lue("Enemy_health")), (0x48, 8000))
        osu(peli, OHJUS, 9999)
        peli.aja_kunnes(lambda: tila(peli) == LENTAA, 900)
        osu(peli, OHJUS, 9999)
        odota_lista(peli)

    def test_ilman_raivoa_taistelu_alkaa_taydella_kunnolla(self):
        peli = pomolista()
        taisteluun(peli, KRAID, VAIKEUS)
        self.assertEqual((peli.lue("BR_Vaikea"), peli.lue("Enemy_health")), (1, 3000))


if __name__ == "__main__":
    unittest.main()
