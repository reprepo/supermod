"""Devmode: piilotettu pomolista, taistelun alku ja loppu, avut ja se, ettei mitään jää päälle tavalliseen peliin."""
import unittest

from ajuri import Peli
from kierros import (CROCOMIRE, DRAYGON, GOLDEN_TORIZO, KRAID, MOTHER_BRAIN, POMOT, SPORE_SPAWN, TILA, aloita_kierros,
                     ammu_kunnes, huone, kaada, mother_brainin_toiseen_vaiheeseen, odota_funktiota, odota_ohjaus, pomon_aseet, pomon_huone, pomon_kyvyt,
                     samus_ohjattavissa, siirra, taustan_vinous, tila)
from test_saapuminen import PAIKAT
from test_valikko import asetusvalikko, hud
import varjoapu
from varjoapu import Varjotaistelu

LISTA, ASETUKSET = 0x10, 3                  # GameOptionsMenuIndex
VAIKEUS, KUOLEMATON, AMMUKSET, RAIVO, KUNTO, VARJO, TG_LOPUT = range(10, 17)     # Dev_Kohta
BOMB_TORIZO, PHANTOON, BOTWOON, RIDLEY = 0, 4, 5, 8
# Kunto raivovaiheesta aloitettaessa. Crocomirella ei ole kuntoa ja Mother Brainilla on oma testi.
RAIVORAJAT = {0: 300, 1: 380, 2: 250, 4: 620, 5: 740, 6: 1490, 7: 3300, 8: 4500}


def avaa_lista(peli):
    peli.aja(2, "l", "r")
    peli.aja(3, "l", "r", "x")
    odota_lista(peli)


def odota_lista(peli, enintaan=900):
    """Palauttaa kuluneet ruudut."""
    ruutuja = peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, LISTA), enintaan)
    peli.aja(4)
    return ruutuja


def pomolistalle(peli):
    peli.asetusvalikkoon()
    peli.aja(8)
    avaa_lista(peli)


def pomolista():
    peli = Peli()
    peli.alkuun(pomolistalle)
    return peli


