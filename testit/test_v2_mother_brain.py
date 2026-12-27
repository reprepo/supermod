"""Vaikeutettu Mother Brain: pimeä nousu, kiertävät renkaat, pyyhkäisevä säde, happoaukot, raivo ja koko taistelu voittoon."""
import unittest

from kierros import (MOTHER_BRAIN, ammu_kunnes, mother_brainin_sateeseen, mother_brainin_toiseen_vaiheeseen, odota_funktiota, poistu,
                     siirra, viimeistele_mother_brain)
from test_devmode import KUOLEMATON, RAIVO, VAIKEUS, pomolista, taisteluun
from v2apu import Pomotesti, ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

LATTIALLA = 0xC3                        # Samuksen korkeus lattialla
RAIVORAJA = 9000
HAPPO = 0x321
SARAKKEET = range(5, 15)                # lattian lohkot, jotka voivat aueta
RENGAS = "V2_MB_Ammus_Rengas"
RENKAAN_AANI = 0x17                     # ääniefektien kirjasto 3
VAROITUS_AANI, SATEEN_AANI = 0x63, 0x71 # kirjasto 2
RENKAITA, VALI = 6, 24                  # renkaiden lähtöjen väli ruutuina


def toinen_vaihe(peli):
    mother_brainin_toiseen_vaiheeseen(peli)
    siirra(peli, 0xB0, LATTIALLA)


def paan_kunto(peli):
    return peli.osoite("Enemy_health") + 0x40


def lattia(peli):
    return [peli.lue(peli.osoite("LevelData") + 2 * (13 * 64 + x)) for x in SARAKKEET]


def happoa(peli):
    return [x for x, lohko in zip(SARAKKEET, lattia(peli)) if lohko & 0x3FF == HAPPO]


class Taistelu(Pomotesti):
    vaikea = 1

    def setUp(self):
        self.peli = pomohuoneeseen(MOTHER_BRAIN, self.vaikea)
        toinen_vaihe(self.peli)
        self.peli.kirjoita("V2_MB_Lattia", 3000)                # aukkoja ei tule, ellei testi muuta tätä

    def ruutu(self, *napit, suojassa=True):
        """Yksi ruutu. Palauttaa Samuksen menettämän energian. Suojassa Samus ei lennä osumista."""
        peli = self.peli
        peli.kirjoita("Energy", 1499)
        peli.kirjoita("SamusInvincibilityTimer", 0x60 if suojassa else 0)
        peli.aja(1, *napit)
        return 1499 - peli.lue("Energy")

    def funktio(self):
        return self.peli.lue("MotherBrainBody_function")

    def hyokkaykseen(self, nimi):
        """Seuraava uusi hyökkäys on Renkaat tai Sade."""
        self.peli.kirjoita("V2_Hyokkays", 1 if nimi == "Renkaat" else 0)
        self.peli.kirjoita("V2_Askeleet", 9)
        self.kunnes(lambda: self.funktio() == osoite(self.peli, "V2_MB_F_" + nimi), 900)

    def raivoon(self):
        self.peli.kirjoita(paan_kunto(self.peli), RAIVORAJA - 100)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 10)

    def ilman_muita_ammuksia(self):
        """Poistaa alkuperäisten hyökkäysten jäljet, jotta mitattu vahinko on uuden hyökkäyksen."""
        for n in set(range(18)) - set(ammukset(self.peli, RENGAS)):
            self.peli.kirjoita(self.peli.osoite("EnemyProjectile_ID") + 2 * n, 0)
        self.peli.kirjoita("MotherBrainBody_bombCounter", 0)


class KytkinPoisPaalta(Taistelu):
    vaikea = 0

    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = self.peli
        self.assertEqual(peli.lue(paan_kunto(peli)), 18000)
        peli.kirjoita("V2_MB_Lattia", 0)
        ennen = lattia(peli)
        omat = range(osoite(peli, "V2_MB_Init"), 0x10000)
        for ruutu in range(1500):
            if ruutu == 700:
                peli.kirjoita(paan_kunto(peli), 4000)
            # 200 = kaksi punaisen säteen palaa samalla ruudulla: peli tarkistaa suoja-ajan vain kerran ennen kaikkia ammuksia ($A0:98A4)
            self.assertIn(self.ruutu(suojassa=False), (0, 5, 15, 20, 30, 40, 100, 200), "alkuperäiset vahingot")
            self.assertNotIn(self.funktio(), omat)
        self.assertEqual(lattia(peli), ennen)
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x0E), bytes(0x0E))
        self.assertEqual(peli.lue(peli.osoite("TileTable") + 8 * HAPPO), 0x3466, "huoneen oma lohko ei vaihdu")


