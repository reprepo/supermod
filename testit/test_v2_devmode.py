"""Devmode ja vaikeutetut pomot: DIFFICULTY-rivi, taistelu täydellä kunnolla ja raivon aloitus suoraan."""
import unittest

from kierros import CROCOMIRE, DRAYGON, GOLDEN_TORIZO, KRAID, POMOT, SPORE_SPAWN, mother_brainin_toiseen_vaiheeseen, siirra
from test_devmode import (BOMB_TORIZO, BOTWOON, KUNTO, KUOLEMATON, MOTHER_BRAIN, PHANTOON, RAIVO, RIDLEY, VAIKEUS, kaynnista, odota_lista,
                          pomolista, taisteluun)
from test_v2_crocomire import LENTAA, OHJUS, osu, tila
from test_v2_golden_torizo import BOMBIN_KUNTO, alakertaan
from test_valikko import hud

RAIVO_ALLE = {BOMB_TORIZO: 1000, SPORE_SPAWN: 500, KRAID: 1200, PHANTOON: 1400, DRAYGON: 3000, GOLDEN_TORIZO: 16001,
              BOTWOON: 1600, RIDLEY: 9000}  # asetukset.asm


def raivon_paikalle(peli, numero):
    """Vie Samuksen paikkaan ja pomon vaiheeseen, jossa raivosta aloitettu taistelu lähtee käyntiin."""
    if numero == GOLDEN_TORIZO:
        alakertaan(peli)
    if numero == DRAYGON:
        siirra(peli, 0x80, 0x1B0)
    if numero == CROCOMIRE:
        siirra(peli, 0x260, 0x9B)
    if numero == MOTHER_BRAIN:
        mother_brainin_toiseen_vaiheeseen(peli)


class Vaikeat(unittest.TestCase):
    def raivo_alkaa(self, numero):
        peli = pomolista()
        taisteluun(peli, numero, VAIKEUS, KUOLEMATON, RAIVO)
        self.assertEqual((peli.lue("BR_Vaikea"), peli.lue("BR_Pomo")), (1, numero))
        raivon_paikalle(peli, numero)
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


class GoldenTorizo(unittest.TestCase):
    def test_nakyva_kunto_on_sen_johon_viimeksi_osui(self):
        peli = pomolista()
        taisteluun(peli, GOLDEN_TORIZO, VAIKEUS, KUOLEMATON, KUNTO)
        peli.aja(5)
        bomb = peli.osoite("Enemy_health") + 0x40
        self.assertEqual((hud(peli, 2), peli.lue(bomb)), ("16000 ", BOMBIN_KUNTO))
        alakertaan(peli)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 1, 1500)
        for vihollinen, kunto in ((1, 1500), (0, 12000)):
            peli.kirjoita(peli.osoite("Enemy_health") + 0x40 * vihollinen, kunto)
            peli.kirjoita(peli.osoite("Enemy_flashTimer") + 0x40 * vihollinen, 4)      # osuma väläyttää
            peli.aja(3)
            self.assertEqual(hud(peli, 2), f"{kunto:5} ")
        peli.kirjoita("Enemy_health", 0)                        # Golden Torizo kuoli: jäljellä on Bomb Torizo
        peli.aja(3)
        self.assertEqual(hud(peli, 2), " 1500 ")

    def test_raivosta_aloitettaessa_bomb_torizo_on_jo_kuollut(self):
        peli = pomolista()
        taisteluun(peli, GOLDEN_TORIZO, VAIKEUS, KUOLEMATON, RAIVO)
        peli.aja(5)
        self.assertEqual(peli.lue(peli.osoite("Enemy_ID") + 0x40), 0)
        self.assertEqual(peli.lue("Enemy_health"), 16000)

    def test_uudessa_yrityksessa_molemmat_ovat_taas_kunnossa(self):
        peli = pomolista()
        taisteluun(peli, GOLDEN_TORIZO, VAIKEUS)
        bomb = [peli.osoite("Enemy_" + nimi) + 0x40 for nimi in ("ID", "health", "XPosition", "properties")]
        alku = [peli.lue(paikka) for paikka in bomb]
        alakertaan(peli)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 1, 1500)
        peli.kirjoita(bomb[1], 0)                               # Bomb Torizo kuolee, ja Samus heti sen jälkeen
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 2, 10)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        odota_lista(peli)
        peli.aja(60)
        kaynnista(peli)
        self.assertEqual([peli.lue(paikka) for paikka in bomb], alku)
        self.assertEqual((peli.lue("V2_Vaihe"), peli.lue("V2_GT_Loppuneet"), peli.lue("Enemy_health")), (0, 0, 16000))


class UusiYritys(unittest.TestCase):
    """Kuolema kesken raivon ja heti uusi taistelu samaa pomoa vastaan: mikään ei saa jäädä edellisestä."""

    def raivoon(self, peli, numero):
        def ehto():
            peli.kirjoita("Energy", 1499)
            return peli.lue("V2_Vaihe") == 2
        raivon_paikalle(peli, numero)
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
