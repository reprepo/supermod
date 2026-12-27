"""Vaikeutettu Draygon: sähköjohto, pimeä alkutanssi ja raivon neljä pientä Draygonia."""
import unittest

from ajuri import rakenna
from kierros import aloita_kierros, kulje, DRAYGON, ammu_kunnes, poistu, siirra
from v2apu import ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

VASEN_TYKKI = 0x8804                    # rikkoutumislippu
LATTIA = 0x1D0
PALOJA = 36
GRAPPLE = 4
TUMMA = 501                               # johdon tummien värien summa


def funktio(peli):
    return peli.lue("DraygonBody_function")


def riko(peli, lippu):
    """Kuin superohjus olisi osunut tykkiin."""
    plm = next(i for i in range(0, 0x50, 2)
               if peli.lue(peli.osoite("PLM_IDs") + i) and peli.lue(peli.osoite("PLM_Vars") + i) == lippu)
    peli.kirjoita(peli.osoite("PLM_Timers") + plm, 0x0200)


def rikki(peli, lippu):
    return peli.lue(0x7E0000 + lippu)


def pienet(peli):
    """Elossa olevien pienten Draygonien vihollispaikat."""
    return [n for n in range(32) if peli.lue(peli.osoite("Enemy_ID") + 0x40 * n) == osoite(peli, "V2_DR_Pieni")]


def pienen(peli, numero, kentta):
    return peli.lue(peli.osoite("Enemy_" + kentta) + 0x40 * numero)


def johdon_spritet(peli):
    """Johdon ja pistokkeen spritet: (x, y). Mikään muu ei käytä spritejen palettia 3."""
    oam, yla = peli.lue_tavut("OAMLow", 512), peli.lue_tavut("OAMHigh", 32)
    tulos = []
    for n in range(128):
        x, y, _, ominaisuudet = oam[4 * n:4 * n + 4]
        if y < 0xE0 and ominaisuudet >> 1 & 7 == 3:
            tulos.append((x - 256 * (yla[n // 4] >> 2 * (n % 4) & 1), y))
    return tulos


def johdon_kirkkaus(peli):
    varit = peli.lue_tavut("Palettes_SpriteP3", 32)
    return sum(int.from_bytes(varit[i:i + 2], "little") >> siirto & 31 for i in range(2, 32, 2) for siirto in (0, 5, 10))


class Alku(unittest.TestCase):
    vaikea = 1

    def setUp(self):
        self.peli = pomohuoneeseen(DRAYGON, self.vaikea)

    def ruutu(self):
        """Yksi ruutu niin, ettei Samus kuole eikä lennä osumista."""
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("SamusInvincibilityTimer", 0x60)
        self.peli.aja(1)

    def kunnes(self, ehto, enintaan):
        for _ in range(enintaan):
            self.ruutu()
            if ehto():
                return
        self.fail(f"ehto ei täyttynyt {enintaan} ruudussa: {self.peli.tilanne()}")

    def kunnes_funktio(self, nimi, enintaan):
        self.kunnes(lambda: funktio(self.peli) == osoite(self.peli, nimi), enintaan)

    def taisteluun(self):
        """Alkutanssin loppuun."""
        self.kunnes_funktio("Function_DraygonBody_FightIntro_Dance", 400)
        self.peli.kirjoita("DraygonBody_functionTimer", 0x4CE)
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 10)


    def otteeseen(self, suunta=0, x=0x78, y=0x107):
        """Draygon nappaa Samuksen annetussa kohdassa. Suunta: 0 = katsoo vasemmalle, 1 = oikealle."""
        peli = self.peli
        nimi = "Right" if suunta else "Left"
        peli.kirjoita("DraygonBody_facingDirection", suunta)
        peli.kirjoita("Enemy_instList", osoite(peli, f"InstList_DraygonBody_Facing{nimi}_Reset"))
        peli.kirjoita("Enemy_instTimer", 1)
        peli.kirjoita("DraygonBody_function", osoite(peli, "Function_DraygonBody_ChaseSamus"))
        for _ in range(60):
            peli.kirjoita("XSpeedDivisor", 3)                   # limaa niskassa
            peli.kirjoita("Enemy_XPosition", x)
            peli.kirjoita("Enemy_YPosition", y)
            peli.kirjoita("SamusXPosition", x - 8 + 16 * suunta)
            peli.kirjoita("SamusYPosition", y)
            self.ruutu()
            if funktio(peli) == osoite(peli, "Function_DraygonBody_GrabbedSamus_MovingToTargetPosition"):
                peli.kirjoita("XSpeedDivisor", 0)
                return
        self.fail("Draygon ei napannut Samusta")

    def sahkoiskuun(self):
        """Samus on otteessa ja kiinni Grapplella rikotussa vasemmassa tykissä."""
        peli = self.peli
        riko(peli, VASEN_TYKKI)
        self.kunnes(lambda: rikki(peli, VASEN_TYKKI), 30)
        self.otteeseen()
        peli.kirjoita("SelectedHUDItem", GRAPPLE)
        for _ in range(3):
            self.ruutu()
        for _ in range(60):
            peli.kirjoita("Enemy_XPosition", 0x78)
            peli.kirjoita("Enemy_YPosition", 0x107)
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1, "x")
            if peli.lue("GrappleBeam_Function") == osoite(peli, "GrappleBeamFunction_Connected_LockedInPlace"):
                return
        self.fail("Grapple ei tarttunut tykkiin")


class KytkinPoisPaalta(Alku):
    vaikea = 0

    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 6000)
        self.taisteluun()
        self.assertEqual(peli.lue("DraygonBody_swoopYAcceleration"), 0x18)
        peli.kirjoita("Enemy_health", 2000)
        for _ in range(600):
            energia = peli.lue("Energy")
            peli.aja(1)
            self.assertIn(energia - peli.lue("Energy"), (0, 32, 40), "alkuperäinen vahinko on 32 tai 40")
            self.assertFalse(pienet(peli))
            self.assertFalse(johdon_spritet(peli))
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x0E), bytes(0x0E))

    def test_grapple_tykkiin_vahingoittaa_draygonia(self):
        peli = self.peli
        self.taisteluun()
        self.sahkoiskuun()
        kunto, energia = peli.lue("Enemy_health"), peli.lue("Energy")
        peli.aja(100, "x")
        self.assertGreater(kunto - peli.lue("Enemy_health"), 2000)
        self.assertAlmostEqual(energia - peli.lue("Energy"), 25, delta=2)


