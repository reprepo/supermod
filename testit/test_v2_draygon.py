"""Vaikeutettu Draygon: sähköjohto, pimeä alkutanssi ja raivon neljä pientä Draygonia."""
import math
import random
import unittest

from ajuri import rakenna
from kierros import aloita_kierros, kulje, DRAYGON, ammu_kunnes, poistu, siirra
from v2apu import Pomotesti, ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, spriteoliot, taustan_kirkkaus
from v2ruutu import HarvinaisetTilanteet, Ruutuvertailu

VASEN_TYKKI = 0x8804                    # rikkoutumislippu
LATTIA = 0x1D0
PALOJA = 36
GRAPPLE = 4
SAMUKSEN_PALETTI = 4
PIENEN_SYOKSY, PIENEN_LAUKAUS = 0x66, 0x5E          # ääniefektien kirjasto 2
KARJUNTA = 0x73                         # ääniefektien kirjasto 2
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


def puuttuvat_laatat(peli):
    """Laatat, jotka jäävät piirtämättä, kun juovalla on yli 32 spriteä tai 34 laattaa: {paletti: laattoja}. SNES hylkää laattojen
    loppuessa OAMin ensimmäiset spritet, siis juuri Draygonin ja Samuksen osia eikä viimeisenä piirrettyä johtoa."""
    oam, yla = peli.lue_tavut("OAMLow", 512), peli.lue_tavut("OAMHigh", 32)
    juovat = [[] for _ in range(256)]
    for n in range(128):
        x, y, _, ominaisuudet = oam[4 * n:4 * n + 4]
        bitit = yla[n // 4] >> 2 * (n % 4)
        x, koko = x - 256 * (bitit & 1), 16 if bitit & 2 else 8
        laattoja = sum(x + siirto > -8 for siirto in range(0, koko, 8) if x + siirto < 256)
        if laattoja:
            for juova in range(y, y + koko):
                juovat[juova & 255].append((ominaisuudet >> 1 & 7, laattoja))
    puuttuu = {}
    for juova in juovat[32:224]:
        tilaa = 34
        for paletti, laattoja in juova[32:]:
            puuttuu[paletti] = puuttuu.get(paletti, 0) + laattoja
        for paletti, laattoja in reversed(juova[:32]):
            if laattoja > tilaa:
                puuttuu[paletti] = puuttuu.get(paletti, 0) + laattoja - tilaa
            tilaa = max(0, tilaa - laattoja)
    return puuttuu


def johdon_kirkkaus(peli):
    varit = peli.lue_tavut("Palettes_SpriteP3", 32)
    return sum(int.from_bytes(varit[i:i + 2], "little") >> siirto & 31 for i in range(2, 32, 2) for siirto in (0, 5, 10))


class Alku(Pomotesti):
    vaikea = 1

    def setUp(self):
        self.peli = pomohuoneeseen(DRAYGON, self.vaikea)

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
        """Mittaa piirretyistä spriteistä, myös mutkasta nopeassa liikkeessä. Vinossa palojen väliin jää rako, kun matkojen summa on
        yli 26. Johto saa katketa vain kuvan reunaan: silloin jokainen näkyvä osa ylettyy sivureunaan tai alareunaan."""
        aukkoja = nakyvia = 0
        for _ in range(1800):
            self.ruutu()
            osat, irti = [], set(johdon_spritet(self.peli))
            if len(irti) < 5:
                continue
            nakyvia += 1
            while irti:
                pino = [irti.pop()]
                osat.append(list(pino))
                while pino:
                    x, y = pino.pop()
                    vieressa = {s for s in irti if abs(s[0] - x) + abs(s[1] - y) <= 26}
                    irti -= vieressa
                    pino += vieressa
                    osat[-1] += vieressa
            reunassa = [any(x <= 7 or x >= 233 or y >= 202 for x, y in osa) for osa in osat]
            aukkoja += len(osat) > 1 and not all(reunassa)
        self.assertGreater(nakyvia, 500)
        self.assertLessEqual(aukkoja, 4, "rako saa näkyä vain yksittäisissä ruuduissa")

    def test_vasemman_reunan_takaa_ei_vilahda_palaa_oikeaan_reunaan(self):
        peli = self.peli
        reunassa, tutkittuja, leikattuja, laskettu, silloin = 0, 0, [], None, None
        lue = lambda nimi: [peli.lue(nimi + k) for k in "XY"]
        for n in range(900):                                    # johto heiluu nopeasti vasemman reunan molemmin puolin
            vaihe = n % 60
            peli.kirjoita("Enemy_XPosition", peli.lue("Layer1XPosition") - 0x40 + 2 * min(vaihe, 60 - vaihe) & 0xFFFF)
            peli.kirjoita("Enemy_YPosition", 0x130)
            self.ruutu()
            if not peli.lue("NMI_Request", 1):                  # peli ei ehtinyt valmiiksi: spritetaulukko on kesken eikä näy
                continue
            spritet = johdon_spritet(peli)
            reunassa += any(-16 < x < 0 for x, _ in spritet)
            pomo = [peli.lue(f"Enemy_{k}Position") for k in "XY"]
            if lue("V2_DR_Laskettu") != laskettu:               # johto lasketaan joka toinen ruutu, ja välissä se seuraa pomoa
                laskettu, silloin = lue("V2_DR_Laskettu"), pomo
            for i in range(peli.lue("V2_DR_Riippuvia") // 2):
                a, b = (etumerkilla(peli.lue(peli.osoite("V2_DR_Sprite" + k) + 2 * i) - 0x100 - peli.lue(f"Layer1{k}Position")
                                    + nyt - ennen & 0xFFFF) for k, nyt, ennen in zip("XY", pomo, silloin))
                if -14 < a < -2 and 32 <= b < 0xD8:
                    tutkittuja += 1
                    if not any(abs(a - c) <= 2 and abs(b - d) <= 2 for c, d in spritet):
                        leikattuja.append((n, a, b))
            self.assertFalse([x for x, _ in spritet if x >= 224], n)
        self.assertGreater(reunassa, 100)
        self.assertGreater(tutkittuja, 50)
        self.assertEqual(leikattuja, [], "reunan yli menevä pala näkyy osittain")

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
    def irti(self):
        return self.peli.lue("MovementType", 1) != 0x1A

    def test_draygon_paastaa_irti_eika_ota_vahinkoa(self):
        peli = self.peli
        self.sahkoiskuun()
        kunto, energia, valot, ruutuja = peli.lue("Enemy_health"), peli.lue("Energy"), set(), 0
        while not self.irti() and ruutuja < 200:
            peli.aja(1, "x")
            ruutuja += 1
            if 3 < peli.lue("V2_DR_Sahko"):
                valot.add(johdon_kirkkaus(peli))
            self.assertEqual(peli.lue("Enemy_health"), kunto)
            self.assertEqual(peli.lue("Enemy_flashTimer"), 0, "Draygon ei välähdä kuin osumasta")
        self.assertAlmostEqual(ruutuja, 30, delta=4)
        self.assertAlmostEqual(energia - peli.lue("Energy"), 45, delta=2)
        self.assertGreater(min(valot), 1.5 * TUMMA)
        self.assertGreater(len(valot), 1, "valo vilkkuu")
        self.assertEqual(peli.lue("GrappleConnectedFlags"), 0)
        energia = peli.lue("Energy")
        peli.aja(12, "x")                                       # nappi jää pohjaan, mutta isku ei jatku
        self.assertEqual(peli.lue("Energy"), energia)
        self.assertEqual(johdon_kirkkaus(peli), TUMMA, "johto on taas tumma")
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 600)

    def test_irtoaa_huoneen_joka_laidalla_ja_samus_tottelee(self):
        peli = self.peli
        for lippu in (0x8802, 0x8804, 0x8806, 0x8808):
            riko(peli, lippu)
        for _ in range(40):
            self.ruutu()
        alku, tarttui = peli.tallenna(), 0
        for suunta, x, y, napit in ((0, 0x58, 0x100, ()), (0, 0x58, 0xA0, ()), (1, 0x1A8, 0x140, ()), (1, 0x1A8, 0xE0, ()),
                                    (0, 0x70, 0x120, ()), (1, 0x190, 0x160, ()), (0, 0x70, 0x100, ("l",)), (1, 0x190, 0x140, ("r",)),
                                    (0, 0x70, 0x140, ("r",)), (1, 0x190, 0x120, ("l",))):
            for dy in (0, 0x10, -0x10):
                peli.lataa(alku)
                self.otteeseen(suunta, x, y + dy)
                peli.kirjoita("SelectedHUDItem", GRAPPLE)
                for _ in range(3):
                    self.ruutu()
                for _ in range(24):
                    peli.kirjoita("Enemy_XPosition", x)
                    peli.kirjoita("Enemy_YPosition", y + dy)
                    peli.kirjoita("Energy", 1499)
                    peli.aja(1, "x", *napit)
                    if peli.lue("V2_DR_Sahko"):
                        break
                else:
                    continue
                tarttui += 1
                for _ in range(34):
                    peli.aja(1, "x", *napit)
                self.assertTrue(self.irti())
                for _ in range(120):
                    self.ruutu()
                self.assertEqual(peli.lue("GrappleBeam_Function"), osoite(peli, "GrappleBeamFunction_Inactive"))
                self.assertTrue(0x15 <= peli.lue("SamusXPosition") <= 0x1EB and 0x40 < peli.lue("SamusYPosition") <= 0x1C0)
                liike = 0
                for nappi in ("vasen", "oikea"):
                    ennen = peli.lue("SamusXPosition")
                    for _ in range(30):
                        peli.kirjoita("SamusInvincibilityTimer", 0x60)
                        peli.aja(1, nappi)
                    liike = max(liike, abs(peli.lue("SamusXPosition") - ennen))
                self.assertGreater(liike, 10)
        self.assertGreater(tarttui, 5)

    def test_samus_paastaa_itse_irti_ennen_draygonia(self):
        peli = self.peli
        self.sahkoiskuun()
        peli.aja(8, "x")
        self.kunnes(lambda: not peli.lue("V2_DR_Sahko"), 10)
        for _ in range(8):
            self.ruutu()
        self.assertEqual(johdon_kirkkaus(peli), TUMMA)
        self.assertFalse(self.irti(), "ote jatkuu")
        self.kunnes(self.irti, 2000)
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 2500)

    def test_rimpuilu_irti_kesken_sahkoiskun(self):
        peli = self.peli
        self.sahkoiskuun()
        peli.kirjoita("DraygonEscapeButtonCounter", 60 - 4)      # raja on 60
        for n in range(12):
            peli.aja(1, "x", "ylos" if n & 1 else "alas")
        self.assertTrue(self.irti())
        self.assertEqual((peli.lue("V2_DR_Sahko"), peli.lue("GrappleConnectedFlags")), (0, 0))
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 2500)

    def test_samus_voi_kuolla_sahkoiskuun(self):
        peli = self.peli
        self.sahkoiskuun()
        alku = peli.tallenna()
        kuolemia = 0
        for energia in (10, 38, 40, 41, 42, 43, 44, 45, 46):    # myös juuri irtoamishetkellä
            peli.lataa(alku)
            peli.kirjoita("Energy", energia)
            peli.kirjoita("ReserveEnergy", 0)
            for _ in range(50):
                peli.aja(1, "x")
            if peli.lue("Energy") == 0:
                kuolemia += 1
                peli.aja_kunnes(lambda: peli.lue("GameState") == 0x1A, 1200)
            else:
                self.assertTrue(self.irti())
        self.assertGreaterEqual(kuolemia, 5)

    def test_raivossa(self):
        peli = self.peli
        peli.kirjoita("Enemy_health", 2999)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 5)
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        self.sahkoiskuun()
        kunto = peli.lue("Enemy_health")
        for _ in range(70):                                     # raivossa peli hidastuu: 30 ruutua kestää 38-57
            peli.kirjoita("Energy", 1499)
            peli.aja(1, "x")
            if self.irti():
                break
        self.assertTrue(self.irti())
        self.assertEqual((peli.lue("Enemy_health"), len(pienet(peli))), (kunto, 4))
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 600)


