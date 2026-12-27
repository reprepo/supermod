"""Vaikeutettu Botwoon: pimeys, raivon rengas ja energiapallot ja se, ettei mikään muutu, kun kytkin on pois päältä."""
import math
import unittest

from ajuri import rakenna, symbolit
from kierros import kaada, poistu, siirra
from test_pudotukset import Seuranta, pudotukset, vajaaksi
from v2apu import osoite, pomohuoneeseen, spriteja, taustan_kirkkaus

BOTWOON = 5
KUNTO, TAVALLINEN_KUNTO, RAIVORAJA = 3700, 3000, 1600
LATTIA = 0xBB
REIAT, PIILOSSA, KIERTAA, LAHESTYY, RENGAS = range(0, 10, 2)            # V2_BO_Tila
KESKELLA, SADE = (0x80, 0x7C), 0x30     # rengas
LATTIAN_ALLA = 0xCC
KUPLAT = 0x3C41, 0x3C42                 # kupla sykkii
GRAVITY = 0x20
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


def keskipiste(peli):
    return peli.lue("V2_BO_KeskiX"), peli.lue("V2_BO_KeskiY")


def pallot(peli):
    x, y = peli.osoite("V2_BO_PalloX"), peli.osoite("V2_BO_PalloY")
    return [(peli.lue(x + n) >> 8, peli.lue(y + n) >> 8) for n in range(0, 32, 2) if peli.lue(y + n)]


def spriteja_laatoilla(peli, laatat):
    return sum(spriteja(peli, laatta) for laatta in laatat)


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
    def test_alku_on_pimea_ja_pomo_tulee_vasemmalta(self):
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

    def test_piilossa_on_pimeaa_eika_paa_nay_missaan(self):
        peli = taistelussa()
        for kerta in range(3):
            odota(peli, lambda: tila(peli) == PIILOSSA and peli.lue("V2_BO_Ajastin") < 0x8000)
            while tila(peli) == PIILOSSA:
                self.assertLess(taustan_kirkkaus(peli), PIMEA, "huone on pimeä")
                self.assertTrue(peli.lue("Enemy_properties") & 0x400)
                self.assertIn(peli.lue("Enemy_instList") - osoite(peli, "InstList_Botwoon_Hide"), range(0, 8))
                self.assertEqual(spriteja_laatoilla(peli, KUPLAT), 0)
                elossa(peli, 1)
            elossa(peli, 2)
            self.assertGreater(taustan_kirkkaus(peli), 2 * PIMEA)

    def test_ennen_raivoa_ei_ole_uusia_hyokkayksia(self):
        peli = taistelussa()
        x = peli.lue("SamusXPosition")
        for _ in range(1500):
            elossa(peli, 1)
            self.assertIn(tila(peli), (REIAT, PIILOSSA))
            self.assertEqual((pallot(peli), peli.lue("SamusXPosition")), ([], x))