class Lasissa(unittest.TestCase):
    def test_osuma_sammuttaa_huoneen_ja_pomo_nousee_pimeassa(self):
        peli = pomohuoneeseen(MOTHER_BRAIN, 1)
        siirra(peli, 0xD0, 0x8B, askel=8)
        valo = taustan_kirkkaus(peli)
        peli.kirjoita(peli.osoite("Enemy_flashTimer") + 0x40, 0x0D)
        peli.aja(2)
        self.assertLess(taustan_kirkkaus(peli), valo)
        peli.aja(30)
        self.assertEqual(peli.lue("V2_Pimea"), 0)
        peli.kirjoita("SRAMMirror_Event", peli.lue("SRAMMirror_Event") | 4)
        peli.kirjoita(paan_kunto(peli), 0)
        odota_funktiota(peli, "MotherBrainBody_function", "Function_MotherBrainBody_FakeDeath_Ascent_RaiseMotherBrain")
        self.assertTrue(peli.lue("V2_Pimea"))
        pimea = taustan_kirkkaus(peli)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 1, 900)
        peli.aja(2)
        self.assertGreater(taustan_kirkkaus(peli), pimea)
        self.assertEqual(peli.lue(paan_kunto(peli)), 20000)


def kiertavat(peli):
    """Renkaat, jotka eivät ole vielä lähteneet."""
    return [n for n in ammukset(peli, RENGAS) if ammus(peli, n, "Var0")]


