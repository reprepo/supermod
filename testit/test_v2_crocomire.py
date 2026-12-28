"""Vaikeutettu Crocomire: rynnäkkö, pomppiva sylky, luuranko, lentävä pää ja se, ettei mikään muutu, kun kytkin on pois."""
import unittest
from functools import cache

from ajuri import Peli, alkuperaiset_symbolit          # lisää myös tyokalut-kansion polkuun
import luuranko as piirros
from kierros import CROCOMIRE, POMOT, aloita_kierros, aseta_kyvyt, kaada, kulje, siirra
from test_pudotukset import pudotukset, vajaaksi
from rakenna import ALKUP_ROM
from v2apu import ammukset, ammus, kuuntele, osoite, pomohuoneeseen, spriteja, taustan_kirkkaus, varatankki_tayttyy

HI_JUMP = 0x0100                        # esinebitti, ei kyvyn numero kuten kierros.HI_JUMP
LATTIA = 0x9B                           # Samuksen korkeus lattialla
SILTA, LUUKKU = 0x640, 0x378
SEISOO, VAROITTAA, ISKEE, RYNT_VARO, RYNTAA, PERUUTTAA, HAJOAA, MAKAA = range(0, 16, 2)
LENTAA, TAHTAA, AMPUU, SYOKSY_VARO, SYOKSYY, KUOLEE = range(18, 30, 2)
OHJUS, SUPER, SADE = 0x8100, 0x8200, 0x8010
ETEEN, SYLKEE = 6, 8
TAHTAYS_LUKKO = 22
KUOLO, MURINA, HUUTO, LUUT, OSUMA, LATAUS, LASER = 0x25, 0x2B, 0x74, 0x75, 0x54, 0x20, 0x67     # ääniefektien kirjasto 2
TAHTAYSPISTE, LASERPALA = 0x23E2, 0x23E0  # laatta ja ominaisuudet


def huoneeseen(peli, vaikea):
    aloita_kierros(CROCOMIRE, peli)
    _, esineet, sateet = POMOT[CROCOMIRE]
    aseta_kyvyt(peli, esineet & ~HI_JUMP, sateet)               # Hi-Jump voi puuttua, ja kaikki pitää voida väistää ilmankin
    peli.kirjoita("BR_Vaikea", vaikea)
    assert kulje(peli, "oikea")


def sulata(peli):
    """Pomo sulaa, ja Samus seisoo vielä sillan vasemmalla puolella."""
    siirra(peli, 0x4C0, LATTIA, enintaan=200)
    while kuolinvaihe(peli) == 0:
        peli.kirjoita("Enemy_XPosition", peli.lue("Enemy_XPosition") + 2)
        peli.aja(1)
    peli.aja_kunnes(lambda: kuolinvaihe(peli) == 0x3E)


def luuranko_esiin(peli):
    """Luuranko tulee seinän läpi."""
    siirra(peli, 0x260, LATTIA)
    peli.aja_kunnes(lambda: kuolinvaihe(peli) == 0x48)


def hajota_luuranko(peli):
    """Luuranko hajoaa, ja pää lähtee lentoon."""
    elossa(peli, 120)
    osu(peli, OHJUS, vahinko=9999)
    peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == LENTAA, 900)


def sulanut(peli):
    huoneeseen(peli, 1)
    sulata(peli)


def luuranko(peli):
    sulanut(peli)
    luuranko_esiin(peli)


def paa(peli):
    luuranko(peli)
    hajota_luuranko(peli)


def alku(funktio):
    peli = Peli()
    peli.alkuun(funktio)
    return peli


def kuolinvaihe(peli):
    return peli.lue("Crocomire_deathSequenceIndex")


def tila(peli):
    return peli.lue("V2_CR_Tila")


def kestaa(peli):
    peli.kirjoita("Energy", 1499)
    return True


def elossa(peli, ruutuja, *napit):
    for _ in range(ruutuja):
        kestaa(peli)
        peli.aja(1, *napit)


def osu(peli, tyyppi, vahinko=100):
    """Samuksen ammus osuu pomoon. Palauttaa, paljonko kunto laski."""
    ennen = peli.lue("Enemy_health")
    for kentta, arvo in (("XPositions", peli.lue("Enemy_XPosition")), ("YPositions", peli.lue("Enemy_YPosition")), ("XRadii", 4),
                         ("YRadii", 4), ("Damages", vahinko), ("Directions", 2), ("XVelocities", 0), ("YVelocities", 0),
                         ("PreInstructions", osoite(peli, "RTS_90B169")), ("InstructionTimers", 0x7F),
                         ("Types", tyyppi)):
        peli.kirjoita("SamusProjectile_" + kentta, arvo)
    peli.kirjoita("SamusProjectile_ProjectileCounter", 1)
    peli.aja(1)
    peli.kirjoita("SamusProjectile_Types", 0)
    peli.kirjoita("SamusProjectile_ProjectileCounter", 0)
    return ennen - peli.lue("Enemy_health")


def aanet_kunnes(peli, ehto, enintaan=900):
    """Äänet siihen ruutuun asti, jolla ehto täyttyy."""
    kuultu = set()
    for _ in range(enintaan):
        kuultu |= kuuntele(peli, 2, 1, lambda: elossa(peli, 1))
        if ehto():
            return kuultu
    raise AssertionError("ehto ei täyttynyt: " + peli.tilanne())


def tilaan(peli, uusi, lista, ajastin):
    peli.kirjoita("V2_CR_Tila", uusi)
    peli.kirjoita("V2_CR_Ajastin", ajastin)
    peli.kirjoita("Enemy_instList", osoite(peli, "V2_CR_L_" + lista))
    peli.kirjoita("Enemy_instTimer", 1)


def vahinko(peli, ruutuja, *napit):
    peli.kirjoita("SamusInvincibilityTimer", 0)
    peli.kirjoita("Energy", 1000)
    peli.aja(ruutuja, *napit)
    return 1000 - peli.lue("Energy")


