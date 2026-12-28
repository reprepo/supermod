"""Lava dive: pohjalta ei pääse ylös yhdellä hypyllä, energia ratkaisee, ja tasoilla 1-3 siihen ei kuole."""
import random
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
from mallit import lavadive as malli

HYPPY = 175                     # laavassa Hi-Jumpilla, mitattu
TASOT = {t: tg.Taso(tg.KARTAT / f"lavadive_{t}.txt") for t in range(1, 6)}


def pohjalla(taso, x=None):
    n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"lavadive_{taso}"))
    malli.sukella(n, x)
    return n


def lattia(taso):
    return next(y for y in range(12, 60) if TASOT[taso].kartta.etuala[y][11][0] >> 12 == 8)


class Fysiikka(unittest.TestCase):
    def test_laavahyppy_ja_energia_ovat_mitatut(self):
        n = pohjalla(3)
        pohja, energia = n.y, n.lue("Energy")
        n.aja(60)
        self.assertEqual(energia - n.lue("Energy"), 15)
        ylin = pohja
        for _ in range(120):
            n.aja(1, "a")
            ylin = min(ylin, n.y)
        self.assertEqual(pohja - ylin, HYPPY)

    def test_yksi_hyppy_ei_riita_miltaan_pohjalta(self):
        """Syvyys on tasanteen reunaan. Yksi seinähyppy lisää enintään 173 pikseliä, joten syvillä tasoilla niitä tarvitaan kaksi."""
        for taso in TASOT:
            with self.subTest(taso=taso):
                syvyys = 16 * (lattia(taso) - 11)
                self.assertGreater(syvyys, HYPPY + 32 if taso < 3 else HYPPY + 2 * 173)

    def test_kaikilla_tasoilla_vaaditaan_sukellus(self):
        """Tasosta 2 alkaen väliseinä ulottuu katosta laavan pohjan lähelle."""
        for taso in range(2, 6):
            etuala = TASOT[taso].kartta.etuala
            with self.subTest(taso=taso):
                self.assertTrue(all(etuala[y][x][0] >> 12 == 8 for y in range(3, lattia(taso) - 4) for x in (13, 14)))


