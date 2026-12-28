"""Whomple jump: lähdöt, rytmit, neuvot ja se, ettei muu kuin yhtenäinen voltti kelpaa."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import whomple                  # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, HELPPO, MATALA, PORTIT = (tg.TEKNIIKAT.index("whomple") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class Whomple(unittest.TestCase):
    def lento(self, huone, kavely=0, hyppy=478, raja=0x290, pito=9):
        """Koko matka samalla rytmillä."""
        self.n, tila = viivalla(huone)
        n = self.n
        n.lataa(tila)
        n.kunnes(lambda: n.x >= kavely, "oikea", enintaan=400)
        n.kunnes(lambda: n.x >= hyppy, "oikea", "b", enintaan=400)
        n.aja(pito, "oikea", "b", "a")
        whomple.portille(n, 1430, raja, pito)
        n.aja(3, "oikea", "b")
        return self.tulos()

    def tulos(self):
        return self.n.lue("TGP_Auki"), tgapu.palaute(self.n.peli)

    def test_onnistuu_eri_lahdoista(self):
        for huone in (HELPPO, MATALA):
            for kavely, hyppy in ((0, 440), (0, 478), (150, 440), (150, 478)):
                with self.subTest(huone=huone, kavely=kavely, hyppy=hyppy):
                    self.assertEqual(self.lento(huone, kavely, hyppy), (1, ""))

    def test_portit_vaativat_korkeuden_saatelya(self):
        """Mikään yhtenäinen rytmi ei vie kaikkien porttien läpi. Mallisuoritus näyttää, että vaihtelemalla pääsee."""
        n, tila = viivalla(PORTIT)
        for raja in (0x290, 0x3C0, 0x4A0):
            for pito in (4, 9, 14):
                with self.subTest(raja=raja, pito=pito):
                    n.lataa(tila)
                    whomple.lahto(n, pito)
                    whomple.portille(n, 1200, raja, pito)
                    whomple.portille(n, 2070, raja, pito)
                    self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_lyhyt_vauhti(self):
        self.n, tila = viivalla(HELPPO)
        self.n.lataa(tila)
        self.n.kunnes(lambda: self.n.x >= 380, "oikea", enintaan=400)
        whomple.lahto(self.n, 14)
        self.n.kunnes(lambda: self.n.x >= 510, "oikea", "b", enintaan=60)
        self.n.aja(3, "oikea", "b")
        self.assertEqual(self.tulos(), (0, "RUN FROM THE DOOR"))

    def test_juosten_reunan_yli(self):
        self.n, tila = viivalla(HELPPO)
        self.n.lataa(tila)
        self.n.kunnes(lambda: self.n.x >= 510, "oikea", "b", enintaan=400)
        self.n.aja(10, "oikea", "b")
        self.assertEqual(self.tulos(), (0, "JUMP AT THE EDGE"))

    def test_laskeutuminen(self):
        self.n, tila = viivalla(HELPPO)
        self.n.lataa(tila)
        whomple.lahto(self.n, 4)
        self.n.kunnes(lambda: self.n.liike != 3, "oikea", "b", enintaan=200)
        self.n.aja(10)
        auki, neuvo = self.tulos()
        self.assertEqual(auki, 0)
        self.assertIn(neuvo, ("DO NOT LAND ON THE WAY", "YOU HIT A WALL"))

    def test_voltti_ei_saa_katketa(self):
        self.n, tila = viivalla(HELPPO)
        self.n.lataa(tila)
        whomple.lahto(self.n, 14)
        self.n.kunnes(lambda: self.n.x >= 560, "oikea", "b", enintaan=100)
        self.n.aja(4, "oikea", "b", "x")
        self.n.aja(6, "oikea", "b")
        self.assertEqual(self.tulos(), (0, "KEEP SPINNING"))

    def test_uusi_yritys_radalta(self):
        """Virheen jälkeen mikään ei kelpaa, ennen kuin Samus on taas radalla."""
        self.test_juosten_reunan_yli()
        n = self.n
        self.assertEqual(n.lue("WH_Tila"), 2)
        n.peli.kirjoita("SamusXPosition", 300)
        n.peli.kirjoita("SamusYPosition", 170)
        n.aja(30)
        self.assertEqual((n.lue("WH_Tila"), n.lue("WH_Voltti")), (0, 0))

    def test_maalin_puolella_tehty_lento_ei_kelpaa(self):
        """Kuopasta pääsee kiipeämällä maalin puolelle. Siellä pylväs ei aukea, mutta radalta tehty lento kelpaa sen jälkeen."""
        self.test_juosten_reunan_yli()
        n = self.n
        n.peli.kirjoita("SamusXPosition", 1440)
        n.peli.kirjoita("SamusYPosition", 171)
        n.aja(10)
        tasanteella = n.tallenna()
        for vauhti in (30, 60, 100):
            for suunta in ("oikea", "vasen"):
                with self.subTest(vauhti=vauhti, suunta=suunta):
                    n.lataa(tasanteella)
                    if suunta == "vasen":
                        n.aja(80, "oikea", "b")
                    n.aja(vauhti, suunta, "b")
                    for _ in range(4):
                        n.aja(20, suunta, "b", "a")
                        n.aja(20, suunta, "b")
                    self.assertEqual(n.lue("TGP_Auki"), 0)
        n.lataa(tasanteella)
        n.peli.kirjoita("SamusXPosition", 60)
        n.aja(20)
        whomple.lahto(n, 9)
        whomple.portille(n, 1430, 0x290, 9)
        n.aja(3, "oikea", "b")
        self.assertEqual(self.tulos(), (1, ""))

    def test_maalitasanteen_reunalle_laskeutuminen_kelpaa(self):
        """Maalitasanteelle laskeutuminen (myös reunalle x=1416..1424) hyväksytään eikä anna laskeutumisvirhettä."""
        self.n, tila = viivalla(HELPPO)
        self.n.lataa(tila)
        whomple.lahto(self.n, 9)
        whomple.portille(self.n, 1220, 0x290, 9)
        self.n.aja(1, "oikea", "b", "a")
        for _ in range(80):
            self.n.aja(1, "oikea", "b")
            if self.n.lue("SamusYDirection") == 0 and self.n.liike != 3:
                break
        self.assertGreaterEqual(self.n.x, 1416)
        self.assertEqual(self.tulos(), (1, ""))

    def test_vasen_ilmassa_antaa_suuntaneuvon(self):
        """Vastakkaisen suunnan painaminen tyhjässä ilmassa ei väitä seinään osumista eikä lyhyttä vauhtia."""
        for pito, odota in ((14, 580), (4, 0)):
            with self.subTest(pito=pito, odota=odota):
                self.n, tila = viivalla(HELPPO)
                self.n.lataa(tila)
                whomple.lahto(self.n, pito)
                if odota:
                    self.n.kunnes(lambda: self.n.x >= odota, "oikea", "b", enintaan=100)
                else:
                    self.n.aja(2, "oikea", "b")
                self.n.aja(5, "vasen", "b")
                auki, neuvo = self.tulos()
                self.assertEqual(auki, 0)
                self.assertIn("KEEP HOLDING", neuvo)

    def test_lahtoviiva_nollaa_voltin(self):
        """WH_Voltti ei vuoda uuteen yritykseen lähtöviivan ylityksessä."""
        self.n, tila = viivalla(HELPPO)
        self.n.lataa(tila)
        self.n.kunnes(lambda: self.n.x >= 90, "oikea", enintaan=60)
        self.n.aja(18, "vasen", "a")
        self.n.kunnes(lambda: self.n.x < 60, "vasen", enintaan=40)
        self.n.aja(2, "oikea", "x")
        self.n.kunnes(lambda: self.n.x >= 68, "oikea", enintaan=40)
        self.assertEqual(self.n.lue("WH_Voltti"), 0)


if __name__ == "__main__":
    unittest.main()