def hereille(peli, toiminto, lista):
    peli.kirjoita("Crocomire_fightFunctionIndex", toiminto)
    peli.kirjoita("Enemy_instList", osoite(peli, "InstList_Crocomire_" + lista))
    peli.kirjoita("Enemy_instTimer", 1)


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = pomohuoneeseen(CROCOMIRE, 0)
        valo = taustan_kirkkaus(peli)
        siirra(peli, 0x3C0, LATTIA)
        hereille(peli, SYLKEE, "ProjectileAttack_0")
        pomppuja = 0
        for _ in range(500):
            kestaa(peli)
            peli.aja(1)
            pomppuja += sum(ammus(peli, n, "Var1") for n in ammukset(peli, "EnemyProjectile_CrocomiresProjectile"))
        self.assertEqual(pomppuja, 0, "sylky ei pompi")
        self.assertGreaterEqual(taustan_kirkkaus(peli), valo)
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_Pimea"), 0x10), bytes(0x10))
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_CR_Tila"), 0x60), bytes(0x60))

    def test_voitto_tulee_kun_luuranko_hajoaa(self):
        peli = pomohuoneeseen(CROCOMIRE, 0)
        kaada(peli, CROCOMIRE)
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_CR_Tila"), 0x60), bytes(0x60))


class Alkutaistelu(unittest.TestCase):
    def setUp(self):
        self.peli = pomohuoneeseen(CROCOMIRE, 1)
        siirra(self.peli, 0x3D0, LATTIA, enintaan=200)

    def test_rynnakko_varoittaa_ja_vie_matkaa_takaisin(self):
        peli = self.peli
        hereille(peli, ETEEN, "StepForward")
        peli.kirjoita("V2_CR_Rynnakko", 1)
        alussa = peli.lue("Enemy_XPosition")
        elossa(peli, 40)
        self.assertLess(abs(peli.lue("Enemy_XPosition") - alussa), 8, "ennakkomerkin ajan pomo pysyy paikallaan")
        elossa(peli, 60)
        self.assertGreater(alussa - peli.lue("Enemy_XPosition"), 80)
        self.assertLess(peli.lue("V2_CR_Rynnakko"), 0x8000, "rynnäkkö loppuu")

    def test_rynnakko_ja_raivo_alkavat_huudolla(self):
        peli = self.peli
        hereille(peli, ETEEN, "StepForward")
        peli.kirjoita("V2_CR_Rynnakko", 1)
        self.assertIn(HUUTO, aanet_kunnes(peli, lambda: peli.lue("V2_CR_Rynnakko") >= 0x8000, 10))
        siirra(peli, 0x490, LATTIA, enintaan=200)
        peli.kirjoita("V2_CR_Rynnakko", 2000)
        peli.kirjoita("Enemy_XPosition", 0x550)
        self.assertIn(HUUTO, aanet_kunnes(peli, lambda: peli.lue("V2_Vaihe") == 2, 10))

    def test_osuma_suuhun_pysayttaa_rynnakon(self):
        peli = self.peli
        hereille(peli, ETEEN, "StepForward")
        peli.kirjoita("V2_CR_Rynnakko", 1)
        elossa(peli, 60)
        peli.kirjoita("Crocomire_stepCounter", 1)
        peli.kirjoita("Crocomire_fightFlags", peli.lue("Crocomire_fightFlags") | 0x800)
        elossa(peli, 12)
        self.assertLess(peli.lue("V2_CR_Rynnakko"), 0x8000)

    def test_sylky_pomppii_ja_katoaa(self):
        peli = self.peli
        peli.kirjoita("V2_CR_Rynnakko", 2000)
        hereille(peli, SYLKEE, "ProjectileAttack_0")
        eniten = 0
        for _ in range(500):
            kestaa(peli)
            peli.aja(1)
            nyt = ammukset(peli, "EnemyProjectile_CrocomiresProjectile")
            eniten = max([eniten] + [ammus(peli, n, "Var1") for n in nyt])
        self.assertGreaterEqual(eniten, 1)
        self.assertLessEqual(eniten, 4)

    def laske_syljet(self, vaihe):
        peli = self.peli
        peli.kirjoita("V2_CR_Rynnakko", 2000)
        peli.kirjoita("V2_Vaihe", vaihe)
        hereille(peli, SYLKEE, "ProjectileAttack_0")
        elossa(peli, 10)
        alkuja, edellinen = 1, 0
        for _ in range(600):
            peli.kirjoita("RandomNumberSeed", 0x0FFF)           # muuten uusi sylky voi alkaa sattumalta
            kestaa(peli)
            peli.aja(1)
            nyt = peli.lue("Crocomire_projectileCounter")
            alkuja += nyt == 0 and edellinen > 0
            edellinen = nyt
        return alkuja

    def test_taistelussa_yksi_sylky(self):
        self.assertEqual(self.laske_syljet(1), 1)

    def test_raivossa_kaksi_sylkya(self):
        self.assertEqual(self.laske_syljet(2), 2)

    def test_raivossa_lattia_pysyy_ehjana(self):
        peli = self.peli
        siirra(peli, 0x490, LATTIA, enintaan=200)
        peli.kirjoita("Enemy_XPosition", 0x550)
        elossa(peli, 2)
        self.assertEqual(peli.lue("V2_Vaihe"), 2)
        self.assertGreater(peli.lue("V2_Pimea"), 0)
        rivi = peli.osoite("LevelData") + 2 * 11 * 128
        ehja = peli.lue_tavut(rivi, 256)
        for _ in range(60):
            elossa(peli, 10)
            peli.kirjoita("Enemy_XPosition", 0x550)             # silta ei sorru kesken kokeen
            self.assertEqual(peli.lue_tavut(rivi, 256), ehja)
        self.assertEqual(kuolinvaihe(peli), 0)


