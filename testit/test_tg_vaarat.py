"""Tasojen 4 ja 5 vaarat tappavat, ja kuolemasta sama huone alkaa heti alusta täydellä energialla."""
import unittest

import tgapu

# huoneen numero: (Samuksen paikka laattoina vaaran vieressä, napit)
SEINAPIIKKI = {3: ((6, 22), "vasen"), 8: ((6, 28), "vasen"), 9: ((28, 15), "vasen"), 18: ((40, 17), "vasen")}
LAAVA = {4: ((24, 42), "alas"), 9: ((24, 26), "alas"), 13: ((24, 10), "alas"), 14: ((24, 26), "alas"), 19: ((60, 26), "alas")}


class Kuolema(unittest.TestCase):
    def kuole(self, huone, paikka, nappi):
        peli = tgapu.harjoitus(huone)
        peli.aja(30)

        def tila():
            return tuple(peli.lue(nimi) for nimi in ("SamusXPosition", "SamusYPosition", "Energy", "TG_Huone"))
        alku = tila()
        for akseli, laatta in zip("XY", paikka):
            for nimi in (f"Samus{akseli}Position", f"SamusPrevious{akseli}Position"):
                peli.kirjoita(nimi, laatta * 16 + 8)
        for _ in range(150):
            peli.aja(1, nappi)
            if peli.lue("TG_Siirto"):
                break
        self.assertEqual(peli.lue("TG_Siirto"), 1, "Samus ei kuollut")
        tgapu.odota_huone(peli)
        peli.aja(30)
        self.assertEqual(tila(), alku)

    def test_seinapiikit(self):
        for huone, (paikka, nappi) in SEINAPIIKKI.items():
            with self.subTest(huone=huone):
                self.kuole(huone, paikka, nappi)

    def test_laava(self):
        for huone, (paikka, nappi) in LAAVA.items():
            with self.subTest(huone=huone):
                self.kuole(huone, paikka, nappi)


if __name__ == "__main__":
    unittest.main()