class Tanssi(Alku):
    def test_huone_on_mustana_nelja_sekuntia_ja_sitten_himmea(self):
        peli = self.peli
        taistelun_valo = taustan_kirkkaus(peli)
        self.kunnes(lambda: peli.lue("V2_Pimea"), 150)
        musta, ruutuja = taustan_kirkkaus(peli), 0
        while taustan_kirkkaus(peli) == musta:
            self.ruutu()
            ruutuja += 1
            self.assertLessEqual(ruutuja, 240)
        self.assertEqual(ruutuja, 240)
        himmea = taustan_kirkkaus(peli)
        self.assertLess(musta, himmea)
        self.assertLess(himmea, taistelun_valo)
        self.kunnes_funktio("Function_DraygonBody_FightIntro_Dance", 400)
        for _ in range(60):
            self.ruutu()
            self.assertEqual(taustan_kirkkaus(peli), himmea, "valo ei muutu tanssin aikana")
        self.taisteluun()
        self.ruutu()
        self.assertEqual(taustan_kirkkaus(peli), taistelun_valo)
        peli.kirjoita("Enemy_health", 2900)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 5)
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 300)
        self.assertEqual(taustan_kirkkaus(peli), himmea, "tanssin valo on sama kuin raivon")

    def test_tykit_eivat_ammu_kun_huone_on_musta(self):
        peli = self.peli
        self.kunnes(lambda: peli.lue("V2_Pimea"), 150)
        ennen, ruutuja = len(ammukset(peli, "EnemyProjectile_DraygonWallTurret")), 0
        while peli.lue("V2_Pimea"):
            self.ruutu()
            ruutuja += 1
            nyt = len(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))
            self.assertLessEqual(nyt, ennen, "uusia laukauksia ei tule")
            ennen = nyt
        self.assertGreater(ruutuja, 200)

    def test_alkutanssi_on_pimea_ja_hiljainen(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 6000)
        valoisa = taustan_kirkkaus(peli)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 150)
        pimea = taustan_kirkkaus(peli)
        self.assertLess(pimea, valoisa / 2)
        self.taisteluun()
        self.ruutu()
        self.assertGreater(taustan_kirkkaus(peli), pimea)
        self.assertEqual(peli.lue("DraygonBody_swoopYAcceleration"), 0x18, "liikkeet ovat kuten tavallisena")
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5, 60)


