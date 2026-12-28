"""Kevyen ruudun kulun (src/v2/ruutu.asm) vertailu pelin omiin rutiineihin. Jokainen huone, joka käyttää sitä, perii nämä luokat."""
import random
import unittest
from functools import cached_property

from ajuri import symbolit
from kierros import aseta_kyvyt

TAYNNA = 120                                                    # tämän jälkeen spritet eivät ehkä mahdu 128 paikan taulukkoon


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
