"""Speedballin tunnistus: ajoituspalkin ikkuna on täsmälleen se, jossa pallo pysyy sinisenä. Raosta ei pääse muuten."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin

HUONE = tg.huoneen_numero("speedball_2")
LOHKOT = {2: (61,), 3: (54, 110), 4: (63,), 5: (61,)}       # vauhtilohkojen ensimmäinen sarake
KAISTALE = {4: 53, 5: 51}                                   # laavan ja raon välisen kaistaleen ensimmäinen sarake
SININEN = 4


def porras(n):
    return n.lue("SamusBoostTimer") >> 8


def etumerkki(arvo):
    return arvo - 0x10000 * (arvo > 0x7FFF)


@functools.cache
def sinisena(huone=HUONE):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: porras(n) == SININEN, "oikea", "b")
    return n, n.tallenna()


@functools.cache
def laskeutuu(hyppy):
    """Ruudut hypyn alusta siihen, kun Samus on taas maassa."""
    n, tila = sinisena()
    n.lataa(tila)
    n.aja(hyppy, "oikea", "b", "a")
    return hyppy + n.kunnes(lambda: n.liike in (0, 1), "oikea", "b")


class Ajoitus(unittest.TestCase):
    def pallo(self, hyppy, viimeinen, valissa=("a", "b"), lopuksi=("oikea", "b")):
        """viimeinen = ruutu, jolla alas painetaan toisen kerran, laskeutumisesta laskien.

        Palauttaa (sininen pallo, TG_PalkkiTulos, TG_PalkkiArvo, putki, palkin aika)."""
        lento = laskeutuu(hyppy)
        n, tila = sinisena()
        n.lataa(tila)
        for nimi, arvo in (("TG_Putki", 5), ("TG_PalkkiAika", 0), ("TG_PalkkiTulos", 9)):
            n.peli.kirjoita(nimi, arvo)
        n.aja(hyppy, "oikea", "b", "a")
        n.aja(lento + viimeinen - hyppy - 3, "oikea", "b")
        n.aja(1, "alas", "b")
        n.aja(1, *valissa)
        n.aja(1, "alas", "b")
        n.aja(26, *lopuksi)
        return (n.liike == 4 and porras(n) == SININEN, n.lue("TG_PalkkiTulos"), etumerkki(n.lue("TG_PalkkiArvo")),
                n.lue("TG_Putki"), n.lue("TG_PalkkiAika"))

    def test_ikkuna_on_sama_kuin_pelissa(self):
        for hyppy in (1, 3, 6):
            onnistui = 0
            for viimeinen in range(-11, 1):
                with self.subTest(hyppy=hyppy, viimeinen=viimeinen):
                    sininen, tulos, arvo, putki, aika = self.pallo(hyppy, viimeinen)
                    onnistui += sininen
                    self.assertEqual(putki, 6 if sininen else 0)
                    self.assertEqual(sininen, tulos == 1)
                    self.assertEqual(sininen, 0 <= arvo < 9)
                    self.assertGreater(aika, 0)
            self.assertIn(onnistui, (8, 9, 10))

    def test_laskeutumisen_jalkeen_painettu_on_myohassa(self):
        self.assertEqual(self.pallo(3, 1)[:4], (False, 2, 9, 0))

    def test_ilman_hyppynappia_tai_suuntaa_vauhti_katoaa(self):
        for napit, neuvo in (({"valissa": ("b",)}, "WHILE PRESSING"), ({"lopuksi": ("b",)}, "HOLD FORWARD WHEN YOU LAND")):
            with self.subTest(napit):
                sininen, tulos, _, putki, _ = self.pallo(3, -3, **napit)
                self.assertEqual((sininen, tulos, putki), (False, 9, 0))        # 9 = ei palkkia, vaan neuvo
                self.assertIn(neuvo, tgapu.palaute(sinisena()[0].peli))

    def test_tavallinen_mockball_ei_riita(self):
        """Ajoitus on oikea, mutta Samus ei ole vielä sininen: lohkot pysäyttävät pallon, ja neuvo kertoo syyn."""
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.x >= 740, "oikea")
        n.aja(18, "oikea", "b")
        n.aja(3, "oikea", "b", "a")
        n.aja(12, "oikea", "b")
        n.aja(1, "alas", "b")
        n.aja(1, "a", "b")
        n.aja(1, "alas", "b")
        n.kunnes(lambda: n.lue("TG_PalkkiAika"), "oikea", "b", enintaan=40)
        self.assertGreater(n.lue("SamusXExtraRunSpeed") + n.lue("SamusXExtraRunSubSpeed"), 0, "vauhti ei säilynyt")
        self.assertIn("LONGER TO FLASH", tgapu.palaute(n.peli))
        n.aja(60, "oikea", "b")
        self.assertEqual((n.liike, n.lue("TG_Putki")), (4, 0))
        self.assertLess(n.x, 16 * LOHKOT[2][0])


class Raot(unittest.TestCase):
    """Raosta ei pääse muuten kuin speedballilla."""

    def eteen(self, taso, k):
        """Samus raon eteen sinisenä. Laavan takana kaistale on lyhyt, joten vauhti annetaan muistista."""
        sarake = LOHKOT[taso][k]
        n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"speedball_{taso}"))
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
        x = 16 * (KAISTALE[taso] + 3 if taso in KAISTALE else sarake - 12)
        for nimi in ("SamusXPosition", "SamusPreviousXPosition"):
            n.peli.kirjoita(nimi, x)
        n.aja(8)
        return n, 16 * sarake

    def tarkista(self, taso):
        for k in range(len(LOHKOT[taso])):
            n, raja = self.eteen(taso, k)
            tila = n.tallenna()

            def sinisena_eteen(ruutuja):
                for _ in range(ruutuja):
                    n.peli.kirjoita("SamusRunningMomentumFlag", 1)
                    n.peli.kirjoita("SamusBoostTimer", 0x0401)
                    n.aja(1, "oikea", "b")

            def palloksi():
                n.aja(3)
                for _ in range(2):
                    n.aja(1, "alas")
                    n.aja(12)

            def shinespark():
                sinisena_eteen(6)
                n.aja(12, "alas")
                n.aja(6, "a")
                n.aja(40, "a", "oikea")
            keinot = {
                "juoksu sinisenä": lambda: sinisena_eteen(90),
                "hyppy sinisenä": lambda: (sinisena_eteen(6), n.aja(90, "oikea", "b", "a")),
                "hidas pallo": lambda: (palloksi(), n.aja(120, "oikea", "b")),
                "palloksi maassa sinisenä": lambda: (sinisena_eteen(6), palloksi(), n.aja(90, "oikea", "b")),
                "shinespark": shinespark,
            }
            for nimi, keino in keinot.items():
                with self.subTest(keino=nimi, rako=k):
                    n.lataa(tila)
                    n.peli.kirjoita("Energy", 900)         # tason 5 piikit eivät saa katkaista kokeilua
                    keino()
                    self.assertGreater(n.x, raja - 16 * 9)
                    self.assertLess(n.x, raja)

    def test_kaistaleelta_paasee_takaisin(self):
        """Hidas pallo jää lohkojen eteen, ja sieltä hypätään laavan yli takaisin. Tasolla 5 piikit ovat hypyn yllä."""
        for taso in KAISTALE:
            with self.subTest(taso):
                n, _ = self.eteen(taso, 0)
                n.kunnes_pysahtyy("oikea")
                n.kunnes(lambda: n.x <= 16 * KAISTALE[taso] + 6, "vasen", "b")
                n.aja(14, "vasen", "b", "a")
                n.kunnes(lambda: n.liike in (0, 1), "vasen", "b")
                self.assertLess(n.x, 16 * 47 + 8)
                self.assertEqual(n.lue("Energy"), 50)


for _taso in LOHKOT:
    setattr(Raot, f"test_raosta_paasee_vain_speedballilla_{_taso}", lambda self, t=_taso: self.tarkista(t))


if __name__ == "__main__":
    unittest.main()
