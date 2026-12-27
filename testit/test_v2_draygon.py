"""Vaikeutettu Draygon: syöksy suoraan alas, lattialle jäävä lima, ristituli, korjautuvat tykit ja limasade."""
import unittest

from kierros import DRAYGON, ammu_kunnes, poistu, siirra
from v2apu import ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

TYKIT = {0x8804: (2, 18), 0x8806: (29, 15), 0x8808: (29, 21)}   # rikkoutumislippu: ylälohkon sarake ja rivi
YLATYKKI = 0x8802                       # rikki jo tultaessa
KORJAUSAIKA = 900


def funktio(peli):
    return peli.lue("DraygonBody_function")


def tykin_plm(peli, lippu):
    return next(i for i in range(0, 0x50, 2)
                if peli.lue(peli.osoite("PLM_IDs") + i) and peli.lue(peli.osoite("PLM_Vars") + i) == lippu)


def riko(peli, lippu):
    """Kuin superohjus olisi osunut tykkiin."""
    plm = tykin_plm(peli, lippu)
    peli.kirjoita(peli.osoite("PLM_Timers") + plm, 0x0200)


def rikki(peli, lippu):
    return peli.lue(0x7E0000 + lippu)


def lohkot(peli, lippu):
    """Tykin neljä lohkoa ja niiden BTS:t."""
    x, y = TYKIT[lippu]
    paikat = [32 * (y + dy) + x + dx for dy in (0, 1) for dx in (0, 1)]
    return [(peli.lue(peli.osoite("LevelData") + 2 * p), peli.lue(peli.osoite("BTS") + p, 1)) for p in paikat]


def makaavat(peli):
    return [n for n in ammukset(peli, "EnemyProjectile_DraygonGoop") + ammukset(peli, "EnemyProjectile_V2Pisara")
            if ammus(peli, n, "PreInstructions") == osoite(peli, "V2_DR_LimaMakaa")]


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


class KytkinPoisPaalta(Alku):
    vaikea = 0

    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 6000)
        self.taisteluun()
        self.assertEqual(peli.lue("DraygonBody_swoopYAcceleration"), 0x18)
        riko(peli, 0x8804)
        for _ in range(KORJAUSAIKA + 200):
            energia = peli.lue("Energy")
            peli.aja(1)
            self.assertIn(energia - peli.lue("Energy"), (0, 32, 40), "alkuperäinen vahinko on 32 tai 40")
            self.assertFalse(makaavat(peli))
            self.assertLess(funktio(peli), osoite(peli, "V2_DR_Init"))
        self.assertTrue(rikki(peli, 0x8804))
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x0E), bytes(0x0E))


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
        peli.kirjoita("Enemy_health", 2500)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 5)
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 300)
        self.assertEqual(taustan_kirkkaus(peli), himmea, "tanssin valo on sama kuin raivon")

    def test_tykit_ovat_hiljaa_koko_alkutanssin(self):
        peli = self.peli
        self.kunnes(lambda: peli.lue("V2_Pimea"), 150)
        ruutuja = 0
        while peli.lue("V2_Vaihe") == 0:
            self.ruutu()
            ruutuja += 1
            self.assertFalse(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))
        self.assertGreater(ruutuja, 1200, "tanssi kestää yhtä kauan kuin tavallisena")
        for _ in range(40):                                     # ja vielä hetken taistelun alettua
            self.ruutu()
            self.assertFalse(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))

    def test_alkutanssi_on_pimea_ja_hiljainen(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 7000)
        valoisa = taustan_kirkkaus(peli)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 150)
        pimea = taustan_kirkkaus(peli)
        self.assertLess(pimea, valoisa / 2)
        self.taisteluun()
        self.ruutu()
        self.assertGreater(taustan_kirkkaus(peli), pimea)
        self.assertGreaterEqual(peli.lue("DraygonBody_swoopYAcceleration"), 0x30)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5, 60)