class Renkaat(Taistelu):
    def renkaat(self, x):
        siirra(self.peli, x, LATTIALLA)
        self.hyokkaykseen("Renkaat")
        self.ilman_muita_ammuksia()
        siirra(self.peli, x, LATTIALLA)

    def kesken(self):
        return self.funktio() == osoite(self.peli, "V2_MB_F_Renkaat") or ammukset(self.peli, RENGAS)

    def test_renkaat_kiertavat_paata_pimeassa_ja_lahtevat_yksi_kerrallaan_samasta_paikasta(self):
        peli = self.peli
        self.renkaat(0xB0)
        self.assertEqual(len(kiertavat(peli)), RENKAITA)
        lahdot, paikat = [], []
        for ruutu in range(240):
            ennen = kiertavat(peli)
            self.ruutu()
            lahti = set(ennen) - set(kiertavat(peli))
            if not lahdot and not lahti:
                self.assertTrue(peli.lue("V2_Pimea"), "huone on pimeä, kunnes ensimmäinen lähtee")
            for n in kiertavat(peli):
                dx = ammus(peli, n, "XPositions") - peli.lue(peli.osoite("Enemy_XPosition") + 0x40)
                dy = ammus(peli, n, "YPositions") - peli.lue(peli.osoite("Enemy_YPosition") + 0x40)
                self.assertAlmostEqual((dx * dx + dy * dy) ** 0.5, 40, delta=3)
            for n in lahti:
                lahdot.append(ruutu)
                paikat.append((ammus(peli, n, "XPositions"), ammus(peli, n, "YPositions")))
        self.assertEqual([b - a for a, b in zip(lahdot, lahdot[1:])], [VALI] * (RENKAITA - 1))
        self.assertGreater(lahdot[0], 40)
        for koordinaatti in zip(*paikat):
            self.assertLessEqual(max(koordinaatti) - min(koordinaatti), 2)
        self.assertFalse(self.kesken())

    def test_suunta_lukittuu_lahtiessa(self):
        peli = self.peli
        self.renkaat(0xD0)
        self.kunnes(lambda: len(kiertavat(peli)) == RENKAITA - 1, 70)
        rengas, = set(ammukset(peli, RENGAS)) - set(kiertavat(peli))
        nopeus = ammus(peli, rengas, "XVelocity"), ammus(peli, rengas, "YVelocity")
        peli.kirjoita("SamusXPosition", 0x78)
        for _ in range(10):
            self.ruutu()
            self.assertEqual((ammus(peli, rengas, "XVelocity"), ammus(peli, rengas, "YVelocity")), nopeus)
        self.kunnes(lambda: len(kiertavat(peli)) == RENKAITA - 2, VALI)
        toinen, = set(ammukset(peli, RENGAS)) - set(kiertavat(peli)) - {rengas}
        self.assertLess(etumerkilla(ammus(peli, toinen, "XVelocity")), nopeus[0], "seuraava tähtää uuteen paikkaan")

    def test_rengas_lahtee_aanen_kanssa_kohti_samusta(self):
        peli = self.peli
        alku = peli.tallenna()
        for x in (0x78, 0xD0):
            with self.subTest(x=x):
                peli.lataa(alku)
                self.renkaat(x)
                self.kunnes(lambda: len(kiertavat(peli)) == RENKAITA - 1, 70)
                self.assertIn(RENKAAN_AANI, self.aanet(3, VALI))        # seuraava rengas lähtee
                rengas = max(set(ammukset(peli, RENGAS)) - set(kiertavat(peli)), key=lambda n: -ammus(peli, n, "YPositions"))
                vx, vy = (etumerkilla(ammus(peli, rengas, f"{k}Velocity")) for k in "XY")
                dx, dy = (peli.lue(f"Samus{k}Position") - ammus(peli, rengas, f"{k}Positions") for k in "XY")
                self.assertGreater(vy, 0)
                self.assertAlmostEqual(vx / vy, dx / dy, delta=0.25)

    def test_osuu_paikallaan_seisovaan_ja_kaikki_voi_vaistaa_kavelemalla(self):
        ennen = self.peli.tallenna()
        for x, suunta in ((0x78, "oikea"), (0x98, "vasen"), (0xB0, "vasen"), (0xD0, "vasen")):
            with self.subTest(x=x):
                self.peli.lataa(ennen)
                self.renkaat(x)
                alku = self.peli.tallenna()
                self.assertGreater(sum(self.ruutu(suojassa=False) for _ in range(120)), 0)
                self.peli.lataa(alku)
                vahinko, ruutu = 0, 0
                while self.kesken():
                    if ruutu < 50:
                        napit = ()
                    else:
                        kaannos = (ruutu - 50) // 24 % 2
                        napit = (("vasen", "oikea")[kaannos ^ (suunta == "oikea")],)
                    vahinko += self.ruutu(*napit, suojassa=False)
                    ruutu += 1
                self.assertEqual(vahinko, 0)

    def test_kiertavaan_renkaaseen_ei_saa_hypata(self):
        peli = self.peli
        self.renkaat(0xB0)
        self.kunnes(lambda: not self.peli.lue("V2_MB_Kesken") or len(kiertavat(peli)) == RENKAITA - 1, 70)
        n = kiertavat(peli)[0]
        peli.kirjoita("SamusXPosition", ammus(peli, n, "XPositions"))
        peli.kirjoita("SamusYPosition", ammus(peli, n, "YPositions"))
        self.assertGreater(self.ruutu(suojassa=False), 0)
        self.assertNotIn(n, ammukset(peli, RENGAS))

    def test_kiertavat_katoavat_kun_hyokkays_keskeytyy(self):
        peli = self.peli
        self.renkaat(0xB0)
        self.kunnes(lambda: len(kiertavat(peli)) == RENKAITA - 1, 70)
        peli.kirjoita("V2_MB_Kesken", 0)
        self.ruutu()
        self.assertEqual(len(ammukset(peli, RENGAS)), 1, "jo lähtenyt rengas lentää loppuun")

    def test_renkaat_eivat_hidasta(self):
        """Säde joka 24. ruutu: nopeampi naputtelu hidastaa huonetta myös tavallisessa pelissä."""
        peli = self.peli
        self.renkaat(0xB0)
        hitaita, ennen = 0, peli.lue("NMI_FrameCounter")
        for ruutu in range(150):
            self.ruutu("ylos", *(("x",) if ruutu % 24 < 4 else ()))
            nyt = peli.lue("NMI_FrameCounter")
            hitaita += nyt == ennen
            ennen = nyt
        self.assertLessEqual(hitaita, 30)

    def test_raivossa_pommi_lahtee_renkaiden_kanssa(self):
        self.raivoon()
        self.renkaat(0xB0)
        self.kunnes(lambda: ammukset(self.peli, "EnemyProjectile_MotherBrainBomb"), 70)
        self.assertEqual(len(kiertavat(self.peli)), RENKAITA - 1)


