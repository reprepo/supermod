"""Spazer ja Plasma yhtä aikaa Mother Brainissa. Yhdistelmän saa vain valikkoglitchillä, ja peli saa siitä kaatua, mutta tallennukset
eivät saa muuttua."""
import unittest

from ajuri import Peli
from kierros import (MOTHER_BRAIN, aloita_kierros, kulje, mother_brainin_sateeseen, mother_brainin_toiseen_vaiheeseen, siirra,
                     viimeistele_mother_brain)

CHARGE, SPAZER, PLASMA, KAIKKI = 0x1000, 4, 8, 0x100F
SAAPPAAT = 3                                    # PauseMenu_EquipmentScreenCategoryIndex
TAUKO, TAYSI_LATAUS, VASEN, OIKEA = 0xF, 0x3C, 7, 2
TALLENNUS = bytes(range(256)) * 32              # mitä tahansa: yhtään tavua ei saa muuttua


def kaytavaan(peli):
    """Alku: Mother Brainin huoneen oikea pää, edessä zebetiitit ja Rinkat."""
    aloita_kierros(MOTHER_BRAIN, peli)
    assert kulje(peli, "oikea")
    siirra(peli, 0x300, 0x8B, askel=8)


def huoneessa():
    peli = Peli()
    peli.alkuun(kaytavaan)
    return peli


class Tauko(unittest.TestCase):
    def paina(self, *napit):
        self.peli.paina(*napit)
        self.peli.aja(8)

    def test_sivulla_vain_toinen_ja_glitchilla_molemmat(self):
        peli = self.peli = huoneessa()
        for _ in range(20):
            peli.paina("start")
            if peli.lue("GameState") != 8:
                break
            peli.aja(20)
        peli.aja_pelitilaan(TAUKO)
        peli.aja(40)
        self.assertEqual(peli.lue("EquippedBeams"), KAIKKI & ~SPAZER)
        for _ in range(4):
            self.paina("alas")
        self.paina("a")
        self.assertEqual(peli.lue("EquippedBeams"), KAIKKI & ~PLASMA, "Spazer ottaa Plasman pois")
        self.paina("alas")
        self.paina("a")
        self.assertEqual(peli.lue("EquippedBeams"), KAIKKI & ~SPAZER, "ja päinvastoin")
        self.paina("ylos")
        self.paina("a")
        self.paina("oikea")
        for _ in range(8):
            if peli.lue("PauseMenu_EquipmentScreenCategoryIndex", 1) == SAAPPAAT:
                break
            self.paina("alas")
        self.paina("vasen", "a")
        self.assertEqual(peli.lue("EquippedBeams"), KAIKKI)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        self.assertEqual(peli.lue("EquippedBeams"), KAIKKI)


class Tallennukset(unittest.TestCase):
    def ammu(self, vaihe):
        peli = huoneessa()
        if vaihe:
            mother_brainin_toiseen_vaiheeseen(peli)
        peli.kirjoita_tavut(0x700000, TALLENNUS)
        alku = peli.tallenna()
        for muut in range(4):
            for ladattu in (False, True):
                for suunta in (VASEN, OIKEA):
                    with self.subTest(muut=muut, ladattu=ladattu, suunta=suunta):
                        peli.lataa(alku)
                        peli.kirjoita("EquippedBeams", CHARGE | SPAZER | PLASMA | muut)
                        peli.kirjoita("SelectedHUDItem", 0)
                        peli.kirjoita("SamusProjectile_FlareCounter", TAYSI_LATAUS if ladattu else 0)
                        peli.kirjoita("PoseTransitionShotDirection", 0x100 | suunta)
                        peli.aja(1, *(() if ladattu else ("x",)))
                        peli.aja(600)
                        self.assertEqual(peli.sram(), TALLENNUS)

    def test_kaytavassa(self):
        self.ammu(False)

    def test_toisessa_vaiheessa(self):
        self.ammu(True)

    def test_hyper_beam_toimii_kun_molemmat_ovat_paalla(self):
        peli = huoneessa()
        peli.kirjoita_tavut(0x700000, TALLENNUS)
        mother_brainin_sateeseen(peli)
        peli.kirjoita("EquippedBeams", KAIKKI)
        viimeistele_mother_brain(peli)
        self.assertEqual((peli.lue("BR_Pomo"), peli.sram()), (MOTHER_BRAIN + 1, TALLENNUS))


if __name__ == "__main__":
    unittest.main()
