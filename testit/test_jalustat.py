"""Hallin valintajalustat: esineet, nimet, valitseminen ja se, ettei mitään valita vahingossa."""
import unittest

from ajuri import rakenna
from huoneapu import JALUSTAT, PELAAMINEN, HuonePeli, hyppaa_jalustalle
from huoneet_kuva import tiedostokohta

VALINTAHALLIT = (1, 2, 4, 5, 6, 7, 8, 9)   # 1, 5, 7 ja 9 vain vaikeutetuilla pomoilla
KANSI, ESINEEN_RIVI = 0x8057, 7
VALKOINEN = (255, 255, 255)
NIMET = ("MORPH", "BOMB", "CHARGE", "HI-JUMP", "SPAZER", "VARIA", "SPEED", "ICE", "WAVE", "GRAPPLE", "GRAVITY", "SPACE",
         "SPRING", "PLASMA", "SCREW", "X-RAY")
# Pelin oma kuva kullekin kyvylle (pankki $89), sama järjestys
KUVAT = ("MorphBall", "Bombs", "ChargeBeam", "HiJumpBoots", "Spazer", "VariaSuit", "SpeedBooster", "IceBeam", "WaveBeam",
         "GrappleBeam", "GravitySuit", "SpaceJump", "SpringBall", "PlasmaBeam", "ScrewAttack", "XrayScope")


