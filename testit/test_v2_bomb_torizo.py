"""Vaikeutettu Bomb Torizo: valikon kytkin, uudet hyökkäykset, valo ja se, ettei mikään muutu, kun kytkin on pois päältä."""
import unittest

from ajuri import Peli
from kierros import kaada, kierros_valikosta, kulje, odota_ohjaus, siirra
from v2apu import ammukset, ammus, osoite, taustan_kirkkaus

LATTIA = 0xD0
LATTIAN_LOHKO = 0x83B0
PIIKKI = 0xA056
OSUMA = 48                              # pallon vahinko: 8 x kerroin 6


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


def lattia(peli):
    rivi = peli.lue_tavut(peli.osoite("LevelData") + 13 * 32, 32)
    return [int.from_bytes(rivi[i:i + 2], "little") for i in range(0, 32, 2)]


def kaskylista(peli, nimi):
    """Pomo siirtyy annettuun käskylistaan ja jatkaa sen jälkeen kävelyä vasemmalle."""
    peli.kirjoita("Torizo_linkInstruction", osoite(peli, "InstList_Torizo_FacingLeft_Walking_RightLegMoving"))
    peli.kirjoita("Enemy_instList", osoite(peli, nimi))
    peli.kirjoita("Enemy_instTimer", 1)


def hyppy_samusta_kohti(peli):
    ero = peli.lue("SamusXPosition") - peli.lue("Enemy_XPosition")
    peli.kirjoita("Torizo_XVelocity", max(-0x380, min(0x380, ero * 5)) & 0xFFFF)
    peli.kirjoita("Torizo_YVelocity", 0xFC00)
    peli.kirjoita("Torizo_YAcceleration", 0x28)
    kaskylista(peli, "InstList_Torizo_FacingLeft_JumpingForwards_0")


def odota_maahan(peli):
    peli.aja_kunnes(lambda: ammukset(peli, "V2_Ammus_Aalto"), 120)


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
            peli.aja(1, *(("oikea",) if ruutu % 200 < 60 else ("vasen",) if ruutu % 200 > 150 else ()))
            self.assertIn(peli.lue("Energy"), (89, 91, 99), "alkuperäinen vahinko on 8 tai 10")
            for nimi in ("V2_Ammus_Pallo", "V2_Ammus_Miina", "V2_Ammus_Aalto"):
                self.assertFalse(ammukset(peli, nimi))
        self.assertEqual(lattia(peli)[2:15], [LATTIAN_LOHKO] * 13)
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x10), bytes(0x10))


