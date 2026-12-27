"""Mother Brainin kuolema: boss rushissa Zebesin itsetuho ei ala, ja ovi vie tuloshuoneeseen. Tavallisessa pelissä pako säilyy.

Kuolinkohtaus käynnistetään suoraan toisesta vaiheesta. Koko taistelu on testissä test_kulku.Pomot.test_10_MotherBrain."""
import unittest

from ajuri import Peli
from kierros import (MOTHER_BRAIN, aloita_kierros, aseta_funktio, huone, kulje, mother_brainin_toiseen_vaiheeseen,
                     pakon_merkit, poistu)

KAIKKI = {"teksti", "järistys", "punainen vilkku", "musiikki", "kello", "tapahtuma"}


def toinen_vaihe_alkaa(peli):
    """Alku testeille: kierros on Mother Brainin luona, ja ensimmäinen vaihe on ohi."""
    aloita_kierros(MOTHER_BRAIN, peli)
    assert kulje(peli, "oikea")
    mother_brainin_toiseen_vaiheeseen(peli)


class Pako(unittest.TestCase):
    def kuolema(self, boss_rush):
        """Kuolinkohtaus alusta kaksi sekuntia oven räjähdyksen yli. Palauttaa pelin ja kaikki matkalla nähdyt pakomerkit."""
        peli = Peli()
        peli.alkuun(toinen_vaihe_alkaa)
        self.assertEqual(pakon_merkit(peli), set())
        peli.kirjoita("BR_Tila", boss_rush)
        aseta_funktio(peli, "MotherBrainBody_function", "Function_MBBody_Phase3_DeathSequence_MoveToBackOfRoom")
        loppu = peli.osoite("Function_MBBody_Phase3_DeathSequence_KeepEarthquakeGoing") & 0xFFFF
        merkit = set()

        def ovi_auki():
            merkit.update(pakon_merkit(peli))
            return peli.lue("MotherBrainBody_function") == loppu

        peli.aja_kunnes(ovi_auki, 2000)
        for _ in range(120):
            peli.aja(1)
            merkit |= pakon_merkit(peli)
        return peli, merkit

    def test_boss_rushissa_pako_ei_ala_ja_ovi_vie_tuloksiin(self):
        peli, merkit = self.kuolema(boss_rush=1)
        self.assertEqual(merkit, set())
        self.assertEqual(peli.lue("BR_Valmis"), 1)
        self.assertTrue(poistu(peli, MOTHER_BRAIN), peli.tilanne())
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Tulos"))
        self.assertEqual(pakon_merkit(peli), set())

    def test_tavallisessa_pelissa_pako_alkaa(self):
        """Todistaa samalla, että tarkistus tunnistaa jokaisen merkin."""
        peli, merkit = self.kuolema(boss_rush=0)
        self.assertEqual(merkit, KAIKKI)
        peli.kirjoita("EarthquakeTimer", 0)
        peli.aja(1)
        self.assertIn("järistys", pakon_merkit(peli), "järistys alkaa uudestaan, kun se loppuu")


if __name__ == "__main__":
    unittest.main()