def kohtaan(peli, kohta):
    """Vie kohdistimen napeilla: alaspäin, ja pomoissa tarvittaessa toiseen palstaan."""
    for _ in range(20):
        nyt = peli.lue("Dev_Kohta")
        if nyt == kohta:
            return
        peli.paina("oikea" if (max(nyt, kohta) < 10 and nyt // 5 != kohta // 5) or (nyt, kohta) == (VARJO, TG_LOPUT) else "alas")
    raise AssertionError(f"kohtaan {kohta} ei pääse")


def taisteluun(peli, numero, *avut):
    for apu in avut:
        kohtaan(peli, apu)
        peli.paina("a")
    kohtaan(peli, numero)
    kaynnista(peli)


def kaynnista(peli):
    peli.paina("a")
    peli.aja_pelitilaan(9, 10, 11, enintaan=900)
    peli.aja_pelitilaan(8, enintaan=900)


def paan_kunto(peli):
    return peli.osoite("Enemy_health") + 0x40


class Lista(unittest.TestCase):
    def test_vain_salainen_yhdistelma_avaa_listan(self):
        peli = asetusvalikko()
        for napit in (("x",), ("l",), ("r",), ("l", "r"), ("l", "x"), ("r", "x"), ("select",), ("y",)):
            peli.paina(*napit)
            peli.aja(30)
            self.assertEqual(peli.lue("GameOptionsMenuIndex"), ASETUKSET, napit)
        avaa_lista(peli)

    def test_kohdistin_kulkee_palstoja_ja_kytkimia(self):
        peli = pomolista()
        reitit = (("alas", [1, 2, 3, 4, VARJO, 10, 11, 12, 13, 14, 0]), ("oikea", [5]), ("alas", [6, 7, 8, 9, TG_LOPUT, 10, 11, 12, 13, 14, 5]),
                  ("ylos", [14, 13, 12, 11, 10, TG_LOPUT, 9, 8, 7, 6, 5]), ("vasen", [0]),
                  ("ylos", [14, 13, 12, 11, 10, VARJO]), ("oikea", [TG_LOPUT]), ("vasen", [VARJO]), ("ylos", [4, 3, 2, 1, 0]))
        for nappi, kohdat in reitit:
            for kohta in kohdat:
                peli.paina(nappi)
                self.assertEqual(peli.lue("Dev_Kohta"), kohta, nappi)

    def test_kytkimet_vaihtuvat_ja_nakyvat(self):
        peli = pomolista()
        kartta = lambda kohta: peli.lue(peli.osoite("GameOptionsMenuTilemap") + ((16 + 2 * (kohta - 10)) * 32 + 21) * 2 + 2)
        for kohta, nappi in ((KUOLEMATON, "a"), (AMMUKSET, "start"), (RAIVO, "vasen"), (KUNTO, "oikea")):
            kohtaan(peli, kohta)
            muuttuja = peli.osoite("Dev_Kytkimet") + 2 * (kohta - VAIKEUS)
            for paalla, laatta in ((1, 0x77), (0, 0x46F)):          # ON kirkkaana, OFF himmeänä
                peli.paina(nappi)
                self.assertEqual((peli.lue(muuttuja), kartta(kohta)), (paalla, laatta))
        self.assertEqual(peli.lue("Dev_Vaikea"), 0)

    def test_ennen_taistelua_b_palaa_asetusvalikkoon(self):
        peli = asetusvalikko()
        valikko = peli.lue_tavut("GameOptionsMenuTilemap", 0x800)
        avaa_lista(peli)
        peli.paina("b")
        peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == ASETUKSET)
        self.assertEqual(peli.lue_tavut("GameOptionsMenuTilemap", 0x800), valikko)

    def test_tg_loput_aukeavat_devmodesta_ilman_ennatyksia(self):
        import tg
        import tgapu

        peli = pomolista()
        kohtaan(peli, TG_LOPUT)
        peli.paina("a")
        peli.aja(20)
        odota_lista(peli)
        self.assertEqual((peli.lue("TG_Valikossa"), peli.lue("Dev_TGLoput")), (1, 1))
        self.assertEqual(peli.lue("TG_Kohta"), tg.TEKNIIKAT.index(tg.LOPUT[0]))
        # Poistuminen nollaa Dev_TGLoput, jotta tavalliseen Training Groundsiin ei jää mitään
        alku = peli.tallenna()
        peli.paina("b")
        peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == ASETUKSET)
        self.assertEqual(peli.lue("Dev_TGLoput"), 0)

        # Kaikki viisi lopputasoa ovat auki, vaikka ennätyksiä ei ole; käynnistetään JUMPS FINAL ja GRAND FINAL
        for nimi in (tg.LOPUT[0], tg.FINAALI):
            with self.subTest(nimi):
                peli.lataa(alku)
                kohta = tg.TEKNIIKAT.index(nimi)
                sivu = next(k for k, s in enumerate(tg.SIVUT.values()) if nimi in s)
                for _ in range(sivu):
                    peli.paina("r")
                while peli.lue("TG_Kohta") != kohta:
                    peli.paina("alas")
                peli.paina("a")
                peli.aja_kunnes(lambda: peli.lue("GameState") != 2, 300)
                tgapu.odota_huone(peli)
                self.assertEqual(peli.lue("TG_Huone"), kohta * tg.TASOJA)
                peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")
                self.assertEqual(peli.lue("TG_EiEnnatysta"), 1)


