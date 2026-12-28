"""Jatkuva vino bomb jump: toisen pommin ikkuna, neuvot ja portti, jonka vain työnnöt ilmassa avaavat."""
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
from mallit import cwbj as malli, vinobomb

IKKUNA = range(23, 31)          # toisen pommin ruutu työnnöstä


def huone(taso):
    return Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"cwbj_{taso}"))


def laskeudu(n, *napit):
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, *napit)


class Rytmi(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.n = huone(1)
        cls.n.kunnes(lambda: cls.n.x >= 100, "oikea")
        vinobomb.palloksi(cls.n)
        cls.maassa = cls.n.tallenna()
        malli.ketju(cls.n, 0)                   # ensimmäinen työntö maasta
        cls.tila = cls.n.tallenna()

    def setUp(self):
        self.n.lataa(self.tila)

    def kierros(self, pommi, takaisin="vasen"):
        """Montako työntöä kierroksesta tuli, kun toinen pommi lasketaan ruudulla pommi."""
        try:
            malli.tyontoon(self.n, (0, 1, "x"), (12, 99, takaisin), (pommi, pommi + 1, "x"))
            malli.tyontoon(self.n, (10, 26, "oikea"))
        except TimeoutError:
            laskeudu(self.n)
            self.n.aja(1)
        return self.n.lue("CB_Tyontoja")

    def test_ikkuna_on_sama_kuin_pelissa(self):
        for pommi in range(IKKUNA[0] - 4, IKKUNA[-1] + 5):
            with self.subTest(pommi=pommi):
                self.n.lataa(self.tila)
                tyontoja, kohta = self.kierros(pommi), pommi - IKKUNA[0]
                self.assertEqual(tyontoja, 2 if pommi in IKKUNA else 0)
                tulos = 1 if pommi in IKKUNA else 0 if kohta < 0 else 2
                self.assertEqual((self.n.lue("TG_PalkkiTulos"), self.n.lue("TG_PalkkiArvo")), (tulos, kohta & 0xFFFF))
                self.assertEqual(self.n.lue("TG_Putki"), tyontoja)

    def test_toinen_pommi_puuttuu(self):
        self.assertEqual(self.kierros(200), 0)
        self.assertIn("ANOTHER BOMB AT THE PEAK", tgapu.palaute(self.n.peli))

    def test_ensimmainen_pommi_vaaraan_aikaan(self):
        n = self.n
        for ruutu, teksti in ((6, "1ST BOMB TOO LATE"), (12, "1ST BOMB TOO LATE")):
            with self.subTest(ruutu=ruutu):
                n.lataa(self.tila)
                for k in range(80):
                    n.aja(1, *(["x"] if k in (ruutu, 28) else []), *(["vasen"] if k >= 12 else []))
                    if k > 20 and n.lue("SamusYDirection") == 0:
                        break
                n.aja(2)
                self.assertIn(teksti, tgapu.palaute(n.peli))

    def test_ensimmainen_pommi_liian_aikaisin(self):
        n = self.n
        n.lataa(self.maassa)
        n.aja(1, "x")
        for k in range(75):
            n.aja(1, *(["x"] if k == 44 else []), *(["oikea"] if k < 2 else []))
        laskeudu(n)
        n.aja(2)
        self.assertIn("1ST BOMB TOO EARLY", tgapu.palaute(n.peli))

    def test_pommia_ei_tullut(self):
        self.n.aja(20)
        laskeudu(self.n)
        self.n.aja(2)
        self.assertIn("BOMB RIGHT AFTER THE PUSH", tgapu.palaute(self.n.peli))

    def test_onnistunut_ketju_loppuu_ilman_virhetekstia(self):
        malli.ketju_jatkuu(self.n, 2)
        self.assertEqual(self.n.lue("TG_Putki"), 2)
        self.n.aja(20, "oikea")
        laskeudu(self.n, "oikea")
        self.n.aja(2)
        self.assertEqual(self.n.lue("TG_Putki"), 0)
        self.assertNotIn("BOMB", tgapu.palaute(self.n.peli))

    def test_ohjaus_puuttuu(self):
        self.assertEqual(self.kierros(28, takaisin="oikea"), 0)
        self.assertIn("STEER BACK  THEN FORWARD", tgapu.palaute(self.n.peli))

    def test_suoraan_ylos_ei_lasketa(self):
        n = self.n
        laskeudu(n)
        n.aja(60)
        n.aja(1, "x")
        n.kunnes(lambda: vinobomb.suunta_annettu(n) == 2)
        n.aja(1, "x")
        n.kunnes(lambda: not vinobomb.suunta_annettu(n))
        n.kunnes(lambda: vinobomb.suunta_annettu(n) == 2)
        self.assertEqual((n.lue("CB_Ilmassa"), n.lue("CB_Tyontoja")), (1, 0))


class Portti(unittest.TestCase):
    def test_hyppaamalla_ei_aukea(self):
        n = huone(2)
        n.kunnes(lambda: n.x >= 200, "oikea")
        n.aja(40, "oikea", "a")
        laskeudu(n, "oikea")
        self.assertEqual(n.y, 107)              # tasanteella
        n.aja(2, "oikea")
        self.assertIn("MORE PUSHES IN THE AIR", tgapu.palaute(n.peli))
        n.aja(120, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_liian_vahan_tyontoja(self):
        """Taso 3 vaatii neljä: kahdella lattialta kuuden laatan tasanteelle ei edes pääse, joten laskuria pienennetään."""
        n = huone(3)
        malli.tasanteelle(n, 165, 2)
        self.assertGreater(n.y, 400)
        for vahemman, auki in ((1, 0), (0, 1)):
            with self.subTest(vahemman=vahemman):
                n = huone(3)
                n.kunnes(lambda: n.x >= 145, "oikea")
                vinobomb.palloksi(n)
                n.kunnes(lambda: n.x >= 165, "oikea")
                malli.ketju(n, 4)
                n.peli.kirjoita("CB_Tyontoja", 4 - vahemman)
                laskeudu(n, "oikea")
                n.aja(2, "oikea")
                self.assertEqual(n.lue("TGP_Auki"), auki)

    def test_tasanteelta_alkanut_ketju_ei_kelpaa(self):
        """Tason 2 tasanteelle voi hypätä. Siellä tehty ketju ei avaa porttia, vaikka työnnöt riittävät."""
        n = huone(2)
        n.kunnes(lambda: n.x >= 200, "oikea")
        n.aja(40, "oikea", "a")
        laskeudu(n, "oikea")
        vinobomb.palloksi(n)
        tila, tyontoja = n.tallenna(), 0
        for alku in range(284, 316, 4):
            n.lataa(tila)
            n.kunnes(lambda: abs(n.x - alku) < 4, "oikea" if n.x < alku else "vasen", enintaan=60)
            n.aja(8)
            try:
                malli.ketju(n, 2)
            except TimeoutError:                # ketjulle ei ole tilaa tästä kohdasta
                continue
            tyontoja = max(tyontoja, n.lue("CB_Tyontoja"))
            laskeudu(n)
            n.aja(2)
            self.assertEqual(n.lue("TGP_Auki"), 0, alku)
            self.assertIn("START AGAIN FROM THE LEFT", tgapu.palaute(n.peli))
        self.assertGreaterEqual(tyontoja, 2)
        n.lataa(tila)                           # lattialta tehty ketju kelpaa heti paluun jälkeen
        n.kunnes(lambda: n.x < 150 and n.lue("SamusYDirection") == 0, "vasen")
        n.kunnes(lambda: n.x >= 170, "oikea")
        n.kunnes(lambda: n.x < 170, "vasen")
        n.aja(20)
        malli.ketju(n, 2)
        laskeudu(n, "oikea")
        n.aja(2)
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_pudotus_lattialle_sulkee_portin(self):
        n = huone(3)
        malli.tasanteelle(n, 165, 4)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        n.kunnes(lambda: n.y > 400 and n.lue("SamusYDirection") == 0, "vasen")
        n.aja(2)
        self.assertEqual(n.lue("TGP_Auki"), 0)


if __name__ == "__main__":
    unittest.main()
