"""Mother Brainin sateenkaarisäde ja varatankit: boss rushissa säde jättää yhden energian, tavallisessa pelissä se tappaa."""
import unittest

from ajuri import Peli, rakenna
from kierros import MOTHER_BRAIN, aloita_kierros, aseta_kyvyt, kulje, mother_brainin_sateeseen, viimeistele_mother_brain

AUTOMAATTI, KASIN = 1, 2
PELAAMINEN, VARATANKIT = 0x08, 0x1B


class BossRush(unittest.TestCase):
    def sateeseen(self, energia, vara, tila):
        """Säteen alusta siihen, kun Samus on pudonnut maahan. Palauttaa pelin ja säteen aikaiset pelitilat."""
        peli = aloita_kierros(MOTHER_BRAIN)
        self.assertTrue(kulje(peli, "oikea"))
        mother_brainin_sateeseen(peli)
        for nimi, arvo in (("Energy", energia), ("ReserveEnergy", vara), ("ReserveTankMode", tila)):
            peli.kirjoita(nimi, arvo)
        tilat = set()
        loppu = peli.osoite("Function_MBBody_Phase2_FiringRainbowBeam_LowerHead") & 0xFFFF

        def maassa():
            tilat.add(peli.lue("GameState"))
            return peli.lue("MotherBrainBody_function") == loppu

        peli.aja_kunnes(maassa)
        return peli, tilat

    def test_vahalla_energialla_selviaa_ja_voittaa(self):
        peli, tilat = self.sateeseen(50, 0, AUTOMAATTI)
        self.assertEqual(peli.lue("Energy"), 1)
        self.assertEqual(tilat, {PELAAMINEN})
        viimeistele_mother_brain(peli)
        self.assertEqual(peli.lue("BR_Valmis"), 1)

    def test_automaattiset_varatankit_laukeavat_ja_kohtaus_jatkuu(self):
        peli, tilat = self.sateeseen(50, 40, AUTOMAATTI)
        self.assertEqual((peli.lue("Energy"), peli.lue("ReserveEnergy")), (1, 0))
        self.assertEqual(tilat, {PELAAMINEN, VARATANKIT})
        viimeistele_mother_brain(peli)
        self.assertEqual(peli.lue("BR_Valmis"), 1)

    def test_kasin_kaytettavat_varatankit_sailyvat(self):
        peli, tilat = self.sateeseen(50, 40, KASIN)
        self.assertEqual((peli.lue("Energy"), peli.lue("ReserveEnergy")), (1, 40))
        self.assertEqual(tilat, {PELAAMINEN})

    def test_suurella_energialla_sade_vie_saman_verran_kuin_ennen(self):
        peli, _ = self.sateeseen(1000, 0, AUTOMAATTI)
        self.assertEqual(peli.lue("Energy"), 700)

    def test_muu_isku_tappaa_yha(self):
        peli, _ = self.sateeseen(50, 0, AUTOMAATTI)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x13, enintaan=5)


class SadeJaTauko(unittest.TestCase):
    def test_puvut_pois_juuri_ennen_sadetta(self):
        """Ilman pukuja säde vie kaksi energiaa ruudussa. Tauko osuu säteen alkuun, ja varatankkien tapa vaihtuu tauolla."""
        peli = aloita_kierros(MOTHER_BRAIN)
        self.assertTrue(kulje(peli, "oikea"))
        mother_brainin_sateeseen(peli)
        vaihe = {nimi: peli.osoite("Function_MBBody_Phase2_FiringRainbowBeam_" + nimi) & 0xFFFF
                 for nimi in ("StartFiringRainbowBeam", "LowerHead")}
        peli.aja_kunnes(lambda: peli.lue("MotherBrainBody_function") == vaihe["StartFiringRainbowBeam"])
        alku = peli.tallenna()
        for vara, tapa, uusi_tapa in ((0, AUTOMAATTI, AUTOMAATTI), (40, AUTOMAATTI, KASIN), (40, KASIN, AUTOMAATTI)):
            with self.subTest(vara=vara, tapa=tapa):
                peli.lataa(alku)
                for nimi, arvo in (("Energy", 12), ("ReserveEnergy", vara), ("ReserveTankMode", tapa)):
                    peli.kirjoita(nimi, arvo)
                peli.paina("start")
                peli.aja_pelitilaan(0x0F)
                self.assertGreaterEqual(peli.lue("Energy"), 1)
                peli.kirjoita("EquippedItems", peli.lue("EquippedItems") & ~0x21)      # Varia ja Gravity
                peli.kirjoita("ReserveTankMode", uusi_tapa)
                peli.aja(20)
                peli.paina("start", pohjassa=12)

                def maassa():
                    self.assertNotEqual(peli.lue("GameState"), 0x13, "säde tappoi")
                    return peli.lue("MotherBrainBody_function") == vaihe["LowerHead"]

                peli.aja_kunnes(maassa)
                self.assertGreaterEqual(peli.lue("Energy"), 1)