class Alku(unittest.TestCase):
    def tarkista(self, numero):
        nimi = POMOT[numero][0]
        with self.subTest(nimi):
            peli = pomolista()
            taisteluun(peli, numero)
            self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero))
            paikka = tuple(peli.lue(muuttuja) for muuttuja in ("SamusXPosition", "SamusYPosition", "Layer1XPosition",
                                                               "Layer1YPosition"))
            self.assertEqual(paikka, PAIKAT[numero])
            self.assertEqual(taustan_vinous(peli), [0, 0])
            self.assertEqual({k: peli.lue(k) for k in pomon_kyvyt(numero)}, pomon_kyvyt(numero))
            self.assertEqual(tila(peli), dict(zip(TILA, (1499, 1499, 400, 400, 230, 230))) | pomon_aseet(numero))
            peli.aja(1)
            self.assertEqual(hud(peli, 2), f"{numero + 1:2}/10 ")
            x = peli.lue("SamusXPosition")
            peli.aja(15, "vasen" if numero == MOTHER_BRAIN else "oikea")
            self.assertNotEqual(peli.lue("SamusXPosition"), x, "Samusta voi ohjata heti")

    def test_ensimmaiset_pomot(self):
        for numero in range(5):
            self.tarkista(numero)

    def test_viimeiset_pomot(self):
        for numero in range(5, 10):
            self.tarkista(numero)


class Loppu(unittest.TestCase):
    def voita(self, numero, *avut):
        peli = pomolista()
        taisteluun(peli, numero, *avut)
        kaada(peli, numero)
        self.tarkista_paluu(peli, numero)

    def tarkista_paluu(self, peli, numero):
        aika = tuple(peli.lue(f"BR_Kello{osa}") for osa in ("Minuutit", "Sekunnit", "Ruudut"))
        peli.paina("start")                                         # tauko ei aukea enää
        self.assertLess(odota_lista(peli), 300)
        self.assertLessEqual(abs(peli.lue("BR_KelloRuudut") - aika[2]), 1, "kello pysähtyy voittoon")
        self.assertEqual((peli.lue("Dev_Kohta"), peli.lue("Dev_Tila"), peli.lue("BR_Tila")), (numero, 0, 0))
        kaynnista(peli)                                             # yksi painallus riittää
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero))
        self.assertEqual((peli.lue("BR_Pomo"), peli.lue("Energy"), peli.lue("HyperBeam")), (numero, 1499, 0))

    def test_bomb_torizo_ja_spore_spawn(self):
        self.voita(BOMB_TORIZO)
        self.voita(SPORE_SPAWN)

    def test_kraid(self):
        self.voita(KRAID)

    def test_crocomire(self):
        self.voita(CROCOMIRE)

    def test_phantoon_ja_botwoon(self):
        self.voita(PHANTOON)
        self.voita(BOTWOON)

    def test_draygon(self):
        self.voita(DRAYGON)

    def test_golden_torizo(self):
        self.voita(GOLDEN_TORIZO)

    def test_ridley(self):
        self.voita(RIDLEY)

    def test_mother_brain(self):
        """Koko taistelu kestäisi puoli minuuttia, joten voittolippu kirjoitetaan suoraan. Hyper Beam ei saa jäädä seuraavaan."""
        peli = pomolista()
        taisteluun(peli, MOTHER_BRAIN)
        peli.aja(20)
        self.assertEqual(peli.lue("MusicTrackIndex"), 0, "taistelu alkaa hiljaa kuten kierroksella")
        peli.kirjoita("HyperBeam", 0x8000)
        lippu = peli.osoite("SRAMMirror_Boss") + 5
        peli.kirjoita(lippu, peli.lue(lippu, 1) | 2, 1)
        peli.aja_kunnes(lambda: peli.lue("BR_Pomo") > MOTHER_BRAIN, 10)
        self.tarkista_paluu(peli, MOTHER_BRAIN)

    def test_kuolema(self):
        peli = pomolista()
        taisteluun(peli, RIDLEY, AMMUKSET)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x13, enintaan=10)
        odota_lista(peli)
        self.assertEqual((peli.lue("Dev_Kohta"), peli.lue("Dev_Ammukset"), peli.lue("BR_Tila")), (RIDLEY, 1, 0))
        kaynnista(peli)
        self.assertEqual((peli.lue("RoomPointer"), peli.lue("Energy")), (pomon_huone(peli, RIDLEY), 1499))

    def test_uusi_yritys_alkaa_nopeasti(self):
        """Kuolemasta listaan ja saman pomon uuteen taisteluun: kuoleman animaatiota ja samaa musiikkia ei odoteta."""
        peli = pomolista()
        taisteluun(peli, RIDLEY)
        musiikki = peli.lue("MusicDataIndex"), peli.lue("RoomMusicTrackIndex")
        self.assertEqual(musiikki[0], peli.lue("RoomMusicDataIndex"))
        peli.aja(60)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        self.assertLess(odota_lista(peli), 90)
        alku = peli.ruutu
        kaynnista(peli)
        self.assertLess(peli.ruutu - alku, 240)
        self.assertEqual((peli.lue("MusicDataIndex"), peli.lue("MusicTrackIndex")), musiikki)

    def test_tauolta_selectilla(self):
        peli = pomolista()
        taisteluun(peli, KRAID)
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        self.assertEqual([hud(peli, 1), hud(peli, 2)], ["SELECT", " LIST "])
        peli.paina("select")
        odota_lista(peli)
        self.assertEqual(peli.lue("Dev_Kohta"), KRAID)
        kaynnista(peli)
        peli.paina("start")                                         # tauon voi yhä sulkea tavallisesti
        peli.aja_pelitilaan(15)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)


    def test_tauolta_listaan_kun_ruudulla_on_ammuksia(self):
        """Taistelun ammukset ovat samassa muistissa kuin valikon objektit."""
        peli = pomolista()
        taisteluun(peli, SPORE_SPAWN)
        ammuksia = lambda: sum(peli.lue(peli.osoite("EnemyProjectile_ID") + 2 * n) != 0 for n in range(18))
        peli.aja_kunnes(lambda: ammuksia() >= 4, 900)
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        self.assertGreaterEqual(ammuksia(), 4)
        peli.paina("select")
        odota_lista(peli)
        kaynnista(peli)
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, SPORE_SPAWN))


