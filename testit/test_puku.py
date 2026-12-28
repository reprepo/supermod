"""Musta puku (src/varjo/puku.asm): voitto avaa sen, kytkin tallentuu, ja puku näkyy vain boss rushissa ja Training Groundsissa."""
import struct
import unittest

from ajuri import Peli
from kierros import aloita_kierros, odota_ohjaus, samus_ohjattavissa
from tgapu import harjoitus
from varjoapu import KUOLEMA, PEILI, VALMIS, Varjotaistelu

TALLESSA = 0x70133C
POIS, KAYTOSSA = 0x5650, 0x5651
RIVI_PUKU, RIVI_TG = 7, 8               # MenuOptionIndex, kun puku on voitettu
HIMMEA = 0x0400


def aseta(peli, arvo):
    peli.kirjoita(TALLESSA, arvo)
    peli.kirjoita(TALLESSA + 2, arvo ^ 0xFFFF)


def tallessa(peli):
    return peli.lue(TALLESSA), peli.lue(TALLESSA + 2) ^ 0xFFFF


def varikkyys(peli):
    """Kuinka moni Samuksen kohdalla olevan suorakaiteen pikseli on selvästi värillinen."""
    x, y = peli.lue("SamusXPosition") - peli.lue("Layer1XPosition"), peli.lue("SamusYPosition") - peli.lue("Layer1YPosition")
    kuva = peli.kuva().convert("RGB").crop((x - 10, y - 18, x + 10, y + 18))
    return sum(max(vari) - min(vari) > 80 for vari in kuva.getdata())


def asetusvalikko(arvo=None):
    peli = Peli()
    if arvo:
        aseta(peli, arvo)
    peli.asetusvalikkoon()
    peli.aja(8)
    return peli


def rivi(peli, y):
    return struct.unpack("<32H", peli.lue_tavut(peli.osoite("GameOptionsMenuTilemap") + y * 64, 64))


def sanojen_paletit(peli):
    """Sanojen OFF ja ON himmeys."""
    return [rivi(peli, 12)[sarake] & HIMMEA for sarake in (15, 23)]


class Voitto(unittest.TestCase):
    def voita(self, arvo):
        taistelu = Varjotaistelu(0)
        if arvo:
            aseta(taistelu.peli, arvo)
        taistelu.odota(PEILI)
        taistelu.kunto = 0
        taistelu.odota(KUOLEMA)
        taistelu.odota(VALMIS)
        return taistelu.peli

    def test_ensimmainen_voitto_avaa_puvun_ja_pukee_sen_heti(self):
        peli = self.voita(None)
        self.assertEqual(tallessa(peli), (KAYTOSSA, KAYTOSSA))
        peli.aja(3)
        self.assertEqual(peli.lue("Puku_Paalla"), 1)
        self.assertLess(varikkyys(peli), 25)

    def test_uusi_voitto_ei_muuta_pelaajan_valintaa(self):
        self.assertEqual(tallessa(self.voita(POIS)), (POIS, POIS))


class Nakyminen(unittest.TestCase):
    def varikkyys_kahdesti(self, peli):
        """Sama ruutu ilman pukua ja puvun kanssa."""
        tila = peli.tallenna()
        tulos = []
        for arvo in (POIS, KAYTOSSA):
            peli.lataa(tila)
            aseta(peli, arvo)
            peli.aja(3)
            tulos.append(varikkyys(peli))
        return tulos

    def test_boss_rushissa(self):
        ilman, puvulla = self.varikkyys_kahdesti(aloita_kierros())
        self.assertGreater(ilman, 100)
        self.assertLess(puvulla, 25)

    def test_training_groundsissa(self):
        ilman, puvulla = self.varikkyys_kahdesti(harjoitus(0))
        self.assertGreater(ilman, 100)
        self.assertLess(puvulla, 25)

    def test_ei_tavallisessa_pelissa(self):
        peli = Peli()
        peli.alkuun(samus_ohjattavissa)
        ilman, puvulla = self.varikkyys_kahdesti(peli)
        self.assertEqual(ilman, puvulla)
        self.assertEqual(peli.lue("Puku_Paalla"), 0)

    def test_pelin_oma_paletti_ei_muutu(self):
        peli = aloita_kierros()
        tila, paletit = peli.tallenna(), []
        for arvo in (POIS, KAYTOSSA):
            peli.lataa(tila)
            aseta(peli, arvo)
            peli.aja(60, "oikea")
            paletit.append(peli.lue_tavut("Palettes", 0x200))
        self.assertEqual(*paletit)

    def test_puku_sailyy_ovesta_ja_tauolta(self):
        peli = aloita_kierros()
        aseta(peli, KAYTOSSA)
        peli.aja(4, "start")
        peli.aja_pelitilaan(0xF)
        peli.aja(2)
        self.assertEqual(peli.lue("Puku_Paalla"), 0, "taukosivulla on omat värit")
        peli.aja(30)
        peli.aja_kunnes(lambda: (peli.aja(16, "start"), peli.aja(16), peli.lue("GameState") != 0xF)[2], 900)
        peli.aja_pelitilaan(8)
        peli.aja(3)
        self.assertLess(varikkyys(peli), 25)


