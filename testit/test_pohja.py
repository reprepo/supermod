"""Pohja: patch, käynnistys ja modin RAM-lohko."""
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

import aja
from ajuri import Peli, Symbolit, rakenna, rakennettu_modi
from kierros import kierros_valikosta, samus_ohjattavissa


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


class Tyokalut(unittest.TestCase):
    def test_keskeytys_ei_aja_jonossa_olevia_testeja(self):
        aloitetut = []

        def testi(nimi):
            aloitetut.append(nimi)
            if len(aloitetut) == 1:
                raise KeyboardInterrupt         # Ctrl-C ensimmäisen testin aikana
            time.sleep(0.2)
            return True, 0.2, ""

        with mock.patch.object(aja, "aja_testi", testi), self.assertRaises(KeyboardInterrupt):
            for _ in aja.aja_rinnan([str(n) for n in range(10)], 1):
                pass
        self.assertLess(len(aloitetut), 4)

    def test_vajaa_alkutila_tehdaan_uudestaan(self):
        with tempfile.TemporaryDirectory() as kansio, mock.patch("ajuri.ALUT", Path(kansio)):
            def alkuruutuun(peli):
                peli.aja(5)

            Peli().alkuun(alkuruutuun)
            tiedosto, = Path(kansio).iterdir()
            ehja = tiedosto.read_bytes()
            for vajaa in (b"", ehja[:1000]):
                tiedosto.write_bytes(vajaa)
                peli = Peli()
                peli.alkuun(alkuruutuun)
                self.assertEqual(peli.ruutu, 5)
                self.assertEqual(len(tiedosto.read_bytes()), len(ehja))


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
        peli.kirjoita("Dev_Tila", 0)                # nämäkin nollaa asetusvalikko
        peli.kirjoita("TG_Tila", 0)
        merkki = peli.lue_tavut("BR_Tila", 0x300)
        peli.aloita_peli()
        self.assertEqual(peli.lue_tavut("BR_Tila", 0x300), merkki)


