"""Tavallinen peli HARD-pomoilla: valinta uuden pelin alussa, tallennuspaikan merkintä, vahinko, voitot ja kuolema."""
import re
import struct
import unittest

import tgapu
from ajuri import Peli, rakenna
from hardpeliapu import pelissa, pomon_luokse, siirry_ovesta
from kierros import (BOMB_TORIZO, CROCOMIRE, GOLDEN_TORIZO, MOTHER_BRAIN, POMOT, SPORE_SPAWN, ceresiin, huone, kaada, kulje,
                     poistu, siirra, valikosta_ceresiin, voitettu)
from test_peruspeli import OVET
from test_v2_kierros import kaada_vaikea_crocomire
from v2apu import ammukset, ammus, osoite

TUNNUKSET = ("BT", "SS", "KR", "CR", "PH", "BO", "DR", "GT", "RI", "MB")      # samassa järjestyksessä kuin POMOT
MERKINNAT, PAIKKOJEN_LOPPU, SUMMAT = 0x1330, 0x1324, 0x1FE0       # pelin omat summat ja valittu paikka ovat lopussa


def kerroin(numero):
    """Pomon vahingon kerroin neljäsosina säätötiedostosta (peruspelin HARD)."""
    saadot = (rakenna.REPO / "src/v2/asetukset.asm").read_text(encoding="utf-8")
    nimi = "BT_PerusVahinko" if numero == BOMB_TORIZO else f"{TUNNUKSET[numero]}_Vahinko"
    return int(re.search(rf"^!V2_{nimi}\s*=\s*(\d+)", saadot, re.M)[1])


def valikkoon(sram=None):
    """Asetusvalikko. sram = tallennukset, joiden paikka A valitaan, muuten paikka on tyhjä."""
    peli = Peli()
    if sram:
        peli.kirjoita_tavut(0x700000, sram)
    peli.asetusvalikkoon()
    peli.aja(8)
    return peli


def hard_ceresiin(peli):
    """Uusi HARD-peli valikosta intron läpi Ceresiin, jossa peli tallentaa itsensä."""
    peli.asetusvalikkoon()
    peli.aja(8)
    peli.paina("oikea")
    valikosta_ceresiin(peli)
    peli.aja(30)


def rivi(peli, numero):
    """Valikon rivin sana NORMAL tai HARD: (sana, kirkas) näkyvistä. Ylä- ja alapuolikkaan pitää olla samaa väriä."""
    nakyvat = []
    for sana, sarake, pituus in (("NORMAL", 15, 6), ("HARD", 23, 4)):
        alku = peli.osoite("GameOptionsMenuTilemap") + numero * 0x40 + sarake * 2
        laatat = [int.from_bytes(peli.lue_tavut(alku + puolikas + 2 * n, 2), "little") for puolikas in (0, 0x40) for n in range(pituus)]
        if any(laatta & 0x3FF not in (0x0F, 0) for laatta in laatat):
            varit = {laatta & 0x1C00 for laatta in laatat}
            assert len(varit) == 1, varit
            nakyvat.append((sana, varit == {0}))
    return nakyvat


def tallenna(peli, paikka=0):
    """Tallennus tapahtuu Ceresin lopussa: kuva pimenee ja peli tallennetaan nykyiseen paikkaan."""
    peli.kirjoita("SaveSlotSelected", paikka)
    peli.kirjoita("GameState", 0x21)
    peli.aja_pelitilaan(0x22)
    peli.aja(30)


START_GAME, BOSS_RUSH = 5, 8                    # valikon rivit laattoina
NORMAL_VALITTU, HARD_VALITTU = [("NORMAL", True), ("HARD", False)], [("NORMAL", False), ("HARD", True)]


