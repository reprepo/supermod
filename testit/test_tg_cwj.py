"""Continuous wall jump: palkin ikkuna, asennon vaihto katosta tai nuolesta ja pylväs, jonka vain potku pilarista avaa."""
import re
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import huoneet
import tg
from mallitekija import Nauhoitin
from mallit import cwj as malli, yksiseina

IKKUNAT = {2: range(69, 75), 4: range(69, 74), 6: range(69, 71)}    # juoksun ruudut: hypyn ruudut, joilla potku onnistuu


def huone(taso):
    """Samus seisoo askelman vieressä hyppyvalmiina."""
    n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"cwj_{taso}"))
    malli.alkuun(n)
    return n, n.tallenna()


def maahan(n, *napit):
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", *napit)


class Ajoitus(unittest.TestCase):
    def test_ikkuna_on_sama_kuin_pelissa(self):
        n, alku = huone(1)
        for juoksu, ikkuna in IKKUNAT.items():
            for ruutu in range(ikkuna[0] - 3, ikkuna[-1] + 4):
                with self.subTest(juoksu=juoksu, ruutu=ruutu):
                    n.lataa(alku)
                    n.aja(juoksu, "oikea")
                    n.aja(ruutu - 2, "oikea", "a")
                    n.aja(2, "oikea")
                    n.aja(2, "oikea", "a")
                    self.assertEqual(n.liike == 0x14, ruutu in ikkuna)
                    n.aja(2, "oikea", "a")
                    kohta = ruutu - ikkuna[0]
                    tulos = 1 if ruutu in ikkuna else 0 if kohta < 0 else 2
                    self.assertEqual((n.lue("TG_PalkkiTulos"), n.lue("TG_Putki")), (tulos, tulos == 1))
                    if tulos < 2:
                        self.assertEqual(n.lue("TG_PalkkiArvo"), kohta & 0xFFFF)


class Asento(unittest.TestCase):
    """Hyppy, joka ei osu kattoon: potkua ei saa, ellei eteen-nuolta päästetä ja paineta uudestaan."""

    def setUp(self):
        self.n, _ = huone(1)
        self.n.aja(8, "oikea")
        self.n.aja(28, "oikea", "a")
        self.n.kunnes(lambda: self.n.x >= 256 + 5, "oikea")

    def test_ilman_vaihtoa_tulee_neuvo(self):
        self.n.aja(2, "oikea", "a")
        self.assertNotEqual(self.n.liike, 0x14)
        self.assertIn("HIT THE CEILING OR RETAP", tgapu.palaute(self.n.peli))

    def test_potku_ilman_suuntaa_saa_wall_jumpin_neuvon(self):
        """Neuvo on tiedostossa walljump.asm, joka on eri pankissa kuin tämä tekniikka."""
        n, _ = huone(1)
        n.kunnes(lambda: n.x >= 170, "oikea")
        n.aja(4, "oikea", "a")
        n.kunnes(lambda: n.x >= 252, "oikea", "a")
        n.kunnes(lambda: malli.vapaa(n), "oikea", "a")
        n.aja(2, "oikea")
        n.aja(4, "a")
        self.assertEqual((n.liike, tgapu.palaute(n.peli)), (3, "HOLD AWAY FROM THE WALL"))

    def test_nuolen_uusi_painallus_riittaa(self):
        self.n.aja(1)
        self.n.aja(2, "oikea")
        self.n.aja(2, "oikea", "a")
        self.assertEqual((self.n.liike, self.n.lue("TG_Putki"), self.n.lue("TGP_Auki")), (0x14, 1, 1))


