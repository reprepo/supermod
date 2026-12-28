"""Stop on a dime: vain kulmanapilla lyhentynyt liuku täydestä juoksusta kelpaa, ja merkit tehdään järjestyksessä."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import stopdime                 # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, YKSI, KOLME = (tg.TEKNIIKAT.index("stopdime") * tg.TASOJA + k for k in range(3))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class StopDime(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        return self.n

    def tulos(self):
        return self.n.lue("TG_Putki"), tgapu.palaute(self.n.peli)

    def test_kumpikin_kulmanappi_kelpaa(self):
        for nappi in ("l", "r"):
            with self.subTest(nappi=nappi):
                stopdime.pysahdy(self.alku(VAPAA), 400, nappi)
                self.assertEqual(self.tulos(), (1, ""))

    def test_pelkka_irrotus_ja_kyykky_liukuvat_liikaa(self):
        n = self.alku(VAPAA)
        n.kunnes(lambda: n.x >= 400, "oikea", "b")
        n.aja(30)
        self.assertEqual(self.tulos(), (0, "YOU SLID TOO FAR"))

    def test_myohassa_painettu_kulmanappi_ei_kelpaa(self):
        n = self.alku(VAPAA)
        n.kunnes(lambda: n.x >= 400, "oikea", "b")
        n.aja(5)
        n.aja(20, "r")
        self.assertEqual(self.tulos(), (0, "YOU SLID TOO FAR"))

    def test_kavelysta_ei_kelpaa(self):
        n = self.alku(VAPAA)
        n.kunnes(lambda: n.x >= 300, "oikea")
        n.aja(20, "r")
        self.assertEqual(self.tulos(), (0, "RUN FASTER BEFORE YOU STOP"))

    def test_kyykky_ei_ole_sama_temppu(self):
        n = self.alku(YKSI)
        stopdime.pysahdy(n, 604, "alas")
        self.assertRegex(tgapu.palaute(n.peli), "AND DO NOT CROUCH$")
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_merkin_reunat(self):
        for x, auki in ((560, 0), (592, 1), (604, 1), (620, 1), (640, 0)):
            with self.subTest(x=x):
                n = self.alku(YKSI)
                stopdime.pysahdy(n, x)
                self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (auki, "" if auki else "STOP ON THE NEXT MARK"), n.x)

    def test_merkit_jarjestyksessa(self):
        n = self.alku(KOLME)
        stopdime.pysahdy(n, 565)
        self.assertEqual(self.tulos(), (0, "STOP ON THE NEXT MARK"))
        n = self.alku(KOLME)
        auki = []
        for x in (325, 565, 805):
            stopdime.pysahdy(n, x)
            auki.append(n.lue("TGP_Auki"))
        self.assertEqual(auki, [0, 0, 1])

    def test_ohi_juossut_voi_palata_ja_yrittaa_uudestaan(self):
        n = self.alku(KOLME)
        stopdime.pysahdy(n, 420)
        n.kunnes(lambda: n.x <= 180, "vasen", "b")
        n.aja(20)
        stopdime.pysahdy(n, 325)
        self.assertEqual(n.lue("SD_Merkki"), 4)
