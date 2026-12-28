"""Chain temporary bluen tunnistus: speedball avataan sinisenä, ja pylväs aukeaa vain, kun ketju kestää jokaisen lohkorivin läpi."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
from chainblue import TAHTAYS, kerros
from speedball import sininen as taysi_vauhti, speedball
from tempblue import sininen

HUONE = tg.huoneen_numero("chainblue_1")
RAKO = {1: 700, 2: 912, 3: 912, 4: 848}                 # tästä alkaen pallon voi avata
LATTIAT = {1: (23, 19), 2: (22, 18), 3: (22, 18, 14), 4: (22, 22, 17, 13)}      # jokaisen hypyn laskeutumisrivi mallissa
HYPYT = {1: ({}, {}), 2: ({}, {}), 3: ({"ylos": 8}, {}, {}), 4: ({"ylos": 8}, {"eteen": 28}, {"ylos": 6}, {})}
AVAUS = {1: 780, 2: 1090, 3: 1030, 4: 930}
PORTTI = "STAY BLUE THROUGH EVERY ROW"
TAVAT = {}, {"ylos": 8}, {"ylos": 0, "eteen": 8}, {"eteen": 14}


@functools.cache
def pallona(taso=1, raja=None):
    """Sininen pallo raon jälkeen. raja = Samuksen kohta, josta speedballin hyppy alkaa."""
    n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
    taysi_vauhti(n)
    if raja:
        n.kunnes(lambda: n.x >= raja, "oikea", "b")
    speedball(n)
    n.kunnes(lambda: n.x >= RAKO[taso], "oikea", "b")
    return n, n.tallenna()


def avaa(n, tahtays=0, irti=3, ruutuja=24):
    for ruutu in range(ruutuja):
        n.aja(1, *(("ylos",) if ruutu < 4 else ()), *((TAHTAYS,) if ruutu >= tahtays else ()), *(("oikea",) if ruutu < irti else ()))


@functools.cache
def avattu(taso):
    n, tila = pallona(taso)
    n.lataa(tila)
    n.kunnes(lambda: n.x >= AVAUS[taso], "oikea", "b")
    avaa(n)
    return n, n.tallenna()


class Avaus(unittest.TestCase):
    def test_tahtaysnappi_ehtii_seitseman_ruudun_sisalla(self):
        n, tila = pallona()
        for viive in range(11):
            with self.subTest(viive=viive):
                n.lataa(tila)
                avaa(n, tahtays=viive)
                self.assertEqual(sininen(n), viive <= 7)
                self.assertEqual(tgapu.palaute(n.peli), "" if viive <= 7 else "HOLD AIM AS YOU UNMORPH")

    def test_eteen_irti_seitseman_ruudun_sisalla(self):
        n, tila = pallona()
        for irti in range(11):
            with self.subTest(irti=irti):
                n.lataa(tila)
                avaa(n, irti=irti)
                self.assertEqual(sininen(n), irti <= 7)
                self.assertEqual(tgapu.palaute(n.peli), "" if irti <= 7 else "LET GO OF FORWARD SOONER")

    def test_hyppy_on_sininen_heti(self):
        n, tila = pallona()
        n.lataa(tila)
        avaa(n, ruutuja=12)
        n.aja(10, "a", TAHTAYS)
        self.assertEqual((sininen(n), n.liike, n.lue("SpecialPaletteTimer"), n.lue("TG_Putki")), (True, 2, 0, 1))

    def test_avaus_lattialla_ei_ole_ketjun_hyppy(self):
        n, _ = avattu(2)
        n.lataa(avattu(2)[1])
        self.assertEqual((n.lue("TB_Linkit"), n.lue("TG_Putki")), (0, 0))

    def test_juoksusta_kyykistynyt_saa_neuvon_pallosta(self):
        for taso in range(1, 5):
            with self.subTest(taso=taso):
                n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
                taysi_vauhti(n)
                n.aja(30, "alas")
                self.assertEqual((sininen(n), tgapu.palaute(n.peli)), (False, "ROLL A SPEEDBALL INSTEAD"))

    def test_seinaan_rullannut_pallo(self):
        n, tila = pallona(3)
        n.lataa(tila)
        n.aja(60, "oikea", "b")
        self.assertEqual((sininen(n), tgapu.palaute(n.peli)), (False, "UNMORPH BEFORE THE WALL"))


class AvauksenPaikka(unittest.TestCase):
    """Pallo avataan joka ruudulla raosta alkaen, kun speedball alkoi eri kohdista. Onnistuu, jos hyppy vie sinisenä seuraavaan
    kerrokseen. Vaalea lattia kertoo saman paikan."""

    def ikkuna(self, taso, raja):
        n, tila = pallona(taso, raja)
        n.lataa(tila)
        hyvat = []
        while n.x < AVAUS[taso] - 60:
            n.aja(1, "oikea", "b")
        tila = n.tallenna()
        for ruutu in range(20):
            n.lataa(tila)
            n.aja(ruutu, "oikea", "b")
            kohta = n.x
            avaa(n, ruutuja=12)
            kyykky = n.tallenna()
            for tapa in TAVAT:
                n.lataa(kyykky)
                try:
                    kerros(n, 22, **tapa)
                except TimeoutError:
                    continue
                if sininen(n) and n.liike == 5 and n.y < 352:
                    hyvat.append((ruutu, kohta))
                    break
        ruudut = [ruutu for ruutu, _ in hyvat]
        self.assertGreaterEqual(len(hyvat), 7)
        self.assertEqual(ruudut, list(range(ruudut[0], ruudut[-1] + 1)))
        lattia = (tg.KARTAT / f"chainblue_{taso}.txt").read_text().split("[kartta]\n")[1].split("\n")[27]
        self.assertGreaterEqual(16 * lattia.index("="), hyvat[0][1] - 9)            # pallo kulkee 9 pikseliä ruudussa
        self.assertLessEqual(16 * lattia.rindex("=") + 16, hyvat[-1][1] + 9)

    def test_taso_2_varhain(self):
        self.ikkuna(2, 560)

    def test_taso_2_myohaan(self):
        self.ikkuna(2, 640)

    def test_taso_3_varhain(self):
        self.ikkuna(3, 560)

    def test_taso_3_myohaan(self):
        self.ikkuna(3, 640)

    def test_taso_4_varhain(self):
        self.ikkuna(4, 540)

    def test_taso_4_myohaan(self):
        self.ikkuna(4, 590)


class Pylvas(unittest.TestCase):
    def test_aukeaa_vasta_ylimman_kerroksen_hypysta(self):
        for taso in (2, 3, 4):
            n, tila = avattu(taso)
            n.lataa(tila)
            for lattia, tapa in zip(LATTIAT[taso], HYPYT[taso]):
                with self.subTest(taso=taso, lattia=lattia):
                    viimeinen = lattia == LATTIAT[taso][-1]
                    self.assertEqual(n.lue("TGP_Auki"), 0)
                    kerros(n, lattia, **tapa)
                    self.assertEqual((sininen(n), n.lue("TGP_Auki")), (True, int(viimeinen)))

    def test_katkennut_ketju_ei_kelpaa(self):
        """Sininen loppuu ensimmäisessä kerroksessa: seuraava lohkorivi pysyy ehjänä, eikä sen läpi pääse."""
        for taso in (2, 3):
            n, tila = avattu(taso)
            with self.subTest(taso):
                n.lataa(tila)
                kerros(n, 22, **HYPYT[taso][0])
                n.aja(20)
                self.assertFalse(sininen(n))
                self.kiipea(n, 16 * 18 - 21)

    def kiipea(self, n, ylin):
        """Hyppii oikealle ja vasemmalle, myös seinähyppyjen rytmissä. Samus ei saa päästä korkeudelle ylin eikä maaliin."""
        for ruutu in range(500):
            suunta = "oikea" if ruutu // 90 % 2 == 0 else "vasen"
            n.aja(1, suunta, *(("a",) if ruutu % 30 < 22 else ()))
            self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))
            self.assertFalse(n.lue("SamusYDirection") == 0 and n.y <= ylin, (n.x, n.y))

    def test_tavallisena_pallona_ei_nouse_ensimmaisesta_rivista(self):
        for taso in (2, 3, 4):
            n, tila = avattu(taso)
            with self.subTest(taso):
                n.lataa(tila)
                n.aja(20)
                self.kiipea(n, 16 * 22 - 21)

    def test_juoksu_ja_hyppy_pysahtyvat_rakoon(self):
        for taso in (2, 3, 4):
            n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
            with self.subTest(taso):
                for ruutu in range(400):
                    n.aja(1, "oikea", "b", *(("a",) if ruutu > 90 and ruutu % 60 < 30 else ()))
                    self.assertLess(n.x, 16 * (53 if taso < 4 else 49))
                self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_pylvaan_eteen_ilman_ketjua(self):
        """Samus siirretään ylimpään kerrokseen: pylväs on kiinni, ja syy kerrotaan."""
        for taso, x in {2: 1310, 3: 1340, 4: 1330}.items():
            n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
            with self.subTest(taso):
                n.aja(40, "oikea")
                lattia = LATTIAT[taso][-1]
                for nimi, arvo in (("X", x), ("Y", 16 * lattia - 22)):
                    n.peli.kirjoita(f"Samus{nimi}Position", arvo)
                    n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
                n.aja(12)
                self.assertEqual((n.y, tgapu.palaute(n.peli)), (16 * lattia - 21, PORTTI))
                n.aja(90, "oikea")
                self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))

    def test_raon_lapi_kannettu_shinespark_ei_avaa(self):
        """Ladattu Samus rullaa raon läpi ja laukaisee sparkin eri kohdista ylös ja viistoon."""
        for taso in (2, 3, 4):
            n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
            raon_reuna = 16 * (53 if taso < 4 else 49)
            taysi_vauhti(n)
            n.kunnes(lambda: n.x >= raon_reuna - 190, "oikea", "b")
            n.aja(1, "alas")
            n.aja(8)
            n.aja(4, "ylos")
            n.kunnes(lambda: n.x >= raon_reuna - 12 or n.liike == 0x15, "oikea", "b")
            for napit in ((6,), (3, "alas"), (8,), (3, "alas"), (10,)):
                n.aja(*napit)
            n.kunnes(lambda: n.x >= raon_reuna + 80, "oikea", enintaan=120)
            tila, laukaisuja, ylin = n.tallenna(), 0, n.y
            for matka in range(0, 160, 16):
                for napit in ((), (TAHTAYS,)):
                    n.lataa(tila)
                    x = n.x + matka
                    n.kunnes(lambda: n.x >= x or not n.lue("SpecialPaletteTimer"), "oikea")
                    n.aja(4, "ylos")
                    n.aja(8)
                    if not n.lue("SpecialPaletteTimer"):
                        continue
                    n.aja(6, "a", *napit)
                    laukaisuja += n.liike == 0x1B
                    with self.subTest(taso=taso, matka=matka, napit=napit):
                        for ruutu in range(260):
                            try:
                                n.aja(1, *((*napit, "a") if ruutu < 40 else ("oikea", *(("a",) if ruutu % 50 < 25 else ()))))
                            except TimeoutError:                        # piikit tappoivat, ja huone alkoi alusta
                                self.assertFalse(n.maalissa)
                                break
                            ylin = min(ylin, n.y)
                            self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))
            self.assertGreater(laukaisuja, 6)
            self.assertLess(ylin, 16 * 22)                              # spark rikkoi ainakin ensimmäisen rivin


class Paluu(unittest.TestCase):
    def test_tason_1_ovelle_paasee_kavellen_ja_takaisin(self):
        peli = tgapu.harjoitus(HUONE)
        for suunta, ehto in (("oikea", lambda x: x > 1200), ("vasen", lambda x: x < 100)):
            for _ in range(700):
                peli.aja(1, suunta)
                if ehto(peli.lue("SamusXPosition")):
                    break
            else:
                self.fail(peli.tilanne())


if __name__ == "__main__":
    unittest.main()
