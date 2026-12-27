"""Double bomb jumpin tunnistus: hyvän pommin jälkeen kaksi nousua nostaa pelissä noin kaksi laattaa tai enemmän. Pylväs ei aukea
hitaalla tahdilla."""
import functools
import unittest

import paluureitti
import tgapu
import tg
from mallitekija import Nauhoitin
from doublebomb import TOINEN, nousee, palloksi, pommita

HUONE = tg.huoneen_numero("doublebomb_1")
ENSIMMAINEN, LEVEYS = 30, 14
PARI = 31                       # pikseliä kahdella nousulla ilmassa: viive 43 nostaa 31,8 ja 44 enää 30,2
TARVE = {2: 1, 3: 5, 4: 9, 5: 5}
HYLLYT = {2: (9, 23), 3: (9, 17), 4: (10, 21), 5: (14, 26)}     # pylvään edessä olevan hyllyn ensimmäinen sarake ja lattia


def etumerkki(arvo):
    return arvo - 0x10000 * (arvo > 0x7FFF)


@functools.cache
def pallona(taso=1, x=120):
    n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
    n.kunnes(lambda: n.x >= x, "oikea")
    palloksi(n)
    return n, n.tallenna()


def rytmi(viive, ruutuja, toinen=TOINEN, vali=None):
    """viive(k) = ruutuja nousun k alusta seuraavaan pommiin. vali: pommit vakiovälein ilman nousujen seuraamista.

    Palauttaa nousut (ruutu, y pikselin osineen) ja palkit (nousujen määrä, tulos, kohta, putki)."""
    n, tila = pallona()
    n.lataa(tila)
    n.peli.kirjoita("TG_PalkkiAika", 0)
    n.peli.kirjoita("TG_PalkkiTulos", 9)
    pommit = {0, toinen} if vali is None else set(range(0, ruutuja, vali))
    nousut, palkit, ennen, aika = [], [], False, 0
    for ruutu in range(ruutuja):
        n.aja(1, *(("x",) if ruutu in pommit else ()))
        nyt = nousee(n)
        if nyt and not ennen:
            nousut.append((ruutu, n.y + n.lue("SamusYSubPosition") / 0x10000))
            if vali is None:
                pommit.add(ruutu + viive(len(nousut)))
        uusi = n.lue("TG_PalkkiAika")
        if uusi > aika:
            palkit.append((len(nousut), n.lue("TG_PalkkiTulos"), etumerkki(n.lue("TG_PalkkiArvo")), n.lue("TG_Putki")))
        ennen, aika = nyt, uusi
    return nousut, palkit


class Rytmi(unittest.TestCase):
    def test_ikkuna_on_sama_kuin_pelissa(self):
        """Tasaisella viiveellä jokainen nousu on hyvä täsmälleen silloin, kun kaksi nousua nostaa ilmassa vähintään PARI pikseliä.

        Ensimmäinen pari alkaa maasta ja nostaa 2,5 pikseliä enemmän. Palkki arvioi senkin samalla viiveellä kuin muut."""
        hyvat = []
        for viive in range(ENSIMMAINEN, 54):
            with self.subTest(viive=viive):
                nousut, palkit = rytmi(lambda _: viive, 360)
                self.assertGreaterEqual(len(nousut), 5)
                self.assertEqual([p[0] for p in palkit], list(range(3, len(nousut) + 1)))
                noussut = [nousut[k][1] - nousut[k + 2][1] >= PARI for k in range(1, len(nousut) - 2)]
                self.assertEqual([p[1] for p in palkit], [1 if hyva else 2 for hyva in noussut[:1] + noussut])
                self.assertEqual({p[2] for p in palkit}, {viive - ENSIMMAINEN})
                self.assertEqual(palkit[-1][3], len(palkit) if noussut[-1] else 0)
                hyvat += [viive] * all(noussut)
        self.assertEqual(hyvat, list(range(ENSIMMAINEN, ENSIMMAINEN + LEVEYS)))

    def test_nousun_aikana_laskettu_on_liian_aikainen(self):
        for viive in (20, 25, 29):
            with self.subTest(viive=viive):
                nousut, palkit = rytmi(lambda _: viive, 140)
                self.assertEqual(palkit[0], (2, 0, viive - ENSIMMAINEN, 0))     # ei nostanut: nousuja on yhä kaksi

    def test_maahan_pudonneen_pommi_on_myohassa(self):
        _, palkit = rytmi(lambda _: 58, 180)
        self.assertEqual({p[1] for p in palkit}, {2})

    def test_yksi_pommi_kerrallaan_nousee_mutta_ei_ole_double(self):
        nousut, palkit = rytmi(None, 420, vali=52)
        self.assertGreater(nousut[0][1] - nousut[-1][1], 30)
        self.assertNotIn(1, [p[1] for p in palkit])
        self.assertEqual(pallona()[0].lue("TG_Putki"), 0)

    def test_neuvot(self):
        n, _ = pallona()
        rytmi(lambda _: 200, 110, toinen=40)
        self.assertEqual(tgapu.palaute(n.peli), "NEXT BOMB AS THE FIRST BLOWS")
        # Viiveet kelpaisivat yksinään, mutta 31 on liian pian 43:n jälkeen.
        nousut, _ = rytmi(lambda k: 43 if k % 2 else 31, 240)
        self.assertEqual((len(nousut), tgapu.palaute(n.peli)), (3, "KEEP A STEADY PACE"))

    def test_maahan_pudonnut_aloittaa_putken_alusta(self):
        n, _ = pallona()
        _, palkit = rytmi(lambda k: 34 if k < 4 else 200, 400)
        self.assertGreaterEqual(max(p[3] for p in palkit), 3)
        self.assertEqual(n.lue("TG_Putki"), 0)


