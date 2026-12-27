"""Short chargen tunnistus ja radat: hyvä painallus on se, joka nostaa pelin vauhtiporrasta, eikä rata riitä nappi pohjassa."""
import functools
import importlib.util
import unittest
from pathlib import Path

import tgapu
from mallitekija import Nauhoitin

HUONE = 20                      # vapaa taso
LEVEYS, MYOHAAN = 12, 8
KIERROS = 26                    # ruutu, jolla ensimmäinen juoksuanimaatio alkaa alusta, kun Samus lähtee paikaltaan
LOHKOT = {2: 28, 3: 23, 4: 19, 5: 21}                   # speed blockien ensimmäinen sarake

_maaritys = importlib.util.spec_from_file_location("malli_shortcharge", Path(__file__).parent / "mallit/shortcharge.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


@functools.cache
def seisoo():
    n = Nauhoitin(tgapu.lista(), HUONE)
    n.aja(10)
    return n, n.tallenna()


class Ajoitus(unittest.TestCase):
    def napauta(self, painallus, kesto, ruutuja=KIERROS + MYOHAAN + 4):
        """Palauttaa (porras, tulos, arvo, putki, näkyykö palaute). painallus = ruutu, jolla nappi menee pohjaan."""
        n, tila = seisoo()
        n.lataa(tila)
        n.peli.kirjoita("TG_Putki", 5)
        n.peli.kirjoita("TG_PalkkiAika", 0)
        for ruutu in range(1, ruutuja + 1):
            n.aja(1, "oikea", *(("b",) if painallus <= ruutu < painallus + kesto else ()))
        arvo = n.lue("TG_PalkkiArvo")
        return malli.porras(n), n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_Putki"), n.lue("TG_PalkkiAika") > 0

    def pito(self, painallus):
        """Montako ruutua nappi on pohjassa, kun peli nostaa portaan. Varhainen painallus siirtää kierroksen loppua hieman."""
        n, tila = seisoo()
        n.lataa(tila)
        n.aja(painallus - 1, "oikea")
        return n.kunnes(lambda: malli.porras(n) == 1, "oikea", "b", enintaan=40)

    def test_hyva_on_se_joka_nostaa_portaan_ikkunassa_painettuna(self):
        pidot = set()
        for painallus in range(8, KIERROS + 1):
            with self.subTest(painallus=painallus):
                pito = self.pito(painallus)
                pidot.add(pito)
                hyva = pito <= LEVEYS
                porras, tulos, arvo, putki, _ = self.napauta(painallus, pito, painallus + pito)
                self.assertEqual((porras, tulos, arvo, putki), (1, int(hyva), LEVEYS - pito, 6 if hyva else 0))
        self.assertLessEqual({1, LEVEYS - 1, LEVEYS + 1}, pidot)

    def test_liian_lyhyesta_painalluksesta_kerrotaan(self):
        for painallus in (12, 18, KIERROS - 1):
            with self.subTest(painallus=painallus):
                pito = self.pito(painallus)
                porras, _, _, putki, palaute = self.napauta(painallus, pito - 1, painallus + pito + 3)
                self.assertEqual((porras, putki, palaute), (0, 0, True))

    def test_myohassa_painettu(self):
        for jalkeen in range(1, MYOHAAN + 1):
            with self.subTest(jalkeen=jalkeen):
                self.assertEqual(self.napauta(KIERROS + jalkeen, 1), (0, 2, LEVEYS - 1 + jalkeen, 0, True))
        self.assertFalse(self.napauta(KIERROS + MYOHAAN + 1, 1)[4])

    def test_pelkka_juoksu_ei_ole_yritys(self):
        self.assertEqual(self.napauta(999, 1)[3:], (5, False))

    def test_tayden_vauhdin_jalkeen_juoksua_ei_arvioida(self):
        n, tila = seisoo()
        n.lataa(tila)
        malli.lataa(n, 4)
        n.aja(3, "oikea", "b", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea", "b")
        n.aja(60, "oikea", "b")
        self.assertEqual(n.lue("TG_Putki"), 4)


class Radat(unittest.TestCase):
    def rata_ei_riita(self, taso):
        """Nappi pohjassa seinästä asti Samus törmää lohkoihin."""
        n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
        n.kunnes(lambda: n.liike == 0x15, "vasen")
        n.kunnes(lambda: n.x > 200, "oikea", "b")
        n.aja(150, "oikea", "b")
        self.assertLess(n.x, 16 * LOHKOT[taso])
        self.assertGreater(n.x, 16 * LOHKOT[taso] - 24)

    def paluu(self, taso, x):
        """Lohkojen takaa pääsee alkuun hyppäämällä yläkäytävään. Sen pohja murenee lähtöviivan vasemmalla puolella."""
        n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
        lattia = n.y
        n.peli.kirjoita("SamusXPosition", x)
        n.peli.kirjoita("SamusPreviousXPosition", x)
        n.aja(60)
        n.kunnes(lambda: n.x < 16 * LOHKOT[taso] + 90, "vasen")
        n.aja(40, "vasen", "a")
        n.kunnes(lambda: n.x < 72 and n.y > lattia - 8, "vasen", enintaan=500)


for _taso in LOHKOT:
    setattr(Radat, f"test_rata_ei_riita_nappi_pohjassa_{_taso}", lambda self, t=_taso: self.rata_ei_riita(t))
for _taso, _x in ((2, 560), (3, 440), (5, 420)):
    setattr(Radat, f"test_paluu_alkuun_{_taso}", lambda self, t=_taso, x=_x: self.paluu(t, x))


if __name__ == "__main__":
    unittest.main()