class Varjo(unittest.TestCase):
    """Varjo-Samus listalta, NORMAL ja HARD: alku, raivosta aloitus, voitto ja kuolema palaavat listaan."""

    def taistelu(self, *avut):
        peli = pomolista()
        taisteluun(peli, VARJO, *avut)
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Varjo"))
        self.assertEqual((peli.lue("SamusXPosition"), peli.lue("SamusYPosition")), (0x30, 0xAB))
        self.assertEqual((peli.lue("Energy"), peli.lue("BR_Vaikea")), (1499, int(VAIKEUS in avut)))
        self.assertEqual({k: peli.lue(k) for k in pomon_kyvyt(MOTHER_BRAIN)}, pomon_kyvyt(MOTHER_BRAIN))
        taistelu = Varjotaistelu(peli=peli)
        taistelu.odota(varjoapu.PEILI)
        return taistelu

    def test_voitto_ja_uusi_yritys(self):
        for avut, kunto in (((), "10000 "), ((VAIKEUS,), "16000 ")):
            taistelu = self.taistelu(KUNTO, *avut)
            peli = taistelu.peli
            self.assertEqual(hud(peli, 2), kunto)
            taistelu.kunto = 0
            taistelu.odota(varjoapu.VALMIS)
            odota_lista(peli)
            self.assertEqual((peli.lue("Dev_Kohta"), peli.lue("Dev_Tila"), peli.lue("BR_Tila")), (VARJO, 0, 0))
            kaynnista(peli)
            self.assertEqual((peli.lue("RoomPointer"), peli.lue("VS_Voitettu")), (huone(peli, "Huone_Varjo"), 0))
            taistelu.odota(varjoapu.PEILI)

    def test_kuolema_ja_tauko(self):
        peli = self.taistelu().peli
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        peli.paina("select")
        odota_lista(peli)
        kaynnista(peli)
        Varjotaistelu(peli=peli).odota(varjoapu.PEILI)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x13, enintaan=10)
        odota_lista(peli)
        self.assertEqual(peli.lue("Dev_Kohta"), VARJO)

    def test_raivosta_aloitus(self):
        for avut in ((), (VAIKEUS,)):
            taistelu = self.taistelu(RAIVO, *avut)
            taistelu.peli.aja(5)
            self.assertEqual(taistelu.kunto, 6999 if avut else 2500)
            self.assertEqual(taistelu.tila, varjoapu.RAIVOON if avut else varjoapu.PEILI)

    def test_varjon_jalkeen_pomo_alkaa_tavallisesti(self):
        peli = self.taistelu().peli
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        peli.paina("select")
        odota_lista(peli)
        taisteluun(peli, MOTHER_BRAIN)
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, MOTHER_BRAIN))

    def test_voiton_jalkeen_ovi_ei_vie_pois_vaan_palaa_listaan(self):
        """SHADOW SAMUS -voiton jälkeen oikea ovi ei vie Mother Brainiin, vaan peli palaa listaan."""
        taistelu = self.taistelu()
        peli = taistelu.peli
        taistelu.kunto = 0
        peli.aja_kunnes(lambda: peli.lue("VS_Voitettu") == 1, 250)
        for i in range(150):
            peli.aja(1, "oikea", *(("x",) if i % 6 < 2 else ()))
            self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Varjo"))
        odota_lista(peli)
        self.assertEqual((peli.lue("Dev_Kohta"), peli.lue("Dev_Tila")), (VARJO, 0))


