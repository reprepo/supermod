"""Spazer ja Plasma yhtä aikaa: Training Groundsissa voi ampua vain vaarattoman murder beamin, ja muualla peli toimii ennallaan."""
import functools
import unittest

import tgapu

HUONE = 55                                      # charge-hyökkäysten vapaa taso
CHARGE, SPAZER_JA_PLASMA, KAIKKI = 0x1000, 0xC, 0x100F
VASEN, SUUNNAT = 7, range(10)
TAYSI_LATAUS, HYOKKAYS = 0x3C, 0x78             # SamusProjectile_FlareCounter
AMMUKSIA = 5
LAUKAUS_LENTAA = 45


@functools.cache
def huoneessa():
    peli = tgapu.harjoitus(HUONE)
    peli.aja(30)
    return peli, peli.tallenna(), peli.sram()


def tyypit(peli):
    """Ammusten tyypit ilman räjähdyksen bittejä: seinän vieressä laukaus osuu heti."""
    return [peli.lue(peli.osoite("SamusProjectile_Types") + 2 * i) & 0xF0FF for i in range(AMMUKSIA)]


class Sateet(unittest.TestCase):
    def setUp(self):
        self.peli, self.tila, self.sram = huoneessa()

    def alku(self, sateet):
        self.peli.lataa(self.tila)
        self.peli.kirjoita("EquippedBeams", sateet)
        self.peli.kirjoita("SelectedHUDItem", 0)

    def ammu(self, sateet, suunta, ladattu):
        """Yksi laukaus. Palauttaa ammuksen tyypin heti laukauksen jälkeen."""
        self.alku(sateet)
        self.peli.kirjoita("SamusProjectile_FlareCounter", TAYSI_LATAUS if ladattu else 0)
        self.peli.kirjoita("PoseTransitionShotDirection", 0x100 | suunta)       # peli lukee suunnan tästä, jos se ei ole nolla
        self.peli.aja(1, *(() if ladattu else ("x",)))
        for _ in range(3):
            if any(tyypit(self.peli)):
                return next(filter(None, tyypit(self.peli)))
            self.peli.aja(1)
        self.fail("laukaus ei lähtenyt")

    def peli_kulkee(self):
        ennen = self.peli.lue("TG_Ruudut")
        self.peli.aja(LAUKAUS_LENTAA)
        self.assertEqual(self.peli.lue("GameState"), 8)
        self.assertGreaterEqual(self.peli.lue("TG_Ruudut") - ennen, LAUKAUS_LENTAA - 5, "peli pysähtyi")
        self.assertEqual(self.peli.sram(), self.sram, "tallennus muuttui")

    def kaikki_laukaukset(self, sateet, ladattu):
        for yhdistelma in range(16):
            for suunta in SUUNNAT:
                paalla = sateet | yhdistelma
                with self.subTest(sateet=hex(paalla), suunta=suunta, ladattu=ladattu):
                    tyyppi = self.ammu(paalla, suunta, ladattu)
                    murder = ladattu and paalla == KAIKKI and suunta == VASEN
                    if yhdistelma & SPAZER_JA_PLASMA == SPAZER_JA_PLASMA and not murder:
                        yhdistelma_nyt = yhdistelma & ~8
                    else:
                        yhdistelma_nyt = yhdistelma
                    self.assertEqual(tyyppi & 0xF, yhdistelma_nyt)
                    self.peli_kulkee()

    def test_lataamaton_ilman_chargea(self):
        self.kaikki_laukaukset(0, False)

    def test_lataamaton_chargen_kanssa(self):
        self.kaikki_laukaukset(CHARGE, False)

    def test_ladattu(self):
        self.kaikki_laukaukset(CHARGE, True)

    def test_charge_hyokkays(self):
        for yhdistelma in range(16):
            with self.subTest(yhdistelma=hex(yhdistelma)):
                self.alku(CHARGE | yhdistelma)
                self.peli.kirjoita("PowerBombs", 5)
                self.peli.kirjoita("SelectedHUDItem", 3)
                self.peli.kirjoita("SamusProjectile_FlareCounter", HYOKKAYS)
                self.peli.aja(3, "x")
                self.assertEqual(self.peli.lue("PowerBombs"), 4 if yhdistelma in (1, 2, 4, 8) else 5)
                self.peli_kulkee()

    def test_murder_beam_jaa_paikoilleen(self):
        self.ammu(KAIKKI, VASEN, True)
        paikka = self.peli.lue("SamusProjectile_XPositions"), self.peli.lue("SamusProjectile_YPositions")
        self.peli.aja(300)
        self.assertEqual((self.peli.lue("SamusProjectile_XPositions"), self.peli.lue("SamusProjectile_YPositions")), paikka)
        self.assertEqual(self.peli.lue("SamusProjectile_Damages"), 200)
        self.peli_kulkee()

    def test_muualla_kuin_harjoituksissa_sade_on_pelin_oma(self):
        for yhdistelma in range(16):
            for ladattu in (False, True):
                with self.subTest(yhdistelma=hex(yhdistelma), ladattu=ladattu):
                    self.alku(CHARGE | yhdistelma)
                    self.peli.kirjoita("TG_Tila", 0)
                    self.peli.kirjoita("SamusProjectile_FlareCounter", TAYSI_LATAUS if ladattu else 0)
                    self.peli.kirjoita("PoseTransitionShotDirection", 0x100 | VASEN)
                    self.peli.aja(1)
                    if yhdistelma == 0xD and not ladattu:
                        # pelin oma laukaus poistaa itsensä samalla ruudulla; jos suoja ottaisi Plasman pois, laukaus jäisi
                        self.assertEqual(set(tyypit(self.peli)), {0})
                    else:
                        self.assertIn(CHARGE | 0x8000 | (0x10 if ladattu else 0) | yhdistelma, tyypit(self.peli))


if __name__ == "__main__":
    unittest.main()
