"""HARD-Draygon ja HARD-Mother Brainin toinen vaihe pelataan loppuun pelkillä napeilla ja ladatulla säteellä."""
import unittest

from ajuri import Peli
from kierros import DRAYGON, MOTHER_BRAIN, odota_funktiota, poistu, voitettu
from pelaajat import DraygoninPelaaja, MotherBraininPelaaja, draygon_raivoon, energia, mother_brain_raivoon, pelaa


class IlmanAmmuksia(unittest.TestCase):
    def aloita(self, raivoon, numero):
        """Taistelu on pelattu raivon alkuun."""
        self.peli = peli = Peli()
        peli.alkuun(raivoon)
        self.assertEqual((peli.lue("BR_Pomo"), peli.lue("BR_Vaikea"), peli.lue("V2_Vaihe")), (numero, 1, 2))
        self.assertGreater(energia(peli), 0)
        self.assertEqual((peli.lue("SuperMissiles"), peli.lue("PowerBombs")), (0, 0))
        return peli


class Draygon(IlmanAmmuksia):
    def setUp(self):
        self.aloita(draygon_raivoon, DRAYGON)

    def test_paasee_raivoon(self):
        self.assertAlmostEqual(self.peli.lue("Enemy_health"), 3000, delta=300)
        self.assertEqual(self.peli.lue("EquippedBeams"), 0x1007)

    def test_voittaa_raivon_ja_paasee_ulos(self):
        peli = self.peli
        pelaa(peli, DraygoninPelaaja(peli), lambda: peli.lue("Enemy_health") == 0, 60 * 240)
        peli.aja_kunnes(lambda: voitettu(peli, DRAYGON))
        self.assertGreater(energia(peli), 0)
        self.assertTrue(poistu(peli, DRAYGON))


class MotherBrain(IlmanAmmuksia):
    def setUp(self):
        self.aloita(mother_brain_raivoon, MOTHER_BRAIN)
        self.kunto = self.peli.osoite("Enemy_health") + 0x40

    def test_paasee_raivoon(self):
        self.assertAlmostEqual(self.peli.lue(self.kunto), 9000, delta=900)

    def test_toinen_vaihe_loppuu_ja_sateenkaarisade_alkaa(self):
        peli = self.peli
        pelaa(peli, MotherBraininPelaaja(peli), lambda: peli.lue(self.kunto) == 0, 60 * 180)
        odota_funktiota(peli, "MotherBrainBody_function", "Function_MBBody_Phase2_FiringRainbowBeam_StartFiringRainbowBeam")
        self.assertGreater(energia(peli), 0)


if __name__ == "__main__":
    unittest.main()