class Taukohetket(unittest.TestCase):
    """Tauolta listaan taistelun eri kohdissa, joka pomolla: lista ei saa jumittua, ja uusi taistelu alkaa."""

    def tauolta(self, numero):
        peli = pomolista()
        taisteluun(peli, numero, KUOLEMATON)
        for hetki in (5, 300, 700, 400):                            # ruutuja edellisestä
            with self.subTest(hetki=hetki):
                for ruutu in range(hetki):
                    peli.aja(1, *(("x",) if ruutu % 20 < 4 else ()))
                for _ in range(20):                                 # taukoa ei saa, kun pomo pitää Samusta
                    peli.paina("start")
                    if peli.lue("GameState") != 8:
                        break
                    peli.aja(30)
                peli.aja_pelitilaan(15)
                taistelu = peli.tallenna()
                peli.aja(5)
                peli.paina("select")
                odota_lista(peli)
                peli.aja(200)
                peli.paina("ylos")
                peli.paina("alas")
                self.assertEqual(peli.lue("Dev_Kohta"), numero)
                kaynnista(peli)
                self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero))
                peli.lataa(taistelu)
                peli.aja(20, "start")
                peli.aja_pelitilaan(8)


for _numero, _pomo in enumerate(POMOT):
    setattr(Taukohetket, f"test_{_numero + 1:02}_{_pomo[0]}", lambda self, numero=_numero: self.tauolta(numero))


def jonossa(peli):
    """Musiikkijonossa odottavat raidat ja lataukset ($FFxx)."""
    alku, loppu = peli.lue("APU_MusicQueueStartIndex"), peli.lue("APU_MusicQueueNextIndex")
    return [peli.lue(peli.osoite("APU_MusicQueueEntries") + n % 16)
            for n in range(alku, loppu if loppu >= alku else loppu + 16, 2)]