class Valikko(unittest.TestCase):
    def test_uuden_pelin_vaikeus_vaihtuu_omalla_rivillaan(self):
        peli = valikkoon()
        self.assertEqual((rivi(peli, START_GAME), rivi(peli, BOSS_RUSH)), (NORMAL_VALITTU, NORMAL_VALITTU))
        for nappi, odotus in (("oikea", HARD_VALITTU), ("vasen", NORMAL_VALITTU), ("vasen", HARD_VALITTU)):
            peli.paina(nappi)
            self.assertEqual((rivi(peli, START_GAME), rivi(peli, BOSS_RUSH)), (odotus, NORMAL_VALITTU))
        peli.paina("alas")
        peli.paina("oikea")
        self.assertEqual((rivi(peli, START_GAME), rivi(peli, BOSS_RUSH)), (HARD_VALITTU, HARD_VALITTU))
        peli.paina("oikea")
        self.assertEqual((peli.lue("V2_PeliValinta"), peli.lue("V2_Valinta")), (1, 0))

    def test_boss_rushin_vaikeus_ei_riipu_pelin_vaikeudesta(self):
        for peli_hard, kierros_hard in ((1, 0), (0, 1)):
            peli = valikkoon()
            if peli_hard:
                peli.paina("oikea")
            peli.paina("alas")
            if kierros_hard:
                peli.paina("oikea")
            peli.paina("a")
            peli.aja_pelitilaan(8)
            self.assertEqual((peli.lue("BR_Tila"), peli.lue("BR_Vaikea")), (1, kierros_hard))
            self.assertTrue(kulje(peli, "oikea", hyppien=True))
            self.assertEqual(peli.lue("BR_Vaikea"), kierros_hard)

    def test_tallennetun_hard_pelin_vaikeus_ei_vaihdu(self):
        peli = Peli()
        peli.alkuun(hard_ceresiin)
        self.assertEqual((peli.lue("BR_Vaikea"), peli.lue("V2_PeliValinta")), (0, 1), "Ceres on alkuperäinen")
        peli = valikkoon(peli.sram())
        self.assertEqual(rivi(peli, START_GAME), [("HARD", True)])
        peli.paina("oikea")
        self.assertEqual((rivi(peli, START_GAME), peli.lue("V2_PeliValinta")), ([("HARD", True)], 1))
        peli.paina("start")
        peli.aja_pelitilaan(0x1F, 6, 7, 8)
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("V2_PeliValinta")), (0, 1))

    def test_tavallisen_tallennuksen_rivi_on_ennallaan(self):
        alkuperainen = Peli(rakenna.ALKUP_ROM)
        alkuperainen.alkuun(ceresiin)
        alkuperainen.aja(30)
        peli = valikkoon(alkuperainen.sram())
        self.assertEqual(rivi(peli, START_GAME), [])
        peli.paina("oikea")
        self.assertEqual((rivi(peli, START_GAME), peli.lue("V2_PeliValinta")), ([], 0))


