"""Speedkeep: ikkuna on yksi ruutu osuman jälkeen, vauhti säilyy, ja muista tavoista kerrotaan, mikä meni vikaan."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import shinespark
import speedkeep                # mallitekija lisää kansion testit/mallit polkuun
from speedball import sininen, speedball

VAPAA, PYLVAS, KAYTAVA = (tg.huoneen_numero(f"speedkeep_{t}") for t in (1, 2, 3))
OIKEALLE = "oikea", "b"


def osui(n):
    return n.lue("SamusKnockbackTimer") != 0


@functools.cache
def vauhdissa(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    sininen(n)
    return n, n.tallenna()


@functools.cache
def pallona(huone, reuna, lento):
    """Pallo matkalla piikkeihin. Palauttaa myös ruudut osumaan, osuman ruutu mukana."""
    n, tila = vauhdissa(huone)
    n.lataa(tila)
    n.kunnes(lambda: n.x >= reuna, *OIKEALLE)
    if lento:
        n.aja(8, *OIKEALLE, "a")
        n.aja(lento, *OIKEALLE)
        n.aja(1, "alas", "b")
        n.aja(1, "a", "b")
        n.aja(1, "alas", "b")
        n.kunnes(lambda: n.liike == 8, *OIKEALLE)
    else:
        speedball(n)
    tila = n.tallenna()
    return n, tila, n.kunnes(lambda: osui(n), *OIKEALLE)


class Ikkuna(unittest.TestCase):
    def avaa(self, huone, reuna, lento, siirto, eteen=OIKEALLE, nappi="ylos"):
        """Avaus painetaan siirto ruutua oikean ruudun jälkeen. Palauttaa (auki, palkin tulos, palkin arvo, neuvo)."""
        n, tila, ruutuja = pallona(huone, reuna, lento)
        n.lataa(tila)
        n.peli.kirjoita("TG_PalkkiTulos", 9)
        n.aja(ruutuja + siirto, *OIKEALLE)
        n.aja(2, *eteen, nappi)
        n.aja(20 - siirto, *eteen)
        arvo = n.lue("TG_PalkkiArvo")
        return n.lue("TGP_Auki"), n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), tgapu.palaute(n.peli)

    def test_yksi_ruutu_lahtopaikasta_riippumatta(self):
        for huone, reuna, lento in ((KAYTAVA, 520, 0), (KAYTAVA, 550, 0), (KAYTAVA, 580, 0)):
            for siirto in range(-1, 3):
                with self.subTest(huone=huone, reuna=reuna, siirto=siirto):
                    auki, _, arvo, _ = self.avaa(huone, reuna, lento, siirto)
                    self.assertEqual((auki, arvo), (int(siirto == 0), siirto))

    def test_helpolla_tasolla_kolme_ruutua_ohi_riittaa(self):
        aikaisin, myohassa = "A BIT EARLY BUT IT COUNTS", "A BIT LATE BUT IT COUNTS"
        for reuna, lento in ((530, 12), (560, 14)):
            for siirto, odotus in {-3: (1, aikaisin), -1: (1, aikaisin), 1: (1, myohassa), 3: (1, myohassa)}.items():
                with self.subTest(reuna=reuna, siirto=siirto):
                    self.assertEqual(self.avaa(PYLVAS, reuna, lento, siirto)[::3], odotus)
            for siirto in (-8, 4):
                with self.subTest(reuna=reuna, siirto=siirto):
                    self.assertEqual(self.avaa(PYLVAS, reuna, lento, siirto)[0], 0)

    def test_hyppynappi_avaa_myos(self):
        self.assertEqual(self.avaa(PYLVAS, 530, 12, 0, nappi="a")[0], 1)

    def test_selvasti_liian_aikainen_nakyy_palkissa(self):
        auki, _, arvo, _ = self.avaa(PYLVAS, 530, 12, -8)
        self.assertEqual(auki, 0)
        self.assertLess(arvo, 0)

    def test_ilman_eteen_painamista_vauhti_loppuu(self):
        self.assertEqual(self.avaa(PYLVAS, 530, 12, 0, eteen=("b",))[::3], (0, "HOLD FORWARD WHEN YOU STAND"))

    def test_avaamatta_jaanyt_pallo(self):
        self.assertEqual(self.avaa(PYLVAS, 530, 12, 0, nappi="b")[::3], (0, "UNMORPH RIGHT AFTER THE HIT"))


class Vauhti(unittest.TestCase):
    def matka(self, siirto):
        n, tila, ruutuja = pallona(KAYTAVA, 550, 0)
        n.lataa(tila)
        n.aja(ruutuja + siirto, *OIKEALLE)
        n.aja(2, *OIKEALLE, "ylos")
        n.aja(30, *OIKEALLE)
        return n.lue("SamusBoostTimer") >> 8 == 4, n.liike

    def test_kaytavassa_samus_juoksee_sinisena_osuman_jalkeen(self):
        self.assertEqual(self.matka(0), (True, 1))
        for siirto in (-1, 1):                      # liian aikainen painallus jättää Samuksen palloksi, myöhäinen vie vauhdin
            self.assertNotEqual(self.matka(siirto), (True, 1))


class Neuvot(unittest.TestCase):
    def test_juosten_ja_hitaana_osuminen(self):
        n, tila = vauhdissa(PYLVAS)
        n.lataa(tila)
        n.kunnes(lambda: osui(n), *OIKEALLE)
        n.aja(1, *OIKEALLE)
        self.assertEqual(tgapu.palaute(n.peli), "HIT THE SPIKES AS A BALL")
        n = Nauhoitin(tgapu.lista(), PYLVAS)
        n.kunnes(lambda: osui(n), "oikea", enintaan=600)
        n.aja(1, "oikea")
        self.assertEqual(tgapu.palaute(n.peli), "BE BLUE WHEN YOU HIT")


    def test_toinen_osuma_samoihin_piikkeihin_ei_vaihda_neuvoa(self):
        for huone, reuna, lento, siirto, neuvo in ((PYLVAS, 530, 12, 2, "A BIT LATE BUT IT COUNTS"), (PYLVAS, 530, 12, 6, "LATE"),
                                                   (KAYTAVA, 550, 0, 2, "LATE")):
            with self.subTest(huone=huone, siirto=siirto):
                n, tila, ruutuja = pallona(huone, reuna, lento)
                n.lataa(tila)
                n.aja(ruutuja + siirto, *OIKEALLE)
                n.aja(2, *OIKEALLE, "ylos")
                n.kunnes(lambda: not osui(n), *OIKEALLE)
                n.kunnes(lambda: osui(n), *OIKEALLE, enintaan=90)
                n.aja(5, *OIKEALLE)
                self.assertEqual(tgapu.palaute(n.peli), neuvo)


class Ohitus(unittest.TestCase):
    """Pylvään läpi ei pääse muulla kuin tekniikalla."""

    def perille(self, huone, *napit, ennen=lambda n: None):
        n, tila = vauhdissa(huone)
        n.lataa(tila)
        ennen(n)
        n.aja(260, "oikea", *napit)
        return n.maalissa, n.lue("TGP_Auki")

    def test_juoksu_hyppy_pallo_ja_spark(self):
        def spark(n):
            shinespark.lataa(n)
            n.aja(8)
            shinespark.lenna(n, "oikea")
        for huone in (PYLVAS, KAYTAVA):
            for nimi, napit, ennen in (("juoksu", ("b",), lambda n: None), ("hyppy", ("b", "a"), lambda n: n.aja(4, *OIKEALLE)),
                                       ("pallo", ("b",), speedball), ("spark", ("b",), spark)):
                with self.subTest(huone=huone, tapa=nimi):
                    self.assertEqual(self.perille(huone, *napit, ennen=ennen), (False, 0))


if __name__ == "__main__":
    unittest.main()
