"""Ceiling clip: kyykkyhyppy jäätyneen Ripperin päältä katon läpi (rako 35-36) ja X-Rayn pakottama nousu (rako 23-28)."""
import functools
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
import ceilingclip as cc        # mallitekija lisää kansion testit/mallit polkuun

VAPAA, LIIKKUVA, XRAY = (tg.huoneen_numero(f"ceilingclip_{t}") for t in (1, 2, 3))
SEISOI, TAHTASI, VOLTTI, LYHYT = "CROUCH FIRST", "DO NOT AIM IN THE CROUCH", "JUMP STRAIGHT UP", "HOLD JUMP LONGER"
LAPI, KAANNY, NOUSE = "THROUGH THE CEILING", "TURN AS YOU LET GO", "STAND UP WITH X-RAY FIRST"


@functools.cache
def tilanne(huone, valmistelu):
    n = Nauhoitin(tgapu.lista(), huone)
    valmistelu(n)
    return n, n.tallenna()


def kyykyssa(n):
    cc.ripperille(n, 246)


def laukaisupaikalla(n):
    n.kunnes(lambda: n.x >= 230, "oikea")
    n.aja(10)


def tilanteesta(huone, valmistelu):
    n, tila = tilanne(huone, valmistelu)
    n.lataa(tila)
    return n


def hyppy(n, *napit, ruutuja=25):
    """Palauttaa (pääsikö läpi, palaute). Jalat voivat jo pudota takaisin, joten läpi pääsy luetaan putkesta."""
    putki = n.lue("TG_Putki")
    n.aja(ruutuja, *napit)
    n.aja(30 if ruutuja < 25 else 0)
    return n.lue("TG_Putki") > putki, tgapu.palaute(n.peli)


class Kyykkyhyppy(unittest.TestCase):
    def test_kyykysta_lapi_ja_muut_asennot_eivat(self):
        for ennen, napit, odotus in (((), ("a",), (True, LAPI)), (("ylos",), ("a",), (False, SEISOI)), (("r",), ("a", "r"), (False, TAHTASI)),
                                     (("l",), ("a", "l"), (False, TAHTASI))):
            with self.subTest(ennen=ennen):
                n = tilanteesta(VAPAA, kyykyssa)
                n.aja(8, *ennen)
                if ennen == ("ylos",):
                    self.assertEqual(n.lue("SamusYRadius"), 16, "rakoon ei mahdu nousemaan")
                    odotus = True, LAPI
                self.assertEqual(hyppy(n, *napit), odotus)

    def test_suoraan_laskeutumisesta_hypatty_ei_kelpaa(self):
        n = tilanteesta(VAPAA, seisoo_paalla)
        self.assertEqual(n.lue("SamusYRadius"), 21)
        self.assertEqual(hyppy(n, "a"), (False, SEISOI))

    def test_hyppynappia_on_pidettava(self):
        tulokset = [hyppy(tilanteesta(VAPAA, kyykyssa), "a", ruutuja=r)[0] for r in range(1, 20)]
        self.assertEqual(tulokset, sorted(tulokset))
        self.assertFalse(tulokset[6])
        self.assertTrue(tulokset[13])
        self.assertEqual(hyppy(tilanteesta(VAPAA, kyykyssa), "a", ruutuja=3), (False, LYHYT))

    def test_ponnistus_onnistuu_monesta_paikasta(self):
        for napit, paikat, pito in ((("oikea",), (236, 240, 244, 248, 252), 8), (("oikea", "b"), (200, 204), 8), (("oikea", "b"), (216, 224, 232), 6)):
            for paikka in paikat:
                with self.subTest(napit=napit, paikka=paikka):
                    n = tilanteesta(VAPAA, lambda n: n.kunnes(lambda: n.x >= 190, "oikea"))
                    if "b" in napit:
                        n = tilanteesta(VAPAA, huoneen_alussa)
                    n.kunnes(lambda: n.x >= paikka, *napit)
                    n.aja(pito, "a", *napit)
                    for _ in range(50):
                        if n.lue("CC_Paalla"):
                            break
                        n.aja(1, *(("oikea",) if n.x < 276 else ()))
                    n.aja(14)
                    n.aja(4, "alas")
                    n.aja(8)
                    self.assertEqual(hyppy(n, "a"), (True, LAPI))

    def test_lattialta_ei_paase(self):
        n = tilanteesta(VAPAA, huoneen_alussa)
        n.kunnes(lambda: n.x >= 220, "oikea")
        n.aja(10)
        n.aja(4, "alas")
        n.aja(8)
        self.assertEqual(hyppy(n, "a"), (False, ""))


def huoneen_alussa(n):
    n.aja(5)


def seisoo_paalla(n):
    n.kunnes(lambda: n.x >= 246, "oikea")
    n.aja(8, "oikea", "a")
    n.kunnes(lambda: n.x >= 276, "oikea")
    n.kunnes(lambda: n.lue("CC_Paalla"))
    n.aja(14)


