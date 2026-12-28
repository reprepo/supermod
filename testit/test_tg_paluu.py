"""Harjoittelun listalta pääsee B:llä OPTION MODE -ruutuun, eikä harjoituksesta jää mitään boss rushiin tai tavalliseen peliin.

Vertailu: sama aloitus harjoituksen jälkeen ja ilman sitä. Koko työmuisti saa erota vain alla luetelluista paikoista."""
import unittest

import tgapu
import tg
from ajuri import Peli

HUONEET = (3, 46, 53, 58)                                       # wall jump, X-Ray climb, Crystal Flash ja charge-hyökkäys
MOTHER_BRAIN = 143                                              # murder beamin taso 4: pomo, tausta ja musiikki
# Paikat, jotka riippuvat ajasta tai joihin alkuruutu jättää jotain, mitä kukaan ei enää lue.
SAA_EROTA = (
    (0x7E005F, 1), (0x7E0080, 3), (0x7E02C0, 0x20),             # Mode 7 -asetus, HDMA-kanavat ja siirtojonon vanhat rivit
    (0x7E0370, 0x220),                                          # OAM piirretään joka ruudulla uudestaan, kuva verrataan erikseen
    (0x7E05B5, 7), (0x7E05E5, 2),                               # ruutulaskurit ja satunnaisluku
    (0x7E0619, 0x7E), (0x7E077C, 2), (0x7E093B, 2),             # äänijonojen kierto ja HUDin ja kentän piirron väliarvot
    (0x7E18B4, 0x60), (0x7E1A49, 9),                            # sammutettujen HDMA- ja kuvaobjektien vanhat arvot
    (0x7E1E8D, 0x50), (0x7E1F53, 2), (0x7E1F5B, 0xA5),          # sammutetut palettiobjektit, esittelyn ajastin ja pino
    (0x7ECA0C, 4), (0x7ECA4C, 4),
    (0x7F6502, 0x100), (0x7F9702, 0x300),                       # aloitushuonetta suuremman huoneen kenttä: ei tässä huoneessa
    (0x7FE800, 2 * tg.PAIKKOJA * tg.TASOJA),                    # ennätykset ja muu harjoittelun oma muisti, jota muu peli ei käytä
    (0x7FEC60, 0xA0), (0x7FED00, 0x100),                        # haamu nollaa omansa, kun lista avataan, ja sekoitus
    (0x7FF000, 0xA00),
    (0x7FFA02, 0x18), (0x7FFA20, 8),                            # varjon piirto ja vahingot: Varjo_Alusta ja kierroksen alku nollaavat
    (0x7FFB66, 6), (0x7FFB72, 6))                               # kierroksen vihjeet arvotaan
NIMET = ("GameState", "MusicDataIndex", "MusicTrackIndex", "CollectedItems", "EquippedItems", "CollectedBeams", "EquippedBeams",
         "Energy", "MaxEnergy", "Missiles", "SuperMissiles", "PowerBombs", "ReserveEnergy", "BR_Tila", "BR_Vaikea", "TG_Tila",
         "Dev_Tila", "Dev_Pelattu", "ShotBinding", "DP_Brightness", "DP_MainScreenLayers", "DP_SubScreenLayers")


def odota_valikko(peli):
    peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, tgapu.ASETUKSET), 900)
    peli.aja(20)


def puhdas(peli):
    peli.asetusvalikkoon()
    odota_valikko(peli)


def harjoiteltu(peli):
    """Neljä huonetta hidastettuna ja omilla varusteilla ja taistelu, joka kerta tauolta takaisin listaan. Lopuksi B."""
    tgapu.listalle(peli)
    peli.kirjoita("TG_Hidastus", 1)
    peli.kirjoita("TG_OmatVarusteet", 1)
    peli.kirjoita("TG_Haamu", 2)
    for huone in (*HUONEET, MOTHER_BRAIN):
        tgapu.huoneeseen(peli, huone)
        if huone == MOTHER_BRAIN:
            peli.kirjoita("TG_Hidastus", 0)
            peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 60, "vasen")
            peli.aja(900)
        else:
            peli.aja(80, "oikea", "b")
        peli.aja(10, "x")
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(20)
        peli.paina("select")
        tgapu.odota_lista(peli)
    peli.paina("b")
    odota_valikko(peli)


