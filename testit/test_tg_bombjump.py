"""Bomb jumpin tunnistus: palkki sanoo saman kuin peli, ja maahan pudonnut aloittaa putken alusta."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin     # lisää kansion mallit polkuun
from bombjump import palloksi

HUONE = 5
TOINEN = 52                     # toinen pommi lasketaan ensimmäisen räjähtäessä


@functools.cache
def pallona():
    n = Nauhoitin(tgapu.lista(), HUONE)
    n.aja(40, "oikea")
    palloksi(n)
    return n, n.tallenna()


def etumerkki(arvo):
    return arvo - 0x10000 * (arvo > 0x7FFF)


class Rytmi(unittest.TestCase):
    def rytmi(self, toinen, viive, ruutuja=200):
        """Pommi, toinen hetkellä toinen ja sitten yksi viive ruutua jokaisen nousun alusta.

        Palauttaa nousujen määrän ja palkit (tulos, kohta, leveys, putki) järjestyksessä.
        """
        n, tila = pallona()
        n.lataa(tila)
        pommit, ennen, nousuja, palkit, palkki = {0, toinen}, 0, 0, [], 0
        for ruutu in range(ruutuja):
            n.aja(1, *(("x",) if ruutu in pommit else ()))
            suunta = n.lue("SamusYDirection")
            if suunta == 1 and ennen != 1:
                nousuja += 1
                if ruutu + viive > toinen:
                    pommit.add(ruutu + viive)
            aika = n.lue("TG_PalkkiAika")
            if aika > palkki:
                palkit.append((n.lue("TG_PalkkiTulos"), etumerkki(n.lue("TG_PalkkiArvo")), n.lue("TG_PalkkiLeveys"),
                               n.lue("TG_Putki")))
            ennen, palkki = suunta, aika
        return nousuja, palkit

    def test_jokainen_nousu_on_onnistuminen_ja_palkki_on_ikkunassa(self):
        for viive in (30, 36, 42, 50, 54):
            with self.subTest(viive=viive):
                nousuja, palkit = self.rytmi(TOINEN, viive, 270)
                self.assertGreaterEqual(nousuja, 4)
                self.assertEqual(len(palkit), nousuja - 1)      # ensimmäinen nousu maasta ei ole yritys
                for k, (tulos, kohta, leveys, putki) in enumerate(palkit):
                    self.assertEqual((tulos, putki), (1, k + 1))
                    self.assertTrue(0 <= kohta < leveys, (kohta, leveys))

    def test_nousun_aikana_laskettu_pommi_on_liian_aikainen(self):
        for viive in (22, 26, 28):
            with self.subTest(viive=viive):
                _, palkit = self.rytmi(TOINEN, viive)
                self.assertEqual((palkit[1][0], palkit[1][3]), (0, 0))
                self.assertAlmostEqual(palkit[1][1], viive - 29, delta=1)

    def test_toinen_pommi(self):
        for toinen in range(46, 64):
            with self.subTest(toinen=toinen):
                nousuja, palkit = self.rytmi(toinen, 200, 130)
                oikein = 52 <= toinen <= 57
                self.assertEqual(nousuja, 2 if oikein else 1)
                self.assertEqual(palkit[0][0], 1 if oikein else 0 if toinen < 52 else 2)

    def test_maahan_pudonnut_aloittaa_putken_alusta(self):
        self.rytmi(TOINEN, 200, 200)
        self.assertEqual(pallona()[0].lue("TG_Putki"), 0)


if __name__ == "__main__":
    unittest.main()
