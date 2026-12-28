"""Flash suit: varastoitu spark, mikä sen laukaisee ja vie, hissin ikkuna, neuvot, ammusten eheys ja tilan siirtymättömyys."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import flashsuit                # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, KANTO, HISSI, TARKKA = (tg.huoneen_numero(f"flashsuit_{t}") for t in (1, 2, 3, 4))
AMMUKSET = ("Missiles", "MaxMissiles", "SuperMissiles", "MaxSuperMissiles", "PowerBombs", "MaxPowerBombs")


@functools.cache
def puettu(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    flashsuit.kavele(n, flashsuit.VAALEA)
    n.aja(6)
    return n, n.tallenna()


@functools.cache
def rajahtaa(huone):
    """Pommi on laskettu oikealle korkeudelle, ja Samus seisoo hissillä."""
    n = Nauhoitin(tgapu.lista(), huone)
    flashsuit.hissille(n)
    return n, n.tallenna()


def varastossa(n):
    return n.lue("FS_Puku") == 1 and n.lue("SpecialPaletteTimer") > 0


class Varasto(unittest.TestCase):
    def setUp(self):
        self.n, self.alku = puettu(VAPAA)
        self.n.lataa(self.alku)

    def test_vaalea_lattia_antaa_sparkin(self):
        self.assertTrue(varastossa(self.n))
        self.assertEqual(tgapu.palaute(self.n.peli), "A SPARK IS STORED")

    def test_spark_kestaa_kaiken_paitsi_suoran_hypyn(self):
        n = self.n
        for nimi, liikkeet in {"odotus": [(400,)], "kävely": [(60, "oikea")], "juoksu": [(60, "oikea", "b")],
                               "voltti": [(6, "oikea"), (60, "oikea", "a")], "kyykky": [(3, "alas"), (30,), (3, "ylos"), (20,)],
                               "pallo": [(3, "alas"), (12,), (3, "alas"), (30, "oikea")]}.items():
            with self.subTest(nimi):
                n.lataa(self.alku)
                for ruutuja, *napit in liikkeet:
                    n.aja(ruutuja, *napit)
                self.assertTrue(varastossa(n))
                self.assertEqual(n.lue("TG_Putki"), 0)

    def test_suora_hyppy_laukaisee_sparkin(self):
        n = self.n
        flashsuit.laukaise(n)
        self.assertLess(n.y, 12 * 16)
        self.assertEqual((n.lue("TG_Putki"), n.lue("SpecialPaletteTimer")), (1, 0))

    def test_lahtoviiva_vie_sparkin(self):
        n = self.n
        n.kunnes(lambda: n.x <= 60, "vasen")
        n.kunnes(lambda: n.x >= 100, "oikea")
        n.aja(4)
        self.assertEqual([n.lue(k) for k in ("FS_Puku", "SpecialSamusPaletteType", "SpecialPaletteTimer")], [0, 0, 0])
        n.aja(20, "a")
        self.assertNotEqual(n.liike, 0x1B)

    def test_spark_ei_kulje_ovesta(self):
        n = self.n
        for nimi in ("TG_Malli", "TG_MalliOhjaus"):
            n.peli.kirjoita(nimi, 0)
        for huone in (KANTO, tg.huoneen_numero("walljump_1")):
            tgapu.vaihda_huone(n.peli, huone)
            self.assertEqual([n.lue(k) for k in ("TG_Huone", "SpecialSamusPaletteType", "SpecialPaletteTimer")], [huone, 0, 0])

    def test_liian_aikainen_laukaisu_ei_avaa_pylvasta(self):
        n, alku = puettu(KANTO)
        n.lataa(alku)
        flashsuit.laukaise(n)
        self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, "THAT JUMP FIRED IT TOO SOON"))
        n.kunnes(lambda: n.y == 27 * 16 - 21 and n.liike in (0, 1), enintaan=200)
        n.aja(4)
        self.assertTrue(varastossa(n), "lattia antaa uuden")


class Hissi(unittest.TestCase):
    def kokeile(self, huone, ero):
        n, alku = rajahtaa(huone)
        n.lataa(alku)
        flashsuit.hissin_lahto(n, ero)
        n.aja(3)
        return n

    def test_tarkalla_tasolla_ikkuna_on_yksi_ruutu(self):
        for ero, neuvo in ((-3, "YOU PRESSED DOWN TOO EARLY"), (-1, "YOU PRESSED DOWN TOO EARLY"), (0, None), (1, None), (4, None)):
            with self.subTest(ero=ero):
                n = self.kokeile(TARKKA, ero)
                self.assertEqual((varastossa(n), n.lue("ElevatorStatus")), (ero == 0, int(ero == 0)))
                if neuvo:
                    self.assertEqual(tgapu.palaute(n.peli), neuvo)
                if ero > 0:
                    self.assertEqual(n.lue("TG_PalkkiTulos"), 2)

    def test_helpolla_tasolla_painallus_saa_heittaa_nelja_ruutua(self):
        for ero in (-5, -4, -1, 0, 1, 4, 5):
            with self.subTest(ero=ero):
                n = self.kokeile(HISSI, ero)
                self.assertEqual((varastossa(n), n.lue("ElevatorStatus")), (abs(ero) <= 4,) + (int(abs(ero) <= 4),))

    def test_uusi_yritys_heti(self):
        for huone in (HISSI, TARKKA):
            with self.subTest(huone=huone):
                n = self.kokeile(huone, 9)
                n.aja(40)
                self.assertEqual((n.lue("PowerBombs"), n.lue("Energy"), n.lue("SelectedHUDItem")), (11, 50, 3))
                self.assertLess(n.y, flashsuit.YLA)

    def test_neuvo_kertoo_puuttuvan_ehdon(self):
        n, alku = rajahtaa(HISSI)
        for neuvo, ennen, napit in (("PRESS DOWN AS IT ENDS", (), flashsuit.VALMIINA), ("HOLD ONLY THE FOUR BUTTONS", (), ("l", "alas", "x")),
                                    ("STAND WHERE THE BOMB WAS", ((15, "vasen"), (10,)), flashsuit.KAIKKI)):
            with self.subTest(neuvo):
                n.lataa(alku)
                kesto = flashsuit.rajahdyksen_kesto(n)
                kulunut = 0
                for ruutuja, *suunta in ennen:
                    n.aja(ruutuja, *suunta)
                    kulunut += ruutuja
                n.aja(kesto - 1 - kulunut)
                n.aja(24, *napit)
                self.assertEqual(tgapu.palaute(n.peli), neuvo)

    def test_ammukset_sailyvat_ehjina(self):
        """Keskeytynyt flash ei vähennä ammuksia eikä laskuri mene nollan ali."""
        n = self.kokeile(TARKKA, 0)
        ennen = [n.lue(k) for k in AMMUKSET]
        self.assertEqual(ennen[:4] + ennen[5:], [10, 10, 10, 10, 11])
        flashsuit.alas(n)
        n.aja(200)
        self.assertEqual([n.lue(k) for k in AMMUKSET], ennen)

    def test_hukattu_spark_alhaalla_aloittaa_huoneen_alusta(self):
        n = self.kokeile(HISSI, 0)
        flashsuit.alas(n)
        n.kunnes(lambda: n.x >= 20 * 16, "oikea")
        flashsuit.laukaise(n)
        for nimi in ("TG_Malli", "TG_MalliOhjaus"):
            n.peli.kirjoita(nimi, 0)
        n.peli.aja_kunnes(lambda: n.lue("TG_Siirto"), 300)
        tgapu.odota_huone(n.peli)
        self.assertEqual((n.lue("TG_Huone"), n.lue("ElevatorStatus"), n.lue("SpecialPaletteTimer")), (HISSI, 0, 0))
        self.assertLess(n.x, 64)

    def test_paluu_lahtoviivalle_hissimatkan_jalkeen_nollaa_hissin(self):
        """Läpäisyn jälkeen paluureitiltä lähtöviivalle palattaessa hissi ja ammukset nollautuvat uuteen yritykseen."""
        n = self.kokeile(HISSI, 0)
        flashsuit.alas(n)
        flashsuit.kavele(n, 44 * 16)
        flashsuit.laukaise(n)
        n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
        self.assertEqual(n.lue("FS_Alhaalla"), 1)
        n.kunnes(lambda: n.x <= 264 and n.y >= 290, "vasen", enintaan=600)
        n.aja(4)
        n.aja(24, "a")
        n.aja(12, "vasen", "a")
        n.kunnes(lambda: n.liike in (0, 1), enintaan=100)
        n.aja(4)
        n.kunnes(lambda: n.y <= 185, "a", enintaan=60)
        n.aja(20, "vasen", "a")
        n.kunnes(lambda: n.liike in (0, 1), "vasen", enintaan=100)
        n.kunnes(lambda: n.x <= 60, "vasen", enintaan=300)
        n.kunnes(lambda: n.x >= 100, "oikea", enintaan=200)
        n.aja(4)
        self.assertEqual((n.lue("FS_Alhaalla"), n.lue("FS_Uusi"), n.lue("PowerBombs"), n.lue("Energy")), (0, 0, 11, 50))
        self.assertEqual(n.lue("Enemy_YPosition"), flashsuit.YLA + 2)
        flashsuit.hissille(n)
        flashsuit.hissin_lahto(n, 0)
        n.aja(3)
        self.assertEqual((varastossa(n), n.lue("ElevatorStatus")), (True, 1))

    def test_spark_ei_seuraa_listaan(self):
        n = self.kokeile(HISSI, 0)
        flashsuit.alas(n)
        for nimi in ("TG_Malli", "TG_MalliOhjaus"):
            n.peli.kirjoita(nimi, 0)
        n.peli.kirjoita("TG_Kohde", 0xFFFF)               # !TG_Listaan
        n.peli.kirjoita("TG_Siirto", 1)
        tgapu.odota_lista(n.peli)
        tgapu.huoneeseen(n.peli, tg.huoneen_numero("walljump_1"))
        self.assertEqual([n.lue(k) for k in ("SpecialSamusPaletteType", "SpecialPaletteTimer", "ElevatorStatus", "PowerBombs")], [0] * 4)


if __name__ == "__main__":
    unittest.main()
