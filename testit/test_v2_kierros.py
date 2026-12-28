"""HARD-kierros pomosta toiseen: jokaisen vaikeutetun pomon voi voittaa, ja kierros etenee tuloksiin asti."""
import unittest

from kierros import AMMUKSET, CROCOMIRE, MOTHER_BRAIN, POMOT, huone, kaada, kulje, pomon_huone, poistu, valitse
from test_v2_crocomire import OHJUS, hajota_luuranko, kestaa, luuranko_esiin, osu, sulata
from v2apu import pomohuoneeseen

VALINNAT = (1, 2, 4, 5, 6, 7, 8, 9)                             # voitettuja pomoja, kun hallissa saa valita


def kaada_vaikea_crocomire(peli):
    """Sulattaa Crocomiren ja voittaa sitten luurangon ja lentävän pään."""
    sulata(peli)
    luuranko_esiin(peli)
    hajota_luuranko(peli)
    osu(peli, OHJUS, vahinko=9999)
    peli.aja_kunnes(lambda: kestaa(peli) and peli.lue("BR_Pomo") > CROCOMIRE, 400)


class Pomot(unittest.TestCase):
    """Jokainen pomo erikseen: voitto, matka hallin läpi ja seuraavan pomon huone. Yhdessä ne kattavat koko kierroksen."""

    def kulje_pomon_yli(self, numero):
        peli = pomohuoneeseen(numero, 1)
        if numero == CROCOMIRE:
            kaada_vaikea_crocomire(peli)
        else:
            kaada(peli, numero)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)
        self.assertEqual(peli.lue("BR_Pomo"), numero + 1)
        self.assertEqual(peli.lue("BR_Valmis"), int(numero == MOTHER_BRAIN))
        self.assertTrue(poistu(peli, numero), peli.tilanne())
        if numero == MOTHER_BRAIN:
            self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Tulos"))
            return
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Halli"))
        self.assertEqual(peli.lue("BR_Valinta"), int(numero + 1 in VALINNAT))
        if numero + 1 in VALINNAT:
            valitse(peli, AMMUKSET)
        self.assertTrue(kulje(peli, "oikea"), peli.tilanne())
        if numero + 1 == MOTHER_BRAIN:
            self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Kaytava"))
            self.assertTrue(kulje(peli, "oikea", 1500), peli.tilanne())
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero + 1))
        self.assertEqual(peli.lue("BR_Vaikea"), 1)
        self.assertLess(peli.lue("V2_Vaihe"), 2, "edellisen pomon kuolema tai raivo jäi voimaan")


for _numero, (_nimi, *_) in enumerate(POMOT):
    setattr(Pomot, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.kulje_pomon_yli(numero))


if __name__ == "__main__":
    unittest.main()
