"""HARD-kierros pomosta toiseen: jokaisen vaikeutetun pomon voi voittaa, ja kierros etenee tuloksiin asti."""
import unittest

from kierros import AMMUKSET, CROCOMIRE, MOTHER_BRAIN, POMOT, huone, kaada, kulje, pomon_huone, poistu, siirra, valitse
from test_v2_crocomire import LATTIA, LENTAA, OHJUS, elossa, kestaa, kuolinvaihe, osu, tila
from v2apu import pomohuoneeseen

VALINNAT = (2, 4, 5, 6, 7, 8, 9)                                # voitettuja pomoja, kun hallissa saa valita


def kaada_vaikea_crocomire(peli):
    """Sulattaa Crocomiren ja voittaa sitten luurangon ja lentävän pään."""
    siirra(peli, 0x4C0, LATTIA, enintaan=200)
    while kuolinvaihe(peli) == 0:
        peli.kirjoita("Enemy_XPosition", peli.lue("Enemy_XPosition") + 2)
        peli.aja(1)
    peli.aja_kunnes(lambda: kuolinvaihe(peli) == 0x3E)
    siirra(peli, 0x260, LATTIA)
    peli.aja_kunnes(lambda: kuolinvaihe(peli) == 0x48)
    elossa(peli, 120)
    osu(peli, OHJUS, vahinko=9999)
    peli.aja_kunnes(lambda: kestaa(peli) and tila(peli) == LENTAA, 900)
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


for _numero, (_nimi, *_) in enumerate(POMOT):
    setattr(Pomot, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.kulje_pomon_yli(numero))


if __name__ == "__main__":
    unittest.main()
