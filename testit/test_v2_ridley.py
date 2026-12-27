"""Vaikeutettu Ridley: pimeä alku, tulisade, häntäloikka, laavan nousu, raivo ja kuolinkohtaus kesken uusien hyökkäysten."""
import unittest

from kierros import ammu_kunnes, kaada, poistu, siirra
from test_devmode import KUOLEMATON, VAIKEUS, kaynnista, odota_lista, pomolista, taisteluun
from v2apu import Pomotesti, ammukset, ammus, osoite, pomohuoneeseen

RIDLEY = 8
TASANNE = 0x19B                         # Samuksen korkeus tasanteella
SARAKKEET = [0x48 + 16 * n for n in range(9)]
LAAVA_ALHAALLA, LAAVA_YLHAALLA = 0x1B8, 0x1A2
RAIVORAJA = 9000
KARJUNTA = 0x59                         # ääniefektien kirjasto 2


def funktio(peli):
    return peli.lue("Ridley_function")


def takaseina(peli):
    """Huoneen takaseinän paletin 7 kirkkaus. Muissa paleteissa peli hehkuttaa laavan valoa himmennyksestä huolimatta."""
    varit = peli.lue_tavut(peli.osoite("Palettes") + 0xE0, 0x20)
    return sum(int.from_bytes(varit[i:i + 2], "little") >> siirto & 31 for i in range(0, 0x20, 2) for siirto in (0, 5, 10))


def nakyvia_vareja(peli):
    """Taustan paletin 2 värit, jotka eivät ole mustia."""
    varit = peli.lue_tavut(peli.osoite("Palettes") + 0x40, 0x20)
    return sum(varit[i:i + 2] != bytes(2) for i in range(0, 0x20, 2))


def liekit(peli, esirutiini):
    return [n for nimi in ("EnemyProjectile_V2Liekki", "EnemyProjectile_V2Palo") for n in ammukset(peli, nimi)
            if ammus(peli, n, "PreInstructions") == osoite(peli, esirutiini)]


class Alku(Pomotesti):
    vaikea = 1

    def setUp(self):
        self.peli = pomohuoneeseen(RIDLEY, self.vaikea)

    def kunnes_funktio(self, nimi, enintaan):
        self.kunnes(lambda: funktio(self.peli) == osoite(self.peli, nimi), enintaan)

    def taisteluun(self):
        self.kunnes(lambda: self.peli.lue("Ridley_fightMode") == 1, 420)
        siirra(self.peli, 0x80, TASANNE)


class KytkinPoisPaalta(Alku):
    vaikea = 0

    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 18000)
        self.taisteluun()
        self.kunnes(lambda: peli.lue("FX_BaseYPosition") == LAAVA_ALHAALLA, 400)
        for ruutu in range(1500):
            energia = peli.lue("Energy")
            peli.aja(1)
            if ruutu == 700:
                peli.kirjoita("Enemy_health", RAIVORAJA - 100)
            self.assertNotIn(energia - peli.lue("Energy"), (18, 37, 38, 50), "alkuperäinen vahinko on 15, 30 tai 40")
            peli.kirjoita("Energy", 1499)
            self.assertLess(funktio(peli), osoite(peli, "V2_RI_Init"))
            self.assertEqual(peli.lue("FX_BaseYPosition"), LAAVA_ALHAALLA)
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x0E), bytes(0x0E))

    def test_pomon_voi_kaataa(self):
        kaada(self.peli, RIDLEY)


class Esittely(Alku):
    def test_huone_on_musta_ja_hiljainen_kunnes_ridley_karjaisee(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 20000)
        valoisa = nakyvia_vareja(peli)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 90)
        self.kunnes_funktio("Function_Ridley_FadeInEye", 200)
        self.assertLess(nakyvia_vareja(peli), valoisa / 2)
        self.assertEqual(takaseina(peli), 0)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 1, 200)
        self.ruutu()
        self.assertGreaterEqual(nakyvia_vareja(peli), valoisa - 1)
        self.assertGreater(takaseina(peli), 0)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5, 60)