class Tulo(unittest.TestCase):
    def test_sulaminen_ei_ole_voitto_ja_luuranko_tulee_luukullakin(self):
        peli = alku(sulanut)
        self.assertEqual(peli.lue("BR_Pomo"), CROCOMIRE)
        elossa(peli, 200)
        self.assertEqual(kuolinvaihe(peli), 0x3E, "luuranko odottaa, kunnes Samus on lähdössä")
        siirra(peli, LUUKKU, LATTIA)
        self.assertEqual(kuolinvaihe(peli), 0x3E)
        peli.aja(20, "a", "ylos")
        self.assertEqual(kuolinvaihe(peli), 0x40, "hyppy luukkua kohti riittää")
        self.assertGreater(peli.lue("V2_Pimea"), 0, "pimeää, kunnes seinä hajoaa")
        peli.aja_kunnes(lambda: kestaa(peli) and kuolinvaihe(peli) == 0x48)
        self.assertEqual(peli.lue("V2_Pimea"), 0)
        elossa(peli, 5)
        self.assertEqual(peli.lue("BR_Pomo"), CROCOMIRE)

    def test_musiikki_vaikenee_sulamiseen_ja_alkaa_kun_luuranko_tulee(self):
        peli = alku(sulanut)
        aanet_kunnes(peli, lambda: peli.lue("MusicTrackIndex") == 0, 60)
        elossa(peli, 120)
        self.assertEqual(peli.lue("MusicTrackIndex"), 0)
        luuranko_esiin(peli)
        aanet_kunnes(peli, lambda: peli.lue("MusicTrackIndex") == 5, 60)
        elossa(peli, 25)
        osu(peli, OHJUS, 9999)
        aanet_kunnes(peli, lambda: tila(peli) == MAKAA, 400)
        aanet_kunnes(peli, lambda: peli.lue("MusicTrackIndex") == 0, 60)
        aanet_kunnes(peli, lambda: tila(peli) == LENTAA)
        aanet_kunnes(peli, lambda: peli.lue("MusicTrackIndex") == 5, 60)

    def test_luukku_ja_oikea_reuna_ovat_kiinni(self):
        peli = alku(luuranko)
        huone = peli.lue("RoomPointer")
        for _ in range(4):
            siirra(peli, LUUKKU, 0x40)
            elossa(peli, 40, "x", "ylos")
        self.assertEqual(peli.lue("RoomPointer"), huone)
        siirra(peli, 0x3E0, LATTIA)
        elossa(peli, 90, "oikea")
        self.assertLess(peli.lue("SamusXPosition"), 0x400)


    def test_happo_pysyy_areenan_alapuolella(self):
        peli = alku(luuranko)
        for _ in range(600):
            kestaa(peli)
            peli.aja(1)
            self.assertGreater(peli.lue("FX_YPosition"), 0xB0, "lattian yläreuna on 0xB0")