class Musiikki(unittest.TestCase):
    """Äänipiiri kaatuu, jos peli soittaa raidan, jota ladatussa musiikissa ei ole. Peli jumittuu silloin seuraavaan lataukseen."""

    def tarkista_aanipiiri(self, peli):
        """Lataa musiikin. Tila palautetaan."""
        tilanne = peli.tallenna()
        paikka = peli.lue("APU_MusicQueueNextIndex")
        for arvo in (0, 0xFF24):
            peli.kirjoita(peli.osoite("APU_MusicQueueEntries") + paikka, arvo)
            peli.kirjoita(peli.osoite("APU_MusicQueueTimers") + paikka, 8)
            paikka = (paikka + 2) % 16
        peli.kirjoita("APU_MusicQueueNextIndex", paikka)
        peli.aja(200)
        ruutu = peli.lue("NMI_FrameCounter")
        peli.aja(5)
        self.assertNotEqual(peli.lue("NMI_FrameCounter"), ruutu, "äänipiiri ei vastaa")
        peli.lataa(tilanne)

    def toiseen_vaiheeseen(self, peli):
        self.assertEqual(peli.lue("MusicDataIndex"), 0x24, "sama musiikki kuin kierroksella")
        mother_brainin_toiseen_vaiheeseen(peli)
        self.assertEqual((peli.lue("MusicDataIndex"), peli.lue("MusicTrackIndex")), (0x21, 5))

    def kuole(self, peli):
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)

    def tauolta(self, peli):
        for _ in range(20):                                         # Samus on hetken lukittuna, eikä taukoa silloin saa
            peli.paina("start")
            if peli.lue("GameState") != 8:
                break
            peli.aja(30)
        peli.aja_pelitilaan(15)
        peli.aja(5)
        peli.paina("select")

    def mother_brain_uudestaan(self, lopeta):
        """Taistelu loppuu, kun musiikki on vaihtumassa, juuri vaihtunut tai soi. Uuden taistelun toinen vaihe alkaa silti."""
        peli = pomolista()
        taisteluun(peli, MOTHER_BRAIN)
        siirra(peli, 0xD0, 0x8B, askel=8)
        peli.kirjoita("SRAMMirror_Event", peli.lue("SRAMMirror_Event") | 4)
        peli.kirjoita(paan_kunto(peli), 0)
        hetket = {}
        for nimi, ehto in (("raita jonossa", lambda: 6 in jonossa(peli)), ("lataus jonossa", lambda: 0xFF21 in jonossa(peli)),
                           ("ladattu", lambda: peli.lue("MusicDataIndex") == 0x21), ("soi", lambda: peli.lue("MusicTrackIndex") == 5)):
            peli.aja_kunnes(ehto, 2400)
            hetket[nimi] = peli.tallenna()
        for nimi, hetki in hetket.items():
            with self.subTest(nimi):
                peli.lataa(hetki)
                lopeta(peli)
                odota_lista(peli)
                peli.aja(30)
                kaynnista(peli)
                self.toiseen_vaiheeseen(peli)

    def test_mother_brain_uudestaan_kuolemasta(self):
        self.mother_brain_uudestaan(self.kuole)

    def test_mother_brain_uudestaan_tauolta(self):
        self.mother_brain_uudestaan(self.tauolta)

    def voiton_jalkeen(self, numero):
        """Oikea voitto, sama pomo uudestaan ja sitten Mother Brain: sen huoneessa ei ole omaa musiikkia."""
        peli = pomolista()
        taisteluun(peli, numero, RAIVO, KUOLEMATON, AMMUKSET)
        musiikki = peli.lue("MusicDataIndex")
        kaada(peli, numero)
        odota_lista(peli, 1200)
        self.tarkista_aanipiiri(peli)
        kaynnista(peli)
        self.assertEqual(peli.lue("MusicDataIndex"), musiikki)
        peli.aja(200)
        self.tarkista_aanipiiri(peli)
        self.tauolta(peli)
        odota_lista(peli)
        taisteluun(peli, MOTHER_BRAIN)
        self.toiseen_vaiheeseen(peli)


for _numero, _pomo in enumerate(POMOT):
    setattr(Musiikki, f"test_voiton_jalkeen_{_numero + 1:02}_{_pomo[0]}", lambda self, numero=_numero: self.voiton_jalkeen(numero))


