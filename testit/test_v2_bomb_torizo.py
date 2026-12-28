"""Vaikeutettu Bomb Torizo: valikon kytkin, kattoliike, raivo ja se, ettei mikään muutu, kun kytkin on pois päältä."""
import unittest

from ajuri import Peli
from kierros import kaada, kierros_valikosta, kulje, odota_ohjaus, siirra
from v2apu import ammukset, ammus, kuuntele, osoite, taustan_kirkkaus

OSUMA = 48                              # pommin ja pallon vahinko: 8 x kerroin 6
LATTIALLA = 0xA0                        # pomon Y
KATOSSA = 0x60
HUUTO, RYSAYS = 0x27, 0x24              # ääniefektien kirjasto 2
NOUSU, KIIPEILY, IRTOAA, PUTOAA, MAASSA, JUOKSUN_VAROITUS, JUOKSU, SEINA = range(1, 9)     # V2_BT_Tila


def taisteluun(peli, vaikea):
    kierros_valikosta(peli)
    peli.kirjoita("BR_Vaikea", vaikea)
    assert kulje(peli, "oikea")
    odota_taistelua(peli)


def vaikea_taistelu(peli):
    taisteluun(peli, 1)


def tavallinen_taistelu(peli):
    taisteluun(peli, 0)


def odota_taistelua(peli):
    peli.aja_kunnes(lambda: peli.lue("Torizo_function") == osoite(peli, "Function_Torizo_NormalMovement"))


def aloita(alku):
    peli = Peli()
    peli.alkuun(alku)
    return peli


def kaskylista(peli, nimi):
    """Pomo siirtyy annettuun käskylistaan ja jatkaa sen jälkeen kävelyä vasemmalle."""
    peli.kirjoita("Torizo_linkInstruction", osoite(peli, "InstList_Torizo_FacingLeft_Walking_RightLegMoving"))
    peli.kirjoita("Enemy_instList", osoite(peli, nimi))
    peli.kirjoita("Enemy_instTimer", 1)


def suojaa(peli):
    peli.kirjoita("Energy", 99)
    peli.kirjoita("SamusInvincibilityTimer", 0x60)


def katossa(peli):
    """Kattoliike on käynnissä: varoituksesta siihen, että pomo taas kävelee."""
    return peli.lue("Torizo_function") == osoite(peli, "V2_BT_Katossa")


def odota_tilaa(peli, tila, enintaan=400):
    peli.aja_kunnes(lambda: (suojaa(peli), katossa(peli) and peli.lue("V2_BT_Tila") == tila)[1], enintaan)


def kattoon(peli, tila=KIIPEILY, samus=0x40):
    """Pomo lähtee kattoon seuraavalla askeleella. Palaa, kun annettu vaihe alkaa."""
    siirra(peli, samus, 0xB8)
    peli.kirjoita("Enemy_XPosition", 0xB0)
    kaskylista(peli, "InstList_Torizo_FacingLeft_Walking_RightLegMoving")
    peli.kirjoita("V2_BT_Odotus", 2000)
    odota_tilaa(peli, tila)


def raivoon(peli):
    peli.kirjoita("Enemy_health", 999)
    peli.aja_kunnes(lambda: (suojaa(peli), peli.lue("V2_Vaihe") == 2)[1], 900)
    odota_tilaa(peli, SEINA, 1200)      # raivon alun kattoliike loppuun
    peli.aja_kunnes(lambda: (suojaa(peli), not katossa(peli))[1], 80)