class Luuranko(unittest.TestCase):
    def setUp(self):
        self.peli = alku(luuranko)
        elossa(self.peli, 25)

    def test_iskusta_ja_osumasta_kuuluu_aani(self):
        peli = self.peli
        siirra(peli, 0x2D0, LATTIA)
        peli.kirjoita("Enemy_XPosition", 0x290)
        tilaan(peli, SEISOO, "Seisoo", 1)
        self.assertIn(MURINA, aanet_kunnes(peli, lambda: tila(peli) == VAROITTAA, 60))
        self.assertIn(LUUT, aanet_kunnes(peli, lambda: tila(peli) == ISKEE, 60))
        self.assertIn(OSUMA, kuuntele(peli, 2, 2, lambda: osu(peli, OHJUS)))

    def test_ryntayksesta_kuuluu_aani(self):
        peli = self.peli
        siirra(peli, 0x3E0, LATTIA)
        alussa = peli.tallenna()
        for torjuttu in (False, True):
            with self.subTest(torjuttu=torjuttu):
                peli.lataa(alussa)
                peli.kirjoita("Enemy_XPosition", 0x260)
                tilaan(peli, SEISOO, "Seisoo", 1)
                self.assertIn(HUUTO, aanet_kunnes(peli, lambda: tila(peli) == RYNT_VARO, 10))
                aanet_kunnes(peli, lambda: tila(peli) == RYNTAA, 90)
                if torjuttu:
                    self.assertIn(HUUTO, kuuntele(peli, 2, 4, lambda: osu(peli, SUPER, 700)))
                    self.assertEqual(tila(peli), PERUUTTAA)
                else:
                    self.assertLessEqual({MURINA, KUOLO}, aanet_kunnes(peli, lambda: tila(peli) != RYNTAA, 250))
                    self.assertGreater(peli.lue("EarthquakeTimer"), 0)

    def test_luuranko_lahestyy_samusta(self):
        peli = self.peli
        siirra(peli, 0x3A0, LATTIA)
        peli.kirjoita("Enemy_XPosition", 0x270)
        tilaan(peli, SEISOO, "Seisoo", 60)
        elossa(peli, 50)
        self.assertEqual(tila(peli), SEISOO)
        self.assertGreater(peli.lue("Enemy_XPosition"), 0x274)

    def test_ylaisku_ja_alaisku_arvotaan(self):
        peli = self.peli
        siirra(peli, 0x2D0, LATTIA)
        peli.kirjoita("Enemy_XPosition", 0x290)
        alussa, iskut = peli.tallenna(), set()
        for siemen in range(1, 20):
            peli.lataa(alussa)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            tilaan(peli, SEISOO, "Seisoo", 1)
            aanet_kunnes(peli, lambda: tila(peli) == VAROITTAA, 60)
            iskut.add(peli.lue("Enemy_instList") >= osoite(peli, "V2_CR_L_AlaVaro"))
        self.assertEqual(iskut, {False, True})

    def test_heikko_ohjukselle_superille_ja_ladatulle_sateelle(self):
        for tyyppi, odotettu in ((OHJUS, 100), (SUPER, 100), (SADE, 100), (0x8000, 0)):
            self.assertEqual(osu(self.peli, tyyppi), odotettu, hex(tyyppi))
            self.peli.aja(20)

    def spritet(self):
        """Näkyvien spritejen (laatta, paletti). Taistelussa palettien 1 ja 7 spritet ovat luurangon osia, ja 0 on valkoinen."""
        oam = self.peli.lue_tavut(self.peli.osoite("OAMLow"), 512)
        return [(oam[i + 2] | (oam[i + 3] & 1) << 8, oam[i + 3] >> 1 & 7) for i in range(0, 512, 4) if oam[i + 1] < 0xE0]

    def luurangon_varit(self):
        """Paletit 0, 1 ja 7."""
        alku = self.peli.osoite("Palettes_SpriteP0")
        return [self.peli.lue_tavut(alku + 32 * paletti, 32) for paletti in (0, 1, 7)]

    def valahdys(self, ruutuja=24):
        """Jokaisesta ruudusta (valkoisia spritejä, luurangon omanvärisiä spritejä)."""
        tulos = []
        for _ in range(ruutuja):
            elossa(self.peli, 1)
            paletit = [paletti for _, paletti in self.spritet()]
            tulos.append((paletit.count(0), paletit.count(1) + paletit.count(7)))
        return tulos

    def test_koko_luuranko_valahtaa_vain_tehoavasta_osumasta(self):
        peli = self.peli
        siirra(peli, 0x330, LATTIA)
        elossa(peli, 40)
        alussa = peli.tallenna()
        tapaukset = ((OHJUS, 100, SEISOO, "Seisoo", 7000, True), (SUPER, 300, SEISOO, "Seisoo", 7000, True),
                     (SADE, 100, SEISOO, "Seisoo", 7000, True), (OHJUS, 100, VAROITTAA, "YlaVaro", 3000, True),
                     (SUPER, 700, RYNTAA, "Ryntaa", 7000, True), (0x8000, 100, SEISOO, "Seisoo", 7000, False))
        for tyyppi, maara, uusi, lista, kunto, valahtaa in tapaukset:
            with self.subTest(tyyppi=hex(tyyppi), lista=lista):
                peli.lataa(alussa)
                peli.kirjoita("Enemy_XPosition", peli.lue("Layer1XPosition") + 60)
                peli.kirjoita("Enemy_health", kunto)
                tilaan(peli, uusi, lista, 60)
                elossa(peli, 3)
                varit = self.luurangon_varit()
                osu(peli, tyyppi, maara)
                ruudut = self.valahdys()
                self.assertTrue(all(not valkoisia or not omia for valkoisia, omia in ruudut), "koko luuranko kerralla")
                self.assertEqual(sum(valkoisia > 0 for valkoisia, _ in ruudut) >= 4, valahtaa)
                self.assertEqual([valkoisia for valkoisia, _ in ruudut[-10:]], [0] * 10, "päättyy")
                self.assertEqual(self.luurangon_varit(), varit, "värejä ei muuteta")

    def test_hajoava_luuranko_on_omanvarinen(self):
        osu(self.peli, OHJUS, 9999)
        self.assertEqual(tila(self.peli), HAJOAA)
        self.assertEqual([valkoisia for valkoisia, _ in self.valahdys()], [0] * 24)

    def iskun_osumat(self, laji, *napit):
        """Etäisyydet, joilta isku osuu, kun Samus painaa nappeja viimeisestä kymmenestä varoitusruudusta alkaen."""
        peli, osumat = self.peli, []
        alussa = peli.tallenna()
        for vali in (0x50, 0x60, 0x70, 0x80, 0x90):
            peli.lataa(alussa)
            siirra(peli, 0x290 + vali, LATTIA)
            peli.kirjoita("Enemy_XPosition", 0x290)
            tilaan(peli, VAROITTAA, laji + "Varo", 34)
            elossa(peli, 24)
            self.assertEqual(tila(peli), VAROITTAA)
            peli.kirjoita("SamusInvincibilityTimer", 0)
            peli.kirjoita("Energy", 1000)
            for ruutu in range(60):
                peli.aja(1, *(napit if ruutu < 40 else ()))
                if tila(peli) not in (VAROITTAA, ISKEE):
                    break
            if peli.lue("Energy") < 1000:
                osumat.append(vali)
        return osumat

    def test_iskut_osuvat_paikallaan_seisovaan(self):
        for laji in ("Yla", "Ala"):
            self.assertEqual(self.iskun_osumat(laji), [0x50, 0x60, 0x70, 0x80, 0x90], laji)

    def test_ylaiskun_alle_voi_kyykistya_kaikilta_etaisyyksilta(self):
        self.assertEqual(self.iskun_osumat("Yla", "alas"), [])

    def test_alaiskun_yli_voi_hypata_kaikilta_etaisyyksilta(self):
        self.assertEqual(self.iskun_osumat("Ala", "a"), [])

    def test_ryntays_pysahtyy_kun_siihen_ampuu(self):
        peli = self.peli
        siirra(peli, 0x3E0, LATTIA)
        peli.kirjoita("Enemy_XPosition", 0x260)
        tilaan(peli, RYNT_VARO, "RyntVaro", 30)
        elossa(peli, 25)
        self.assertEqual(peli.lue("Enemy_XPosition"), 0x260, "ennakkomerkki")
        elossa(peli, 20)
        self.assertEqual(tila(peli), RYNTAA)
        osu(peli, SUPER, 300)
        self.assertEqual(tila(peli), RYNTAA)
        elossa(peli, 14)
        osu(peli, SUPER, 300)
        self.assertEqual(tila(peli), PERUUTTAA)

    def test_nurkassa_on_turvassa_ryntaykselta(self):
        peli = self.peli
        siirra(peli, 0x3F0, LATTIA)
        peli.kirjoita("Enemy_XPosition", 0x260)
        tilaan(peli, RYNT_VARO, "RyntVaro", 5)
        self.assertEqual(vahinko(peli, 130), 0)

    def test_nurkkaan_isketaan_ryntayksen_peraan(self):
        """Ryntäys ei yllä oikeaan reunaan, joten siellä seisovaa odottaa isku. Sen jälkeen luuranko perääntyy."""
        peli = self.peli
        alussa = peli.tallenna()
        for x in (0x3C0, 0x3D8, 0x3FB):
            with self.subTest(x=hex(x)):
                peli.lataa(alussa)
                siirra(peli, x, LATTIA)
                peli.kirjoita("Enemy_XPosition", 0x320)
                peli.kirjoita("Enemy_health", 7000)
                tilaan(peli, RYNT_VARO, "RyntVaro", 5)
                peli.aja_kunnes(lambda: tila(peli) == VAROITTAA, 60)
                self.assertGreater(vahinko(peli, 34 + 26), 0)
                peli.aja_kunnes(lambda: tila(peli) == SEISOO, 200)
                self.assertLess(peli.lue("Enemy_XPosition"), 0x350)

    def test_nurkassa_voi_vaistaa_kahden_iskun_sarjan(self):
        """Pelaaja ei pääse pakoon, joten kyykyn ja hypyn pitää riittää kummassakin järjestyksessä, myös ilman Hi-Jumpia."""
        peli = self.peli
        alussa = peli.tallenna()
        for x in (0x3C0, 0x3D8, 0x3FB):
            for eka in ("Yla", "Ala"):
                with self.subTest(x=hex(x), eka=eka):
                    peli.lataa(alussa)
                    siirra(peli, x, LATTIA)
                    peli.kirjoita("Enemy_XPosition", 0x378)
                    peli.kirjoita("Enemy_health", 1500)
                    peli.kirjoita("V2_CR_Toinen", 0)
                    tilaan(peli, VAROITTAA, eka + "Varo", 34)
                    peli.kirjoita("SamusInvincibilityTimer", 0)
                    peli.kirjoita("Energy", 1000)
                    iskuja = 0
                    for ajastin, alas, hyppy in ((34, eka == "Yla", 22), (24, eka == "Ala", 12)):
                        for ruutu in range(ajastin + 26):
                            maassa, pystyssa = peli.lue("SamusYPosition") >= LATTIA - 1, peli.lue("SamusYRadius") >= 0x13
                            napautus = ruutu % 4 < 2
                            if alas:
                                peli.aja(1, *(("alas",) if maassa and pystyssa and napautus else ()))
                            elif not pystyssa and maassa and ruutu < hyppy:
                                peli.aja(1, *(("ylos",) if napautus else ()))
                            else:
                                peli.aja(1, *(("a",) if hyppy <= ruutu < hyppy + 18 else ()))
                            iskuja += ruutu == ajastin + 5 and tila(peli) == ISKEE
                    self.assertEqual(iskuja, 2)
                    self.assertEqual(peli.lue("Energy"), 1000)

    def test_nurkassa_hajonneen_luurangon_paa_jaa_areenalle(self):
        peli = self.peli
        siirra(peli, 0x3FB, LATTIA)
        peli.kirjoita("Enemy_XPosition", 0x3AE)
        osu(peli, OHJUS, 9999)
        self.assertEqual(tila(peli), HAJOAA)
        peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == MAKAA, 400)
        self.assertLessEqual(peli.lue("Enemy_XPosition"), 0x3D0)

    def test_seinan_vieressa_samus_ei_jaa_luurankoon_kiinni(self):
        """Luuranko tulee Samuksen päälle: osuma heittää hänet oikealle, ja hän tottelee taas ohjausta."""
        peli = alku(sulanut)
        pohja = peli.tallenna()
        for x in (0x215, 0x235, 0x260):
            for napit in ((), ("vasen", "x")):
                with self.subTest(x=x, napit=napit):
                    peli.lataa(pohja)
                    siirra(peli, x, LATTIA)
                    peli.aja_kunnes(lambda: kestaa(peli) and kuolinvaihe(peli) == 0x48, 900)
                    elossa(peli, 100, *napit)           # vika näkyi vasta, kun samoja nappeja pidettiin pitkään
                    paikka = peli.lue("SamusXPosition")
                    elossa(peli, 60, "oikea", "b")
                    self.assertGreater(peli.lue("SamusXPosition"), paikka + 0x40)
                    self.assertGreater(peli.lue("SamusYPosition"), 0x60)

    def lataa_vauhti(self, peli):
        """Juoksee areenan oikeasta reunasta kohti seinää, josta luuranko on tulossa, kunnes Speed Boosterin vauhti on täynnä."""
        siirra(peli, 0x260, LATTIA)
        peli.aja_kunnes(lambda: kestaa(peli) and kuolinvaihe(peli) == 0x40)
        elossa(peli, 300, "oikea")
        peli.aja_kunnes(lambda: kestaa(peli) and kuolinvaihe(peli) == 0x44)
        elossa(peli, 60)
        for _ in range(140):
            if peli.lue("ContactDamageIndex") == 1:
                return
            ennen, laskuri = peli.tallenna(), peli.lue("SamusBoostTimer")
            peli.aja(1, "vasen", "b")                   # juoksunappi vain ruuduilla, joilla vauhti kasvaa: areena on lyhyt
            if peli.lue("SamusBoostTimer") <= laskuri and peli.lue("ContactDamageIndex") != 1:
                peli.lataa(ennen)
                peli.aja(1, "vasen")
        self.fail("vauhti ei täyttynyt")

    def tottelee(self, peli):
        elossa(peli, 90)
        x = peli.lue("SamusXPosition")
        elossa(peli, 30, "oikea")
        self.assertGreater(peli.lue("SamusXPosition"), x + 0x10)
        self.assertGreater(peli.lue("SamusYPosition"), LATTIA - 8)

    def test_luurankoon_voi_osua_speed_boosterin_vauhdissa(self):
        """Osuma lopettaa vauhdin ja vahingoittaa: Samus ei ole haavoittumaton eikä jää kiinni."""
        peli = alku(sulanut)
        self.lataa_vauhti(peli)
        energia = peli.lue("Energy")
        paikat = []
        for _ in range(150):
            peli.aja(1, "vasen", "b")
            if peli.lue("ContactDamageIndex") == 1:
                paikat.append(peli.lue("SamusXPosition") - peli.lue("Enemy_XPosition"))
        self.assertLess(peli.lue("Energy"), energia)
        self.assertLessEqual(paikat.count(min(paikat)), 2, "vauhti loppuu heti luurankoon")
        self.tottelee(peli)

    def test_shinespark_loppuu_luurankoon(self):
        """Spark kuluttaa energiaa joka ruudulla, joten sen on loputtava törmäykseen."""
        peli = alku(sulanut)
        self.lataa_vauhti(peli)
        peli.aja(3, "alas")
        peli.aja(10)
        energia = peli.lue("Energy")
        peli.aja(9, "a")
        peli.aja(3)
        vauhdit = []
        for ruutu in range(200):
            peli.aja(1, *(("vasen", "a") if ruutu < 28 else ()))
            vauhdit.append(peli.lue("ContactDamageIndex"))
        self.assertIn(2, vauhdit, "spark lähti")
        self.assertNotEqual(vauhdit[-1], 2, "spark loppui")
        self.assertLess(energia - peli.lue("Energy"), 100)
        self.tottelee(peli)

    def kuvassa(self):
        """Luurangon keskikohta kuvan vasemmasta reunasta."""
        return self.peli.lue("Enemy_XPosition") - self.peli.lue("Layer1XPosition")

    def test_isku_alkaa_vasta_kun_luuranko_nakyy(self):
        """Samus on kääntynyt juostuaan oikealle: kamera ei seuraa, ja iskun päässä oleva luuranko on kuvan ulkopuolella."""
        peli = self.peli
        siirra(peli, 0x320, LATTIA)
        elossa(peli, 30)
        alussa = peli.tallenna()
        for tapaus, uusi, lista, kunto in (("ensimmäinen isku", SEISOO, "Seisoo", 6000), ("sarjan toinen isku", ISKEE, "YlaIsku", 1500)):
            with self.subTest(tapaus):
                peli.lataa(alussa)
                peli.kirjoita("Enemy_XPosition", peli.lue("Layer1XPosition") - 40)
                peli.kirjoita("Enemy_health", kunto)
                peli.kirjoita("V2_CR_Toinen", 0)
                tilaan(peli, uusi, lista, 1)
                self.assertLess(peli.lue("SamusXPosition") - peli.lue("Enemy_XPosition"), 0xA0, "iskun päässä")
                peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == VAROITTAA, 90)
                self.assertGreaterEqual(self.kuvassa(), 16)

    def test_pakeneva_samus_ei_esta_hyokkayksia(self):
        """Samus juoksee karkuun, kääntyy ja ampuu. Luuranko ei jää kävelemään, vaan iskee tai ryntää."""
        peli, tauko, hyokkayksia, edellinen = self.peli, 0, 0, SEISOO
        for ruutu in range(2400):
            vaihe = ruutu % 160
            napit = ("oikea", "b") if vaihe < 34 else ("vasen",) if vaihe < 38 else ("x",) if ruutu % 12 < 4 else ()
            if peli.lue("SamusXPosition") > 0x3D0:
                napit = ("vasen", "b", "a") if ruutu % 60 < 40 else ("vasen", "b")
            peli.kirjoita("Enemy_health", 7000)
            elossa(peli, 1, *napit)
            nyt = tila(peli)
            alkoi = nyt in (VAROITTAA, RYNT_VARO) and nyt != edellinen
            hyokkayksia += alkoi
            if nyt == VAROITTAA and alkoi:
                self.assertGreaterEqual(self.kuvassa(), 16)
            tauko = 0 if alkoi else tauko + 1
            self.assertLess(tauko, 360, "luuranko ei hyökkää")
            edellinen = nyt
        self.assertGreater(hyokkayksia, 5)

    def test_vahissa_voimissa_kaksi_iskua(self):
        for kunto, odotettu in ((6000, 1), (1500, 2)):
            peli = self.peli
            siirra(peli, 0x2B0, LATTIA)
            peli.kirjoita("Enemy_XPosition", 0x250)
            peli.kirjoita("Enemy_health", kunto)
            peli.kirjoita("V2_CR_Toinen", 0)
            tilaan(peli, VAROITTAA, "YlaVaro", 5)
            iskuja, edellinen = 0, 0
            for _ in range(110):
                kestaa(peli)
                peli.aja(1)
                iskuja += tila(peli) == ISKEE and edellinen != ISKEE
                edellinen = tila(peli)
                if tila(peli) in (SEISOO, PERUUTTAA):
                    break
            self.assertEqual(iskuja, odotettu)

    def test_hajoaminen_pudottaa_tarvikkeita(self):
        peli = self.peli
        elossa(peli, 60)
        maara = 0
        vajaaksi(peli)
        osu(peli, OHJUS, 9999)
        self.assertEqual(tila(peli), HAJOAA)
        peli.aja_kunnes(lambda: tila(peli) == MAKAA, 400)
        for _ in range(5):
            peli.aja(1)
            maara = max(maara, len(pudotukset(peli)))
        self.assertGreater(maara, 0)
        self.assertEqual(peli.lue("BR_Pomo"), CROCOMIRE)
        self.assertGreater(peli.lue("V2_Pimea"), 0, "pimeää ja hiljaista, ennen kuin pää herää")


