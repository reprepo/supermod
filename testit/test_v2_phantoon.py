"""Vaikeutettu Phantoon: kolme haamua, raivon liekkiaallot, valo ja se, ettei mikään muutu, kun kytkin on pois päältä."""
import unittest

from PIL import ImageChops

from kierros import kaada, poistu, siirra
from test_pudotukset import Seuranta, pudotukset, vajaaksi
from v2apu import ammukset, ammus, osoite, pomohuoneeseen, taustan_kirkkaus

PHANTOON = 4
OSUMA = 35                              # haamun kosketus Varialla: 20 x kerroin 7/4
KUNTO, TAVALLINEN_KUNTO = 3400, 2500
RAIVORAJA = 1400
VASEN, ALHAALLA, OIKEA = range(3)        # haamujen numerot: kaksi yläviistosta ja yksi lattian läpi
KOLMIO = [(-96, -88), (0, 141), (96, -88)]
VALMISTELU, ILMESTYY, KULKEE, KATOAA = range(2, 10, 2)      # V2_PH_Haamut


def taistelussa(vaikea):
    peli = pomohuoneeseen(PHANTOON, vaikea)
    odota(peli, "Figure8_Moving")
    siirra(peli, 0x80, 0xBB)
    return peli


def toiminto(peli, nimi):
    return osoite(peli, "Function_Phantoon_" + nimi)


def odota(peli, nimi, enintaan=1500):
    def perilla():
        peli.kirjoita("Energy", 1499)
        return peli.lue("Phantoon_function") == toiminto(peli, nimi)
    peli.aja_kunnes(perilla, enintaan)


def katoa(peli, seuraava):
    """Pomo himmenee näkyvistä ja siirtyy annettuun piilotoimintoon kuten syöksyn tai liekkisateen jälkeen."""
    for n in range(18):
        peli.kirjoita(peli.osoite("EnemyProjectile_ID") + 2 * n, 0)
    lahto = {"HidingBeforeFigure8_Hiding": "Swooping_FadeOut", "FlameRain_SubsequentFlameRain": "FlameRain_FadingOut"}[seuraava]
    peli.kirjoita("Enemy_properties", peli.lue("Enemy_properties") | 0x400)
    peli.kirjoita("LayerBlending_PhantoonSemiTransparencyFlag", 0x4000 | peli.lue("LayerBlending_PhantoonSemiTransparencyFlag"))
    peli.kirjoita("Phantoon_fadeCompleteFlag", 0)
    peli.kirjoita("Phantoon_function", toiminto(peli, lahto))
    odota(peli, seuraava)


def vahinko(peli, ruutuja, *napit):
    """Kuinka paljon energiaa kuluu."""
    peli.kirjoita("Energy", 1000)
    peli.aja(ruutuja, *napit)
    return 1000 - peli.lue("Energy")


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = pomohuoneeseen(PHANTOON, 0)
        self.assertEqual(peli.lue("Enemy_health"), TAVALLINEN_KUNTO)
        valo = taustan_kirkkaus(peli)
        odota(peli, "Figure8_Moving")
        self.assertGreaterEqual(taustan_kirkkaus(peli), valo, "huone ei pimene")
        for seuraava in ("HidingBeforeFigure8_Hiding", "FlameRain_SubsequentFlameRain"):
            katoa(peli, seuraava)
            for _ in range(400):
                peli.kirjoita("Energy", 1499)
                peli.aja(1)
                self.assertEqual(peli.lue("V2_PH_Haamut"), 0)
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_Pimea"), 0x10), bytes(0x10))
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_PH_Funktio"), 0x60), bytes(0x60))


def haamuissa(roskaa=False):
    """Haamut ovat juuri lähteneet liikkeelle, eikä muita ammuksia ole.

    roskaa = haamujen spritelaatoissa on ennen latausta muuta kuvaa, kuten kierroksella edellisen pomon jäljiltä."""
    peli = taistelussa(1)
    katoa(peli, "HidingBeforeFigure8_Hiding")
    if roskaa:
        peli.kirjoita_vram(0xC000 + 0x160 * 32, b"\xff" * 0x40 * 32)
    odota_tilaa(peli, KULKEE)
    tyhjenna(peli)
    return peli