class Taistelu(Alku):
    def setUp(self):
        super().setUp()
        self.taisteluun()
        siirra(self.peli, 0x100, 0x1BB)


class Johto(Taistelu):
    def tarkista_johto(self):
        """Johto on yhtenäinen Draygonin takapuolesta lattiaan. Palauttaa, montako palaa roikkuu."""
        peli = self.peli
        riippuvia = peli.lue("V2_DR_Riippuvia") // 2
        self.assertLess(riippuvia, PALOJA, "johto ylettyy lattiaan")
        x = [peli.lue(peli.osoite("V2_DR_SpriteX") + 2 * n) for n in range(riippuvia + 1)]
        y = [peli.lue(peli.osoite("V2_DR_SpriteY") + 2 * n) for n in range(riippuvia + 1)]
        for a in range(riippuvia):
            self.assertLessEqual(max(abs(x[a + 1] - x[a]), abs(y[a + 1] - y[a])), 17, "palat ovat kiinni toisissaan")
        return riippuvia

    def test_johto_ylettyy_aina_lattiaan_ja_on_tumma(self):
        peli = self.peli
        riippuvia, naky = set(), 0
        for _ in range(1500):
            self.ruutu()
            if 0 <= etumerkilla(peli.lue("Enemy_XPosition")) < 0x200:
                riippuvia.add(self.tarkista_johto())
                naky += bool(johdon_spritet(peli))
            self.assertEqual(peli.lue("V2_DR_Sahko"), 0)
        self.assertGreater(naky, 300)
        self.assertGreater(max(riippuvia) - min(riippuvia), 5, "osa johdosta makaa lattialla, kun Draygon on matalalla")
        self.assertEqual(johdon_kirkkaus(peli), TUMMA)

    def test_piirretyssa_johdossa_ei_ole_aukkoja(self):
        """Mittaa piirretyistä spriteistä, myös mutkasta nopeassa liikkeessä. Kuvan reunat eivät ole mukana."""
        leveita = nakyvia = 0
        for _ in range(1800):
            self.ruutu()
            osat, irti = [], {s for s in johdon_spritet(self.peli) if 8 <= s[0] <= 232}
            if len(irti) < 5:
                continue
            nakyvia += 1
            while irti:
                pino = [irti.pop()]
                osat.append(list(pino))
                while pino:
                    x, y = pino.pop()
                    vieressa = {s for s in irti if max(abs(s[0] - x), abs(s[1] - y)) <= 16 + 6}
                    irti -= vieressa
                    pino += vieressa
                    osat[-1] += vieressa
            leveita += len(osat) > 1
        self.assertGreater(nakyvia, 500)
        self.assertLessEqual(leveita, 4, "yli kuuden pikselin aukko saa näkyä vain yksittäisissä ruuduissa")

    def test_johto_lahtee_takapuolesta_molemmissa_suunnissa(self):
        peli = self.peli
        alku = peli.tallenna()
        for suunta, puoli in ((0, 1), (1, -1)):
            peli.lataa(alku)
            self.otteeseen(suunta, 0x100, 0x140)
            for _ in range(4):
                self.ruutu()
            juuri = peli.lue("V2_DR_SpriteX") - 0x100 + 8 - peli.lue("Enemy_XPosition")
            self.assertAlmostEqual(juuri, puoli * 0x26, delta=10)

    def test_laatat_palaavat_tauon_jalkeen(self):
        peli = self.peli
        self.kunnes(lambda: len(johdon_spritet(peli)) > 6, 600)
        alue = lambda: peli.vram()[2 * 0x7E80:2 * 0x7F00]
        laatat = alue()
        self.assertEqual(laatat[:32], self.rom_laatta())
        peli.aja(1, "start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.aja(20, "start")
        peli.aja_pelitilaan(0x08)
        for _ in range(8):
            self.ruutu()
        self.assertEqual(alue(), laatat)

    def rom_laatta(self):
        paikka = self.peli.osoite("V2_DR_Laatat")
        alku = (paikka >> 16 & 0x7F) * 0x8000 + (paikka & 0x7FFF)
        return rakenna.ROM.read_bytes()[alku:alku + 32]


class Sahko(Taistelu):
    def test_draygon_ei_ota_vahinkoa_ja_samus_menettaa_90_sekunnissa(self):
        peli = self.peli
        self.sahkoiskuun()
        peli.aja(4, "x")
        kunto, energia, valot = peli.lue("Enemy_health"), peli.lue("Energy"), set()
        for _ in range(120):
            peli.aja(1, "x")
            valot.add(johdon_kirkkaus(peli))
            self.assertEqual(peli.lue("Enemy_health"), kunto)
            self.assertEqual(peli.lue("Enemy_flashTimer"), 0, "Draygon ei välähdä kuin osumasta")
        self.assertAlmostEqual(energia - peli.lue("Energy"), 180, delta=3)
        self.assertGreater(min(valot), 1.5 * TUMMA)
        self.assertGreater(len(valot), 1, "valo vilkkuu")
        self.assertGreater(peli.lue("V2_DR_Sahko"), 100)

    def test_taistelu_jatkuu_kun_samus_paastaa_irti(self):
        peli = self.peli
        self.sahkoiskuun()
        peli.aja(60, "x")
        self.kunnes(lambda: not peli.lue("V2_DR_Sahko"), 10)
        for _ in range(8):
            self.ruutu()
        self.assertEqual(johdon_kirkkaus(peli), TUMMA, "johto on taas tumma")
        self.kunnes(lambda: peli.lue("MovementType", 1) != 0x1A, 2000)
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 2500)

    def test_taistelu_jatkuu_kun_samus_rimpuilee_irti_kesken_sahkoiskun(self):
        peli = self.peli
        self.sahkoiskuun()
        for n in range(400):
            peli.kirjoita("Energy", 1499)
            peli.aja(1, "x", "ylos" if n & 1 else "alas")
            if peli.lue("MovementType", 1) != 0x1A:
                break
        else:
            self.fail("Samus ei päässyt irti")
        for _ in range(60):                                     # Grapplen nappi jää pohjaan
            peli.kirjoita("Energy", 1499)
            peli.aja(1, "x")
        self.assertEqual(peli.lue("V2_DR_Sahko"), 0)
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 2500)

    def test_samus_voi_kuolla_sahkoiskuun(self):
        peli = self.peli
        self.sahkoiskuun()
        peli.kirjoita("Energy", 60)
        peli.kirjoita("ReserveEnergy", 0)
        for _ in range(120):
            peli.aja(1, "x")
        self.assertEqual(peli.lue("Energy"), 0)
        peli.aja_kunnes(lambda: peli.lue("GameState") == 0x1A, 1200)


