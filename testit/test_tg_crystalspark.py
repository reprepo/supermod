"""Crystal spark: pommin korkeus, blue suit, sen menetys ja neuvot."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import crystalspark             # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, OMA, LOHKOT = (tg.TEKNIIKAT.index("crystalspark") * tg.TASOJA + k for k in range(3))
TAYSI = 0x400                           # SamusBoostTimer


@functools.cache
def pommi_laskettu():
    n = Nauhoitin(tgapu.lista(), VAPAA)
    crystalspark.valitse(n, crystalspark.POMMIT)
    crystalspark.paikalle(n, 250)
    crystalspark.laske_pommi(n, 192)
    return n, n.tallenna()


class CrystalSpark(unittest.TestCase):
    def setUp(self):
        self.n, tila = pommi_laskettu()
        self.n.lataa(tila)

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def rajahdyksen_loppuun(self):
        n = self.n
        n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)
        n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), enintaan=300)
        n.aja(2)

    def test_oikea_korkeus_kerrotaan_heti_ja_lataus_pysyy_taynna(self):
        n = self.n
        self.assertEqual(self.neuvo(), "THE BOMB HEIGHT IS RIGHT")
        n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)
        self.assertEqual(n.lue("SpecialSamusPaletteType"), 1)
        self.assertGreater(n.lue("SpecialPaletteTimer"), 170)

    def test_onnistunut_antaa_puvun_ja_vapaalla_tasolla_saa_yrittaa_heti_uudestaan(self):
        n = self.n
        crystalspark.flash(n)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual([n.lue(k) for k in ("Energy", "Missiles", "SuperMissiles", "PowerBombs")], [50, 10, 10, 11])
        self.assertNotEqual(n.lue("SamusBoostTimer"), TAYSI)

    def test_neuvo_kertoo_mika_jai_puuttumaan(self):
        n = self.n
        self.rajahdyksen_loppuun()
        self.assertEqual(self.neuvo(), "JUMP AS THE BLAST ENDS")
        self.assertEqual(n.lue("PowerBombs"), 11, "uusi yritys heti")
        self.assertEqual(n.lue("SpecialSamusPaletteType"), 0, "annettu lataus loppuu räjähdykseen")

    def test_helpoilla_tasoilla_korkeus_saa_heittaa_kolme_pikselia(self):
        self.korkeudet(OMA, 192, 3)

    def test_viimeisella_tasolla_pommin_on_osuttava_itse(self):
        self.korkeudet(LOHKOT, 432, 0)

    def korkeudet(self, huone, lattia, vara):
        """Väljyyden sisällä pommi siirtyy oikealle korkeudelle."""
        oikea = lattia - crystalspark.KORKEUS
        n = Nauhoitin(tgapu.lista(), huone)
        crystalspark.valitse(n, crystalspark.POMMIT)
        n.kunnes(lambda: n.x >= 120, "oikea")
        for _ in range(2):
            n.aja(3, "alas")
            n.aja(12)
        tila = n.tallenna()
        for ero in (-4, -3, -1, 0, 1, 3, 4):
            with self.subTest(huone=huone, ero=ero):
                n.lataa(tila)
                for nimi in ("SamusYPosition", "SamusPreviousYPosition"):
                    n.peli.kirjoita(nimi, oikea + ero)
                n.aja(1, "x")
                n.aja(1)
                alku = crystalspark.pommin_y(n)
                n.aja(2)
                self.assertIsNotNone(alku)
                kelpaa = abs(ero) <= vara
                self.assertEqual(crystalspark.pommin_y(n) == oikea, kelpaa, (alku, oikea))

    def test_matalalle_laskettu_pommi(self):
        n = self.n
        self.rajahdyksen_loppuun()
        crystalspark.paikalle(n, 250)
        for _ in range(2):
            n.aja(3, "alas")
            n.aja(12)
        n.aja(2, "x")
        n.aja(2)
        self.assertEqual(self.neuvo(), "THE BOMB IS TOO LOW")


class Puku(unittest.TestCase):
    @functools.cache
    def tilanne():
        n = Nauhoitin(tgapu.lista(), LOHKOT)
        crystalspark.lataus_ja_temppu(n, 432)
        return n, n.tallenna()

    def setUp(self):
        self.n, tila = Puku.tilanne()
        self.n.lataa(tila)

    def test_puku_sailyy_kavellen_ja_lahtee_juostessa(self):
        n = self.n
        n.aja(40, "vasen")
        self.assertEqual((n.lue("SamusBoostTimer"), n.lue("KS_Puku")), (TAYSI, 1))
        n.aja(20, "oikea", "b")
        n.aja(2)
        self.assertEqual((n.lue("KS_Puku"), n.lue("Energy"), n.lue("PowerBombs")), (0, 50, 11))

    def test_neuvo_kun_lataus_loppui_ennen_rajahdyksen_loppua(self):
        n = Nauhoitin(tgapu.lista(), OMA)
        crystalspark.valitse(n, crystalspark.POMMIT)
        crystalspark.lataa(n)
        n.aja(36)
        n.aja(2, "ylos")
        n.aja(4, "vasen")
        crystalspark.laske_pommi(n, 192, "vasen")
        n.kunnes(lambda: n.liike == 4, enintaan=60)
        n.aja(2, "ylos")
        n.aja(6)
        n.aja(2, "ylos")
        n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)
        n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), enintaan=300)
        n.aja(2)
        self.assertEqual(tgapu.palaute(n.peli), "THE CHARGE RAN OUT")

    def test_lahtoviiva_vie_puvun(self):
        n = self.n
        n.peli.kirjoita("SamusXPosition", 60)
        n.aja(4)
        n.kunnes(lambda: n.x >= 110, "oikea")
        self.assertNotEqual(n.lue("SamusBoostTimer"), TAYSI)
        self.assertEqual(n.lue("KS_Puku"), 0)

    def test_puku_ei_kulje_ovesta(self):
        n = self.n
        self.assertEqual(n.lue("SamusBoostTimer"), TAYSI)
        for nimi in ("TG_Malli", "TG_MalliOhjaus"):
            n.peli.kirjoita(nimi, 0)
        for huone in (OMA, tg.TEKNIIKAT.index("walljump") * tg.TASOJA):
            tgapu.vaihda_huone(n.peli, huone)
            self.assertEqual((n.lue("TG_Huone"), n.lue("SamusBoostTimer") & 0xFF00), (huone, 0))


if __name__ == "__main__":
    unittest.main()
