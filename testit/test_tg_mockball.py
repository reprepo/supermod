"""Mockballin tunnistus: ajoituspalkin ikkuna on täsmälleen se, jossa pallo säilyttää vauhdin. Raosta ei pääse hitaana."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin

HUONE = 11                      # helppo: pitkä vauhti ja mureneva rako
ENSIMMAINEN = 8                 # lyhyen hypyn jälkeen painallukset onnistuvat ruuduilla 8-16
LEVEYS = 9
VAUHTI = 0x400


@functools.cache
def juoksussa():
    n = Nauhoitin(tgapu.lista(), HUONE)
    n.kunnes(lambda: n.x >= 300, "oikea", "b")
    return n, n.tallenna()


def vauhti(n):
    kokonaiset = n.lue("SamusXBaseSpeed") + n.lue("SamusXExtraRunSpeed")
    return kokonaiset * 256 + (n.lue("SamusXBaseSubSpeed") + n.lue("SamusXExtraRunSubSpeed") >> 8)


class Ajoitus(unittest.TestCase):
    def pallo(self, lento, valissa=("a", "b"), lopuksi=("oikea", "b")):
        """Palauttaa (nopea pallo, TG_PalkkiTulos, TG_PalkkiArvo, putki, palkin aika)."""
        n, tila = juoksussa()
        n.lataa(tila)
        for nimi, arvo in (("TG_Putki", 5), ("TG_PalkkiAika", 0), ("TG_PalkkiTulos", 9)):
            n.peli.kirjoita(nimi, arvo)
        n.aja(3, "oikea", "b", "a")
        n.aja(lento, "oikea", "b")
        n.aja(1, "alas", "b")
        n.aja(1, *valissa)
        n.aja(1, "alas", "b")
        n.aja(25, *lopuksi)
        arvo = n.lue("TG_PalkkiArvo")
        return (n.liike == 4 and vauhti(n) >= VAUHTI, n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF),
                n.lue("TG_Putki"), n.lue("TG_PalkkiAika"))

    def test_ikkuna_on_sama_kuin_pelissa(self):
        for lento in range(ENSIMMAINEN - 5, ENSIMMAINEN + LEVEYS):
            with self.subTest(lento=lento):
                nopea, tulos, arvo, putki, aika = self.pallo(lento)
                kohta = lento - ENSIMMAINEN
                self.assertEqual(nopea, 0 <= kohta < LEVEYS)
                self.assertEqual((tulos, putki), (1, 6) if nopea else (0, 0))
                self.assertAlmostEqual(arvo, kohta, delta=1)
                self.assertGreater(aika, 0)

    def test_laskeutumisen_jalkeen_painettu_on_myohassa(self):
        nopea, tulos, _, putki, _ = self.pallo(ENSIMMAINEN + LEVEYS)
        self.assertEqual((nopea, tulos, putki), (False, 2, 0))

    def test_ilman_hyppynappia_tai_suuntaa_vauhti_katoaa(self):
        for napit in ({"valissa": ("b",)}, {"lopuksi": ("b",)}):
            with self.subTest(napit):
                nopea, tulos, _, putki, aika = self.pallo(ENSIMMAINEN + 4, **napit)
                self.assertEqual((nopea, tulos, putki), (False, 9, 0))   # 9 = ei palkkia, vaan neuvo
                self.assertGreater(aika, 0)

    def test_ilman_juoksua_neuvotaan_juoksemaan(self):
        """Eteen on pohjassa koko ajan, joten syy on vauhdissa, ei suunnassa."""
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.x >= 300, "oikea")
        n.aja(3, "oikea", "a")
        n.aja(ENSIMMAINEN + 4, "oikea")
        n.aja(1, "alas")
        n.aja(1, "a")
        n.aja(1, "alas")
        n.kunnes(lambda: n.lue("TG_PalkkiAika"), "oikea", enintaan=40)
        self.assertIn("TO RUN FASTER", tgapu.palaute(n.peli))


class Paluu(unittest.TestCase):
    def test_helppo(self):
        self.tarkista(HUONE, 440)

    def test_normaali(self):
        self.tarkista(HUONE + 1, 280)

    def tarkista(self, huone, x):
        """Hidas pallo putoaa raon murenevasta lattiasta, ja alhaalta pääsee kävellen alkuun."""
        n = Nauhoitin(tgapu.lista(), huone)
        n.kunnes(lambda: n.x >= x, "oikea")
        n.aja(3)
        n.aja(1, "alas")
        n.aja(10)
        n.aja(1, "alas")
        n.aja(10)
        n.kunnes(lambda: n.y > 280, "oikea")
        n.aja(30)
        self.assertFalse(n.maalissa)
        n.aja(1, "ylos")
        n.aja(10)
        n.kunnes(lambda: n.x <= 88, "vasen")
        tgapu.nouse_askelmat(n, 11)
        self.assertEqual(n.lue("Energy"), 99)


if __name__ == "__main__":
    unittest.main()
