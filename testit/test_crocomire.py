"""Crocomiren happoaltaat: jokaisesta pääsee pois tavallisella hypyllä, vaikka Hi-Jump ja Speed Booster puuttuisivat."""
import unittest

from ajuri import Peli
from kierros import (CROCOMIRE, DRAYGON, ENERGIA, MOTHER_BRAIN, POMOT, aloita_kierros, aseta_kyvyt, huone, kaada, kulje,
                     mene_ovesta, mother_brainin_toiseen_vaiheeseen, muuttuneet_laatat, pomon_huone, samus_ohjattavissa, sanat, siirra,
                     taustan_kartta, taustan_vinous, vaarat_laatat, valitse)

HI_JUMP, SPEED_BOOSTER = 0x0100, 0x2000
LATTIA = 0x9B                           # Samuksen korkeus taistelualueen lattialla
SEINAHYPPY = (0x83, 0x84)               # Samuksen asennot
HYPPY, HYPPY_ILMAN_HI_JUMPIA = (0x388, 24, 4), (0x390, 32, 3)     # alkupaikka, hypyn pituus ja viive ruutuina
VASEN_TYKKI_RIKKI = 0x7E8804            # Draygonin tykkien liput
# Altaan rako: Samuksen paikka ja suunta, johon siitä noustaan.
RAOT = {"länsi 1": (0x58, "vasen"), "länsi 2": (0xA0, "oikea"), "länsi 3": (0xE0, "oikea"), "länsi 4": (0x110, "oikea"),
        "itä": (0x680, "vasen")}


def crocomire_ilman_hyppykykyja(peli):
    """Alku testeille: pomo on voitettu ilman Hi-Jumpia ja Speed Boosteria, ja Samus seisoo länsialtaan oikealla puolella."""
    aloita_kierros(CROCOMIRE, peli)
    _, esineet, sateet = POMOT[CROCOMIRE]
    aseta_kyvyt(peli, esineet & ~(HI_JUMP | SPEED_BOOSTER), sateet)
    assert kulje(peli, "oikea")
    kaada(peli, CROCOMIRE)
    peli.aja(300)
    siirra(peli, 0x140, 0x80)
    laskeudu(peli)


def laskeudu(peli):
    peli.aja_kunnes(lambda: not any(peli.lue(nimi) for nimi in ("SamusYSpeed", "SamusYSubSpeed", "SamusYDirection")), 200)
    peli.aja(3)


def hyppaa(peli, suunta, kavely=0, ylos=12, pito=45):
    """Yksi hyppy. A painetaan vain maassa, joten seinähyppy ei ole mahdollinen."""
    peli.aja(kavely, suunta)
    laskeudu(peli)
    peli.aja(ylos, "a")
    peli.aja(pito - ylos, "a", suunta)
    for _ in range(90):
        if peli.lue("GameState") != 8 or not peli.lue("SamusYDirection"):
            break
        peli.aja(1, suunta)
    peli.aja(3)