class Avut(unittest.TestCase):
    def test_kuolemattomuus(self):
        for avut in ((), (KUOLEMATON,)):
            with self.subTest(avut):
                peli = pomolista()
                taisteluun(peli, RIDLEY, *avut)
                peli.kirjoita("ReserveEnergy", 0)
                peli.kirjoita("Energy", 100)
                peli.aja(1)
                self.assertEqual(peli.lue("Energy"), 100, "osuma näkyy energiassa")
                peli.kirjoita("Energy", 0)
                peli.aja(2)
                self.assertEqual((peli.lue("GameState"), peli.lue("Energy")), (8, 1499) if avut else (0x14, 0))

    def test_loputtomat_ammukset(self):
        aseet = ("Missiles", "SuperMissiles", "PowerBombs")
        for avut, odotettu in (((), (3, 2, 1)), ((AMMUKSET,), (230, 50, 50))):
            with self.subTest(avut):
                peli = pomolista()
                taisteluun(peli, RIDLEY, *avut)
                for nimi, maara in zip(aseet, (3, 2, 1)):
                    peli.kirjoita(nimi, maara)
                peli.aja(2)
                self.assertEqual(tuple(map(peli.lue, aseet)), odotettu)

    def test_pomon_kunto_nakyy(self):
        for numero, kunto in ((BOMB_TORIZO, "  800 "), (RIDLEY, "18000 "), (CROCOMIRE, "  448 "), (MOTHER_BRAIN, " 3000 ")):
            with self.subTest(numero):
                peli = pomolista()
                taisteluun(peli, numero, KUNTO)
                peli.aja(5)
                self.assertEqual([hud(peli, 1), hud(peli, 2)], ["BOSS  ", kunto])
        peli.kirjoita(paan_kunto(peli), 7)
        peli.aja(2)
        self.assertEqual(hud(peli, 2), "    7 ")

    def tarkista_raivo(self, numerot):
        for numero in numerot:
            with self.subTest(POMOT[numero][0]):
                peli = pomolista()
                taisteluun(peli, numero, RAIVO)
                peli.aja(5)
                self.assertEqual(peli.lue("Enemy_health"), RAIVORAJAT[numero])
                peli.kirjoita("Enemy_health", 200)
                peli.aja(2)
                self.assertEqual(peli.lue("Enemy_health"), 200, "kunto saa laskea")

    def test_raivo_ensimmaiset_pomot(self):
        self.tarkista_raivo((0, 1, 2, 4))

    def test_raivo_viimeiset_pomot(self):
        self.tarkista_raivo((5, 6, 7, 8))

    def test_raivo_crocomire(self):
        peli = pomolista()
        taisteluun(peli, CROCOMIRE, RAIVO, KUNTO)
        peli.aja(5)
        self.assertEqual((peli.lue("Enemy_XPosition"), hud(peli, 2)), (0x580, "  192 "))
        kaada(peli, CROCOMIRE)
        self.assertLess(odota_lista(peli), 300)

    def test_vaikea_raivo_crocomire(self):
        """Taistelu alkaa luurangosta: pomon vartaloa ei jää taustalle, ja luku on luurangon ja sitten pään kunto."""
        peli = pomolista()
        taisteluun(peli, CROCOMIRE, VAIKEUS, RAIVO, KUNTO, KUOLEMATON)
        peli.aja(30)
        self.assertEqual(hud(peli, 2), "    0 ")
        self.assertEqual(set(zip(*[iter(peli.lue_tavut("EnemyBG2Tilemap", 0x800))] * 2)), {(0x38, 0x03)})
        siirra(peli, 0x260, 0x9B)
        peli.aja_kunnes(lambda: peli.lue("Crocomire_deathSequenceIndex") == 0x48, 1500)
        peli.aja(5)
        self.assertEqual((peli.lue("Enemy_health"), hud(peli, 2)), (8000, " 8000 "))
        peli.kirjoita("Enemy_health", 1234)
        peli.aja(2)
        self.assertEqual(hud(peli, 2), " 1234 ")

    def test_raivo_mother_brain(self):
        """Yksi ohjus vie toiseen vaiheeseen, ja jokainen vaihe alkaa vähällä kunnolla."""
        peli = pomolista()
        taisteluun(peli, MOTHER_BRAIN, RAIVO, KUOLEMATON)
        peli.aja(5)
        self.assertEqual(peli.lue(paan_kunto(peli)), 100)
        siirra(peli, 0xD0, 0x8B, askel=8)
        ammu_kunnes(peli, lambda: peli.lue(paan_kunto(peli)) == 0, vihollinen=1)
        odota_funktiota(peli, "MotherBrainBody_function", "Function_MotherBrainBody_Phase2_Thinking")
        self.assertEqual(peli.lue(paan_kunto(peli)), 4400)