class Tauko(Taistelu):
    def tauolla(self, *napit):
        """Käy tauolla ja palaa. Napit pysyvät pohjassa sen jälkeen."""
        peli = self.peli
        peli.aja(1, "start", *napit)
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.aja(20, "start")
        peli.aja_pelitilaan(0x08)
        for _ in range(20):
            peli.kirjoita("Energy", 1499)
            peli.aja(1, *napit)

    def test_sahkoiskun_aikana(self):
        peli = self.peli
        self.sahkoiskuun()
        peli.aja(30, "x")
        self.tauolla("x")
        self.assertEqual(peli.lue("Enemy_health"), 6000)
        for _ in range(60):
            peli.kirjoita("Energy", 1499)
            peli.aja(1, "x")
        self.kunnes(lambda: not peli.lue("V2_DR_Sahko"), 30)    # nappi ylös
        for _ in range(16):
            self.ruutu()
        self.assertEqual(johdon_kirkkaus(peli), TUMMA)
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 2500)

    def test_raivossa(self):
        peli = self.peli
        peli.kirjoita("Enemy_health", 2999)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 5)
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        for _ in range(40):
            self.ruutu()
        varit = peli.lue_tavut("Palettes_BG12P3", 0x40), peli.lue_tavut("Palettes_SpriteP7", 0x20)
        self.tauolla()
        self.assertEqual((peli.lue_tavut("Palettes_BG12P3", 0x40), peli.lue_tavut("Palettes_SpriteP7", 0x20)), varit)
        self.assertEqual(len(pienet(peli)), 4)
        self.assertEqual(peli.lue("V2_ValoTaso"), 1)
        ammu_kunnes(peli, lambda: peli.lue("BR_Pomo") > DRAYGON, ohjuksilla=False)

    def test_mustassa_huoneessa(self):
        peli = self.peli
        peli.kirjoita("Enemy_health", 2999)
        self.kunnes(lambda: peli.lue("V2_Pimea"), 10)
        self.tauolla()
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 300)
        self.assertEqual(len(pienet(peli)), 4)


