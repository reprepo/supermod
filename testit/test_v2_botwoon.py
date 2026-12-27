"""Vaikeutettu Botwoon: väärä pää, happopilvet, virta, raivon vapaa uinti ja se, ettei mikään muutu, kun kytkin on pois päältä."""
import unittest

from kierros import kaada, poistu, siirra
from test_pudotukset import Seuranta, pudotukset, vajaaksi
from v2apu import ammukset, ammus, osoite, pomohuoneeseen, spriteja, taustan_kirkkaus

BOTWOON = 5
KUNTO, TAVALLINEN_KUNTO, RAIVORAJA = 3700, 3000, 1600
LATTIA = 0xBB
REIAT, PIILOSSA, KIERTAA, VAROITTAA, SYOKSYY, SYLKEE, POKERRYKSISSA = range(0, 14, 2)       # V2_BO_Tila
REIKIEN_PAIKAT = {0x00: (0x40, 0x70), 0x08: (0x80, 0xB0), 0x10: (0xA0, 0x60), 0x18: (0xE0, 0x90)}
VAROITUS, VETO = 50, 150                # virta
KUPLA = 0x3C25
PILVEN_AIKA, PILVI_VAARATON = 180, 24
PIMEA = 150                              # hiekkaputousten neljä väriä vaihtuvat aina, mutta tässä huoneessa niitä ei näy


def elossa(peli, ruutuja, *napit):
    """Ajaa peliä niin, ettei Samus kuole eikä mikään työnnä häntä."""
    for _ in range(ruutuja):
        peli.kirjoita("Energy", 1499)
        peli.kirjoita("SamusInvincibilityTimer", 3)
        peli.aja(1, *napit)


def odota(peli, ehto, enintaan=3000):
    for _ in range(enintaan):
        if ehto():
            return
        elossa(peli, 1)
    raise AssertionError("ehto ei täyttynyt")


def tila(peli):
    return peli.lue("V2_BO_Tila")


def paikka(peli):
    return peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")


def taistelussa():
    """Pomo on juuri tullut ensimmäistä kertaa esiin."""
    peli = pomohuoneeseen(BOTWOON, 1)
    odota(peli, lambda: peli.lue("V2_Vaihe") == 1 and tila(peli) == REIAT)
    siirra(peli, 0xB0, LATTIA)
    return peli


def raivossa():
    peli = pomohuoneeseen(BOTWOON, 1)
    odota(peli, lambda: peli.lue("V2_Vaihe") == 1)
    peli.kirjoita("Enemy_health", RAIVORAJA - 1)
    odota(peli, lambda: tila(peli) == KIERTAA)
    siirra(peli, 0x80, LATTIA)
    return peli


def ilman_pilvia(peli):
    peli.kirjoita_tavut(peli.osoite("V2_BO_PilviAika"), bytes(12))
    peli.kirjoita("V2_BO_PilviLaskuri", 0)


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = pomohuoneeseen(BOTWOON, 0)
        self.assertEqual(peli.lue("Enemy_health"), TAVALLINEN_KUNTO)
        self.assertEqual(paikka(peli), (0x80, 0x80))
        valo = taustan_kirkkaus(peli)
        for kunto in (TAVALLINEN_KUNTO, 700):
            peli.kirjoita("Enemy_health", kunto)
            piilossa = 0
            for _ in range(1300):
                elossa(peli, 1)
                piilossa += peli.lue("Botwoon_headHiddenFlag")
                self.assertGreater(taustan_kirkkaus(peli), valo * 0.9, "huone ei pimene")
            self.assertGreater(piilossa, 100, "pomo käy yhä rei'issä")
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_Pimea"), 0x10), bytes(0x10))
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_BO_Tila"), 0x60), bytes(0x60))


class Reiat(unittest.TestCase):
    def test_alku_on_pimea_ja_pomo_tulee_kuplivasta_reiasta(self):
        peli = pomohuoneeseen(BOTWOON, 1)
        self.assertEqual(peli.lue("Enemy_health"), KUNTO)
        elossa(peli, 65)
        self.assertLess(taustan_kirkkaus(peli), PIMEA)
        self.assertGreater(peli.lue("V2_Hiljaisuus"), 0)
        odota(peli, lambda: peli.lue("V2_Vaihe") == 1 and tila(peli) == REIAT, 700)
        elossa(peli, 12)
        self.assertGreater(taustan_kirkkaus(peli), 2 * PIMEA, "valo palaa, kun pomo tulee")
        self.assertEqual(peli.lue("Botwoon_headHiddenFlag"), 0)
        x, y = paikka(peli)
        self.assertLess(abs(x - 0x40) + abs(y - 0x70), 0x28, "ensimmäinen reikä on vasemmalla")

    def test_vaara_paa_nakyy_muualla_ja_on_vaaraton(self):
        peli = taistelussa()
        for kerta in range(4):
            odota(peli, lambda: tila(peli) == PIILOSSA and peli.lue("V2_BO_Ajastin") < 0x8000)
            oikea = REIKIEN_PAIKAT[peli.lue("Botwoon_targetHoleIndex")]
            naky = 0
            while tila(peli) == PIILOSSA:
                self.assertLess(taustan_kirkkaus(peli), PIMEA, "huone on pimeä")
                self.assertTrue(peli.lue("Enemy_properties") & 0x400, "väärä pää ei satuta eikä siihen osu")
                if peli.lue("Enemy_instList") - osoite(peli, "InstList_Botwoon_Hide") not in range(0, 8):
                    naky += 1
                    self.assertIn(paikka(peli), REIKIEN_PAIKAT.values())
                    self.assertNotEqual(paikka(peli), oikea)
                elossa(peli, 1)
            self.assertGreater(naky, 30)
            odota(peli, lambda: not peli.lue("Botwoon_headHiddenFlag"), 40)
            x, y = paikka(peli)
            self.assertLess(abs(x - oikea[0]) + abs(y - oikea[1]), 0x10, "pomo tulee siitä reiästä, joka kupli")