class Tallennus(unittest.TestCase):
    def tallennuspaikat(self, sram):
        return bytes(sram[:PAIKKOJEN_LOPPU]), bytes(sram[SUMMAT:])

    def merkinta(self, peli, paikka):
        return peli.lue_tavut(0x700000 + MERKINNAT + 4 * paikka, 4)

    def test_hard_tallennus_eroaa_vain_merkinnalla(self):
        """HARD-pelin tallennuspaikka on tavulleen sama kuin tavallisen, ja merkintä on paikkojen ulkopuolella."""
        muistit = []
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            ennen = peli.sram()
            tallenna(peli)
            muistit.append(peli.sram())
            muuttuneet = [n for n, (a, b) in enumerate(zip(ennen, muistit[-1])) if a != b and PAIKKOJEN_LOPPU <= n < SUMMAT]
            self.assertEqual(set(muuttuneet) - set(range(MERKINNAT, MERKINNAT + 4 * vaikea)), set())
        self.assertEqual(*map(self.tallennuspaikat, muistit))
        self.assertNotEqual(*muistit)

    def test_vanha_tallennus_latautuu_ja_tallentuu_kuten_alkuperaisessa(self):
        alku = Peli(rakenna.ALKUP_ROM)
        alku.alkuun(ceresiin)
        alku.aja(30)
        vanha, tulokset = alku.sram(), []
        for rom in (rakenna.ALKUP_ROM, None):
            peli = Peli(rom)
            peli.kirjoita_tavut(0x700000, vanha)
            peli.asetusvalikkoon()
            peli.aja(8)
            peli.paina("start")
            peli.aja_pelitilaan(0x1F, 6, 7, 8)
            peli.aja_pelitilaan(8)
            peli.aja(60)
            ladattu = {nimi: peli.lue(nimi) for nimi in ("Energy", "MaxEnergy", "RoomPointer", "CollectedItems", "SamusXPosition")}
            peli.kirjoita("Missiles", 5)
            for nimi in ("IGTFrames", "IGTSeconds", "IGTMinutes", "IGTHours"):
                peli.kirjoita(nimi, 1)
            tallenna(peli)
            tulokset.append((ladattu, peli.sram()))
        self.assertEqual(tulokset[0][0], tulokset[1][0])
        self.assertEqual(tulokset[0][1], tulokset[1][1], "koko tallennusmuisti on sama kuin alkuperäisessä")
        self.assertNotEqual(tulokset[0][1], vanha)

    def test_normal_peli_samaan_paikkaan_poistaa_merkinnan(self):
        peli = pelissa(1)
        tallenna(peli)
        hard = peli.sram()
        self.assertNotEqual(self.merkinta(peli, 0), b"\xff" * 4)
        self.assertEqual(self.merkinta(peli, 1), b"\xff" * 4)
        peli = pelissa(0)
        peli.kirjoita_tavut(0x700000, hard)
        tallenna(peli)
        self.assertEqual(self.merkinta(peli, 0), bytes(4))

    def test_muun_romin_tallennus_ei_ole_hard(self):
        """Merkintä on sidottu tallennuksen summaan: kun paikkaan tallentaa merkintää tuntematon peli, se ei enää päde."""
        peli = pelissa(1)
        tallenna(peli)
        hard = bytearray(peli.sram())
        kaytto = lambda sram: rivi(valikkoon(bytes(sram)), START_GAME)
        self.assertEqual(kaytto(hard), [("HARD", True)])
        kohta = 0x10 + 0x10                                         # yksi sana tallennuksesta ja kaikki neljä summaa
        muutos = lambda paikka, ero: hard.__setitem__(slice(paikka, paikka + 2),
                                                      (int.from_bytes(hard[paikka:paikka + 2], "little") + ero & 0xFFFF).to_bytes(2, "little"))
        muutos(kohta, 1)
        for summa in (0x0, 0x1FF0):
            muutos(summa, 1)
        for kaanteinen in (0x8, 0x1FF8):
            muutos(kaanteinen, -1)
        self.assertEqual(kaytto(hard), [])

    def test_kopio_on_samaa_vaikeutta(self):
        peli = pelissa(1)
        tallenna(peli)
        peli = self.tallennuspaikkoihin(peli.sram())
        self.tallennusvalikko(peli, 3, 8, 0xA, 0xC)                 # DATA COPY, lähde A, kohde B
        self.assertEqual(self.merkinta(peli, 1), self.merkinta(peli, 0))
        self.assertEqual(self.merkinta(peli, 2), b"\xff" * 4)
        self.assertEqual(bytes(peli.sram()[0x66C:0xCC8]), bytes(peli.sram()[0x10:0x66C]))

    def test_normal_kopio_hard_paikan_paalle_on_normal(self):
        """Paikka A on NORMAL ja B HARD. A kopioidaan B:n päälle."""
        peli = pelissa(1)
        tallenna(peli, 1)
        hard = peli.sram()
        peli = pelissa(0)
        peli.kirjoita_tavut(0x700000, hard)
        tallenna(peli, 0)
        self.assertNotIn(self.merkinta(peli, 1), (bytes(4), b"\xff" * 4))
        peli = self.tallennuspaikkoihin(peli.sram())
        self.tallennusvalikko(peli, 3, 8, 0xA, 0xC)
        self.assertEqual(bytes(peli.sram()[0x66C:0xCC8]), bytes(peli.sram()[0x10:0x66C]))
        self.assertEqual(self.merkinta(peli, 1), bytes(4))

    def test_poistetun_hard_pelin_paikkaan_voi_aloittaa_normalin(self):
        peli = pelissa(1)
        tallenna(peli)
        peli = self.tallennuspaikkoihin(peli.sram())
        self.tallennusvalikko(peli, 4, 0x16, 0x18, 0x1A)            # DATA CLEAR, paikka A
        peli = valikkoon(peli.sram())
        self.assertEqual((rivi(peli, START_GAME), peli.lue("V2_PeliValinta")), (NORMAL_VALITTU, 0))
        valikosta_ceresiin(peli)
        peli.aja(30)
        self.assertEqual((peli.lue("BR_Vaikea"), peli.lue("V2_PeliValinta")), (0, 0))
        self.assertEqual(rivi(valikkoon(peli.sram()), START_GAME), [], "uusi tallennus ei ole HARD")

    def test_tallennusruudussa_lukee_hard_vain_hard_paikan_kohdalla(self):
        """Paikka A on HARD, B NORMAL ja C tyhjä. Muuten ruutu on laatalleen sama kuin alkuperäisessä pelissä samoilla tallennuksilla."""
        peli = pelissa(1)
        tallenna(peli, 0)
        hard = peli.sram()
        peli = pelissa(0)
        peli.kirjoita_tavut(0x700000, hard)
        tallenna(peli, 1)
        sram = peli.sram()
        malli, ruutu = (self.ruudun_laatat(self.tallennuspaikkoihin(sram, rom)) for rom in (rakenna.ALKUP_ROM, None))
        odotetut = {7 * 32 + 3 + n: 0x206A + ord(kirjain) - ord("A") for n, kirjain in enumerate("HARD")}
        odotetut.update({7 * 32 + 21 + n: 0x206A + ord(kirjain) - ord("A") for n, kirjain in enumerate("DEATHS")})
        odotetut[7 * 32 + 30] = 0x2060
        self.assertEqual({n: b for n, (a, b) in enumerate(zip(malli, ruutu)) if a != b}, odotetut)

        peli = self.tallennuspaikkoihin(sram)
        self.tallennusvalikko(peli, 4, 0x16, 0x18, 0x1A)            # DATA CLEAR, paikka A
        ruutu = self.ruudun_laatat(self.tallennuspaikkoihin(peli.sram()))
        self.assertEqual({laatta & 0x3FF for laatta in ruutu[7 * 32 + 3:7 * 32 + 7]}, {0xF}, "poistetun paikan merkki häviää")

    def ruudun_laatat(self, peli):
        return struct.unpack("<1024H", peli.lue_tavut("MenuTilemap", 0x800))

    def test_harjoittelussa_kaynti_ei_muuta_hard_pelia(self):
        """HARD-paikasta Training Groundsin huoneeseen ja takaisin: huone on tavallinen, ja paikan peli jatkuu HARDina."""
        peli = pelissa(1)
        tallenna(peli)
        sram = peli.sram()
        peli = Peli()
        peli.kirjoita_tavut(0x700000, sram)
        tgapu.listalle(peli)
        tgapu.huoneeseen(peli, 0)
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("BR_Vaikea")), (2, 0))
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(20)
        peli.paina("select")
        tgapu.odota_lista(peli)
        peli.paina("b")
        peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, tgapu.ASETUKSET), 900)
        peli.aja(20)
        self.assertEqual(rivi(peli, START_GAME), [("HARD", True)])
        self.assertEqual(peli.lue_tavut(0x700000, 0x1340), sram[:0x1340])
        while peli.lue("MenuOptionIndex"):
            peli.paina("ylos")
        peli.paina("start")
        peli.aja_pelitilaan(0x1F, 6, 7, 8)
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("V2_PeliValinta")), (0, 1))

    def tallennusvalikko(self, peli, rivi_, *tilat):
        """Paikasta A alas riville rivi_ ja A-painallus siinä ja jokaisessa tilassa (PauseMenu_MenuIndex)."""
        for _ in range(rivi_):
            peli.paina("alas", jalkeen=10)
        peli.paina("a", jalkeen=12)
        for tila in tilat:
            peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == tila)
            peli.paina("a", jalkeen=30 if tila == tilat[-1] else 12)

    def tallennuspaikkoihin(self, sram, rom=None):
        peli = Peli(rom)
        peli.kirjoita_tavut(0x700000, sram)
        peli.aja_pelitilaan(4, hakkaa=("start",))
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja(10)
        return peli