class Sade(Taistelu):
    def sade(self, x):
        """Säteen varoitus on juuri alkanut ja Samus on kohdassa x."""
        siirra(self.peli, x, LATTIALLA)
        self.hyokkaykseen("Sade")
        self.kunnes(lambda: self.peli.lue("V2_MB_SadePaalla") == 1, 300)
        self.ilman_muita_ammuksia()                             # myös varoituksen pisteet: ne eivät satu
        siirra(self.peli, x, LATTIALLA)

    def test_varoitus_nakyy_ja_sade_osuu_samalle_puolelle_jaavaan(self):
        for x, puoli in ((0x70, 0), (0xD8, 1)):
            with self.subTest(x=x):
                siirra(self.peli, x, LATTIALLA)
                self.hyokkaykseen("Sade")
                self.kunnes(lambda: self.peli.lue("V2_MB_SadePaalla") == 1, 300)
                self.assertEqual(self.peli.lue("V2_MB_SadePuoli"), puoli)
                self.assertTrue(self.peli.lue("V2_Pimea"))
                self.kunnes(lambda: len(ammukset(self.peli, "V2_MB_Ammus_Sade")) >= 6, 8)      # palat syntyvät yksi kerrallaan
                vahinko = 0
                for ruutu in range(105):
                    nyt = self.ruutu(suojassa=False)
                    if ruutu < 40 and not ammukset(self.peli, "EnemyProjectile_MotherBrainBomb"):
                        self.assertEqual(nyt, 0, "pisteviiva ei satu")
                    vahinko = max(vahinko, nyt)
                self.assertGreaterEqual(vahinko, 75)
                self.kunnes(lambda: self.funktio() != osoite(self.peli, "V2_MB_F_Sade"), 100)
                self.assertFalse(ammukset(self.peli, "V2_MB_Ammus_Sade"))

    def test_varoituksesta_ja_sateesta_kuuluu_aani(self):
        self.peli.kirjoita("V2_Hyokkays", 0)
        self.peli.kirjoita("V2_Askeleet", 9)
        kuultu = set()
        for _ in range(60):
            kuultu |= self.aanet(2, 20)
            if self.peli.lue("V2_MB_SadePaalla") == 2:          # säde palaa
                break
        self.assertLessEqual({VAROITUS_AANI, SATEEN_AANI}, kuultu)

    def test_toinen_puoli_on_turvassa_ja_sinne_ehtii(self):
        for x, suunta, turva in ((0x68, "oikea", 0xBC), (0xE0, "vasen", 0x90)):
            with self.subTest(x=x):
                siirra(self.peli, x, LATTIALLA)
                self.hyokkaykseen("Sade")
                self.kunnes(lambda: self.peli.lue("V2_MB_SadePaalla") == 1, 300)
                perilla = lambda: (self.peli.lue("SamusXPosition") - turva) * (1 if suunta == "oikea" else -1) >= 0
                for _ in range(130):
                    osuma = self.ruutu(*(() if perilla() else (suunta, "b")), suojassa=False)
                    self.assertLess(osuma, 75, "säde osui")
                self.assertTrue(perilla())

    def test_varoitus_alkaa_suusta_ja_sade_syttyy_pisteiden_kohdalle(self):
        def paikat():
            return [(ammus(self.peli, n, "XPositions"), ammus(self.peli, n, "YPositions"))
                    for n in ammukset(self.peli, "V2_MB_Ammus_Sade")]
        alku = self.peli.tallenna()
        for x in (0x70, 0xC0):
            with self.subTest(x=x):
                self.peli.lataa(alku)
                self.sade(x)
                suu = self.peli.lue("V2_MB_SadeAlkuX"), self.peli.lue("V2_MB_SadeAlkuY")
                self.kunnes(lambda: len(paikat()) == 9, 15)
                pisteet = paikat()
                self.assertIn(suu, pisteet)
                self.kunnes(lambda: self.peli.lue("V2_MB_SadePaalla") == 2, 60)
                self.ruutu()
                sade = paikat()
                self.assertEqual(len(sade), 8, "suun piste ei muutu säteeksi")
                pisteet.remove(suu)
                for piste, pala in zip(sorted(pisteet), sorted(sade)):
                    self.assertLess(abs(piste[0] - pala[0]), 6)
                    self.assertEqual(piste[1], pala[1])

    def test_raivossa_sade_palaa_toiselta_puolelta(self):
        self.raivoon()
        self.hyokkaykseen("Sade")
        puolet = []
        for _ in range(600):
            self.ruutu()
            if self.peli.lue("V2_MB_SadePaalla") == 2 and self.peli.lue("V2_MB_SadePuoli") not in puolet:
                puolet.append(self.peli.lue("V2_MB_SadePuoli"))
            if self.funktio() != osoite(self.peli, "V2_MB_F_Sade"):
                break
        self.assertEqual(sorted(puolet), [0, 1])


