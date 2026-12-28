"""Pseudo screw attack: vain täysi lataus ja voltti tehoavat, osuma kuluttaa latauksen, ja este aukeaa vasta viimeisestä."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import pseudoscrew              # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, YKSI, KOLME, LIIKKUVAT = (tg.TEKNIIKAT.index("pseudoscrew") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class PseudoScrew(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        return self.n

    def voltti(self, lataus, *napit):
        n = self.alku(YKSI)
        pseudoscrew.paikalle(n, 186)
        if lataus:
            n.aja(lataus, "x")
        n.aja(4, "oikea", *napit)
        n.aja(20, "oikea", "a", *napit)
        n.aja(40, "oikea", *napit)
        return n.lue("TGP_Auki"), n.lue("Energy") < 299, tgapu.palaute(n.peli)

    def test_taysi_lataus_kaataa_eika_satuta(self):
        self.assertEqual(self.voltti(80, "x"), (1, False, ""))

    def test_ilman_latausta_tai_vajaalla_vihollinen_satuttaa(self):
        for lataus, napit in ((0, ()), (15, ("x",))):
            with self.subTest(lataus=lataus):
                self.assertEqual(self.voltti(lataus, *napit), (0, True, "CHARGE FULLY AND SPIN"))

    def test_laavasta_neuvotaan_erikseen(self):
        n = self.alku(LIIKKUVAT)
        n.kunnes(lambda: n.lue("SamusKnockbackTimer"), "oikea", enintaan=200)
        n.aja(2)
        self.assertEqual(tgapu.palaute(n.peli), "MIND THE LAVA")

    def test_laukaukset_eivat_tehoa(self):
        n = self.alku(YKSI)
        pseudoscrew.paikalle(n, 186)
        for lataus in (2, 80):
            for _ in range(3):
                n.aja(4, "ylos", "oikea")
                n.aja(lataus, "ylos", "oikea" if n.x < 190 else "ylos", "x")
                n.aja(20)
        self.assertEqual((n.lue("Enemy_health"), n.lue("TGP_Auki")), (200, 0))

    def test_osuma_kuluttaa_latauksen(self):
        n = self.alku(KOLME)
        pseudoscrew.kaada(n, 0, 154)
        self.assertLess(n.lue("SamusProjectile_FlareCounter"), 60)
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_este_aukeaa_vasta_viimeisesta(self):
        n = self.alku(KOLME)
        auki = []
        for k, x in enumerate((154, 314, 474)):
            pseudoscrew.kaada(n, k, x)
            auki.append(n.lue("TGP_Auki"))
        self.assertEqual(auki, [0, 0, 1])

    def test_vapaalla_tasolla_vihollinen_palaa(self):
        n = self.alku(VAPAA)
        pseudoscrew.paikalle(n, 186)
        n.aja(pseudoscrew.TAYSI, "x")
        pseudoscrew.voltti(n)
        self.assertEqual((n.lue("TG_Putki"), n.lue("Energy")), (1, 99))
        n.aja(70)
        self.assertEqual((n.lue("Enemy_properties") & 0x500, n.lue("Enemy_health")), (0, 1000))

    def test_lahtoviiva_palauttaa_viholliset_ja_nollaa_latauksen(self):
        n = self.alku(YKSI)
        pseudoscrew.kaada(n, 0, 186)
        n.kunnes(lambda: n.x < 50, "vasen", enintaan=300)
        n.aja(80, "x")
        n.kunnes(lambda: n.x > 90, "oikea", "x", enintaan=100)
        self.assertEqual((n.lue("Enemy_health"), n.lue("TGP_Auki")), (200, 0))
        self.assertLess(n.lue("SamusProjectile_FlareCounter"), 60)
