"""Vaikeutettu Golden Torizo: Bomb Torizo samassa huoneessa, raivo toisen kuoltua ja se, ettei mikään muutu ilman kytkintä."""
import random
import unittest
from pathlib import Path

from ajuri import Peli, alkuperaiset_symbolit, rakenna, symbolit
from kierros import DRAYGON, GOLDEN_TORIZO, ammu_kunnes, aseta_kyvyt, poistu, siirra
from pudotukset import pudotukset
from v2apu import ammukset, ammus, osoite, pomohuoneeseen, taustan_kirkkaus

GOLDEN, BOMB = 0, 1
OHJUS, SUPEROHJUS = 0x100, 0x200
AMMUKSIA_ENINTAAN = 4                                           # asetukset.asm
BOMBIN_KUNTO = 6000


def torizo(peli, kumpi, kentta):
    """Kumman tahansa Torizon muuttujan osoite."""
    return peli.osoite(kentta) + 0x40 * kumpi


def alakertaan(peli):
    for x, y in ((0x68, 0x8B), (0x68, 0x130), (0x178, 0x190)):
        siirra(peli, x, y)


def taisteluun(vaikea):
    peli = pomohuoneeseen(GOLDEN_TORIZO, vaikea)
    alakertaan(peli)
    odota_taistelua(peli)
    return peli


def odota_taistelua(peli):
    peli.aja_kunnes(lambda: peli.lue("Torizo_function") == osoite(peli, "Function_GoldenTorizo_NormalMovement"), 1500)


def kaskylista(peli, nimi, kumpi=GOLDEN):
    peli.kirjoita(torizo(peli, kumpi, "Torizo_linkInstruction"), osoite(peli, "InstList_GoldenTorizo_WalkingLeft_RightLegMoving"))
    peli.kirjoita(torizo(peli, kumpi, "Enemy_instList"), osoite(peli, nimi))
    peli.kirjoita(torizo(peli, kumpi, "Enemy_instTimer"), 1)


def ammu_pomoon(peli, tyyppi, edesta=True):
    """Yksi Samuksen ammus Golden Torizon kohdalle. Pomo katsoo Samukseen päin tai poispäin."""
    peli.aja_kunnes(lambda: peli.lue("Enemy_flashTimer") == 0 and peli.lue("Enemy_instTimer") > 2
                    and peli.lue("Torizo_function") == osoite(peli, "Function_GoldenTorizo_NormalMovement")
                    and peli.lue("Torizo_movementFunction") == osoite(peli, "Function_GoldenTorizo_Movement_Walking"), 600)
    x, y = 0x100, peli.lue("Enemy_YPosition")                   # keskellä huonetta: Samus mahtuu kummallekin puolelle
    peli.kirjoita("Enemy_XPosition", x)
    if peli.lue(torizo(peli, BOMB, "Enemy_ID")):
        peli.kirjoita(torizo(peli, BOMB, "Enemy_XPosition"), 0x30)      # pois ammuksen tieltä
    oikealle = peli.lue("Torizo_graphicalProperties") >= 0x8000
    peli.kirjoita("SamusXPosition", x + (64 if oikealle == edesta else -64))
    peli.kirjoita("SelectedHUDItem", 1 if tyyppi == OHJUS else 2)
    peli.aja(2, "x")
    for n in range(0, 10, 2):
        if peli.lue(peli.osoite("SamusProjectile_Types") + n):
            peli.kirjoita(peli.osoite("SamusProjectile_XPositions") + n, x)
            peli.kirjoita(peli.osoite("SamusProjectile_YPositions") + n, y)
    peli.aja(2)
    peli.kirjoita("SelectedHUDItem", 0)


def valo(peli):
    """Huoneen valo paleteista 2 ja 7. Muissa peli hehkuttaa laavaa myös pimeässä."""
    varit = peli.lue_tavut(peli.osoite("Palettes") + 0x40, 0xC0)
    return sum(int.from_bytes(varit[i:i + 2], "little") >> siirto & 31 for alku in (0, 0xA0) for i in range(alku, alku + 32, 2)
               for siirto in (0, 5, 10))


def vahingoittavia(peli):
    return sum(ammus(peli, n, "ID") != 0 and ammus(peli, n, "Properties") & 0xFFF != 0 for n in range(18))


