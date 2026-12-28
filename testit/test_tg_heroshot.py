"""Hero shot: vain kaukaa juosten tai pudoten ammuttu laukaus osuu, ja neuvo kertoo syyn."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import heroshot                 # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, LYHYT, PITKA, KUILU = (tg.TEKNIIKAT.index("heroshot") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class HeroShot(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        return self.n

    def juosten(self, huone, x):
        n = self.alku(huone)
        try:
            heroshot.juoksulaukaus(n, x)
        except TimeoutError:
            pass
        n.aja(2)
        return n.lue("TGP_Auki"), tgapu.palaute(n.peli)

    def paikaltaan(self, huone, x):
        n = self.alku(huone)
        n.kunnes(lambda: n.x >= x, "oikea", enintaan=900)
        n.aja(20)
        n.aja(2, "x")
        n.aja(80)
        return n.lue("TGP_Auki"), tgapu.palaute(n.peli)

    def test_juosten_osuu_kaukaa(self):
        self.assertEqual(self.juosten(LYHYT, 215), (1, ""))

    def test_lahelta_ammuttu_ei_kelpaa(self):
        self.assertEqual(self.juosten(LYHYT, 380), (0, "SHOOT FROM FARTHER AWAY"))

    def test_paikaltaan_laukaus_katoaa(self):
        self.assertEqual(self.paikaltaan(LYHYT, 215), (0, "THE SHOT WENT OUT OF VIEW"))

    def test_seinaan_osunut_laukaus_ei_kadonnut_kuvasta(self):
        for huone, napit in ((LYHYT, ("ylos",)), (LYHYT, ("l",)), (PITKA, ("ylos",))):
            with self.subTest(huone=huone, napit=napit):
                n = self.alku(huone)
                n.aja(60, "oikea")
                n.aja(20)
                n.aja(4, *napit)
                n.aja(2, "x", *napit)
                n.aja(80, *napit)
                self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, "THE SHOT MISSED THE TARGET"))

    def test_pitkalla_tasolla_paikaltaan_ei_osu_mistaan(self):
        for x in (240, 400, 560, 640):
            with self.subTest(x=x):
                self.assertEqual(self.paikaltaan(PITKA, x)[0], 0)

    def test_pitkalla_tasolla_speed_boosterin_vauhti_riittaa(self):
        self.assertEqual(self.juosten(PITKA, 300), (1, ""))

    def test_vapaalla_tasolla_taulu_palaa_ja_putki_kasvaa(self):
        n = self.alku(VAPAA)
        heroshot.taso_1(n)
        self.assertEqual(n.lue("TG_Putki"), 2)
        n.aja(80)
        self.assertEqual(n.lue("TGP_Taulut"), 0)

    def test_osuma_ei_katkaise_putkea_kun_taulu_palaa(self):
        n = self.alku(VAPAA)
        heroshot.juoksulaukaus(n, 290)
        n.aja(90)
        self.assertEqual((n.lue("TG_Putki"), n.lue("TGP_Taulut"), tgapu.palaute(n.peli)), (1, 0, ""))

    def test_kuilussa_laukaus_osuu_pudotessa(self):
        for y, tulos in ((440, 1), (640, 0)):
            with self.subTest(y=y):
                n = self.alku(KUILU)
                n.kunnes(lambda: n.x >= 164, "oikea", enintaan=200)
                n.kunnes(lambda: n.y > y, "alas", enintaan=300)
                n.aja(2, "alas", "x")
                n.aja(120, "alas")
                self.assertEqual(n.lue("TGP_Auki"), tulos)
