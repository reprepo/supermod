"""Boss rushin kulku: ovien kohteet, kyvyt, energian ja ammusten säilyminen, kuolema ja tavallinen peli."""
import unittest

from ajuri import MUISTI_SRAM, Peli, rakenna
from kierros import (HALLI, KYVYT, TILA, aloita_kierros, huone, kaada_kraid, kaada_phantoon, kulje, odota_voitto,
                     tila, valikkoon)

ALKUTILA = {"Energy": 1499, "MaxEnergy": 1499, "ReserveEnergy": 400, "MaxReserveEnergy": 400,
            "Missiles": 230, "MaxMissiles": 230, "SuperMissiles": 50, "MaxSuperMissiles": 50,
            "PowerBombs": 50, "MaxPowerBombs": 50}
KRAIDIN_KYVYT = {"CollectedItems": 0x1104, "EquippedItems": 0x1104,        # Morph, Bombs, Hi-Jump
                 "CollectedBeams": 0x1004, "EquippedBeams": 0x1004}        # Charge, Spazer
PHANTOONIN_KYVYT = {"CollectedItems": 0x7105, "EquippedItems": 0x7105,     # + Varia, Speed, Grapple
                    "CollectedBeams": 0x1007, "EquippedBeams": 0x1007}     # + Ice, Wave


class Kierros(unittest.TestCase):
    def test_kraidista_hallin_kautta_phantooniin(self):
        peli = aloita_kierros()
        self.assertEqual(peli.lue("RoomPointer"), HALLI)
        self.assertEqual(tila(peli), ALKUTILA)
        self.assertEqual(tila(peli, KYVYT), KRAIDIN_KYVYT)
        self.assertEqual(peli.lue("BR_KelloKay"), 0)

        self.assertFalse(kulje(peli, "vasen", 200), "hallin vasen ovi ei saa aueta")
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "RoomHeader_Kraid"))
        self.assertEqual(tila(peli, KYVYT), KRAIDIN_KYVYT)
        self.assertEqual(peli.lue("BR_KelloKay"), 1)
        self.assertFalse(kulje(peli, "vasen", 200), "pomoa ei voi jättää kesken")

        kaada_kraid(peli)
        odota_voitto(peli, 1)
        # Tunnistettavat arvot: täyttö tai nollaus näkyisi heti.
        kulutettu = {"Energy": 700, "ReserveEnergy": 123, "Missiles": 101, "SuperMissiles": 22, "PowerBombs": 13}
        for nimi, arvo in kulutettu.items():
            peli.kirjoita(nimi, arvo)
        self.assertTrue(kulje(peli, "vasen"))
        self.assertEqual(peli.lue("RoomPointer"), HALLI)
        self.assertLess(peli.lue("SamusXPosition"), 0x80)      # vasemmassa reunassa, vaikka tultiin vasemmalle
        self.assertEqual(tila(peli), ALKUTILA | kulutettu)
        self.assertEqual(tila(peli, KYVYT), PHANTOONIN_KYVYT)
        self.assertEqual(peli.lue("BR_KelloKay"), 0)
        self.assertFalse(kulje(peli, "vasen", 200))

        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "RoomHeader_Phantoon"))
        self.assertEqual(tila(peli), ALKUTILA | kulutettu)
        self.assertEqual(tila(peli, KYVYT), PHANTOONIN_KYVYT)
        self.assertEqual(peli.lue("BR_Valmis"), 0)

        kaada_phantoon(peli)
        odota_voitto(peli, 2)
        self.assertEqual(peli.lue("BR_Valmis"), 1)
        self.assertEqual(peli.lue("BR_KelloKay"), 0)
        self.assertTrue(kulje(peli, "vasen", hyppien=True))     # ovi on lattiaa ylempänä
        self.assertEqual(peli.lue("RoomPointer"), HALLI)
        self.assertFalse(kulje(peli, "oikea", 400), "viimeisen pomon jälkeen ei ole seuraavaa")

    def test_kraidin_oikea_ovi_vie_halliin_ja_pois_kytketty_kyky_pysyy_poissa(self):
        peli = aloita_kierros()
        peli.kirjoita("EquippedItems", 0x1004)                 # Hi-Jump pois päältä
        kulje(peli, "oikea")
        kaada_kraid(peli)
        odota_voitto(peli, 1)
        peli.kirjoita("SamusXPosition", 0x1D0)                 # oikean oven viereen
        peli.kirjoita("SamusYPosition", 0x18B)
        peli.aja(120)
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), HALLI)
        self.assertEqual(peli.lue("SamusYPosition"), 0x8B)
        self.assertEqual(peli.lue("CollectedItems"), 0x7105)
        self.assertEqual(peli.lue("EquippedItems"), 0x7005)

    def test_kuolemasta_kierros_alkaa_alusta(self):
        peli = aloita_kierros()
        sram = bytes(peli._muistit[MUISTI_SRAM])
        kulje(peli, "oikea")
        kaada_kraid(peli)
        odota_voitto(peli, 1)
        kulje(peli, "vasen")
        kulje(peli, "oikea")
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 1)
        peli.aja_pelitilaan(0x1A)                              # Phantoonin liekit tappavat
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja_pelitilaan(8, hakkaa=("a",))
        self.assertEqual(peli.lue("RoomPointer"), HALLI)
        self.assertEqual(peli.lue("BR_Tila"), 1)
        self.assertEqual(peli.lue("BR_Pomo"), 0)
        self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))
        self.assertEqual(tila(peli), ALKUTILA)
        self.assertEqual(tila(peli, KYVYT), KRAIDIN_KYVYT)
        self.assertEqual(bytes(peli._muistit[MUISTI_SRAM]), sram, "kierros ei saa koskea tallennuksiin")

    def test_r_pohjassa_aloittaa_kierroksen(self):
        peli = Peli()
        valikkoon(peli)
        peli.paina("start")
        for _ in range(900):
            if peli.lue("GameState") == 8:
                break
            peli.aja(1, "r")
        self.assertEqual(peli.lue("RoomPointer"), HALLI)
        self.assertEqual(peli.lue("BR_Tila"), 1)