class Nousu(unittest.TestCase):
    def test_epatasainen_pelaaja_ehtii_ylos(self):
        """Seinähypyn viive on satunnainen, 2-8 ruutua. Energiaa jää, joten tahdin ei tarvitse olla mallin tahti."""
        arpa = random.Random(1)
        for taso, varaa in ((3, 60), (4, 30)):
            with self.subTest(taso=taso):
                n = pohjalla(taso, malli.KUILU + 24)
                malli.nouse(n, "oikea", lambda: arpa.randint(2, 8), samaan=300)
                self.assertGreater(n.lue("Energy"), varaa)

    def test_portti_aukeaa_vain_ajoissa(self):
        for hidas in (False, True):
            with self.subTest(hidas=hidas):
                n = pohjalla(2, malli.KUILU + 24)
                if hidas:
                    n.kunnes(lambda: n.lue("LD_Loppui"), enintaan=600)
                    self.assertGreater(n.lue("Energy"), 140)            # täyttyi, eikä huone alkanut alusta
                malli.nouse(n, "oikea")
                n.aja(3)
                self.assertEqual(n.lue("TGP_Auki"), int(not hidas))
                self.assertIn("TOO SLOW" if hidas else "OUT OF THE LAVA", tgapu.palaute(n.peli))

    def test_tasolla_4_laavaan_kuolee(self):
        n = pohjalla(4)
        n.peli.aja_kunnes(lambda: n.x < 60 and n.lue("Energy") == TASOT[4].energia, 900)        # huone alkoi alusta
        self.assertEqual(n.x, 40)

    def test_askelmalta_noussut_ei_saa_suoritusta(self):
        """Tasolla 1 altaasta pääsee pois myös askelmaa pitkin, mutta se ei ole harjoiteltu tekniikka."""
        n = pohjalla(1)
        n.aja(70, "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.y < 18 * 16, "vasen", "a", enintaan=200)
        n.aja(2)
        self.assertEqual((n.lue("LD_Kavi"), n.lue("LD_Hypyt")), (0, 0))

    def test_pohjalle_pudonnut_saa_neuvon(self):
        n = pohjalla(1)
        n.aja(8, "oikea")
        n.aja(1, "oikea", "a")
        n.aja(40, "oikea", "a")
        n.kunnes(lambda: n.liike == 3, "oikea", "a")
        n.aja(4, "vasen")
        n.aja(2, "vasen", "a")
        self.assertEqual(n.lue("LD_Hypyt"), 1)
        n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.y > 23 * 16, enintaan=400)
        n.aja(2)
        self.assertIn("WALL JUMP TO GET HIGHER", tgapu.palaute(n.peli))

    def test_uusi_sukellus_kelpaa_energian_loppumisen_jalkeen(self):
        """Vapaalla tasolla uusi yritys altaaseen kelpaa suoraan, ja tasolla 2 paluu lähtötasanteelle nollaa loppumisen (kuilusta ei)."""
        n = pohjalla(1)
        n.kunnes(lambda: n.lue("LD_Loppui"), enintaan=600)
        malli.nouse(n, "oikea", samaan=999)
        n.aja(3)
        self.assertIn("TOO SLOW", tgapu.palaute(n.peli))
        self.assertEqual(n.lue("TG_Putki"), 0)
        n.kunnes(lambda: n.x < 14 * 16, "vasen")
        n.kunnes(lambda: n.y > 200 and n.lue("SamusYDirection") == 0, enintaan=600)
        malli.nouse(n, "oikea", samaan=999)
        n.aja(3)
        self.assertEqual(n.lue("LD_Loppui"), 0)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertIn("OUT OF THE LAVA", tgapu.palaute(n.peli))

        n = pohjalla(2, malli.KUILU + 24)
        n.kunnes(lambda: n.lue("LD_Loppui"), enintaan=600)
        malli.nouse(n, "oikea")
        n.aja(3)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(n.lue("LD_Loppui"), 1)
        n.peli.kirjoita("Energy", TASOT[2].energia)             # hyppy suoraan kuiluun ei ohita väliseinää
        n.peli.kirjoita("LD_Energia", TASOT[2].energia)
        n.kunnes(lambda: n.x < 19 * 16, "vasen")
        n.kunnes(lambda: n.y > 200 and n.lue("SamusYDirection") == 0, enintaan=600)
        malli.nouse(n, "oikea")
        n.aja(3)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        n.peli.kirjoita("SamusXPosition", 110)                  # lähtötasanteella viivan oikealla puolella (sarakkeet 6-7)
        n.peli.kirjoita("SamusYPosition", 155)
        n.peli.kirjoita("Energy", TASOT[2].energia)
        n.peli.kirjoita("LD_Energia", TASOT[2].energia)
        n.aja(5)
        self.assertEqual(n.lue("LD_Loppui"), 0)
        malli.sukella(n, malli.KUILU + 24)
        malli.nouse(n, "oikea")
        n.aja(3)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertIn("OUT OF THE LAVA", tgapu.palaute(n.peli))

    def test_alaulkonema_ei_anna_pohjavirhetta(self):
        """Tason 5 alaulkonemalle pysähtyminen ei anna pohjalle putoamisen virheneuvoa."""
        n = pohjalla(5, malli.KUILU + 60)
        n.aja(8, "vasen")
        n.aja(1, "vasen", "a")
        n.aja(8, "vasen", "a")
        ed, paik = n.x, 0
        while paik < 2 and n.lue("SamusYDirection"):
            n.aja(1, "vasen", "a")
            paik, ed = paik + 1 if n.x == ed else 0, n.x
        n.aja(4, "oikea")
        n.aja(2, "oikea", "a")
        n.kunnes(lambda: n.y < 425, "oikea", "a", enintaan=120)
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", enintaan=120)
        n.aja(3)
        self.assertEqual(n.y, 443)
        self.assertEqual(tgapu.palaute(n.peli), "")
        malli.nouse(n, "vasen", samaan=999)
        n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)
        self.assertTrue(n.maalissa)

    def test_vapaan_tason_putki_jatkuu_yli_kolmen_sukelluksen(self):
        """Vapaalla tasolla energia täyttyy tasanteella, jotta peräkkäiset sukellukset kasvattavat putkea."""
        n = pohjalla(1)
        for putki in range(1, 5):
            malli.nouse(n, "oikea", samaan=999)
            n.aja(3)
            self.assertEqual(n.lue("TG_Putki"), putki)
            self.assertEqual(n.lue("Energy"), TASOT[1].energia)
            if putki < 4:
                n.kunnes(lambda: n.x < 14 * 16, "vasen", enintaan=100)
                n.kunnes(lambda: n.y > 200 and n.lue("SamusYDirection") == 0, enintaan=600)


if __name__ == "__main__":
    unittest.main()