def tyhjenna(peli):
    for n in range(18):
        peli.kirjoita(peli.osoite("EnemyProjectile_ID") + 2 * n, 0)


def odota_tilaa(peli, tila, enintaan=700):
    def perilla():
        peli.kirjoita("Energy", 1499)
        return peli.lue("V2_PH_Haamut") == tila
    peli.aja_kunnes(perilla, enintaan)


def paikat(peli):
    x, y = peli.osoite("V2_PH_X"), peli.osoite("V2_PH_Y")
    return [((peli.lue(x + n) >> 7) - 128, (peli.lue(y + n) >> 7) - 128) for n in (0, 2, 4)]


def aseta(peli, numero, x, y):
    peli.kirjoita(peli.osoite("V2_PH_X") + 2 * numero, x + 128 << 7)
    peli.kirjoita(peli.osoite("V2_PH_Y") + 2 * numero, y + 128 << 7)


def ammu(peli, numero, ase=1):
    """Ohjus tai säde (ase = 0) suoraan haamun keskelle."""
    x, y = paikat(peli)[numero]
    peli.kirjoita("Missiles", 50)
    peli.kirjoita("SelectedHUDItem", ase)
    peli.aja(2)
    peli.aja(2, "x")
    laukaus = next(n for n in range(0, 10, 2) if peli.lue(peli.osoite("SamusProjectile_Types") + n))
    peli.kirjoita(peli.osoite("SamusProjectile_XPositions") + laukaus, x)
    peli.kirjoita(peli.osoite("SamusProjectile_YPositions") + laukaus, y + 16)
    for suunta in "XY":
        peli.kirjoita(peli.osoite(f"SamusProjectile_{suunta}Velocities") + laukaus, 0)