@cache
def haljenneet(vaihe):
    """{laatta: tavut} niistä luurangon laatoista, joissa on vaiheessa halkeamia tai aukkoja."""
    rom, symbolit = ALKUP_ROM.read_bytes(), alkuperaiset_symbolit()
    alku = (symbolit["Tiles_Crocomire"] >> 16 & 0x7F) * 0x8000 + (symbolit["Tiles_Crocomire"] & 0x7FFF)
    tulos = {}
    for laatta, maski in piirros.maskit(rom, symbolit, vaihe).items():
        kohta = alku + piirros.laatan_paikat(laatta)[0]
        vari = [{1: 15, 2: 11, 3: 0}.get(m, v) if v else 0 for m, v in zip(maski, pikselit(rom[kohta:kohta + 32]))]
        tulos[laatta] = vari
    return tulos


def pikselit(laatta):
    return [sum((laatta[tavu] >> 7 - x & 1) << taso for taso, tavu in enumerate((2 * y, 2 * y + 1, 16 + 2 * y, 17 + 2 * y)))
            for y in range(8) for x in range(8)]


class Halkeamat(unittest.TestCase):
    def setUp(self):
        self.peli = alku(luuranko)

    def nayttaa(self, vaihe, laatat=None):
        """Näytönohjaimen laatat ovat täsmälleen vaiheen mukaiset."""
        vram = self.peli.vram()
        for laatta, vari in haljenneet(vaihe).items():
            if laatat is None or laatta in laatat:
                self.assertEqual(pikselit(vram[0xC000 + 32 * laatta:][:32]), vari, f"vaihe {vaihe}, laatta {laatta:x}")

    def nayttaa_paan(self, vaihe):
        """Sama päästä: pystyssä ja 90 astetta käännettynä."""
        kierto = piirros.kaannetyt(ALKUP_ROM.read_bytes(), alkuperaiset_symbolit())
        self.nayttaa(vaihe, kierto)
        vram = self.peli.vram()
        for laatta, vari in haljenneet(vaihe).items():
            if laatta in kierto:
                kaannetty = [vari[8 * (7 - x) + y] for y in range(8) for x in range(8)]
                self.assertEqual(pikselit(vram[0xC000 + 32 * kierto[laatta]:][:32]), kaannetty, f"vaihe {vaihe}, laatta {laatta:x}")

    def lentoon(self):
        osu(self.peli, OHJUS, vahinko=9999)
        self.peli.aja_kunnes(lambda: kestaa(self.peli) and tila(self.peli) == LENTAA, 900)
        elossa(self.peli, 60)

    def test_ulkonako_seuraa_kuntoa(self):
        peli = self.peli
        elossa(peli, 20)
        self.assertEqual(peli.lue("V2_CR_LuuVaihe"), 0, "täydellä kunnolla luuranko on ehjä")
        for vaihe, raja in ((1, 6000), (2, 4000), (3, 2000)):
            peli.kirjoita("Enemy_health", raja + 1)
            elossa(peli, 5)
            self.assertEqual((peli.lue("V2_CR_LuuVaihe"), peli.lue("V2_CR_SiruAika")), (vaihe - 1, 0))
            peli.kirjoita("Enemy_health", raja)
            elossa(peli, 5)
            self.assertGreater(peli.lue("V2_CR_SiruAika"), 0, "luusta lentää siruja")
            self.assertGreater(sum(spriteja(peli, 0x2FCC + n) for n in range(4)), 2, "sirut näkyvät")
            elossa(peli, 60)
            self.nayttaa(vaihe)

    def test_yksi_osuma_voi_ohittaa_vaiheita(self):
        peli = self.peli
        peli.kirjoita("Enemy_health", 1500)
        siruja, ennen = 0, 0
        for _ in range(120):
            elossa(peli, 1)
            nyt = peli.lue("V2_CR_SiruAika")
            siruja, ennen = siruja + (nyt > ennen), nyt
        self.assertEqual(siruja, 1, "sirut lentävät kerran")
        self.nayttaa(3)

    def test_halkeamat_eivat_hidasta_pelia(self):
        peli = self.peli
        elossa(peli, 120)
        peli.kirjoita("Enemy_health", 100)
        for ruutu in range(80):
            ennen = peli.lue("NMI_FrameCounter")
            elossa(peli, 1)
            self.assertNotEqual(peli.lue("NMI_FrameCounter"), ennen, f"viiveruutu {ruutu}")

    def test_halkeamat_pysyvat_tauon_yli(self):
        peli = self.peli
        peli.kirjoita("Enemy_health", 1500)
        elossa(peli, 100)
        peli.paina("start")
        peli.aja_kunnes(lambda: peli.lue("GameState") == 0x0F, 200)
        peli.aja(60)
        peli.aja(14, "start")
        peli.aja_kunnes(lambda: peli.lue("GameState") == 8, 600)
        self.nayttaa(3)

    def test_paa_nousee_haljenneena_ja_halkeilee_lisaa(self):
        peli = self.peli
        elossa(peli, 120)
        self.lentoon()                          # täydestä kunnosta yhdellä osumalla
        self.nayttaa_paan(3)
        for vaihe, raja in ((4, 3333), (5, 1666)):
            peli.kirjoita("Enemy_health", raja)
            elossa(peli, 60)
            self.nayttaa_paan(vaihe)