class Lattia(Taistelu):
    def test_aukko_varoittaa_polttaa_ja_sulkeutuu(self):
        peli = self.peli
        ennen = lattia(peli)
        siirra(peli, 0xB0, LATTIALLA)
        peli.kirjoita("V2_MB_Lattia", 1)
        for _ in range(70):
            self.ruutu()
            self.assertFalse(happoa(peli), "lohkot hehkuvat ensin")
        self.assertNotEqual(lattia(peli), ennen)
        self.kunnes(lambda: happoa(peli) == [10, 11, 12], 30)
        siirra(peli, 0xB0, LATTIALLA)
        self.assertGreater(sum(self.ruutu() for _ in range(30)), 5)
        siirra(peli, 0x70, LATTIALLA)
        self.assertEqual(sum(self.ruutu() for _ in range(20)), 0, "ehjä lattia ei polta")
        self.kunnes(lambda: lattia(peli) == ennen, 200)
        self.assertGreater(peli.lue("V2_MB_Lattia"), 300, "seuraavaan aukkoon on aikaa")

    def test_happo_polttaa_tasan_aukon_leveydelta(self):
        peli = self.peli
        siirra(peli, 0xB0, LATTIALLA)
        peli.kirjoita("V2_MB_Lattia", 1)
        self.kunnes(lambda: happoa(peli) == [10, 11, 12], 110)
        auki = peli.tallenna()
        for x, polttaa in ((0x98, False), (0x9F, False), (0xA0, True), (0xA8, True), (0xC7, True), (0xCF, True), (0xD0, False)):
            with self.subTest(x=hex(x)):
                peli.lataa(auki)
                self.ilman_muita_ammuksia()
                vahinko = 0
                for _ in range(12):
                    peli.kirjoita("SamusXPosition", x)
                    peli.kirjoita("SamusYPosition", LATTIALLA)
                    vahinko += self.ruutu()
                self.assertEqual(vahinko > 0, polttaa)

    def aukon_kuva(self, lohko):
        """Lohkon laatat näyttömuistissa: ylempi puolikas ja alemman puolikkaan kaksi laattaa."""
        maarat = [self.peli.lue(self.peli.osoite("TileTable") + 8 * lohko + 2 * n) for n in range(4)]
        vram = bytes(self.peli.vram())
        return maarat, [vram[32 * (laatta & 0x3FF):][:32] for laatta in maarat]

    def test_aukossa_on_huoneen_oma_happo_lattian_tasalla(self):
        peli = self.peli
        siirra(peli, 0x60, LATTIALLA)
        peli.kirjoita("V2_MB_Lattia", 1)
        self.kunnes(lambda: happoa(peli), 110)
        omat, huoneen = set(), set()
        for _ in range(60):
            self.ruutu()
            maarat, laatat = self.aukon_kuva(HAPPO)
            self.assertEqual(maarat[:2], [0x338, 0x338], "ylempi puolikas on tyhjä: lattian pinta on lohkon puolivälissä")
            for maara, laatta in zip(maarat[2:], laatat[2:]):
                self.assertEqual(maara & 0x1C00, 0, "paletti 0 on sama kuin hapolla eikä himmene")
                self.assertEqual(laatta[:2] + laatta[16:], bytes(18), "pinta on pikselin lattian alapuolella")
            omat.add(tuple(laatta[2:16] for laatta in laatat[2:]))
            vram = bytes(peli.vram())                           # huoneen happo liikkuu edelleen kuvan alapuolella
            huoneen.add(tuple(vram[2 * 0x4280 + 16 * n:][:14] for n in (0, 1)))
        self.assertEqual(len(omat), 5)
        self.assertEqual(omat, huoneen)

    def test_hehku_on_samalla_tasolla_ja_tummempi_kuin_happo(self):
        self.peli.kirjoita("V2_MB_Lattia", 1)
        self.kunnes(lambda: self.peli.lue("V2_MB_LattiaAuki") == 200, 60)
        hehkun_maarat, hehku = self.aukon_kuva(HAPPO - 1)
        _, happo = self.aukon_kuva(HAPPO)
        self.assertEqual(hehkun_maarat[:2], [0x338, 0x338])
        for tumma, kirkas in zip(hehku[2:], happo[2:]):
            self.assertEqual(tumma[:2] + tumma[16:], bytes(18))
            for n in range(2, 16, 2):
                self.assertEqual(tumma[n:n + 2], bytes((kirkas[n + 1], kirkas[n] | kirkas[n + 1])))

    def test_tauko_ei_vaihda_hapon_kuvaa(self):
        """Tauon jälkeen peli lataa huoneen omat laatat uudestaan."""
        peli = self.peli
        peli.kirjoita("V2_MB_Lattia", 1)
        self.kunnes(lambda: happoa(peli), 110)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.paina("start", pohjassa=12)
        peli.aja_pelitilaan(8)
        self.ruutu()
        self.assertTrue(happoa(peli))
        for laatta in self.aukon_kuva(HAPPO)[1][2:]:
            self.assertEqual(laatta[:2] + laatta[16:], bytes(18))
            self.assertTrue(all(laatta[n] | laatta[n + 1] for n in range(2, 16, 2)))

    def test_happo_polttaa_vasta_lattian_korkeudella(self):
        peli = self.peli
        siirra(peli, 0xB0, LATTIALLA)
        peli.kirjoita("V2_MB_Lattia", 1)
        self.kunnes(lambda: happoa(peli) == [10, 11, 12], 110)
        self.ilman_muita_ammuksia()
        auki = peli.tallenna()
        for korkeus, polttaa in ((LATTIALLA - 8, False), (LATTIALLA - 3, False), (LATTIALLA, True)):
            with self.subTest(korkeus=hex(korkeus)):
                peli.lataa(auki)
                vahinko = 0
                for _ in range(12):
                    peli.kirjoita("SamusYSpeed", 0)
                    peli.kirjoita("SamusYPosition", korkeus)
                    vahinko += self.ruutu()
                self.assertEqual(vahinko > 0, polttaa)

    def test_aukko_pysyy_lattialla_seinan_vieressa(self):
        peli = self.peli
        for x in (0x28, 0xF0):
            with self.subTest(x=x):
                siirra(peli, x, LATTIALLA)
                koko_rivi = lambda: [peli.lue(peli.osoite("LevelData") + 2 * (13 * 64 + n)) & 0x3FF for n in range(16)]
                ennen = koko_rivi()
                peli.kirjoita("V2_MB_Lattia", 1)
                self.kunnes(lambda: len(happoa(peli)) == 3, 700)
                muuttuneet = [n for n, (a, b) in enumerate(zip(ennen, koko_rivi())) if a != b]
                self.assertEqual(muuttuneet, happoa(peli))
                self.kunnes(lambda: not peli.lue("V2_MB_LattiaAuki"), 300)

    def test_raivossa_aukkoja_on_kaksi_ja_turvapaikka_jaa(self):
        peli = self.peli
        self.raivoon()
        self.kunnes(lambda: self.funktio() != osoite(peli, "V2_MB_F_Sade") and not peli.lue("V2_MB_SadePaalla"), 600)
        for x in (0x58, 0x90, 0xE0):
            with self.subTest(x=x):
                siirra(peli, x, LATTIALLA)
                peli.kirjoita("V2_MB_Lattia", 1)
                self.kunnes(lambda: len(happoa(peli)) >= 5, 700)            # lohkot aukeavat yksi kerrallaan
                self.assertGreaterEqual(len(set(SARAKKEET) - set(happoa(peli))), 4)
                self.kunnes(lambda: not peli.lue("V2_MB_LattiaAuki"), 300)


