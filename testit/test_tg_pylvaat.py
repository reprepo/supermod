"""Aukeava pylväs näkyy oikein jokaisessa huoneessa: ruudun kartassa on sama kuin kentässä, eikä HUDiin tule roskaa.

Pelin oma pystypiirto jatkaa taustakartan yli, jos pylväs ylittää 16 rivin rajan. Testit syntyvät huonetiedostoista."""
import unittest

import tgapu
import tg

BG1, HUD = 0x5000, 0x5800       # VRAM-osoitteita sanoina
KORKEUS = 4


class Pylvaat(unittest.TestCase):
    def tarkista(self, nimi, x, y):
        peli = tgapu.harjoitus(tg.huoneen_numero(nimi))
        leveys = peli.lue("RoomWidthBlocks")
        virheet, nahty, vaarin = [], set(), set()
        auki = 0

        def vram(kohta):
            return int.from_bytes(kartta[2 * kohta:2 * kohta + 2], "little")

        def laatta(lohko):
            """Lohkon neljä pikkulaattaa kartassa, kun lohkossa ei ole peilausta."""
            return [peli.lue(peli.osoite("TileTable_topLeft") + 8 * (lohko & 0x3FF) + 2 * k) for k in range(4)]

        peli.kirjoita("TG_MalliPyynto", 1)
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 600)
        tyhja = laatta(0xFF)[0]
        while peli.lue("TG_Malli") != 3:
            peli.aja(4)
            auki = auki + 4 if peli.lue("TGP_Auki") else 0
            if peli.lue("GameState") != 8 or 0 < auki < 32:         # aukeaminen on kesken
                continue
            kamera = peli.lue("Layer1XPosition"), peli.lue("Layer1YPosition")
            nakyvat = [r for r in range(y, y + KORKEUS)
                       if 8 <= 16 * x - kamera[0] < 232 and 40 <= 16 * r - kamera[1] < 200]
            if not nakyvat:
                continue
            kartta = peli.vram()
            ennen, vaarin = vaarin, set()
            for r in nakyvat:
                lohko = peli.lue(peli.osoite("LevelData") + 2 * (r * leveys + x))
                self.assertEqual(lohko & 0xC00, 0)
                self.assertEqual(lohko >> 12, 0 if auki else 8, (r, auki))
                puoli = (x >> 4 ^ peli.lue("BG1XOffset") >> 8) & 1
                kohta = BG1 + 0x400 * puoli + 64 * (r % 16) + 2 * (x % 16)
                if [vram(kohta + k) for k in (0, 1, 32, 33)] != laatta(lohko):
                    vaarin.add(r)
                    if r in ennen:                                  # yksittäinen näyte voi osua kesken rivin piirron
                        virheet.append((peli.ruutu, r, bool(auki)))
                nahty.add(bool(auki))
            if any(vram(HUD + k) == tyhja for k in range(0xC0)):
                virheet.append((peli.ruutu, "HUD"))
        self.assertEqual(virheet[:8], [])
        self.assertTrue(nahty, "malli ei näyttänyt pylvästä")


def _lisaa():
    for polku in sorted(tg.KARTAT.glob("[a-z]*.txt")):
        for k, (nimi, x, y, _) in enumerate(p for p in tg.Taso(polku).plmt if p[0] == "TG_PLM_Este"):
            setattr(Pylvaat, f"test_{polku.stem}" + (f"_{k + 1}" if k else ""),
                    lambda self, n=polku.stem, x=x, y=y: self.tarkista(n, x, y))


_lisaa()


if __name__ == "__main__":
    unittest.main()