class Tapaus(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.peli = taisteluun(1)
        cls.alku = cls.peli.tallenna()

    def setUp(self):
        self.peli.lataa(self.alku)

    def lue(self, kumpi, kentta):
        return self.peli.lue(torizo(self.peli, kumpi, kentta))

    def kirjoita(self, kumpi, kentta, arvo):
        self.peli.kirjoita(torizo(self.peli, kumpi, kentta), arvo)

    def kestaen(self, ehto=lambda: False):
        """Ehto, jota odotellessa Samus ei kuole."""
        self.peli.kirjoita("Energy", 1499)
        return ehto()

    def kaada(self, kumpi):
        """Viimeinen osuma tulee Samuksen ammuksesta."""
        ammu_kunnes(self.peli, lambda: self.lue(kumpi, "Enemy_health") == 0, vihollinen=kumpi, ohjuksilla=kumpi == BOMB)

    def odota_poistumista(self, kumpi):
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: self.lue(kumpi, "Enemy_ID") == 0), 600)


class Taistelu(Tapaus):
    def test_molemmat_taistelevat_alusta_asti(self):
        self.assertEqual([self.lue(n, "Enemy_ID") for n in (GOLDEN, BOMB)],
                         [osoite(self.peli, f"EnemyHeaders_{nimi}Torizo") for nimi in ("Golden", "Bomb")])
        self.assertEqual([self.lue(n, "Enemy_health") for n in (GOLDEN, BOMB)], [16000, BOMBIN_KUNTO])
        self.assertEqual(self.peli.lue("V2_Vaihe"), 1)
        self.assertGreater(taustan_kirkkaus(self.peli), 0)
        self.peli.aja_kunnes(lambda: self.lue(BOMB, "Torizo_function") == osoite(self.peli, "Function_Torizo_NormalMovement"), 30)
        self.assertFalse(self.lue(BOMB, "Enemy_properties") & 0x400, "siihen voi osua")
        paikat = set()
        for _ in range(200):
            self.kestaen()
            self.peli.aja(1)
            paikat.add(self.lue(BOMB, "Enemy_XPosition"))
        self.assertGreater(len(paikat), 10)

    def test_golden_torizo_vaistaa_ohjuksen(self):
        ammu_pomoon(self.peli, OHJUS)
        self.assertEqual(self.lue(GOLDEN, "Enemy_health"), 16000)
        self.assertFalse(self.lue(GOLDEN, "Torizo_behavioralProperties") & 0x1000, "ei nappaa")

    def test_golden_torizo_nappaa_ja_heittaa_vain_superohjuksen(self):
        ammu_pomoon(self.peli, SUPEROHJUS)
        self.assertEqual(self.lue(GOLDEN, "Enemy_health"), 16000)
        self.assertTrue(self.lue(GOLDEN, "Torizo_behavioralProperties") & 0x1000, "kädet ylhäällä")
        self.peli.aja_kunnes(lambda: ammukset(self.peli, "EnemyProjectile_GoldenTorizoSuperMissile"), 60)

    def test_vain_toinen_ampuu_kerrallaan_ja_ammuksia_on_enintaan_nelja(self):
        peli, arpa = self.peli, random.Random(1)
        ampuvat = [osoite(peli, "Function_Torizo_Movement_Attacking"), osoite(peli, "Function_GoldenTorizo_Movement_Attacking")]
        hyokkasi, eniten, suunta = set(), 0, "vasen"
        for ruutu in range(5000):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            if ruutu % 40 == 0:
                suunta = arpa.choice(("vasen", "oikea"))
            peli.aja(1, suunta)
            nyt = {n for n in (GOLDEN, BOMB) if self.lue(n, "Torizo_movementFunction") in ampuvat}
            self.assertLess(len(nyt), 2, ruutu)
            hyokkasi |= nyt
            eniten = max(eniten, vahingoittavia(peli))
        self.assertEqual(hyokkasi, {GOLDEN, BOMB})
        self.assertEqual(eniten, AMMUKSIA_ENINTAAN)

    def test_bomb_torizo_lyo_yhta_kovaa_kuin_golden_torizo(self):
        menetys = []
        for kumpi in (GOLDEN, BOMB):
            self.peli.lataa(self.alku)
            self.kirjoita(1 - kumpi, "Enemy_XPosition", 0x30)
            self.kirjoita(1 - kumpi, "Enemy_instTimer", 100)
            self.peli.kirjoita("SamusXPosition", self.lue(kumpi, "Enemy_XPosition"))
            energia = self.peli.lue("Energy")
            self.peli.aja_kunnes(lambda: self.peli.lue("Energy") < energia, 60)
            menetys.append(energia - self.peli.lue("Energy"))
        self.assertEqual(menetys[0], menetys[1])
        self.assertEqual(self.lue(BOMB, "Enemy_ID"), osoite(self.peli, "EnemyHeaders_BombTorizo"))

    def test_bomb_torizon_ammuksissa_on_niiden_omat_varit(self):
        """Pomo on paletissa 7, mutta pallot ja kaaret ovat keltaisia kuten sen omassa huoneessa."""
        for nimi, lista in (("Pallo", "InstList_Torizo_FacingLeft_SpewingChozoOrbs_RightFootFwd_0"),
                            ("Kaari", "InstList_Torizo_FacingLeft_SonicBooms_RightFootForward_0")):
            with self.subTest(nimi):
                self.peli.lataa(self.alku)
                laji = "V2_Ammus_Bomb" + nimi
                kaskylista(self.peli, lista, BOMB)
                self.peli.aja_kunnes(lambda: self.kestaen(lambda: ammukset(self.peli, laji)), 400)
                self.assertEqual({ammus(self.peli, n, "GraphicsIndices") for n in ammukset(self.peli, laji)}, {0})

    def test_bomb_torizo_ei_kiipea_eika_hajoa(self):
        self.kirjoita(BOMB, "Enemy_health", 50)
        for _ in range(900):
            self.kestaen()
            self.peli.aja(1)
            self.assertNotEqual(self.lue(BOMB, "Torizo_function"), osoite(self.peli, "V2_BT_Katossa"))
        self.assertFalse(self.lue(BOMB, "Torizo_behavioralProperties") & 0xC000)

    def test_golden_torizo_munii_vasta_yksin(self):
        self.kirjoita(GOLDEN, "Enemy_health", 0x700)
        for _ in range(1500):
            self.kestaen()
            self.peli.aja(1)
            self.assertFalse(ammukset(self.peli, "EnemyProjectile_GoldenTorizoEgg"))
        self.kaada(BOMB)
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: ammukset(self.peli, "EnemyProjectile_GoldenTorizoEgg")), 4000)


