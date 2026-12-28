"""Underwater wall jump: 8 ruudun ikkuna vedessä, nousuvauhti Hi-Jumpilla ja ilman, hitaan rytmin neuvo, tappava pohja ja paluu."""
import functools
import random
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import waterwall as ww

W1, W2, W3, W4, W5 = (tg.huoneen_numero(f"waterwall_{t}") for t in (1, 2, 3, 4, 5))


@functools.cache
def tilanne(huone, valmistelu):
    n = Nauhoitin(tgapu.lista(), huone)
    valmistelu(n)
    return n, n.tallenna()


def tilanteesta(huone, valmistelu):
    n, tila = tilanne(huone, valmistelu)
    n.lataa(tila)
    return n


def alussa(n):
    n.aja(5)


def seinalla_t1(n):
    ww.altaaseen(n, 310)
    n.aja(8, "oikea")
    n.aja(1, "oikea", "a")
    for _ in range(110):
        n.aja(1, "oikea", "a")
        if n.x >= ww.SEINA_X and n.lue("SamusYDirection") == 2:
            break


def seinalla_t5(n):
    seina = 14 * 16 + 5
    n.kunnes(lambda: n.x >= 295, "oikea", enintaan=300)
    n.kunnes(lambda: n.x <= 268, "vasen", enintaan=150)
    n.aja(1, "vasen", "a")
    for _ in range(110):
        n.aja(1, "vasen", "a")
        if n.x <= seina and n.lue("SamusYDirection") == 2:
            break


class IkkunaJaFysiikka(unittest.TestCase):
    def test_ikkuna_on_kahdeksan_ruutua_vedessa(self):
        """Ajoitusikkuna vedessä on 8 ruutua, ja EARLY / GOOD / LATE toimivat."""
        tulokset = []
        for d in (0, 2, 5, 9, 11):
            n = tilanteesta(W1, seinalla_t1)
            n.aja(1, "oikea")  # irrota hyppy 1 ruutu
            for _ in range(d):
                n.aja(1, "vasen")
            osui = False
            for _ in range(3):
                n.aja(1, "vasen", "a")
                if n.liike == 0x14:
                    osui = True
                    break
            tulokset.append((d, osui, tgapu.palaute(n.peli)))
        self.assertEqual([o for _, o, _ in tulokset], [False, True, True, True, False])
        self.assertEqual(tulokset[1][2], "GOOD")
        self.assertEqual(tulokset[3][2], "GOOD")
        self.assertEqual(tulokset[4][2], "LATE")

    def test_hidas_rytmi_neuvoo_potkimaan_nopeammin(self):
        """Jos kaksi peräkkäistä vedenalaista seinähyppyä ei nosta Samusta, peli neuvoo pitämään A:n ja potkimaan nopeammin."""
        n = tilanteesta(W1, seinalla_t1)
        viesti = ""
        for _ in range(6):
            n.aja(2, "vasen")
            n.aja(2, "vasen", "a")
            if "KICK FASTER" in tgapu.palaute(n.peli):
                viesti = tgapu.palaute(n.peli)
                break
            # Hidas paluu seinälle: kääntyy heti mutta odottaa seinään asti -> vajoaa potkujen välissä eikä nouse
            n.aja(1, "vasen", "a")
            for _ in range(75):
                n.aja(1, "oikea", "a")
                if n.x >= ww.SEINA_X:
                    break
        self.assertIn("KICK FASTER", viesti)

    def test_tavallinen_hyppy_ei_riita_tasoilla_2_ja_5(self):
        # Taso 2 (Hi-Jump): pohjalta y=22*16-21=331 tavallinen hyppy nousee 101 px -> y=230, kaukana maalitasanteesta y=155
        n = tilanteesta(W2, alussa)
        ww.altaaseen(n, 310)
        n.aja(6, "vasen")
        n.aja(6)
        y0 = n.y
        ymin = y0
        for _ in range(110):
            n.aja(1, "a")
            ymin = min(ymin, n.y)
        self.assertEqual(y0 - ymin, 101)
        self.assertGreater(ymin, 176)

        # Taso 5 (ei Hi-Jumpia): avoimesta kohdasta x=240 (seinän x=224 ja kielekkeen x=256 välistä) tavallinen hyppy nousee 49 px
        n = tilanteesta(W5, alussa)
        n.kunnes(lambda: n.x >= 250, "oikea", enintaan=300)
        n.kunnes(lambda: n.x <= 242, "vasen", enintaan=150)
        n.peli.kirjoita("SamusXPosition", 240)
        n.peli.kirjoita("SamusPreviousXPosition", 240)
        n.peli.kirjoita("SamusXBaseSpeed", 0)
        n.peli.kirjoita("SamusXBaseSubSpeed", 0)
        n.peli.kirjoita("SamusXExtraRunSpeed", 0)
        n.peli.kirjoita("SamusXExtraRunSubSpeed", 0)
        n.aja(4)
        y0 = n.y
        ymin = y0
        for _ in range(110):
            n.aja(1, "a")
            ymin = min(ymin, n.y)
        self.assertEqual(y0 - ymin, 49)
        self.assertGreater(ymin, 352)

    def test_nousu_ilman_hijumpia_on_noin_pikseli_hyppya_kohti(self):
        n = tilanteesta(W5, seinalla_t5)
        y0 = n.y
        for _ in range(25):
            n.aja(5, "oikea", "a")
            n.aja(2, "oikea")
            n.aja(2, "oikea", "a")
            self.assertEqual(n.liike, 0x14)
            n.aja(1, "oikea", "a")
            n.aja(3, "vasen", "a")
        self.assertGreaterEqual(y0 - n.y, 22)


