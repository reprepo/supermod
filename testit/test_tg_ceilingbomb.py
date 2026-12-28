"""Ceiling bomb jump: pommien välin ikkuna, neuvot, uusi yritys putoamisesta ja portti, jonka vain ketju katon alla avaa."""
import random
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
from mallit import ceilingbomb as malli, mockball

IKKUNA = range(17, 19)          # ruutua edellisestä pommista
RAOT = {2: 17 * 16, 3: 24 * 16}         # raon toinen reuna


def huone(taso):
    return Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"ceilingbomb_{taso}"))


def uusi_yritys(n):
    """Putoamisesta alkaa uusi yritys. Nauhoitin ei kestä huoneen latausta, joten huoneen alku on testissä UusiYritys."""
    n.kunnes(lambda: n.lue("TG_Siirto"), enintaan=60)


class Rytmi(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.n = huone(1)
        malli.tunneliin(cls.n)
        cls.tila = cls.n.tallenna()

    def setUp(self):
        self.n.lataa(self.tila)

    def pommit(self, *valit):
        self.n.aja(1, "x")
        for vali in valit:
            self.n.aja(vali - 1)
            self.n.aja(1, "x")
        return self.n.lue("TG_PalkkiTulos"), self.n.lue("TG_PalkkiArvo")

    def test_palkki_kertoo_jokaisen_valin(self):
        for vali in range(12, 25):
            with self.subTest(vali=vali):
                self.n.lataa(self.tila)
                kohta = vali - IKKUNA[0]
                tulos = 1 if vali in IKKUNA else 0 if kohta < 0 else 2
                self.assertEqual(self.pommit(18, vali), (tulos, kohta & 0xFFFF))
                self.assertEqual(self.n.lue("SamusProjectile_BombCounter"), 3 if vali >= 16 else 2)    # jäähy hylkää pommin

    def test_tasolla_1_muutama_pommi_tunnelissa_riittaa(self):
        self.pommit(*[18] * 5)
        self.assertEqual(self.n.lue("TG_Putki"), 5)
        self.n.aja(1)
        self.assertIn("GOOD RHYTHM  NOW GO RIGHT", tgapu.palaute(self.n.peli))
        self.assertEqual(self.pommit(14)[0], 0)
        self.assertEqual(self.n.lue("TG_Putki"), 0)

    def test_neuvo_raolle_pysyy_nakyvissa_rytmin_jatkuessa(self):
        self.pommit(*[18] * 5)
        self.n.aja(1)
        for _ in range(3):
            for ruutu in range(18):
                self.n.aja(1, *(["x"] if ruutu == 16 else []))
                self.assertIn("NOW GO RIGHT", tgapu.palaute(self.n.peli))
        self.assertEqual(self.n.lue("TG_Putki"), 8)

    def test_muilla_tasoilla_putki_kasvaa_vasta_raon_kohdalla(self):
        n = huone(2)
        malli.tunneliin(n)
        malli.ketju(n, lambda n: n.x >= malli.REUNA - 2)
        self.assertEqual(n.lue("TG_Putki"), 0)
        malli.ketju(n, lambda n: n.x >= malli.REUNA + 6, paikallaan=0)
        self.assertGreater(n.lue("TG_Putki"), 0)

    def putoa(self, *napit):
        self.n.kunnes(lambda: self.n.lue("CL_Putoaa"), *napit, enintaan=400)
        teksti = tgapu.palaute(self.n.peli)
        self.assertEqual(self.n.lue("TG_Putki"), 0)
        uusi_yritys(self.n)
        return teksti

    def test_vieriva_pallo_putoaa(self):
        self.assertIn("BOMB 3 TIMES A SECOND", self.putoa("oikea"))

    def leijunta(self):
        """Raon kohdalla, ja seuraava pommi kuuluu juuri nyt."""
        malli.ketju(self.n, lambda n: n.x >= malli.REUNA + 12)
        self.n.aja((self.n.lue("CL_Edellinen") + malli.VALI - self.n.lue("TG_Ruudut") - 1) % malli.VALI)

    def test_liian_myohainen_pommi_on_syy(self):
        self.leijunta()
        self.n.aja(12)
        self.n.aja(1, "x")
        self.assertIn("BOMB TOO LATE", self.putoa())

    def test_hylatty_painallus_on_syy(self):
        self.leijunta()
        for _ in range(12):
            self.n.aja(1, "x")
            self.n.aja(12)
            if self.n.lue("CL_Putoaa"):
                break
        self.assertIn("TOO EARLY", self.putoa())

    def test_tasaisesti_liian_hidas_tahti_on_syy(self):
        self.leijunta()
        for k in range(6):
            self.n.aja(1, "x")
            self.assertEqual(self.n.lue("TG_PalkkiTulos"), 2 if k else 1)
            self.n.aja(18)
        self.assertIn("BOMB TOO LATE", self.putoa())

    def test_liian_pitka_naputus_on_syy(self):
        self.leijunta()
        for k in range(120):
            self.n.aja(1, "oikea", *(("x",) if k % 18 == 0 else ()))
            if self.n.lue("CL_Putoaa"):
                break
        self.assertIn("STAY CLOSER TO THE BOMBS", self.putoa())


class UusiYritys(unittest.TestCase):
    def test_putoaminen_vie_nopeasti_huoneen_alkuun(self):
        peli = tgapu.harjoitus(tg.huoneen_numero("ceilingbomb_2"))
        alku = peli.lue("SamusXPosition"), peli.lue("SamusYPosition")
        while not peli.lue("TG_Kesken"):
            peli.aja(1, "oikea")
        peli.kirjoita("SamusXPosition", malli.REUNA + 30)
        peli.aja_kunnes(lambda: peli.lue("CL_Putoaa"), 60)
        ruutuja = peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 60) + tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("SamusXPosition"), peli.lue("SamusYPosition")), alku)
        self.assertEqual((peli.lue("CL_Putoaa"), peli.lue("TG_Kesken")), (0, 0))
        self.assertLess(ruutuja, 200)


