"""Continuous wall jump: palkin ikkuna, hypyn kohta ja vauhti, asennon vaihto ja pylväs, jonka vain potku pilarista avaa."""
import re
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import huoneet
import tg
from mallitekija import Nauhoitin
from mallit import cwj as malli

PILARI = 17 * 16                # ylimmän portaan oikea reuna tasoilla 1-3
IKKUNAT = {173: range(76, 81), 181: range(82, 87), 187: range(89, 92)}      # hypyn x: hypyn ruudut, joilla potku onnistuu


def huone(taso):
    n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"cwj_{taso}"))
    return n, n.tallenna()


def lahto(n, x):
    """Samus paikallaan kasvot oikealle kohdassa x."""
    n.peli.kirjoita("SamusXPosition", x)
    n.aja(20)


def potkaisee(n, *napit):
    """Lentää hyppynappi pohjassa ja potkaisee heti, kun voi. False, jos lento päättyy sitä ennen."""
    while n.lue("SamusYDirection") and n.liike == 3 and n.y < 330:
        if n.x >= PILARI - 4 and malli.vapaa(n):
            return True
        n.aja(1, "oikea", "a", *napit)
    return False


class Lahto(unittest.TestCase):
    def test_vauhdinoton_pituudella_ei_ole_valia(self):
        n, _ = huone(1)
        lahto(n, 60)
        alku = n.tallenna()
        vauhdit = set()
        for matka in range(24, 105, 8):
            n.lataa(alku)
            lahto(n, 178 - matka)
            n.kunnes(lambda: n.x >= 176, "oikea")
            vauhdit.add((n.lue("SamusXBaseSpeed"), n.lue("SamusXBaseSubSpeed")))
        self.assertEqual(len(vauhdit), 1)

    def test_hypyn_kohta_on_sama_kuin_taulukossa(self):
        """Taulukon rajojen ulkopuolelta ei voi potkaista, ja sisällä onnistuu yli 70 % kohdista."""
        for taso, alue in ((1, range(173, 192)), (3, range(173, 182))):
            n, _ = huone(taso)
            lahto(n, 60)
            alku, tulos = n.tallenna(), {}
            for siirto in (0, 1, 2):
                for kohta in range(162, 198, 3):
                    n.lataa(alku)
                    lahto(n, 60 + siirto)
                    n.kunnes(lambda: n.x >= kohta, "oikea")
                    if n.lue("SamusYDirection"):
                        continue
                    x = n.x
                    n.aja(4, "oikea", "a")
                    tulos[x] = potkaisee(n)
            with self.subTest(taso=taso):
                self.assertEqual([x for x, onnistui in tulos.items() if onnistui and x not in alue], [])
                sisalla = [onnistui for x, onnistui in tulos.items() if x in alue]
                self.assertGreater(sum(sisalla) / len(sisalla), 0.7, tulos)


class Ajoitus(unittest.TestCase):
    def test_ikkuna_on_sama_kuin_pelissa(self):
        n, _ = huone(1)
        lahto(n, 60)
        alku = n.tallenna()
        for kohta, ikkuna in IKKUNAT.items():
            n.lataa(alku)
            n.kunnes(lambda: n.x >= kohta, "oikea")
            hyppy = n.tallenna()
            for ruutu in range(ikkuna[0] - 3, ikkuna[-1] + 3):
                with self.subTest(kohta=kohta, ruutu=ruutu):
                    n.lataa(hyppy)
                    n.aja(ruutu - 2, "oikea", "a")
                    n.aja(2, "oikea")
                    n.aja(2, "oikea", "a")
                    self.assertEqual(n.liike == 0x14, ruutu in ikkuna)
                    self.assertEqual(n.lue("TG_Putki"), int(ruutu in ikkuna))