class EiJaaPaalle(unittest.TestCase):
    """Kaikki kytkimet päällä, taistelu ja sitten tavallinen peli tai kierros."""

    def test_taistelun_jalkeen_listalta_paasee_vain_alkuruutuun(self):
        peli = pomolista()
        taisteluun(peli, KRAID, KUOLEMATON, AMMUKSET, RAIVO, KUNTO)
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        peli.paina("select")
        odota_lista(peli)
        peli.paina("b")
        peli.aja_pelitilaan(1)                                      # alkuruutu
        self.assertEqual(peli.lue_tavut("BR_Tila", 0x300), bytes(0x300))
        peli.asetusvalikkoon()
        self.assertEqual(peli.lue("SRAMMirror_LoadingGameState"), 0, "tavallinen peli alkaa introsta")

    def tarkista_kierros(self, peli):
        peli.kirjoita("Missiles", 3)
        peli.kirjoita("Energy", 0)
        peli.kirjoita("ReserveEnergy", 0)
        peli.aja(3)
        self.assertEqual((peli.lue("Missiles"), peli.lue("GameState"), peli.lue("Dev_Tila")), (3, 0x14, 0))

    def test_kytkimet_eivat_koske_tavallista_kierrosta(self):
        peli = aloita_kierros()
        for nimi in ("Kuolematon", "Ammukset", "Raivo", "Kunto"):
            peli.kirjoita("Dev_" + nimi, 1)
        peli.aja(2)
        self.assertEqual(hud(peli, 2), " 1/10 ")
        self.tarkista_kierros(peli)
        peli.aja_pelitilaan(0x1A)
        self.assertEqual(peli.lue("GameState"), 0x1A, "Game Over kuten ennen")
        peli.aja(120)
        self.assertEqual(peli.lue("GameState"), 0x1A)

    def test_kierros_listan_avaamisen_jalkeen(self):
        peli = asetusvalikko()
        avaa_lista(peli)
        kohtaan(peli, KUOLEMATON)
        peli.paina("a")
        peli.paina("b")
        peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == ASETUKSET)
        peli.aja(8)
        peli.paina("alas")
        peli.paina("a")                                             # BOSS RUSH
        peli.aja_pelitilaan(8)
        self.assertEqual((peli.lue("Dev_Tila"), peli.lue("RoomPointer")), (0, huone(peli, "Huone_Aloitus")))
        odota_ohjaus(peli)
        self.tarkista_kierros(peli)

    def test_tauon_select_ei_vie_listalle_tavallisissa_peleissa(self):
        peli = self.tavallinen()
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        self.assertNotEqual(hud(peli, 1), "SELECT")
        peli.paina("select")
        peli.aja(30)
        self.assertEqual(peli.lue("GameState"), 15)

        peli = aloita_kierros()
        peli.paina("start")
        peli.aja_pelitilaan(15)
        peli.aja(5)
        self.assertNotEqual(hud(peli, 1), "SELECT")
        peli.paina("select")
        peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, ASETUKSET), 900)

    def tavallinen(self):
        peli = Peli()
        peli.alkuun(samus_ohjattavissa)
        for nimi in ("Kuolematon", "Ammukset", "Raivo", "Kunto"):
            peli.kirjoita("Dev_" + nimi, 1)
        return peli


if __name__ == "__main__":
    unittest.main()
