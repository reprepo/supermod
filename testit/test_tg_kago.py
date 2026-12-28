"""Kago: keskeytymätön liike osuman hetkellä estää tönäisyn. Käännöksen ikkuna on kaksi ruutua, pallon ilmassa vähän leveämpi."""
import functools
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
import kago                     # mallitekija lisää kansion testit/mallit polkuun

VAPAA, YKSI, KAKSI = (tg.huoneen_numero(f"kago_{t}") for t in (1, 2, 3))
JUOSTEN, KAVELLEN = ("oikea", "b"), ("oikea",)
EI_MITAAN, KYYKKY, PYLVAS = "TURN BACK AS YOU TOUCH IT", "CROUCHING IS TOO SHORT", "KAGO EVERY HIVE TO OPEN THIS"
VAHAN_AIKAISIN, VAHAN_MYOHASSA = "A BIT EARLY  BUT IT COUNTS", "A BIT LATE  BUT IT COUNTS"      # pilkku luetaan välilyöntinä


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


@functools.cache
def korokkeella():
    """Taso 3 ensimmäisen pesän jälkeen, korokkeen reunalla."""
    n = Nauhoitin(tgapu.lista(), KAKSI)
    kago.kaannos(n)
    kago.korokkeelle(n)
    return n, n.tallenna()


def tehdyt(n):
    return [n.lue(n.peli.osoite("KG_Tehty") + 2 * k) for k in range(2)]


class Ikkuna(unittest.TestCase):
    def koe(self, tilanne, mista, napit, ruutuja, liike):
        """Liike alkaa niin monta ruutua ennen osumaa. Palauttaa (tönäisikö, tehdyt pesät, neuvo)."""
        n, tila = tilanne
        n.lataa(tila)
        if mista:
            n.kunnes(lambda: n.x >= mista, *napit)
        kago.ennen_osumaa(n, ruutuja, *napit)
        tonaisi = False
        for k in range(32):
            n.aja(1, *liike(k))
            tonaisi |= n.lue("KnockbackDirection") != 0
        return tonaisi, tehdyt(n), tgapu.palaute(n.peli)

    def kaanny(self, k):
        return ("vasen",) if k < 6 else ()

    def test_kaannoksen_ikkuna_on_kaksi_ruutua_lahdosta_riippumatta(self):
        for napit, paikat in ((JUOSTEN, (150, 205, 211, 300)), (KAVELLEN, (320, 324, 329))):
            for mista in paikat:
                for ruutuja in range(0, 5):
                    with self.subTest(napit=napit, mista=mista, ruutuja=ruutuja):
                        osui = ruutuja in (2, 3)
                        tonaisi, tehty, neuvo = self.koe(viivalla(VAPAA), mista, napit, ruutuja, self.kaanny)
                        self.assertEqual((tonaisi, tehty, neuvo), (not osui, [int(osui), 0], "GOOD" if osui else "EARLY" if ruutuja > 3 else "LATE"))

    def test_pallon_ikkuna_pudotessa_on_vahintaan_kolme_ruutua(self):
        def pallo(k):
            return ("alas",) if k in (0, 3) else ()
        hyvat = [r for r in range(1, 8) if self.koe(korokkeella(), None, KAVELLEN, r, pallo)[1] == [1, 1]]
        self.assertGreaterEqual(len(hyvat), 3)
        self.assertEqual(hyvat, list(range(hyvat[0], hyvat[-1] + 1)))

    def test_pudotessa_voi_myos_kaantya(self):
        self.assertEqual([self.koe(korokkeella(), None, KAVELLEN, r, self.kaanny)[1] for r in (1, 2, 3, 4)], [[1, 0], [1, 1], [1, 1], [1, 0]])

    def test_kyykky_loppuu_kesken(self):
        for ruutuja in (2, 3):
            tonaisi, tehty, neuvo = self.koe(viivalla(VAPAA), 300, JUOSTEN, ruutuja, lambda k: ("alas",))
            self.assertEqual((tonaisi, tehty, neuvo), (True, [0, 0], KYYKKY), ruutuja)

    def test_helpolla_tasolla_kolme_ruutua_ohi_riittaa(self):
        for ruutuja, odotus in {5: VAHAN_AIKAISIN, 4: VAHAN_AIKAISIN, 3: "GOOD", 2: "GOOD", 1: VAHAN_MYOHASSA, -1: VAHAN_MYOHASSA}.items():
            with self.subTest(ruutuja=ruutuja):
                _, tehty, neuvo = self.koe(viivalla(YKSI), 280, JUOSTEN, ruutuja, self.kaanny)
                self.assertEqual((tehty[0], neuvo), (1, odotus))
        self.assertEqual(self.koe(viivalla(YKSI), 280, JUOSTEN, -3, self.kaanny)[1:], ([0, 0], "LATE"))


class Pylvas(unittest.TestCase):
    def viivalta(self, huone):
        n, tila = viivalla(huone)
        n.lataa(tila)
        return n

    def test_osuma_ja_kulku_kestosuojan_aikana_ei_kelpaa(self):
        n = self.viivalta(YKSI)
        n.kunnes(lambda: n.x >= 652, *JUOSTEN)
        n.aja(5)
        self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, PYLVAS))

    def test_ilman_liiketta_neuvotaan_kaantymaan(self):
        n = self.viivalta(YKSI)
        kago.ennen_osumaa(n, 0, *JUOSTEN)
        n.aja(20)
        self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, EI_MITAAN))

    def test_kago_vie_lapi_ja_avaa_pylvaan(self):
        n = self.viivalta(YKSI)
        kago.kaannos(n)
        n.kunnes(lambda: n.maalissa, *JUOSTEN, enintaan=300)
        self.assertEqual(n.lue("Energy"), 99)

    def test_kahdella_pesalla_yksi_ei_riita(self):
        n = self.viivalta(KAKSI)
        kago.kaannos(n)
        n.aja(3)
        self.assertEqual((tehdyt(n), n.lue("TGP_Auki")), ([1, 0], 0))
        n, tila = korokkeella()                                 # toiseen osutaan ilman kagoa ja kuljetaan ohi
        n.lataa(tila)
        n.kunnes(lambda: n.x >= 74 * 16 - 22, *JUOSTEN, enintaan=400)
        n.aja(5)
        self.assertEqual((tehdyt(n), n.lue("TGP_Auki"), n.maalissa), ([1, 0], 0, False))

    def test_pesa_ei_kuole_laukauksista(self):
        n = self.viivalta(VAPAA)
        n.kunnes(lambda: n.x >= 320, "oikea")
        for _ in range(14):
            n.aja(3, "x")
            n.aja(12)
        self.assertEqual((n.lue("Enemy_health"), n.lue("Enemy_ID") != 0), (1600, True))

    def test_hyppien_kyykkien_ja_ampuen_ei_paase(self):
        for huone, pylvas in ((YKSI, 42 * 16), (KAKSI, 74 * 16)):
            for nimi, napit in (("hyppy", lambda k: (*JUOSTEN, *(("a",) if k % 40 < 24 else ()))),
                                ("hakkaus", lambda k: (*JUOSTEN, *(("x",) if k % 6 < 2 else ()))),
                                ("kyykky", lambda k: ("alas",) if k % 40 > 34 else JUOSTEN)):
                with self.subTest(huone=huone, tapa=nimi):
                    n = self.viivalta(huone)
                    for k in range(700):
                        n.aja(1, *napit(k))
                        if n.x > pylvas - 24:
                            break
                    self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))


if __name__ == "__main__":
    unittest.main()