class Tauko(Taistelu):
    def tauolla(self, *napit):
        """Käy tauolla ja palaa. Napit pysyvät koko ajan pohjassa."""
        peli = self.peli
        peli.aja(1, "start", *napit)
        for tila, painettu, ruutuja in ((0x0F, (), 30), (0x08, ("start",), 20)):
            for _ in range(300):
                if peli.lue("GameState") == tila:
                    break
                peli.aja(1, *painettu, *napit)
            self.assertEqual(peli.lue("GameState"), tila)
            for _ in range(ruutuja):
                peli.aja(1, *napit)

    def test_sahkoiskun_aikana(self):
        peli = self.peli
        self.sahkoiskuun()
        alku = peli.tallenna()
        for ruutuja in (0, 8, 20):                              # kuva himmenee noin 24 ruutua, ja isku jatkuu sen ajan
            peli.lataa(alku)
            peli.aja(1 + ruutuja, "x")
            energia = peli.lue("Energy") + peli.lue("V2_DR_Sahko") * 3 // 2
            self.tauolla("x")
            self.assertEqual(peli.lue("Enemy_health"), 6000)
            for _ in range(40):
                peli.aja(1, "x")
            self.assertAlmostEqual(energia - peli.lue("Energy"), 45, delta=3)
            self.assertNotEqual(peli.lue("MovementType", 1), 0x1A, "Draygon päästi irti")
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