class Taistelu(Alku):
    def setUp(self):
        super().setUp()
        self.taisteluun()
        siirra(self.peli, 0x100, 0x1BB)

    def syoksyyn(self):
        self.peli.kirjoita("V2_Askeleet", 9)
        self.kunnes_funktio("V2_DR_F_Varoitus", 700)

    def poly(self, kohta):
        """Pölypilvet laskeutumispaikan pohjalla."""
        paikat = [[self.peli.lue(self.peli.osoite(f"SpriteObjects_{nimi}") + 2 * n) for n in range(32)]
                  for nimi in ("InstListPointers", "XPositions", "YPositions")]
        return [x for lista, x, y in zip(*paikat) if lista and 0x1B0 <= y < 0x1C0 and abs(x - kohta) < 0x30]

    def raivoon(self):
        self.peli.kirjoita("Enemy_health", 2500)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 5)

    def test_syoksy_varoittaa_lukitsee_paikan_ja_nousee_pois(self):
        peli = self.peli
        self.syoksyyn()
        self.assertGreater(peli.lue("V2_Pimea"), 0)
        varoitus = 0
        while funktio(peli) == osoite(peli, "V2_DR_F_Varoitus"):
            self.ruutu()
            varoitus += 1
            if varoitus == 60:                                  # paikka on jo lukossa: Samus ehtii alta pois
                kohta = peli.lue("Enemy_XPosition")
                self.assertTrue(self.poly(kohta), "pohja pöllyää lukitulla paikalla")
                siirra(peli, kohta - 0x60, 0x1BB, askel=16)
        self.assertGreaterEqual(varoitus, 60)
        self.assertAlmostEqual(kohta, 0x100, delta=8)
        self.kunnes_funktio("V2_DR_F_Pohjalla", 90)
        self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")), (kohta, 0x188))
        self.assertEqual(peli.lue("V2_Pimea"), 0)
        self.assertGreaterEqual(len(ammukset(peli, "EnemyProjectile_DraygonGoop")), 2, "lima roiskuu")
        self.kunnes_funktio("V2_DR_F_Nousee", 60)
        oikealle = [osoite(peli, f"Function_DraygonBody_{nimi}Right_Setup") for nimi in ("Swoop", "Goop")]
        self.kunnes(lambda: funktio(peli) in oikealle, 120)

    def test_tykit_ampuvat_tomahdyksen_jalkeen_ja_poly_varoittaa(self):
        peli = self.peli
        self.syoksyyn()
        for ammus_ in ammukset(peli, "EnemyProjectile_DraygonWallTurret"):      # vanha laukaus voi olla vielä ilmassa
            peli.kirjoita(peli.osoite("EnemyProjectile_ID") + 2 * ammus_, 0)
        siirra(peli, 0x60, 0x1BB, askel=16)
        self.kunnes_funktio("V2_DR_F_Pohjalla", 200)
        for _ in range(12):
            self.ruutu()
        pilvet = {(peli.lue(peli.osoite("SpriteObjects_XPositions") + 2 * n), peli.lue(peli.osoite("SpriteObjects_YPositions") + 2 * n))
                  for n in range(32) if peli.lue(peli.osoite("SpriteObjects_InstListPointers") + 2 * n)}
        self.assertIn((0x34, 0x12F), pilvet, "vasen tykki pöllyää ennen laukausta")
        self.assertFalse(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))
        self.kunnes(lambda: ammukset(peli, "EnemyProjectile_DraygonWallTurret"), 40)
        self.assertIn(funktio(peli), [osoite(peli, f"V2_DR_F_{nimi}") for nimi in ("Pohjalla", "Nousee")])

    def laukauksia_tomahdyksen_jalkeen(self):
        """Montako tykkiä ampuu, kun Draygon on pohjalla tai nousee. Vanhat ammukset jäävät paikoilleen."""
        peli = self.peli
        self.kunnes_funktio("V2_DR_F_Pohjalla", 300)
        self.kunnes(lambda: peli.lue("V2_DR_Tuli") == 1, 60)
        ennen = len(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))
        self.ruutu()
        self.assertIn(funktio(peli), [osoite(peli, f"V2_DR_F_{nimi}") for nimi in ("Pohjalla", "Nousee")])
        return len(ammukset(peli, "EnemyProjectile_DraygonWallTurret")) - ennen

    def laukaukset(self, raivo):
        peli = self.peli
        if raivo:
            self.raivoon()
        alku, tulos = peli.tallenna(), []
        for viive in range(0, 200, 25):                         # syöksy alkaa eri tilanteista: limaa, pisaroita ja laukauksia on eri verran
            peli.lataa(alku)
            for _ in range(viive):
                self.ruutu()
            self.syoksyyn()
            tulos.append(self.laukauksia_tomahdyksen_jalkeen())
        return tulos

    def test_varoitettu_laukaus_tulee_syoksyn_jalkeen(self):
        tulos = self.laukaukset(False)
        self.assertEqual(set(tulos), {2}, tulos)

    def test_varoitettu_laukaus_tulee_syoksyn_jalkeen_raivossa(self):
        tulos = self.laukaukset(True)
        self.assertEqual(set(tulos), {2}, tulos)

    def test_varoitettu_laukaus_tulee_vaikka_ammusraja_on_taynna(self):
        peli = self.peli
        self.kunnes(lambda: peli.lue("V2_DR_Tuli") == 1 and not peli.lue("V2_Pimea"), 400)
        id_, polya = peli.osoite("EnemyProjectile_ID"), osoite(peli, "EnemyProjectile_MiscDust")
        for n in range(8):
            if peli.lue(id_ + 2 * n) == 0:
                peli.kirjoita(id_ + 2 * n, polya)
        ennen = len(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))
        self.ruutu()
        self.assertEqual(len(ammukset(peli, "EnemyProjectile_DraygonWallTurret")), ennen + 2)

    def test_raivossa_syoksyja_on_kaksi_perakkain(self):
        self.raivoon()
        self.syoksyyn()
        for seuraava in ("V2_DR_F_Nousee", "V2_DR_F_Varoitus", "V2_DR_F_Nousee"):
            self.kunnes_funktio(seuraava, 300)
        self.kunnes(lambda: funktio(self.peli) != osoite(self.peli, "V2_DR_F_Nousee"), 120)
        self.assertNotEqual(funktio(self.peli), osoite(self.peli, "V2_DR_F_Varoitus"), "kolmatta ei tule")

    def test_syoksy_tulee_viimeistaan_neljannella_hyokkayksella(self):
        peli = self.peli
        peli.kirjoita("V2_Askeleet", 3)
        self.kunnes_funktio("V2_DR_F_Varoitus", 700)

    def test_vasen_ja_oikea_tykki_ampuvat_yhta_aikaa(self):
        """Kumpikin vuoro alkaa samasta tilanteesta, jotta Draygon ei ehdi napata Samusta kesken testin."""
        peli = self.peli
        alku = peli.tallenna()
        paikat = set()
        for vuoro in (2, 4):
            peli.lataa(alku)
            peli.kirjoita("V2_DR_Vuoro", vuoro)
            peli.kirjoita("V2_DR_Tuli", 1)
            self.kunnes(lambda: ammukset(peli, "EnemyProjectile_DraygonWallTurret"), 60)
            tykit = ammukset(peli, "EnemyProjectile_DraygonWallTurret")
            self.assertEqual(sorted(ammus(peli, n, "XPositions") for n in tykit), [0x34, 0x1CC])
            paikat |= {ammus(peli, n, "YPositions") for n in tykit}
        self.assertEqual(paikat, {0x12F, 0x101, 0x15E})

    def test_tykit_odottavat_valoa(self):
        peli = self.peli
        peli.kirjoita("V2_Pimea", 60)
        peli.kirjoita("V2_DR_Tuli", 1)
        for _ in range(90):
            self.ruutu()
            self.assertFalse(ammukset(peli, "EnemyProjectile_DraygonWallTurret"))

    def rikottu_korjautuu(self, lippu):
        peli = self.peli
        ehja = lohkot(peli, lippu)
        riko(peli, lippu)
        self.kunnes(lambda: rikki(peli, lippu), 30)
        self.assertNotEqual(lohkot(peli, lippu), ehja)
        peli.kirjoita(peli.osoite("V2_DR_Rikki") + lippu - 0x8804, KORJAUSAIKA - 100)
        rikkoutui = peli.ruutu
        self.kunnes(lambda: not rikki(peli, lippu), 130)
        self.assertGreaterEqual(peli.ruutu - rikkoutui, 95)
        self.kunnes(lambda: lohkot(peli, lippu) == ehja, 20)
        riko(peli, lippu)                                       # ja sen voi rikkoa uudestaan
        self.kunnes(lambda: rikki(peli, lippu), 30)

    def test_tykit_korjautuvat(self):
        for lippu in TYKIT:
            with self.subTest(hex(lippu)):
                self.rikottu_korjautuu(lippu)
        self.assertTrue(rikki(self.peli, YLATYKKI), "vasen ylätykki pysyy rikki")

    def test_tykki_ei_korjaudu_kun_grapple_on_kiinni_siina(self):
        """Rikottuun tykkiin tarttuva Samus polttaa Draygonin, joten tykki ei saa vaihtua kesken otteen."""
        peli = self.peli
        riko(peli, 0x8804)
        self.kunnes(lambda: rikki(peli, 0x8804), 30)
        peli.kirjoita("V2_DR_Tuli", 0x7FFF)                     # tykin osuma irrottaisi Grapplen
        peli.kirjoita("V2_Askeleet", 0)                         # ei syöksyä kesken testin
        siirra(peli, 0x68, 0x12F, askel=16)
        peli.aja(1, "vasen")
        peli.kirjoita("SelectedHUDItem", 4)
        peli.aja(5)                                             # laukaus vaatii uuden painalluksen
        for _ in range(20):
            peli.kirjoita("V2_DR_Rikki", 0)
            peli.kirjoita("SamusYSpeed", 0)
            peli.kirjoita("SamusYPosition", 0x12F)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1, "x")
        kiinni = ("Connected_LockedInPlace", "Connected_Swinging")
        self.assertIn(peli.lue("GrappleBeam_Function"), [osoite(peli, "GrappleBeamFunction_" + nimi) for nimi in kiinni])
        peli.kirjoita("V2_DR_Rikki", KORJAUSAIKA - 5)
        for _ in range(30):
            peli.kirjoita("Energy", 1499)
            peli.aja(1, "x")
            self.assertTrue(rikki(peli, 0x8804))
        peli.aja(1)
        self.kunnes(lambda: not rikki(peli, 0x8804), 40)

    def test_raivossa_sataa_limaa_joka_jaa_lattialle(self):
        peli = self.peli
        valoisa = taustan_kirkkaus(peli)
        self.raivoon()
        siirra(peli, 0x60, 0x1BB)
        peli.kirjoita("V2_DR_Sade", 1)
        self.kunnes(lambda: ammukset(peli, "EnemyProjectile_V2Pisara"), 700)
        pisara = ammukset(peli, "EnemyProjectile_V2Pisara")[0]
        korkeus = ammus(peli, pisara, "YPositions")
        for _ in range(25):
            self.ruutu()
            self.assertEqual(ammus(peli, pisara, "YPositions"), korkeus, "pisara roikkuu ensin paikallaan")
        self.kunnes(lambda: makaavat(peli), 900)
        lima = makaavat(peli)[0]
        self.assertEqual(ammus(peli, lima, "YPositions"), 0x1C8)
        self.assertLess(taustan_kirkkaus(peli), valoisa)
        for _ in range(500):
            self.ruutu()
            self.assertLessEqual(len(makaavat(peli)), 3)

    def test_lattian_lima_hidastaa_samusta_ja_katoaa(self):
        peli = self.peli
        self.raivoon()
        siirra(peli, 0x60, 0x1BB)
        peli.kirjoita("V2_DR_Sade", 1)
        self.kunnes(lambda: makaavat(peli) and not peli.lue("XSpeedDivisor"), 1200)
        lima = makaavat(peli)[0]
        siirra(peli, ammus(peli, lima, "XPositions"), 0x1BB, askel=8)
        self.kunnes(lambda: peli.lue("XSpeedDivisor"), 30)
        siirra(peli, 0x60, 0x100)
        peli.kirjoita("Enemy_health", 0)
        self.kunnes(lambda: not makaavat(peli), 10)


    def test_limat_katoavat_lattialta_kuollessa(self):
        peli = self.peli
        self.raivoon()
        siirra(peli, 0x60, 0x1BB)
        peli.kirjoita("V2_DR_Sade", 1)
        self.kunnes(lambda: makaavat(peli), 1200)
        peli.kirjoita("V2_Vaihe", 3)                            # kuoleva osuma asettaa tämän
        self.kunnes(lambda: not makaavat(peli), 10)

    def test_rikottu_tykki_polyaa_ennen_korjautumista(self):
        peli = self.peli
        riko(peli, 0x8804)
        self.kunnes(lambda: rikki(peli, 0x8804), 30)
        peli.kirjoita("V2_DR_Rikki", KORJAUSAIKA - 150)
        polya = 0
        for _ in range(400):
            self.ruutu()
            if not rikki(peli, 0x8804):
                break
            paikat = [[peli.lue(peli.osoite(f"SpriteObjects_{nimi}") + 2 * n) for n in range(32)]
                      for nimi in ("InstListPointers", "XPositions", "YPositions")]
            polya += any(lista and abs(x - 0x34) < 16 and abs(y - 0x12F) < 16 for lista, x, y in zip(*paikat))
        self.assertFalse(rikki(peli, 0x8804))
        self.assertGreater(polya, 40)

    def test_syoksy_pysyy_irti_seinista(self):
        peli = self.peli
        alku = peli.tallenna()
        for samus, kohta in ((0x38, 0x68), (0x1C0, 0x190)):
            peli.lataa(alku)
            siirra(peli, samus, 0x1BB, enintaan=200)
            self.syoksyyn()
            self.kunnes_funktio("V2_DR_F_Putoaa", 200)
            self.assertEqual(peli.lue("Enemy_XPosition"), kohta)

    def test_katoaa_vasta_kuvan_ylapuolella_vaikka_samus_on_ylhaalla(self):
        peli = self.peli
        self.syoksyyn()
        self.kunnes_funktio("V2_DR_F_Nousee", 400)
        while funktio(peli) == osoite(peli, "V2_DR_F_Nousee"):
            korkeus = etumerkilla(peli.lue("Enemy_YPosition"))
            peli.kirjoita("SamusXPosition", 0x100)
            peli.kirjoita("SamusYPosition", 0x60)
            self.ruutu()
        self.assertLess(korkeus, -0x40)


class Voitto(Alku):
    def test_voittaa_ilman_ammuksia_ja_huoneesta_paasee(self):
        peli = self.peli
        self.taisteluun()
        siirra(peli, 0x80, 0x1B0)
        for ammusnimi in ("Missiles", "SuperMissiles", "PowerBombs"):
            peli.kirjoita(ammusnimi, 0)
        ammu_kunnes(peli, lambda: peli.lue("BR_Pomo") > DRAYGON, ohjuksilla=False)
        self.assertEqual(peli.lue("Missiles"), 0)
        self.assertEqual(peli.lue("V2_Vaihe"), 3)
        self.assertEqual(peli.lue("V2_ValoTaso"), 0)
        peli.kirjoita("Energy", 1499)
        self.assertTrue(poistu(peli, DRAYGON))
        self.assertEqual(peli.lue("XSpeedDivisor"), 0)


if __name__ == "__main__":
    unittest.main()