class Altaat(unittest.TestCase):
    def test_jokaisesta_altaasta_paasee_hyppaamalla(self):
        peli = Peli()
        peli.alkuun(crocomire_ilman_hyppykykyja)
        alku = peli.tallenna()
        for nimi, (x, suunta) in RAOT.items():
            with self.subTest(nimi):
                peli.lataa(alku)
                siirra(peli, x, 0x60, askel=6)
                laskeudu(peli)
                peli.kirjoita("Energy", 1499)
                self.assertGreater(peli.lue("SamusYPosition"), 0xC0, "Samus on altaan pohjalla")
                perilla = lambda: peli.lue("SamusYPosition") <= LATTIA and (
                    peli.lue("SamusXPosition") < x if suunta == "vasen" else peli.lue("SamusXPosition") > 0x120)
                for _ in range(4):                              # välissä voi seistä pylväällä
                    if not perilla():
                        hyppaa(peli, suunta)
                self.assertTrue(perilla(), (peli.lue("SamusXPosition"), peli.lue("SamusYPosition")))

    def test_vasemmalle_ovelle_paasee_koskematta_happoon(self):
        peli = Peli()
        peli.alkuun(crocomire_ilman_hyppykykyja)
        energia = peli.lue("Energy")
        for hyppy in ((20, 10, 25), (20, 1, 40), (0, 1, 12)):       # pylväältä pylväälle
            hyppaa(peli, "vasen", *hyppy)
        self.assertLess(peli.lue("SamusXPosition"), 0x40)
        self.assertEqual(peli.lue("Energy"), energia)
        self.assertTrue(kulje(peli, "vasen"))
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Halli"))

    def kattoluukusta(self, peli):
        siirra(peli, 0x384, 0x80)
        laskeudu(peli)
        peli.aja(10, "ylos")
        peli.aja(3, "ylos", "x")
        peli.aja(40, "ylos")
        peli.aja(60, "a")
        self.assertNotEqual(peli.lue("GameState"), 8, peli.tilanne())
        peli.aja_pelitilaan(8)
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Halli"))

    def seinahypylla_luukusta(self, peli, alku_x, pito, viive):
        """Pyörivä hyppy luukun aukon vasempaan seinään ja seinähyppy siitä oveen. Palauttaa, monennessako kohdassa ruutua kamera oli."""
        siirra(peli, 0x384, 0x80)
        laskeudu(peli)
        peli.aja(6, "ylos")
        peli.aja(3, "ylos", "x")
        peli.aja(52, "ylos")
        siirra(peli, alku_x, LATTIA)
        peli.aja(6)
        peli.aja(3, "vasen")
        peli.aja(pito, "a", "vasen")
        peli.aja(viive, "vasen")
        peli.aja(3, "oikea")
        seinahyppy = False
        for ruutu in range(50):
            peli.aja(1, "a", "oikea" if ruutu < 14 else "vasen")
            seinahyppy |= peli.lue("Pose") in SEINAHYPPY
            if peli.lue("GameState") != 8:
                break
        self.assertTrue(seinahyppy)
        self.assertNotEqual(peli.lue("GameState"), 8, peli.tilanne())
        kamera = peli.lue("Layer1XPosition") & 0xFF
        peli.aja_pelitilaan(8)
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Halli"))
        return kamera

    def test_seinahypyn_jalkeen_halli_piirtyy_oikein(self):
        """Pelaajan löytämä reitti: luukkuun pääsee seinähypyllä myös ilman Hi-Jumpia, ja kamera jää silloin kesken ruudun."""
        for pois, hyppy in ((HI_JUMP, HYPPY_ILMAN_HI_JUMPIA), (0, HYPPY)):
            with self.subTest(puuttuu=pois):
                peli = Peli()
                peli.alkuun(crocomire_ilman_hyppykykyja)
                aseta_kyvyt(peli, POMOT[CROCOMIRE][1] & ~pois, POMOT[CROCOMIRE][2])
                self.assertNotEqual(self.seinahypylla_luukusta(peli, *hyppy), 0, "kamera oli kesken ruudun")
                peli.aja(20)
                self.assertEqual([peli.lue(n) & 0xFF for n in ("BG1XOffset", "BG1YOffset", "BG2XOffset", "BG2YOffset")], [0] * 4)
                # Valintaesine välkkyy, ja kuva seuraa kenttädataa ruudun jäljessä: toisella kahdesta ruudusta ne ovat samat.
                self.assertIn(0, (vaarat_laatat(peli), (peli.aja(1), vaarat_laatat(peli))[1]), "halli ja jalustat")

    def test_seinahypyn_jalkeen_ovi_ja_tykki_aukeavat_paikallaan(self):
        """Vinouden takia avoin ovi ja Draygonin rikottu tykki piirtyivät keskelle huonetta ja näyttivät omalla paikallaan ehjiltä."""
        peli = Peli()
        peli.alkuun(crocomire_ilman_hyppykykyja)
        aseta_kyvyt(peli, *POMOT[CROCOMIRE][1:])
        self.seinahypylla_luukusta(peli, *HYPPY)
        valitse(peli, ENERGIA)
        halli = peli.tallenna()
        with self.subTest("hallin ovi"):
            self.hallin_ovi_aukeaa_nakyvasti(peli)
        peli.lataa(halli)
        with self.subTest("tykki"):
            self.draygonin_tykki_aukeaa_paikallaan(peli)

    def hallin_ovi_aukeaa_nakyvasti(self, peli):
        for _ in range(300):                                    # portaita oven eteen ampumatta
            if peli.lue("SamusXPosition") >= 0x1D8:
                break
            peli.aja(1, "oikea", *(("a",) if peli.ruutu % 50 < 20 else ()))
        peli.aja(100, "oikea")
        self.assertEqual(peli.lue("GameState"), 8, "ovesta ei pääse ampumatta")
        ennen = taustan_kartta(peli)
        peli.aja(3, "x")
        peli.aja(25)
        muutokset = muuttuneet_laatat(peli, ennen)
        self.assertGreaterEqual(len(muutokset), 8, "ovi aukeaa kuvassa")
        self.assertTrue(all(muutokset.values()), muutokset)

    def draygonin_tykki_aukeaa_paikallaan(self, peli):
        peli.kirjoita("BR_Pomo", DRAYGON)
        aseta_kyvyt(peli, *POMOT[DRAYGON][1:])
        self.assertTrue(kulje(peli, "oikea", 2500))
        siirra(peli, 0x68, 0x12F)
        peli.aja(3, "vasen")
        peli.kirjoita("SelectedHUDItem", 2)

        def ruutu(*napit):                                      # paikallaan ilmassa, jotta kamera ei liiku
            for nimi, arvo in (("SamusXPosition", 0x68), ("SamusYPosition", 0x12F), ("SamusYSpeed", 0), ("Energy", 1499)):
                peli.kirjoita(nimi, arvo)
            peli.aja(1, *napit)
        for _ in range(20):
            ruutu()
        ennen = taustan_kartta(peli)
        for n in range(60):
            ruutu(*(("x",) if n % 20 < 4 else ()))
            if peli.lue(VASEN_TYKKI_RIKKI):
                break
        self.assertTrue(peli.lue(VASEN_TYKKI_RIKKI))
        for _ in range(4):
            ruutu()
        muutokset = muuttuneet_laatat(peli, ennen)
        tykki = {(x, y) for x, y in muutokset if x // 16 in (2, 3) and y // 16 in (18, 19)}
        self.assertGreaterEqual(len(tykki), 8, "tykki aukeaa kuvassa omalla paikallaan")
        self.assertTrue(all(muutokset.values()), muutokset)

    def test_seinahypyn_jalkeen_mother_brainin_lasi_poistuu(self):
        """Vinouden takia lasi särkyi väärältä puolelta ja jäi kuvaan toisen vaiheen ajaksi, ja oikeassa reunassa näkyi oviaukko."""
        peli = Peli()
        peli.alkuun(crocomire_ilman_hyppykykyja)
        self.seinahypylla_luukusta(peli, *HYPPY_ILMAN_HI_JUMPIA)
        valitse(peli, ENERGIA)
        peli.kirjoita("BR_Pomo", MOTHER_BRAIN)
        aseta_kyvyt(peli, *POMOT[MOTHER_BRAIN][1:])
        while peli.lue("RoomPointer") != pomon_huone(peli, MOTHER_BRAIN):
            self.assertTrue(kulje(peli, "oikea", 2500), peli.tilanne())
        peli.aja(40)
        self.assertEqual(vaarat_laatat(peli), 0, "saapuessa")
        siirra(peli, 0xD0, 0x78, askel=8)
        leveys = peli.lue("RoomWidthBlocks")
        ehja, sarky = sanat(peli, "LevelData", leveys * 16), False
        for ruutu in range(1200):
            if peli.lue("SRAMMirror_Event") & 4:
                break
            for nimi, arvo in (("SamusXPosition", 0xD0), ("SamusYPosition", 0x78), ("SamusYSpeed", 0), ("Energy", 1499),
                               ("Missiles", 200), ("SelectedHUDItem", 1)):
                peli.kirjoita(nimi, arvo)
            peli.aja(1, "vasen", *(("x",) if ruutu % 24 < 3 else ()))
            sarot = {n % leveys for n, lohko in enumerate(sanat(peli, "LevelData", leveys * 16)) if lohko != ehja[n]}
            if sarot and not sarky:
                sarky = True
                self.assertLessEqual(sarot, {8, 9}, "ensimmäinen särö tulee Samuksen puolelle")
                self.assertIn(0, [(peli.aja(1), vaarat_laatat(peli))[1] for _ in range(4)], "särö näkyy oikeassa kohdassa")
        self.assertTrue(sarky)
        self.assertTrue(peli.lue("SRAMMirror_Event") & 4, "lasi on rikki")
        peli.aja(40)
        self.assertEqual(vaarat_laatat(peli), 0, "lasi on poissa kuvasta")
        mother_brainin_toiseen_vaiheeseen(peli)
        peli.aja(10)
        self.assertEqual(vaarat_laatat(peli), 0, "toinen vaihe")

    def test_kattoluukun_jalkeen_huoneet_piirtyvat_oikein(self):
        """Luukku on ainoa ovi, josta poistutaan kamera sivusuunnassa kesken ruudun. Vinous siirtyisi kaikkiin seuraaviin huoneisiin."""
        peli = Peli()
        peli.alkuun(crocomire_ilman_hyppykykyja)
        aseta_kyvyt(peli, *POMOT[CROCOMIRE][1:])
        self.kattoluukusta(peli)
        self.assertEqual(taustan_vinous(peli), [0, 0])
        valitse(peli, ENERGIA)                                  # hallin ovi aukeaa
        halli = peli.tallenna()
        for numero in range(CROCOMIRE + 1, len(POMOT)):
            with self.subTest(pomo=POMOT[numero][0]):
                peli.lataa(halli)
                peli.kirjoita("BR_Pomo", numero)
                aseta_kyvyt(peli, *POMOT[numero][1:])
                while peli.lue("RoomPointer") != pomon_huone(peli, numero):
                    self.assertTrue(kulje(peli, "oikea", 2500), peli.tilanne())
                peli.aja(40)
                self.assertEqual(vaarat_laatat(peli), 0, "saapuessa")
                for ruutu in range(60):                         # ammuttu ovi piirtyy uudestaan
                    peli.kirjoita("Energy", 1499)
                    peli.aja(1, "oikea" if numero == MOTHER_BRAIN else "vasen", *(("x",) if ruutu % 12 < 4 else ()))
                self.assertEqual(vaarat_laatat(peli), 0, "kun ovea on ammuttu")

    def test_tavallisessa_pelissa_altaat_ovat_ennallaan(self):
        muutetut = [(4, 12), (11, 12), *((x, 14) for x in range(13, 18)), (97, 12)]
        laatat = {}
        peli = Peli()
        peli.alkuun(samus_ohjattavissa)
        for tila in (0, 1):
            peli.kirjoita("BR_Tila", tila)
            mene_ovesta(peli, "Ovi_Crocomire")
            self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, CROCOMIRE))
            leveys = peli.lue("RoomWidthBlocks")
            laatat[tila] = [peli.lue(peli.osoite("LevelData") + 2 * (y * leveys + x)) for x, y in muutetut]
        self.assertEqual(laatat[0], [0x80] * len(muutetut), "tyhjää kuten alkuperäisessä")
        self.assertTrue(all(laatta >> 12 == 8 for laatta in laatat[1]), laatat[1])


if __name__ == "__main__":
    unittest.main()
