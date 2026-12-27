"""Vinon bomb jumpin tunnistus ja huoneet: palaute on sama kuin pelin työntö, ja raot ylittää vain vino hyppy."""
import functools
import importlib.util
import unittest
from pathlib import Path

import tgapu
from mallitekija import Nauhoitin

HUONE = 30                      # vapaa taso
LEVEYS = 8
SUORA, OIKEA, VASEN = 2, 3, 1   # BombJumpDirection
RAOT = {2: (15, 18), 3: (13, 17), 4: (13, 18), 5: (13, 18)}         # ensimmäinen rako: sarakkeet

_maaritys = importlib.util.spec_from_file_location("malli_vinobomb", Path(__file__).parent / "mallit/vinobomb.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


@functools.cache
def pallona(huone):
    """Pallo seisoo lattialla ennen tunnelia."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 120, "oikea")
    malli.palloksi(n)
    return n, n.tallenna()


class Etaisyys(unittest.TestCase):
    def rajayta(self, dx):
        """Pommi räjähtää, kun Samus on dx pikseliä sen oikealla puolella. Palauttaa (suunta, tulos, arvo, putki, palaute)."""
        n, tila = pallona(HUONE)
        n.lataa(tila)
        n.peli.kirjoita("TG_Putki", 5)
        n.peli.kirjoita("TG_PalkkiAika", 0)
        n.peli.kirjoita("TG_PalkkiTulos", 7)
        n.aja(1, "x")
        n.aja(20)
        n.peli.kirjoita("SamusXPosition", n.peli.lue(n.peli.osoite("SamusProjectile_XPositions") + 10) + dx)
        for _ in range(40):
            n.aja(1)
            if n.peli.lue(n.peli.osoite("SamusProjectile_BombTimers")) == 8:
                break
        return malli.suunta_annettu(n), n.lue("TG_PalkkiTulos"), n.lue("TG_PalkkiArvo"), n.lue("TG_Putki"), n.lue("TG_PalkkiAika") > 0

    def test_palaute_on_sama_kuin_pelin_tyonto(self):
        tyontaa = 0
        for dx in range(-20, 21):
            with self.subTest(dx=dx):
                suunta, tulos, arvo, putki, palaute = self.rajayta(dx)
                if suunta in (OIKEA, VASEN):
                    tyontaa = max(tyontaa, abs(dx))
                    self.assertEqual(suunta, OIKEA if dx > 0 else VASEN)
                    self.assertEqual((tulos, arvo, putki), (1, abs(dx) - 1, 6))
                else:
                    self.assertEqual((tulos, putki, palaute), (7, 0, True))
                    self.assertEqual(suunta == SUORA, dx == 0)
        self.assertEqual(tyontaa, LEVEYS)

    def test_kaukainen_pommi_ei_ole_yritys(self):
        self.assertEqual(self.rajayta(60)[3:], (5, False))


class Huoneet(unittest.TestCase):
    def suora_ei_riita(self, taso):
        """Suora pommihyppy reunalta, oikea pohjassa heti: pallo putoaa rakoon."""
        n, tila = pallona(HUONE + taso - 1)
        n.lataa(tila)
        vasen, oikea = RAOT[taso]
        n.kunnes(lambda: n.x >= vasen * 16 - 20, "oikea")
        n.aja(8)
        while n.x < vasen * 16 - 1:
            n.aja(1, "oikea")
            n.aja(3)
        n.aja(1, "x")
        n.kunnes(lambda: malli.suunta_annettu(n) == SUORA)
        reuna = n.y
        n.kunnes(lambda: n.y > reuna + 16 or n.x > oikea * 16 + 20 or n.lue("GameState") != 8, "oikea")
        self.assertGreater(n.y, reuna + 16)

    def tunnelissa_ei_voi_hypata(self, taso):
        n, tila = pallona(HUONE + taso - 1)
        n.lataa(tila)
        n.kunnes(lambda: n.x >= RAOT[taso][0] * 16 - 12, "oikea")
        n.aja(8)
        n.aja(8, "ylos")
        y = n.y
        n.aja(40, "oikea", "a")
        self.assertGreaterEqual(n.y, y - 4)

    def paluu(self, taso):
        """Raosta pudonnut kävelee alas vasempaan reunaan ja hyppää aukosta alkuun."""
        n, tila = pallona(HUONE + taso - 1)
        n.lataa(tila)
        ylhaalla = n.y
        n.kunnes(lambda: n.y > ylhaalla + 60 and n.lue("SamusYDirection") == 0, "oikea")
        n.aja(6, "ylos")
        n.aja(4)
        n.aja(6, "ylos")
        n.aja(10)
        n.kunnes(lambda: n.x < 90, "vasen")
        n.aja(35, "vasen", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "vasen")            # väliaskelmalle
        n.aja(5)
        n.kunnes(lambda: n.y < ylhaalla - 10, "a", enintaan=60)
        n.aja(35, "a", "oikea")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")
        self.assertLess(n.y, ylhaalla)
        self.assertLess(n.x, 6 * 16)


for _taso in RAOT:
    setattr(Huoneet, f"test_suora_hyppy_ei_riita_{_taso}", lambda self, t=_taso: self.suora_ei_riita(t))
    setattr(Huoneet, f"test_tunnelissa_ei_voi_hypata_{_taso}", lambda self, t=_taso: self.tunnelissa_ei_voi_hypata(t))
for _taso in (2, 3):
    setattr(Huoneet, f"test_paluu_alkuun_{_taso}", lambda self, t=_taso: self.paluu(t))


if __name__ == "__main__":
    unittest.main()