class Pelaaja(unittest.TestCase):
    """Pelaaja, jonka jokainen pommi heittää satunnaisesti ruudun suuntaansa ja joka reagoi kuuden ruudun viiveellä."""
    def ylita(self, taso, siemen):
        arpa, n = random.Random(siemen), huone(taso)
        malli.tunneliin(n)
        self.assertTrue(malli.ketju(n, lambda n: n.x >= RAOT[taso] + 10, vali=lambda: 18 + arpa.randint(-1, 1)))
        self.assertTrue(n.lue("TGP_Auki"))

    def test_lyhyt_rako(self):
        self.ylita(2, 1)

    def test_pitka_rako(self):
        self.ylita(3, 1)


class Portti(unittest.TestCase):
    def test_vauhdilla_portti_ei_aukea(self):
        """Mockballin vauhti kantaa kolmen laatan yli raon toiselle puolelle, mutta ilman ketjua siitä alkaa uusi yritys."""
        n = huone(2)
        mockball.juokse(n, 90)
        mockball.mockball(n)
        n.kunnes(lambda: n.lue("CL_Putoaa"), "oikea", enintaan=400)
        self.assertFalse(n.lue("TGP_Auki"))
        uusi_yritys(n)

    def test_toiselle_puolelle_ilman_ketjua(self):
        for taso in RAOT:
            with self.subTest(taso=taso):
                n = huone(taso)
                malli.tunneliin(n)
                n.peli.kirjoita("SamusXPosition", RAOT[taso] + 12)
                n.peli.kirjoita("SamusYPosition", 12 * 16)
                n.kunnes(lambda: n.lue("CL_Putoaa"), enintaan=60)
                self.assertIn("MORE BOMBS AT THE CEILING", tgapu.palaute(n.peli))
                self.assertFalse(n.lue("TGP_Auki"))
                uusi_yritys(n)

    def test_mitat_ovat_samat_kuin_kartoissa(self):
        peli = tgapu.lista()
        rako = peli.osoite("CL_Rako")
        for taso, reuna in RAOT.items():
            etuala = tg.Taso(tg.KARTAT / f"ceilingbomb_{taso}.txt").kartta.etuala
            kiintea = [[etuala[y][x][0] >> 12 == 8 for x in range(reuna // 16 + 1)] for y in range(16)]
            alku, loppu = malli.REUNA // 16, reuna // 16
            self.assertEqual(peli._rom[tgapu.rom_kohta(rako + 4 * (taso - 1))] | peli._rom[tgapu.rom_kohta(rako + 4 * (taso - 1)) + 1] << 8, reuna)
            self.assertTrue(all(kiintea[10][10:loppu]) and not any(kiintea[11][10:loppu + 1]))
            self.assertTrue(kiintea[12][alku - 1] and not any(kiintea[y][x] for y in (12, 13, 14) for x in range(alku, loppu)))
            self.assertTrue(kiintea[13][loppu] and not kiintea[12][loppu] and not kiintea[10][loppu])


if __name__ == "__main__":
    unittest.main()
