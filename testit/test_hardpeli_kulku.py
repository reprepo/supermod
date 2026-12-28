"""HARD-pomojen tavallinen peli pomojen välissä: tallennus aluksella, pomohuoneiden kaikki ovet ja pako loppuun asti."""
import unittest

from ajuri import Peli
from hardpeliapu import pelissa, pomon_luokse, siirry_ovesta
from kierros import (BOMB_TORIZO, DRAYGON, GOLDEN_TORIZO, KRAID, MOTHER_BRAIN, POMOT, SPORE_SPAWN, huone,
                     kaada, kulje, siirra, voitettu)

BOTWOON, RIDLEY = 5, 8
LOPPU = 0x27                                    # GameState: lopputekstit
LASKEUTUMISPAIKAN_OVI = 0x40, 0x48B             # vasemmalta tultaessa
PAKO = (*((f"TourianEscape{n}",) * 2 for n in range(1, 5)), ("Climb", "Climb_2"), ("Parlor", "Parlor_2"),
        ("LandingSite", "LandingSite_3"))       # huone ja sen tila, kun pommi on viritetty
PAON_OVET = ("TourianEscape1_1", "TourianEscape2_1", "TourianEscape3_1", "TourianEscape4_1", "Climb_0", "Parlor_1")


def alukselle(peli):
    """Laskeutumispaikalla: Samus aluksen katolle ja sisään."""
    siirra(peli, 0x480, 0x440, askel=16)
    peli.aja(60)
    peli.paina("alas")


def tallenna_aluksella(peli):
    ennen = peli.sram()
    alukselle(peli)
    peli.aja_kunnes(lambda: peli.sram() != ennen, 1500, "a")
    peli.aja(400)


def lataa(sram):
    """Konsoli käynnistetään uudestaan ja tallennuspaikan A peliä jatketaan."""
    peli = Peli()
    peli.kirjoita_tavut(0x700000, sram)
    peli.asetusvalikkoon()
    peli.aja(8)
    peli.paina("start")
    peli.aja_pelitilaan(6, hakkaa=("start",))                   # kartalta valitaan tallennuspaikka
    peli.aja_pelitilaan(8)
    peli.aja(200)
    return peli


class Tallennus(unittest.TestCase):
    def test_tallennus_aluksella_pomojen_valissa(self):
        """Voitettu pomo pysyy voitettuna ja tavallisena, ja seuraava pomo on HARD. Toistuu kahdella pomolla peräkkäin."""
        peli = pelissa(1)
        voitetut = []
        for numero in (BOMB_TORIZO, KRAID):
            pomon_luokse(numero, peli=peli)
            self.assertEqual(peli.lue("BR_Vaikea"), 1)
            kaada(peli, numero)
            voitetut.append(numero)
            peli.aja(300)
            siirry_ovesta(peli, "Door_Parlor_1", *LASKEUTUMISPAIKAN_OVI)
            self.assertEqual(peli.lue("BR_Vaikea"), 0)
            tallenna_aluksella(peli)
            peli = lataa(peli.sram())
            self.assertEqual((peli.lue("RoomPointer"), peli.lue("V2_PeliValinta"), peli.lue("BR_Vaikea"), peli.lue("BR_Tila")),
                             (huone(peli, "RoomHeader_LandingSite"), 1, 0, 0))
            self.assertEqual([n for n in range(len(POMOT)) if voitettu(peli, n)], voitetut)
        pomon_luokse(KRAID, peli=peli)
        self.assertEqual(peli.lue("BR_Vaikea"), 0, "voitettu pomo on poissa")
        siirry_ovesta(peli, "Door_Kraid_0", 0x1D0, 0x18B)
        pomon_luokse(RIDLEY, peli=peli)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)


class Ovet(unittest.TestCase):
    """Test_hardpeli kulkee ulos yhdestä ovesta. Tässä kuljetaan toisesta."""

    def ovi(self, numero, paikka, suunta, kohde):
        peli = pomon_luokse(numero)
        kaada(peli, numero)
        peli.aja(400)
        if paikka:                                                  # leijuu oven edessä: matka sinne ei kuulu testiin
            siirra(peli, *paikka, askel=16)
            huone_ = peli.lue("RoomPointer")
            for ruutu in range(600):
                if peli.lue("GameState") != 8:
                    break
                peli.kirjoita("SamusYPosition", paikka[1])
                peli.kirjoita("SamusYSpeed", 0)
                peli.aja(1, suunta, *(("x",) if ruutu % 8 < 4 else ()))
            peli.aja_pelitilaan(8)
            self.assertNotEqual(peli.lue("RoomPointer"), huone_, "ovi ei aukea")
        else:
            self.assertTrue(kulje(peli, suunta, 1500, hyppien=True), peli.tilanne())
        self.assertEqual((peli.lue("RoomPointer"), peli.lue("BR_Vaikea")), (huone(peli, "RoomHeader_" + kohde), 0))

    def test_kraid(self):
        self.ovi(KRAID, None, "oikea", "VariaSuit")

    def test_botwoon(self):
        self.ovi(BOTWOON, None, "oikea", "BotwoonETank")

    def test_draygon(self):
        self.ovi(DRAYGON, (0x1C8, 0x78), "oikea", "ThePrecious")

    def test_golden_torizo(self):
        self.ovi(GOLDEN_TORIZO, (0x38, 0x78), "vasen", "AcidStatue")

    def test_ridley(self):
        self.ovi(RIDLEY, (0xC8, 0x78), "oikea", "LNFarming")

    def test_spore_spawn(self):
        self.ovi(SPORE_SPAWN, (0xC8, 0x78), "oikea", "SporeSpawnSuper")


class Pako(unittest.TestCase):
    def pako(self, vaikea):
        """Mother Brainin kuolemasta aluksella pois. Huoneiden tilat ovat pelin omat pakotilat."""
        peli = pomon_luokse(MOTHER_BRAIN, vaikea)
        kaada(peli, MOTHER_BRAIN)
        peli.aja_kunnes(lambda: peli.lue("TimerStatus"), 3000)
        self.assertTrue(kulje(peli, "vasen", 1500, hyppien=True), peli.tilanne())
        for (nimi, tila), ovi in zip(PAKO, (*PAON_OVET, None)):
            with self.subTest(nimi):
                self.assertEqual(peli.lue("RoomPointer"), huone(peli, "RoomHeader_" + nimi))
                self.assertEqual(peli.lue("RoomStatePointer"), peli.osoite("RoomState_" + tila) & 0xFFFF)
                self.assertEqual((peli.lue("BR_Vaikea"), peli.lue("BR_Tila")), (0, 0))
                peli.aja(60)
                self.assertNotEqual(peli.lue("TimerStatus"), 0, "aika käy")
                self.assertTrue(peli.lue("HyperBeam"))
            if ovi:
                siirry_ovesta(peli, "Door_" + ovi, *(LASKEUTUMISPAIKAN_OVI if nimi == "Parlor" else ()))
        alukselle(peli)
        peli.aja_pelitilaan(0x26, enintaan=3000)
        peli.aja_pelitilaan(LOPPU, enintaan=3000)
        peli.aja(1200)
        self.assertEqual(peli.lue("GameState"), LOPPU)
        laskuri = peli.lue("NMI_FrameCounter")
        peli.aja(5)
        self.assertNotEqual(peli.lue("NMI_FrameCounter"), laskuri, "lopputekstit pyörivät")

    def test_hard(self):
        self.pako(1)

    def test_normal(self):
        self.pako(0)


if __name__ == "__main__":
    unittest.main()