class Ammuslaskuri(Tapaus):
    """Laskuri on hetken nollana kesken ruudun. Ruudun lopussa sen pitää olla oikein, tai Samus voisi ampua liikaa tai ei lainkaan."""

    def tarkista(self, ruutuja, *napit, ase=0):
        peli = self.peli
        for ruutu in range(ruutuja):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("Missiles", 200)
            peli.kirjoita("SuperMissiles", 50)
            peli.kirjoita("SelectedHUDItem", ase)
            peli.aja(1, *napit, *(("x",) if ruutu % 10 < 4 else ()))
            if not peli.lue("NMI_Request", 1):
                continue                                        # ruutu on vielä kesken
            tyypit = peli.lue_tavut("SamusProjectile_Types", 10)
            elossa = sum(any(tyypit[n:n + 2]) for n in range(0, 10, 2))
            self.assertEqual((peli.lue("V2_GT_Laskuri"), peli.lue("SamusProjectile_ProjectileCounter")), (0, elossa), ruutu)
            self.kaytossa = max(self.kaytossa, elossa)

    def test_laskuri_on_oikein_kuolemien_yli(self):
        for ensin in (GOLDEN, BOMB):
            for ase in (0, 1, 2):
                with self.subTest(ensin=ensin, ase=ase):
                    self.kaytossa = 0
                    self.peli.lataa(self.alku)
                    self.tarkista(120, "vasen", ase=ase)
                    for kumpi in (ensin, 1 - ensin):
                        self.kirjoita(kumpi, "Enemy_health", 0)
                        self.kirjoita(kumpi, "Torizo_function", osoite(self.peli, "RTS_AAC6AB"))
                        kaskylista(self.peli, "InstList_Torizo_DeathSequence_0", kumpi)
                        self.tarkista(700, "oikea", ase=ase)
                        self.assertEqual(self.lue(kumpi, "Enemy_ID"), 0)
                        self.tarkista(120, "vasen", ase=ase)
                    self.assertGreater(self.kaytossa, 1)


    def test_laskuri_palaa_vaikka_bomb_torizon_tekoaly_jaa_valiin(self):
        """Grapple-säde vaihtaa pomon tekoälyn yhdeksi ruuduksi pelin jäätymisrutiiniin."""
        peli = self.peli
        laukauksia = 0
        for ruutu in range(300):
            peli.kirjoita("Energy", 1499)
            self.kirjoita(BOMB, "Enemy_XPosition", 0x30)        # kaukana ammuksista
            self.kirjoita(BOMB, "Enemy_AI", 4)
            peli.aja(1, *(("x",) if ruutu % 10 < 4 else ()))
            if not peli.lue("NMI_Request", 1):
                continue
            tyypit = peli.lue_tavut("SamusProjectile_Types", 10)
            elossa = sum(any(tyypit[n:n + 2]) for n in range(0, 10, 2))
            self.assertEqual((peli.lue("V2_GT_Laskuri"), peli.lue("SamusProjectile_ProjectileCounter")), (0, elossa), ruutu)
            laukauksia = max(laukauksia, elossa)
        self.assertGreater(laukauksia, 0)