class Kytkin(unittest.TestCase):
    def valitse(self, *napit):
        peli = Peli()
        peli.asetusvalikkoon()
        peli.aja(8)
        for nappi in napit:
            peli.paina(nappi)
        peli.paina("a")
        peli.aja_pelitilaan(8)
        return peli.lue("BR_Tila"), peli.lue("BR_Vaikea")

    def test_oletus_on_tavallinen(self):
        self.assertEqual(self.valitse("alas"), (1, 0))

    def test_oikea_valitsee_vaikeat_pomot(self):
        self.assertEqual(self.valitse("alas", "oikea"), (1, 1))

    def test_kaksi_vaihtoa_palauttaa_tavallisen(self):
        self.assertEqual(self.valitse("alas", "oikea", "vasen"), (1, 0))

    def test_valinta_palaa_tavalliseen_kun_valikko_avataan_uudestaan(self):
        peli = Peli()
        peli.asetusvalikkoon()
        peli.aja(8)
        peli.paina("alas")
        peli.paina("oikea")
        self.assertEqual(peli.lue("V2_Valinta"), 1)
        peli.paina("b")
        peli.aja_pelitilaan(4)
        peli.aja(60)
        peli.asetusvalikkoon()
        self.assertEqual(peli.lue("V2_Valinta"), 0)

    def test_kytkin_ei_toimi_muilla_riveilla(self):
        self.assertEqual(self.valitse("oikea", "alas"), (1, 0))

    def test_tavallinen_peli_ei_ole_vaikea(self):
        peli = Peli()
        peli.asetusvalikkoon()
        peli.aja(8)
        for nappi in ("alas", "oikea", "ylos"):
            peli.paina(nappi)
        peli.kirjoita("SRAMMirror_LoadingGameState", 5)
        peli.aja_pelitilaan(8, hakkaa=("start",))
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("BR_Vaikea")), (0, 0))


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = aloita(tavallinen_taistelu)
        self.assertEqual(peli.lue("Enemy_health"), 800)
        for ruutu in range(1500):
            peli.kirjoita("Energy", 99)
            peli.kirjoita("Missiles", 10 if ruutu < 700 else 3)
            lahella = sum(ammus(peli, n, "ID") != 0 and ammus(peli, n, "Properties") & 0xFFF == 8 and
                          abs(ammus(peli, n, "XPositions") - peli.lue("SamusXPosition")) < 40 and
                          abs(ammus(peli, n, "YPositions") - peli.lue("SamusYPosition")) < 48 for n in range(18))
            peli.aja(1, *(("oikea",) if ruutu % 200 < 60 else ("vasen",) if ruutu % 200 > 150 else ()))
            vahinko = 99 - peli.lue("Energy")                       # peli vähentää jokaisen samalla ruudulla osuvan pallon
            muut = {vahinko - 8 * n for n in range(lahella + 1)}
            self.assertTrue({0, 8, 10, 18} & muut, f"{vahinko}: kosketus vie 8, aalto 10 ja pallo 8, palloja lähellä {lahella}")
            self.assertFalse(katossa(peli))
            for nimi in ("V2_Ammus_Pommi", "V2_Ammus_Poly"):
                self.assertFalse(ammukset(peli, nimi))
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x10), bytes(0x10))