class Portti(unittest.TestCase):
    def juoksuhyppy(self, n):
        """Raon yli juosten ja ilman potkua."""
        n.aja(14, "oikea", "b")
        n.aja(50, "oikea", "b", "a")
        maahan(n, "b")

    def tarkista_kiinni(self, n):
        n.aja(90, "oikea")
        self.assertIn("KICK OFF EVERY PILLAR", tgapu.palaute(n.peli))
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_juoksuhypylla_ei_paase_maaliin(self):
        for taso in (2, 3):
            with self.subTest(taso=taso):
                n, _ = huone(taso)
                self.juoksuhyppy(n)
                self.tarkista_kiinni(n)

    def test_yksi_potku_kahdesta_ei_riita(self):
        for taso, seina, pilari in ((4, 448, 528), (5, 416, 512)):
            with self.subTest(taso=taso):
                n, _ = huone(taso)
                self.juoksuhyppy(n)
                malli.tunneliin(n, seina)
                malli.hyppy(n, seina, [(pilari, 1)])
                self.assertEqual(n.lue("CWJ_Potkut"), 0b10)
                self.tarkista_kiinni(n)

    def test_pilarin_paalta_ei_lasketa(self):
        """Pilarille nousu, hyppy sen päältä ja potku samasta pilarista ilmassa käännyttyä."""
        n, _ = huone(2)
        n.aja(40, "oikea", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")
        self.assertLess(n.y, 187 - 16)
        n.kunnes(lambda: n.x >= 254, "oikea")
        n.aja(4, "oikea", "a")
        n.kunnes(lambda: n.x >= 276, "oikea")
        n.kunnes(lambda: n.x <= 264, "vasen")   # takaisin aivan pilarin viereen
        n.aja(2, "oikea")
        n.aja(2, "oikea", "a")
        self.assertEqual((n.liike, n.lue("CWJ_Potkut"), n.lue("TGP_Auki")), (0x14, 0, 0))

    def test_seinahyppy_kuopasta_ei_avaa(self):
        """Takaseinästä vasemmalle ja siitä pilariin: tavallinen wall jump kuopan pohjalta."""
        n, _ = huone(2)
        n.kunnes(lambda: n.y > 300, "oikea")
        n.kunnes(lambda: n.x >= 290, "oikea")
        yksiseina.kiipea(n, 1)
        n.aja(18, "vasen", "a")
        n.kunnes(lambda: n.x <= 262, "vasen")
        n.aja(4, "oikea")
        n.aja(2, "oikea", "a")
        self.assertEqual((n.liike, n.lue("CWJ_Potkut"), n.lue("TGP_Auki")), (0x14, 0, 0))

    def test_kuoppaan_putoaminen_sulkee_pylvaan(self):
        n, _ = huone(2)
        n.aja(4, "oikea")
        n.aja(4, "oikea", "a")
        malli.potku(n, 256)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        n.kunnes(lambda: n.y > 300 and n.lue("SamusYDirection") == 0, "vasen")
        self.assertEqual((n.lue("TGP_Auki"), n.lue("CWJ_Potkut")), (0, 0))

    def test_taulukko_on_sama_kuin_kartoissa(self):
        koodi = (Path(__file__).parents[1] / "src/tg/tekniikat/cwj.asm").read_text(encoding="utf-8")
        taulukot = dict(re.findall(r"^  \.t(\d): dw (.*)$", koodi, re.M))
        self.assertEqual(sorted(taulukot), list("12345"))
        for taso, rivi in taulukot.items():
            lattia, este, *pilarit = [osa.removesuffix("*16") for osa in rivi.split(", ")[:-1]]
            lattia = int(lattia)
            kartta = next(k for k in huoneet.kartat(huoneet.KARTAT / "tg") if k.nimi == f"cwj_{taso}")
            esteet = [sanat[2] for _, sanat in kartta.lisat if sanat[:2] == ["plm", "TG_PLM_Este"]]
            self.assertEqual(esteet or ["$7FFF"], [este], kartta.nimi)
            kiinteaa = [s >> 12 == huoneet.TYYPIT["kiintea"] for s, _ in kartta.etuala[lattia - 1]]
            self.assertEqual([x + 1 for x in range(10, len(kiinteaa) - 1)
                              if kiinteaa[x] and not kiinteaa[x - 1] and not kiinteaa[x + 1]], [int(p) for p in pilarit], kartta.nimi)


if __name__ == "__main__":
    unittest.main()