def volttaa(peli, kunto):
    """Samus voltittaa ladatulla säteellä ilman Screw Attackia Golden Torizon läpi, kun pomolla on näin vähän kuntoa. Palauttaa kunnon."""
    alku = peli.tallenna()
    for x in range(0x60, 0xC0, 8):
        peli.lataa(alku)
        aseta_kyvyt(peli, peli.lue("CollectedItems") & ~0x0008, peli.lue("CollectedBeams"))
        siirra(peli, x, 0x18B)
        peli.kirjoita("SelectedHUDItem", 0)
        if peli.lue(torizo(peli, BOMB, "Enemy_ID")):
            peli.kirjoita(torizo(peli, BOMB, "Enemy_XPosition"), 0x1C0)
        for _ in range(150):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 60)
            peli.aja(1, "x")
        suunta = "oikea" if peli.lue("Enemy_XPosition") > peli.lue("SamusXPosition") else "vasen"
        for ruutu in range(200):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0)
            peli.kirjoita("SamusKnockbackTimer", 0)
            if ruutu == 25:
                peli.kirjoita("Enemy_health", kunto)
            if ruutu > 25:
                peli.kirjoita("SamusXPosition", peli.lue("Enemy_XPosition"))
                peli.kirjoita("SamusYPosition", peli.lue("Enemy_YPosition"))
            volttaa_nyt = peli.lue("ContactDamageIndex") == 4   # osuma nollaa tämän
            peli.aja(1, "x", suunta, *(("a",) if ruutu > 4 else ()))
            if volttaa_nyt and ruutu > 25 and peli.lue("Enemy_health") < kunto:
                return peli.lue("Enemy_health")
    raise AssertionError("voltti ei osu")


class Voltti(Tapaus):
    """Pelin oma kosketusrutiini vie kunnon nollaan käynnistämättä kuolinkohtausta. Vaikeutettuna kunto 0 tarkoittaa kuolemaa."""

    def test_voltti_ei_vie_viimeista_kuntoa(self):
        self.assertEqual(volttaa(self.peli, 100), 1)
        self.peli.aja(3)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 1, "raivo ei ala, koska molemmat elävät")
        self.kaada(GOLDEN)
        self.peli.aja(3)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 2)
        self.odota_poistumista(GOLDEN)

    def test_voltti_ei_lopeta_taistelua_bomb_torizon_kuoltua(self):
        self.kaada(BOMB)
        self.odota_poistumista(BOMB)
        self.assertEqual(volttaa(self.peli, 100), 1)
        self.peli.aja(3)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 2, "taistelu jatkuu")

    def test_kuoleva_ei_heraa_voltista(self):
        self.kirjoita(GOLDEN, "Enemy_health", 0)
        self.kirjoita(GOLDEN, "Torizo_function", osoite(self.peli, "RTS_AAC6AB"))
        kaskylista(self.peli, "InstList_Torizo_DeathSequence_0")
        for _ in range(60):
            self.peli.kirjoita("ContactDamageIndex", 4)
            self.peli.kirjoita("SamusXPosition", self.peli.lue("Enemy_XPosition"))
            self.kestaen()
            self.peli.aja(1)
            self.assertEqual(self.lue(GOLDEN, "Enemy_health"), 0)


