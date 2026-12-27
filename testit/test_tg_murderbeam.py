"""Murder beam: osuma koko ruutuun, neuvot, säteiden kytkeminen tauolla ja kaukaiset kohteet."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import murderbeam               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, TAUKO_TASO, KAUKANA = (tg.TEKNIIKAT.index("murderbeam") * tg.TASOJA + k for k in range(3))
KAIKKI, PLASMA = 0x100F, 0x8


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 100, "oikea")
    n.aja(10)
    return n, n.tallenna()


class MurderBeam(unittest.TestCase):
    def alku(self, huone, x=None, suunta="vasen"):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        if x:
            self.n.peli.kirjoita("SamusXPosition", x)
        self.n.aja(3, suunta)
        self.n.aja(8)

    def ammu(self, lataus=66):
        self.n.aja(lataus, "x")
        self.n.aja(4)

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def test_taysi_laukaus_vasemmalle_osuu_kaikkiin_ja_taulut_palaavat(self):
        self.alku(VAPAA, 130)
        self.ammu()
        self.assertEqual((self.n.lue("TGP_Taulut"), self.n.lue("TG_Putki")), (0x3F, 1))
        self.n.aja(60)
        self.assertEqual(self.n.lue("TGP_Taulut"), 0)
        self.assertEqual(self.n.lue("SamusProjectile_Types"), 0, "säde ei jää huoneeseen")
        self.ammu()
        self.assertEqual(self.n.lue("TG_Putki"), 2)

    def test_neuvo_kertoo_miksi_sade_ei_jaanyt(self):
        for nimi, lataus, suunta, sateet, neuvo in (("vajaa", 50, "vasen", KAIKKI, "CHARGE LONGER"), ("oikealle", 66, "oikea", KAIKKI, "SHOOT STRAIGHT LEFT"),
                                                    ("ei Plasmaa", 66, "vasen", KAIKKI & ~PLASMA, "ALL FIVE BEAMS ARE NEEDED")):
            with self.subTest(nimi):
                self.alku(VAPAA, 130, suunta)
                self.n.peli.kirjoita("EquippedBeams", sateet)
                self.n.peli.kirjoita("TG_Putki", 3)
                self.ammu(lataus)
                self.assertEqual((self.neuvo(), self.n.lue("TG_Putki"), self.n.lue("TGP_Taulut")), (neuvo, 0, 0))

    def test_tason_2_neuvo_kertoo_miten_plasma_kytketaan(self):
        self.alku(TAUKO_TASO, 130)
        self.ammu()
        self.assertEqual(self.neuvo().split(), ["PAUSE", "BOOTS", "A", "TOGETHER"])

    def test_lyhyt_laukaus_ei_neuvo(self):
        self.alku(VAPAA, 130)
        self.ammu(6)
        self.assertEqual(self.n.lue("TG_PalkkiAika"), 0)

    def test_plasma_on_kytkettava_itse_ja_viiva_ottaa_sen_pois(self):
        self.alku(TAUKO_TASO)
        n = self.n
        self.assertEqual(n.lue("EquippedBeams"), KAIKKI & ~PLASMA)
        murderbeam.kytke_sateet(n)
        self.assertEqual(n.lue("EquippedBeams"), KAIKKI)
        n.kunnes(lambda: n.x < 60, "vasen")
        n.kunnes(lambda: n.x > 90, "oikea")
        self.assertEqual(n.lue("EquippedBeams"), KAIKKI & ~PLASMA)

    def test_ennen_viivaa_aloitettu_lataus_ei_kelpaa(self):
        n, _ = viivalla(VAPAA)
        self.alku(VAPAA)
        n.kunnes(lambda: n.x < 56, "vasen")
        n.aja(70, "x")
        n.kunnes(lambda: n.x > 76, "oikea", "x")
        self.assertLess(n.lue("SamusProjectile_FlareCounter"), 20)

    def test_kaukaisiin_osuu_vain_puolivalista(self):
        for x, osuu in ((200, False), (222, False), (236, True), (252, True), (268, True), (286, False)):
            with self.subTest(x=x):
                self.alku(KAUKANA, x)
                self.ammu()
                self.assertEqual(self.n.lue("TGP_Taulut") == 3, osuu)
                self.assertEqual(self.n.lue("TG_Putki"), int(osuu))

    def test_huti_ei_vie_seuraavaan_pariin(self):
        self.alku(KAUKANA, 200)
        self.ammu()
        self.assertEqual(self.neuvo(), "NOT ALL ORBS WERE HIT")
        self.n.aja(60)
        self.assertEqual((self.n.lue("TGP_Esilla"), self.n.lue("TGP_Taulut")), (3, 0))

    def test_lataus_nakyy(self):
        """Pelillä ei ole näille säteille omia värejä: ilman lainattuja lataus olisi musta."""
        self.alku(VAPAA)
        varit = self.n.peli.lue_tavut("Palettes_SpriteP6", 32)
        sini = [int.from_bytes(varit[i:i + 2], "little") >> 10 for i in range(2, 32, 2)]
        self.assertGreater(max(sini), 24)


if __name__ == "__main__":
    unittest.main()
