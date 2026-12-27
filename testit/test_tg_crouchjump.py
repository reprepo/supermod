"""Crouch jumpin ja down-grabin tunnistus: palkin ikkuna on se, jossa alas-nuolen irrotus vie reunalle."""
import functools
import re
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import huoneet
import tg
from mallitekija import Nauhoitin

HUONE = tg.TEKNIIKAT.index("crouchjump") * tg.TASOJA + 1    # helppo: yksi 8 laatan reuna
REUNA = 21 * 16


@functools.cache
def reunan_vieressa():
    n = Nauhoitin(tgapu.lista(), HUONE)
    n.kunnes(lambda: n.x >= 140, "oikea")
    n.aja(20)
    return n, n.tallenna()


class Reuna(unittest.TestCase):
    def hyppy(self, irrotus, kyykky=True, alas=("a", "alas"), kesto=3, jalkeen=("oikea",), viive=0):
        """Irrotus = monesko hypyn ruutu on ensimmäinen ilman alas-nuolta.

        Palauttaa (pääsi reunalle, TG_PalkkiTulos, TG_PalkkiArvo, putki, palaute)."""
        n, tila = reunan_vieressa()
        n.lataa(tila)
        for nimi, arvo in (("TG_Putki", 5), ("TG_PalkkiAika", 0), ("TG_PalkkiTulos", 9)):
            n.peli.kirjoita(nimi, arvo)
        if kyykky:
            n.aja(1, "alas")
            n.aja(10)
        n.aja(6, "a")
        n.aja(irrotus - kesto - 6, "oikea", "a")
        n.aja(kesto, *alas)
        n.aja(viive)
        ylos, aika, teksti = False, 0, ""
        for _ in range(100):
            n.aja(1, *jalkeen)
            ylos = ylos or n.y < REUNA and n.lue("SamusYDirection") == 0
            if n.lue("TG_PalkkiAika") and not aika:
                aika, teksti = 1, tgapu.palaute(n.peli)
        arvo = n.lue("TG_PalkkiArvo")
        return ylos, n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_Putki"), teksti

    def test_ikkuna_on_sama_kuin_pelissa(self):
        ikkuna = [i for i in range(34, 62) if self.hyppy(i)[0]]
        self.assertEqual(ikkuna, list(range(ikkuna[0], ikkuna[0] + 13)))
        for irrotus in range(ikkuna[0] - 4, ikkuna[-1] + 5):
            with self.subTest(irrotus=irrotus):
                ylos, tulos, arvo, putki, _ = self.hyppy(irrotus)
                kohta = irrotus - ikkuna[0]
                self.assertEqual((tulos, putki), (1, 6) if ylos else (0 if kohta < 0 else 2, 0))
                self.assertAlmostEqual(arvo, kohta, delta=1)

    def test_liian_aikaisin_nakyy_palkissa_kaukaakin(self):
        for irrotus in (28, 32):
            with self.subTest(irrotus=irrotus):
                _, tulos, arvo, _, _ = self.hyppy(irrotus)
                self.assertEqual(tulos, 0)
                self.assertAlmostEqual(arvo, irrotus - 41, delta=2)

    def test_neuvot(self):
        for odotettu, valinnat in (
                ("CROUCH BEFORE", {"kyykky": False}),
                ("ALONE FIRST", {"alas": ("a", "alas", "oikea"), "kesto": 8}),
                ("RIGHT AFTER", {"jalkeen": ()})):
            with self.subTest(odotettu):
                ylos, tulos, _, putki, teksti = self.hyppy(47, **valinnat)
                self.assertEqual((ylos, tulos, putki), (False, 9, 0))    # 9 = ei palkkia, vaan neuvo
                self.assertIn(odotettu, teksti)

    def test_kumpikaan_yksin_ei_riita(self):
        for valinnat in ({"kyykky": False}, {"alas": ("a", "oikea")}):
            for irrotus in range(20, 70, 2):
                with self.subTest(irrotus=irrotus, **valinnat):
                    self.assertFalse(self.hyppy(irrotus, **valinnat)[0])

    def test_tavallinen_hyppy_ei_anna_palautetta(self):
        self.assertEqual(self.hyppy(30, alas=("a",))[1:], (9, self.hyppy(30, alas=("a",))[2], 5, ""))


class Portti(unittest.TestCase):
    """Maalin edessä oleva pylväs aukeaa vain, kun jokaiselle reunalle on noustu crouch jumpilla."""

    def seinahypylla(self, taso, x):
        """Yhden seinän hypyllä ylimmälle reunalle ja maalia kohti."""
        n = Nauhoitin(tgapu.lista(), HUONE + taso - 2)
        n.kunnes(lambda: n.x >= x, "oikea")
        n.aja(1, "oikea", "a")
        n.seinahyppy("oikea")
        n.aja(18, "vasen", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea", "a")
        return n

    def test_seinahypylla_ei_paase_maaliin(self):
        n = self.seinahypylla(2, 110)
        self.assertLess(n.y, REUNA)
        self.assertIn("EVERY LEDGE", tgapu.palaute(n.peli))
        n.aja(120, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_yksi_reuna_kolmesta_ei_riita(self):
        """Taso 3: kaksi ensimmäistä reunaa crouch jumpilla, viimeinen ilman."""
        n = Nauhoitin(tgapu.lista(), HUONE + 1)
        n.kunnes(lambda: n.x >= 40, "oikea")
        n.peli.kirjoita("CJ_Noustu", 0b011)
        n.kunnes(lambda: n.x >= 60, "oikea")
        n.peli.kirjoita("SamusXPosition", 25 * 16)
        n.peli.kirjoita("SamusYPosition", 19 * 16 - 22)
        n.aja(40)
        n.peli.kirjoita("CJ_Noustu", 0b011)
        n.aja(40)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        n.peli.kirjoita("CJ_Noustu", 0b111)
        n.aja(5)
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_taulukko_on_sama_kuin_kartoissa(self):
        """Pylväs seisoo taulukon ylimmällä reunalla, ja jokaisella rivillä on lattiaa, jonka päällä mahtuu seisomaan."""
        koodi = (Path(__file__).parents[1] / "src/tg/tekniikat/crouchjump.asm").read_text(encoding="utf-8")
        taulukot = dict(re.findall(r"^  \.t(\d): dw (.*)$", koodi, re.M))
        self.assertEqual(taulukot.pop("1"), "0")
        for taso, rivi in taulukot.items():
            reunat = [int(osa.removesuffix("*16")) for osa in rivi.split(", ")[:-1]]
            kartta = next(k for k in huoneet.kartat(huoneet.KARTAT / "tg") if k.nimi == f"crouchjump_{taso}")
            este = next(sanat for _, sanat in kartta.lisat if sanat[:2] == ["plm", "TG_PLM_Este"])
            self.assertEqual(int(este[3]) + 4, reunat[-1], kartta.nimi)
            self.assertEqual(reunat, sorted(reunat, reverse=True), kartta.nimi)
            ilmaa = [[s >> 12 == huoneet.TYYPIT["ilma"] for s, _ in laatat] for laatat in kartta.etuala]
            for y in reunat:
                self.assertTrue(any(ilmaa[y - 1][x] and ilmaa[y - 3][x] and not ilmaa[y][x] for x in range(1, len(ilmaa[0]) - 1)))


if __name__ == "__main__":
    unittest.main()