class Raivo(Taistelu):
    def test_huone_pimenee_ja_musiikki_vaikenee(self):
        peli = self.peli
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        valo = taustan_kirkkaus(peli)
        self.raivoon()
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 60)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5, 250)
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 300)
        self.assertLess(taustan_kirkkaus(peli), valo)


class Keskeytys(Taistelu):
    """Tauko ja X-Ray kesken uuden hyökkäyksen: hyökkäys jatkuu loppuun, eikä mitään jää jäljelle."""

    def uhkaan(self, uhka):
        if uhka == "lattia":
            self.peli.kirjoita("V2_MB_Lattia", 1)
            self.kunnes(lambda: happoa(self.peli), 200)
        else:
            self.hyokkaykseen(uhka)
            self.kunnes(lambda: ammukset(self.peli, RENGAS if uhka == "Renkaat" else "V2_MB_Ammus_Sade"), 200)

    def tarkista_loppuu(self, ennen):
        peli = self.peli
        self.kunnes(lambda: self.funktio() not in (osoite(peli, "V2_MB_F_Renkaat"), osoite(peli, "V2_MB_F_Sade")), 500)
        self.kunnes(lambda: lattia(peli) == ennen and not peli.lue("V2_MB_LattiaAuki"), 400)
        self.kunnes(lambda: not ammukset(peli, "V2_MB_Ammus_Sade"), 5)
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 300)

    def keskeyta_jokainen(self, keskeytys):
        alku = self.peli.tallenna()
        for uhka in ("Renkaat", "Sade", "lattia"):
            with self.subTest(uhka=uhka):
                self.peli.lataa(alku)
                ennen = lattia(self.peli)
                self.uhkaan(uhka)
                keskeytys()
                self.tarkista_loppuu(ennen)

    def test_tauko(self):
        def tauko():
            self.peli.paina("start")
            self.peli.aja_pelitilaan(0x0F)
            self.peli.aja(30)
            self.peli.paina("start", pohjassa=12)
            self.peli.aja_pelitilaan(8)
        self.keskeyta_jokainen(tauko)

    def test_xray(self):
        def xray():
            peli = self.peli
            peli.kirjoita("SelectedHUDItem", 5)
            pysahtyi = False
            for _ in range(60):
                self.ruutu("b", "vasen")
                self.ruutu("b")
                pysahtyi |= bool(peli.lue("TimeIsFrozenFlag"))
            self.assertTrue(pysahtyi, "X-Ray pysäytti ajan")
            peli.kirjoita("SelectedHUDItem", 0)
            self.kunnes(lambda: not peli.lue("TimeIsFrozenFlag"), 120)
        self.keskeyta_jokainen(xray)


