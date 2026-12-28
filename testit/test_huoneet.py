"""Uudet huoneet pelissä: lataus, ovet, musiikki ja valo."""
import unittest

from huoneapu import PELAAMINEN, VALIHUONEITA, HuonePeli, huoneet, vali_kartta, vali_ovi_y, vali_tiedot
from kierros import siirra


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

    def tarkista_valo(self, kirkkaus):
        """Laataston paletit 4-6 ovat ruudulla täsmälleen annetussa kirkkaudessa (0-16)."""
        tavut = self.peli.lue_tavut("Huone_Varit", 96)
        varit = [int.from_bytes(tavut[k:k + 2], "little") for k in range(0, 96, 2)]
        odotettu = b"".join(sum(((v >> s & 31) * kirkkaus // 16) << s for s in (0, 5, 10)).to_bytes(2, "little") for v in varit)
        self.assertTrue(any(varit))
        self.assertEqual(self.peli.lue_tavut(self.peli.osoite("Palettes") + 0x80, 96), odotettu)

    def test_valihuone_tulee_voitoista(self):
        """Jokaisella välihuoneella on oma kenttänsä, valonsa ja musiikkinsa."""
        for n in range(1, VALIHUONEITA + 1):
            with self.subTest(n=n):
                tiedot, _ = vali_tiedot(n)
                self.peli.mene_valiin(n)
                self.assertTrue(self.peli.on_huoneessa(f"Huone_Vali_{n}"))
                self.assertEqual(self.peli.lue("BR_Valihuone"), n)
                self.assertEqual(self.peli.lue("RoomStatePointer"), self.peli.osoite(f"Tila_Vali_{n}") & 0xFFFF)
                rivi = next(y for puoli, y, _ in vali_kartta(n).ovien_paikat if puoli == "vasen")
                self.tarkista_kentta(f"vali_{n}", [(1, y) for y in range(rivi, rivi + 4)])
                self.assertEqual(self.peli.lue("Huone_ValoNyt"), int(tiedot.get("valo", ["16"])[0]))
                self.tarkista_valo(self.peli.lue("Huone_ValoNyt"))
                self.peli.aja(60)                               # musiikki vaihtuu jonosta viiveellä
                kappale = self.peli.lue("MusicTrackIndex")
                self.assertEqual((self.peli.lue("MusicDataIndex") if kappale else 0, kappale),
                                 tuple(int(s, 16) for s in tiedot.get("musiikki", "00")))

    def test_ovet_vievat_huoneesta_toiseen(self):
        peli = self.peli
        peli.mene_aloitukseen()
        self.assertTrue(peli.on_huoneessa("Huone_Aloitus"))
        self.tarkista_kentta("aloitus")
        self.tarkista_valo(5)
        for huone in ("Huone_Vali_1", "Huone_Tulos"):
            peli.kulje_oikealle(huone)
            peli.aja(60)
            self.assertLess(peli.lue("SamusXPosition"), 0x80, huone)    # oven sisäpuolella, ei seinässä
            self.assertGreaterEqual(peli.lue("SamusXPosition"), 0x20, huone)

    def test_vasen_ovi_ei_aukea(self):
        for ovi, huone, y in (*((f"Ovi_Vali_{n}", f"Huone_Vali_{n}", vali_ovi_y(n)) for n in range(1, VALIHUONEITA + 1)),
                              ("Ovi_HuoneTulos", "Huone_Tulos", 0x8B)):
            with self.subTest(huone):
                self.peli.mene(ovi, 9, y=y)
                for _ in range(6):
                    self.peli.aja(4, "vasen", "x")
                    self.peli.aja(20, "vasen")
                self.assertTrue(self.peli.on_huoneessa(huone))
                self.assertGreaterEqual(self.peli.lue("SamusXPosition"), 0x20)

    def test_kaytava_pimenee_kameran_mukana(self):
        self.peli.mene_valiin(9)
        kirkkaudet = [self.peli.lue("Huone_ValoNyt")]
        for x in range(0x90, 0x5A0, 0x10):
            siirra(self.peli, x, 0x8B, askel=8)
            self.peli.aja(1)
            if self.peli.lue("Huone_ValoNyt") != kirkkaudet[-1]:
                kirkkaudet.append(self.peli.lue("Huone_ValoNyt"))
        self.assertEqual(kirkkaudet, [12, 11, 10, 9, 8, 7, 6, 5, 4, 3])
        self.tarkista_valo(3)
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
        self.peli.kavele_oikealle(0x60)
        self.peli.aja(60)
        self.assertEqual(self.peli.lue("Huone_ValoNyt"), 4)     # vielä oven puolella
        self.peli.aja(60, "oikea")
        self.peli.aja(150)
        self.assertEqual(self.peli.lue("Huone_ValoNyt"), 16)
        self.assertEqual(self.peli.lue("MusicTrackIndex"), 5)
        self.assertEqual(self.peli.lue("BR_Valmis"), 2)     # lupa näyttää tulokset
        # Täysi kirkkaus on laataston oma paletti eikä pyöristetty versio siitä.
        self.assertEqual(self.peli.lue_tavut(self.peli.osoite("Palettes") + 0x80, 0x60), self.peli.lue_tavut("Huone_Varit", 0x60))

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
        for ovi, valmis in (("Ovi_HuoneTulos", 16), ("Ovi_Vali_9", 6)):
            self.peli.mene(ovi, 9)
            for nimi in ("CollectedItems", "EquippedItems"):
                self.peli.kirjoita(nimi, 0xF104)                    # mukana Morph Ball ja X-Ray
            self.peli.kirjoita("PowerBombs", 10)
            self.peli.kirjoita("MaxPowerBombs", 10)
            if valmis == 16:
                self.peli.aja_kunnes(lambda: self.peli.lue("Huone_ValoNyt") >= 6, 300, "oikea")
            else:
                self.peli.kirjoita("BR_ViestiNahty", 10)            # uusien kykyjen viesti ei tule väliin
                self.peli.aja(4, "oikea")                           # aloitusasennossa röntgen ja pallo eivät toimi
                siirra(self.peli, 0x420, 0x8B, askel=8)             # käytävän valo riippuu kamerasta
            self.peli.aja(1)
            kesken = self.peli.tallenna()
            for tehoste in (self.tauko, self.xray, self.power_bomb):
                with self.subTest(ovi, tehoste=tehoste.__name__):
                    self.peli.lataa(kesken)
                    tehoste()
                    self.peli.aja_kunnes(lambda: self.peli.lue("Huone_ValoNyt") == valmis, 300)
                    self.peli.aja(2)
                    self.tarkista_valo(valmis)


if __name__ == "__main__":
    unittest.main()