class TasotJaPaluu(unittest.TestCase):
    def test_taso_2_onnistuu_satunnaisella_heitolla(self):
        """±1 ruudun ihmisheitolla taso 2 menee luotettavasti maaliin."""
        lapi = 0
        for seed in range(8):
            rng = random.Random(seed)
            n = tilanteesta(W2, alussa)
            ww.altaaseen(n, 310)
            n.aja(8, "oikea")
            n.aja(1, "oikea", "a")
            for _ in range(110):
                n.aja(1, "oikea", "a")
                if n.x >= ww.SEINA_X and n.lue("SamusYDirection") == 2:
                    break
            for _ in range(55):
                if n.y <= ww.PINTA_Y - 10:
                    break
                v = 7 + rng.randint(-1, 1)
                b = 3 + rng.randint(-1, 1)
                n.aja(v - 2, "vasen", "a")
                n.aja(2, "vasen")
                n.aja(2, "vasen", "a")
                if n.liike != 0x14:
                    for _ in range(45):
                        n.aja(1, "oikea", "a")
                        if n.x >= ww.SEINA_X:
                            break
                    continue
                n.aja(1, "vasen", "a")
                n.aja(b, "oikea", "a")
            for _ in range(20):
                if n.x >= 424 and n.lue("SamusYDirection") == 0:
                    break
                for _ in range(50):
                    n.aja(1, "oikea", "a")
                    if n.x >= ww.SEINA_X or (n.x >= 424 and n.lue("SamusYDirection") == 0):
                        break
                if n.x >= 424 and n.lue("SamusYDirection") == 0:
                    break
                n.aja(2, "vasen")
                n.aja(2, "vasen", "a")
                if n.liike == 0x14 and n.lue("SamusYSpeed") >= 2 and n.lue("SamusYDirection") == 1:
                    n.aja(5, "vasen", "a")
                    n.kunnes(lambda: n.x >= 424 and n.lue("SamusYDirection") == 0, "oikea", "a", enintaan=90)
                    break
            if n.x >= 424 and n.y <= 160:
                lapi += 1
        self.assertGreaterEqual(lapi, 5)

    def test_taso_4_pohja_tappaa_ja_aloittaa_alusta(self):
        n = tilanteesta(W4, alussa)
        n.kunnes(lambda: n.x >= 170, "oikea", enintaan=250)
        n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.y >= 310, "oikea", enintaan=260)
        n.kunnes(lambda: n.x >= 260, "oikea", enintaan=150)
        # Putoa piikkipohjalle -> energia loppuu ja huone latautuu alusta
        n.kunnes(lambda: n.lue("TG_Siirto") != 0, enintaan=300)
        self.assertNotEqual(n.lue("TG_Siirto"), 0)

    def test_altaan_pohjalta_paasee_vasemmalta_takaisin_alkuun(self):
        """Tasoilla 1-3 pääsee altaasta vasempia portaita pitkin alkuun ilman seinähyppyä."""
        reitit = [
            (W1, [(218, 175, 290), (182, 144, 225), (150, 112, 160)]),
            (W2, [(218, 175, 275), (182, 144, 225), (150, 112, 160)]),
            (W3, [(254, 208, 325), (218, 175, 275), (182, 144, 225), (150, 112, 160)]),
        ]
        for huone, askelmat in reitit:
            with self.subTest(huone=huone):
                n = tilanteesta(huone, alussa)
                ww.altaaseen(n, 260)
                for lahto_x, kohde_x, tavoite_y in askelmat:
                    if n.x > lahto_x:
                        n.kunnes(lambda: n.x <= lahto_x, "vasen", enintaan=250)
                        n.aja(8, "oikea")  # jarruta vedenalainen liuku
                    elif n.x < lahto_x - 8:
                        n.kunnes(lambda: n.x >= lahto_x - 4, "oikea", enintaan=120)
                    n.aja(4)
                    for i in range(110):
                        if i < 20 or n.x <= kohde_x:
                            n.aja(1, "a")
                        else:
                            n.aja(1, "vasen", "a")
                        if i > 20 and n.lue("SamusYDirection") == 0 and n.y <= tavoite_y:
                            break
                    n.kunnes(lambda: n.lue("SamusYDirection") == 0, enintaan=120)
                    self.assertLessEqual(n.y, tavoite_y)
                n.kunnes(lambda: n.x <= 60, "vasen", enintaan=200)
                self.assertLessEqual(n.x, 60)
                self.assertLessEqual(n.y, 160)

    def test_hyppy_ilman_suuntaa_nayttaa_oikean_neuvon(self):
        """WJ_Ruutu kutsutaan oikealla pankilla (DB), jotta WJ_Poispain ei lue roskaa pankista $AF."""
        n = tilanteesta(W2, alussa)
        ww.altaaseen(n, 310)
        n.aja(8, "oikea")
        n.aja(1, "oikea", "a")
        n.kunnes(lambda: n.x >= ww.SEINA_X and n.lue("SamusYDirection") == 2, "oikea", "a", enintaan=110)
        n.kunnes(lambda: n.lue("WJ_IkkunaAlku") > 0, "vasen", enintaan=20)
        n.aja(1)
        n.aja(2, "a")
        n.aja(2)
        self.assertEqual(tgapu.palaute(n.peli), "HOLD AWAY FROM THE WALL")

    def test_kuiva_seinahyppy_ei_kasvata_putkea_eika_lapaise_sekoitusta(self):
        """Vedenpinnan yläpuolella tehty seinähyppy ei saa kasvattaa putkea eikä läpäistä waterwall_1:tä sekoituksessa."""
        import test_tg_sekoitus as sk
        peli = sk.aloita(sk.sivu(koodi=1), ("waterwall_1", "walljump_2"))
        sk.viivan_yli(peli)
        # Juokse takaisin vasemman seinän luo kuivalla (y < 192) ja tee kuiva seinähyppy
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") <= 40, 120, "vasen")
        peli.aja(20, "vasen", "a")
        peli.aja(2, "oikea")
        osui = False
        for _ in range(15):
            peli.aja(1, "oikea", "a")
            if (peli.lue("MovementType") & 0xFF) == 0x14:
                osui = True
                break
        self.assertTrue(osui, "kuivan seinähypyn olisi pitänyt lähteä")
        self.assertLess(peli.lue("SamusYPosition"), peli.lue("FX_YPosition"))
        peli.aja(5)
        self.assertEqual((peli.lue("TG_Putki"), peli.lue("TG_Maalissa")), (0, 0))


if __name__ == "__main__":
    unittest.main()