class Loppu(Taistelu):
    def tarkista_sade_alkaa(self):
        """Toisen vaiheen kunto loppuu juuri nyt. Sateenkaarisäteen pitää alkaa eikä omista uhista saa jäädä mitään."""
        peli = self.peli
        peli.kirjoita(paan_kunto(peli), 0)
        self.kunnes(lambda: self.funktio() == osoite(peli, "Function_MBBody_Phase2_FiringRainbowBeam_StartDrainingSamus"), 1500)
        self.assertFalse(ammukset(peli, "V2_MB_Ammus_Sade"))
        self.assertFalse(happoa(peli))

    def test_kunto_loppuu_kesken_sateen(self):
        self.raivoon()
        self.hyokkaykseen("Sade")
        self.kunnes(lambda: self.peli.lue("V2_MB_SadePaalla") == 2, 300)
        self.tarkista_sade_alkaa()

    def test_kunto_loppuu_renkaiden_kiertaessa(self):
        self.hyokkaykseen("Renkaat")
        self.kunnes(lambda: ammukset(self.peli, RENGAS), 120)
        self.peli.kirjoita(paan_kunto(self.peli), 0)
        self.ruutu()
        self.ruutu()
        self.assertFalse(kiertavat(self.peli))
        self.tarkista_sade_alkaa()

    def test_kunto_loppuu_lattian_ollessa_auki(self):
        self.peli.kirjoita("V2_MB_Lattia", 1)
        self.kunnes(lambda: happoa(self.peli), 200)
        self.tarkista_sade_alkaa()

    def test_toisen_vaiheen_voittaa_ilman_ammuksia(self):
        peli = self.peli
        for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
            peli.kirjoita(nimi, 0)
        peli.kirjoita(paan_kunto(peli), 4000)
        ammu_kunnes(peli, lambda: peli.lue(paan_kunto(peli)) == 0, vihollinen=1, ohjuksilla=False)


