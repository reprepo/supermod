"""Vaikeutettu Phantoon: liekkikehä, ilmestyminen viereen, raivon liekkiaallot, valo ja se, ettei mikään muutu, kun kytkin on pois päältä."""
import unittest

from kierros import kaada, poistu, siirra
from test_pudotukset import Seuranta, pudotukset, vajaaksi
from v2apu import ammukset, ammus, osoite, pomohuoneeseen, taustan_kirkkaus

PHANTOON = 4
OSUMA = 35                              # liekin vahinko Varialla: 20 x kerroin 7/4
KUNTO, TAVALLINEN_KUNTO = 3400, 2500
RAIVORAJA = 1400
KEHA_ODOTTAA, KEHA_KESTAA = 40, 115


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
                self.assertFalse(ammukset(peli, "V2_Ammus_Keha"))
                self.assertNotEqual(peli.lue("Phantoon_function"), osoite(peli, "V2_PH_FunktioViereen"))
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_Pimea"), 0x10), bytes(0x10))
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_PH_Funktio"), 0x60), bytes(0x60))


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

    def test_keha_varoittaa_ja_osuu_vain_paikallaan_seisovaan(self):
        peli = taistelussa(1)
        lahto, kokeiltu = peli.tallenna(), set()
        for siemen in range(1, 30):                     # aukko arvotaan: kokeillaan kumpikin puoli
            peli.lataa(lahto)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            katoa(peli, "HidingBeforeFigure8_Hiding")
            peli.aja(2)
            suunta = peli.lue("V2_PH_Suunta")
            if suunta not in kokeiltu:
                kokeiltu.add(suunta)
                with self.subTest(suunta=suunta):
                    self.tarkista_keha(peli)
        self.assertEqual(kokeiltu, {1, 0xFF})

    def tarkista_keha(self, peli):
        self.assertEqual(len(ammukset(peli, "V2_Ammus_Keha")), 6)
        self.assertGreater(peli.lue("V2_Pimea"), 0, "huone on pimeä")
        for n in ammukset(peli, "EnemyProjectile_PhantoonDestroyableFlames"):       # pomon suusta juuri pudonnut liekki
            peli.kirjoita(peli.osoite("EnemyProjectile_ID") + 2 * n, 0)
        alku = peli.tallenna()
        self.assertEqual(vahinko(peli, KEHA_ODOTTAA - 3), 0, "vilkkuva kehä on vaaraton")
        self.assertGreaterEqual(vahinko(peli, KEHA_KESTAA - KEHA_ODOTTAA), OSUMA)
        self.assertFalse(ammukset(peli, "V2_Ammus_Keha"), "kehä katoaa keskelle")
        peli.lataa(alku)
        aukko = "oikea" if peli.lue("V2_PH_Suunta") == 1 else "vasen"
        self.assertEqual(vahinko(peli, KEHA_KESTAA, aukko), 0, "aukosta pääsee juoksemalla")

    def test_keha_ei_jaa_seinaa_vasten(self):
        for x, suunta in ((0x30, 1), (0xD0, 0xFF)):
            with self.subTest(x=x):
                peli = taistelussa(1)
                siirra(peli, x, 0xBB)
                katoa(peli, "HidingBeforeFigure8_Hiding")
                peli.aja(2)
                self.assertEqual(peli.lue("V2_PH_Suunta"), suunta)

    def test_kehan_liekin_voi_ampua(self):
        peli = taistelussa(1)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        peli.aja(KEHA_ODOTTAA + 5)
        numero = ammukset(peli, "V2_Ammus_Keha")[0]
        peli.paina("x", pohjassa=2, jalkeen=0)
        laukaus = next(a for a in range(0, 10, 2) if peli.lue(peli.osoite("SamusProjectile_Types") + a))
        for suunta in "XY":
            peli.kirjoita(peli.osoite(f"SamusProjectile_{suunta}Positions") + laukaus, ammus(peli, numero, suunta + "Positions"))
        peli.aja(3)
        alku = osoite(peli, "InstList_EnemyProjectile_Shot_PhantoonDestroyableFlames")
        self.assertIn(ammus(peli, numero, "InstListPointers"), range(alku, alku + 0x14), "liekki sammuu osumasta")

    def test_ilmestyy_viereen_silma_edella(self):
        peli = taistelussa(1)
        alku = peli.tallenna()
        for siemen in range(1, 30):
            peli.lataa(alku)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1235 & 0xFFFF)
            katoa(peli, "FlameRain_SubsequentFlameRain")
            peli.aja(2)
            if peli.lue("V2_PH_Viereen"):
                break
        viereen = osoite(peli, "V2_PH_FunktioViereen")
        peli.aja_kunnes(lambda: peli.lue("Phantoon_function") == viereen, 80)
        etaisyys = abs(peli.lue("Enemy_XPosition") - peli.lue("SamusXPosition"))
        self.assertIn(etaisyys, range(0x40, 0x50))
        peli.aja(3)
        paletti = peli.lue_tavut(peli.osoite("Palettes") + 0xE0, 0x20)
        self.assertEqual(paletti[:18], bytes(18), "ruumis ei näy")
        self.assertTrue(any(paletti), "silmä näkyy")
        alku = peli.ruutu
        while peli.lue("Phantoon_function") == viereen:
            self.assertTrue(peli.lue("Enemy_properties") & 0x400, "ei satuta ennen kuin näkyy")
            self.assertGreater(peli.lue("V2_Pimea"), 0)
            peli.aja(1)
        self.assertGreater(peli.ruutu - alku, 55)
        odota(peli, "FlameRain_VulnerableWindow", 30)
        self.assertEqual(peli.lue("V2_Pimea"), 0)
        self.assertFalse(peli.lue("Enemy_properties") & 0x400, "siihen voi osua")

    def test_raivo_ja_jatkuvat_liekkiaallot(self):
        peli = taistelussa(1)
        valo = taustan_kirkkaus(peli)
        peli.kirjoita("Enemy_health", RAIVORAJA - 100)
        katoa(peli, "HidingBeforeFigure8_Hiding")
        peli.aja(2)
        self.assertEqual(peli.lue("V2_Vaihe"), 2)
        self.assertFalse(ammukset(peli, "V2_Ammus_Keha"))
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
