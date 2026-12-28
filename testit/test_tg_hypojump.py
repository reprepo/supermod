"""Hypo jump (viivästetty seinähyppy): myöhäinen ikkuna, aikainen ja myöhäinen yritys, ulkoneman kierto ja pylväs."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import hypojump
import tg

VAPAA, HELPPO, NORMAALI = (tg.huoneen_numero(f"hypojump_{t}") for t in (1, 2, 3))


@functools.cache
def seinalla(huone):
    """Samus on juuri seinähypyn $0B-kuvassa oikeaa seinää vasten."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 17 * 16 + 14, "oikea", enintaan=250)
    n.aja(1, "oikea", "a")
    n.kunnes_pysahtyy("oikea", enintaan=60)
    n.kunnes(lambda: n.lue("SamusAnimationFrame") == 0x0B, "vasen", enintaan=15)
    return n, n.tallenna()


class Ikkuna(unittest.TestCase):
    def kokeile(self, huone, viive):
        n, alku = seinalla(huone)
        n.lataa(alku)
        if viive > 0:
            n.aja(viive, "vasen")
        n.aja(1, "vasen", "a")
        n.aja(2)
        return n

    def test_vapaalla_tasolla_ikkuna_on_ruudut_4_7(self):
        for viive, tulos, putki in ((0, 0, 0), (3, 0, 0), (4, 1, 1), (7, 1, 1), (8, 2, 0)):
            with self.subTest(viive=viive):
                n = self.kokeile(VAPAA, viive)
                self.assertEqual((n.lue("TG_PalkkiTulos"), n.lue("TG_Putki")), (tulos, putki))
                self.assertGreater(n.lue("TG_PalkkiAika"), 0)

    def test_helpolla_tasolla_ikkuna_on_ruudut_5_7_ja_avaa_pylvaan(self):
        for viive, ok in ((4, False), (5, True), (7, True), (8, False)):
            with self.subTest(viive=viive):
                n = self.kokeile(HELPPO, viive)
                self.assertEqual((n.lue("TG_PalkkiTulos") == 1, n.lue("TGP_Auki") == 1), (ok, ok))

    def test_normaalilla_tasolla_ikkuna_on_ruudut_6_7(self):
        for viive, ok in ((5, False), (6, True), (7, True), (8, False)):
            with self.subTest(viive=viive):
                n = self.kokeile(NORMAALI, viive)
                self.assertEqual(n.lue("TG_PalkkiTulos") == 1, ok)

    def test_aikainen_seinahyppy_ei_avaa_pylvasta(self):
        n = self.kokeile(HELPPO, 2)
        self.assertEqual((n.lue("TG_PalkkiTulos"), n.lue("TGP_Auki")), (0, 0))
        self.assertGreater(n.lue("TG_PalkkiAika"), 0)


if __name__ == "__main__":
    unittest.main()