def tyomuisti(peli):
    muisti = bytearray(peli.lue_tavut(0x7E0000, 0x10000) + peli.lue_tavut(0x7F0000, 0x10000))
    for alku, pituus in SAA_EROTA:
        muisti[alku - 0x7E0000:alku - 0x7E0000 + pituus] = bytes(pituus)
    return bytes(muisti)


class Paluu(unittest.TestCase):
    maxDiff = None

    def aloita(self, alku, rivi, vaikea):
        peli = Peli()
        peli.alkuun(alku)
        if rivi:
            peli.paina("alas")
        if vaikea:
            peli.paina("oikea")
        peli.paina("a")
        if rivi:
            peli.aja_pelitilaan(8)
            peli.aja(400)
        else:
            peli.aja_pelitilaan(0x1E)                           # intro
            peli.aja(600)
        return {nimi: peli.lue(nimi) for nimi in NIMET}, tyomuisti(peli), peli.sram(), peli.kuva().tobytes()

    def vertaa(self, rivi, vaikea=False):
        ennen, jalkeen = (self.aloita(alku, rivi, vaikea) for alku in (puhdas, harjoiteltu))
        self.assertEqual(ennen[0], jalkeen[0])
        self.assertEqual([hex(0x7E0000 + k) for k, (a, b) in enumerate(zip(ennen[1], jalkeen[1])) if a != b], [])
        self.assertEqual(ennen[2] == jalkeen[2], True, "tallennukset")
        self.assertEqual(ennen[3] == jalkeen[3], True, "kuva")

    def test_tavallinen_peli(self):
        self.vertaa(0)

    def test_normal_kierros(self):
        self.vertaa(1)

    def test_hard_kierros(self):
        self.vertaa(1, vaikea=True)

    def test_valikko_on_ennallaan_ja_pelaajan_asetukset_sailyvat(self):
        peli = Peli()
        peli.alkuun(tgapu.listalle)
        asetukset = {"ShotBinding": 0x8000, "DashBinding": 0x0040, "AltText": 1, "Moonwalk": 1, "IconCancel": 1}
        for nimi, arvo in asetukset.items():
            peli.kirjoita(nimi, arvo)
        tgapu.huoneeseen(peli, 1)
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(20)
        peli.paina("select")
        tgapu.odota_lista(peli)
        peli.paina("b")
        odota_valikko(peli)
        self.assertEqual({nimi: peli.lue(nimi) for nimi in asetukset}, asetukset)
        self.assertEqual((peli.lue("MusicDataIndex"), peli.lue("MusicTrackIndex")), (3, 6))
        self.assertEqual((peli.lue("DisableSounds"), peli.lue("TG_PaluuTunniste")), (0, 0))

    def test_kartan_esto_ei_siirry_boss_rushin_ja_harjoituksen_valilla(self):
        """Boss rush jättää muuttujaan DisableMinimap arvon $8000 + ruutu. Harjoituksessa peli käyttää omaansa, 0."""
        peli = tgapu.lista()
        peli.kirjoita("DisableMinimap", 0x8003)
        tgapu.huoneeseen(peli, 1)
        peli.aja(60, "oikea")
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("DisableMinimap")), (2, 0))
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(20)
        peli.paina("select")
        tgapu.odota_lista(peli)
        peli.paina("b")
        odota_valikko(peli)
        self.assertEqual(peli.lue("DisableMinimap"), 0)
        peli.paina("alas")
        peli.paina("a")
        peli.aja_pelitilaan(8)
        peli.aja(5)
        self.assertEqual((peli.lue("BR_Tila"), peli.lue("DisableMinimap") >> 15), (1, 1))

    def test_devmoden_lista_kaynnistaa_pelin_yha_uudestaan(self):
        peli = tgapu.harjoitus(1)                               # harjoittelun jälkeen devmoden listalle
        peli.kirjoita("TG_Valikossa", 0)
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(20)
        peli.paina("select")
        tgapu.odota_lista(peli)
        peli.paina("b")
        peli.aja_pelitilaan(1, enintaan=600)


if __name__ == "__main__":
    unittest.main()