class Jalustat(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.peli = HuonePeli()

    def laatta(self, sarake, rivi):
        return self.peli.lue(self.peli.osoite("LevelData") + 2 * (rivi * 32 + sarake))

    def nimet(self):
        """Nimet ruudulla vasemmalta oikealle: rivi alkaa kameran vasemmasta reunasta."""
        rivi = self.peli.lue_tavut("Huone_NimiRivi", 64)
        merkit = "".join("-" if x == 0xCF else chr(x - 0xE0 + 65) if 0xE0 <= x < 0xFA else " " for x in rivi[::2])
        alku = self.peli.lue("Layer1XPosition") // 8 % 32
        return (merkit[alku:] + merkit[:alku]).split()

    def esineet(self):
        """Mitkä jalustat kantavat esinettä."""
        return [n for n, x in enumerate(JALUSTAT, 1) if self.laatta(x, ESINEEN_RIVI) & 0xFFF != 0xFF]

    def kykykuva(self):
        """Tarjotun kyvyn kuva videomuistissa (pelin ensimmäinen esinepaikka)."""
        return self.peli.vram()[2 * 0x3E00:2 * 0x3E00 + 0x100]

    def valittu(self):
        return self.peli.lue("BR_Valittu")

    def test_esineet_ja_nimet_ovat_jokaisessa_valintahallissa(self):
        for voitot in VALINTAHALLIT:
            with self.subTest(voitot=voitot):
                self.peli.mene("Ovi_HuoneHalli", voitot, kyky=4)
                self.assertEqual([self.laatta(x, ESINEEN_RIVI + 1) for x in JALUSTAT], [KANSI] * 3)
                self.assertEqual(self.esineet(), [1, 2, 3])
                self.peli.kavele_oikealle(0xE8)             # ensimmäisen jalustan alla kaikki kolme näkyvät jo
                self.peli.aja(40)
                self.assertEqual(self.nimet(), ["ENERGY", "AMMO", "HI-JUMP"])
                kamera = self.peli.lue("Layer1XPosition")
                self.assertTrue(kamera <= JALUSTAT[0] * 16 and JALUSTAT[2] * 16 + 16 <= kamera + 256, kamera)

    def nimet_kuvassa(self):
        """Kunkin jalustan yläpuolella näkyvät valkoiset pikselit suhteessa jalustaan."""
        kuva, kamera = self.peli.kuva(), self.peli.lue("Layer1XPosition")
        return [{(x, y) for x in range(-24, 40) for y in range(100, 109) if kuva.getpixel((sarake * 16 - kamera + x, y)) == VALKOINEN}
                for sarake in JALUSTAT]

    def test_nimet_nakyvat_kuvassa_omien_jalustojensa_ylla(self):
        self.peli.mene("Ovi_HuoneHalli", 2, kyky=4)
        kuvat, kamerat = [], []
        for x in (0xE8, 0x108):
            self.peli.kavele_oikealle(x)
            self.peli.aja(40)
            kamerat.append(self.peli.lue("Layer1XPosition"))
            kuvat.append(self.nimet_kuvassa())
        self.assertNotEqual(*kamerat)
        self.assertEqual(*kuvat, "nimet pysyvät jalustojen kohdalla, kun kamera liikkuu")
        for nimi, pikselit in zip(("ENERGY", "AMMO", "HI-JUMP"), kuvat[0]):
            self.assertGreater(len(pikselit), 15 * len(nimi), nimi)
            vasen, oikea = min(x for x, _ in pikselit), max(x for x, _ in pikselit)
            self.assertLess(abs((vasen + oikea) / 2 - 8), 9, f"{nimi} on jalustan keskellä")

    def tarkista_nimet_joka_kameralla(self, voitot, kyky):
        """BG3-kartta on kuvan levyinen: reunan yli jäävä merkki näkyisi myös vastakkaisessa reunassa."""
        peli, ruudut = self.peli, {}
        peli.mene("Ovi_HuoneHalli", voitot, kyky=kyky)
        for x in range(0x30, 0x1D0):
            for _ in range(3):
                peli.kirjoita("SamusXPosition", x)
                peli.kirjoita("SamusYPosition", 0x40)               # nimien yläpuolella
                peli.aja(1)
            kamera, kuva = peli.lue("Layer1XPosition"), peli.kuva()
            ruudut[kamera] = {kamera + px for px in range(256) for y in range(100, 109) if kuva.getpixel((px, y)) == VALKOINEN}
        self.assertEqual(set(ruudut), set(range(0x101)))
        nimet = ruudut[0x90]                                        # kaikki nimet näkyvät kokonaan
        for kamera, sarakkeet in ruudut.items():
            self.assertLessEqual(sarakkeet, nimet, f"ylimääräistä tekstiä, kamera {kamera:#x}")
            self.assertLessEqual({x for x in nimet if kamera + 8 <= x < kamera + 248}, sarakkeet, f"nimi puuttuu, kamera {kamera:#x}")

    def test_nimet_eivat_nay_kuvan_vaarassa_reunassa(self):
        self.tarkista_nimet_joka_kameralla(2, 4)

    def test_kahden_jalustan_nimet_eivat_nay_vaarassa_reunassa(self):
        self.tarkista_nimet_joka_kameralla(8, 0)

    def test_taydennyksesta_kuuluu_aani(self):
        for valinta, aani in ((1, 2), (2, 3)):                  # suuri energiapallo ja ohjus
            with self.subTest(valinta=valinta):
                self.peli.mene("Ovi_HuoneHalli", 2, kyky=4)
                hyppaa_jalustalle(self.peli, valinta)
                self.peli.kirjoita_tavut("APU_SoundQueueLib2", bytes(16))
                kuultu = set()
                for _ in range(16):
                    self.peli.aja(1)
                    kuultu |= set(self.peli.lue_tavut("APU_SoundQueueLib2", 16))
                self.assertEqual(self.valittu(), valinta)
                self.assertIn(aani, kuultu)

    def test_jokaisella_kyvylla_on_oma_kuva_ja_nimi(self):
        rom = rakenna.ROM.read_bytes()
        for kyky, (nimi, kuva) in enumerate(zip(NIMET, KUVAT), 1):
            with self.subTest(nimi):
                self.peli.mene("Ovi_HuoneHalli", 2, kyky=kyky)
                self.peli.kavele_oikealle(0x100)
                self.peli.aja(1)
                self.assertEqual(self.nimet()[-1], nimi)
                kohta = tiedostokohta(self.peli.osoite(f"ItemPLMGFX_{kuva}"))
                self.assertEqual(self.kykykuva(), rom[kohta:kohta + 0x100])

    def test_ilman_tarjottavaa_kykya_kolmatta_jalustaa_ei_ole(self):
        self.peli.mene("Ovi_HuoneHalli", 6, kyky=0)
        self.peli.kavele_oikealle(0xE0)
        self.peli.aja(1)
        self.assertEqual(self.esineet(), [1, 2])
        self.assertEqual(self.laatta(JALUSTAT[2], ESINEEN_RIVI + 1) & 0xFFF, 0xFF)
        self.assertEqual(self.nimet(), ["ENERGY", "AMMO"])

    def test_ilman_valintaa_ei_ole_jalustoja(self):
        for voitot in (1, 3, 5, 7, 9):
            self.peli.mene("Ovi_HuoneHalli", voitot)
            self.assertEqual(self.esineet(), [])
            self.assertEqual([self.laatta(x, ESINEEN_RIVI + 1) & 0xFFF for x in JALUSTAT], [0xFF] * 3)
            self.assertEqual(self.peli.lue("BG3XPosition"), 0)

    def test_huoneen_lapi_kulkeva_ei_valitse_mitaan(self):
        """Kävellen, juosten ja eri rytmeissä hyppien. Hi-Jump ja Space Jump puuttuvat."""
        for hyppy, tauko, juoksu in ((0, 1, False), (0, 1, True), (40, 40, False), (20, 20, False), (14, 15, False),
                                     (40, 40, True), (25, 10, True), (10, 10, True), (60, 5, True), (30, 3, False)):
            with self.subTest(hyppy=hyppy, tauko=tauko, juoksu=juoksu):
                self.peli.mene("Ovi_HuoneHalli", 2, kyky=4)
                for ruutu in range(500):
                    self.peli.aja(1, "oikea", *(("b",) if juoksu else ()), *(("a",) if ruutu % (hyppy + tauko) < hyppy else ()))
                    if self.peli.lue("SamusXPosition") > 0x198:
                        break
                self.assertGreater(self.peli.lue("SamusXPosition"), 0x198)
                self.assertEqual(self.valittu(), 0)

    def test_jalustalle_paasee_tavallisella_hypylla_ja_valinta_poistaa_muut(self):
        for voitot in VALINTAHALLIT:
            for valinta in (1, 2, 3):
                with self.subTest(voitot=voitot, valinta=valinta):
                    self.peli.mene("Ovi_HuoneHalli", voitot, kyky=4)
                    self.assertEqual(self.peli.lue("EquippedItems") & 0x0100, 0)    # ei Hi-Jumpia
                    hyppaa_jalustalle(self.peli, valinta)
                    self.assertEqual(self.valittu(), 0)     # laskeutuminen ei vielä riitä
                    self.peli.aja(13)
                    self.assertEqual(self.valittu(), valinta)
                    self.peli.aja(12)
                    self.assertEqual(self.esineet(), [])
                    self.assertEqual(self.nimet(), [])
                    self.assertEqual([self.laatta(x, ESINEEN_RIVI + 1) for x in JALUSTAT], [KANSI] * 3)

    def test_lyhyita_kaynteja_jalustalla_ei_lasketa_yhteen(self):
        self.peli.mene("Ovi_HuoneHalli", 2, kyky=4)
        hyppaa_jalustalle(self.peli, 1)
        for _ in range(3):
            self.peli.aja(8)
            self.peli.aja(1, "oikea")
            self.assertEqual(self.valittu(), 0)
        self.peli.aja(13)
        self.assertEqual(self.valittu(), 1)

    def test_tauko_ei_sotke_kuvia_eika_valitse(self):
        self.peli.mene("Ovi_HuoneHalli", 8, kyky=9)
        self.peli.kavele_oikealle(0xD0)
        self.peli.aja(30)
        kuvat = self.kykykuva()
        self.assertTrue(any(kuvat))
        for hetki in (0, 6):                                # maassa ja kesken jalustalla seisomisen
            with self.subTest(hetki=hetki):
                if hetki:
                    hyppaa_jalustalle(self.peli, 3)
                    self.peli.aja(hetki)
                self.peli.paina("start", pohjassa=12)
                self.peli.aja_pelitilaan(0x0F, enintaan=200)
                self.peli.aja(60)
                self.peli.paina("start", pohjassa=12)
                self.peli.aja_pelitilaan(PELAAMINEN, enintaan=300)
                self.peli.aja(5)
                self.assertEqual(self.kykykuva(), kuvat)
        self.peli.aja(30)
        self.assertEqual(self.valittu(), 3)


if __name__ == "__main__":
    unittest.main()
