"""Blue suit: puvun anto, mikä sen vie, neuvot, pylväät ja ohitukset."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import bluesuit                 # mallitekija lisää kansion testit/mallit polkuun
import crystalspark
import tg

VAPAA, KANTO, LENTO, OMA = (tg.huoneen_numero(f"bluesuit_{t}") for t in (1, 2, 3, 4))
TAYSI = 0x400                           # SamusBoostTimer


@functools.cache
def puettu(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    bluesuit.pue(n)
    return n, n.tallenna()


@functools.cache
def crystal_spark():
    n = Nauhoitin(tgapu.lista(), OMA)
    bluesuit.lataus_ja_temppu(n, 432)
    return n, n.tallenna()


def siirra(n, x, y):
    for akseli, arvo in (("X", x), ("Y", y)):
        for nimi in (f"Samus{akseli}Position", f"SamusPrevious{akseli}Position"):
            n.peli.kirjoita(nimi, arvo)


def puku(n):
    return n.lue("SamusBoostTimer") == TAYSI and not n.lue("SamusRunningMomentumFlag") and n.lue("BL_Puku") == 1


class Puku(unittest.TestCase):
    def setUp(self):
        self.n, self.alku = puettu(VAPAA)
        self.n.lataa(self.alku)

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def test_vaalea_lattia_antaa_puvun(self):
        self.assertTrue(puku(self.n))
        self.assertEqual(self.neuvo(), "BLUE SUIT  DO NOT RUN")

    def test_puku_kestaa_kaiken_paitsi_juoksun(self):
        n = self.n
        for nimi, liikkeet in {"pysähdys": [(30,)], "kävely": [(30, "oikea")], "käännös": [(20, "oikea"), (20, "vasen")],
                               "voltti": [(6, "oikea"), (30, "oikea", "a"), (30, "oikea")], "hyppy": [(30, "a"), (30,)],
                               "nappi paikallaan": [(15,), (20, "b")], "pallo": [(3, "alas"), (12,), (3, "alas"), (30, "oikea")]}.items():
            with self.subTest(nimi):
                n.lataa(self.alku)
                for ruutuja, *napit in liikkeet:
                    n.aja(ruutuja, *napit)
                self.assertTrue(puku(n))

    def test_yksi_ruutu_juoksua_vie_puvun_ja_lattia_antaa_uuden(self):
        n = self.n
        n.aja(20, "oikea")
        n.aja(1, "oikea", "b")
        n.aja(2)
        self.assertEqual((n.lue("BL_Puku"), n.lue("SamusBoostTimer") >> 8), (0, 0))
        self.assertEqual(self.neuvo(), "RUNNING TOOK THE SUIT")
        n.kunnes(lambda: n.x <= 10 * 16, "vasen")
        n.aja(4)
        self.assertTrue(puku(n))

    def test_juoksunappi_pohjassa_ei_anna_pukua(self):
        n = Nauhoitin(tgapu.lista(), VAPAA)
        n.kunnes(lambda: n.x >= bluesuit.VAALEA, "oikea", "b")
        n.aja(2, "b")
        self.assertEqual(n.lue("BL_Puku"), 0)
        self.assertEqual(tgapu.palaute(n.peli), "LET GO OF RUN FIRST")

    def test_lento_kuluttaa_puvun(self):
        n = self.n
        bluesuit.nouse_lentoon(n)
        n.aja(3)
        self.assertEqual((n.lue("BL_Puku"), n.lue("SamusBoostTimer")), (0, 0))
        self.assertEqual(self.neuvo(), "THE SPARK USED UP THE SUIT")

    def test_jokainen_seina_kasvattaa_putkea(self):
        n = self.n
        bluesuit.kavele(n, 40 * 16)
        self.assertEqual(n.lue("TG_Putki"), 3)
        # Puvun menettämisen ja uuden hakemisen jälkeen seinät kasvattavat putkea taas
        n.aja(2, "vasen", "b")
        n.aja(2)
        self.assertEqual((n.lue("BL_Puku"), n.lue("BL_Seinat"), n.lue("TG_Putki")), (0, 0, 0))
        n.kunnes(lambda: n.x <= 10 * 16, "vasen", enintaan=400)
        n.aja(4)
        self.assertTrue(puku(n))
        bluesuit.kavele(n, 40 * 16)
        self.assertEqual(n.lue("TG_Putki"), 3)

    def test_lahtoviiva_ja_ovi_vievat_puvun(self):
        n = self.n
        n.kunnes(lambda: n.x <= 60, "vasen")
        n.kunnes(lambda: n.x >= 100, "oikea")
        self.assertEqual((n.lue("BL_Puku"), n.lue("SamusBoostTimer")), (0, 0))
        n.lataa(self.alku)
        for nimi in ("TG_Malli", "TG_MalliOhjaus"):
            n.peli.kirjoita(nimi, 0)
        for huone in (KANTO, tg.huoneen_numero("walljump_1")):
            tgapu.vaihda_huone(n.peli, huone)
            self.assertEqual((n.lue("TG_Huone"), n.lue("SamusBoostTimer") & 0xFF00), (huone, 0))


class Pylvaat(unittest.TestCase):
    def alkuun(self, huone):
        n, alku = puettu(huone)
        n.lataa(alku)
        return n

    def test_kannettu_puku_avaa_pylvaan(self):
        n = self.alkuun(KANTO)
        bluesuit.taso_2(n)
        self.assertTrue(n.maalissa)

    def test_vaalealta_lattialta_lahtenyt_lento_avaa_pylvaan(self):
        n = self.alkuun(LENTO)
        bluesuit.taso_3(n)
        self.assertTrue(n.maalissa)

    def test_puku_tappaa_viholliset_ja_juoksu_ei_auta(self):
        n = self.alkuun(LENTO)
        self.assertGreater(n.lue("Enemy_health"), 0)
        bluesuit.kavele(n, 33 * 16)
        self.assertEqual((n.lue("Enemy_health"), n.lue("Energy")), (0, 99))

    def test_laavatason_puku_on_tehtava_itse(self):
        n, alku = crystal_spark()
        n.lataa(alku)
        self.assertTrue(puku(n))
        self.assertEqual(n.lue("TGP_Auki"), 0)
        n.aja(15)
        n.aja(6, "vasen", "b")
        n.aja(3)
        self.assertEqual((n.lue("BL_Puku"), n.lue("PowerBombs")), (0, 11))
        self.assertEqual(tgapu.palaute(n.peli), "RUNNING TOOK THE SUIT")

    def test_laavan_takana_tehty_puku_ei_kelpaa(self):
        """Lohkoseinän saa rikki myös juoksemalla. Kuilun alla tehty puku ei avaa pylvästä, mutta vasemmalla tehty kelpaa sen jälkeen."""
        n = Nauhoitin(tgapu.lista(), OMA)
        siirra(n, 68 * 16, 27 * 16 - 21)
        n.aja(60)
        crystalspark.valitse(n, crystalspark.POMMIT)
        crystalspark.laske_pommi(n, 432)
        n.peli.kirjoita("SpecialSamusPaletteType", 1)
        n.peli.kirjoita("SpecialPaletteTimer", 180)
        crystalspark.flash(n)
        self.assertEqual((n.lue("SamusBoostTimer"), n.lue("BL_Puku")), (TAYSI, 0))
        self.assertEqual(tgapu.palaute(n.peli), "CARRY A SUIT PAST THE LAVA")
        n.aja(15)
        bluesuit.nouse_lentoon(n)
        n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=200)
        n.aja(120, "oikea")
        self.assertLess(n.y, 14 * 16)
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, 0))
        siirra(n, 20 * 16, 27 * 16 - 21)
        n.kunnes(lambda: n.x < 60, "vasen")
        bluesuit.lataus_ja_temppu(n, 432)
        self.assertTrue(puku(n))

    def test_juoksu_ei_avaa_pylvasta(self):
        """Tasolla 2 lohkoseinät särkyvät myös juoksulla, joten pylvään on erotettava juoksu puvusta."""
        n = self.alkuun(KANTO)
        siirra(n, 50 * 16, 23 * 16 - 21)
        n.aja(4, "oikea", "b")
        n.peli.kirjoita("SamusBoostTimer", TAYSI)
        n.peli.kirjoita("SamusXExtraRunSpeed", 6)
        n.peli.kirjoita("SamusRunningMomentumFlag", 1)
        n.aja(60, "oikea", "b")
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertGreater(n.x, 54 * 16)
        n.aja(20)
        self.assertEqual(tgapu.palaute(n.peli), "BRING THE BLUE SUIT HERE")

    def test_tavallisen_latauksen_lento_ei_avaa_pylvasta(self):
        """Kattolohkot särkyvät myös juoksusta ladatulla sparkilla."""
        n = self.alkuun(LENTO)
        siirra(n, 42 * 16 + 8, 27 * 16 - 21)
        n.aja(2, "oikea", "b")
        n.aja(4)
        self.assertEqual(n.lue("BL_Puku"), 0)
        n.peli.kirjoita("SpecialSamusPaletteType", 1)
        n.peli.kirjoita("SpecialPaletteTimer", 150)
        bluesuit.nouse_lentoon(n)
        n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=200)
        n.aja(150, "oikea")
        self.assertLess(n.y, 14 * 16)
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, 0))


if __name__ == "__main__":
    unittest.main()
