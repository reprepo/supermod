"""Crouch jumpin ja down-grabin tunnistus: palkin ikkuna on se, jossa alas-nuolen irrotus vie reunalle."""
import functools
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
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


if __name__ == "__main__":
    unittest.main()
