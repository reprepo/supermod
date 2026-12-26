"""Mother Brainin sateenkaarisäde: boss rushissa se jättää yhden energian, tavallisessa pelissä se tappaa."""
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
