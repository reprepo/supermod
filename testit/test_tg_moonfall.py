"""Moonfall: tunnistus, portti, josta tavallinen putoaminen ei ehdi, piikit, lattia ja pelaajan oma moonwalk-asetus."""
import unittest

import tgapu
import rakenna
import tg
from ajuri import Peli
from mallitekija import Nauhoitin
from mallit import moonfall as malli
from kierros import aloita_kierros

LATTIA = {1: 683, 2: 795, 3: 795, 4: 683, 5: 795}
ONNISTUU = range(139, 148)              # Samuksen x hyppynapin painalluksella. 138 ja 148 onnistuvat osalla ruuduista
LIIAN_AIKAISIN = range(130, 138)


def huone(taso):
    return Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"moonfall_{taso}"))


def moonwalkit(n, alku=130, napit=("oikea", "x", "r")):
    """Tilanne jokaisella ruudulla ennen reunaa ja sen yli: [(x, tila)]."""
    malli.moonwalk(n, alku)
    tilat = []
    while n.lue("SamusYDirection") == 0 and len(tilat) < 60:
        tilat.append((n.x, n.tallenna()))
        n.aja(1, *napit)
    return tilat


class Tunnistus(unittest.TestCase):
    def hyppaa_joka_kohdassa(self, hyppy):
        n = huone(1)
        for x, tila in moonwalkit(n):
            if x not in ONNISTUU and x not in LIIAN_AIKAISIN:
                continue
            with self.subTest(x=x):
                n.lataa(tila)
                n.aja(hyppy, "oikea", "x", "r", "a")
                n.kunnes(lambda: n.lue("MF_Tila") == 2, "oikea", "x", "r")
                self.assertEqual((n.lue("TG_Putki"), tgapu.palaute(n.peli)),
                                 (1, "") if x in ONNISTUU else (0, "JUMP CLOSER TO THE EDGE"))

    def test_vain_reunalla_lyhyt_painallus(self):
        self.hyppaa_joka_kohdassa(1)

    def test_vain_reunalla_pitka_painallus(self):
        self.hyppaa_joka_kohdassa(8)

    def test_napit_on_pidettava_pohjassa(self):
        n = huone(1)
        malli.moonwalk(n)
        n.aja(4, "oikea", "x", "r", "a")
        n.aja(60)                               # irti päästettäessä Samus jää reunalle
        self.assertEqual(n.lue("MF_Tila"), 0)
        n.kunnes(lambda: n.lue("MF_Tila") == 2, "oikea")
        self.assertEqual((n.lue("TG_Putki"), tgapu.palaute(n.peli)), (0, "KEEP HOLDING ALL BUTTONS"))

    def test_kaveltya_putoamista_ei_lasketa(self):
        n = huone(1)
        n.kunnes(lambda: n.lue("MF_Tila") == 2, "oikea")
        self.assertEqual((n.lue("TG_Putki"), tgapu.palaute(n.peli)), (0, "JUMP WHILE BACKING UP"))


class Portti(unittest.TestCase):
    def putoa(self, *tasot):
        for taso in tasot:
            n = huone(taso)
            alku = n.tallenna()
            for hyppy in (0, 6, 12, 20):
                for vasen in (0, 40, 70, 90):
                    with self.subTest(taso=taso, hyppy=hyppy, vasen=vasen):
                        n.lataa(alku)
                        n.kunnes(lambda: n.x >= 128, "oikea")
                        n.aja(hyppy, "oikea", "a")
                        n.kunnes(lambda: malli.putoaa(n), *(("oikea",) if n.x < 160 else ()))
                        n.aja(vasen)
                        for ruutu in range(150 - vasen):
                            pallo = taso == 5 and 60 <= ruutu + vasen < 72 and (ruutu + vasen) % 6 < 3
                            n.aja(1, "alas" if pallo else "vasen")
                            if not n.lue("TG_Kesken") or n.lue("Energy") < 60:      # tason 4 piikit
                                break
                        self.assertEqual((n.maalissa, n.lue("TG_Putki")), (0, 0))

    def test_tavallinen_putoaminen_ei_ehdi_2_ja_3(self):
        self.putoa(2, 3)

    def test_tavallinen_putoaminen_ei_ehdi_4_ja_5(self):
        self.putoa(4, 5)

    def test_seinahypyt_vain_hidastavat(self):
        """Yksi ja kaksi potkua kuilun seinistä. Jokainen potku nostaa Samusta."""
        for potkuja in (1, 2):
            with self.subTest(potkuja):
                n = huone(2)
                n.kunnes(lambda: n.x >= 128, "oikea")
                n.aja(12, "oikea", "a")
                n.kunnes(lambda: n.y > 260, "oikea")    # ylempää Samus nousisi takaisin reunalle
                suunta = "oikea"
                for _ in range(potkuja):
                    n.seinahyppy(suunta)
                    suunta = "vasen" if suunta == "oikea" else "oikea"
                self.assertLess(n.y, 600)
                for _ in range(250):
                    n.aja(1, "vasen")
                self.assertEqual((n.maalissa, n.lue("TG_Putki"), n.lue("TGP_Auki")), (0, 0, 0))

    def test_moonfall_ehtii_vaikka_kaantyy_vasta_alhaalla(self):
        """Pelaaja saa reagoida laskeutumiseen: vasen painetaan vasta, kun Samus on lattialla."""
        for taso in (2, 3):
            with self.subTest(taso):
                n = huone(taso)
                malli.moonfall(n)
                n.kunnes(lambda: n.y == LATTIA[taso])
                n.aja(6)
                malli.ovelle(n)

    def test_sulkeutunut_portti_kertoo_syyn_ja_aukeaa_seuraavaan_yritykseen(self):
        n = huone(2)
        n.kunnes(lambda: malli.putoaa(n), "oikea")
        n.kunnes(lambda: not n.lue("TGP_Auki"))
        n.aja(2)
        self.assertEqual(tgapu.palaute(n.peli), "THE GATE CLOSED")
        for nimi, arvo in (("SamusXPosition", 60), ("SamusPreviousXPosition", 60), ("SamusYPosition", 155), ("SamusPreviousYPosition", 155)):
            n.peli.kirjoita(nimi, arvo)
        n.aja(3)
        n.kunnes(lambda: n.lue("TGP_Auki"), "oikea", enintaan=60)