class Kytkin(unittest.TestCase):
    def test_ilman_voittoa_valikko_on_ennallaan(self):
        """Myöskään rikkinäinen tallennus ei tuo kytkintä."""
        peli = asetusvalikko()
        self.assertEqual(set(t & 0x3FF for t in rivi(peli, 13)[2:30]), {0xF})
        malli = peli.lue_tavut("GameOptionsMenuTilemap", 0x700)
        peli = Peli()
        peli.kirjoita(TALLESSA, KAYTOSSA)
        peli.kirjoita(TALLESSA + 2, KAYTOSSA)
        peli.asetusvalikkoon()
        peli.aja(8)
        self.assertEqual(peli.lue_tavut("GameOptionsMenuTilemap", 0x700), malli)

    def test_nuolet_kulkevat_uuden_rivin_kautta(self):
        peli = asetusvalikko(POIS)
        numerot = []
        for _ in range(8):
            numerot.append(peli.lue("MenuOptionIndex"))
            peli.paina("alas")
        self.assertEqual(numerot, [0, 5, RIVI_TG, RIVI_PUKU, 1, 2, 3, 4])
        self.assertEqual(peli.lue("MenuOptionIndex"), 0)
        takaisin = []
        for _ in range(8):
            peli.paina("ylos")
            takaisin.append(peli.lue("MenuOptionIndex"))
        self.assertEqual(takaisin, [4, 3, 2, 1, RIVI_PUKU, RIVI_TG, 5, 0])

    def test_kytkin_vaihtuu_ja_tallentuu(self):
        peli = asetusvalikko(POIS)
        self.assertEqual(sanojen_paletit(peli), [0, HIMMEA])
        for _ in range(3):
            peli.paina("alas")
        for nappi, arvo, paletit in (("oikea", KAYTOSSA, [HIMMEA, 0]), ("a", POIS, [0, HIMMEA]), ("vasen", KAYTOSSA, [HIMMEA, 0])):
            peli.paina(nappi)
            self.assertEqual(tallessa(peli), (arvo, arvo))
            self.assertEqual(sanojen_paletit(peli), paletit)
        self.assertEqual(peli.lue("GameOptionsMenuIndex"), 3, "A ei poistu valikosta")
        peli.paina("b")
        peli.aja_pelitilaan(4)
        peli.aja_pelitilaan(2, hakkaa=("a",))
        peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == 3)
        self.assertEqual(sanojen_paletit(peli), [HIMMEA, 0], "valinta säilyy, kun valikkoon palataan")

    def test_valinta_sailyy_uudelleenkaynnistyksessa(self):
        """Vaihto valikossa, konsoli kiinni ja auki: valikko muistaa valinnan, ja boss rushissa puku on sen mukainen."""
        for alussa, valinta, paletit in ((POIS, KAYTOSSA, [HIMMEA, 0]), (KAYTOSSA, POIS, [0, HIMMEA])):
            with self.subTest(valinta=valinta):
                peli = asetusvalikko(alussa)
                for _ in range(3):
                    peli.paina("alas")
                peli.paina("oikea")
                sram = peli.sram()
                peli = Peli()
                self.assertNotEqual(tallessa(peli), (valinta, valinta), "uudessa pelissä on tyhjä tallennusmuisti")
                peli.kirjoita_tavut(0x700000, sram)
                peli.asetusvalikkoon()
                peli.aja(8)
                self.assertEqual((tallessa(peli), sanojen_paletit(peli)), ((valinta, valinta), paletit))
                peli.paina("alas")
                peli.paina("start")
                peli.aja_pelitilaan(8, enintaan=3600)
                odota_ohjaus(peli)
                self.assertEqual((peli.lue("BR_Tila"), peli.lue("Puku_Paalla")), (1, int(valinta == KAYTOSSA)))

    def test_rivien_valit_ovat_tasaiset(self):
        """Ryhmien välissä on yksi tyhjä rivi: pelitilat, BLACK SUIT, kielet ja asetukset. Osoitin on aina valitun rivin kohdalla."""
        peli = asetusvalikko(POIS)
        tekstia = [y for y in range(4, 25) if {t & 0x3FF for t in rivi(peli, y)[3:30]} - {0, 0xF}]
        self.assertEqual(tekstia, [y for alku in (5, 7, 9, 12, 15, 17, 20, 22) for y in (alku, alku + 1)])
        paikat = []
        for _ in range(8):
            peli.aja(2)
            x, y = (struct.unpack("<8H", peli.lue_tavut(f"GameOptionsMenuObject_{akseli}Positions", 16)) for akseli in "XY")
            paikat += [korkeus for sarake, korkeus in zip(x, y) if sarake == 0x18]
            peli.paina("alas")
        self.assertEqual(paikat, [8 * alku + 8 for alku in (5, 7, 9, 12, 15, 17, 20, 22)])

    def test_kielen_ja_boss_rushin_korostus_osuvat_siirtyneille_riveille(self):
        peli = asetusvalikko(POIS)
        self.assertEqual([rivi(peli, y)[4] & 0x1C00 for y in (15, 16, 17, 18)], [0, 0, HIMMEA, HIMMEA])
        peli.paina("alas")
        peli.paina("oikea")
        self.assertEqual(peli.lue("V2_Valinta"), 1)
        self.assertEqual([[rivi(peli, y)[x] & 0x1C00 for x in (15, 23)] for y in (5, 7, 8)], [[0, HIMMEA], [HIMMEA, 0], [HIMMEA, 0]])
        for _ in range(4):
            peli.paina("alas")
        peli.paina("a")
        self.assertEqual(peli.lue("AltText"), 1)
        self.assertEqual([rivi(peli, y)[4] & 0x1C00 for y in (12, 15, 16, 17, 18, 20)], [0, HIMMEA, HIMMEA, 0, 0, 0])

    def test_training_grounds_aukeaa_uudelta_paikaltaan(self):
        peli = asetusvalikko(KAYTOSSA)
        peli.paina("alas")
        peli.paina("alas")
        peli.paina("a")
        peli.aja_kunnes(lambda: peli.lue("TG_Valikossa") == 1, 60)


if __name__ == "__main__":
    unittest.main()