class Kuolema(unittest.TestCase):
    def test_kuoleman_jalkeen_peli_jatkuu_hardina(self):
        """Pomolle kuollut palaa tallennukseen, jossa kaikki on tavallista, ja pomo on taas HARD."""
        peli = pelissa(1)
        tallenna(peli)
        peli.aja_pelitilaan(8)
        pomon_luokse(BOMB_TORIZO, peli=peli)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x1A)
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja_pelitilaan(8, hakkaa=("a",))
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("BR_Vaikea"), peli.lue("V2_PeliValinta")), (0, 0, 1))
        self.assertNotEqual(peli.lue("RoomPointer"), huone(peli, "RoomHeader_BombTorizo"))
        pomon_luokse(BOMB_TORIZO, peli=peli)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)


class Vahinko(unittest.TestCase):
    def osuma(self, peli, vahinko=40):
        """Energia, jonka yksi pelin oma ammus vie, kun Samuksella ei ole pukua."""
        peli.kirjoita("EquippedItems", 0)
        peli.kirjoita("Energy", 1499)
        ammus = 0x22                                                # viimeinen paikka: pomo täyttää ne alusta alkaen
        for kentta, arvo in (("ID", peli.osoite("EnemyProjectile_MiscDust") & 0xFFFF), ("Radii", 0x0808), ("Properties", vahinko),
                             ("XPositions", peli.lue("SamusXPosition")), ("YPositions", peli.lue("SamusYPosition")),
                             ("PreInstructions", peli.osoite("RTS_8684FB") & 0xFFFF), ("InstructionTimers", 100)):
            peli.kirjoita(peli.osoite("EnemyProjectile_" + kentta) + ammus, arvo)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        peli.aja(1)
        return 1499 - peli.lue("Energy")

    def pomo(self, numero):
        self.assertEqual(self.osuma(pomon_luokse(numero, 0)), 40)
        peli = pomon_luokse(numero, 1)
        self.assertEqual(self.osuma(peli), 40 * kerroin(numero) // 4)

    def test_muualla_vahinko_on_tavallinen(self):
        """Peruspelin HARDissa muualla on 1,75x vihollisvahinko; NORMALissa tavallinen (ja pomokerroin ei karkaa ulos)."""
        self.assertEqual(self.osuma(pelissa(0)), 40)
        peli = pelissa(1)
        self.assertEqual(self.osuma(peli), 70)
        peli.kirjoita("BR_Vaikea", 1)                               # pomokerroin ei karkaa pomohuoneen ulkopuolelle
        self.assertEqual(self.osuma(peli), 40)


class Voitto(unittest.TestCase):
    """Pomo kaatuu, pelin oma voittolippu tulee, ovesta pääsee pois, ja huoneeseen palatessa kaikki on alkuperäistä."""

    def pomo(self, numero):
        peli = pomon_luokse(numero)
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("BR_Vaikea")), (0, 1))
        self.assertFalse(voitettu(peli, numero))
        if numero == SPORE_SPAWN:                                   # ovi, josta pelaaja on tullut, on jo auki
            peli.kirjoita(peli.osoite("SRAMMirror_Doors") + 4, 0x4000)
        if numero == CROCOMIRE:
            kaada_vaikea_crocomire(peli)
        else:
            kaada(peli, numero)
        self.assertEqual(peli.lue("BR_Pomo"), 0, "boss rushin eteneminen ei kuulu tavalliseen peliin")
        peli.aja(300)
        if numero == MOTHER_BRAIN:
            self.assertNotEqual(peli.lue("TimerStatus"), 0, "pako alkaa")
        if numero == SPORE_SPAWN:
            siirry_ovesta(peli, "Door_SporeSpawn_1")
        else:
            self.assertTrue(poistu(peli, numero), peli.tilanne())
        self.assertEqual(peli.lue("BR_Vaikea"), 0)
        if numero == MOTHER_BRAIN:
            return
        siirry_ovesta(peli, *OVET[POMOT[numero][0]])
        self.assertEqual(peli.lue("BR_Vaikea"), 0, "voitetun pomon huone on alkuperäinen")

    def kesken(self, numero, ovi):
        """Taistelusta kesken poistunut palaa tavalliseen huoneeseen, eikä mitään jää päälle."""
        tilat = []
        for vaikea in (0, 1):
            peli = pomon_luokse(numero, vaikea)
            for _ in range(500):
                peli.kirjoita("Energy", 1499)
                peli.aja(1)
            siirry_ovesta(peli, ovi)
            peli.aja(5)
            self.assertEqual(peli.lue("BR_Vaikea"), 0)
            tilat.append([peli.lue_tavut(*alue) for alue in (("GlobalOffScreenEnemyProcessingFlag", 2), ("EnemyGraphicsDrawnHook", 4),
                                                             ("HDMAObject_ChannelBitflags", 12), ("Palettes", 0x100))])
        self.assertEqual(*tilat)


