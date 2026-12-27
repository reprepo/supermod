"""Wall jumpin tunnistus: ajoituspalkin ikkuna on täsmälleen se, jossa peli hyväksyy hypyn."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin

HUONE = 0                       # vapaa taso
LEVEYS = 8
ENSIMMAINEN = 2                 # ikkuna alkaa, kun poispäin on ohjattu kaksi ruutua


@functools.cache
def seinalla():
    """Samus pyörii kiinni oikeassa seinässä, hyppynappi pohjassa."""
    n = Nauhoitin(tgapu.lista(), HUONE)
    n.kunnes(lambda: n.x >= 104, "oikea")
    n.aja(3, "oikea", "a")
    edellinen = [None]

    def pysahtyi():
        osui, edellinen[0] = n.x == edellinen[0], n.x
        return osui
    n.kunnes(pysahtyi, "oikea", "a")
    return n, n.tallenna()


class Ajoitus(unittest.TestCase):
    def hyppaa(self, viive, *suunta):
        """Palauttaa (onnistuiko pelissä, TG_PalkkiTulos, TG_PalkkiArvo, putki)."""
        n, tila = seinalla()
        n.lataa(tila)
        n.peli.kirjoita("TG_Putki", 5)
        n.peli.kirjoita("TG_PalkkiAika", 0)
        n.aja(viive, "vasen")
        n.aja(1, *(suunta or ("vasen",)), "a")
        hyppasi = n.liike == 0x14
        n.aja(3, "vasen", "a")
        arvo = n.lue("TG_PalkkiArvo")
        return hyppasi, n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_Putki"), n.lue("TG_PalkkiAika")

    def test_ikkuna_on_sama_kuin_pelissa(self):
        for viive in range(1, 22):
            with self.subTest(viive=viive):
                hyppasi, tulos, arvo, putki, aika = self.hyppaa(viive)
                kohta = viive - ENSIMMAINEN
                self.assertEqual(hyppasi, 0 <= kohta < LEVEYS)
                self.assertEqual(tulos, 1 if hyppasi else 0 if kohta < 0 else 2)
                self.assertEqual((arvo, putki), (kohta, 6 if hyppasi else 0))
                self.assertGreater(aika, 0)

    def test_kaukana_painettu_ei_ole_yritys(self):
        self.assertEqual(self.hyppaa(30)[3:], (5, 0))


if __name__ == "__main__":
    unittest.main()
