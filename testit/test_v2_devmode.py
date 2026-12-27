"""Devmode ja vaikeutetut pomot: DIFFICULTY-rivi, taistelu täydellä kunnolla ja raivon aloitus suoraan."""
import unittest

from kierros import CROCOMIRE, DRAYGON, GOLDEN_TORIZO, KRAID, POMOT, SPORE_SPAWN, mother_brainin_toiseen_vaiheeseen, siirra
from test_devmode import (BOMB_TORIZO, BOTWOON, KUOLEMATON, MOTHER_BRAIN, PHANTOON, RAIVO, RIDLEY, VAIKEUS, kaynnista, odota_lista,
                          pomolista, taisteluun)
from test_v2_crocomire import LENTAA, OHJUS, osu, tila
from test_v2_golden_torizo import alakertaan

RAIVO_ALLE = {BOMB_TORIZO: 1000, SPORE_SPAWN: 700, KRAID: 1200, PHANTOON: 1400, DRAYGON: 3000, GOLDEN_TORIZO: 8000,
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


class Valo(unittest.TestCase):
    def varit(self, paikka, tavuja, *kytkimet):
        peli = pomolista()
        taisteluun(peli, MOTHER_BRAIN, *kytkimet)
        tavut = peli.lue_tavut(paikka, tavuja)
        return [int.from_bytes(tavut[k:k + 2], "little") for k in range(0, tavuja, 2)]

    def test_himmennetyt_varit_ovat_oikein_kun_huoneeseen_tullaan_ovesta(self):
        """Oven aikana keskeytys käyttää kertolaskurekistereitä, joten himmennys ei saa käyttää niitä."""
        kirkas = self.varit("TargetPalettes_BGP2", 0xC0)
        himmea = self.varit("V2_Varit", 0x180, VAIKEUS)
        for alku, valo in ((0, 8), (96, 3)):                                # taistelu ja raivo, asetukset.asm
            for n, vari in enumerate(kirkas):
                kerroin = 16 if n // 16 + 2 in (4, 5) else valo             # MB_Kirkkaat
                odotettu = sum((vari >> k & 31) * kerroin // 16 << k for k in (0, 5, 10))
                self.assertEqual(himmea[alku + n], odotettu, f"valo {valo}, paletti {n // 16 + 2}, väri {n % 16}")


class UusiYritys(unittest.TestCase):
    """Kuolema kesken raivon ja heti uusi taistelu samaa pomoa vastaan: mikään ei saa jäädä edellisestä."""

    def raivoon(self, peli, numero):
        def ehto():
            peli.kirjoita("Energy", 1499)
            return peli.lue("V2_Vaihe") == 2
        if numero == GOLDEN_TORIZO:
            alakertaan(peli)
        if numero == DRAYGON:
            siirra(peli, 0x80, 0x1B0)
        if numero == CROCOMIRE:
            siirra(peli, 0x260, 0x9B)
        if numero == MOTHER_BRAIN:
            mother_brainin_toiseen_vaiheeseen(peli)
        peli.aja_kunnes(ehto, 4000)
        for _ in range(400):                                    # raivo alkaa hiljaa, ja musiikki palaa valon mukana
            peli.kirjoita("Energy", 1499)
            peli.aja(1)
        return self.musiikki(peli)

    def musiikki(self, peli):
        return peli.lue("MusicDataIndex"), peli.lue("MusicTrackIndex")

    def alku(self, peli):
        return {nimi: peli.lue(nimi) for nimi in ("BR_Vaikea", "V2_Vaihe", "Enemy_health", "MusicTrackIndex", "RoomPointer", "Energy",
                                                 "GameState")}

    def uudestaan(self, numero):
        peli = pomolista()
        taisteluun(peli, numero, VAIKEUS, RAIVO)
        odotettu = self.alku(peli)
        raivon_musiikki = self.raivoon(peli, numero)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        self.assertLess(odota_lista(peli), 90)
        peli.aja(60)
        kaynnista(peli)
        self.assertEqual(self.alku(peli), odotettu)
        self.assertEqual(self.raivoon(peli, numero), raivon_musiikki)


for _numero, _pomo in enumerate(POMOT):
    setattr(UusiYritys, f"test_{_numero + 1:02}_{_pomo[0]}", lambda self, numero=_numero: self.uudestaan(numero))


if __name__ == "__main__":
    unittest.main()
