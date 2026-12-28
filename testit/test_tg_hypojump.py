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

    def test_hyppy_ilman_suuntaa_ei_nollaa_ikkunaa(self):
        """Hypyn painaminen ilman suuntaa kesken $0B-ikkunan ei saa hylätä saman ikkunan aitoa hypo jumpia."""
        n, alku = seinalla(NORMAALI)
        n.lataa(alku)
        n.aja(1, "vasen")
        n.aja(1, "a")
        self.assertEqual(tgapu.palaute(n.peli), "HOLD AWAY FROM THE WALL")
        n.aja(4, "vasen")
        n.aja(1, "vasen", "a")
        n.aja(2)
        self.assertEqual((n.lue("TG_PalkkiTulos"), n.lue("HY_Tehty")), (1, 1))

    def test_seinaan_pain_ohjaus_neuvoo_poispain_eika_late(self):
        """Seinään päin ohjaus + hyppy kesken $0B-ikkunan neuvoo poispäin eikä väitä LATE."""
        n, alku = seinalla(VAPAA)
        n.lataa(alku)
        n.aja(2, "vasen")
        n.aja(1, "oikea", "a")
        n.aja(2)
        self.assertEqual(tgapu.palaute(n.peli), "HOLD AWAY FROM THE WALL")


class PylvasJaKartta(unittest.TestCase):
    def kiipea_aikaisella(self):
        """Kiipeää hypojump_2:n ylätasanteelle aikaisella seinähypyllä (viive=2 -> EARLY, HY_Tehty=0)."""
        n = Nauhoitin(tgapu.lista(), HELPPO)
        n.kunnes(lambda: n.x >= 270, "oikea", "b", enintaan=250)
        n.aja(16, "oikea", "b", "a")
        n.kunnes(lambda: n.lue("SamusAnimationFrame") == 0x0B, "vasen", enintaan=20)
        n.aja(2, "vasen")
        n.aja(1, "vasen", "a")
        n.aja(18, "vasen", "a")
        n.aja(22, "oikea", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=120)
        self.assertEqual((n.lue("HY_Tehty"), n.lue("TGP_Auki")), (0, 0))
        self.assertLess(n.y, 17 * 16)
        return n

    def test_pylvaan_yli_ei_paase_ilman_hypojumpia(self):
        """Tasoilla 2 ja 3 kiinni olevan pylvään päällä on katto, jottei yli voi hypätä 0 hypo jumpilla."""
        n = self.kiipea_aikaisella()
        n.kunnes(lambda: n.x >= 39 * 16, "oikea", enintaan=250)
        n.aja(30, "oikea", "a")
        n.aja(30, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, 0))
        self.assertLess(n.x, 41 * 16)

        # Varmista myös taso 3: pylvään (sarake 41, rivit 6-9) päällä rivit 3-5 ovat kiinteitä
        kartta3 = (tg.KARTAT / "hypojump_3.txt").read_text().splitlines()
        rivit3 = kartta3[kartta3.index("[kartta]") + 1 : kartta3.index("[kartta]") + 33]
        for rivi in (3, 4, 5):
            self.assertNotEqual(rivit3[rivi][41], ".")

    def test_pylvas_ei_aukea_vaarasta_seinasta_eika_kahdesta_samasta(self):
        """Pylväs vaatii tason 2 ulkoneman seinän ja tason 3 molemmat seinät, ei itse pylvästä tai 2x samaa seinää."""
        # Taso 2: hypo jump itse pylväästä ei avaa pylvästä
        n = self.kiipea_aikaisella()
        hypojump.viivastetty_hyppy(n, 39 * 16, viive=6, ylhaalle=False)
        n.aja(4)
        self.assertEqual((n.lue("HY_Tehty"), n.lue("TGP_Auki")), (0, 0))

        # Taso 3: kaksi hypo jumpia 1. seinältä ei avaa pylvästä (vaatii molemmat seinät)
        n3 = Nauhoitin(tgapu.lista(), NORMAALI)
        hypojump.viivastetty_hyppy(n3, 18 * 16 + 6, viive=7, ylhaalle=False)
        n3.kunnes(lambda: n3.liike in (0, 1), "vasen", enintaan=120)
        self.assertEqual((n3.lue("HY_Tehty"), n3.lue("TGP_Auki")), (1, 0))
        hypojump.viivastetty_hyppy(n3, 18 * 16 + 6, viive=7, ylhaalle=False)
        n3.aja(4)
        self.assertEqual((n3.lue("HY_Tehty"), n3.lue("TGP_Auki")), (1, 0))

    def test_vapaalla_tasolla_ei_ole_maalimerkintoja(self):
        """Vapaalla tasolla (hypojump_1) ei ole maalin jadelattiaa eikä maaliviivaa."""
        teksti = (tg.KARTAT / "hypojump_1.txt").read_text()
        self.assertNotIn("Lll", teksti)
        self.assertEqual(teksti.count(" viiva"), 1)


if __name__ == "__main__":
    unittest.main()