class BombTorizoPeruspeli(unittest.TestCase):
    """Peruspelin HARD-Bomb Torizo on kevyempi kuin Boss Rush HARDissa; kattoliikkeet ja pudotusraja säilyvät."""

    def suojaa(self, peli):
        peli.kirjoita("Energy", 99)
        peli.kirjoita("SamusInvincibilityTimer", 0x60)

    def odota_taistelua(self, peli):
        peli.aja_kunnes(lambda: peli.lue("Torizo_function") == osoite(peli, "Function_Torizo_NormalMovement"), 1500)

    def test_kunto_raivo_ja_paa(self):
        self.assertEqual(pomon_luokse(BOMB_TORIZO, 0).lue("Enemy_health"), 800)
        peli = pomon_luokse(BOMB_TORIZO, 1)
        self.assertEqual(peli.lue("Enemy_health"), 1200)
        self.odota_taistelua(peli)
        peli.kirjoita("Enemy_health", 510)
        for _ in range(60):
            peli.kirjoita("V2_BT_Odotus", 0)
            self.suojaa(peli)
            peli.aja(1)
        self.assertEqual(peli.lue("V2_Vaihe"), 1, "raivo ei ala vielä kunnossa 510")
        peli.kirjoita("Enemy_health", 499)
        peli.aja_kunnes(lambda: (self.suojaa(peli), peli.lue("V2_Vaihe") == 2)[1], 900)
        # Odota raivon alun kattoliike loppuun
        peli.aja_kunnes(lambda: (self.suojaa(peli), peli.lue("Torizo_function") == osoite(peli, "V2_BT_Katossa") and
                                 peli.lue("V2_BT_Tila") == 8)[1], 1200)
        peli.aja_kunnes(lambda: (self.suojaa(peli), peli.lue("Torizo_function") != osoite(peli, "V2_BT_Katossa"))[1], 120)
        for kunto, irti in ((160, 0), (140, 0x4000)):
            peli.kirjoita("Enemy_health", kunto)
            for _ in range(60):
                peli.kirjoita("V2_BT_Odotus", 0)
                self.suojaa(peli)
                peli.aja(1)
            self.assertEqual(peli.lue("Torizo_behavioralProperties") & 0x4000, irti)

    def test_pommivahinko_ja_katosta_pudotus(self):
        peli = pomon_luokse(BOMB_TORIZO, 1)
        self.odota_taistelua(peli)
        siirra(peli, 0x40, 0xB8)
        peli.kirjoita("Enemy_XPosition", 0xB0)
        peli.kirjoita("Torizo_linkInstruction", osoite(peli, "InstList_Torizo_FacingLeft_Walking_RightLegMoving"))
        peli.kirjoita("Enemy_instList", osoite(peli, "InstList_Torizo_FacingLeft_Walking_RightLegMoving"))
        peli.kirjoita("Enemy_instTimer", 1)
        peli.kirjoita("V2_BT_Odotus", 2000)
        peli.aja_kunnes(lambda: (self.suojaa(peli), peli.lue("Torizo_function") == osoite(peli, "V2_BT_Katossa") and
                                 peli.lue("V2_BT_Tila") == 2)[1], 400)
        # Pommin vahinko 2x: 8 * 2 = 16
        peli.aja_kunnes(lambda: (self.suojaa(peli), ammukset(peli, "V2_Ammus_Pommi"))[1], 80)
        numero = ammukset(peli, "V2_Ammus_Pommi")[0]
        siirra(peli, ammus(peli, numero, "XPositions"), 0xB8)
        peli.kirjoita("EquippedItems", 0)
        peli.kirjoita("Energy", 99)
        peli.kirjoita("SamusInvincibilityTimer", 0)
        for _ in range(90):
            peli.kirjoita(peli.osoite("SamusXPosition"), ammus(peli, numero, "XPositions") or 0x80)
            peli.aja(1)
            if peli.lue("Energy") < 99:
                break
        self.assertEqual(peli.lue("Energy"), 99 - 16)
        # Katosta pudottaminen vaatii yhä 400 vahinkoa (4 ohjusta)
        peli.kirjoita("V2_BT_Ajastin", 290)
        peli.kirjoita("V2_BT_Kunto", peli.lue("Enemy_health"))
        peli.kirjoita("SelectedHUDItem", 1)
        kunto = alussa = peli.lue("Enemy_health")
        osumia = 0
        for ruutu in range(290):
            if peli.lue("V2_BT_Tila") != 2:
                break
            peli.kirjoita("SamusXPosition", peli.lue("Enemy_XPosition"))
            self.suojaa(peli)
            peli.aja(1, "ylos", *(("x",) if ruutu % 8 < 2 else ()))
            osumia += peli.lue("Enemy_health") < kunto
            kunto = peli.lue("Enemy_health")
        self.assertEqual((osumia, alussa - kunto), (4, 400))
        self.assertEqual(peli.lue("V2_BT_Tila"), 4)

    def test_golden_torizon_huoneen_bomb_torizo_ei_muutu(self):
        peli = pomon_luokse(GOLDEN_TORIZO, 1)
        self.assertEqual(peli.lue(peli.osoite("Enemy_health") + 0x40), 6000)


