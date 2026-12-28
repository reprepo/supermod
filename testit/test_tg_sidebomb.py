"""Horizontal bomb jump: raot, joita yksi vino pommihyppy ei ylitä, väljyys ja portti, jonka vain lähtötasanteelta alkanut ketju avaa."""
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
from mallit import sidebomb as malli, vinobomb

RAOT = {1: 8, 2: 8, 3: 9, 4: 9, 5: 10}


def huone(taso):
    return Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"sidebomb_{taso}"))


def maalin_reuna(taso):
    return malli.REUNA + RAOT[taso] * 16


class Lento(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.n = huone(3)
        cls.n.kunnes(lambda: cls.n.x >= 100, "oikea")
        cls.alku = cls.n.tallenna()

    def ylittaa(self, **ajoitus):
        self.n.lataa(self.alku)
        malli.raon_yli(self.n, **ajoitus)
        yli = self.n.x >= maalin_reuna(3) - 4 and self.n.y < 11 * 16
        self.n.aja(2)
        self.assertEqual(self.n.lue("TGP_Auki"), int(yli))
        return yli

    def test_vaiheissa_on_varaa(self):
        for vaihe, arvot in (("alku", (malli.LAHTO - 14, malli.LAHTO + 5)), ("takaisin", (0, 14)), ("kolmas", (27, 29)), ("eteen", (0, 18))):
            for arvo in arvot:
                with self.subTest(**{vaihe: arvo}):
                    self.assertTrue(self.ylittaa(**{vaihe: arvo}))

    def test_pommin_puuttuessa_putoaa_ja_neuvo_kertoo_sen(self):
        for ajoitus, teksti in (({"toinen": 399}, "BOMB RIGHT AFTER THE PUSH"), ({"toinen": 60}, "1ST BOMB TOO LATE"),
                                ({"kolmas": 399}, "ANOTHER BOMB AT THE PEAK")):
            with self.subTest(**ajoitus):
                self.assertFalse(self.ylittaa(**ajoitus))
                self.assertIn(teksti, tgapu.palaute(self.n.peli))


class Portti(unittest.TestCase):
    def test_yksi_vino_pommihyppy_ei_riita(self):
        n = huone(2)
        n.kunnes(lambda: n.x >= 100, "oikea")
        vinobomb.palloksi(n)
        vinobomb.vino(n, malli.REUNA - 2)
        self.assertGreater(n.y, 11 * 16)
        self.assertLess(n.x, maalin_reuna(2) - 16)

    def test_hyppaamalla_ei_aukea(self):
        n = huone(2)
        n.kunnes(lambda: n.x >= malli.REUNA - 30, "oikea")
        n.kunnes(lambda: n.x >= maalin_reuna(2) + 10, "oikea", "a", enintaan=100)
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")
        self.assertLess(n.y, 11 * 16)
        n.aja(2)
        self.assertIn("MORE PUSHES IN THE AIR", tgapu.palaute(n.peli))
        n.aja(100, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_kuopasta_alkanut_ketju_ei_kelpaa(self):
        """Portti vaatii mahdottoman määrän työntöjä, kunnes Samus on taas lähtötasanteella."""
        n = huone(2)
        n.kunnes(lambda: n.x >= malli.REUNA + 20, "oikea")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0)
        n.aja(2)
        self.assertEqual((n.lue("HBJ_Kuopassa"), n.lue("CB_Vaadittu")), (1, 99))
        n.kunnes(lambda: n.x >= maalin_reuna(2) - 20, "oikea")
        n.aja(30, "oikea", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")
        self.assertLess(n.y, 11 * 16)
        self.assertEqual((n.lue("HBJ_Kuopassa"), n.lue("CB_Vaadittu")), (1, 99))
        n.kunnes(lambda: n.x <= malli.REUNA + 24, "vasen")
        n.aja(30, "vasen", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "vasen")
        n.aja(2)
        self.assertEqual((n.lue("HBJ_Kuopassa"), n.lue("CB_Vaadittu")), (0, 2))

    def test_mitat_ovat_samat_kuin_kartoissa(self):
        peli = tgapu.lista()
        mitat = tgapu.rom_kohta(peli.osoite("HBJ_Mitat"))
        for taso in RAOT:
            etuala = tg.Taso(tg.KARTAT / f"sidebomb_{taso}.txt").kartta.etuala
            alku, loppu = malli.REUNA // 16, maalin_reuna(taso) // 16
            self.assertEqual(int.from_bytes(peli._rom[mitat + 4 * taso - 4:mitat + 4 * taso - 2], "little"), loppu * 16)
            self.assertEqual([x for x in range(1, loppu + 4) if etuala[11][x][0] >> 12 != 8], list(range(alku, loppu)))


if __name__ == "__main__":
    unittest.main()