class TavallinenPeli(unittest.TestCase):
    SEURATTAVAT = ("GameState", "RoomPointer", "DoorPointer", "SamusXPosition", "SamusYPosition", "CREBitset",
                   "AreaIndex") + TILA + KYVYT

    def kulku(self, rom):
        """Laskeutumispaikalta ovesta seuraavaan huoneeseen ja takaisin."""
        peli = Peli(rom)
        peli.aloita_peli()
        jalki = [tila(peli, self.SEURATTAVAT)]
        peli.aja(240)
        lahto = peli.lue("RoomPointer")
        peli.kirjoita("SamusXPosition", 0x40)                  # vasemman reunan ovelle
        peli.kirjoita("SamusYPosition", 0x48B)
        peli.aja(120)
        jalki.append(tila(peli, self.SEURATTAVAT))
        for suunta in ("vasen", "oikea"):
            self.assertTrue(kulje(peli, suunta), peli.tilanne())
            peli.aja(30)
            jalki.append(tila(peli, self.SEURATTAVAT))
        self.assertNotEqual(jalki[2]["RoomPointer"], lahto)
        self.assertEqual(jalki[3]["RoomPointer"], lahto)
        return jalki

    def test_ovet_ja_samus_toimivat_kuten_alkuperaisessa(self):
        self.assertEqual(self.kulku(None), self.kulku(rakenna.ALKUP_ROM))

    def test_tallennus_toimii(self):
        """Tavallisen pelin intro tallentaa pelin Ceresin alussa, ja tallennus löytyy valikosta."""
        for rom in (None, rakenna.ALKUP_ROM):
            peli = Peli(rom)
            valikkoon(peli)
            ennen = bytes(peli._muistit[MUISTI_SRAM])
            peli.aja_pelitilaan(0x1E, hakkaa=("start",))
            peli.aja_pelitilaan(0x1F, 6, 7, 8, enintaan=20000, hakkaa=("start",))
            tulos = bytes(peli._muistit[MUISTI_SRAM])
            self.assertNotEqual(tulos, ennen)
            if rom is None:
                modin = tulos
        self.assertEqual(modin, tulos)


if __name__ == "__main__":
    unittest.main()
