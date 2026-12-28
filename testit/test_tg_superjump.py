"""Superjump: X-Mode-pystysparkin irrotusikkuna umpinaisen katon läpi, neuvot ja ohituksen esto."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import xmode
import tg

VAPAA, KATTO = (tg.TEKNIIKAT.index("superjump") * tg.TASOJA + k for k in range(2))


@functools.cache
def spark_alussa(huone):
    """Samus on ladannut speed boosterin, mennyt pommi-X-Modeen ja painanut hyppyä (pystyspark alkaa)."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.aja(120, "oikea", "b")
    n.aja(2, "alas")
    n.aja(4)
    xmode.pommi_xmode(n)
    n.aja(2, "b", "a")
    return n, n.tallenna()


class Superjump(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = spark_alussa(huone)
        self.n.lataa(tila)
        return self.n

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def test_irrotusikkuna_lapaisee_umpinaisen_katon_ja_kasvattaa_putkea(self):
        # Liian aikaisin (pito 25): spark ei ole vielä lähtenyt liikkeelle -> ei läpi, neuvo
        n = self.alku(KATTO)
        n.aja(25, "b")
        n.aja(25)
        self.assertGreater(n.y, 18 * 16)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertEqual(self.neuvo(), "WAIT FOR SPARK TO MOVE")

        # Ikkunassa (pito 29, 32..34): läpäisee katon riviltä 18 ylös eikä jää kattoon tai mene ulos ruudulta
        for pito in (29, 32, 33, 34):
            with self.subTest(pito=pito):
                n = self.alku(KATTO)
                n.aja(pito, "b")
                n.aja(25)
                self.assertGreater(n.y, 0, f"pito={pito} meni ulos ruudulta (y={n.y})")
                self.assertLess(n.y, 18 * 16, f"pito={pito} ei mennyt katon läpi (y={n.y})")
                self.assertEqual(n.lue("TG_Putki"), 1)
                self.assertEqual(self.neuvo(), "SUPERJUMP")
                n.aja(60)
                self.assertEqual(n.y, 18 * 16 - 21, f"pito={pito} ei laskeutunut yläkammion lattialle (y={n.y})")

        # Liian myöhään (pito 38): törmää katon alapintaan -> ei läpi, neuvo
        n = self.alku(KATTO)
        n.aja(38, "b")
        n.aja(25)
        self.assertGreater(n.y, 18 * 16)
        self.assertEqual(n.lue("TG_Putki"), 0)
        self.assertEqual(self.neuvo(), "LET GO OF   MID SPARK")

    def test_tavallinen_shinespark_ei_paase_umpinaisen_katon_lapi(self):
        n = Nauhoitin(tgapu.lista(), KATTO)
        n.aja(120, "oikea", "b")
        n.aja(2, "alas")
        n.aja(4)
        n.aja(2, "a")
        n.aja(90)
        self.assertGreater(n.y, 18 * 16)
        self.assertFalse(n.maalissa)

    def test_vapaalla_tasolla_katon_lapaisy_kasvattaa_putkea(self):
        n = self.alku(VAPAA)
        n.aja(33, "b")
        n.aja(25)
        self.assertGreater(n.y, 0)
        self.assertLess(n.y, 18 * 16)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(self.neuvo(), "SUPERJUMP")


if __name__ == "__main__":
    unittest.main()