class Korkeus(unittest.TestCase):
    def jaadyta(self, rako):
        """Ripper jäätyy pelin omalla tavalla vasta, kun säde osuu, joten korkeus kirjoitetaan juuri ennen sitä."""
        n = tilanteesta(LIIKKUVA, laukaisupaikalla)
        n.aja(2, "x")
        for _ in range(30):
            n.peli.kirjoita("Enemy_YPosition", cc.KATTO + rako + 4)
            n.peli.kirjoita("Enemy_YSubPosition", 0x8000)
            n.aja(1)
            if n.lue("Enemy_freezeTimer"):
                break
        return n

    def test_vain_kaksi_pikselia_kelpaa(self):
        for rako in range(33, 40):
            with self.subTest(rako=rako):
                n = self.jaadyta(rako)
                osui = rako in (35, 36)
                self.assertEqual(tgapu.palaute(n.peli), "GOOD" if osui else "TOO HIGH" if rako < 35 else "TOO LOW")
                n.peli.kirjoita("Enemy_freezeTimer", 400)       # myös väärältä korkeudelta saa yrittää
                cc.ripperille(n, 278)
                self.assertEqual(n.lue("CC_Paalla"), 1)
                self.assertEqual(hyppy(n, "a")[0], osui)

    def test_vaaralla_korkeudella_jaa_sulaa_pian(self):
        for rako, sulaa in ((36, False), (38, True)):
            n = self.jaadyta(rako)
            n.aja(60)
            self.assertEqual(n.lue("Enemy_freezeTimer") == 0, sulaa)

    def test_ripper_kulkee_ikkunan_yli_ja_saa_osuman_kaikkialla(self):
        n = tilanteesta(LIIKKUVA, laukaisupaikalla)
        raot = []
        for _ in range(260):
            n.aja(1)
            raot.append(cc.rako(n))
        self.assertEqual((min(raot), max(raot)), (29, 44))
        self.assertEqual(sum(r in (35, 36) for r in raot[:240]), 32, "kaksi ohitusta, 16 ruutua kumpikin")


class PakotettuNousu(unittest.TestCase):
    def test_ikkuna_on_kuusi_pikselia(self):
        lapi = []
        for rako in range(20, 34):
            n = tilanteesta(XRAY, cc.pallolla_ripperille)
            for nimi, y in (("Enemy_YPosition", cc.KATTO + rako + 4), ("SamusYPosition", cc.KATTO + rako - 7), ("SamusPreviousYPosition", cc.KATTO + rako - 7)):
                n.peli.kirjoita(nimi, y)
            n.aja(4)
            cc.nouse_xraylla(n)
            n.aja(25, "a")
            if n.lue("TG_Putki"):
                lapi.append(rako)
        self.assertEqual(lapi, [23, 24, 25, 26, 27, 28])

    def test_ilman_kaannosta_ei_nouse(self):
        n = tilanteesta(XRAY, cc.pallolla_ripperille)
        n.aja(3, "ylos")
        n.aja(14)
        n.aja(12, "b")
        n.aja(16)
        self.assertEqual((n.lue("SamusYRadius"), tgapu.palaute(n.peli)), (16, KAANNY))
        self.assertEqual(hyppy(n, "a"), (False, NOUSE))

    def test_xray_on_valittava(self):
        n = tilanteesta(XRAY, cc.pallolla_ripperille)
        n.aja(3, "ylos")
        n.aja(14)
        n.kunnes(lambda: n.lue("SelectedHUDItem") == 0, "select")
        n.aja(4)
        n.aja(4, "b")
        self.assertEqual(tgapu.palaute(n.peli), "SELECT X-RAY")

    def test_jumiin_ei_jaa(self):
        """Katon sisältä pääsee pallona pois seisten, kyykystä ja epäonnistuneen hypyn jälkeen."""
        for nimi, teko in (("kyykky", lambda n: n.aja(3, "ylos")), ("seisten", cc.nouse_xraylla), ("hypyn jälkeen", lambda n: (n.aja(3, "ylos"), n.aja(14), n.aja(20, "a")))):
            with self.subTest(nimi):
                n = tilanteesta(XRAY, cc.pallolla_ripperille)
                teko(n)
                n.aja(20)
                for _ in range(3):
                    if n.lue("SamusYRadius") > 7:
                        n.aja(3, "alas")
                        n.aja(14)
                n.kunnes(lambda: n.x >= 420, "oikea")
                n.kunnes(lambda: n.x <= 60, "vasen", enintaan=500)
                n.aja(3, "ylos")
                n.aja(12)
                n.aja(3, "ylos")
                n.aja(12)
                self.assertEqual((n.lue("SamusYRadius"), n.y), (21, 187))


class Paluu(unittest.TestCase):
    def test_viiva_palauttaa_ripperin(self):
        n = tilanteesta(LIIKKUVA, laukaisupaikalla)
        n.peli.kirjoita("Enemy_freezeTimer", 400)
        n.peli.kirjoita("Enemy_AI", 4)
        n.kunnes(lambda: n.x < 56, "vasen")
        n.kunnes(lambda: n.x > 80, "oikea")
        self.assertEqual(n.lue("Enemy_freezeTimer"), 0)
        ennen = cc.rako(n)
        n.aja(20)
        self.assertNotEqual(cc.rako(n), ennen)


if __name__ == "__main__":
    unittest.main()