class Haamut(unittest.TestCase):
    def test_haamut_tulevat_pimeassa_syoksyn_jalkeen_ja_taistelu_jatkuu_niiden_jalkeen(self):
        peli = taistelussa(1)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        peli.aja(2)
        self.assertEqual(peli.lue("V2_PH_Haamut"), VALMISTELU)
        self.assertGreater(peli.lue("V2_Pimea"), 0)
        ilmestyi, tila = 0, VALMISTELU
        for _ in range(1200):
            peli.kirjoita("Energy", 1499)
            peli.aja(1)
            ennen, tila = tila, peli.lue("V2_PH_Haamut")
            ilmestyi += tila == ILMESTYY != ennen
            if tila == ILMESTYY:
                self.assertGreater(peli.lue("V2_Pimea"), 0, "haamut kirkastuvat pimeässä")
            if tila != KULKEE:
                self.assertTrue(peli.lue("Enemy_properties") & 0x400, "pomoon ei osu eikä se satuta")
            if not tila:
                break
        self.assertEqual((ilmestyi, tila), (3, 0))
        odota(peli, "Figure8_Moving", 60)
        self.assertEqual(peli.lue("V2_Pimea"), 0)
        odota(peli, "Figure8_VulnerableWindow")

    def test_taustan_ja_spritejen_haamut_ovat_pikselilleen_samat(self):
        """Myös osittain kuvan ulkopuolella, HUDin alla ja lattian päällä. Koko kuva: haamu ei saa kiertyä vastakkaiseen reunaan."""
        peli = haamuissa(roskaa=True)
        siirra(peli, 0x80, 0xBB)
        alku = peli.tallenna()
        for x, y in ((0x30, 0x40), (0xD0, 0x50), (0x40, 0x88), (-20, 0x50), (0, 0x88), (-56, 0x60), (270, 0x58), (250, 0x30), (0x30, 8)):
            with self.subTest(x=x, y=y):
                kuvat = []
                for tausta in (2 * VASEN, 2 * OIKEA):
                    peli.lataa(alku)
                    peli.kirjoita("V2_PH_Tausta", tausta)
                    peli.kirjoita("V2_PH_Oikea", 2 * ALHAALLA)
                    for _ in range(4):
                        peli.kirjoita("SamusInvincibilityTimer", 9)
                        for n, paikka in ((VASEN, (x, y)), (ALHAALLA, (0x80, 330)), (OIKEA, (0xC8 if x < 0x80 else 0x28, 0x40))):
                            peli.kirjoita(peli.osoite("V2_PH_Nopeus") + 2 * n, 0)
                            aseta(peli, n, *paikka)
                        peli.aja(1)
                    kuvat.append(peli.kuva().convert("RGB").crop((0, 32, 256, 224)))
                self.assertIsNone(ImageChops.difference(*kuvat).getbbox())

    def test_kaikki_kolme_nayttavat_samalta(self):
        peli = haamuissa()
        siirra(peli, 0x80, 0xBB)
        alku, kuvat = peli.tallenna(), []
        for numero in range(3):
            peli.lataa(alku)
            peli.kirjoita("V2_PH_Tausta", 2 * VASEN)
            for _ in range(4):
                peli.kirjoita("SamusInvincibilityTimer", 9)
                for n in range(3):
                    peli.kirjoita(peli.osoite("V2_PH_Nopeus") + 2 * n, 0)
                    aseta(peli, n, *((0x40, 0x50) if n == numero else (0xC8, 330 if n == ALHAALLA else -100)))
                peli.aja(1)
            kuvat.append(peli.kuva().convert("RGB").crop((0x40 - 40, 0x50 - 40, 0x40 + 40, 0x50 + 72)))
        for kuva in kuvat[1:]:
            self.assertIsNone(ImageChops.difference(kuvat[0], kuva).getbbox())

    def test_oikea_ja_taustan_haamu_arvotaan(self):
        """Taustakerros on aina yläviistosta tuleva, koska lattia peittäisi sen. Oikea on siitä riippumatta mikä tahansa."""
        peli = taistelussa(1)
        alku, nahdyt = peli.tallenna(), set()
        for siemen in range(1, 40):
            peli.lataa(alku)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            katoa(peli, "HidingBeforeFigure8_Hiding")
            odota_tilaa(peli, ILMESTYY)
            nahdyt.add((peli.lue("V2_PH_Oikea"), peli.lue("V2_PH_Tausta")))
        self.assertEqual(nahdyt, {(oikea, tausta) for oikea in (0, 2, 4) for tausta in (0, 4)})

    def kolmio(self, peli):
        x, y = peli.lue("SamusXPosition"), peli.lue("SamusYPosition")
        return [(a - x, b - y) for a, b in paikat(peli)]

    def test_kolmio_pysyy_samuksen_ymparilla_kunnes_haamut_lahtevat(self):
        """Seinän vieressä haamu alkaa kuvan ulkopuolelta. Juoksu tai hyppy ilmestymisen aikana ei vie ketään lähelle."""
        for x, napit in ((0x28, ()), (0x80, ()), (0xD8, ()), (0x28, ("oikea", "b")), (0xD8, ("vasen", "b")), (0x80, ("a",)),
                         (0x60, ("oikea", "a"))):
            with self.subTest(x=x, napit=napit):
                peli = taistelussa(1)
                katoa(peli, "HidingBeforeFigure8_Hiding")
                tyhjenna(peli)
                siirra(peli, x, 0xBB)
                odota_tilaa(peli, ILMESTYY)
                peli.kirjoita("SamusInvincibilityTimer", 0)
                peli.kirjoita("Energy", 1000)
                while peli.lue("V2_PH_Haamut") == ILMESTYY:
                    peli.aja(1, *napit)
                    for (dx, dy), (kx, ky) in zip(self.kolmio(peli), KOLMIO):
                        self.assertAlmostEqual(dx, kx, delta=6)                 # Samus ehtii liikkua kerran haamujen jälkeen
                        self.assertAlmostEqual(dy, max(ky, 8 - peli.lue("SamusYPosition")), delta=8)    # yläreuna on 8
                peli.aja(10, *napit)
                self.assertEqual((peli.lue("V2_PH_Haamut"), peli.lue("Energy")), (KULKEE, 1000))

    def test_kaikki_ovat_perilla_yhta_aikaa_kolmessa_sekunnissa(self):
        for x in (0x28, 0x80, 0xD8):
            peli = taistelussa(1)
            katoa(peli, "HidingBeforeFigure8_Hiding")
            tyhjenna(peli)
            siirra(peli, x, 0xBB)
            odota_tilaa(peli, KULKEE)
            alku = peli.tallenna()
            for numero in range(3):
                with self.subTest(x=x, numero=numero):
                    peli.lataa(alku)
                    peli.kirjoita("SamusInvincibilityTimer", 0)
                    for n in {0, 1, 2} - {numero}:
                        peli.kirjoita(peli.osoite("V2_PH_Nopeus") + 2 * n, 0)
                    ruutuja = peli.aja_kunnes(lambda: peli.lue("V2_PH_Haamut") == KATOAA, 300)
                    self.assertIn(ruutuja, range(165, 190))

    def test_kaukana_oleva_haamu_seuraa_oikeaan_suuntaan(self):
        """Matka voi olla yli 255 pikseliä, jota pelin kulman laskenta ei kestä sellaisenaan."""
        peli = haamuissa()
        siirra(peli, 0xE0, 0xBB)
        for n, paikka in enumerate(((-60, 40), (-60, 330), (100, 40))):
            aseta(peli, n, *paikka)
        ennen = paikat(peli)
        peli.aja(40)
        for (x0, y0), (x1, y1), alas in zip(ennen, paikat(peli), (1, -1, 1)):
            self.assertGreater(x1, x0 + 6)
            self.assertGreater((y1 - y0) * alas, 3)

    def test_alhaalta_tuleva_nakyy_lattian_edessa_ennen_kosketusta(self):
        peli = haamuissa()
        siirra(peli, 0x80, 0xBB)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        for n, paikka in enumerate(KOLMIO):
            aseta(peli, n, 0x80 + paikka[0], 0xBB + paikka[1])
        nakyi = 0
        while peli.lue("V2_PH_Haamut") == KULKEE:
            peli.aja(1)
            oam = peli.lue_tavut("OAMLow", 512)
            nakyi += any(208 < oam[n + 1] < 0xE0 and oam[n + 3] & 0x30 == 0x30 for n in range(0, 512, 4))
        self.assertGreaterEqual(nakyi, 25)

    def test_alhaalta_tulevaan_oikeaan_ehtii_osua_sateella(self):
        """Wave-säde menee lattian läpi. Ohjuksella ehtii vain juuri ennen kosketusta tai hyppäämällä."""
        for x in (0x28, 0x80, 0xD8):
            with self.subTest(x=x):
                peli = taistelussa(1)
                katoa(peli, "HidingBeforeFigure8_Hiding")
                tyhjenna(peli)
                siirra(peli, x, 0xBB)
                odota_tilaa(peli, KULKEE)
                peli.kirjoita("V2_PH_Oikea", 2 * ALHAALLA)
                peli.kirjoita("SamusInvincibilityTimer", 0)
                peli.kirjoita("SelectedHUDItem", 0)
                peli.kirjoita("Energy", 1000)
                ruutu = 0
                while peli.lue("V2_PH_Haamut") == KULKEE:
                    peli.aja(1, "l", *(("x",) if ruutu % 8 < 4 else ()))
                    ruutu += 1
                self.assertEqual((peli.lue("V2_PH_Osui"), peli.lue("Energy")), (1, 1000))
                self.assertLess(ruutu, 145, "yli puoli sekuntia ennen kosketusta")

    def test_vain_osuma_oikeaan_vahingoittaa_ja_vie_haamut_takaisin(self):
        peli = haamuissa()
        siirra(peli, 0x80, 0xBB)
        peli.aja(40)
        alku = peli.tallenna()
        for oikea in range(3):
            for ammuttu in range(3):
                with self.subTest(oikea=oikea, ammuttu=ammuttu):
                    peli.lataa(alku)
                    peli.kirjoita("V2_PH_Oikea", 2 * oikea)
                    peli.aja(1)
                    kunto = peli.lue("Enemy_health")
                    for n in range(3):                                                  # muut pois ammuksen tieltä
                        aseta(peli, n, *((0x80, 0x50) if n == ammuttu else (0x28, 0x30)))
                    ammu(peli, ammuttu)
                    peli.aja(4)
                    if ammuttu != oikea:
                        self.assertEqual((peli.lue("Enemy_health"), peli.lue("V2_PH_Haamut")), (kunto, KULKEE))
                        continue
                    self.assertEqual((kunto - peli.lue("Enemy_health"), peli.lue("V2_PH_Haamut")), (100, KATOAA))
                    odota_tilaa(peli, KULKEE, 80)
                    self.assertEqual(self.kolmio(peli), KOLMIO, "takaisin kauas")

    def test_tavallinen_sade_vie_takaisin_mutta_ei_vahingoita(self):
        peli = haamuissa()
        siirra(peli, 0x80, 0xBB)
        peli.aja(20)
        kunto = peli.lue("Enemy_health")
        aseta(peli, peli.lue("V2_PH_Oikea") // 2, 0x80, 0x50)
        ammu(peli, peli.lue("V2_PH_Oikea") // 2, 0)
        peli.aja(4)
        self.assertEqual((peli.lue("Enemy_health"), peli.lue("V2_PH_Haamut")), (kunto, KATOAA))

    def test_oikean_ehtii_etsia_ampumalla_vuorotellen_kaikkia(self):
        peli = taistelussa(1)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        tyhjenna(peli)
        alku = peli.tallenna()
        for x in (0x28, 0x80, 0xD8):
            for oikea in range(3):
                with self.subTest(x=x, oikea=oikea):
                    peli.lataa(alku)
                    siirra(peli, x, 0xBB)
                    odota_tilaa(peli, KULKEE)
                    peli.kirjoita("V2_PH_Oikea", 2 * oikea)
                    peli.kirjoita("SelectedHUDItem", 0)
                    peli.kirjoita("SamusInvincibilityTimer", 0)
                    peli.kirjoita("Energy", 1000)
                    for suunta, tahtays in (("vasen", "r"), ("oikea", "r")) + ((None, "l"),) * 9:     # yläviistot, sitten alas
                        peli.aja(3, *((suunta,) if suunta else ()))
                        peli.aja(6, tahtays)
                        peli.aja(4, tahtays, "x")
                        peli.aja(6, tahtays)
                        if peli.lue("V2_PH_Haamut") != KULKEE:
                            break
                    self.assertEqual((peli.lue("V2_PH_Osui"), peli.lue("Energy")), (1, 1000))

    def test_osuma_valayttaa_vain_oikean(self):
        peli = haamuissa()
        alku = peli.tallenna()
        for oikea, tausta, paletti in ((0, 0, 7), (4, 4, 7), (0, 4, 10), (4, 0, 9), (2, 0, 10), (2, 4, 9)):
            with self.subTest(oikea=oikea, tausta=tausta):
                peli.lataa(alku)
                peli.kirjoita("V2_PH_Oikea", oikea)
                peli.kirjoita("V2_PH_Tausta", tausta)
                peli.aja(1)
                peli.kirjoita("V2_PH_Osuma", 1)
                peli.aja(3)
                valkoiset = [n for n in (7, 9, 10) if peli.lue_tavut(peli.osoite("Palettes") + 32 * n + 2, 28) == b"\xff\x7f" * 14]
                self.assertEqual(valkoiset, [paletti])

    def test_kaikki_kolme_osuvat_samaan_tapaan(self):
        peli = haamuissa()
        siirra(peli, 0x80, 0xBB)
        alku = peli.tallenna()
        for numero in range(3):
            for x, osuu in ((0x80, True), (0x5C, True), (0x50, False)):
                with self.subTest(numero=numero, x=x):
                    peli.lataa(alku)
                    peli.kirjoita("V2_PH_Oikea", 0)
                    for n in range(3):
                        peli.kirjoita(peli.osoite("V2_PH_Nopeus") + 2 * n, 0)
                        aseta(peli, n, *((x, 0x80) if n == numero else (0xD8, 0x30)))
                    peli.kirjoita("SamusInvincibilityTimer", 0)
                    self.assertEqual(vahinko(peli, 3), OSUMA if osuu else 0)
                    self.assertEqual(peli.lue("V2_PH_Haamut"), KATOAA if osuu else KULKEE)

    def test_vaaran_haamun_osumaraja_alhaalla_on_sama_kuin_oikean(self):
        """Lonkerot ulottuvat vartaloa alemmas mutta ovat kapeammat."""
        peli = haamuissa()
        siirra(peli, 0x80, 0xBB)
        seisoo = peli.tallenna()
        peli.paina("alas")
        peli.aja(12)
        peli.paina("alas")
        peli.aja(12)
        self.assertEqual(peli.lue("SamusYRadius"), 7, "Samus on pallona")
        pallona = peli.tallenna()

        def ylin(alku, sivulla, oikea):
            for y in range(0x54, 0x89):
                peli.lataa(alku)
                peli.kirjoita("V2_PH_Oikea", 2 * oikea)
                for _ in range(3):
                    for n in range(3):
                        peli.kirjoita(peli.osoite("V2_PH_Nopeus") + 2 * n, 0)
                        aseta(peli, n, *((peli.lue("SamusXPosition") + sivulla, y) if n == 0 else (0x28, 0x30)))
                    peli.kirjoita("SamusInvincibilityTimer", 0)
                    peli.aja(1)
                if peli.lue("V2_PH_Haamut") == KATOAA:
                    return y
        for nimi, alku, matkat in (("seisoo", seisoo, (-34, -20, 0, 20, 34)), ("pallona", pallona, (-20, 0, 20))):
            for sivulla in matkat:
                with self.subTest(nimi=nimi, sivulla=sivulla):
                    oikea, vaara = (ylin(alku, sivulla, n) for n in (0, 1))
                    self.assertIsNotNone(oikea)
                    self.assertAlmostEqual(oikea, vaara, delta=1)

    def test_paikallaan_seisovaan_osutaan_mutta_vasta_yli_sekunnin_paasta(self):
        for x in (0x28, 0x80, 0xD8):
            with self.subTest(x=x):
                peli = taistelussa(1)
                katoa(peli, "HidingBeforeFigure8_Hiding")
                tyhjenna(peli)
                siirra(peli, x, 0xBB)
                odota_tilaa(peli, KULKEE)
                peli.kirjoita("SamusInvincibilityTimer", 0)
                peli.kirjoita("Energy", 1000)
                ruutuja = 0
                while peli.lue("V2_PH_Haamut") == KULKEE and ruutuja < 400:
                    peli.aja(1)
                    ruutuja += 1
                self.assertIn(ruutuja, range(90, 260))
                self.assertEqual(1000 - peli.lue("Energy"), OSUMA)

    def test_tauko_ei_riko_haamujen_kuvaa(self):
        peli = haamuissa()
        laatat = slice(2 * 0x7600, 2 * 0x7A00)
        ennen = bytes(peli.vram())[laatat]
        self.assertTrue(any(ennen))
        peli.aja(12, "start")
        peli.aja_kunnes(lambda: peli.lue("GameState") == 0xF, 200)
        peli.aja(30)
        peli.aja(14, "start")
        peli.aja_kunnes(lambda: peli.lue("GameState") == 8, 300)
        peli.aja(2)
        self.assertEqual(bytes(peli.vram())[laatat], ennen)

    def test_kuolema_kesken_haamujen(self):
        peli = haamuissa()
        vajaaksi(peli)
        kaada(peli, PHANTOON)
        self.assertEqual((peli.lue("V2_Vaihe"), peli.lue("V2_PH_Haamut"), peli.lue("V2_Pimea")), (3, 0, 0))
        peli.aja(450)
        self.assertEqual(pudotukset(peli), set())
        self.assertTrue(poistu(peli, PHANTOON))

    def test_haamut_eivat_hidasta_vaikka_ilmassa_on_liekkeja_ja_ammuksia(self):
        peli = taistelussa(1)
        alku = peli.osoite("EnemyProjectile_ID")
        pituus = peli.osoite("EnemyProjectile_CollidedProjectileType") + 0x24 - alku
        peli.kirjoita("V2_Vaihe", 2)                    # liekit otetaan raivon aallosta
        peli.kirjoita("V2_PH_Aalto", 1)
        peli.aja(12)
        liekit = peli.lue_tavut(alku, pituus)
        kaytossa = [n for n in range(18) if liekit[2 * n:2 * n + 2] != bytes(2)]
        self.assertGreaterEqual(len(kaytossa), 5)
        peli.kirjoita("V2_Vaihe", 1)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        tilanne = peli.tallenna()
        for x, tausta in ((0x28, OIKEA), (0x28, VASEN), (0x60, OIKEA), (0x80, VASEN), (0xD8, VASEN)):      # reunan yli menevä on raskain
            with self.subTest(x=x, tausta=tausta):
                peli.lataa(tilanne)
                siirra(peli, x, 0xBB)
                odota_tilaa(peli, ILMESTYY)
                hitaita, ennen = 0, peli.lue("NMI_FrameCounter")
                for ruutu in range(500):
                    if ruutu % 40 == 0:                 # viisi liekkiä koko ajan, enemmän kuin taistelusta yleensä jää
                        peli.kirjoita_tavut(alku, liekit)
                        for n in kaytossa[5:]:
                            peli.kirjoita(alku + 2 * n, 0)
                    peli.kirjoita("V2_PH_Tausta", 2 * tausta)
                    peli.kirjoita("Energy", 1499)
                    peli.aja(1, "ylos", *(("x",) if ruutu % 8 < 4 else ()))
                    nyt = peli.lue("NMI_FrameCounter")
                    hitaita += nyt == ennen
                    ennen = nyt
                self.assertLessEqual(hitaita, 2 if x == 0x80 else 20)       # reunassa oli ennen kolmiota jopa 61


class Taistelu(unittest.TestCase):
    def test_esittely_on_pimea(self):
        peli = pomohuoneeseen(PHANTOON, 1)
        self.assertEqual(peli.lue("Enemy_health"), KUNTO)
        peli.aja(40)
        self.assertLess(taustan_kirkkaus(peli), 100, "vain pomon oma paletti")
        odota(peli, "FightIntro_WavyFadeIn")
        self.assertGreater(peli.lue("V2_Pimea"), 0)
        odota(peli, "Figure8_Moving")
        peli.aja(2)
        self.assertEqual((peli.lue("V2_Pimea"), peli.lue("V2_Vaihe")), (0, 1))
        self.assertEqual(peli.lue("MusicTrackIndex"), 5)

    def test_raivo_ja_jatkuvat_liekkiaallot(self):
        peli = taistelussa(1)
        valo = taustan_kirkkaus(peli)
        peli.kirjoita("Enemy_health", RAIVORAJA - 100)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        peli.aja(2)
        self.assertEqual(peli.lue("V2_Vaihe"), 2)
        self.assertEqual(peli.lue("V2_PH_Haamut"), 0, "haamuja ei tule, kun raivo alkaa")
        odota(peli, "Enraged_Rage")
        self.assertLess(taustan_kirkkaus(peli), valo, "huone on himmeämpi")
        odota(peli, "HidingBeforeFigure8_Hiding")
        odota(peli, "Figure8_Moving")
        raivoliekki = osoite(peli, "PreInst_EnemyProj_PhantoonDestroyableFlame_Enraged")
        pimeaa, aaltoja, ennen = 0, 0, False
        for _ in range(1200):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita(peli.osoite("Enemy_var0") + 0x40, 400)            # silmä ei aukea
            pimea = peli.lue("V2_Pimea") > 0
            peli.aja(1)
            nyt = any(ammus(peli, n, "PreInstructions") == raivoliekki for n in ammukset(peli, "EnemyProjectile_PhantoonDestroyableFlames"))
            if nyt and not ennen:
                aaltoja += 1
                self.assertGreaterEqual(pimeaa, 20, "huone sammuu ennen aaltoa")
            pimeaa = pimeaa + 1 if pimea else 0
            ennen = nyt
        self.assertGreaterEqual(aaltoja, 6)


    def test_raivossa_viisi_aaltoa(self):
        peli = taistelussa(1)
        peli.kirjoita("Enemy_health", RAIVORAJA - 100)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        odota(peli, "Enraged_Rage")
        peli.aja_kunnes(lambda: peli.lue("Phantoon_rageRoundCounter"), 200)
        laskuri, pimeaa = [peli.lue("Phantoon_rageRoundCounter")], []
        while peli.lue("Phantoon_function") == toiminto(peli, "Enraged_Rage"):
            peli.kirjoita("Energy", 1499)
            pimeaa.append(peli.lue("V2_Pimea") > 0)
            peli.aja(1)
            if peli.lue("Phantoon_rageRoundCounter") != laskuri[-1]:
                laskuri.append(peli.lue("Phantoon_rageRoundCounter"))
                if len(laskuri) > 2:                                    # ensimmäinen aalto alkaa heti raivosta
                    self.assertGreaterEqual(sum(pimeaa[-40:]), 20, "huone sammuu ennen aaltoa")
        self.assertEqual(len(laskuri) - 1, 5, laskuri)


class Voitto(unittest.TestCase):
    def test_kuolema_palauttaa_valon_eika_pudota_mitaan_ja_ovi_aukeaa(self):
        peli = pomohuoneeseen(PHANTOON, 1)
        vajaaksi(peli)
        seuranta = Seuranta(peli, PHANTOON)
        kaada(peli, PHANTOON)
        self.assertEqual((peli.lue("V2_Vaihe"), peli.lue("V2_Pimea")), (3, 0))
        self.assertGreater(taustan_kirkkaus(peli), 100)
        peli.aja(450)
        self.assertEqual((seuranta.kuolleena, pudotukset(peli)), (0, set()))
        self.assertTrue(poistu(peli, PHANTOON))

    def test_voitto_onnistuu_ilman_ammuksia_oikealla_kunnolla(self):
        peli = pomohuoneeseen(PHANTOON, 1)
        tyypit = peli.osoite("SamusProjectile_Types")
        for ruutu in range(20000):
            if not peli.lue("Enemy_health"):
                break
            for nimi, arvo in (("Energy", 1499), ("Missiles", 0), ("SuperMissiles", 0), ("PowerBombs", 0), ("SelectedHUDItem", 0)):
                peli.kirjoita(nimi, arvo)
            peli.aja(1, *(("x",) if ruutu % 90 > 4 else ()))                # lataa ja päästää
            if not peli.lue("Enemy_properties") & 0x400:
                for n in range(0, 10, 2):
                    if peli.lue(tyypit + n):
                        peli.kirjoita(peli.osoite("SamusProjectile_XPositions") + n, peli.lue("Enemy_XPosition"))
                        peli.kirjoita(peli.osoite("SamusProjectile_YPositions") + n, peli.lue("Enemy_YPosition") + 24)
        self.assertEqual(peli.lue("Enemy_health"), 0)


if __name__ == "__main__":
    unittest.main()
