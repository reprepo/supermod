"""Vaikeutettu Golden Torizo: Bomb Torizo samassa huoneessa, raivo toisen kuoltua ja se, ettei mikään muutu ilman kytkintä."""
import random
import unittest
from functools import cached_property
from pathlib import Path

from ajuri import Peli, alkuperaiset_symbolit, rakenna, symbolit
from kierros import DRAYGON, GOLDEN_TORIZO, ammu_kunnes, aseta_kyvyt, poistu, siirra
from pudotukset import pudotukset
from v2apu import ammukset, ammus, kuuntele, osoite, pomohuoneeseen, taustan_kirkkaus

GOLDEN, BOMB = 0, 1
OHJUS, SUPEROHJUS = 0x100, 0x200
HUUTO = 0x27                                                    # ääniefektien kirjasto 2
TAISTELUMUSIIKKI = 5
AMMUKSIA_ENINTAAN = 4                                           # asetukset.asm
BOMBIN_KUNTO = 6000
TAYNNA = 120                                                    # tämän jälkeen spritet eivät ehkä mahdu 128 paikan taulukkoon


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

    def test_golden_torizo_valahtaa_osumasta(self):
        def valkoisia():
            self.kestaen()
            self.peli.aja(1)
            return self.peli.lue_tavut(self.peli.osoite("Palettes") + 0x122, 30) == b"\xff\x7f" * 15
        self.assertFalse(any(valkoisia() for _ in range(8)))
        for ruutu in range(200):                                # ladattu laukaus: ohjus ei tehoa
            valkoisia()
            self.peli.aja(1, *(("x",) if ruutu % 6 < 2 else ()))
            for n in range(0, 10, 2):
                tyyppi = self.peli.osoite("SamusProjectile_Types") + n
                if self.peli.lue(tyyppi):
                    self.peli.kirjoita(tyyppi, self.peli.lue(tyyppi) | 0x10)
                    for suunta in "XY":
                        self.peli.kirjoita(self.peli.osoite(f"SamusProjectile_{suunta}Positions") + n, self.lue(GOLDEN, f"Enemy_{suunta}Position"))
            if self.lue(GOLDEN, "Enemy_health") < 16000:
                break
        self.assertLess(self.lue(GOLDEN, "Enemy_health"), 16000)
        self.assertGreater(sum(valkoisia() for _ in range(8)), 1)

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
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: self.peli.lue("MusicTrackIndex") == 0), 60)
        self.peli.aja_kunnes(lambda: self.kestaen(lambda: self.peli.lue("BR_Pomo") > GOLDEN_TORIZO), 600)
        self.assertGreaterEqual(valo(self.peli), ennen)
        self.assertTrue(poistu(self.peli, GOLDEN_TORIZO))

    def test_bomb_torizo_kuolee_ensin(self):
        self.raivo_alkaa(BOMB)

    def test_golden_torizo_kuolee_ensin(self):
        self.raivo_alkaa(GOLDEN)

    def aloita_kuolema(self, kumpi):
        self.kirjoita(kumpi, "Enemy_health", 0)
        self.kirjoita(kumpi, "Torizo_function", osoite(self.peli, "RTS_AAC6AB"))        # kuten viimeisestä osumasta
        kaskylista(self.peli, "InstList_Torizo_DeathSequence_0", kumpi)

    def test_raivo_alkaa_karjunnalla(self):
        for kumpi in (GOLDEN, BOMB):
            with self.subTest(kumpi=kumpi):
                self.peli.lataa(self.alku)
                self.aloita_kuolema(kumpi)
                self.assertIn(HUUTO, kuuntele(self.peli, 2, 2, lambda: self.peli.aja(1)))

    def kuolevat(self, valissa):
        """Kummankin kuolinkohtaus alkaa annetun ruutumäärän välein, ja voitto kirjautuu kerran."""
        for kumpi in (GOLDEN, BOMB):
            self.aloita_kuolema(kumpi)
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
    def test_patsaat_ovat_kivenvarisia_ennen_taistelua(self):
        peli = pomohuoneeseen(GOLDEN_TORIZO, 1)
        rom = rakenna.ROM.read_bytes()
        for paletti, nimi in ((9, "GoldenTorizo_SpritePalette1"), (10, "GoldenTorizo_SpritePalette2"), (15, "BombTorizo_SpritePalette1")):
            alku = rom_paikka(peli.osoite("Palette_Torizo_Initial" + nimi))
            self.assertEqual(peli.lue_tavut(peli.osoite("Palettes") + 32 * paletti + 2, 30), rom[alku + 2:alku + 32], nimi)

    def test_heraaminen_on_hiljainen_ja_taistelu_alkaa_karjunnalla_ja_musiikilla(self):
        peli = pomohuoneeseen(GOLDEN_TORIZO, 1)
        siirra(peli, 0x68, 0x8B)
        siirra(peli, 0x68, 0x130)
        self.assertNotEqual(peli.lue("MusicTrackIndex"), 0)
        siirra(peli, 0x178, 0x190)
        peli.aja_kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 60)
        for _ in range(1500):
            kuultu = kuuntele(peli, 2, 1, lambda: peli.aja(1))
            if peli.lue("V2_Vaihe"):
                break
            self.assertEqual((peli.lue("MusicTrackIndex"), HUUTO in kuultu), (0, False))
        self.assertIn(HUUTO, kuultu | kuuntele(peli, 2, 2, lambda: peli.aja(1)))
        peli.aja_kunnes(lambda: peli.lue("MusicTrackIndex") == TAISTELUMUSIIKKI, 60)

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


