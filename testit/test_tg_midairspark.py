"""Mid-air spark: vain ilmasta lähtenyt spark kelpaa, ja se onnistuu kävely- ja juoksuhypystä. Neuvot kertovat väärän paikan."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import midairspark              # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, PYLVAS, AUKKO, KUILU = (tg.TEKNIIKAT.index("midairspark") * tg.TASOJA + k for k in range(4))


@functools.cache
def ladattuna(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 180, "oikea", enintaan=300)
    midairspark.lataa(n)
    n.aja(8)
    return n, n.tallenna()


class MidAirSpark(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = ladattuna(huone)
        self.n.lataa(tila)
        return self.n

    def hyppy(self, huone, matka, ruutuja, *napit):
        """Juoksee matkan, hyppää voltin ja painaa ylös. Palauttaa (auki, neuvo)."""
        n = self.alku(huone)
        alku = n.x
        n.kunnes(lambda: n.x >= alku + matka, "oikea", *napit, enintaan=120)
        n.aja(ruutuja, "oikea", "a", *napit)
        n.aja(2, "ylos")
        n.aja(8)
        return n.lue("TGP_Auki"), tgapu.palaute(n.peli)

    def test_kavely_ja_juoksuhyppy_kelpaavat(self):
        for napit in ((), ("b",)):
            for matka in (20, 60):
                with self.subTest(napit=napit, matka=matka):
                    self.assertEqual(self.hyppy(PYLVAS, matka, 16, *napit), (1, ""))

    def test_paikaltaan_spark_lahtee_maasta_eika_kelpaa(self):
        n = self.alku(PYLVAS)
        n.aja(2, "ylos")
        n.aja(6)
        n.aja(6, "a")
        n.aja(4)
        self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, "RUN BEFORE YOU JUMP"))

    def test_aukon_korkeuden_neuvot(self):
        self.assertEqual(self.hyppy(AUKKO, 60, 6), (0, "TOO LOW FOR THE GAP"))
        self.assertEqual(self.hyppy(AUKKO, 60, 40), (0, "TOO HIGH FOR THE GAP"))

    def test_aukkoon_paasee_kavely_ja_juoksuhypysta(self):
        for napit in ((), ("b",)):
            with self.subTest(napit=napit):
                self.assertIn(1, [self.hyppy(AUKKO, 60, ruutuja, *napit)[0] for ruutuja in range(16, 34, 4)])
                n = self.n
                for ruutuja in range(16, 34, 4):
                    if self.hyppy(AUKKO, 60, ruutuja, *napit)[0]:
                        break
                n.aja(30, "a", "oikea")
                n.kunnes(lambda: n.liike != 0x1B, enintaan=250)
                self.assertGreater(n.x, 64 * 16)

    def test_kuilun_vieresta_lahtenyt_ei_kelpaa(self):
        self.assertEqual(self.hyppy(KUILU, 20, 20), (0, "NOT UNDER THE SHAFT"))

    def test_latauksen_loppuminen_kerrotaan(self):
        n = self.alku(PYLVAS)
        n.kunnes(lambda: not n.lue("SpecialSamusPaletteType"), enintaan=200)
        n.aja(2)
        self.assertEqual(tgapu.palaute(n.peli), "THE CHARGE RAN OUT")

    def test_lahtoviiva_vie_latauksen_ja_sulkee_esteen(self):
        self.assertEqual(self.hyppy(PYLVAS, 20, 16)[0], 1)
        n = self.n
        n.kunnes(lambda: n.liike in (0, 1), enintaan=300)
        n.kunnes(lambda: n.x < 60, "vasen", enintaan=900)
        n.kunnes(lambda: n.x > 100, "oikea", enintaan=100)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("SpecialSamusPaletteType")), (0, 0))