class Raivo(Tapaus):
    def raivo_alkaa(self, kuolee):
        jaa = 1 - kuolee
        ennen = valo(self.peli)
        self.kaada(kuolee)
        self.peli.aja(2)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 2)
        self.assertEqual(valo(self.peli), 0)
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: valo(self.peli)), 200)
        self.assertLess(valo(self.peli), ennen)
        self.odota_poistumista(kuolee)
        self.assertEqual(self.peli.lue("BR_Pomo"), GOLDEN_TORIZO, "voittoa ei vielä kirjata")
        self.assertGreater(self.lue(jaa, "Enemy_health"), 0)
        # eloon jääneen käskyt kuluvat puolitoista kertaa niin nopeasti
        funktio = osoite(self.peli, ("Function_GoldenTorizo_NormalMovement", "Function_Torizo_NormalMovement")[jaa])
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: self.lue(jaa, "Torizo_function") == funktio), 600)
        self.kirjoita(jaa, "Enemy_instTimer", 100)
        self.peli.aja(20)
        self.assertAlmostEqual(self.lue(jaa, "Enemy_instTimer"), 70, delta=1)
        self.kaada(jaa)
        self.peli.aja(2)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 3)
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: self.peli.lue("BR_Pomo") > GOLDEN_TORIZO), 600)
        self.assertGreaterEqual(valo(self.peli), ennen)
        self.assertTrue(poistu(self.peli, GOLDEN_TORIZO))

    def test_bomb_torizo_kuolee_ensin(self):
        self.raivo_alkaa(BOMB)

    def test_golden_torizo_kuolee_ensin(self):
        self.raivo_alkaa(GOLDEN)

    def kuolevat(self, valissa):
        """Kummankin kuolinkohtaus alkaa annetun ruutumäärän välein, ja voitto kirjautuu kerran."""
        for kumpi in (GOLDEN, BOMB):
            self.kirjoita(kumpi, "Enemy_health", 0)
            self.kirjoita(kumpi, "Torizo_function", osoite(self.peli, "RTS_AAC6AB"))    # kuten viimeisestä osumasta
            kaskylista(self.peli, "InstList_Torizo_DeathSequence_0", kumpi)
            self.peli.aja(valissa)
        kirjaukset, pomo = 0, GOLDEN_TORIZO
        for _ in range(800):                                    # kaksi räjähdystä yhtä aikaa hidastaa peliä
            self.kestaen()
            self.peli.aja(1)
            kirjaukset += self.peli.lue("BR_Pomo") != pomo
            pomo = self.peli.lue("BR_Pomo")
            self.assertFalse(pudotukset(self.peli), "kuolleet eivät pudota mitään")
        self.assertEqual((kirjaukset, pomo), (1, GOLDEN_TORIZO + 1))
        self.assertEqual([self.peli.lue("V2_" + n) for n in ("Vaihe", "Pimea", "Hiljaisuus")], [3, 0, 0])
        self.assertTrue(poistu(self.peli, GOLDEN_TORIZO))

    def test_molemmat_kuolevat_samalla_ruudulla(self):
        self.kuolevat(0)

    def test_molempien_kuolinkohtaus_on_kesken_yhta_aikaa(self):
        self.kuolevat(40)


class Alku(unittest.TestCase):
    def test_patsas_istuu_alakerrassa_eika_siihen_voi_osua(self):
        peli = pomohuoneeseen(GOLDEN_TORIZO, 1)
        self.assertGreater(taustan_kirkkaus(peli), 0)
        siirra(peli, 0x68, 0x8B)
        siirra(peli, 0x68, 0x130)
        siirra(peli, 0xA0, 0x190)                               # patsaan kohdalla
        energia = peli.lue("Energy")
        paikka = peli.lue(torizo(peli, BOMB, "Enemy_XPosition"))
        for ruutu in range(200):
            peli.aja(1, *(("x",) if ruutu % 12 < 4 else ()))
        self.assertEqual((peli.lue("Energy"), peli.lue(torizo(peli, BOMB, "Enemy_health"))), (energia, BOMBIN_KUNTO))
        self.assertEqual(peli.lue(torizo(peli, BOMB, "Enemy_XPosition")), paikka)
        siirra(peli, 0x178, 0x190)
        self.assertEqual(taustan_kirkkaus(peli), 0, "herätessä pimeää")
        odota_taistelua(peli)
        peli.aja(2)
        self.assertGreater(taustan_kirkkaus(peli), 0)


