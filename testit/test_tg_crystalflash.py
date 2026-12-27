"""Crystal Flash: palaute kertoo puuttuvan ehdon, ammukset palautuvat helpoilla tasoilla ja vaikeilla huone alkaa alusta."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin

VAPAA, HELPPO, NORMAALI = 50, 51, 52
KAIKKI = ("l", "r", "alas", "x")
ALUSSA = {"Energy": 50, "Missiles": 10, "SuperMissiles": 10, "PowerBombs": 11}


@functools.cache
def pallona(huone):
    """Samus on lähtöviivan oikealla puolella pallona, ja power bomb on valittu."""
    n = Nauhoitin(tgapu.lista(), huone)
    while n.lue("SelectedHUDItem") != 3:
        n.aja(2, "select")
        n.aja(4)
    n.kunnes(lambda: n.x >= 112, "oikea")
    n.aja(12)
    n.aja(3, "alas")
    n.aja(12)
    n.aja(3, "alas")
    n.aja(30)
    return n, n.tallenna()


class CrystalFlash(unittest.TestCase):
    def yrita(self, *napit, huone=VAPAA, siirry=0, **muisti):
        """Laskee power bombin ja pitää napit pohjassa. Palauttaa palautetekstin osoitteen nimen."""
        n, tila = pallona(huone)
        n.lataa(tila)
        for nimi, arvo in muisti.items():
            n.peli.kirjoita(nimi, arvo)
        n.peli.kirjoita("TG_Putki", 5)
        n.aja(2, "x")
        n.aja(siirry, "oikea")
        n.aja(20)
        n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), *napit, enintaan=200)
        n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), *napit, enintaan=300)
        n.aja(2, *napit)
        self.n = n
        return n.liike == 0x1B

    def ammukset(self):
        return {nimi: self.n.lue(nimi) for nimi in ALUSSA}

    def test_onnistuu_ja_tilanne_palautuu_vapaalla_tasolla(self):
        self.assertTrue(self.yrita(*KAIKKI))
        self.assertEqual(self.n.lue("TG_Putki"), 6)
        self.n.kunnes(lambda: self.n.liike != 0x1B, enintaan=400)
        self.n.aja(3)
        self.assertEqual(self.ammukset(), ALUSSA)

    def test_jokainen_puuttuva_ehto_estaa_ja_nollaa_putken(self):
        for nimi, napit, muut in (
                ("energia 51", KAIKKI, {"Energy": 51}), ("ohjukset", KAIKKI, {"Missiles": 9}),
                ("superit", KAIKKI, {"SuperMissiles": 9}), ("pommit", KAIKKI, {"PowerBombs": 10}),
                ("nappi puuttuu", KAIKKI[1:], {}), ("nappi liikaa", KAIKKI + ("a",), {}), ("paikka", KAIKKI, {"siirry": 6})):
            with self.subTest(nimi):
                self.assertFalse(self.yrita(*napit, **muut))
                self.assertEqual(self.n.lue("TG_Putki"), 0)
                self.assertGreater(self.n.lue("TG_PalkkiAika"), 0)
                self.assertEqual(self.ammukset(), ALUSSA)

    def test_onnistuminen_avaa_pylvaan_ja_epaonnistuminen_ei(self):
        self.assertTrue(self.yrita(*KAIKKI, huone=HELPPO))
        self.assertEqual(self.n.lue("TGP_Auki"), 1)
        self.assertFalse(self.yrita(huone=HELPPO))
        self.assertEqual(self.n.lue("TGP_Auki"), 0)

    def test_normaalilla_tasolla_huone_alkaa_alusta_kun_ammukset_loppuvat(self):
        n, tila = pallona(NORMAALI)
        n.lataa(tila)
        n.peli.kirjoita("PowerBombs", 9)
        n.aja(90)
        self.assertEqual(n.lue("CF_Alkanut"), 1)
        tgapu.odota_huone(n.peli)
        n.peli.aja_kunnes(lambda: n.lue("CF_Alkanut") == 0 and n.lue("SamusXPosition") < 64, 300)


if __name__ == "__main__":
    unittest.main()