class Taistelu(Alku):
    def setUp(self):
        super().setUp()
        self.taisteluun()
        self.peli.kirjoita("V2_RI_Laava", 3000)                 # laava pysyy poissa, ellei testi muuta tätä

    def hyokkaykseen(self, vuoro):
        """vuoro: 0 = seuraava uusi hyökkäys on sade, 1 = loikka"""
        self.peli.kirjoita("V2_Hyokkays", vuoro)
        self.peli.kirjoita("V2_Askeleet", 9)
        self.peli.kirjoita("Ridley_function", osoite(self.peli, "Function_Ridley_DecideAction"))
        self.ruutu()

    def raivoon(self):
        self.peli.kirjoita("Enemy_health", RAIVORAJA - 100)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 200)

    def laavaan(self):
        self.kunnes(lambda: self.peli.lue("FX_BaseYPosition") == LAAVA_ALHAALLA, 400)
        self.peli.kirjoita("V2_RI_Laava", 1)
        self.kunnes(lambda: self.peli.lue("V2_RI_LaavaTila") == 1, 900)

    def kuole(self):
        """Kunto loppuu juuri nyt. Kuolinkohtauksen pitää päästä loppuun ja huoneesta ulos."""
        peli = self.peli
        peli.kirjoita("Enemy_health", 0)
        for ruutu in range(3000):
            self.ruutu()
            if peli.lue("BR_Pomo") > RIDLEY:
                break
        else:
            self.fail("Ridley ei kuollut: " + peli.tilanne())
        self.assertEqual(peli.lue("V2_Vaihe"), 3)
        self.assertEqual(peli.lue("V2_RI_Piilossa"), 0)
        self.assertEqual((peli.lue("V2_Pimea"), peli.lue("V2_ValoTaso"), peli.lue("V2_Hiljaisuus")), (0, 0, 0))
        self.assertFalse(liekit(peli, "V2_RI_LiekkiPalaa"))
        self.assertGreaterEqual(peli.lue("FX_BaseYPosition"), LAAVA_ALHAALLA, "laava ei jää ylös")
        peli.kirjoita("SamusInvincibilityTimer", 0)
        poistu(peli, RIDLEY)

    def test_sateessa_on_aukko_ja_se_vaihtuu(self):
        peli = self.peli
        self.hyokkaykseen(0)
        self.assertEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))
        self.assertGreater(peli.lue("V2_Pimea"), 30, "pimeys varoittaa")
        aukot = []
        for _ in range(2):
            self.kunnes(lambda: len(liekit(peli, "V2_RI_LiekkiRoikkuu")) == 6, 250)
            self.assertLess(peli.lue("Enemy_YPosition"), peli.lue("Layer1YPosition") - 0x40, "Ridley on laukausten ulottumattomissa")
            paikat = {ammus(peli, n, "XPositions") for n in liekit(peli, "V2_RI_LiekkiRoikkuu")}
            aukko = [n for n, x in enumerate(SARAKKEET) if x not in paikat]
            self.assertEqual(aukko, list(range(aukko[0], aukko[0] + 3)), "kolme vierekkäistä saraketta on vapaina")
            aukot.append(aukko[0])
            for _ in range(15):                                 # liekit roikkuvat ensin paikallaan
                self.assertTrue(liekit(peli, "V2_RI_LiekkiRoikkuu"))
                self.ruutu()
            self.kunnes(lambda: not liekit(peli, "V2_RI_LiekkiRoikkuu"), 60)
        self.assertNotEqual(*aukot)
        self.kunnes(lambda: funktio(peli) != osoite(peli, "V2_RI_F_Sade"), 200)
        self.kunnes(lambda: not liekit(peli, "V2_RI_LiekkiPutoaa"), 100)
        self.assertFalse(liekit(peli, "V2_RI_LiekkiPalaa"), "liekit jäävät palamaan vasta raivossa")

    def test_liekki_vie_energiaa_ja_aukossa_on_turvassa(self):
        """Gravity Suit on päällä. Ridley on sateen ajan poissa kuvasta, joten vain liekit voivat osua."""
        peli = self.peli
        self.hyokkaykseen(0)
        self.kunnes(lambda: len(liekit(peli, "V2_RI_LiekkiRoikkuu")) == 6, 250)
        alku = peli.tallenna()
        for turvassa in (False, True):
            with self.subTest(turvassa=turvassa):
                peli.lataa(alku)
                paikat = {ammus(peli, n, "XPositions") for n in liekit(peli, "V2_RI_LiekkiRoikkuu")}
                aukko = [x for x in SARAKKEET if x not in paikat]
                siirra(peli, aukko[1] if turvassa else sorted(paikat)[0], TASANNE, askel=0x100)
                peli.kirjoita("SamusInvincibilityTimer", 0)
                peli.kirjoita("Energy", 1000)
                self.kunnes_ilman_apua(lambda: not liekit(peli, "V2_RI_LiekkiPutoaa") and not liekit(peli, "V2_RI_LiekkiRoikkuu"))
                self.assertEqual(1000 - peli.lue("Energy"), 0 if turvassa else 22)

    def kunnes_ilman_apua(self, ehto, enintaan=150):
        """Kuin kunnes(), mutta Samukseen voi osua."""
        for _ in range(enintaan):
            self.peli.aja(1)
            if ehto():
                return
        self.fail("ei toteutunut: " + self.peli.tilanne())

    def test_lattialla_palavan_liekin_voi_ampua(self):
        peli = self.peli
        self.raivoon()
        self.kunnes(lambda: liekit(peli, "V2_RI_LiekkiPalaa"), 400)
        palo = liekit(peli, "V2_RI_LiekkiPalaa")[0]
        x = ammus(peli, palo, "XPositions")
        suunta, paikka = ("vasen", x + 0x28) if x > 0x80 else ("oikea", x - 0x28)
        for ruutu in range(60):                                 # itsestään palo sammuu 200 ruudussa
            siirra(peli, paikka, TASANNE, askel=0x100)
            self.ruutu(suunta, "l", *(("x",) if ruutu % 8 < 4 else ()))
            if palo not in liekit(peli, "V2_RI_LiekkiPalaa"):
                return
        self.fail("palo ei sammunut")

    def ridley_piiloon(self):
        """Sade on käynnissä, ja Ridley on ylhäällä poissa kuvasta."""
        self.hyokkaykseen(0)
        self.kunnes(lambda: self.kuvan_ylapuolella() > 0x40, 200)

    def kuvan_ylapuolella(self):
        return self.peli.lue("Layer1YPosition") - self.peli.lue("Enemy_YPosition")

    def test_palaa_sateesta_nakyviin_ennen_kuin_voi_osua(self):
        peli = self.peli
        self.ridley_piiloon()
        self.kunnes(lambda: peli.lue("Enemy_properties") & 0x100, 100)
        siirra(peli, 0x80, peli.lue("SamusYPosition"))
        self.kunnes(lambda: self.kuvan_ylapuolella() < 0x30, 500)       # jalat ja häntä tulevat kuvaan
        self.assertEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))
        self.assertFalse(peli.lue("Enemy_properties") & 0x100, "Ridley piirretään taas")
        self.kunnes(lambda: not ammukset(peli, "EnemyProjectile_V2Liekki"), 100)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        peli.kirjoita("Energy", 1499)
        for _ in range(50):
            peli.aja(1)
            self.assertEqual(peli.lue("Energy"), 1499)

    def test_sade_keskeytyy_kun_samus_nousee_ridleyn_luo(self):
        peli = self.peli
        self.ridley_piiloon()
        siirra(peli, 0x80, 0xF0)
        for _ in range(130):
            peli.kirjoita("SamusYPosition", 0xF0)
            self.ruutu()
        self.assertNotEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))

    def test_kuolee_poissa_kuvasta(self):
        self.ridley_piiloon()
        self.kuole()

    def test_tauko_kun_ridley_on_poissa_kuvasta(self):
        peli = self.peli
        self.ridley_piiloon()
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        self.kunnes(lambda: funktio(peli) != osoite(peli, "V2_RI_F_Sade"), 700)
        self.assertGreater(peli.lue("Enemy_YPosition"), 0x100)

    def test_loikan_vuoro_odottaa_kun_samus_on_korkealla(self):
        peli = self.peli
        siirra(peli, 0x80, 0x120)
        self.hyokkaykseen(1)
        self.assertNotEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))
        self.assertEqual((peli.lue("V2_Hyokkays"), peli.lue("V2_RI_Loikkia")), (1, 0))

    def test_loikka_kulkee_huoneen_yli_ja_sen_ali_mahtuu(self):
        peli = self.peli
        siirra(peli, 0x48, TASANNE)
        peli.kirjoita("Enemy_XPosition", 0x60)
        self.hyokkaykseen(1)
        self.kunnes_funktio("Function_Ridley_Pogo_WaitAtPosition", 120)
        self.ruutu()
        self.assertGreater(peli.lue("V2_Pimea"), 30, "pimeys varoittaa")
        paikat, laki, hanta = [], 0x200, peli.osoite("RidleyTail_YPosition") + 6 * 0x14
        edellinen = None
        for _ in range(500):
            if not peli.lue("V2_RI_Loikkia"):
                break
            self.ruutu()
            siirra(peli, 0xC8 if peli.lue("Enemy_XPosition") < 0x80 else 0x48, TASANNE, askel=16)
            nyt = funktio(peli)
            if nyt != edellinen and nyt == osoite(peli, "Function_Ridley_Pogo_Ascending"):
                paikat.append(peli.lue("Enemy_XPosition"))
            if nyt != edellinen and edellinen == osoite(peli, "Function_Ridley_Pogo_Ascending"):
                laki = min(laki, peli.lue(hanta))
            edellinen = nyt
        self.assertGreaterEqual(len(paikat), 3)
        self.assertGreater(max(paikat) - min(paikat), 0x40, "loikat vievät huoneen poikki")
        self.assertLess(laki + 14, TASANNE - 21, "hännän kärki nousee seisovan Samuksen pään yli")

    def test_laava_varoittaa_nousee_tasanteelle_ja_laskee(self):
        peli = self.peli
        self.laavaan()
        self.ruutu()                                            # tärinä alkaa varoituksen toisella ruudulla
        for _ in range(70):
            self.ruutu()
            self.assertEqual(peli.lue("FX_BaseYPosition"), LAAVA_ALHAALLA)
            self.assertTrue(peli.lue("EarthquakeTimer"), "maa tärisee")
        self.kunnes(lambda: peli.lue("FX_BaseYPosition") == LAAVA_YLHAALLA, 90)
        self.kunnes(lambda: peli.lue("FX_BaseYPosition") == LAAVA_ALHAALLA, 260)
        self.kunnes(lambda: peli.lue("V2_RI_LaavaTila") == 0, 100)
        self.assertGreater(peli.lue("V2_RI_Laava"), 600, "seuraavaan nousuun on aikaa")

    def test_laava_ja_valo_etenevat_osumien_aikana(self):
        """Osuman vilkkuessa peli ajaa pomolle eri rutiinin. Jatkuva ampuminen ei saa pysäyttää laavaa eikä jättää huonetta mustaksi."""
        peli = self.peli
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        peli.kirjoita("V2_Pimea", 60)
        laava = peli.lue("V2_RI_Laava")
        for _ in range(40):
            peli.kirjoita("Enemy_flashTimer", 8)
            peli.kirjoita("Enemy_AI", peli.lue("Enemy_AI") | 2)
            self.ruutu()
        self.assertEqual((peli.lue("V2_Pimea"), laava - peli.lue("V2_RI_Laava")), (20, 40))

    def test_laava_ei_vie_kaikkea_energiaa(self):
        """Laavan yläpuolelle pääsee hypyillä. Paikallaankin seisova menettää vain osan energiastaan."""
        peli = self.peli
        self.laavaan()
        peli.kirjoita("Energy", 1499)
        menetys = 0
        while peli.lue("V2_RI_LaavaTila"):
            siirra(peli, 0x80, TASANNE)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.kirjoita("Enemy_XPosition", 0x40)
            energia = peli.lue("Energy")
            peli.aja(1)
            menetys += max(0, energia - peli.lue("Energy"))
        self.assertLess(menetys, 200)

    def test_raivo_alkaa_pimeydella_ja_sateella_ja_liekit_jaavat_palamaan(self):
        peli = self.peli
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 100)
        valo = takaseina(peli)
        self.raivoon()
        self.assertEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))
        self.kunnes(lambda: liekit(peli, "V2_RI_LiekkiPalaa"), 260)
        palava = liekit(peli, "V2_RI_LiekkiPalaa")[0]
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5 and not peli.lue("V2_Pimea"), 260)
        self.assertLess(takaseina(peli), valo)
        self.assertGreater(takaseina(peli), 0)
        self.kunnes(lambda: palava not in liekit(peli, "V2_RI_LiekkiPalaa"), 260)

    def test_varoituksesta_kuuluu_karjunta(self):
        self.peli.kirjoita("V2_Hyokkays", 0)
        self.peli.kirjoita("V2_Askeleet", 9)
        self.peli.kirjoita("Ridley_function", osoite(self.peli, "Function_Ridley_DecideAction"))
        self.assertIn(KARJUNTA, self.aanet(2, 3))

    def test_raivo_keskeyttaa_loikan_ja_laskee_laavan(self):
        peli = self.peli
        self.laavaan()
        self.hyokkaykseen(1)
        self.assertNotEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))
        self.raivoon()
        self.assertEqual(funktio(peli), osoite(peli, "V2_RI_F_Sade"))
        self.assertEqual(peli.lue("V2_RI_LaavaTila"), 2)
        self.kunnes(lambda: peli.lue("FX_BaseYPosition") >= LAAVA_ALHAALLA, 300)

    def test_loikan_jalki_palaa_raivossa(self):
        peli = self.peli
        self.raivoon()
        self.kunnes(lambda: funktio(peli) != osoite(peli, "V2_RI_F_Sade"), 700)
        self.hyokkaykseen(1)
        self.kunnes(lambda: ammukset(peli, "EnemyProjectile_V2Palo"), 300)

    def test_huone_pimenee_ennen_syoksya(self):
        peli = self.peli
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        peli.kirjoita("V2_Askeleet", 0)
        peli.kirjoita("Ridley_function", osoite(peli, "Function_Ridley_Action_Swoop"))
        for _ in range(8):
            self.ruutu()
        self.assertGreater(peli.lue("V2_Pimea"), 0)

    def test_loikat_loppuvat(self):
        pomppu = {osoite(self.peli, f"Function_Ridley_{nimi}")
                  for nimi in ("Action_Pogo_FlyToPosition", "Pogo_WaitAtPosition", "Pogo_Ascending", "Pogo_Descending")}
        self.hyokkaykseen(1)
        self.kunnes(lambda: self.peli.lue("V2_RI_Loikkia"), 200)
        self.kunnes(lambda: not self.peli.lue("V2_RI_Loikkia"), 500)
        self.kunnes(lambda: funktio(self.peli) not in pomppu, 60)

    def liekit_katoavat_kuollessa(self, esirutiini, enintaan):
        peli = self.peli
        peli.kirjoita("Enemy_health", 0)
        for ruutu in range(260):
            self.ruutu()
            if ruutu >= enintaan:
                self.assertFalse(liekit(peli, esirutiini), ruutu)

    def test_sade_loppuu_kuollessa(self):
        self.hyokkaykseen(0)
        self.kunnes(lambda: liekit(self.peli, "V2_RI_LiekkiRoikkuu"), 200)
        self.liekit_katoavat_kuollessa("V2_RI_LiekkiRoikkuu", 60)

    def test_palot_sammuvat_kuollessa(self):
        self.raivoon()
        self.kunnes(lambda: len(liekit(self.peli, "V2_RI_LiekkiPalaa")) >= 2, 400)
        self.liekit_katoavat_kuollessa("V2_RI_LiekkiPalaa", 5)

    def test_kuolee_kesken_sateen(self):
        self.hyokkaykseen(0)
        self.kunnes(lambda: liekit(self.peli, "V2_RI_LiekkiRoikkuu"), 200)
        self.kuole()

    def test_kuolee_kesken_loikan(self):
        self.raivoon()
        self.kunnes(lambda: funktio(self.peli) != osoite(self.peli, "V2_RI_F_Sade"), 700)
        self.hyokkaykseen(1)
        self.kunnes_funktio("Function_Ridley_Pogo_Ascending", 300)
        self.kuole()

    def test_kuolee_laavan_ollessa_ylhaalla(self):
        self.laavaan()
        self.kunnes(lambda: self.peli.lue("FX_BaseYPosition") == LAAVA_YLHAALLA, 200)
        self.kuole()

    def test_kuolee_raivon_alun_pimeydessa_pitaessaan_samusta(self):
        peli = self.peli
        self.kunnes(lambda: peli.lue("Ridley_holdingSamus"), 2500)
        peli.kirjoita("Enemy_health", RAIVORAJA - 100)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 300)
        self.assertFalse(peli.lue("Ridley_holdingSamus"), "raivo ei ala otteen aikana")
        self.kunnes(lambda: peli.lue("Ridley_holdingSamus"), 4000)
        self.kuole()

    def test_voitto_ilman_ammuksia(self):
        """Ladattu säde riittää: pomon kunto laskee joka osumalla loppuun asti."""
        peli = self.peli
        for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
            peli.kirjoita(nimi, 0)
        kunto = peli.lue("Enemy_health")
        self.assertGreater(kunto, 1000)
        ammu_kunnes(peli, lambda: peli.lue("Enemy_health") == 0, ohjuksilla=False)
        self.kuole()


class Devmode(unittest.TestCase):
    def test_select_vie_listaan_kun_ridley_on_poissa_kuvasta(self):
        peli = pomolista()
        taisteluun(peli, RIDLEY, VAIKEUS, KUOLEMATON)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 1, 1500)
        peli.kirjoita("V2_Hyokkays", 0)
        peli.kirjoita("V2_Askeleet", 9)
        peli.kirjoita("Ridley_function", osoite(peli, "Function_Ridley_DecideAction"))
        peli.aja_kunnes(lambda: peli.lue("Enemy_YPosition") < peli.lue("Layer1YPosition") - 0x40
                        and funktio(peli) == osoite(peli, "V2_RI_F_Sade"), 300)
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        peli.paina("select")
        odota_lista(peli)
        kaynnista(peli)                                             # taistelu alkaa alusta kuten aina
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 1, 1500)
        self.assertEqual(peli.lue("Enemy_health"), 20000)


if __name__ == "__main__":
    unittest.main()