def rom_paikka(osoite_):
    return (osoite_ >> 16 & 0x7F) * 0x8000 + (osoite_ & 0x7FFF)


class KevytPiirto(unittest.TestCase):
    """Kahden Torizon huoneessa piirto ja osumat lasketaan kevyemmin. Tuloksen pitää olla sama kuin pelin omilla rutiineilla."""

    def test_muiden_huoneiden_rutiineihin_ei_tule_lisakuormaa(self):
        """Näitä ajetaan joka huoneessa joka ruudulla, ja tavallinen peli on valmiiksi hidastumisen rajalla."""
        rom, alku = rakenna.ROM.read_bytes(), Path(rakenna.ALKUP_ROM).read_bytes()
        nimet = alkuperaiset_symbolit()
        hyppy = rom_paikka(nimet["Determine_Which_Enemies_to_Process_resetIndex"]) - 3      # Draygonin ja Spore Spawnin haara
        for eka, vika in (("Draw_Samus_Projectiles_Enemies_and_EnemyProjectiles", "Record_EnemySpawnData"),
                          ("Determine_Which_Enemies_to_Process", "NormalEnemyFrozenAI"),
                          ("EnemyCollisionHandling", "Enemy_vs_Samus_CollisionHandling_ExtendedSpritemap")):
            for paikka in range(rom_paikka(nimet[eka]), rom_paikka(nimet[vika])):
                if paikka not in (hyppy + 1, hyppy + 2):
                    self.assertEqual(rom[paikka], alku[paikka], f"{eka}: {paikka:X}")

    def test_draygonin_vihollislista_on_sama_kuin_pelin_oman_silmukan(self):
        """Ensimmäisen paikan käsittelee oma rutiini, jos huone tutkii myös kuvan ulkopuoliset viholliset."""
        rom = bytearray(rakenna.ROM.read_bytes())
        nimet = alkuperaiset_symbolit()
        hyppy = rom_paikka(nimet["Determine_Which_Enemies_to_Process_resetIndex"]) - 3
        rom[hyppy + 1:hyppy + 3] = (nimet["Determine_Which_Enemies_to_Process_loopProcessOffscreen"] & 0xFFFF).to_bytes(2, "little")
        polku = rakenna.RAKENNUS / "pelin_lista.sfc"
        polku.write_bytes(rom)
        peli = pomohuoneeseen(DRAYGON, 1)
        self.assertEqual(peli.lue("GlobalOffScreenEnemyProcessingFlag"), 0xFFFF)
        alku = peli.tallenna()

        def listat(peli):
            """Listat ja viholliset, kun yksi paikka on tavallinen, aineeton, poistettava, tyhjä tai uudelleen syntyvä."""
            tulos = []
            for paikka in (0, 1, 31):
                for tunnus, ominaisuudet in ((None, 0x2000), (None, 0x2400), (None, 0x2200), (0, 0x2000), (osoite(peli, "EnemyHeaders_Respawn"), 0)):
                    peli.lataa(alku)
                    if tunnus is not None:
                        peli.kirjoita(torizo(peli, paikka, "Enemy_ID"), tunnus)
                    peli.kirjoita(torizo(peli, paikka, "Enemy_properties"), ominaisuudet)
                    peli.aja(2)
                    tulos.append([peli.lue_tavut(nimi, koko) for nimi, koko in (
                        ("ActiveEnemyIndices", 0x44), ("InteractiveEnemyIndices", 0x44), ("Enemy_ID", 0x800))])
            return tulos
        oma = listat(peli)
        self.assertEqual(oma, listat(Peli(polku)))
        self.assertGreater(len({str(t) for t in oma}), 5, "tapaukset eroavat toisistaan")

    def pelin_omilla_rutiineilla(self):
        rom = bytearray(rakenna.ROM.read_bytes())
        for nimi in ("V2_GT_KumpiPiirtaa", "V2_GT_LaskuriPois"):
            rom[rom_paikka(symbolit()[nimi])] = 0x60            # RTS: peli piirtää itse eikä ammuslaskuria nollata
        polku = rakenna.RAKENNUS / "raskas_torizo.sfc"
        polku.write_bytes(rom)
        return polku

    def spritet(self, peli):
        oam = peli.lue_tavut("OAMLow", 0x220)
        tulos = []
        for n in range(128):
            bitit = oam[0x200 + n // 4] >> 2 * (n % 4) & 3
            x = oam[4 * n] - 256 * (bitit & 1)
            if (oam[4 * n + 1] < 0xE0 or oam[4 * n + 1] > 0xF0) and x > -16:
                tulos.append((x, oam[4 * n + 1], oam[4 * n + 2], oam[4 * n + 3], bitit >> 1))
        return tulos

    def ruudut(self, peli, tilat, oma_lista):
        for tila, napit in tilat:
            peli.lataa(tila)
            self.assertEqual(peli.lue("GlobalOffScreenEnemyProcessingFlag"), 1)
            if not oma_lista:
                peli.kirjoita("GlobalOffScreenEnemyProcessingFlag", 0)
            alku = peli.lue("NMI_FrameCounter")
            peli.aja(2, *napit)
            valmis = peli.lue("NMI_Request", 1) and peli.lue("NMI_FrameCounter") == alku + 2    # kumpikaan ruutu ei myöhästynyt
            yield valmis, self.spritet(peli), [peli.lue_tavut(nimi, koko) for nimi, koko in (
                ("Enemy_ID", 0x80), ("SamusProjectile_Types", 10), ("EnemyProjectile_ID", 0x24), ("SamusXPosition", 2), ("Energy", 2),
                ("SamusProjectile_ProjectileCounter", 2))]

    def test_kevyt_ja_alkuperainen_antavat_saman_tuloksen(self):
        peli, arpa, tilat, suunta = taisteluun(1), random.Random(5), [], "vasen"
        for ruutu in range(1500):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita(torizo(peli, BOMB, "Enemy_health"), BOMBIN_KUNTO)
            if ruutu % 40 == 0:
                suunta = arpa.choice(("vasen", "oikea"))
            napit = (suunta,) + (("x",) if ruutu % 12 < 4 else ()) + (("a",) if ruutu % 80 < 20 else ())
            if ruutu % 5 == 0:
                tilat.append((peli.tallenna(), napit))
            peli.aja(1, *napit)
        kevyet = list(self.ruudut(peli, tilat, True))
        raskaat = list(self.ruudut(Peli(self.pelin_omilla_rutiineilla()), tilat, False))
        vertailuja = 0
        for n, (kevyt, raskas) in enumerate(zip(kevyet, raskaat)):
            if not (kevyt[0] and raskas[0]):
                continue
            vertailuja += 1
            self.assertEqual(kevyt[2], raskas[2], n)
            self.assertEqual(len(kevyt[1]), len(raskas[1]), n)
            for a, b in zip(kevyt[1], raskas[1]):               # pelin oma virhe siirtää kuvan reunan kuvia pikselin alas
                self.assertEqual((a[0], *a[2:]), (b[0], *b[2:]), n)
                self.assertLessEqual(abs(a[1] - b[1]), 1, n)
        self.assertGreater(vertailuja, 50)


class Tavallinen(unittest.TestCase):
    def test_ilman_kytkinta_voltti_vie_kunnon_nollaan_kuten_ennenkin(self):
        self.assertEqual(volttaa(taisteluun(0), 100), 0)

    def test_ilman_kytkinta_pomo_on_alkuperainen(self):
        peli = taisteluun(0)
        self.assertEqual(peli.lue("Enemy_health"), 13500)
        self.assertEqual(peli.lue(torizo(peli, BOMB, "Enemy_ID")), 0, "huoneessa on vain yksi pomo")
        ammu_pomoon(peli, OHJUS)
        self.assertEqual(peli.lue("Enemy_health"), 13500)
        self.assertFalse(peli.lue("Torizo_behavioralProperties") & 0x1000, "väistää eikä nappaa")
        peli.aja_kunnes(lambda: peli.lue("Torizo_function") == osoite(peli, "Function_GoldenTorizo_NormalMovement"), 100)
        kaskylista(peli, "InstList_GoldenTorizo_CaughtSuper_FacingLeft_LeftLegFwd")
        peli.aja_kunnes(lambda: ammukset(peli, "EnemyProjectile_GoldenTorizoSuperMissile"), 60)


if __name__ == "__main__":
    unittest.main()
