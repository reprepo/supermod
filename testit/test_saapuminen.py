"""Saapuminen pomon huoneeseen: Samuksen paikka, kamera ja vieritys heti oven jälkeen."""
import unittest

from kierros import CROCOMIRE, GOLDEN_TORIZO, MOTHER_BRAIN, POMOT, SPORE_SPAWN, aloita_kierros, kulje, pomon_huone

# Samuksen x ja y sekä kameran x ja y. Vasemman reunan ovesta tullaan joko ylä- tai alakertaan.
YLAOVI, ALAOVI = (0x27, 0x8B, 0, 0), (0x27, 0x18B, 0, 0x100)
PAIKAT = {numero: YLAOVI for numero in range(len(POMOT))} | {
    2: ALAOVI, 6: ALAOVI, 8: ALAOVI,                    # Kraid, Draygon ja Ridley
    SPORE_SPAWN: (0x40, 0x2CB, 0, 0x200), CROCOMIRE: (0x378, 0x9B, 0x300, 0), MOTHER_BRAIN: (0x3D0, 0x8B, 0x300, 0)}


class Saapuminen(unittest.TestCase):
    def test_paikka_ja_kamera(self):
        for numero, (nimi, *_) in enumerate(POMOT):
            with self.subTest(nimi):
                peli = aloita_kierros(numero)
                self.assertTrue(kulje(peli, "oikea"))
                self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero))
                paikka = tuple(peli.lue(muuttuja) for muuttuja in ("SamusXPosition", "SamusYPosition", "Layer1XPosition",
                                                                   "Layer1YPosition"))
                self.assertEqual(paikka, PAIKAT[numero])
                self.assertEqual(peli.lue("BR_PaikkaX"), 0, "paikka ei saa siirtää Samusta uudestaan seuraavasta ovesta")
                if numero == GOLDEN_TORIZO:                 # alakerta ja oikea puoli tulevat näkyviin vasta lattian läpi
                    self.assertEqual(peli.lue_tavut("Scrolls", 4), bytes((1, 0, 0, 0)))


if __name__ == "__main__":
    unittest.main()