class Pilvet(unittest.TestCase):
    def setUp(self):
        self.peli = taistelussa()

    def osuma(self, aika, x=0xB0, y=LATTIA):
        """Vahinko, kun Samus seisoo paikassa X = $B0 ja pilvellä on aikaa jäljellä."""
        peli = self.peli
        peli.kirjoita("Enemy_XPosition", 0x40)
        ilman_pilvia(peli)
        peli.kirjoita("V2_BO_PilviX", x)
        peli.kirjoita("V2_BO_PilviY", y)
        peli.kirjoita("V2_BO_PilviAika", aika)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        peli.kirjoita("Energy", 1000)
        peli.aja(4)
        return 1000 - peli.lue("Energy")

    def test_pilvi_osuu_vain_palaessaan_ja_vain_koskettaessa(self):
        alku = self.peli.tallenna()
        for aika, x, y, vahinko in ((90, 0xB0, LATTIA, 10), (PILVEN_AIKA, 0xB0, LATTIA, 0), (PILVI_VAARATON, 0xB0, LATTIA, 0),
                                    (90, 0xC4, LATTIA, 0), (90, 0xB0, 0x98, 0)):
            with self.subTest(aika=aika, x=x, y=y):
                self.peli.lataa(alku)
                self.assertEqual(self.osuma(aika, x, y), vahinko)

    def test_pilvia_tulee_hannasta_ja_lattialla_on_enintaan_yksi(self):
        peli, eniten = self.peli, 0
        ajat, korkeudet = peli.osoite("V2_BO_PilviAika"), peli.osoite("V2_BO_PilviY")
        for _ in range(2500):
            elossa(peli, 1)
            matalia = [n for n in range(0, 12, 2) if peli.lue(ajat + n) and peli.lue(korkeudet + n) >= 0x98]
            eniten = max(eniten, sum(peli.lue(ajat + n) > 0 for n in range(0, 12, 2)))
            self.assertLessEqual(len(matalia), 1)
        self.assertGreaterEqual(eniten, 2)


class Virta(unittest.TestCase):
    def test_virta_varoittaa_ja_vetaa_mutta_sita_vastaan_voi_kavella(self):
        peli = taistelussa()
        alku, suunnat = peli.tallenna(), set()
        for siemen in range(1, 20):
            peli.lataa(alku)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            siirra(peli, 0x88, LATTIA)
            peli.kirjoita("V2_BO_Virta", VAROITUS + VETO + 1)
            elossa(peli, 2)
            suunta = -1 if peli.lue("V2_BO_Suunta") else 1
            if suunta in suunnat:
                continue
            suunnat.add(suunta)
            x = peli.lue("SamusXPosition")
            elossa(peli, VAROITUS - 3)
            self.assertEqual(peli.lue("SamusXPosition"), x, "varoitus ei vielä vedä")
            veto = peli.tallenna()
            elossa(peli, 60)
            self.assertIn(suunta * (peli.lue("SamusXPosition") - x), range(35, 50))
            peli.lataa(veto)
            elossa(peli, 60, "vasen" if suunta == 1 else "oikea")
            self.assertGreater(-suunta * (peli.lue("SamusXPosition") - x), 40, "vastavirtaan pääsee")
        self.assertEqual(suunnat, {-1, 1})