class Taistelu(unittest.TestCase):
    def setUp(self):
        self.peli = aloita(vaikea_taistelu)

    def test_pallot_jaavat_miinoiksi_ja_niita_on_enintaan_nelja(self):
        peli = self.peli
        siirra(peli, 0x40, 0xB8)
        eniten = 0
        for _ in range(3):
            kaskylista(peli, "InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0")
            for _ in range(130):
                peli.kirjoita("Energy", 99)
                peli.kirjoita("V2_Askeleet", 0)
                peli.kirjoita("SamusInvincibilityTimer", 0x60)
                peli.aja(1)
                eniten = max(eniten, len(ammukset(peli, "V2_Ammus_Miina")))
        self.assertEqual(eniten, 4)

    def test_miina_rajahtaa_itsestaan(self):
        peli = self.peli
        kaskylista(peli, "InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0")
        miinat = lambda: ammukset(peli, "V2_Ammus_Miina")
        def turvassa():
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.kirjoita("V2_Askeleet", 0)
        peli.aja_kunnes(lambda: (turvassa(), miinat())[1], 200)
        numero = miinat()[0]
        aikaa = ammus(peli, numero, "Var0")
        self.assertGreater(aikaa, 400)
        for _ in range(aikaa - 1):
            turvassa()
            peli.aja(1)
        self.assertIn(numero, miinat())
        peli.aja_kunnes(lambda: (turvassa(), numero not in miinat())[1], 60)

    def test_miina_vilkkuu_ennen_rajahdysta(self):
        peli = self.peli
        kaskylista(peli, "InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0")
        siirra(peli, 0x30, 0xB8)
        lista = osoite(peli, "V2_Miina_Vilkkuu")
        vilkkuu = 0
        for _ in range(600):
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1)
            vilkkuu += any(lista <= ammus(peli, n, "InstListPointers") < lista + 12 for n in ammukset(peli, "V2_Ammus_Miina"))
        self.assertGreater(vilkkuu, 50)

    def test_miinan_voi_ampua_kyykysta(self):
        peli = self.peli
        kaskylista(peli, "InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0")
        siirra(peli, 0x30, 0xB8)
        peli.aja_kunnes(lambda: (peli.kirjoita("SamusInvincibilityTimer", 0x60), ammukset(peli, "V2_Ammus_Miina"))[1], 200)
        numero = ammukset(peli, "V2_Ammus_Miina")[0]
        peli.kirjoita(peli.osoite("EnemyProjectile_XPositions") + 2 * numero, 0x58)
        peli.kirjoita("Enemy_XPosition", 0xD0)
        peli.paina("oikea", pohjassa=2)
        peli.paina("alas", pohjassa=2, jalkeen=12)
        for _ in range(12):
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.paina("x", pohjassa=2, jalkeen=4)
        self.assertNotIn(numero, ammukset(peli, "V2_Ammus_Miina"))

    def test_samalla_ruudulla_sattuu_vain_kerran(self):
        peli = self.peli
        siirra(peli, 0x40, 0xB8)
        kaskylista(peli, "InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0")
        peli.aja_kunnes(lambda: len(ammukset(peli, "V2_Ammus_Pallo")) >= 3, 200)
        for numero in ammukset(peli, "V2_Ammus_Pallo"):
            for kentta, arvo in (("XPositions", 0x40), ("YPositions", 0xB8)):
                peli.kirjoita(peli.osoite("EnemyProjectile_" + kentta) + 2 * numero, arvo)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        peli.kirjoita("Energy", 99)
        peli.aja(3)
        self.assertEqual(peli.lue("Energy"), 99 - OSUMA)

    def test_alastulo_lahettaa_aallot_kumpaankin_suuntaan(self):
        peli = self.peli
        siirra(peli, 0x70, 0xB8)
        hyppy_samusta_kohti(peli)
        odota_maahan(peli)
        aallot = ammukset(peli, "V2_Ammus_Aalto")
        alussa = [ammus(peli, n, "XPositions") for n in aallot]
        peli.aja(10)
        liike = sorted(ammus(peli, n, "XPositions") - x for n, x in zip(aallot, alussa))
        self.assertEqual(len(liike), 2)
        self.assertLess(liike[0], -8)
        self.assertGreater(liike[1], 8)

    def test_lattia_varoittaa_muuttuu_piikeiksi_ja_palaa(self):
        peli = self.peli
        siirra(peli, 0x70, 0xB8)
        hyppy_samusta_kohti(peli)
        odota_maahan(peli)
        alku = peli.ruutu
        siirra(peli, 0x28, 0xA0)
        piikit = lambda: lattia(peli).count(PIIKKI)
        self.assertEqual(piikit(), 0)
        self.assertNotEqual(lattia(peli)[2:15], [LATTIAN_LOHKO] * 13)
        peli.aja_kunnes(piikit, 200)
        self.assertGreaterEqual(peli.ruutu - alku, 60)
        self.assertLessEqual(piikit(), 6)
        # Pomo ei hyppää uudestaan, joten lattia korjaantuu
        def paikallaan():
            peli.kirjoita("Energy", 99)
            peli.kirjoita("V2_Askeleet", 0)
        peli.aja_kunnes(lambda: (paikallaan(), lattia(peli)[2:15] == [LATTIAN_LOHKO] * 13)[1], 900)

    def test_ryntaysta_edeltaa_pimeys_ja_tauko(self):
        peli = self.peli
        siirra(peli, 0x40, 0xB8)
        kirkkaana = taustan_kirkkaus(peli)
        kaskylista(peli, "V2_BT_RyntaysVasen")
        paikka = peli.lue("Enemy_XPosition")
        peli.aja(3)
        self.assertGreater(kirkkaana, 0)
        self.assertEqual(taustan_kirkkaus(peli), 0)
        ruudut = 0
        while abs(peli.lue("Enemy_XPosition") - paikka) < 4:
            peli.aja(1)
            ruudut += 1
        self.assertGreaterEqual(ruudut, 35)
        self.assertGreater(taustan_kirkkaus(peli), 0)

    def test_raivo_alkaa_kun_vatsa_hajoaa(self):
        peli = self.peli
        kirkkaana = taustan_kirkkaus(peli)
        peli.kirjoita("Enemy_health", 999)
        def suojattu():
            peli.kirjoita("Energy", 99)
        peli.aja_kunnes(lambda: (suojattu(), peli.lue("V2_Vaihe") == 2)[1], 900)
        self.assertEqual(taustan_kirkkaus(peli), 0)
        peli.aja_kunnes(lambda: (suojattu(), peli.lue("V2_Pimea") == 0)[1], 400)
        peli.aja(2)
        self.assertLess(taustan_kirkkaus(peli), kirkkaana)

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