class Katto(unittest.TestCase):
    def setUp(self):
        self.peli = aloita(vaikea_taistelu)

    def aja(self, ruutuja, *napit):
        for _ in range(ruutuja):
            suojaa(self.peli)
            self.peli.aja(1, *napit)

    def test_pomo_nousee_kattoon_itse_ja_varoittaa_ensin(self):
        peli = self.peli
        siirra(peli, 0x40, 0xB8)
        odota_tilaa(peli, 0, 1500)
        varoitus = peli.ruutu
        self.aja(20)
        self.assertEqual(peli.lue("Enemy_YPosition"), LATTIALLA)
        polyt = ammukset(peli, "V2_Ammus_Poly")
        self.assertTrue(polyt)
        for n in polyt:
            self.assertLessEqual(abs(ammus(peli, n, "XPositions") - peli.lue("Enemy_XPosition")), 16)
        odota_tilaa(peli, NOUSU)
        self.assertGreaterEqual(peli.ruutu - varoitus, 40)
        odota_tilaa(peli, KIIPEILY, 30)
        self.assertEqual(peli.lue("Enemy_YPosition"), KATOSSA)

    def test_kiipeaa_seinalta_seinalle_ja_laskeutuu_itse(self):
        peli = self.peli
        kattoon(peli)
        paikat = []
        while peli.lue("V2_BT_Tila") == KIIPEILY:
            paikat.append(peli.lue("Enemy_XPosition"))
            self.assertEqual(peli.lue("Enemy_YPosition"), KATOSSA)
            self.aja(1)
            self.assertLess(len(paikat), 400)
        self.assertLess(min(paikat), 0x40)
        self.assertGreater(max(paikat[paikat.index(min(paikat)):]), 0x90)
        self.assertEqual(peli.lue("V2_BT_Tila"), IRTOAA)
        paikka = peli.lue("Enemy_XPosition")
        self.aja(30)                    # pomo on paikallaan, ja pöly näyttää pudotuskohdan
        self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")), (paikka, KATOSSA))
        self.assertTrue(ammukset(peli, "V2_Ammus_Poly"))
        peli.aja_kunnes(lambda: (suojaa(peli), not katossa(peli))[1], 120)
        self.assertEqual(peli.lue("Enemy_YPosition"), LATTIALLA)

    def test_pomo_piirtyy_katossa_ylosalaisin(self):
        peli = self.peli

        def pomo():
            """Pomon spritet: pystysuunnassa käännetyt ja muut. Laatat $100-$1FF, paletit 1 ja 2."""
            oam = peli.lue_tavut("OAMLow", 512)
            kaannetyt = [0, 0]
            for n in range(0, 512, 4):
                arvo = int.from_bytes(oam[n + 2:n + 4], "little")
                if oam[n + 1] < 0xE0 and arvo & 0x100 and arvo >> 9 & 7 in (1, 2):
                    kaannetyt[arvo >> 15] += 1
            return kaannetyt

        siirra(peli, 0x40, 0xB8)
        self.aja(2)
        tavallisia, kaannettyja = pomo()
        self.assertGreater(tavallisia, 20)
        kattoon(peli)
        self.aja(10)
        katossa_tavallisia, katossa_kaannettyja = pomo()
        self.assertGreater(katossa_kaannettyja, 20)
        self.assertGreater(katossa_kaannettyja, 3 * katossa_tavallisia)
        self.assertGreater(tavallisia, 3 * kaannettyja)

    def test_pommi_nakyy_putoaa_ja_rajahtaa(self):
        peli = self.peli
        kattoon(peli, samus=0xD8)
        peli.aja_kunnes(lambda: (suojaa(peli), ammukset(peli, "V2_Ammus_Pommi"))[1], 80)
        numero = ammukset(peli, "V2_Ammus_Pommi")[0]
        korkeus = ammus(peli, numero, "YPositions")
        self.aja(20)
        self.assertLessEqual(abs(ammus(peli, numero, "YPositions") - korkeus), 1)
        lista = osoite(peli, "InstList_EnemyProjectile_TorizoChozoOrbs_BreakOnFloor")
        peli.aja_kunnes(lambda: (suojaa(peli), lista <= ammus(peli, numero, "InstListPointers") < lista + 0x27)[1], 80)
        self.assertGreater(ammus(peli, numero, "YPositions"), 0xC0)
        peli.aja_kunnes(lambda: (suojaa(peli), numero not in ammukset(peli, "V2_Ammus_Pommi"))[1], 60)

    def test_pommi_vahingoittaa_samusta(self):
        peli = self.peli
        kattoon(peli)
        peli.aja_kunnes(lambda: (suojaa(peli), ammukset(peli, "V2_Ammus_Pommi"))[1], 80)
        numero = ammukset(peli, "V2_Ammus_Pommi")[0]
        siirra(peli, ammus(peli, numero, "XPositions"), 0xB8)
        peli.kirjoita("Energy", 99)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        for _ in range(90):
            peli.kirjoita(peli.osoite("SamusXPosition"), ammus(peli, numero, "XPositions") or 0x80)
            peli.aja(1)
            if peli.lue("Energy") < 99:
                break
        self.assertEqual(peli.lue("Energy"), 99 - OSUMA)

    def ammu_alas(self, ohjuksilla):
        """Samus seisoo pomon alla ja ampuu ylöspäin. Palauttaa osumat, joilla pomo putosi."""
        peli = self.peli
        kattoon(peli)
        if ohjuksilla:
            peli.paina("select", pohjassa=3, jalkeen=3)
        kunto = alussa = peli.lue("Enemy_health")
        osumia = 0
        for ruutu in range(290):
            if peli.lue("V2_BT_Tila") != KIIPEILY:
                break
            peli.kirjoita("SamusXPosition", peli.lue("Enemy_XPosition"))
            self.aja(1, "ylos", *(("x",) if ruutu % 8 < 2 else ()))
            osumia += peli.lue("Enemy_health") < kunto
            kunto = peli.lue("Enemy_health")
        return osumia, alussa - kunto

    def test_nelja_ohjusta_pudottaa_pomon_tainnoksiin(self):
        peli = self.peli
        self.assertEqual(self.ammu_alas(True), (4, 400))
        self.assertEqual(peli.lue("V2_BT_Tila"), PUTOAA)
        odota_tilaa(peli, MAASSA, 60)
        paikka = peli.lue("Enemy_XPosition")
        self.aja(80)
        self.assertTrue(katossa(peli))
        self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")), (paikka, LATTIALLA))
        peli.aja_kunnes(lambda: (suojaa(peli), not katossa(peli))[1], 30)

    def test_tavallinen_sade_yltaa_kattoon(self):
        osumia, vahinko = self.ammu_alas(False)
        self.assertGreaterEqual(osumia, 5)
        self.assertEqual(vahinko, osumia * 20)

    def test_pomo_voi_kuolla_katossa(self):
        peli = self.peli
        kattoon(peli)
        self.aja(10)
        peli.kirjoita("Enemy_health", 100)
        peli.kirjoita("V2_BT_Kunto", 100)
        self.ammu_alas_jatka()
        self.assertEqual(peli.lue("Enemy_health"), 0)
        peli.aja_kunnes(lambda: (suojaa(peli), peli.lue("BR_Pomo") == 1)[1], 900)
        self.assertEqual(peli.lue("V2_Vaihe"), 3)
        peli.aja(600)
        self.assertTrue(kulje(peli, "vasen", 1500, hyppien=True))

    def ammu_alas_jatka(self):
        peli = self.peli
        peli.paina("select", pohjassa=3, jalkeen=3)
        for ruutu in range(200):
            if not peli.lue("Enemy_health"):
                return
            peli.kirjoita("SamusXPosition", peli.lue("Enemy_XPosition"))
            self.aja(1, "ylos", *(("x",) if ruutu % 8 < 2 else ()))