class Neuvot(unittest.TestCase):
    def neuvo(self, taso, kohta, *napit):
        return self.neuvo_hypysta(huone(taso)[0], kohta, *napit)

    def neuvo_hypysta(self, n, kohta, *napit):
        malli.hyppy(n, kohta, *napit)
        for _ in range(150):
            if tgapu.palaute(n.peli):
                break
            n.aja(1, "oikea", "a", *napit)
        return tgapu.palaute(n.peli)

    def test_alussa_ei_neuvota(self):
        for taso in range(1, 6):
            with self.subTest(taso=taso):
                self.assertEqual(tgapu.palaute(tgapu.harjoitus(tg.huoneen_numero(f"cwj_{taso}"))), "")

    def test_juoksusta(self):
        self.assertIn("LESS SPEED", self.neuvo(2, 160, "b"))

    def test_liian_aikaisesta_hypysta(self):
        self.assertEqual(self.neuvo(2, 160), "JUMP CLOSER TO THE EDGE")

    def test_liian_myohaisesta_hypysta(self):
        """Myös tason 4 ensimmäisessä raossa, jonka laava on toisen raon laavaa ylempänä, ja heti alueen jälkeen reunalla."""
        for taso, kohta in ((3, 186), (4, 183), (4, 189), (2, 191)):
            with self.subTest(taso=taso, kohta=kohta):
                self.assertEqual(self.neuvo(taso, kohta), "JUMP A LITTLE EARLIER")

    def test_tason_4_toisesta_raosta(self):
        for kohta, neuvo in ((620, "JUMP CLOSER TO THE EDGE"), (642, "JUMP A LITTLE EARLIER")):
            with self.subTest(kohta=kohta):
                n, _ = huone(4)
                malli.rako(n, 173, PILARI)
                n.aja(130)                              # edellinen palaute pois
                self.assertEqual(self.neuvo_hypysta(n, kohta), neuvo)

    def test_kavelysta_moatissa(self):
        self.assertIn("MORE SPEED", self.neuvo(5, 208))

    def test_reunan_yli_ilman_hyppya(self):
        """Vauhti oli oikea, joten neuvo koskee hypyn kohtaa. Väärä vauhti kerrotaan silloinkin ensin."""
        for taso, napit, neuvo in ((5, ("b",), "JUMP A LITTLE EARLIER"), (5, (), "MORE SPEED"),
                                   (3, (), "JUMP A LITTLE EARLIER"), (3, ("b",), "LESS SPEED")):
            with self.subTest(taso=taso, napit=napit):
                n, _ = huone(taso)
                n.kunnes(lambda: n.lue("SamusYDirection"), "oikea", *napit, enintaan=200)
                for _ in range(100):
                    if tgapu.palaute(n.peli):
                        break
                    n.aja(1, "oikea", *napit)
                self.assertIn(neuvo, tgapu.palaute(n.peli))

    def test_onnistuneesta_ei_neuvota(self):
        n, _ = huone(2)
        malli.rako(n, 176, PILARI)
        n.aja(4)
        self.assertEqual((tgapu.palaute(n.peli), n.lue("TGP_Auki")), ("GOOD", 1))

    def test_potku_ilman_suuntaa_saa_wall_jumpin_neuvon(self):
        """Neuvo on tiedostossa walljump.asm, joka on eri pankissa kuin tämä tekniikka."""
        n, _ = huone(1)
        malli.hyppy(n, 173)
        self.assertTrue(potkaisee(n))
        n.aja(2, "oikea")
        n.aja(4, "a")
        self.assertEqual((n.liike, tgapu.palaute(n.peli)), (3, "HOLD AWAY FROM THE WALL"))


class Asento(unittest.TestCase):
    """Lyhyt hyppy, joka ei osu kattoon: potkua ei saa, ellei eteen-nuolta päästetä ja paineta uudestaan."""

    def setUp(self):
        self.n, _ = huone(1)
        lahto(self.n, 60)
        malli.hyppy(self.n, 187)
        self.n.aja(18, "oikea", "a")
        self.n.kunnes(lambda: self.n.x >= PILARI + 4, "oikea")

    def test_ilman_vaihtoa_tulee_neuvo(self):
        self.n.aja(2, "oikea", "a")
        self.assertNotEqual(self.n.liike, 0x14)
        self.assertIn("HIT THE CEILING OR RETAP", tgapu.palaute(self.n.peli))

    def test_nuolen_uusi_painallus_riittaa(self):
        self.n.aja(1)
        self.n.aja(2, "oikea")
        self.n.aja(2, "oikea", "a")
        self.assertEqual((self.n.liike, self.n.lue("TG_Putki"), self.n.lue("TGP_Auki")), (0x14, 1, 1))


