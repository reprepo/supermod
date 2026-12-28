"""Shinechargen kuljetus: paljonko latausta jää, mitkä liikkeet kuluttavat sen, neuvot ja se, ettei pylväs aukea muulla tavalla."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import sparkcarry as malli      # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, LAATIKKO, PUTKI, LAAVA, VINO = (tg.huoneen_numero(f"sparkcarry_{taso}") for taso in range(1, 6))
KUILU = {LAATIKKO: 912, PUTKI: 928}                     # kuilun pohjan vasen puoli
VARAA = {2: 45, 3: 30, 4: 20, 5: 10}                    # ruutuja, jotka reippaalle pelaajalle jää vähintään


@functools.cache
def lahto(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.aja(5)
    return n, n.tallenna()


@functools.cache
def ladattuna(huone):
    n, tila = lahto(huone)
    n.lataa(tila)
    malli.lataa(n)
    n.aja(6)
    return n, n.tallenna()


def alkuun(valmis, huone):
    n, tila = valmis(huone)
    n.lataa(tila)
    return n


def tilanne(n):
    return n.lue("TGP_Auki"), tgapu.palaute(n.peli)


class Varaa(unittest.TestCase):
    """Pelaaja kyykistyy 10-16 ruutua sen jälkeen, kun Samus alkaa välkkyä."""

    def kokeile(self, taso):
        n, _ = lahto(tg.huoneen_numero(f"sparkcarry_{taso}"))
        for reaktio in (10, 12, 14, 16):
            with self.subTest(reaktio=reaktio):
                alkuun(lahto, n.huone)
                self.assertGreaterEqual(getattr(malli, f"taso_{taso}")(n, reaktio), VARAA[taso])
                self.assertTrue(n.maalissa)

    def test_taso_2(self):
        self.kokeile(2)

    def test_taso_3(self):
        self.kokeile(3)

    def test_taso_4(self):
        self.kokeile(4)

    def test_taso_5(self):
        self.kokeile(5)

    def test_hidas_ehtii_helpolla_tasolla(self):
        """Puolen sekunnin epäröinti kyykyssä ei vielä pilaa yritystä."""
        n = alkuun(lahto, LAATIKKO)
        malli.taso_2(n, tauko=36)
        self.assertTrue(n.maalissa)


class Lataus(unittest.TestCase):
    def test_kesto_on_179_ruutua(self):
        n = alkuun(lahto, VAPAA)
        malli.lataa(n)
        self.assertEqual(n.kunnes(lambda: not n.lue("SpecialSamusPaletteType")), 179)

    def test_pallo_ja_voltti_sailyttavat_latauksen(self):
        n = alkuun(ladattuna, VAPAA)
        malli.hyppy(n, 722, 10)
        self.assertGreater(malli.aikaa(n), 100)
        malli.putki(n, 820, 902)
        self.assertGreater(malli.aikaa(n), 40)

    def test_loppuminen_kerrotaan(self):
        n = alkuun(ladattuna, LAATIKKO)
        n.aja(190)
        self.assertEqual(tilanne(n), (0, "CHARGE RAN OUT  GO FASTER"))


class Pylvas(unittest.TestCase):
    def test_spark_latauspaikalta_ei_avaa(self):
        for huone in (LAATIKKO, PUTKI, LAAVA, VINO):
            for suunta in ("ylos", "oikea", "r"):
                with self.subTest(huone=huone, suunta=suunta):
                    n = alkuun(ladattuna, huone)
                    n.aja(6)
                    n.aja(6, "a")
                    self.assertEqual(tilanne(n), (0, "TOO SOON  JUMP ONLY ON A RUN"))
                    n.aja(120, "a", suunta)
                    self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_vaarasta_suunnasta_kerrotaan(self):
        n = alkuun(ladattuna, LAATIKKO)
        malli.hyppy(n, 718)
        n.kunnes(lambda: n.x >= KUILU[LAATIKKO], "oikea")
        n.aja(12)
        n.aja(6, "a")
        self.assertEqual(n.lue("TGP_Auki"), 1)
        n.aja(20, "a", "oikea")
        n.kunnes(lambda: n.liike != 0x1B)
        n.aja(3)
        self.assertEqual(tilanne(n), (0, "SPARK STRAIGHT UP THE SHAFT"))

    def test_vinoon_kuiluun_ei_paase_suoraan_ylos(self):
        n = alkuun(ladattuna, VINO)
        malli.hyppy(n, 706, 10)
        malli.putki(n, 804, 870)
        n.kunnes(lambda: n.x >= 924, "oikea", "b")
        n.kunnes(lambda: n.liike in (0, 1))
        n.aja(5)
        n.aja(6, "a")
        n.aja(30, "a", "ylos")
        n.kunnes(lambda: n.liike != 0x1B)
        n.aja(3)
        self.assertEqual(tilanne(n), (0, "SPARK UP THE SLANT"))

    def test_ilman_latausta_kuiluun_ei_ylety_hyppaamalla(self):
        for huone in (LAATIKKO, PUTKI):
            with self.subTest(huone=huone):
                n = alkuun(lahto, huone)
                malli.hyppy(n, 706)
                if huone == PUTKI:
                    malli.putki(n, 804, 886)
                n.kunnes(lambda: n.x >= KUILU[huone] - 20, "oikea")
                ylin = 999
                for ohjaus in ((), ("oikea",)):
                    n.aja(20)
                    for _ in range(60):
                        n.aja(1, "a", *ohjaus)
                        ylin = min(ylin, n.y)
                    n.aja(60)
                self.assertGreater(ylin, 13 * 16 + 40)
                self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_seinahypyilla_kiivennyt_jaa_pylvaan_eteen(self):
        n = alkuun(lahto, LAATIKKO)
        malli.hyppy(n, 706)
        n.kunnes(lambda: n.x >= KUILU[LAATIKKO], "oikea")
        n.aja(1, "oikea", "a")
        suunta = "oikea"
        for _ in range(12):
            n.seinahyppy(suunta)
            suunta = "vasen" if suunta == "oikea" else "oikea"
            if n.y < 240 and suunta == "oikea":
                break
        n.kunnes(lambda: n.liike in (0, 1), "oikea", "a", enintaan=120)
        self.assertLess(n.y, 200)
        n.aja(100, "oikea")
        self.assertEqual((*tilanne(n), n.maalissa), (0, "CARRY A SPARK TO OPEN THIS", False))

    def test_laavan_yli_ei_paase_juoksuhypylla(self):
        n = alkuun(ladattuna, LAAVA)
        malli.hyppy(n, 718)
        malli.hyppy(n, 804, 18)
        n.kunnes(lambda: n.x >= 948, "oikea", "b")
        pisin = 0
        for _ in range(120):
            n.aja(1, "oikea", "b", "a")
            if n.lue("GameState") != 8:
                break
            pisin = max(pisin, n.x)
        self.assertLess(pisin, 79 * 16 - 16)

    def test_lahtoviiva_vie_latauksen_ja_sulkee_pylvaan(self):
        n = alkuun(ladattuna, LAATIKKO)
        malli.hyppy(n, 718)
        malli.ammu_ylos(n, 896)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        n.kunnes(lambda: n.liike in (0, 1), enintaan=300)
        n.peli.kirjoita("SamusXPosition", 60)
        n.peli.kirjoita("SamusYPosition", 411)
        n.aja(20)
        n.kunnes(lambda: n.x > 110, "oikea", enintaan=100)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("SpecialSamusPaletteType")), (0, 0))


if __name__ == "__main__":
    unittest.main()