class Varoitukset(unittest.TestCase):
    """Mitä pelaaja näkee ja kuulee: pimeys, huudot, tärähdykset ja se, minne pomo katsoo."""

    def ruutu(self):
        suojaa(self.peli)
        self.peli.aja(1)

    def aanet_kunnes(self, ehto, enintaan=400):
        """Äänet siihen ruutuun asti, jolla ehto täyttyy."""
        kuultu = set()
        for _ in range(enintaan):
            kuultu |= kuuntele(self.peli, 2, 1, self.ruutu)
            if ehto():
                return kuultu
        self.fail("ehto ei täyttynyt: " + self.peli.tilanne())

    def tilassa(self, tila):
        return lambda: katossa(self.peli) and self.peli.lue("V2_BT_Tila") == tila

    def katsoo_samusta(self):
        oikealle = bool(self.peli.lue("Torizo_graphicalProperties") & 0x8000)
        self.assertEqual(oikealle, self.peli.lue("SamusXPosition") > self.peli.lue("Enemy_XPosition"))

    def test_huone_pimenee_kun_pomo_heraa_ja_valo_palaa_huudon_kanssa(self):
        self.peli = peli = Peli()
        kierros_valikosta(peli)
        peli.kirjoita("BR_Vaikea", 1)
        self.assertTrue(kulje(peli, "oikea"))
        kirkkaudet = []
        def alkoi():
            kirkkaudet.append(taustan_kirkkaus(peli))
            return peli.lue("V2_Vaihe") == 1
        self.assertIn(HUUTO, self.aanet_kunnes(alkoi, 1500))
        self.assertGreater(max(kirkkaudet), 0)
        self.assertEqual(set(kirkkaudet[-30:-1]), {0}, "huone on musta, kunnes taistelu alkaa")
        for _ in range(4):
            self.ruutu()
        self.assertGreater(taustan_kirkkaus(peli), 0)

    def test_kattoliike_alkaa_huudolla_ja_tarahtaa_kattoon(self):
        for samus, pomo in ((0x40, 0xB0), (0xC0, 0x50)):
            with self.subTest(samus=samus):
                self.peli = peli = aloita(vaikea_taistelu)
                siirra(peli, samus, 0xB8)
                peli.kirjoita("Enemy_XPosition", pomo)
                kaskylista(peli, "InstList_Torizo_FacingLeft_Walking_RightLegMoving")
                peli.kirjoita("V2_BT_Odotus", 2000)
                self.assertIn(HUUTO, self.aanet_kunnes(self.tilassa(0)))
                self.assertIn(RYSAYS, self.aanet_kunnes(self.tilassa(KIIPEILY)))
                self.assertGreater(peli.lue("EarthquakeTimer"), 0)
                self.katsoo_samusta()

    def test_kiipeilyn_kuva_kaantyy_seinalla(self):
        self.peli = peli = aloita(vaikea_taistelu)
        kattoon(peli)
        kuvat, koko = osoite(peli, "V2_BT_KattoKuvat"), osoite(peli, "V2_BT_KattoKuvatLoppu") - osoite(peli, "V2_BT_KattoKuvat")
        suunnat = set()
        self.ruutu()
        while peli.lue("V2_BT_Tila") == KIIPEILY:
            oikealle = peli.lue("Torizo_graphicalProperties") >> 15
            self.ruutu()
            if peli.lue("Torizo_graphicalProperties") >> 15 == oikealle and peli.lue("V2_BT_Tila") == KIIPEILY:
                kohta = peli.lue("Enemy_spritemap") - kuvat
                self.assertIn(kohta, range(koko))
                self.assertEqual(kohta >= koko // 2, bool(oikealle))
                suunnat.add(oikealle)
        self.assertEqual(suunnat, {0, 1})

    def test_putoaminen_ja_seina_tarahtavat_ja_juoksu_alkaa_huudolla(self):
        self.peli = peli = aloita(vaikea_taistelu)
        raivoon(peli)
        kattoon(peli, IRTOAA, 0x80)
        self.aanet_kunnes(self.tilassa(PUTOAA))
        siirra(peli, 0x40 if peli.lue("Torizo_graphicalProperties") & 0x8000 else 0xC0, 0xB8)       # selän taakse
        peli.kirjoita("EarthquakeTimer", 0)
        self.assertLessEqual({RYSAYS, HUUTO}, self.aanet_kunnes(self.tilassa(JUOKSUN_VAROITUS)))
        self.assertGreater(peli.lue("EarthquakeTimer"), 0)
        self.katsoo_samusta()
        self.aanet_kunnes(self.tilassa(JUOKSU))
        self.assertIn(RYSAYS, self.aanet_kunnes(self.tilassa(SEINA)))
        siirra(peli, 0x80, 0xB8)
        self.aanet_kunnes(lambda: not katossa(peli))
        self.katsoo_samusta()

    def test_raivo_alkaa_huudolla(self):
        self.peli = peli = aloita(vaikea_taistelu)
        peli.kirjoita("Enemy_health", 999)
        peli.kirjoita("V2_BT_Odotus", 0)
        self.assertIn(HUUTO, self.aanet_kunnes(lambda: peli.lue("V2_Vaihe") == 2, 290))

    def test_paa_irtoaa_vasta_kun_kunto_on_vahissa(self):
        self.peli = peli = aloita(vaikea_taistelu)
        raivoon(peli)
        for kunto, irti in ((310, 0), (290, 0x4000)):
            peli.kirjoita("Enemy_health", kunto)
            for _ in range(60):
                peli.kirjoita("V2_BT_Odotus", 0)
                self.ruutu()
            self.assertEqual(peli.lue("Torizo_behavioralProperties") & 0x4000, irti)

    def test_osuma_valayttaa_pomoa_eika_pysayta_pimeytta(self):
        self.peli = peli = aloita(vaikea_taistelu)
        peli.kirjoita("Enemy_health", 999)
        peli.aja_kunnes(lambda: (suojaa(peli), peli.lue("V2_Vaihe") == 2)[1], 900)
        pimea, valahti = peli.lue("V2_Pimea"), False
        for _ in range(20):
            peli.kirjoita("Enemy_AI", 2)
            peli.kirjoita("Enemy_flashTimer", 7)
            self.ruutu()
            valahti |= bytes.fromhex("ff7f") * 12 in peli.lue_tavut(peli.osoite("Palettes") + 0x100, 0x100)
        self.assertTrue(valahti)
        self.assertLess(peli.lue("V2_Pimea"), pimea - 10)

    def test_musiikki_vaikenee_kuolemaan(self):
        self.peli = peli = aloita(vaikea_taistelu)
        self.aanet_kunnes(lambda: peli.lue("MusicTrackIndex") == 5)
        peli.kirjoita("Enemy_health", 0)
        peli.kirjoita("Enemy_AI", 2)
        peli.kirjoita("Enemy_flashTimer", 7)
        self.aanet_kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 60)