class IntroOhitus(unittest.TestCase):
    def _introon(self, peli, hard=False):
        peli.asetusvalikkoon()
        if hard:
            peli.paina("oikea")
            self.assertEqual(peli.lue("V2_PeliValinta"), 1)
        peli.paina("a")
        peli.aja_pelitilaan(0x1E)
        peli.aja(60)
        self.assertEqual(peli.lue("GameState"), 0x1E)

    def test_start_ohittaa_alkuintron_laskeutumispaikalle(self):
        peli = Peli()
        peli.asetusvalikkoon()
        # Varmistetaan myös, että pelaajan näppäinasetukset palautuvat (intro vaihtaa ne oletuksiin).
        peli.kirjoita("ShotBinding", 0x0080)
        peli.kirjoita("JumpBinding", 0x0040)
        peli.paina("a")
        peli.aja_pelitilaan(0x1E)
        peli.aja(60)
        self.assertEqual(peli.lue("GameState"), 0x1E)
        peli.paina("start")
        peli.aja_pelitilaan(8, enintaan=600)
        self.assertEqual(peli.lue("RoomPointer"), 0x91F8)          # Crateria Landing Site
        self.assertEqual(peli.lue("AreaIndex"), 0)
        self.assertEqual(peli.lue("Energy"), 99)
        self.assertEqual(peli.lue("MaxEnergy"), 99)
        self.assertEqual(peli.lue("Missiles"), 0)
        self.assertEqual(peli.lue("MaxMissiles"), 0)
        self.assertEqual(peli.lue("SRAMMirror_LoadingGameState"), 5)
        self.assertTrue(peli.lue("SRAMMirror_UsedSaveStationsElevators") & 1)
        self.assertEqual(peli.lue("ShotBinding"), 0x0080)
        self.assertEqual(peli.lue("JumpBinding"), 0x0040)
        peli.aja(420)
        self.assertGreater(len(peli.kuva().getcolors(65536)), 20)
        x = peli.lue("SamusXPosition")
        peli.aja(60, "vasen")
        self.assertNotEqual(peli.lue("SamusXPosition"), x)

    def test_ilman_startia_intro_jatkuu_normaalisti(self):
        peli = Peli()
        self._introon(peli)
        peli.paina("a")
        peli.aja(120)
        self.assertEqual(peli.lue("GameState"), 0x1E)

    def test_hard_tavallinen_peli_sailyy_ja_tallentuu_ohituksessa(self):
        peli = Peli()
        self._introon(peli, hard=True)
        peli.paina("start")
        peli.aja_pelitilaan(8, enintaan=600)
        self.assertEqual(peli.lue("V2_PeliValinta"), 1)
        self.assertEqual(peli.lue("RoomPointer"), 0x91F8)
        # Tallennuspaikka 0 on merkitty HARDiksi SRAMiin ($701330 = tarkistussumma ^ $4844).
        summa = peli.lue("SRAM_Checksum0")
        self.assertEqual(peli.lue(0x701330), summa ^ 0x4844)
        self.assertEqual(peli.lue(0x701332), (summa ^ 0x4844) ^ 0xFFFF)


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

    def test_kuva_ei_vaikuta_pelin_kulkuun(self):
        tilat = []
        for kuvia in (False, True):
            peli = Peli()
            peli.alkuun(kierros_valikosta)
            for ruutu in range(300):
                peli.aja(1, "oikea", *(("x",) if ruutu % 8 < 4 else ()))
                if kuvia and ruutu % 3 == 0:
                    peli.kuva()
            tilat.append(peli.tallenna())
        self.assertTrue(tilat[0] == tilat[1])

    def test_tallennettu_alku_on_sama_kuin_alusta_ajettu(self):
        for alku, rom in ((Peli.aloita_peli, None), (samus_ohjattavissa, None), (kierros_valikosta, None),
                          (Peli.aloita_peli, rakenna.ALKUP_ROM), (samus_ohjattavissa, rakenna.ALKUP_ROM)):
            with self.subTest(alku.__name__, rom=rom):
                Peli(rom).alkuun(alku)                          # nyt tallennus on varmasti olemassa
                ladattu = Peli(rom)
                ladattu.alkuun(alku)
                tila, ruutu = ladattu.tallenna(), ladattu.ruutu
                ajettu = Peli(rom)
                alku(ajettu)
                self.assertEqual(ajettu.ruutu, ruutu)
                self.assertTrue(ajettu.tallenna() == tila)

    def test_vanha_alku_ei_kelpaa_uudelle_romille(self):
        with tempfile.TemporaryDirectory() as kansio, mock.patch("ajuri.ALUT", Path(kansio) / "alut"):
            rom = Path(kansio) / "koe.sfc"
            data = bytearray(rakennettu_modi().read_bytes())
            rom.write_bytes(data)
            ajot = []

            def alku(peli):
                ajot.append(peli)
                peli.aja(5)

            for _ in range(2):
                Peli(rom).alkuun(alku)
            self.assertEqual(len(ajot), 1)
            data[-1] ^= 1
            rom.write_bytes(data)
            Peli(rom).alkuun(alku)
            self.assertEqual(len(ajot), 2)
            self.assertEqual(len(list((Path(kansio) / "alut").iterdir())), 1, "vanha tallennus poistetaan")

    def test_nimet_loytyvat_kuten_rakennuksessa(self):
        rakennettu_modi()
        for polku in (rakenna.SYM, rakenna.ALKUP_SYM):
            kaikki, haku = rakenna.lue_symbolit(polku), Symbolit(polku)
            for nimi in sorted(kaikki)[::max(1, len(kaikki) // 100)]:
                self.assertEqual(haku[nimi], kaikki[nimi], nimi)
                self.assertEqual(haku[nimi.replace(".", "_")], kaikki[nimi], nimi)
        self.assertIsNone(haku.get("Olematon_nimi"))
        with self.assertRaises(KeyError):
            haku["Olematon_nimi"]


if __name__ == "__main__":
    unittest.main()