class Portti(unittest.TestCase):
    def juoksuhyppy(self, n, kohta):
        """Raon yli juosten ja ilman potkua."""
        malli.hyppy(n, kohta, "b")
        n.aja(40, "oikea", "b", "a")
        malli.maahan(n, "b")

    def tarkista_kiinni(self, n):
        n.aja(60, "oikea")
        n.kunnes(lambda: "KICK" in tgapu.palaute(n.peli), "oikea")
        self.assertIn("KICK OFF EVERY PILLAR", tgapu.palaute(n.peli))
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_juoksuhypylla_ei_paase_maaliin(self):
        for taso in (2, 3):
            with self.subTest(taso=taso):
                n, _ = huone(taso)
                lahto(n, 40)
                self.juoksuhyppy(n, 184)
                self.tarkista_kiinni(n)

    def test_yksi_potku_kahdesta_ei_riita(self):
        n, _ = huone(4)
        lahto(n, 40)
        self.juoksuhyppy(n, 184)
        n.aja(20)
        malli.rako(n, 636, 46 * 16)
        self.assertEqual(n.lue("CWJ_Potkut"), 0b10)
        self.tarkista_kiinni(n)

    def test_pilarin_paalta_ei_lasketa(self):
        """Pilarille laskeutuminen, askel alas ja potku samasta pilarista ilmassa käännyttyä."""
        n, _ = huone(2)
        malli.hyppy(n, 162)
        malli.maahan(n, "a")
        self.assertEqual(n.y, 187)
        n.kunnes(lambda: n.x >= PILARI - 4, "oikea")
        n.aja(4, "oikea", "a")
        n.kunnes(lambda: n.x >= PILARI + 16, "oikea")
        n.kunnes(lambda: n.x <= PILARI + 8, "vasen")
        n.aja(2, "oikea")
        n.aja(2, "oikea", "a")
        self.assertEqual((n.lue("CWJ_Potkut"), n.lue("TGP_Auki")), (0, 0))

    def test_seinahyppy_kuopasta_ei_avaa(self):
        """Kuopan pohjalta pilaria kohti ja tavallinen wall jump sen takareunasta."""
        n, _ = huone(2)
        n.kunnes(lambda: n.y > 300, "oikea")
        n.kunnes(lambda: n.x >= 340, "oikea")
        n.aja(4, "vasen")
        n.kunnes(lambda: malli.vapaa(n), "vasen", "a")
        n.aja(2, "oikea")
        n.aja(2, "oikea", "a")
        self.assertEqual((n.liike, n.lue("CWJ_Potkut"), n.lue("TGP_Auki")), (0x14, 0, 0))

    def test_kuoppaan_putoaminen_sulkee_pylvaan(self):
        n, _ = huone(2)
        malli.hyppy(n, 176)
        malli.potku(n, PILARI)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        n.aja(90, "vasen")                      # portaille ja niiltä kuoppaan
        n.kunnes(lambda: n.y > 300 and n.lue("SamusYDirection") == 0, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.lue("CWJ_Potkut")), (0, 0))

    def test_taulukko_on_sama_kuin_kartoissa(self):
        koodi = (Path(__file__).parents[1] / "src/tg/tekniikat/cwj.asm").read_text(encoding="utf-8")
        taulukot = dict(re.findall(r"^  \.t(\d): dw (.*)$", koodi, re.M))
        self.assertEqual(sorted(taulukot), list("12345"))
        for taso, rivi in taulukot.items():
            lattia, este, juosten, *pilarit = [osa.removesuffix("*16") for osa in rivi.split(", ")[:-1]]
            kartta = next(k for k in huoneet.kartat(huoneet.KARTAT / "tg") if k.nimi == f"cwj_{taso}")
            esteet = [sanat[2] for _, sanat in kartta.lisat if sanat[:2] == ["plm", "TG_PLM_Este"]]
            self.assertEqual(esteet or ["$7FFF"], [este], kartta.nimi)
            self.assertEqual(juosten, str(int(taso == "5")))
            kiinteaa = [[s >> 12 == huoneet.TYYPIT["kiintea"] for s, _ in rivi] for rivi in kartta.etuala]
            self.assertTrue(kiinteaa[int(lattia)][-3] and not kiinteaa[int(lattia) - 1][-3], kartta.nimi)
            for reuna, alue, ensimmainen, viimeinen in zip(*[iter(map(int, pilarit))] * 4):
                huippu = next(y for y in range(8, 24) if kiinteaa[y][reuna - 1])
                self.assertFalse(kiinteaa[huippu][reuna - 2] or kiinteaa[huippu - 1][reuna - 1], kartta.nimi)
                portaita = next(k for k in range(5) if not kiinteaa[huippu + 4][reuna + k])
                self.assertEqual(alue, 20 + 16 * portaita, kartta.nimi)
                reunat = [x for x in range(8, reuna) if kiinteaa[huippu][x] and not kiinteaa[huippu][x + 1]]
                self.assertLess(ensimmainen, viimeinen)
                self.assertTrue(0 <= 16 * (reunat[-2] + 1) - viimeinen + 2 <= 24, kartta.nimi)


if __name__ == "__main__":
    unittest.main()