class Raivo(unittest.TestCase):
    def setUp(self):
        self.peli = aloita(vaikea_taistelu)

    def test_raivo_alkaa_kun_vatsa_hajoaa(self):
        peli = self.peli
        kirkkaana = taustan_kirkkaus(peli)
        peli.kirjoita("Enemy_health", 999)
        peli.aja_kunnes(lambda: (suojaa(peli), peli.lue("V2_Vaihe") == 2)[1], 900)
        self.assertEqual(taustan_kirkkaus(peli), 0)
        peli.aja_kunnes(lambda: (suojaa(peli), peli.lue("V2_Pimea") == 0)[1], 400)
        peli.aja(2)
        self.assertLess(taustan_kirkkaus(peli), kirkkaana)

    def test_raivo_alkaa_katosta(self):
        peli = self.peli
        siirra(peli, 0x40, 0xB8)
        peli.kirjoita("Enemy_health", 999)
        peli.aja_kunnes(lambda: (suojaa(peli), peli.lue("V2_Vaihe") == 2)[1], 900)
        odota_tilaa(peli, KIIPEILY, 200)

    def test_kattoliike_tulee_ennen_takahypyn_hyokkaysta(self):
        peli = self.peli
        peli.kirjoita("V2_BT_Odotus", 2000)
        peli.kirjoita("Enemy_XPosition", 0x99)
        siirra(peli, 0x80, 0xB8)
        kaskylista(peli, "InstList_Torizo_FacingLeft_JumpingBackward_RightFootFwd_4")
        odota_tilaa(peli, 0, 5)

    def pudotus(self, samus):
        """Raivoava pomo on pysähtynyt Samuksen päälle. Pommeja ei tule, jotta testi näkee vain pudotuksen ja juoksun."""
        peli = self.peli
        raivoon(peli)
        kattoon(peli, KIIPEILY, samus)
        peli.kirjoita("V2_BT_Pommiin", 1000)
        odota_tilaa(peli, IRTOAA)
        self.assertLessEqual(abs(peli.lue("Enemy_XPosition") - samus), 8)

    def test_pudottautuu_samuksen_paalle_ja_juoksee_pain(self):
        peli = self.peli
        self.pudotus(0x80)
        alku = peli.ruutu
        kohta = peli.lue("Enemy_XPosition")
        odota_tilaa(peli, PUTOAA)
        self.assertGreaterEqual(peli.ruutu - alku, 40)
        siirra(peli, 0xC0, 0xB8)
        odota_tilaa(peli, JUOKSUN_VAROITUS)
        self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")), (kohta, LATTIALLA))
        peli.aja(2)
        self.assertEqual(taustan_kirkkaus(peli), 0)
        alku = peli.ruutu
        odota_tilaa(peli, JUOKSU)
        self.assertGreaterEqual(peli.ruutu - alku, 40)
        peli.aja(2)
        self.assertGreater(taustan_kirkkaus(peli), 0)
        odota_tilaa(peli, SEINA)
        self.assertGreater(peli.lue("Enemy_XPosition"), 0xC8)
        peli.aja_kunnes(lambda: (suojaa(peli), not katossa(peli))[1], 80)

    def test_pudotuksen_ja_juoksun_voi_vaistaa(self):
        """Samus kävelee pois alta ja menee palloksi: pomo juoksee yli osumatta."""
        peli = self.peli
        self.pudotus(0x80)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        peli.kirjoita("Energy", 99)
        for _ in range(80):
            if peli.lue("SamusXPosition") >= 0xC0:
                break
            peli.aja(1, "oikea")
        peli.paina("alas", pohjassa=3, jalkeen=8)
        peli.paina("alas", pohjassa=3, jalkeen=8)
        peli.aja_kunnes(lambda: peli.lue("V2_BT_Tila") == SEINA, 200)
        self.assertGreater(peli.lue("Enemy_XPosition"), peli.lue("SamusXPosition"))
        self.assertEqual(peli.lue("Energy"), 99)

    def test_nurkassa_oleva_samus_ei_esta_pudotusta(self):
        peli = self.peli
        raivoon(peli)
        kattoon(peli, KIIPEILY, 0x25)
        alku = peli.ruutu
        odota_tilaa(peli, IRTOAA, 200)
        self.assertLess(peli.ruutu - alku, 200)


