"""Piirtää huoneita ja laatastoja PNG:ksi ilman emulaattoria.

  huoneet_kuva.py <rom> laatasto <numero> <kuva.png>
  huoneet_kuva.py <rom> huone <tilan osoite $8F:ssä, hex> <leveys ruutuina> <kuva.png> [numerot]

Kuvat ovat pelin dataa: tallenna ne väliaikaiskansioon, älä repoon.
"""

import sys

from PIL import Image, ImageDraw

from huoneet_pakkaus import pura

LAATASTOT = 0x8FE7A7
CRE_LAATAT = 0xB98000
CRE_TAULU = 0xB9A09D


def tiedostokohta(osoite):
    return (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)


def lue(rom, osoite, pituus):
    k = tiedostokohta(osoite)
    return int.from_bytes(rom[k:k + pituus], "little")


class Laatasto:
    """Yhden tileset-numeron 16x16-laatat piirrettyinä."""

    def __init__(self, rom, numero):
        kohta = 0x8F0000 | lue(rom, LAATASTOT + 2 * numero, 2)
        taulu, laatat, paletti = (lue(rom, kohta + 3 * k, 3) for k in range(3))
        def purettu(osoite):
            return pura(rom, tiedostokohta(osoite))[0]
        self.taulu = purettu(taulu)
        if not 0x0F <= numero <= 0x14:      # Ceres ei käytä CRE:tä
            self.taulu = purettu(CRE_TAULU).ljust(0x800, b"\0") + self.taulu
        self.vram = purettu(laatat).ljust(0x5000, b"\0")[:0x5000] + purettu(CRE_LAATAT)
        p = purettu(paletti)
        self.varit = []
        for k in range(0, len(p) - 1, 2):
            v = p[k] | p[k + 1] << 8
            self.varit.append(tuple((v >> s & 31) * 255 // 31 for s in (0, 5, 10)))
        self._muisti = {}

    def muuta(self, varit, kopiot):
        """Merkistön omat värit ja laattakopiot, muodot kuten huoneet.Kartta.paletti ja .kopiot."""
        for n, vari in varit.items():
            self.varit[n] = tuple((vari >> s & 31) * 255 // 31 for s in (0, 5, 10))
        alkup = self.taulu
        self.taulu = bytearray(alkup.ljust(0x2000, b"\0"))
        for uusi, (lahde, pois, lisaa) in kopiot.items():
            for k in range(0, 8, 2):
                sana = int.from_bytes(alkup[8 * lahde + k:8 * lahde + k + 2], "little")
                self.taulu[8 * uusi + k:8 * uusi + k + 2] = (sana & ~pois & 0xFFFF | lisaa).to_bytes(2, "little")
        self._muisti = {}

    def _pikkulaatta(self, sana):
        numero, paletti = sana & 0x3FF, sana >> 10 & 7
        kuva = Image.new("RGBA", (8, 8))
        d = self.vram[numero * 32:numero * 32 + 32].ljust(32, b"\0")
        for y in range(8):
            a, b, c, e = d[y * 2], d[y * 2 + 1], d[16 + y * 2], d[17 + y * 2]
            for x in range(8):
                s = 7 - x
                v = (a >> s & 1) | (b >> s & 1) << 1 | (c >> s & 1) << 2 | (e >> s & 1) << 3
                if v:
                    kuva.putpixel((x, y), self.varit[paletti * 16 + v] + (255,))
        if sana & 0x4000:
            kuva = kuva.transpose(Image.FLIP_LEFT_RIGHT)
        if sana & 0x8000:
            kuva = kuva.transpose(Image.FLIP_TOP_BOTTOM)
        return kuva

    def laatta(self, sana):
        """16x16-kuva: bitit 0-9 laatan numero, 10 ja 11 peilaukset."""
        sana &= 0xFFF
        if sana not in self._muisti:
            kuva = Image.new("RGBA", (16, 16))
            k = (sana & 0x3FF) * 8
            if k + 8 <= len(self.taulu):
                for n in range(4):
                    s = self.taulu[k + 2 * n] | self.taulu[k + 2 * n + 1] << 8
                    kuva.paste(self._pikkulaatta(s), (n % 2 * 8, n // 2 * 8))
            if sana & 0x400:
                kuva = kuva.transpose(Image.FLIP_LEFT_RIGHT)
            if sana & 0x800:
                kuva = kuva.transpose(Image.FLIP_TOP_BOTTOM)
            self._muisti[sana] = kuva
        return self._muisti[sana]


def piirra_kentta(laatasto, kentta, leveys, numerot=False):
    """kentta = purettu huonedata (koko, laatat, BTS, mahdollinen tausta)."""
    koko = kentta[0] | kentta[1] << 8
    n = koko // 2
    kuva = Image.new("RGBA", (leveys * 16, n // leveys * 16), (0, 0, 0, 255))
    kerrokset = [2]
    if len(kentta) >= 2 + koko * 5 // 2:
        kerrokset.insert(0, 2 + koko * 3 // 2)
    for alku in kerrokset:
        for k in range(n):
            sana = kentta[alku + 2 * k] | kentta[alku + 2 * k + 1] << 8
            laatta = laatasto.laatta(sana)
            kuva.paste(laatta, (k % leveys * 16, k // leveys * 16), laatta)
    if numerot:
        kuva = kuva.resize((kuva.width * 2, kuva.height * 2), Image.NEAREST)
        piirto = ImageDraw.Draw(kuva)
        for k in range(n):
            sana = kentta[2 + 2 * k] | kentta[3 + 2 * k] << 8
            piirto.text((k % leveys * 32 + 1, k // leveys * 32), f"{sana & 0x3FF:X}", fill="yellow", font_size=10)
            piirto.text((k % leveys * 32 + 1, k // leveys * 32 + 12), f"{sana >> 12:X}{'h' if sana & 0x400 else ''}{'v' if sana & 0x800 else ''}",
                        fill="cyan", font_size=10)
    return kuva


def piirra_laatasto(laatasto):
    """Kaikki laatat 32 rinnakkain numeroineen."""
    n = len(laatasto.taulu) // 8
    kuva = Image.new("RGBA", (32 * 40, (n + 31) // 32 * 46), (60, 0, 60, 255))
    piirto = ImageDraw.Draw(kuva)
    for k in range(n):
        x, y = k % 32 * 40, k // 32 * 46
        laatta = laatasto.laatta(k).resize((32, 32), Image.NEAREST)
        kuva.paste(laatta, (x + 4, y + 12), laatta)
        piirto.text((x + 4, y), f"{k:X}", fill="yellow", font_size=10)
    return kuva


def main():
    rom = open(sys.argv[1], "rb").read()
    if sys.argv[2] == "laatasto":
        piirra_laatasto(Laatasto(rom, int(sys.argv[3], 16))).save(sys.argv[4])
    else:
        tila = 0x8F0000 | int(sys.argv[3], 16)
        kentta = pura(rom, tiedostokohta(lue(rom, tila, 3)))[0]
        laatasto = Laatasto(rom, lue(rom, tila + 3, 1))
        piirra_kentta(laatasto, kentta, int(sys.argv[4]) * 16, numerot="numerot" in sys.argv[6:]).save(sys.argv[5])


if __name__ == "__main__":
    main()