class Raivo(unittest.TestCase):
    def rengas(self, peli, laji, siemenia=20):
        """Odottaa rengasta, jonka paikaksi arvotaan "keskelle" tai "samus". Pomo lähtee uimaan tilanteesta peli."""
        alku = peli.tallenna()
        for siemen in range(1, siemenia):
            peli.lataa(alku)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            odota(peli, lambda: tila(peli) == LAHESTYY)
            if (keskipiste(peli) == KESKELLA) == (laji == "keskelle"):
                return
        raise AssertionError("paikkaa ei arvottu")

    def test_raivo_alkaa_pimeassa_eika_pomo_palaa_reikiin(self):
        peli = taistelussa()
        valo = taustan_kirkkaus(peli)
        peli.kirjoita("Enemy_health", RAIVORAJA - 1)
        odota(peli, lambda: peli.lue("V2_Vaihe") == 2)
        self.assertEqual(tila(peli), PIILOSSA)
        self.assertLess(taustan_kirkkaus(peli), PIMEA)
        odota(peli, lambda: tila(peli) == KIERTAA)
        self.assertIn(taustan_kirkkaus(peli), range(PIMEA, valo))
        nahdyt, paikat = set(), set()
        for _ in range(3000):
            elossa(peli, 1)
            nahdyt.add(tila(peli))
            if tila(peli) == LAHESTYY:
                paikat.add(keskipiste(peli) == KESKELLA)
            self.assertEqual(peli.lue("Botwoon_headHiddenFlag"), 0)
            self.assertNotEqual(peli.lue("Botwoon_function"), osoite(peli, "Function_Botwoon_Spitting"))
        self.assertEqual(nahdyt, {KIERTAA, LAHESTYY, RENGAS})
        self.assertEqual(paikat, {True, False}, "paikka vaihtelee")

    def test_kuplat_nayttavat_renkaan_ennen_kuin_pomo_lahtee_sinne(self):
        peli = raivossa()
        for laji in ("keskelle", "samus"):
            with self.subTest(laji=laji):
                self.rengas(peli, laji)
                paikka_alussa, ruutuja = keskipiste(peli), 0
                while tila(peli) == LAHESTYY:
                    elossa(peli, 1)
                    ruutuja += 1
                    if tila(peli) == LAHESTYY:
                        self.assertGreaterEqual(spriteja_laatoilla(peli, KUPLAT), 4)
                self.assertGreaterEqual(ruutuja, 50)
                self.assertEqual(keskipiste(peli), paikka_alussa, "rengas ei seuraa Samusta")

    def test_kuplat_nakyvat_kaikilla_aseilla(self):
        """Kuplilla on Samuksen säteen paletti, ja ilman jääsädettä sen värit 9-14 ovat mustia."""
        kuva, rom = raivossa().vram(), rakenna.ROM.read_bytes()
        kaytetyt = set()
        for laatta in KUPLAT:
            tavut = kuva[0xC000 + 32 * (laatta & 0x1FF):][:32]
            kaytetyt |= {sum((tavut[kohta + 2 * rivi] >> x & 1) << taso for taso, kohta in enumerate((0, 1, 16, 17)))
                         for rivi in range(8) for x in range(8)}
        for ase in ("Power", "Wave", "Ice", "Plasma", "Spazer"):
            alku = symbolit()["BeamPalettes_" + ase]
            paletti = rom[(alku >> 16 & 0x7F) * 0x8000 + (alku & 0x7FFF):][:32]
            for vari in kaytetyt - {0}:
                arvo = int.from_bytes(paletti[2 * vari:2 * vari + 2], "little")
                self.assertGreater(max(arvo >> siirto & 31 for siirto in (0, 5, 10)), 20, (ase, vari))

    def test_samuksen_rengas_mahtuu_seinien_valiin(self):
        peli = raivossa()
        alku = peli.tallenna()
        for x, keski in ((0x26, 0x58), (0x70, 0x70), (0xE8, 0xA8)):
            with self.subTest(x=x):
                peli.lataa(alku)
                siirra(peli, x, LATTIA)
                self.rengas(peli, "samus")
                self.assertEqual(keskipiste(peli), (keski, LATTIA))

    def test_pomo_kiertaa_rengasta_ja_vartalo_on_lattian_alla_piilossa(self):
        peli = raivossa()
        siirra(peli, 0x80, LATTIA)
        self.rengas(peli, "samus")
        odota(peli, lambda: tila(peli) == RENGAS and peli.lue("V2_BO_Sade") == SADE)
        keski, neljannekset, piilossa = keskipiste(peli), set(), 0
        while tila(peli) == RENGAS:
            x, y = paikka(peli)
            self.assertLess(abs(math.dist((x, y), keski) - SADE), 2)
            neljannekset.add((x > keski[0], y > keski[1]))
            alla = y >= LATTIAN_ALLA
            self.assertEqual(bool(peli.lue("Enemy_properties") & 0x400), alla, "lattian alla pää ei satuta")
            piilossa += alla
            elossa(peli, 1)
        self.assertEqual(len(neljannekset), 4)
        self.assertGreater(piilossa, 60)

    def test_renkaasta_paasee_ulos_osumatta_pomoon(self):
        for painovoima in (True, False):
            with self.subTest(gravity=painovoima):
                peli = raivossa()
                kyvyt = peli.lue("EquippedItems") & ~GRAVITY | (GRAVITY if painovoima else 0)
                peli.kirjoita("EquippedItems", kyvyt)
                peli.kirjoita("CollectedItems", kyvyt)
                self.rengas(peli, "samus")
                odota(peli, lambda: tila(peli) == RENGAS and peli.lue("V2_BO_Sade") == SADE)
                kiinni = 0
                for _ in range(26):                     # yli yhden kierroksen, viiden ruudun välein
                    alku, paasi = peli.tallenna(), set()
                    for suunta in ("vasen", "oikea"):
                        peli.lataa(alku)
                        peli.kirjoita("SamusInvincibilityTimer", 0)
                        siirra(peli, keskipiste(peli)[0], LATTIA)
                        peli.kirjoita("Energy", 1000)
                        for _ in range(110):
                            peli.kirjoita_tavut(peli.osoite("V2_BO_PalloY"), bytes(32))
                            peli.aja(1, suunta, "b")
                        if peli.lue("Energy") == 1000 and abs(peli.lue("SamusXPosition") - keskipiste(peli)[0]) > SADE:
                            paasi.add(suunta)
                    kiinni = 0 if paasi else kiinni + 1
                    self.assertLessEqual(kiinni, 2 if painovoima else 5, "jompikumpi puoli aukeaa pian")
                    peli.lataa(alku)
                    elossa(peli, 5)

    def test_palloja_lahtee_kahdeksaan_suuntaan_ja_ne_osuvat(self):
        peli = raivossa()
        self.rengas(peli, "keskelle")
        siirra(peli, 0x30, LATTIA)
        odota(peli, lambda: tila(peli) == RENGAS and len(pallot(peli)) == 8)
        lahto = paikka(peli)
        elossa(peli, 14)
        suunnat = {round(math.atan2(y - lahto[1], x - lahto[0]) / (math.pi / 4) * 4) for x, y in pallot(peli)}
        self.assertEqual(len(suunnat), 8)
        self.assertGreater(spriteja_laatoilla(peli, range(0x3FC8, 0x3FCC)), 6)
        for etaisyys, vahinko in ((0, 24), (0x20, 0)):  # Samuksen päällä ja vieressä
            peli.kirjoita_tavut(peli.osoite("V2_BO_PalloY"), bytes(32))
            siirra(peli, 0x30, LATTIA)
            peli.kirjoita("V2_BO_PalloX", 0x30 + etaisyys << 8)
            peli.kirjoita("V2_BO_PalloY", 0xB8 << 8)
            peli.kirjoita("SamusInvincibilityTimer", 0)
            peli.kirjoita("Energy", 1000)
            peli.aja(2)
            self.assertEqual(1000 - peli.lue("Energy"), vahinko)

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