class Raivo(Taistelu):
    def raivoon(self):
        self.peli.kirjoita("Enemy_health", 2999)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 5)

    def test_raivo_alkaa_puolesta_kunnosta(self):
        self.peli.kirjoita("Enemy_health", 3000)
        for _ in range(5):
            self.ruutu()
        self.assertEqual(self.peli.lue("V2_Vaihe"), 1)
        self.assertFalse(pienet(self.peli))
        self.raivoon()
        self.assertEqual(len(pienet(self.peli)), 4)

    def test_kaksi_syoksyy_varoituksen_jalkeen_ja_kaksi_ampuu(self):
        peli = self.peli
        self.raivoon()
        syoksyt, laukaukset, varoitus, musta = set(), 0, {}, 0
        for _ in range(800):
            ennen = {n: pienen(peli, n, "var0") for n in pienet(peli)}
            ammuksia = len(ammukset(peli, "V2_DR_PienenAmmus"))
            self.ruutu()
            pimea = peli.lue("V2_Pimea")
            musta += pimea > 0
            for n in pienet(peli):
                tila, tyyppi = pienen(peli, n, "var0"), pienen(peli, n, "init0")
                if pimea:
                    self.assertEqual(tila, 0, "mustassa huoneessa ei hyökätä")
                if tila == 2:
                    varoitus[n] = varoitus.get(n, 0) + 1
                if tila == 4 and ennen[n] == 2:
                    self.assertGreaterEqual(varoitus.pop(n), 38)
                    self.assertLess(tyyppi, 2)
                    syoksyt.add(tyyppi)
                    dx = peli.lue("SamusXPosition") - pienen(peli, n, "XPosition")
                    self.assertGreaterEqual(dx * etumerkilla(pienen(peli, n, "var2")), 0, "syöksyy Samusta kohti")
            laukaukset += max(0, len(ammukset(peli, "V2_DR_PienenAmmus")) - ammuksia)
            self.assertLessEqual(len(pienet(peli)), 4)
        self.assertGreater(musta, 100)
        self.assertEqual(syoksyt, {0, 1})
        self.assertGreaterEqual(laukaukset, 3)

    def test_pienet_voi_tuhota_eika_uusia_tule(self):
        peli = self.peli
        self.raivoon()
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        siirra(peli, 0x100, 0x1BB)
        ajassa = 0
        while pienet(peli) and ajassa < 6000:                   # lataamaton säde riittää
            n = pienet(peli)[0]
            for kentta, arvo in (("XPosition", 0x130), ("YPosition", 0x1B4)):
                peli.kirjoita(peli.osoite("Enemy_" + kentta) + 0x40 * n, arvo)
            peli.kirjoita("Enemy_health", 2900)
            peli.kirjoita("SamusXPosition", 0xE0)
            peli.kirjoita("SamusYPosition", 0x1BB)
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1, *(("oikea", "x") if ajassa % 12 < 4 else ("oikea",)))
            ajassa += 1
        self.assertFalse(pienet(peli))
        for _ in range(400):
            self.ruutu()
            self.assertFalse(pienet(peli))
        self.assertEqual(peli.lue("V2_Vaihe"), 2)

    def test_pienet_katoavat_kun_draygon_kuolee(self):
        peli = self.peli
        self.raivoon()
        self.kunnes(lambda: ammukset(peli, "V2_DR_PienenAmmus"), 900)
        self.assertEqual(len(pienet(peli)), 4)
        ammu_kunnes(peli, lambda: peli.lue("V2_Vaihe") == 3, ohjuksilla=False)
        self.kunnes(lambda: not pienet(peli), 5)
        self.assertFalse(ammukset(peli, "V2_DR_PienenAmmus"))
        self.kunnes(lambda: peli.lue("BR_Pomo") > DRAYGON, 2500)
        siirra(peli, 0x80, 0x1B0)
        self.assertTrue(poistu(peli, DRAYGON))

    def test_spritet_riittavat(self):
        peli = self.peli
        self.raivoon()
        eniten = 0
        for _ in range(1200):
            self.ruutu()
            oam = peli.lue_tavut("OAMLow", 512)
            eniten = max(eniten, sum(oam[n + 1] < 0xE0 for n in range(0, 512, 4)))
        self.assertEqual(len(pienet(peli)), 4)
        self.assertLess(eniten, 124)


