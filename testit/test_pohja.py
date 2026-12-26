"""Pohja: patch, käynnistys ja modin RAM-lohko."""
import tempfile
import unittest
from pathlib import Path

from ajuri import Peli, rakenna, rakennettu_modi


class Patch(unittest.TestCase):
    def test_bps_tuottaa_rakennetun_romin(self):
        rom = rakennettu_modi()
        with tempfile.TemporaryDirectory() as kansio:
            tulos = Path(kansio) / "tulos.sfc"
            rakenna.aja(rakenna.FLIPS, "--apply", rakenna.BPS, rakenna.ALKUP_ROM, tulos)
            self.assertEqual(tulos.read_bytes(), rom.read_bytes())

    def test_alkuperainen_rom_on_koskematon(self):
        rakennettu_modi()
        self.assertEqual(rakenna.sha1(rakenna.ALKUP_ROM), rakenna.ALKUP_SHA1)


class Kaynnistys(unittest.TestCase):
    def test_tavallinen_peli_kaynnistyy(self):
        peli = Peli()
        peli.aloita_peli()
        self.assertEqual(peli.lue("RoomPointer"), 0x91F8)  # laskeutumispaikka
        self.assertEqual(peli.lue("Energy"), 99)
        peli.aja(420)  # Samus ilmestyy aluksen päälle eikä vielä tottele
        self.assertGreater(len(peli.kuva().getcolors(65536)), 20)
        x = peli.lue("SamusXPosition")
        peli.aja(60, "vasen")
        self.assertNotEqual(peli.lue("SamusXPosition"), x)

    def test_modin_ram_nollataan_ja_sailyy_valikoiden_yli(self):
        peli = Peli()
        self.assertNotEqual(peli.lue_tavut("BR_Tila", 0x300), bytes(0x300))  # ydin täyttää RAMin roskalla
        peli.aja_pelitilaan(1)
        self.assertEqual(peli.lue_tavut("BR_Tila", 0x300), bytes(0x300))
        merkki = bytes(range(1, 256)) * 3 + bytes(3)
        peli.kirjoita_tavut("BR_Tila", merkki)
        # Kun muuttujilla on merkitys, roska voi muuttaa peliä: varsinaiset muuttujat jätetään nollaksi.
        peli.kirjoita_tavut("BR_Tila", bytes(16))
        peli.aloita_peli()
        self.assertEqual(peli.lue_tavut("BR_Tila", 0x300), bytes(16) + merkki[16:])


class Ajuri(unittest.TestCase):
    def test_tilan_lataus_palauttaa_pelin(self):
        peli = Peli()
        peli.aja_pelitilaan(4, hakkaa=("start",))
        peli.aja(30)
        tila, kuva = peli.tallenna(), peli.lue_tavut(0x7E0000, 0x2000)
        peli.aja(120, "alas")
        self.assertNotEqual(peli.lue_tavut(0x7E0000, 0x2000), kuva)
        peli.lataa(tila)
        self.assertEqual(peli.lue_tavut(0x7E0000, 0x2000), kuva)


if __name__ == "__main__":
    unittest.main()