class PowerBomb(unittest.TestCase):
    def test_power_bomb_hajottaa_spore_spawnin_pilven(self):
        """Pilvi luovuttaa HDMA-kanavat räjähdykselle: muuten räjähdys ei näkyisi ja HUD katoaisi sen ajaksi."""
        peli = pomon_luokse(SPORE_SPAWN)
        peli.kirjoita("PowerBombs", 5)
        peli.kirjoita("MaxPowerBombs", 5)

        def ruutu(*napit):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1, *napit)
        for _ in range(12):
            ruutu("oikea")                                          # Samus kääntyy kameraan päin seisovasta asennosta
        while peli.lue("V2_SS_Pilvi") <= 0x4000:
            ruutu()
        peli.kirjoita("SelectedHUDItem", 3)
        for nappi, kesto in (("alas", 4), (None, 8), ("alas", 4), (None, 8), ("alas", 4), (None, 14), ("x", 4)):
            for _ in range(kesto):
                ruutu(*filter(None, [nappi]))
        self.assertEqual(peli.lue("PowerBombs"), 4)
        lippu = lambda: peli.lue("SamusProjectile_PowerBombFlag")
        rajahti = False
        while lippu():
            ruutu()
            if peli.lue("SamusProjectile_PowerBombExplosionRadius") > 0x2000 and not rajahti:
                rajahti = True
                self.assertEqual(peli.lue("V2_SS_Pilvi"), 0)
                kuva = peli.kuva().convert("L")
                self.assertGreater(kuva.crop((0, 8, 80, 30)).getextrema()[1], 100, "HUD näkyy")
        self.assertTrue(rajahti)
        for _ in range(120):
            ruutu()
        self.assertGreater(peli.lue("V2_SS_Pilvi"), 0x1000, "pilvi kasvaa taas, koska kuori on auki")


for _numero, (_nimi, *_) in enumerate(POMOT):
    setattr(Vahinko, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.pomo(numero))
    setattr(Voitto, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.pomo(numero))
for _numero, _ovi in enumerate(("BombTorizo_0", "SporeSpawn_1", "Kraid_0", "Crocomire_1", "Phantoon_0", "Botwoon_0", "Draygon_1",
                                "GoldenTorizo_0", "Ridley_0", "MotherBrain_0")):
    setattr(Voitto, f"test_kesken_{_numero + 1:02}_{POMOT[_numero][0]}",
            lambda self, numero=_numero, ovi=_ovi: self.kesken(numero, "Door_" + ovi))


if __name__ == "__main__":
    unittest.main()
