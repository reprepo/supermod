"""Yhden seinän wall jump: huoneet vaativat luvatun määrän hyppyjä, ja vastakkaisesta seinästä hyppäämisestä huomautetaan."""
import importlib.util
import unittest
from pathlib import Path

import tgapu
from mallitekija import Nauhoitin

HUONE = 25                      # vapaa taso
SEINA = 20 * 16                 # hyppyseinän vasen reuna
VAADITAAN = {2: (12, 2, 250, ()), 3: (16, 4, 250, ()), 4: (7, 5, 180, ("b",)), 5: (22, 3, 180, ("b",))}  # reunan rivi, hypyt, lähtö

_maaritys = importlib.util.spec_from_file_location("malli_yksiseina", Path(__file__).parent / "mallit/yksiseina.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


class Seina(unittest.TestCase):
    def liian_vahan(self, taso):
        """Yhtä hyppyä vaille reunalle ei pääse, vaikka jokainen hyppy nousee niin korkealle kuin mahdollista."""
        rivi, hyppyja, lahto, napit = VAADITAAN[taso]
        n = Nauhoitin(tgapu.lista(), HUONE + taso - 1)
        n.kunnes(lambda: n.x >= lahto, "oikea", *napit)
        malli.kiipea(n, hyppyja - 1, pois=16)
        self.assertEqual(n.lue("TG_Putki"), hyppyja - 1)
        n.aja(16, "vasen", "a")
        ylin = n.y
        for _ in range(40):
            n.aja(1, "oikea", "a")
            ylin = min(ylin, n.y)
            if n.lue("GameState") != 8:
                break
        self.assertGreater(ylin, rivi * 16 - 21)
        self.assertLess(n.x, SEINA)

    def hyppaa_kahdesti(self, vaihda):
        n = Nauhoitin(tgapu.lista(), HUONE)
        n.kunnes(lambda: n.x >= 250, "oikea")
        malli.kiipea(n, 1)
        suunta = n.lue("YS_Suunta")
        self.assertIn(suunta, (4, 8))
        n.aja(14, "vasen", "a")
        if vaihda:
            n.peli.kirjoita("YS_Suunta", 12 - suunta)           # kuin edellinen hyppy olisi ollut vastakkaisesta seinästä
        n.seinahyppy("oikea")
        n.aja(1, "vasen", "a")
        return n

    def test_samasta_seinasta(self):
        self.assertEqual(self.hyppaa_kahdesti(False).lue("TG_Putki"), 2)

    def test_vaihtunut_seina_katkaisee_putken(self):
        self.assertEqual(self.hyppaa_kahdesti(True).lue("TG_Putki"), 0)

    def test_maassa_kaynti_unohtaa_seinan(self):
        n = self.hyppaa_kahdesti(False)
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "vasen")
        n.aja(2)
        self.assertEqual(n.lue("YS_Suunta"), 0)


for _taso in VAADITAAN:
    setattr(Seina, f"test_liian_vahan_hyppyja_{_taso}", lambda self, t=_taso: self.liian_vahan(t))


if __name__ == "__main__":
    unittest.main()
