"""Uudet huoneet pelissä: lataus, hallin vaiheet, ovet ja valo."""
import unittest

from huoneapu import PELAAMINEN, HuonePeli, huoneet


def lue_kartta(nimi):
    return huoneet.lue_kartta(huoneet.KARTAT / f"{nimi}.txt")


class Huoneet(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.peli = HuonePeli()

    def tarkista_kentta(self, nimi, ohita=()):
        """Pelin purkama kenttä on sama kuin tekstikartta. PLM:n muuttamat laatat (oven luukku) ohitetaan."""
        kartta = lue_kartta(nimi)
        data = kartta.data()
        koko = int.from_bytes(data[:2], "little")
        laatat, bts = self.peli.kentta(koko)
        leveys = kartta.laattoja[0]
        erot = [(k % leveys, k // leveys) for k in range(koko // 2)
                if laatat[2 * k:2 * k + 2] != data[2 + 2 * k:4 + 2 * k] or bts[k] != data[2 + koko + k]]
        self.assertEqual([e for e in erot if e not in ohita], [])
        tausta = self.peli.lue_tavut("CustomBackground", koko)
        self.assertEqual(tausta, data[2 + koko * 3 // 2:])

    VASEN_LUUKKU = tuple((1, y) for y in range(6, 10))

    def test_hallin_vaihe_ja_valo_tulevat_voitoista(self):
        kirkkaudet = []
        for voitot, vaihe in enumerate((1, 1, 2, 2, 3, 3, 3, 4, 4), 1):
            with self.subTest(voitot=voitot):
                self.peli.mene("Ovi_HuoneHalli", voitot)
                self.assertTrue(self.peli.on_huoneessa("Huone_Halli"))
                self.assertEqual(self.peli.lue("RoomStatePointer"), self.peli.osoite(f"Tila_Halli_{vaihe}") & 0xFFFF)
                self.tarkista_kentta(f"halli_{vaihe}", self.VASEN_LUUKKU)
                kirkkaudet.append(self.peli.lue("Huone_ValoNyt"))
        self.assertEqual(kirkkaudet, [16, 14, 13, 11, 15, 13, 11, 11, 8])

    def test_ylisuuri_voittomaara_ei_riko_hallia(self):
        self.peli.mene("Ovi_HuoneHalli", 10)
        self.assertEqual(self.peli.lue("RoomStatePointer"), self.peli.osoite("Tila_Halli_4") & 0xFFFF)

    def test_ovet_vievat_huoneesta_toiseen(self):
        peli = self.peli
        peli.mene_aloitukseen()
        self.assertTrue(peli.on_huoneessa("Huone_Aloitus"))
        self.tarkista_kentta("aloitus")
        for huone in ("Huone_Halli", "Huone_Kaytava", "Huone_Tulos"):
            peli.kulje_oikealle(huone)
            peli.aja(60)
            self.assertLess(peli.lue("SamusXPosition"), 0x80, huone)    # oven sisäpuolella, ei seinässä
            self.assertGreaterEqual(peli.lue("SamusXPosition"), 0x20, huone)

    def test_vasen_ovi_ei_aukea(self):
        for ovi, huone in (("Ovi_HuoneHalli", "Huone_Halli"), ("Ovi_HuoneKaytava", "Huone_Kaytava"), ("Ovi_HuoneTulos", "Huone_Tulos")):
            with self.subTest(huone):
                self.peli.mene(ovi, 1)
                for _ in range(6):
                    self.peli.aja(4, "vasen", "x")
                    self.peli.aja(20, "vasen")
                self.assertTrue(self.peli.on_huoneessa(huone))
                self.assertGreaterEqual(self.peli.lue("SamusXPosition"), 0x20)

    def test_kaytava_pimenee_kameran_mukana(self):
        self.peli.mene("Ovi_HuoneKaytava", 9)
        self.tarkista_kentta("kaytava", self.VASEN_LUUKKU)
        kirkkaudet = [self.peli.lue("Huone_ValoNyt")]
        for x in (0x190, 0x290, 0x3A0):
            self.peli.kavele_oikealle(x)
            kirkkaudet.append(self.peli.lue("Huone_ValoNyt"))
        self.assertEqual(kirkkaudet, [10, 7, 5, 3])
        # Himmennys koskee paletteja 4-6: ovet, lamput ja HUD säilyvät täysinä.
        varit = self.peli.lue_tavut("Palettes", 0x100)
        taydet = self.peli.lue_tavut("TargetPalettes_BGP0", 0x100)
        self.assertEqual(varit[0xE0:0x100], taydet[0xE0:0x100])
        self.assertLess(sum(varit[0xA0:0xC0]), sum(taydet[0xA0:0xC0]))

    def test_tuloshuoneen_valo_palaa_vasta_keskella(self):
        self.peli.mene("Ovi_HuoneTulos", 9)
        self.tarkista_kentta("tulos", self.VASEN_LUUKKU)
        self.peli.aja(200)
        self.assertEqual(self.peli.lue("Huone_ValoNyt"), 4)
        self.assertEqual(self.peli.lue("MusicTrackIndex"), 0)
        self.assertEqual(self.peli.lue("BR_Valmis"), 0)
        self.peli.aja(80, "oikea")
        self.peli.aja(150)
        self.assertEqual(self.peli.lue("Huone_ValoNyt"), 16)
        self.assertEqual(self.peli.lue("MusicTrackIndex"), 5)
        self.assertEqual(self.peli.lue("BR_Valmis"), 2)     # lupa näyttää tulokset
        # Täysi kirkkaus on laataston oma paletti eikä pyöristetty versio siitä.
        self.assertEqual(self.peli.lue_tavut(self.peli.osoite("Palettes") + 0x80, 0x60), self.peli.lue_tavut("Huone_Varit", 0x60))

    def test_halli_valkkyy_vain_neljalla_voitolla(self):
        for voitot in (3, 4, 8):
            self.peli.mene("Ovi_HuoneHalli", voitot)
            nahdyt = set()
            for _ in range(300):
                self.peli.aja(1)
                nahdyt.add(self.peli.lue("Huone_ValoNyt"))
            self.assertEqual(nahdyt, {3: {13}, 4: {11, 7, 8}, 8: {11}}[voitot])

    def tauko(self):
        self.peli.paina("start", pohjassa=8)
        self.peli.aja_pelitilaan(0x0F, enintaan=200)    # karttaruutu
        self.peli.aja(60)
        self.peli.paina("start", pohjassa=8)
        self.peli.aja_pelitilaan(PELAAMINEN, enintaan=300)

    def xray(self):
        self.peli.kirjoita("SelectedHUDItem", 5)
        self.peli.aja(5)
        self.peli.aja(50, "b")
        self.assertEqual(self.peli.lue("TimeIsFrozenFlag"), 1)
        self.peli.aja(60)
        self.assertEqual(self.peli.lue("TimeIsFrozenFlag"), 0)

    def power_bomb(self):
        for _ in range(2):
            self.peli.paina("alas", pohjassa=6, jalkeen=20)
        self.peli.kirjoita("SelectedHUDItem", 3)
        self.peli.aja(5)
        self.peli.paina("x", pohjassa=6)
        self.assertEqual(self.peli.lue("PowerBombs"), 9)
        self.peli.aja(440)

    def test_tauko_xray_ja_power_bomb_eivat_sotke_muuttuvaa_valoa(self):
        for ovi, voitot, valmis in (("Ovi_HuoneTulos", 9, 16), ("Ovi_HuoneHalli", 4, 11)):
            self.peli.mene(ovi, voitot)
            for nimi in ("CollectedItems", "EquippedItems"):
                self.peli.kirjoita(nimi, 0xF104)                    # mukana Morph Ball ja X-Ray
            self.peli.kirjoita("PowerBombs", 10)
            self.peli.kirjoita("MaxPowerBombs", 10)
            if voitot == 9:
                self.peli.aja_kunnes(lambda: self.peli.lue("Huone_ValoNyt") >= 6, 300, "oikea")
            else:
                self.peli.aja(12, "oikea")
                self.peli.aja_kunnes(lambda: self.peli.lue("Huone_ValoNyt") == 7, 300)
            self.peli.aja(1)
            kesken = self.peli.tallenna()
            for tehoste in (self.tauko, self.xray, self.power_bomb):
                with self.subTest(ovi, tehoste=tehoste.__name__):
                    self.peli.lataa(kesken)
                    tehoste()
                    self.peli.aja_kunnes(lambda: self.peli.lue("Huone_ValoNyt") == valmis, 300)
                    self.peli.aja(2)
                    varit = [int.from_bytes(self.peli.lue_tavut("Huone_Varit", 96)[k:k + 2], "little") for k in range(0, 96, 2)]
                    odotettu = b"".join(sum(((v >> s & 31) * valmis // 16) << s for s in (0, 5, 10)).to_bytes(2, "little")
                                        for v in varit)
                    self.assertEqual(self.peli.lue_tavut(self.peli.osoite("Palettes") + 0x80, 96), odotettu)


if __name__ == "__main__":
    unittest.main()
