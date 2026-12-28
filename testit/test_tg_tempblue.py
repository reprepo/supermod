"""Temporary bluen tunnistus: sininen kyykky, hyppyjen ketju ja pylväs, joka aukeaa vain sinisellä hypyllä kyykystä."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import paluureitti
import shinespark
import speedball
import tempblue
from tempblue import TAHTAYS, sininen

HUONE = tg.huoneen_numero("tempblue_1")
ENNEN, POMPPU = 8, 20                           # avauksen ikkunat: ennen lattiaa ja pompun aikana
LINKKEJA = {2: 0, 3: 1, 4: 3, 5: 2}             # hyppyjä ketjussa ennen kuin seuraava avaa pylvään
HYLLYT = {2: (800, 331), 3: (896, 315), 4: (1056, 331), 5: (704, 587)}      # hyllyn reuna ja seisovan Samuksen korkeus
ESTEET = {2: 752, 3: 752, 4: 752, 5: 496}       # ensimmäinen seinä, askelma tai kuoppa radan jälkeen
PORTTI = "BLUE CROUCH JUMPS OPEN THIS"


@functools.cache
def vauhdissa(taso=1):
    n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
    if taso == 5:
        tempblue.lataa(n, 6)
    else:
        n.kunnes(lambda: sininen(n), "oikea", "b")
    return n, n.tallenna()


@functools.cache
def kyykyssa():
    n, tila = vauhdissa()
    n.lataa(tila)
    tempblue.kyykky(n)
    return n, n.tallenna()


def palloksi(n, eteen=20, tauko=0):
    n.aja(eteen, "a", TAHTAYS, "oikea")
    n.aja(3, "a", "alas")
    n.aja(3, "a")
    n.aja(3, "a", "alas")
    n.aja(tauko, "a")


class Kyykky(unittest.TestCase):
    def test_tahtaysnappi_ehtii_neljan_ruudun_sisalla(self):
        n, tila = vauhdissa()
        for viive in range(8):
            with self.subTest(viive=viive):
                n.lataa(tila)
                if viive:
                    n.aja(1, "alas")
                    n.aja(viive - 1)
                n.aja(12, TAHTAYS, *(() if viive else ("alas",)))
                self.assertEqual(sininen(n), viive <= 4)
                self.assertEqual(tgapu.palaute(n.peli), "" if viive <= 4 else "KEEP AIMING AND DO NOT TURN")

    def test_sininen_kestaa_napin_ajan(self):
        n, tila = kyykyssa()
        n.lataa(tila)
        n.aja(600, TAHTAYS)
        self.assertTrue(sininen(n))
        n.aja(1)
        self.assertFalse(sininen(n))

    def test_hyppy_valahdyksen_aikana_on_shinespark(self):
        n, tila = vauhdissa()
        n.lataa(tila)
        n.aja(6, TAHTAYS, "alas")
        n.aja(60, TAHTAYS)
        n.aja(8, TAHTAYS, "a")
        self.assertEqual(n.liike, 0x1B)
        self.assertEqual((tgapu.palaute(n.peli), n.lue("TG_Putki")), ("WAIT FOR THE FLASH TO END", 0))


class Ketju(unittest.TestCase):
    def avaus(self, ruutu, eteen=20, irti=4):
        """Avaus alkaa, kun pallo on ollut ilmassa ruutu ruutua. Palauttaa (onko sinisenä kyykyssä, tulos, kohta, putki, teksti)."""
        n, tila = kyykyssa()
        n.lataa(tila)
        n.peli.kirjoita("TG_PalkkiTulos", 9)
        palloksi(n, eteen)
        n.aja(ruutu, "oikea")
        n.aja(irti, "oikea", "ylos", TAHTAYS)
        n.aja(36 - irti, TAHTAYS)
        arvo = n.lue("TG_PalkkiArvo")
        return (sininen(n) and n.liike == 5, n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_Putki"),
                tgapu.palaute(n.peli))

    def test_ikkunat_ovat_samat_kuin_pelissa(self):
        for eteen, alku in ((20, 56), (8, 68)):
            hyvat = [*range(alku, alku + ENNEN), *range(alku + ENNEN + 1, alku + ENNEN + 1 + POMPPU)]
            for ruutu in range(alku - 6, alku + 36):
                with self.subTest(eteen=eteen, ruutu=ruutu):
                    onnistui, tulos, kohta, putki, _ = self.avaus(ruutu, eteen)
                    if ruutu in hyvat:
                        odotettu = ruutu - alku if ruutu < alku + ENNEN else ruutu - alku - ENNEN - 1
                        self.assertEqual((onnistui, tulos, kohta, putki), (True, 1, odotettu, 2))
                    elif ruutu < alku:
                        self.assertEqual((onnistui, tulos, putki), (False, 0, 0))
                        self.assertAlmostEqual(kohta, ruutu - alku, delta=1)
                    elif ruutu in (alku + 30, alku + 31):                # toisen kosketuksen jälkeen: kelpaa, ikkunan loppu
                        self.assertEqual((onnistui, tulos, kohta, putki), (True, 1, POMPPU - 1, 2))
                    else:
                        self.assertEqual((onnistui, putki), (False, 0))
                        self.assertNotEqual(tulos, 1)

    def test_eteen_irti_kuuden_ruudun_sisalla(self):
        self.assertEqual([self.avaus(60, irti=irti)[0] for irti in (1, 7, 8, 12)], [True, True, False, False])

    def test_eteen_viimeistaan_neljan_ruudun_paasta(self):
        n, tila = kyykyssa()
        for tauko in range(8):
            with self.subTest(tauko=tauko):
                n.lataa(tila)
                palloksi(n, tauko=tauko)
                n.aja(12, "oikea")
                self.assertEqual(sininen(n), tauko <= 4)
                self.assertEqual(tgapu.palaute(n.peli), "" if tauko <= 4 else "HOLD FORWARD AS A BALL")

    def test_seisaalleen_laskeutuminen_lopettaa(self):
        n, tila = kyykyssa()
        n.lataa(tila)
        n.aja(120, "a", TAHTAYS)
        self.assertEqual((sininen(n), tgapu.palaute(n.peli)), (False, "MORPH TO LAND BLUE"))


class KyykynPaikka(unittest.TestCase):
    """Kyykky täydestä vauhdista joka ruudulla siitä alkaen, kun Samus muuttuu siniseksi. Ikkunassa pääsee maaliin asti."""
    # Tasolla 3 joko yksi hyppy askelmalle tai kaksi, joista toinen alkaa askelman vierestä suoraan ylös
    TAVAT = {2: [((), (), 0)], 3: [((0,), ("oikea",), -16), ((0, 8), ("oikea",), -16)]}

    def onnistuu(self, taso, ruutu):
        """Palauttaa (Samuksen kohta ennen kyykkyä, pääsikö maaliin)."""
        n, tila = vauhdissa(taso)
        for linkit, suunta, siirto in self.TAVAT[taso]:
            n.lataa(tila)
            n.aja(ruutu, "oikea", "b")
            kohta = n.x
            tempblue.kyykky(n)
            pohja = n.y
            for ylos in linkit:
                if sininen(n):
                    tempblue.linkki(n, 26, ylos=ylos)
            if sininen(n) and (not linkit or n.y < pohja) and tempblue.hyppy_kahdesti(n, *suunta, siirto=siirto):
                return kohta, True
        return kohta, False

    def ikkuna(self, taso, vahintaan, enintaan):
        n, tila = vauhdissa(taso)
        n.lataa(tila)
        alku, pituus = n.x, 0
        while True:
            kohta, onnistui = self.onnistuu(taso, pituus)
            if not onnistui:
                break
            pituus += 1
        kartta = (tg.KARTAT / f"tempblue_{taso}.txt").read_text().split("[kartta]\n")[1].split("\n")
        merkki = kartta[27]                                             # vaaleat kivet lattiassa ovat kyykyn paikka
        self.assertGreaterEqual(pituus, vahintaan)
        self.assertLessEqual(pituus, enintaan)
        self.assertGreaterEqual(16 * merkki.index("="), alku)
        self.assertLessEqual(16 * merkki.rindex("=") + 16, kohta)

    def test_taso_2(self):
        self.ikkuna(2, 18, 30)

    def test_taso_3(self):
        self.ikkuna(3, 12, 17)


class Pylvas(unittest.TestCase):
    def test_aukeaa_vasta_kun_ketju_on_tarpeeksi_pitka(self):
        for taso, tarve in LINKKEJA.items():
            n, tila = vauhdissa(taso)
            for linkkeja in range(tarve + 1):
                with self.subTest(taso=taso, linkkeja=linkkeja):
                    n.lataa(tila)
                    tempblue.kyykky(n)
                    n.peli.kirjoita(n.peli.osoite("TB_Linkit"), linkkeja)
                    n.aja(10, "a", TAHTAYS)
                    self.assertEqual(n.lue("TGP_Auki"), int(linkkeja == tarve))
                    n.kunnes(lambda: n.liike == 0, TAHTAYS)
                    n.aja(5)                                            # takaisin pohjalla ilman sinistä
                    self.assertEqual(n.lue("TGP_Auki"), int(linkkeja == tarve and taso <= 3))

    def yrita(self, taso, liike):
        """Ohitusyritys täydestä vauhdista ja sen jälkeen hyppyjä oikealle. Palauttaa, pääsikö Samus hyllylle."""
        n, tila = vauhdissa(taso)
        n.lataa(tila)
        reuna, korkeus = HYLLYT[taso]
        liike(n)
        hyllylla, tekstit = False, set()
        for ruutu in range(200):
            n.aja(1, "oikea", *(("a",) if ruutu % 40 < 25 else ()))
            hyllylla = hyllylla or n.x >= reuna and n.y <= korkeus
            tekstit.add(tgapu.palaute(n.peli))
            self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))
            if n.lue("Energy") == 0 or n.x < reuna - 400:               # osui piikkeihin ja aloitti alusta
                break
        if hyllylla:
            self.assertIn(PORTTI, tekstit)
        return hyllylla

    def test_juoksuhypylla_paasee_hyllylle_mutta_ei_lapi(self):
        for taso, (matka, kesto) in {2: (150, 60), 3: (84, 60), 4: (30, 60), 5: (30, 60)}.items():
            def liike(n, raja=ESTEET[taso] - matka, kesto=kesto, kahdesti=taso > 3):
                n.kunnes(lambda: n.x >= raja, "oikea", "b")
                n.aja(kesto, "oikea", "b", "a")
                if kahdesti:
                    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b")
                    n.aja(1, "oikea", "b")
                    n.aja(50, "oikea", "b", "a")
            with self.subTest(taso):
                self.assertTrue(self.yrita(taso, liike))

    def test_shinespark_ja_speedball_eivat_avaa(self):
        for taso, este in ESTEET.items():
            for matka in (60, 100, 140):
                def spark(n, suunta, raja=este - matka):
                    n.kunnes(lambda: n.x >= raja, "oikea", "b")
                    n.aja(1, "alas")
                    n.aja(8)
                    shinespark.lenna(n, suunta)

                def pallo(n, raja=este - matka):
                    n.kunnes(lambda: n.x >= raja, "oikea", "b")
                    speedball.speedball(n)
                    n.aja(30, "oikea", "b")
                for nimi, liike in (("ylos", lambda n: spark(n, "ylos")), ("viistoon", lambda n: spark(n, "r")),
                                    ("sivulle", lambda n: spark(n, "oikea")), ("speedball", pallo)):
                    with self.subTest(taso=taso, matka=matka, liike=nimi):
                        try:
                            self.yrita(taso, liike)
                        except TimeoutError:                            # piikit tappoivat, ja huone alkoi alusta
                            n = vauhdissa(taso)[0]
                            self.assertFalse(n.maalissa)

    def test_maaliovelta_paasee_alkuun_kavellen_ja_hyppien(self):
        for taso in HYLLYT:
            with self.subTest(taso):
                peli = tgapu.harjoitus(HUONE + taso - 1)
                paluureitti.maaliovelle(peli, HUONE + taso - 1)
                matka = paluureitti.Matka(peli, f"tempblue_{taso}")
                for ruutu in range(1200):
                    peli.aja(1, "vasen", *(("a",) if ruutu % 60 < 12 else ()))
                    if peli.lue("SamusXPosition") <= matka.x + 4 and peli.lue("SamusYDirection") == 0:
                        break
                peli.aja(30)
                self.assertTrue(matka.perilla(), peli.tilanne())


if __name__ == "__main__":
    unittest.main()
