"""Spring Ball -hyppy: ikkuna, palautteet, varusteen palautuminen ja huoneet, joista ei pääse ilman temppua."""
import importlib.util
import unittest
from pathlib import Path

import tgapu
from mallitekija import Nauhoitin

HUONE = 35                      # vapaa taso
SPRING, MORPH = 0x0002, 0x0004

_maaritys = importlib.util.spec_from_file_location("malli_springball", Path(__file__).parent / "mallit/springball.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


def ilmaan(taso=1, x=130):
    n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
    n.kunnes(lambda: n.x >= x, "oikea")
    n.aja(12)
    n.aja(1, "a")
    return n


def tauolle(n, pallo=True, start=2):
    n.aja(start, "a")
    n.aja(1, "a", "start")
    n.aja(6, "a")
    if pallo:
        n.aja(2, "alas", "a")
        n.aja(2, "a")
        n.aja(2, "alas", "a")
    n.kunnes(lambda: malli.tila(n) == 0xF, "a", enintaan=60)


def pois_tauolta(n):
    n.aja(8)
    n.kunnes(lambda: malli.tila(n) != 0xF, "start", enintaan=40)
    n.kunnes(lambda: malli.tila(n) == 0x12, enintaan=60)


class Hyppy(unittest.TestCase):
    def korkeus(self, viive):
        n = ilmaan()
        lattia = n.y
        malli.ilmahyppy(n, viive=viive, pito=1)
        putki, ylin = n.lue("TG_Putki"), n.y
        for _ in range(45):
            n.aja(1, "a")
            ylin = min(ylin, n.y)
        return putki, lattia - ylin

    def test_ajoissa_nousee_kaksi_hyppya(self):
        putki, korkeus = self.korkeus(3)
        self.assertEqual(putki, 1)
        self.assertGreater(korkeus, 200)

    def test_myohassa_ei_hyppaa(self):
        putki, korkeus = self.korkeus(20)
        self.assertEqual(putki, 0)
        self.assertLess(korkeus, 110)

    def palaute(self, n):
        """Teksti, jonka tekniikka näytti tauon jälkeen."""
        n.aja(2)
        self.assertEqual(n.lue("TG_Putki"), 0)
        return tgapu.palaute(n.peli)

    def test_palautteet(self):
        n = ilmaan()
        alku = n.tallenna()
        tauolle(n)
        pois_tauolta(n)
        self.assertEqual(self.palaute(n), "TURN SPRING BALL ON")
        n.lataa(alku)
        tauolle(n, pallo=False)
        malli.kytke(n)
        n.kunnes(lambda: malli.tila(n) == 0x12, enintaan=60)
        self.assertEqual(self.palaute(n), "MORPH WHILE IT FADES")
        n.lataa(alku)
        tauolle(n, start=28)
        malli.kytke(n)
        n.kunnes(lambda: malli.tila(n) == 0x12, enintaan=60)
        self.assertEqual(self.palaute(n), "PAUSE EARLIER IN THE JUMP")

    def test_lahtoviivan_yli_hypatessa_spring_ball_on_pois(self):
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.x >= 66, "oikea")
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "a", enintaan=20)
        self.assertNotEqual(n.lue("SamusYDirection"), 0)
        self.assertEqual(n.lue("EquippedItems"), MORPH)
        malli.ilmahyppy(n, start=1, pito=3)
        self.assertEqual((n.lue("TG_Putki"), n.lue("EquippedItems")), (1, SPRING | MORPH))

    def test_kytketty_spring_ball_pysyy_lahtoviivan_yli(self):
        n = ilmaan(x=58)                                         # suoraan ylös viivan vasemmalla puolella
        malli.ilmahyppy(n, viive=3, pito=1)
        self.assertEqual((n.lue("TG_Kesken"), n.lue("TG_Putki")), (0, 1))
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "a", enintaan=60)
        self.assertNotEqual(n.lue("SamusYDirection"), 0)
        self.assertEqual(n.lue("EquippedItems"), SPRING | MORPH)

    def test_spring_ball_lahtee_pois_kun_samus_nousee_seisomaan(self):
        n = ilmaan()
        malli.ilmahyppy(n, viive=3, pito=30)
        malli.laskeudu(n)
        self.assertEqual(n.lue("EquippedItems"), SPRING | MORPH)
        malli.nouse_seisomaan(n)
        n.aja(6, "ylos")                                         # kyykystä
        n.aja(10)
        self.assertEqual((n.lue("EquippedItems"), n.lue("CollectedItems")), (MORPH, SPRING | MORPH))
        self.assertEqual(n.lue("TG_OmatVarusteet"), 0)          # tauolla kytkeminen ei ole omien varusteiden käyttöä


class Huoneet(unittest.TestCase):
    def test_tavallinen_hyppy_ei_yla_tasanteille(self):
        for taso, rivi in ((2, 18), (3, 14), (4, 18)):
            with self.subTest(taso=taso):
                n = ilmaan(taso, 100)
                ylin = n.y
                for _ in range(60):
                    n.aja(1, "a")
                    ylin = min(ylin, n.y)
                self.assertGreater(ylin + 21, (rivi + 1) * 16)

    def test_tason_5_pilarin_paalla_ei_voi_seista(self):
        n = Nauhoitin(tgapu.lista(), HUONE + 4)
        n.peli.kirjoita("SamusYPosition", 33 * 16 - 40)
        n.peli.kirjoita("SamusXPosition", 15 * 16)
        for _ in range(40):
            n.peli.aja(1)
            if n.lue("Energy") < 60 or n.lue("TG_Siirto"):
                return
        self.fail(f"piikit eivät satu: x {n.x}, y {n.y}, energia {n.lue('Energy')}")


if __name__ == "__main__":
    unittest.main()