class Ruutuvertailu(unittest.TestCase):
    """Sama ruutu samasta tilasta huoneen omalla, kevyemmällä rutiinilla ja pelin omilla rutiineilla."""
    taynna = TAYNNA
    kevyt, pelin = 1, 0                                         # GlobalOffScreenEnemyProcessingFlag
    omat = (("V2_GT_Koot", 128 * 12),)                          # vain kevyen rutiinin muisti: alku ja pituus

    def spritet(self, peli):
        oam = peli.lue_tavut("OAMLow", 0x220)
        tulos = []
        for n in range(128):
            bitit = oam[0x200 + n // 4] >> 2 * (n % 4) & 3
            x = oam[4 * n] - 256 * (bitit & 1)
            if (oam[4 * n + 1] < 0xE0 or oam[4 * n + 1] > 0xF0) and x > -16:
                tulos.append((x, oam[4 * n + 1], oam[4 * n + 2], oam[4 * n + 3], bitit >> 1))
        return tulos

    def muisti(self, peli):
        """Koko työmuisti ilman paikkoja, jotka saavat erota: niitä luetaan vain sen laskun ajan, joka ne kirjoittaa."""
        muisti = bytearray(peli.lue_tavut(0x7E0000, 0x10000) + peli.lue_tavut(0x7F0000, 0x10000))
        for eka, loppu in (("DP_Temp00", "DP_BlocksToUpdate"), ("OAMLow", "OAMStack"), ("APU_UploadingFlag", "APU_SoundQueueLib1"),
                           ("BotwoonSpitAngleParam", "APU_UploadingFlag"),              # pelin päivitys, joka alkaa ruudun alussa
                           ("Temp_AbsoluteXDistanceFromEnemyToSamus", "NumberOfTimesMainEnemyRoutineExecuted"),
                           ("EnemyAIPointer", "BackupEnemyAIPointer"), ("DisableDrawingOfEnemies", "ActiveEnemyIndicesStackPointer"),
                           ("EnemySpritemapEntryPointerDuringCollision", "SamusTargetXPosition"),
                           ("CollisionIndex", "SamusInvincibilityTimer"), ("NumberOfDemoSets", 0xA7),           # pino
                           ("GlobalOffScreenEnemyProcessingFlag", 2), ("EnemyIndex", 2),
                           ("MapTilesExplored", 0x100),                                 # kartan ruutu merkitään ruutua myöhemmin
                           ("SpriteObjectIndex", 2), (0x7E05B8, 4),  # hitaat ruudut
                           ("V2_GT_OmaPiirto", 2),
                           ("V2_GT_Muita", 0x26), *self.omat):
            alku = (symbolit()[eka] if isinstance(eka, str) else eka) & 0x1FFFF
            loppu = symbolit()[loppu] & 0x1FFFF if isinstance(loppu, str) else alku + loppu
            muisti[alku:loppu] = bytes(loppu - alku)
        lista = symbolit()["InteractiveEnemyIndices"] & 0x1FFFF
        while muisti[lista:lista + 2] != b"\xFF\xFF":
            lista += 2
        loppu = (symbolit()["InteractiveEnemyIndices"] & 0x1FFFF) + 0x42
        muisti[lista:loppu] = bytes(loppu - lista)              # loppumerkin jälkeen on roskaa, jota mikään ei lue
        return bytes(muisti)

    def ruudut(self, peli, tilat, oma):
        for tila, napit in tilat:
            peli.lataa(tila)
            self.assertEqual(peli.lue("GlobalOffScreenEnemyProcessingFlag"), self.kevyt)
            if not oma:
                peli.kirjoita("GlobalOffScreenEnemyProcessingFlag", self.pelin)
            for _ in range(4):                                  # raskas ruutu voi kestää kauemmin kuin yhden kuvan ajan
                peli.aja(1, *napit)
                if peli.lue("NMI_Request", 1):
                    break
            kaytossa = max((n for n in range(128) if peli.lue(peli.osoite("OAMLow") + 4 * n + 1, 1) != 0xF0), default=0)
            yield self.spritet(peli), self.muisti(peli), peli.lue("NumberOfTimesMainEnemyRoutineExecuted"), kaytossa

    def vertaa_tilat(self, peli, tilat, vertailuja_yli, piirtoja_yli):
        """tilat: (tallennus, napit). Kaikkia ei voi verrata: toinen rutiini voi ehtiä pidemmälle, tai spritepaikat loppuvat."""
        kevyet = list(self.ruudut(peli, tilat, True))
        raskaat = list(self.ruudut(peli, tilat, False))
        vertailuja = piirtoja = 0
        for n, (kevyt, raskas) in enumerate(zip(kevyet, raskaat)):
            if kevyt[2] != raskas[2]:
                continue                                        # toinen ehti jo seuraavaan kierrokseen
            vertailuja += 1
            if len(kevyt[0]) != len(raskas[0]):
                self.assertGreater(len(kevyt[0]), 5, "kuva ei tyhjene, vaikka spritepaikat loppuisivat")
            if kevyt[1] != raskas[1]:
                self.fail(f"{n}: {[f'{k:05X}' for k in range(0, 0x20000, 2) if kevyt[1][k:k + 2] != raskas[1][k:k + 2]]}")
            if max(kevyt[3], raskas[3]) > self.taynna or raskas[3] < kevyt[3] // 2:
                continue                                        # paikat loppuivat: pelin oma rutiini aloittaa taulukon alusta
            piirtoja += 1
            self.assertEqual(len(kevyt[0]), len(raskas[0]), n)
            for a, b in zip(kevyt[0], raskas[0]):               # pelin oma virhe siirtää kuvan reunan kuvia pikselin alas
                self.assertEqual((a[0], *a[2:]), (b[0], *b[2:]), n)
                self.assertLessEqual(abs(a[1] - b[1]), 1, n)
        self.assertGreater(vertailuja, vertailuja_yli)
        self.assertGreater(piirtoja, piirtoja_yli)


class KevytRuutu(Ruutuvertailu):
    """Kahden Torizon huoneessa on oma, kevyempi ruudun kulku. Tuloksen pitää olla sama kuin pelin omilla rutiineilla."""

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
        peli = pomohuoneeseen(DRAYGON, 0)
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

    def vertaa(self, siemen, ase, napit=("x",), bomb_elossa=True):
        peli, arpa, tilat, suunta = taisteluun(1), random.Random(siemen), [], ()
        if not bomb_elossa:
            peli.kirjoita(torizo(peli, BOMB, "Enemy_health"), 1)
        for ruutu in range(700):
            peli.kirjoita("Energy", 1499)
            for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
                peli.kirjoita(nimi, 50)
            peli.kirjoita("SelectedHUDItem", ase)
            if bomb_elossa:
                peli.kirjoita(torizo(peli, BOMB, "Enemy_health"), BOMBIN_KUNTO)
            if ruutu % 24 == 0:
                suunta = arpa.choice((("vasen",), ("oikea",), ("a", "vasen"), ("a", "oikea"), ("alas",), ("alas",)))
            nyt = suunta + (napit if ruutu % 12 < 4 else ())
            if ruutu % 5 == 0 and peli.lue("NMI_Request", 1):
                tilat.append((peli.tallenna(), nyt))
            peli.aja(1, *nyt)
        self.vertaa_tilat(peli, tilat, 60, 40)

    def test_ammuttaessa_peli_ei_hidastu(self):
        """Hitaita ruutuja on säteellä keskimäärin 11 %. Ennen kevennystä niitä oli 33 %, ja tavallisessa taistelussa niitä on 18 %.
        Yhden taistelun tulos vaihtelee välillä 3-24 %, joten testi laskee viiden keskiarvon."""
        peli, hitaita = taisteluun(1), 0
        alku = peli.tallenna()
        for siemen in range(5):
            peli.lataa(alku)
            arpa, suunta = random.Random(siemen), ()
            for ruutu in range(1200):
                peli.kirjoita("Energy", 1499)
                peli.kirjoita(torizo(peli, BOMB, "Enemy_health"), BOMBIN_KUNTO)
                if ruutu % 24 == 0:
                    suunta = arpa.choice(((), ("vasen",), ("oikea",), ("a",), ("a", "vasen"), ("a", "oikea")))
                kuvia = peli.lue("NMI_FrameCounter")
                peli.aja(1, *suunta, *(("x",) if ruutu % 10 < 5 else ()))
                hitaita += peli.lue("NMI_FrameCounter") == kuvia
        self.assertLess(hitaita / 6000, 0.21)

    def test_kevyt_ruutu_on_sama_kuin_pelin_oma_sateella(self):
        self.vertaa(5, 0)

    def test_kevyt_ruutu_on_sama_kuin_pelin_oma_superohjuksilla(self):
        self.vertaa(6, 2)

    def test_kevyt_ruutu_on_sama_kuin_pelin_oma_bomb_torizon_kuollessa(self):
        self.vertaa(8, 1, bomb_elossa=False)


class HarvinaisetTilanteet:
    """Vertailut, jotka sopivat jokaiseen kevyen ruudun huoneeseen. Aliluokka asettaa pelin ja kirjoittaa metodin pysy_hengissa."""
    kosketuksen_korkeus = "SamusYPosition"                      # Samus siirtyy pomon kohdalle vain vaakasuunnassa

    @cached_property
    def arpa(self):
        return random.Random(1)

    @cached_property
    def tilat(self):
        return []

    @cached_property
    def nahdyt(self):
        return []

    talletuksesta = 1000                                        # ruutuja edellisestä

    def askel(self, *napit, joka=1):
        """Yksi ruutu. Tila otetaan talteen, kun edellisestä on ainakin joka ruutua
        ja peli on aloittamassa uutta kierrosta. joka = 0: ei talteen.

        Hidastuva peli aloittaa kierroksen vain joka toisella ruudulla, joten tasavälein talletettu ruutu voisi olla aina väärä."""
        self.talletuksesta += 1
        if joka and self.talletuksesta >= joka and self.peli.lue("NMI_Request", 1):
            self.talletuksesta = 0
            self.tilat.append((self.peli.tallenna(), napit))
            self.nahdyt.append({nimi: self.peli.lue(nimi) for nimi in (
                "GameState", "TimeIsFrozenFlag", "SamusProjectile_PowerBombExplosionRadius", "SamusProjectile_BombCounter")})
        self.peli.aja(1, *napit)

    def taistele(self, ruutuja, ase=0, napit=("x",), joka=0):
        """Satunnaista liikettä. joka = joka monesko ruutu talletetaan, 0 = ei mitään."""
        suunta = ()
        for ruutu in range(ruutuja):
            self.pysy_hengissa()
            self.peli.kirjoita("SelectedHUDItem", ase)
            if ruutu % 24 == 0:
                suunta = self.arpa.choice((("vasen",), ("oikea",), ("a", "vasen"), ("a", "oikea"), ("alas",), ("alas",)))
            self.askel(*suunta, *(napit if ruutu % 12 < 4 else ()), joka=joka)

    def anna(self, esine):
        aseta_kyvyt(self.peli, self.peli.lue("CollectedItems") | esine, self.peli.lue("CollectedBeams"))

    def laske_power_bomb(self):
        """Samus menee palloksi ja laskee pommin. Osuma nostaisi hänet pallosta, joten suoja on päällä."""
        self.peli.kirjoita("PowerBombs", 50)
        for ruutu in range(300):
            if self.peli.lue("PowerBombs") < 50:
                return
            self.peli.kirjoita("Energy", 1499)
            self.peli.kirjoita("SamusInvincibilityTimer", 60)
            self.peli.kirjoita("SamusKnockbackTimer", 0)
            self.peli.kirjoita("SelectedHUDItem", 3)
            self.askel(*(("alas",) if ruutu % 16 < 6 else ("x",) if ruutu % 16 in (12, 13) else ()), joka=0)
        self.fail("power bombia ei saatu laskettua")

    def osu_samukseen(self):
        """Samus seisoo pomon päällä ilman suojaa, ja energiaa on yksi."""
        for nimi, arvo in (("Energy", 1), ("SamusInvincibilityTimer", 0), ("SamusXPosition", self.peli.lue("Enemy_XPosition")),
                            ("SamusYPosition", self.peli.lue(self.kosketuksen_korkeus))):
            self.peli.kirjoita(nimi, arvo)

    def tarkista(self, tilanteita, ehto):
        """Vertailu, kun talletetuista ruuduista ainakin näin moni on siinä tilanteessa, jota testi tutkii."""
        self.assertGreaterEqual(sum(map(bool, map(ehto, self.nahdyt))), tilanteita, "testi ei päässyt tilanteeseen")
        self.vertaa_tilat(self.peli, self.tilat, len(self.tilat) * 2 // 3, len(self.tilat) // 3)

    def test_xray(self):
        self.anna(0x8000)
        self.taistele(60)
        for _ in range(40):
            self.pysy_hengissa()
            self.askel(joka=0)
        for ruutu in range(130):
            self.pysy_hengissa()
            self.peli.kirjoita("SelectedHUDItem", 5)
            self.peli.kirjoita("SamusInvincibilityTimer", 60)
            self.askel(*(("b", "ylos" if ruutu < 45 else "alas") if ruutu < 90 else ()), joka=2)
        self.tarkista(25, lambda tila: tila["TimeIsFrozenFlag"])

    def test_tauko(self):
        self.taistele(60)
        for ruutu in range(500):
            tila = self.peli.lue("GameState")
            if ruutu > 150 and tila == 8:
                break
            self.askel(*(("start",) if ruutu < 6 or tila == 0xF and ruutu > 120 else ()), joka=tila in (0xC, 0x12))
        for tila in (0xC, 0x12):
            self.assertIn(tila, [nahty["GameState"] for nahty in self.nahdyt])
        self.tarkista(30, lambda tila: tila["GameState"] != 8)

    def test_varatankki(self):
        self.taistele(60)
        for nimi, arvo in (("ReserveTankMode", 1), ("MaxReserveEnergy", 400), ("ReserveEnergy", 200)):
            self.peli.kirjoita(nimi, arvo)
        for _ in range(180):
            if self.peli.lue("GameState") == 8 and not self.tilat:
                self.osu_samukseen()
            self.askel(joka=2 * (self.peli.lue("GameState") == 0x1B))
        self.tarkista(30, lambda tila: tila["GameState"] == 0x1B)

    def test_samuksen_kuolema(self):
        self.taistele(60)
        self.peli.kirjoita("ReserveEnergy", 0)
        for _ in range(200):
            tila = self.peli.lue("GameState")
            if tila > 0x14:
                break
            if tila == 8:
                self.osu_samukseen()
            self.askel()
        self.assertIn(0x13, [nahty["GameState"] for nahty in self.nahdyt])
        self.tarkista(6, lambda tila: tila["GameState"] == 0x14)

    def test_power_bombin_rajahdys(self):
        self.laske_power_bomb()
        for ruutu in range(260):                                # räjähdys alkaa noin 60 ruudun päästä ja kestää noin 150
            self.pysy_hengissa()
            self.askel(*(("vasen",) if ruutu % 60 < 30 else ("oikea",)), joka=2)
        self.tarkista(35, lambda tila: tila["SamusProjectile_PowerBombExplosionRadius"])

    def test_pommit(self):
        self.taistele(500, napit=("alas", "x"), joka=6)
        self.tarkista(10, lambda tila: tila["SamusProjectile_BombCounter"])

    def test_grapple(self):
        self.anna(0x4000)
        self.taistele(500, ase=4, joka=6)
        self.tarkista(60, lambda tila: tila["GameState"] == 8)


class HarvinainenRuutu(HarvinaisetTilanteet, Ruutuvertailu):
    """Kevyen ruudun vertailu tilanteissa, joissa peli kulkee muuta reittiä kuin tavallisessa taistelussa."""

    def setUp(self):
        self.peli = taisteluun(1)

    def pysy_hengissa(self):
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("PowerBombs", 50)
        if self.peli.lue(torizo(self.peli, BOMB, "Enemy_health")):
            self.peli.kirjoita(torizo(self.peli, BOMB, "Enemy_health"), BOMBIN_KUNTO)

    def test_kosketus_kumpaankin_pomoon(self):
        for ruutu in range(500):
            self.pysy_hengissa()
            if ruutu % 30 == 0:
                self.peli.kirjoita("SamusXPosition", self.peli.lue(torizo(self.peli, ruutu // 30 % 2, "Enemy_XPosition")))
            self.askel(*self.arpa.choice(((), ("a",), ("vasen",))), joka=6)
        self.tarkista(60, lambda tila: tila["GameState"] == 8)

    def test_munat(self):
        self.peli.kirjoita(torizo(self.peli, BOMB, "Enemy_health"), 0)
        self.peli.kirjoita(torizo(self.peli, BOMB, "Enemy_properties"), 0x200)
        self.peli.kirjoita("Enemy_health", 0x700)
        munia = 0
        for _ in range(4000):
            self.pysy_hengissa()
            nyt = ammukset(self.peli, "EnemyProjectile_GoldenTorizoEgg")
            munia += bool(nyt)
            if munia > 240:
                break
            self.askel(joka=4 * bool(nyt))
        self.tarkista(40, lambda tila: tila["GameState"] == 8)

    def test_kummankin_kuolinkohtaus(self):
        for kumpi in (GOLDEN, BOMB):
            self.peli.kirjoita(torizo(self.peli, kumpi, "Enemy_health"), 0)
            self.peli.kirjoita(torizo(self.peli, kumpi, "Torizo_function"), osoite(self.peli, "RTS_AAC6AB"))
            kaskylista(self.peli, "InstList_Torizo_DeathSequence_0", kumpi)
        for _ in range(600):
            self.peli.kirjoita("Energy", 1499)
            self.askel(joka=7)
        self.assertEqual(self.peli.lue("BR_Pomo"), GOLDEN_TORIZO + 1, "voitto kirjautui")
        self.tarkista(50, lambda tila: tila["GameState"] == 8)

    def test_kuva_ei_tyhjene_kun_spritepaikat_loppuvat(self):
        """Pomojen taakse lisätään ammuksia yksi kerrallaan, kunnes ne eivät enää mahdu. Samus ja pomot jäävät silti kuvaan."""
        peli = self.peli
        for _ in range(400):
            self.pysy_hengissa()
            self.askel(joka=0)
            if vahingoittavia(peli) and peli.lue("V2_GT_OmaPiirto") == 7:
                break
        malli = next(n for n in range(18) if ammus(peli, n, "ID"))
        kentat = [nimi for nimi in ("ID", "GraphicsIndices", "Timers", "PreInstructions", "InstListPointers", "SpritemapPointers",
                                    "InstructionTimers", "Radii", "Properties", "Var0", "Var1")]
        while not peli.lue("NMI_Request", 1):
            self.askel(joka=0)
        alku, maarat = peli.tallenna(), []
        for lisaa in range(1, 18):
            peli.lataa(alku)
            for n in [n for n in range(18) if n != malli][:lisaa]:
                for kentta in kentat:
                    peli.kirjoita(peli.osoite("EnemyProjectile_" + kentta) + 2 * n, ammus(peli, malli, kentta))
                # neljän spriten kuva, joka ei vaihdu kesken: taulukko täyttyy, olipa malli mikä tahansa
                peli.kirjoita(peli.osoite("EnemyProjectile_SpritemapPointers") + 2 * n,
                              osoite(peli, "EnemyProjSpritemaps_CrocomiresProjectile_0"))
                peli.kirjoita(peli.osoite("EnemyProjectile_InstructionTimers") + 2 * n, 0x60)
                peli.kirjoita(peli.osoite("EnemyProjectile_Properties") + 2 * n, ammus(peli, malli, "Properties") & ~0x1000)  # taka-ala
                peli.kirjoita(peli.osoite("EnemyProjectile_XPositions") + 2 * n, peli.lue("Layer1XPosition") + 40 + 10 * n)
                peli.kirjoita(peli.osoite("EnemyProjectile_YPositions") + 2 * n, peli.lue("Layer1YPosition") + 100)
            peli.aja(2)
            maarat.append(len(self.spritet(peli)))
        self.assertGreater(max(maarat), 110, f"taulukko täyttyi: {maarat}")
        self.assertGreater(min(maarat), 60, maarat)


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