class Paa(unittest.TestCase):
    def setUp(self):
        self.peli = alku(paa)

    def tahtaykseen(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        peli.kirjoita("V2_CR_Vuoro", 0)
        peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == TAHTAA, 900)
        kuvassa = peli.lue("Enemy_XPosition") - peli.lue("Layer1XPosition")
        self.assertTrue(0x20 <= kuvassa <= 0xE0, "pää on kuvassa, kun se tähtää")

    def laukaukseen(self):
        peli = self.peli
        alussa = peli.ruutu
        peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == AMPUU, 200)
        self.assertGreaterEqual(peli.ruutu - alussa, 40, "ennakkomerkki")

    def paan_spriteja(self):
        """Spritet, jotka ovat pään paikalla."""
        peli = self.peli
        oam = peli.lue_tavut("OAMLow", 512)
        x, y = peli.lue("Enemy_XPosition") - peli.lue("Layer1XPosition"), peli.lue("Enemy_YPosition") - peli.lue("Layer1YPosition")
        return sum(abs(oam[n] + 4 - x) < 32 and abs(oam[n + 1] + 4 - y) < 32 and oam[n + 3] & 1 and oam[n + 2] >= 0x60
                   for n in range(0, 512, 4))

    def test_paa_nakyy_ja_pyorii_lentaessaan(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        asennot, paikat = set(), set()
        for _ in range(60):
            elossa(peli, 1)
            asennot.add(peli.lue("V2_CR_Asento") & 3)
            paikat.add((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")))
            kuvassa = peli.lue("Enemy_XPosition") - peli.lue("Layer1XPosition")
            if 0x20 <= kuvassa <= 0xE0:
                self.assertGreater(self.paan_spriteja(), 8)
        self.assertEqual(asennot, {0, 1, 2, 3})
        self.assertGreater(len(paikat), 20)

    def test_paa_tahtays_ja_laser_nakyvat_kun_varatankki_tayttyy(self):
        """Aika seisoo täytön ajan: kaikki näkyy eikä liiku."""
        peli = self.peli
        self.tahtaykseen()
        peli.aja_kunnes(lambda: kestaa(peli) and 10 < peli.lue("V2_CR_Ajastin") < TAHTAYS_LUKKO, 200)
        tahtaa = peli.tallenna()
        for hetki, laatta, vahintaan in (("tähtäys", TAHTAYSPISTE, 3), ("laser", LASERPALA, 3)):
            with self.subTest(hetki=hetki):
                peli.lataa(tahtaa)
                if hetki == "laser":
                    self.laukaukseen_nyt()
                varatankki_tayttyy(peli)
                paikka = peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition"), peli.lue("V2_CR_LaserX")
                for _ in range(40):
                    peli.aja(1)
                    self.assertEqual(peli.lue("GameState"), 0x1B)
                    self.assertGreater(self.paan_spriteja(), 8)
                    self.assertGreaterEqual(spriteja(peli, laatta), vahintaan)
                self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition"), peli.lue("V2_CR_LaserX")), paikka)

    def laukaukseen_nyt(self):
        peli = self.peli
        peli.aja_kunnes(lambda: kestaa(peli) and peli.lue("V2_CR_LaserPituus") >= 6, 60)

    def test_laukauksesta_kuuluu_lataus_ja_laser(self):
        self.tahtaykseen()
        self.assertLessEqual({LATAUS, LASER}, aanet_kunnes(self.peli, lambda: tila(self.peli) == AMPUU, 200))

    def test_syoksy_huutaa_osuu_paikallaan_seisovaan_ja_tarahtaa(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        peli.kirjoita("V2_CR_Vuoro", 2)
        self.assertIn(HUUTO, aanet_kunnes(peli, lambda: tila(peli) == SYOKSY_VARO))
        aanet_kunnes(peli, lambda: tila(peli) == SYOKSYY, 100)
        alussa = peli.tallenna()
        self.assertIn(KUOLO, aanet_kunnes(peli, lambda: tila(peli) == LENTAA, 100))
        peli.lataa(alussa)
        self.assertGreater(vahinko(peli, 60), 0)

    def test_paa_lentaa_samuksen_molemmille_puolille(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        elossa(peli, 30)
        alussa, puolet = peli.tallenna(), set()
        for siemen in range(1, 20):
            peli.lataa(alussa)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            peli.kirjoita("V2_CR_Tila", AMPUU)
            peli.kirjoita("V2_CR_Ajastin", 1)
            peli.kirjoita("V2_CR_LaserPituus", 0)
            peli.kirjoita("V2_CR_Toinen", 1)
            aanet_kunnes(peli, lambda: tila(peli) == LENTAA, 10)
            puolet.add(peli.lue("V2_CR_KohdeX") > peli.lue("SamusXPosition"))
        self.assertEqual(puolet, {False, True})

    def test_kuoleva_paa_rajahtelee(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        osu(peli, OHJUS, 9999)
        self.assertEqual(tila(peli), KUOLEE)
        rajahdyksia, kuultu = set(), set()
        for _ in range(40):
            kuultu |= kuuntele(peli, 2, 1, lambda: elossa(peli, 1))
            rajahdyksia |= {ammus(peli, n, "XPositions") for n in ammukset(peli, "EnemyProjectile_MiscDust")}
        self.assertIn(KUOLO, kuultu)
        self.assertGreater(len(rajahdyksia), 1, "räjähdykset ovat eri kohdissa")

    def test_laser_osuu_paikallaan_seisovaan(self):
        self.tahtaykseen()
        self.laukaukseen()
        self.assertGreater(vahinko(self.peli, 60), 0)

    def test_laserin_vaistaa_hyppaamalla_tai_juoksemalla_paan_alta(self):
        peli = self.peli
        for hyppy in (False, True, False, True):
            self.tahtaykseen()
            suunta = "a" if hyppy else "vasen" if peli.lue("Enemy_XPosition") < peli.lue("SamusXPosition") else "oikea"
            peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == TAHTAA and peli.lue("V2_CR_Ajastin") <= TAHTAYS_LUKKO, 200)
            peli.kirjoita("Energy", 1000)
            peli.kirjoita("SamusInvincibilityTimer", 0)
            for _ in range(200):
                peli.aja(1, suunta)
                if tila(peli) == LENTAA:
                    break
            self.assertGreaterEqual(peli.lue("Energy"), 1000, suunta)      # tarvikkeet voivat lisätä energiaa

    def test_syoksy_varoittaa_ja_paattyy(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        peli.kirjoita("V2_CR_Vuoro", 2)
        peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == SYOKSY_VARO, 900)
        alussa = peli.ruutu
        peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == SYOKSYY, 100)
        self.assertGreaterEqual(peli.ruutu - alussa, 35)
        peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == LENTAA, 100)

    def test_syoksyn_vaistaa_juoksemalla_poispain(self):
        peli = self.peli
        for _ in range(4):
            siirra(peli, 0x300, LATTIA)
            peli.kirjoita("V2_CR_Vuoro", 2)
            peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == SYOKSY_VARO and peli.lue("V2_CR_Ajastin") <= 16, 1200)
            suunta = "oikea" if peli.lue("Enemy_XPosition") < peli.lue("SamusXPosition") else "vasen"
            peli.kirjoita("Energy", 1000)
            peli.kirjoita("SamusInvincibilityTimer", 0)
            while tila(peli) != LENTAA:
                peli.aja(1, suunta, "b")
            self.assertGreaterEqual(peli.lue("Energy"), 1000, suunta)

    def test_tahtaysviiva_vilkkuu_ennen_laukausta(self):
        self.tahtaykseen()
        viivoja = []
        for _ in range(24):
            elossa(self.peli, 1)
            viivoja.append(spriteja(self.peli, TAHTAYSPISTE))
        self.assertEqual(min(viivoja), 0)
        self.assertGreaterEqual(max(viivoja), 3)

    def test_kuollut_paa_ei_satuta(self):
        peli = self.peli
        siirra(peli, 0x300, LATTIA)
        osu(peli, OHJUS, 9999)
        self.assertEqual(tila(peli), KUOLEE)
        peli.kirjoita("Energy", 1400)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        for _ in range(60):
            peli.kirjoita("SamusXPosition", peli.lue("Enemy_XPosition"))
            peli.kirjoita("SamusYPosition", peli.lue("Enemy_YPosition"))
            peli.aja(1)
            self.assertGreaterEqual(peli.lue("Energy"), 1400)

    def test_laser_sammuu_paan_kuollessa(self):
        peli = self.peli
        self.tahtaykseen()
        self.laukaukseen()
        peli.aja_kunnes(lambda: peli.lue("V2_CR_LaserPituus"), 20)
        osu(peli, OHJUS, 9999)
        self.assertEqual((tila(peli), peli.lue("V2_CR_LaserPituus")), (KUOLEE, 0))

    def test_voitto_kirjataan_paan_kuolemasta_ja_ovi_aukeaa(self):
        peli = self.peli
        for n in range(18):
            peli.kirjoita(peli.osoite("EnemyProjectile_ID") + 2 * n, 0)
        elossa(peli, 5)
        vajaaksi(peli)
        self.assertEqual(peli.lue("BR_Pomo"), CROCOMIRE)
        osu(peli, OHJUS, 9999)
        self.assertEqual(tila(peli), KUOLEE)
        self.assertEqual(peli.lue("V2_Vaihe"), 3)
        for _ in range(200):
            peli.aja(1)
            self.assertFalse(pudotukset(peli), "kuollut pomo ei pudota mitään")
        self.assertEqual(peli.lue("BR_Pomo"), CROCOMIRE + 1)
        self.assertEqual(vahinko(peli, 60), 0)
        siirra(peli, 0x40, 0x80)
        self.assertTrue(kulje(peli, "vasen", 1500, hyppien=True))


if __name__ == "__main__":
    unittest.main()