class RaivonApu(Taistelu):
    def raivoon(self):
        self.peli.kirjoita("Enemy_health", 2999)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 5)


class Raivo(RaivonApu):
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

    def test_pienen_ammus_nakyy(self):
        peli = self.peli
        self.raivoon()
        kuvassa = 0
        for _ in range(1500):
            self.ruutu()
            oam = peli.lue_tavut("OAMLow", 512)
            kuvat = [(oam[n], oam[n + 1]) for n in range(0, 512, 4) if oam[n + 1] < 0xE0 and oam[n + 2] == 0xDE]
            for n in ammukset(peli, "V2_DR_PienenAmmus"):
                x = ammus(peli, n, "XPositions") - peli.lue("Layer1XPosition") - 8
                y = ammus(peli, n, "YPositions") - peli.lue("Layer1YPosition") - 8
                if 0 <= x < 240 and 32 <= y < 208:
                    kuvassa += 1
                    self.assertTrue(any(abs(x - a) <= 8 and abs(y - b) <= 8 for a, b in kuvat), (x, y, kuvat))
        self.assertGreater(kuvassa, 30)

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


class Juovat(RaivonApu):
    """SNES piirtää juovalle enintään 34 laattaa."""
    def taisteluun(self):
        self.kunnes_funktio("Function_DraygonBody_SwoopRight_Descending", 2200)     # kesken jäänyt tanssi jättäisi Evirit kuvaan

    def ylityksia(self, ruutuja, kunto):
        """Samus juoksee edestakaisin, hyppii ja ampuu. Palauttaa ruudut, joista puuttuu jotain, ja ne, joista puuttuu Samusta."""
        peli = self.peli
        yli = samusta = 0
        for n in range(ruutuja):
            napit = ["oikea" if n // 130 % 2 else "vasen"]
            napit += ["a"] if n % 70 < 30 else []
            napit += ["x"] if n % 10 < 4 else []
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.kirjoita("Enemy_health", kunto)
            for pieni in pienet(peli):
                peli.kirjoita(peli.osoite("Enemy_health") + 0x40 * pieni, 300)
            peli.aja(1, *napit)
            puuttuu = puuttuvat_laatat(peli)
            yli += bool(puuttuu)
            samusta += SAMUKSEN_PALETTI in puuttuu
        return yli, samusta

    def test_johto_ei_tayta_juovia(self):
        yli, samusta = self.ylityksia(2400, 5900)
        self.assertLessEqual(yli, 12)
        self.assertEqual(samusta, 0)

    def test_draygon_matalalla_ja_johto_suorana(self):
        """Pahin tilanne: johto makaa samoilla juovilla kuin Draygonin alaosa ja Samus."""
        peli = self.peli
        for suunta in (1, -1):
            for x in range(0x100 - suunta * 0xC0, 0x100 + suunta * 0xC0, suunta * 3):
                siirra(peli, x - suunta * 0x30, 0x1BB)
                peli.kirjoita("Enemy_XPosition", x)
                peli.kirjoita("Enemy_YPosition", 0x198)
                self.ruutu()
                self.assertFalse(puuttuvat_laatat(peli), (suunta, x))

    def test_raivossa(self):
        self.raivoon()
        self.kunnes(lambda: not self.peli.lue("V2_Pimea"), 200)
        yli, samusta = self.ylityksia(2400, 2900)
        self.assertEqual(len(pienet(self.peli)), 4)
        self.assertLessEqual(yli, 288)
        self.assertLessEqual(samusta, 12)


class KevytApu(RaivonApu, Ruutuvertailu):
    """Vaikeutetun Draygonin ruutu kulkee samaa kevyttä reittiä kuin Golden Torizon. Tuloksen pitää olla sama kuin pelin omilla
    rutiineilla."""
    taynna = 114                                                # pieni Draygon jää pois, kun paikkoja on käytetty 116
    kevyt, pelin, omat = 2, 0xFFFF, ()

    def ammu(self, siemen, ruutuja, kunto, ase=0, napit=("x",), joka=0, kestava=False, pienten_kunto=None):
        """Samus liikkuu ja ampuu satunnaisesti. Palauttaa joka joka:nnen ruudun (tallennus, napit) ja hitaiden ruutujen määrän."""
        peli, arpa, tilat, suunta, hitaita = self.peli, random.Random(siemen), [], (), 0
        for ruutu in range(ruutuja):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("Enemy_health", kunto)
            peli.kirjoita("SelectedHUDItem", ase)
            for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
                peli.kirjoita(nimi, 50)
            if kestava:                                         # ei otetta, joka estäisi liikkumisen
                peli.kirjoita("SamusInvincibilityTimer", 0x60)
            if pienten_kunto:
                for n in pienet(peli):
                    peli.kirjoita(peli.osoite("Enemy_health") + 0x40 * n, pienten_kunto)
            if ruutu % 24 == 0:
                suunta = arpa.choice(((), ("vasen",), ("oikea",), ("a",), ("a", "vasen"), ("a", "oikea"), ("ylos",), ("alas",)))
            nyt = suunta + (napit if ruutu % 10 < 4 else ())
            if joka and ruutu % joka == 0 and peli.lue("NMI_Request", 1):
                tilat.append((peli.tallenna(), nyt))
            kuvia = peli.lue("NMI_FrameCounter")
            peli.aja(1, *nyt)
            hitaita += peli.lue("NMI_FrameCounter") == kuvia
        return tilat, hitaita


class KevytRuutu(KevytApu):
    def vertaa(self, *args, **kwargs):
        tilat, _ = self.ammu(*args, joka=5, **kwargs)
        self.vertaa_tilat(self.peli, tilat, len(tilat) // 2, len(tilat) // 3)

    def test_sateella_ennen_raivoa(self):
        self.vertaa(1, 500, 5900)

    def test_ohjuksilla_ennen_raivoa(self):
        self.vertaa(2, 500, 5900, ase=1)

    def test_sateella_raivossa(self):
        self.raivoon()
        self.vertaa(3, 500, 2900, pienten_kunto=300)

    def test_superohjuksilla_raivossa_kun_samus_ei_joudu_otteeseen(self):
        self.raivoon()
        self.vertaa(4, 500, 2900, ase=2, kestava=True, pienten_kunto=300)

    def test_kuva_ei_tyhjene_kun_spritepaikat_loppuvat(self):
        """Etualalle lisätään ammuksia sprite kerrallaan, kunnes Draygonin osat eivät enää mahdu. Täysi taulukko ei saa alkaa alusta,
        koska silloin melkein koko kuva katoaisi ruuduksi. Superohjuksen osuma tärisyttää osia, ja silloinkin ne on tutkittava.
        Lopuksi edes Samus ei mahdu, ja pelin oma rutiini kirjoittaa hänet alkuun."""
        self.raivoon()
        peli = self.peli
        kentat = [peli.osoite("EnemyProjectile_" + nimi) for nimi in (
            "ID", "GraphicsIndices", "Timers", "PreInstructions", "InstListPointers", "Radii", "Properties", "Var0", "Var1",
            "SpritemapPointers", "InstructionTimers", "XPositions", "YPositions")]
        lajit = [peli.osoite("EnemyProjectile_" + nimi) & 0xFFFF for nimi in ("DraygonGoop", "DraygonWallTurret")]
        iso_kuva = peli.osoite("EnemyProjSpritemaps_Common_BigExplosion_4") & 0xFFFF        # 8 spriteä, ammuksella itsellään 1

        def draygon_kuvassa():
            return all(24 < peli.lue(f"Enemy_{a}Position") - peli.lue(f"Layer1{a}Position") < 200 for a in "XY")

        def piirra(alku, malli, lisaa, tarina, kerros):
            """Kuva, jossa on lisaa spriteä ylimääräisiä: (näkyvät spritet, Draygonin spritet)."""
            peli.lataa(alku)
            isoja, pienia = divmod(lisaa, 8)
            arvot = [peli.lue(kentta + 2 * malli) for kentta in kentat]
            arvot[1] = arvot[1] & ~0x0E00 | 0x0A00              # paletti 5: liman oma on 7 kuten Draygonilla, ja osat lasketaan siitä
            for jarjestys, n in enumerate(n for n in range(18) if n != malli):
                if jarjestys >= isoja + pienia:
                    peli.kirjoita(kentat[0] + 2 * n, 0)
                    continue
                arvot[6] |= 0x1000                              # etuala
                arvot[10:] = 0x60, peli.lue("Layer1XPosition") + 40 + 10 * n, peli.lue("Layer1YPosition") + 100
                for kentta, arvo in zip(kentat, arvot):
                    peli.kirjoita(kentta + 2 * n, arvo)
                if jarjestys < isoja:
                    peli.kirjoita(kentat[9] + 2 * n, iso_kuva)
            for n in range(4):
                peli.kirjoita(peli.osoite("Enemy_shakeTimer") + 0x40 * n, tarina)
            for n in (2, 3):                                    # häntä ja kädet
                peli.kirjoita(peli.osoite("Enemy_layer") + 0x40 * n, kerros)
            for n in pienet(peli):                              # piirretään viimeisinä ja tutkitaan erikseen, joten ne peittäisivät vian
                peli.kirjoita(peli.osoite("Enemy_YPosition") + 0x40 * n, 0x1000)
            peli.aja(2)
            nakyvat = self.spritet(peli)
            return len(nakyvat), sum(sprite[3] >> 1 & 7 == 7 for sprite in nakyvat)
        for siemen in range(40):
            self.ammu(siemen, 40, 2900, kestava=True, pienten_kunto=300)
            malli = next((n for n in range(18) if peli.lue(kentat[0] + 2 * n) in lajit), None)
            if malli is not None and draygon_kuvassa() and peli.lue("NMI_Request", 1):
                break
        else:
            self.fail("sopivaa hetkeä ei tullut")
        alku = peli.tallenna()
        lisaykset = [n for n in range(121) if sum(divmod(n, 8)) <= 17]      # huoneeseen mahtuu mallin lisäksi 17 ammusta
        for kerros in (2, 5):                                   # osat piirretään ennen Samusta tai hänen jälkeensä
            for tarina in (0, 8):
                with self.subTest(kerros=kerros, tarina=tarina):
                    kuvat = [piirra(alku, malli, n, tarina, kerros) for n in lisaykset]
                    maarat = [kuva[0] for kuva in kuvat]
                    self.assertGreater(max(maarat), 110, f"taulukko täyttyi: {maarat}")
                    self.assertLess(min(kuva[1] for kuva in kuvat), kuvat[0][1], "jokin osa jäi pois")
                    self.assertGreaterEqual(min(maarat), maarat[0], maarat)

    def test_raivossa_ei_hidasta(self):
        """Hitaita ruutuja on keskimäärin 14 %. Ennen kevennystä niitä oli 31 %, ja tavallisessa taistelussa niitä on 10 %. Yhden
        taistelun tulos vaihtelee välillä 4-21 %, ja näillä kahdella keskiarvo on 15 % (ennen 27 %)."""
        self.raivoon()
        hitaita = self.ammu(1, 700, 2900, kestava=True, pienten_kunto=300)[1] + self.ammu(2, 700, 2900, kestava=True, pienten_kunto=300)[1]
        self.assertEqual(len(pienet(self.peli)), 4)
        self.assertLess(hitaita / 1400, 0.21)


class HarvinainenRuutu(HarvinaisetTilanteet, KevytApu):
    """Samat vertailut raivossa, kun peli kulkee muuta reittiä kuin tavallisessa taistelussa."""
    kosketuksen_korkeus = "Enemy_YPosition"

    def setUp(self):
        super().setUp()
        self.raivoon()

    def pysy_hengissa(self):
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("Enemy_health", 2900)

    def test_sahkoisku(self):
        self.sahkoiskuun()
        sahkoja = 0
        for _ in range(120):
            self.pysy_hengissa()
            self.askel("x", joka=2)
            sahkoja += self.peli.lue("V2_DR_Sahko") > 0
        self.assertGreater(sahkoja, 20)
        self.tarkista(30, lambda tila: tila["GameState"] == 8)

    def test_kosketus_draygoniin_ja_pieniin(self):
        for ruutu in range(500):
            self.pysy_hengissa()
            if ruutu % 25 == 0:
                kohde = 0x40 * self.arpa.choice((0, 4, 5, 6, 7))
                for suunta in "XY":
                    self.peli.kirjoita(f"Samus{suunta}Position", self.peli.lue(self.peli.osoite(f"Enemy_{suunta}Position") + kohde))
            self.askel(*self.arpa.choice(((), ("a",), ("vasen",))), joka=6)
        self.tarkista(60, lambda tila: tila["GameState"] == 8)

    def test_pienet_tuhoutuvat_ammuttaessa(self):
        tilat, _ = self.ammu(3, 600, 2900, joka=5, pienten_kunto=1)
        self.assertLess(len(pienet(self.peli)), 3)
        self.vertaa_tilat(self.peli, tilat, len(tilat) // 2, len(tilat) // 3)

    def test_draygonin_kuolema(self):
        for _ in range(200):
            self.pysy_hengissa()
            self.askel(joka=0)
        self.assertEqual(len(pienet(self.peli)), 4)
        self.peli.kirjoita("Enemy_health", 1)
        for ruutu in range(900):
            self.peli.kirjoita("Energy", 1499)
            self.peli.kirjoita("SamusInvincibilityTimer", 0x60)
            if self.peli.lue("V2_Vaihe") == 2 and ruutu > 60:   # ammus ei osunut
                self.peli.kirjoita("Enemy_health", 0)
            self.askel("ylos", *(("x",) if ruutu % 10 < 4 else ()), joka=1 if ruutu < 70 else 7)
        self.assertFalse(pienet(self.peli))
        self.tarkista(60, lambda tila: tila["GameState"] == 8)


class PienenLaatat(RaivonApu):
    def alaosa(self):
        """Laatat $D4-$DB ja $E4-$EB."""
        vram = self.peli.vram()
        return vram[0xC000 + 0xD4 * 32:0xC000 + 0xDC * 32] + vram[0xC000 + 0xE4 * 32:0xC000 + 0xEC * 32]

    def koottu(self):
        paikka = self.peli.osoite("V2_DR_Koottu")
        return [self.peli.lue_tavut(paikka + asento, 512) for asento in (0, 512)]

    def test_kootuissa_laatoissa_on_evirin_varit(self):
        def varit(laatat):
            return {sum((laatat[alku + rivi * 2 + taso // 2 * 16 + taso % 2] >> bitti & 1) << taso for taso in range(4))
                    for alku in range(0, len(laatat), 32) for rivi in range(8) for bitti in range(8)}
        evir = varit(self.alaosa())
        self.assertGreater(len(evir), 8)
        for asento in self.koottu():
            self.assertLessEqual(len(varit(asento) ^ evir), 1, "yksi väri jää muiden palojen alle")

    def test_pyrsto_huiskii_ja_laatat_palaavat(self):
        peli = self.peli
        evir = self.alaosa()
        asennot = self.koottu()
        self.assertNotEqual(*asennot)
        self.raivoon()
        nahdyt = set()
        for _ in range(40):
            self.ruutu()
            nahdyt.add(asennot.index(self.alaosa()))
        self.assertEqual(nahdyt, {0, 1})
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 200)
        peli.aja(1, "start")                                    # tauko lataa huoneen laatat takaisin
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.aja(20, "start")
        peli.aja_pelitilaan(0x08)
        for _ in range(4):
            self.ruutu()
        self.assertIn(self.alaosa(), asennot)
        siirra(peli, 0x100, 0x1BB)
        ammu_kunnes(peli, lambda: peli.lue("V2_Vaihe") == 3, ohjuksilla=False)
        for _ in range(40):
            self.ruutu()
            self.assertLessEqual(len(pienet(peli)), 4)
        self.assertEqual(self.alaosa(), evir, "Evirit hautaavat Draygonin omilla laatoillaan")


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


class Karjunta(RaivonApu):
    def test_taistelu_ja_raivo_alkavat_karjunnalla(self):
        self.peli = peli = pomohuoneeseen(DRAYGON, 1)
        self.kunnes_funktio("Function_DraygonBody_FightIntro_Dance", 400)
        peli.kirjoita("DraygonBody_functionTimer", 0x4CE)
        self.assertIn(KARJUNTA, self.aanet(2, 10))
        self.assertEqual(peli.lue("V2_Vaihe"), 1)
        peli.kirjoita("Enemy_health", 2999)
        self.assertIn(KARJUNTA, self.aanet(2, 5))
        self.assertEqual(peli.lue("V2_Vaihe"), 2)

    def test_pienet_rajahtavat_kun_draygon_kuolee(self):
        peli = self.peli
        self.raivoon()
        for _ in range(60):
            self.ruutu()
        peli.kirjoita("Enemy_health", 0)
        paikat = [(pienen(peli, n, "XPosition"), pienen(peli, n, "YPosition")) for n in pienet(peli)]
        self.assertEqual(len(paikat), 4)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 3, 5)
        for x, y in paikat:
            self.assertTrue([a for a, b in spriteoliot(peli) if abs(etumerkilla(a) - etumerkilla(x)) < 12 and abs(b - y) < 12])


class PienenHyokkays(RaivonApu):
    def test_syoksy_on_nopea_loppuu_ja_aanet_kertovat_hyokkayksesta(self):
        peli = self.peli
        self.raivoon()
        kesto, kestot, nopeudet, syoksyssa, laukauksessa = {}, [], set(), [], []
        for _ in range(900):
            ennen = {n: pienen(peli, n, "var0") for n in pienet(peli)}
            ammuksia = len(ammukset(peli, "V2_DR_PienenAmmus"))
            kuultu = self.aanet(2, 1)
            if len(ammukset(peli, "V2_DR_PienenAmmus")) > ammuksia:
                laukauksessa.append(PIENEN_LAUKAUS in kuultu)
            for n in ennen:
                tila = pienen(peli, n, "var0")
                if tila == 4 and ennen[n] == 2:
                    kesto[n] = 0
                    syoksyssa.append(PIENEN_SYOKSY in kuultu)
                    nopeudet.add(round(math.hypot(*(etumerkilla(pienen(peli, n, v)) for v in ("var2", "var3"))) / 256, 1))
                if tila == 4:
                    kesto[n] += 1
                elif ennen[n] == 4:
                    kestot.append(kesto.pop(n))
        self.assertGreaterEqual(len(syoksyssa), 2)
        self.assertTrue(all(syoksyssa) and all(laukauksessa) and laukauksessa, (syoksyssa, laukauksessa))
        self.assertTrue(all(3.3 <= v <= 3.7 for v in nopeudet), nopeudet)
        self.assertGreaterEqual(len(kestot), 2)
        self.assertLessEqual(max(kestot), 60, "syöksy loppuu")


if __name__ == "__main__":
    unittest.main()