class Raivo(unittest.TestCase):
    def test_raivo_alkaa_pimeassa_eika_pomo_palaa_reikiin(self):
        peli = taistelussa()
        valo = taustan_kirkkaus(peli)
        peli.kirjoita("Enemy_health", RAIVORAJA - 1)
        odota(peli, lambda: peli.lue("V2_Vaihe") == 2)
        self.assertEqual(tila(peli), PIILOSSA)
        self.assertLess(taustan_kirkkaus(peli), PIMEA)
        odota(peli, lambda: tila(peli) == KIERTAA)
        self.assertIn(taustan_kirkkaus(peli), range(PIMEA, valo))
        nahdyt = set()
        for _ in range(2400):
            elossa(peli, 1)
            nahdyt.add(tila(peli))
            self.assertEqual(peli.lue("Botwoon_headHiddenFlag"), 0)
            x, y = paikka(peli)
            self.assertTrue(0x2E <= x <= 0xDA and 0x4C <= y <= 0xBC, (x, y))
        self.assertEqual(nahdyt, {KIERTAA, VAROITTAA, SYOKSYY, SYLKEE, POKERRYKSISSA})

    def test_syoksy_osuu_paikallaan_seisovaan_ja_sen_vaistaa_juoksemalla(self):
        peli = raivossa()
        for kerta in range(3):
            odota(peli, lambda: tila(peli) == KIERTAA)
            siirra(peli, 0x80, LATTIA)
            odota(peli, lambda: tila(peli) == VAROITTAA and peli.lue("V2_BO_Ajastin") == 19, 4000)
            self.assertLess(paikka(peli)[1], 0x78, "syöksy lähtee ylhäältä")
            ilman_pilvia(peli)
            alku = peli.tallenna()
            vahingot = {}
            for napit in ((), ("oikea", "b"), ("vasen", "b")):
                peli.lataa(alku)
                peli.kirjoita("SamusInvincibilityTimer", 0)
                peli.kirjoita("Energy", 1000)
                peli.aja_kunnes(lambda: tila(peli) in (POKERRYKSISSA, KIERTAA), 120, *napit) if not napit else None
                for _ in range(60 if napit else 0):
                    peli.aja(1, *napit)
                vahingot[napit] = 1000 - peli.lue("Energy")
            self.assertGreater(vahingot[()], 0)
            self.assertEqual(min(vahingot.values()), 0, vahingot)

    def test_seinan_vieressa_pomo_sylkee_eika_syoksy(self):
        for x in (0x26, 0xE9):
            with self.subTest(x=x):
                peli, sylkyja = raivossa(), 0
                siirra(peli, x, LATTIA)
                for _ in range(1200):
                    self.assertNotIn(tila(peli), (VAROITTAA, SYOKSYY))
                    sylkyja += len(ammukset(peli, "EnemyProjectile_BotwoonsSpit")) == 5
                    peli.kirjoita("V2_BO_Virta", 400)
                    elossa(peli, 1)
                self.assertGreater(sylkyja, 0)

    def test_pokerryksissa_pomo_on_paikallaan_ja_siihen_osuu(self):
        peli = raivossa()
        odota(peli, lambda: tila(peli) == POKERRYKSISSA, 4000)
        x, ruutuja = paikka(peli), 0
        while tila(peli) == POKERRYKSISSA:
            self.assertEqual(paikka(peli), x)
            self.assertFalse(peli.lue("Enemy_properties") & 0x400)
            elossa(peli, 1)
            ruutuja += 1
        self.assertGreater(ruutuja, 55)

    def test_kuplat_nayttavat_virran_ennen_vetoa(self):
        peli = taistelussa()
        peli.kirjoita("V2_BO_Virta", VAROITUS + VETO + 13)
        elossa(peli, 10)
        self.assertEqual(spriteja(peli, KUPLA), 0)
        nakyi = 0
        for _ in range(VAROITUS - 5):
            elossa(peli, 1)
            nakyi += spriteja(peli, KUPLA) > 0
        self.assertGreater(nakyi, 30)

    def test_virta_ei_ala_syoksyn_aikana(self):
        peli = raivossa()
        odota(peli, lambda: tila(peli) == VAROITTAA, 4000)
        virta = peli.lue("V2_BO_Virta")
        self.assertGreater(virta, VAROITUS + VETO)
        while tila(peli) != KIERTAA:
            self.assertEqual(peli.lue("V2_BO_Virta"), virta)
            elossa(peli, 1)

    def test_raivo_ei_hidastu(self):
        peli = raivossa()
        hitaita, ennen = 0, peli.lue("NMI_FrameCounter")
        for _ in range(1500):
            elossa(peli, 1)
            nyt = peli.lue("NMI_FrameCounter")
            hitaita += nyt == ennen
            ennen = nyt
        self.assertLessEqual(hitaita, 2)


class Voitto(unittest.TestCase):
    def voita(self, peli):
        vajaaksi(peli)
        seuranta = Seuranta(peli, BOTWOON)
        kaada(peli, BOTWOON)
        self.assertEqual((peli.lue("V2_Vaihe"), peli.lue("V2_Pimea")), (3, 0))
        self.assertGreater(taustan_kirkkaus(peli), 2 * PIMEA)
        peli.aja(450)
        self.assertEqual((seuranta.kuolleena, pudotukset(peli)), (0, set()))
        self.assertTrue(poistu(peli, BOTWOON))

    def test_voitto_heti_alussa(self):
        self.voita(pomohuoneeseen(BOTWOON, 1))

    def test_voitto_raivossa(self):
        self.voita(raivossa())


if __name__ == "__main__":
    unittest.main()