class VaratankitTauolla(unittest.TestCase):
    """Energia loppuu, kun kuva himmenee taukoon tai kirkastuu siitä."""

    def osuma(self, peli):
        peli.kirjoita("ReserveTankMode", AUTOMAATTI)
        peli.kirjoita("ReserveEnergy", 30)
        peli.kirjoita("Energy", 0)

    def tarkista(self, peli):
        """Peli jatkuu täydellä kirkkaudella, ja varatankit laukeavat seuraavasta osumasta."""
        self.assertEqual((peli.lue("Energy"), peli.lue("ReserveEnergy")), (1, 29))
        peli.aja_pelitilaan(PELAAMINEN)
        self.assertEqual(peli.lue("DP_Brightness") & 0xFF, 15)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(VARATANKIT, enintaan=3)
        peli.aja_pelitilaan(PELAAMINEN)
        self.assertEqual((peli.lue("Energy"), peli.lue("ReserveEnergy")), (29, 0))
        self.assertEqual(peli.lue("TimeIsFrozenFlag"), 0)

    def test_himmennyksen_joka_vaiheessa(self):
        peli = aloita_kierros(MOTHER_BRAIN)
        peli.aja(60)
        peli.aja(1, "start")
        peli.aja_pelitilaan(0x0C)
        alku = peli.tallenna()
        for ruutu in (0, 14, 26, 27, 28, 29):                  # viimeisellä ruudulla alkuperäinen peli jumittuu
            with self.subTest(ruutu=ruutu):
                peli.lataa(alku)
                peli.aja(ruutu)
                self.assertEqual(peli.lue("GameState"), 0x0C)
                self.osuma(peli)
                peli.aja_pelitilaan(0x0F)
                peli.aja(20)
                peli.paina("start", pohjassa=12)
                self.tarkista(peli)

    def test_kirkastuksen_joka_vaiheessa(self):
        peli = aloita_kierros(MOTHER_BRAIN)
        peli.aja(60)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(20)
        peli.aja(12, "start")
        peli.aja_pelitilaan(0x12)
        alku = peli.tallenna()
        for ruutu in (0, 1, 14, 29):
            with self.subTest(ruutu=ruutu):
                peli.lataa(alku)
                peli.aja(ruutu)
                self.assertEqual(peli.lue("GameState"), 0x12)
                self.osuma(peli)
                peli.aja(1)
                self.tarkista(peli)


class TavallinenPeli(unittest.TestCase):
    def kuolinruutu(self, rom):
        """Vie Samuksen pelin alusta Mother Brainin huoneeseen ja palauttaa ruudun, jolla säde tappaa."""
        peli = Peli(rom)
        # Alkuperäisen symboleissa kentän erottaa piste, modin symboleissa alaviiva.
        peli.symbolit = {nimi.replace(".", "_"): osoite for nimi, osoite in peli.symbolit.items()} | peli.symbolit
        peli.aloita_peli()
        peli.aja(420)                                          # Samus nousee aluksesta
        aseta_kyvyt(peli, 0xF32F, 0x100B)
        for nimi in ("Energy", "MaxEnergy"):
            peli.kirjoita(nimi, 1499)
        for nimi in ("Missiles", "MaxMissiles"):
            peli.kirjoita(nimi, 230)
        peli.kirjoita("DoorPointer", peli.osoite("Door_RinkaShaft_2") & 0xFFFF)
        peli.kirjoita("DoorTransitionFunction", peli.osoite("DoorTransitionFunction_HandleElevator") & 0xFFFF)
        peli.kirjoita("GameState", 9)
        peli.aja(5)
        peli.aja_pelitilaan(PELAAMINEN)
        peli.kirjoita("SamusXPosition", 0x3D0)
        peli.kirjoita("SamusYPosition", 0x8B)
        peli.aja(30)
        mother_brainin_sateeseen(peli)
        peli.kirjoita("Energy", 50)
        peli.kirjoita("ReserveEnergy", 0)
        return peli.aja_pelitilaan(0x13)

    def test_sade_tappaa_kuten_alkuperaisessa(self):
        self.assertEqual(self.kuolinruutu(None), self.kuolinruutu(rakenna.ALKUP_ROM))


if __name__ == "__main__":
    unittest.main()
