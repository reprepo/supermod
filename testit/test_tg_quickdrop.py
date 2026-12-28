"""Quick drop: käännöksen ikkuna, neuvot ja kaksi lohkoa samassa pudotuksessa."""
import functools
import unittest

import tgapu
from kierros import siirra
from mallitekija import Nauhoitin
import quickdrop                # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, YKSI, KAKSI = (tg.TEKNIIKAT.index("quickdrop") * tg.TASOJA + k for k in range(3))


@functools.cache
def kuilussa(huone, *napit):
    n = Nauhoitin(tgapu.lista(), huone)
    if napit:                                                       # voltti kuilun yli seinään
        n.kunnes(lambda: n.x >= 190, "oikea")
        n.aja(8, "oikea", *napit)
        n.kunnes(lambda: n.y > 200, "oikea", enintaan=200)
    else:
        quickdrop.kuiluun(n)
    return n, n.tallenna()


class QuickDrop(unittest.TestCase):
    def alku(self, huone, *napit):
        self.n, tila = kuilussa(huone, *napit)
        self.n.lataa(tila)
        return self.n

    def tulos(self):
        return self.n.lue("TGP_Auki"), self.n.lue("TG_Putki"), tgapu.palaute(self.n.peli)

    def test_ikkuna_on_kolme_ruutua(self):
        for ennen, tulos in ((6, (0, 0, "EARLY")), (4, (0, 0, "EARLY")), (3, (1, 1, "GOOD")), (2, (1, 1, "GOOD")),
                             (1, (1, 1, "GOOD")), (0, (0, 0, "LATE"))):
            with self.subTest(ennen=ennen):
                n = self.alku(YKSI)
                quickdrop.lohkoon(n, ennen)
                n.aja(3, "vasen")
                n.aja(25)
                self.assertEqual(self.tulos(), tulos)

    def test_kaantymatta_putoaa_vasta_lohkon_murettua(self):
        n = self.alku(YKSI)
        n.aja(80)
        self.assertEqual(self.tulos(), (0, 0, "TURN BEFORE YOU LAND"))

    def test_ilman_kaannosta_pylvas_ei_aukea(self):
        """Lohkolta pääsee alas myös seinää vasten, kyykyssä, pallona ja hyppäämällä."""
        for huone in (YKSI, KAKSI):
            for nimi, napit in (("eteen", lambda f: ("oikea",)), ("taakse", lambda f: ("vasen",)),
                                ("eteen ja hyppy", lambda f: ("oikea", "a")), ("alas", lambda f: ("alas",) * (f % 8 < 3)),
                                ("hyppy", lambda f: ("a",) * (f % 8 < 3)), ("ylös", lambda f: ("oikea", "ylos"))):
                with self.subTest(huone=huone, napit=nimi):
                    n = self.alku(huone)
                    for f in range(120):
                        n.aja(1, *napit(f))
                    self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki")), (0, 0))

    def test_eteen_pohjassa_lahdosta_asti(self):
        n = self.n = Nauhoitin(tgapu.lista(), YKSI)
        n.kunnes(lambda: n.y > 17 * 16, "oikea", enintaan=400)
        self.assertEqual(self.tulos(), (0, 0, "TURN BEFORE YOU LAND"))

    def test_kaannos_kelpaa_myos_pystyhypysta(self):
        n = Nauhoitin(tgapu.lista(), YKSI)
        n.kunnes(lambda: n.x >= 205, "oikea")
        n.aja(20)
        n.aja(6, "a")
        n.kunnes(lambda: n.y > 200, "oikea", enintaan=100)
        quickdrop.kaanny(n)
        n.aja(25)
        self.n = n
        self.assertEqual(self.tulos(), (1, 1, "GOOD"))

    def test_voltista_neuvotaan_kavelemaan(self):
        n = self.alku(YKSI, "a")
        n.aja(80)
        self.assertEqual(self.tulos(), (0, 0, "WALK IN WITHOUT JUMPING"))

    def test_molemmat_lohkot_samassa_pudotuksessa(self):
        n = self.alku(KAKSI)
        quickdrop.kaanny(n)
        n.aja(12)
        self.assertEqual(self.tulos(), (0, 1, "GOOD"))
        ensimmainen = n.tallenna()
        quickdrop.kaanny(n, "oikea")
        n.aja(12)
        self.assertEqual(self.tulos(), (1, 2, "GOOD"))
        n.lataa(ensimmainen)
        n.aja(80)
        self.assertEqual(self.tulos(), (0, 0, "TURN BEFORE YOU LAND"))

    def test_pelkka_toinen_lohko_ei_riita(self):
        n = self.alku(KAKSI)
        n.kunnes(lambda: n.y > 17 * 16, enintaan=120)
        quickdrop.kaanny(n)
        n.aja(12)
        self.assertEqual(self.tulos(), (0, 1, "GOOD"))

    def test_lohkot_eri_pudotuksissa_eivat_riita(self):
        """Ensin vain toinen lohko, sitten portaita ylös ja vain ensimmäinen."""
        n = self.alku(KAKSI)
        n.kunnes(lambda: n.y > 17 * 16, enintaan=120)
        quickdrop.kaanny(n)
        quickdrop.pohjalle(n, 36)
        siirra(n.peli, 190, 12 * 16 - 21, askel=8)
        n.aja(20)
        quickdrop.kuiluun(n)
        quickdrop.kaanny(n)
        n.aja(12)
        self.assertEqual(self.tulos(), (0, 2, "GOOD"))


if __name__ == "__main__":
    unittest.main()
