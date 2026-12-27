"""Crocomiren happoaltaat: jokaisesta pääsee pois tavallisella hypyllä, vaikka Hi-Jump ja Speed Booster puuttuisivat."""
import unittest

from ajuri import Peli
from kierros import (CROCOMIRE, ENERGIA, MOTHER_BRAIN, POMOT, aloita_kierros, aseta_kyvyt, huone, kaada, kulje, mene_ovesta,
                     pomon_huone, samus_ohjattavissa, siirra, taustan_vinous, vaarat_laatat, valitse)

HI_JUMP, SPEED_BOOSTER = 0x0100, 0x2000
LATTIA = 0x9B                           # Samuksen korkeus taistelualueen lattialla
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