class Lattia(unittest.TestCase):
    """Nopeus on alhaalla jopa 18 pikseliä ruudussa. Pahin ajoitus on jokin hypyn hetkistä."""

    def putoa(self, taso, pallo=None):
        n = huone(taso)
        for x, tila in moonwalkit(n, ONNISTUU[0]):
            if x not in ONNISTUU:
                continue
            with self.subTest(x=x):
                n.lataa(tila)
                n.aja(1, "oikea", "x", "r", "a")
                n.kunnes(lambda: malli.putoaa(n), "oikea", "x", "r")
                if pallo:
                    n.aja(pallo)
                    malli.palloksi(n)
                n.aja(110 - (pallo or 0))
                self.assertEqual(n.y, LATTIA[taso] + (14 if pallo else 0))
                ennen = n.x
                n.aja(20, "oikea")
                self.assertGreater(n.x, ennen + 10, "Samus ei pääse liikkeelle")

    def test_jaloilleen(self):
        self.putoa(3)

    def test_pallona(self):
        self.putoa(5, 20)

    def test_pallona_myohaan(self):
        self.putoa(5, 50)


class Moonwalk(unittest.TestCase):
    def liikkuu(self, peli):
        peli.aja(12, "vasen")
        peli.aja(20)
        x = peli.lue("SamusXPosition")
        peli.aja(30, "oikea", "x")
        return peli.lue("SamusXPosition") > x and peli.lue("MovementType") & 0xFF == 0x10

    def test_vain_moonfallin_huoneissa_ilman_asetusta(self):
        for nimi, odotus in (("moonfall_1", True), ("walljump_1", False)):
            with self.subTest(nimi):
                peli = tgapu.harjoitus(tg.huoneen_numero(nimi))
                self.assertEqual(peli.lue("Moonwalk"), 0)
                self.assertEqual(self.liikkuu(peli), odotus)
                self.assertEqual(peli.lue("Moonwalk"), 0)

    def test_boss_rush_noudattaa_pelaajan_asetusta(self):
        for asetus in (0, 1):
            with self.subTest(asetus):
                peli = aloita_kierros()
                peli.kirjoita("Moonwalk", asetus)
                self.assertEqual(self.liikkuu(peli), bool(asetus))


    def test_tavallinen_peli_on_kuin_alkuperainen(self):
        """Sama ohjaus modissa ja alkuperäisessä pelissä, asetus pois ja päällä: Samuksen paikka ja asento joka ruudulla."""
        for asetus in (0, 1):
            with self.subTest(asetus):
                jaljet = []
                for rom in (None, rakenna.ALKUP_ROM):
                    peli = Peli(rom) if rom else Peli()
                    if rom:
                        peli.aloita_peli()
                    else:
                        peli.alkuun(Peli.aloita_peli)
                    peli.aja(400)
                    peli.kirjoita("Moonwalk", asetus)
                    jalki = []
                    for ruutuja, napit in ((12, ("vasen",)), (20, ()), (30, ("oikea", "x")), (30, ("oikea", "x", "r")),
                                           (8, ("oikea", "x", "r", "a")), (50, ("oikea", "x", "r"))):
                        for _ in range(ruutuja):
                            peli.aja(1, *napit)
                            jalki.append(tuple(map(peli.lue, ("SamusXPosition", "SamusYPosition", "Pose"))))
                    jaljet.append(jalki)
                self.assertEqual(*jaljet)
                self.assertEqual(any(asento == 0x49 for _, _, asento in jaljet[0]), bool(asetus))


if __name__ == "__main__":
    unittest.main()