class Pylvas(unittest.TestCase):
    def test_aukeaa_vasta_kun_nopeita_nousuja_on_tarpeeksi(self):
        paikat = {2: 104, 3: 104, 4: 114, 5: 178}
        for taso, tarve in TARVE.items():
            with self.subTest(taso):
                n, tila = pallona(taso, paikat[taso])
                n.lataa(tila)
                suurin = 0

                def auki():
                    nonlocal suurin
                    if n.lue("TGP_Auki"):
                        return True
                    suurin = max(suurin, n.lue("TG_Putki"))
                    return False
                pommita(n, auki)
                self.assertEqual((suurin, n.lue("TG_Putki")), (tarve - 1, tarve))
                n.kunnes(lambda: n.lue("SamusYDirection") == 0 and not nousee(n), enintaan=400)     # putoaa pohjalle
                n.aja(5)
                self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_hitaalla_tahdilla_ei_paase_maaliin(self):
        n, tila = pallona(2, 104)
        n.lataa(tila)
        pommita(n, lambda: n.y <= 16 * HYLLYT[2][1] - 24 and not nousee(n), viive=47, ruutuja=1500)
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")
        n.aja(4, "oikea")
        self.assertEqual(tgapu.palaute(n.peli), "LIFT FASTER TO OPEN THE GATE")
        n.aja(120, "oikea")
        self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_muuten_hyllylle_paassyt_ei_paase_lapi_ja_saa_neuvon(self):
        for taso, (sarake, lattia) in HYLLYT.items():
            with self.subTest(taso):
                n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
                n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
                n.aja(5)
                for nimi, arvo in (("X", 16 * sarake + 8), ("Y", 16 * lattia - tg.LATTIASTA)):
                    n.peli.kirjoita(f"Samus{nimi}Position", arvo)
                    n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
                n.aja(4)
                self.assertEqual(tgapu.palaute(n.peli), "LIFT FASTER TO OPEN THE GATE")
                n.aja(90, "oikea", "a")
                n.aja(60, "oikea")
                self.assertLess(n.x, 16 * (sarake + 2))
                self.assertFalse(n.maalissa)

    def test_maaliovelta_paasee_alkuun_pitamalla_vain_vasenta_pohjassa(self):
        """Samus astuu reunalta kuiluun ja putoaa vasenta seinää pitkin. Piikit ovat silloin poissa."""
        for taso in (4, 5):
            with self.subTest(taso):
                peli = tgapu.harjoitus(HUONE + taso - 1)
                paluureitti.maaliovelle(peli, HUONE + taso - 1)
                peli.aja(500, "vasen")
                self.assertTrue(paluureitti.Matka(peli, f"doublebomb_{taso}").perilla(), peli.tilanne())
                self.assertEqual(peli.lue("Energy"), 50)


if __name__ == "__main__":
    unittest.main()