class Laatat(unittest.TestCase):
    def test_latautuvat_ruutulaskurista_riippumatta(self):
        """Laskuri on huoneen ensimmäisellä ruudulla välillä 0-15 kerran noin 4000 tulosta."""
        alkutila = aloita_kierros(DRAYGON).tallenna()
        kuvat = []
        for laskuri in (0x4000, 0xFF20, 0xFF24, 0xFF28, 0xFF2C):
            peli = aloita_kierros(DRAYGON)
            peli.lataa(alkutila)
            peli.kirjoita("BR_Vaikea", 1)
            peli.kirjoita("NMI_FrameCounter", laskuri)
            self.assertTrue(kulje(peli, "oikea"))
            peli.aja(8)
            kuvat.append(peli.vram()[2 * 0x7E80:2 * 0x7F00])
        self.assertTrue(any(kuvat[0]))
        self.assertEqual(kuvat, kuvat[:1] * 5)


class Voitto(Alku):
    def voita_sateella(self, sateet):
        """Ilman ohjuksia, power bombeja ja Grapplea."""
        peli = self.peli
        self.taisteluun()
        siirra(peli, 0x80, 0x1B0)
        for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
            peli.kirjoita(nimi, 0)
        for nimi in ("EquippedBeams", "CollectedBeams"):
            peli.kirjoita(nimi, sateet)
        ammu_kunnes(peli, lambda: peli.lue("BR_Pomo") > DRAYGON, ohjuksilla=False)
        self.assertEqual(peli.lue("Missiles"), 0)
        self.assertEqual(peli.lue("V2_Vaihe"), 3)
        self.assertEqual(peli.lue("V2_ValoTaso"), 0)
        self.assertFalse(pienet(peli))
        peli.kirjoita("Energy", 1499)
        self.assertTrue(poistu(peli, DRAYGON))
        self.assertEqual(peli.lue("XSpeedDivisor"), 0)

    def test_voittaa_sateella_ja_huoneesta_paasee(self):
        self.voita_sateella(self.peli.lue("EquippedBeams"))

    def test_voittaa_pelkalla_charge_sateella(self):
        self.voita_sateella(0x1000)


if __name__ == "__main__":
    unittest.main()