class Taistelu(unittest.TestCase):
    def setUp(self):
        self.peli = aloita(vaikea_taistelu)

    def test_samalla_ruudulla_sattuu_vain_kerran(self):
        peli = self.peli
        siirra(peli, 0x40, 0xB8)
        kaskylista(peli, "InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0")
        pallot = lambda: ammukset(peli, "EnemyProjectile_BombTorizoChozoOrbs")
        peli.aja_kunnes(lambda: len(pallot()) >= 3, 200)
        for numero in pallot():
            for kentta, arvo in (("XPositions", 0x40), ("YPositions", 0xB8)):
                peli.kirjoita(peli.osoite("EnemyProjectile_" + kentta) + 2 * numero, arvo)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        peli.kirjoita("Energy", 99)
        peli.aja(3)
        self.assertEqual(peli.lue("Energy"), 99 - OSUMA)

    def test_kuoleman_jalkeen_pomot_ovat_yha_vaikeita(self):
        peli = self.peli
        peli.kirjoita("Energy", 1)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Enemy_health", 999)
        def osu():
            peli.kirjoita("Enemy_XPosition", peli.lue("SamusXPosition"))
        peli.aja_kunnes(lambda: (osu(), peli.lue("GameState") >= 0x13)[1], 900)
        peli.aja_pelitilaan(8, hakkaa=("a",))
        odota_ohjaus(peli)
        self.assertEqual((peli.lue("BR_Pomo"), peli.lue("BR_Vaikea")), (0, 1))
        self.assertTrue(kulje(peli, "oikea"))
        peli.aja(5)
        self.assertEqual((peli.lue("Enemy_health"), peli.lue("V2_Vaihe")), (2400, 0))

    def test_pomon_voi_voittaa_ja_huoneesta_paasee(self):
        peli = self.peli
        peli.kirjoita("Energy", 99)
        kaada(peli, 0)
        self.assertEqual(peli.lue("BR_Pomo"), 1)
        self.assertGreater(taustan_kirkkaus(peli), 0)
        peli.aja(600)
        peli.kirjoita("Energy", 99)
        self.assertTrue(kulje(peli, "vasen", 1500, hyppien=True))


if __name__ == "__main__":
    unittest.main()