def sateen_jalkeen(peli):
    """Säde on alkanut ja energiaa on enää vähän, joten vauvametroidi tulee ensimmäisen säteen jälkeen."""
    peli.kirjoita("BR_Vaikea", 1)
    mother_brainin_sateeseen(peli)
    peli.kirjoita("Energy", 600)


class Valikohtaus(unittest.TestCase):
    def test_taistelu_etenee_kolmanteen_vaiheeseen_ja_voittoon(self):
        """Pomon oma vahinkoarvio ei saa viedä oikean osuman vuoroa: silloin energia ei laskisi eikä vauvametroidi tulisi."""
        peli = pomohuoneeseen(MOTHER_BRAIN, 1)
        sateen_jalkeen(peli)
        ennen = lattia(peli)
        aukkoja = []
        def kolmas():
            aukkoja.extend(happoa(peli))
            return peli.lue("MotherBrainBody_function") == osoite(peli, "Function_MBBody_Phase3_Fighting_Main")
        peli.aja_kunnes(kolmas, 9000)
        self.assertFalse(aukkoja, "välikohtauksessa lattia pysyy kiinni")
        self.assertEqual(lattia(peli), ennen)
        siirra(peli, 0xC0, LATTIALLA)
        peli.aja_kunnes(lambda: peli.lue("V2_MB_Kesken"), 1500)     # renkaat ovat mukana myös kolmannessa vaiheessa
        peli.aja_kunnes(lambda: len(kiertavat(peli)) == RENKAITA, 60)
        peli.aja_kunnes(lambda: len(kiertavat(peli)) == RENKAITA - 2, 150)
        ennen = peli.tallenna()
        peli.kirjoita(paan_kunto(peli), 0)
        peli.aja(2)
        self.assertFalse(kiertavat(peli), "kiertävät renkaat katoavat, kun pomo kuolee")
        peli.lataa(ennen)
        viimeistele_mother_brain(peli)
        self.assertEqual((peli.lue("V2_Vaihe"), peli.lue("V2_Pimea"), peli.lue("V2_ValoTaso")), (3, 0, 0))
        poistu(peli, MOTHER_BRAIN)


class Devmode(unittest.TestCase):
    def test_raivon_voi_aloittaa_suoraan(self):
        peli = pomolista()
        taisteluun(peli, MOTHER_BRAIN, VAIKEUS, KUOLEMATON, RAIVO)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)
        siirra(peli, 0xD0, 0x8B, askel=8)
        ammu_kunnes(peli, lambda: peli.lue(paan_kunto(peli)) == 0, vihollinen=1)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 2, 3000)
        self.assertGreaterEqual(peli.lue(paan_kunto(peli)), RAIVORAJA - 1, "koko raivo on edessä")
        peli.aja(120)
        self.assertEqual(peli.lue("V2_Vaihe"), 2)


if __name__ == "__main__":
    unittest.main()
