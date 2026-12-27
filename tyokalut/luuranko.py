"""Piirtää vaikeutetun Crocomiren luurangon halkeamat ja tekee niistä maskit, jotka peli yhdistää laattoihin taistelun aikana.

  luuranko.py --rom <rom> --sym <alkuperäiset symbolit> --ulos <kansio>

Tässä tiedostossa on vain oma piirros: viivoja ja monikulmioita luurangon osien koordinaateissa. Pelin ROMista luetaan, mihin
laattoihin osien kohdat kuuluvat. Tuloksessa (luuranko1.bin - luuranko6.bin) on laattojen paikkoja ja maskeja, ei pelin grafiikkaa.

Tiedostot 1-3 ovat koko luurangon vaiheet. 4 on pää vaiheessa 3 myös käännettynä, ja 5-6 ovat lentävän pään vaiheet.
Jokaisessa on lista muuttuvista laatoista:
  dw laatan paikka tiedostossa Tiles_Crocomire, dw paikka näytönohjaimella, dw käännetyn laatan paikka (0 = ei ole)
  8 x 2 tavua: riveittäin maskit A ja B. A = musta halkeama, B = tumma reuna, molemmat = pala puuttuu.
Lista päättyy arvoon $FFFF. Maskit ovat kertyviä: ne riittävät laatan piirtämiseen alkuperäisestä.
"""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from huoneet_kuva import lue, tiedostokohta  # noqa: E402

PAA, KYLJET, HANTA, NISKA, KASI_ALAS, KASI_YLOS, KASI_SUORA, KASI_VARO_ALA, KASI_VARO_YLA = 0, 1, 2, 3, 10, 12, 13, 14, 15
# Piirroksen vaiheet: 1-3 koko luuranko, 4-5 pelkkä lentävä pää

# (osa, vaihe): halki = murtoviiva, pois = puuttuva monikulmio (reunat mukana). Vaihe jää voimaan seuraavissa.
HALKI, POIS = "halki", "pois"
PIIRROS = [
    # --- 1: ohuita halkeamia
    (PAA, 1, HALKI, [(-31, -12), (-30, -9), (-32, -6), (-29, -3), (-30, 0), (-27, 3)]),
    (PAA, 1, HALKI, [(-30, -9), (-27, -7), (-26, -4)]),
    (PAA, 1, HALKI, [(4, -25), (3, -22), (5, -20)]),
    (PAA, 1, HALKI, [(-39, 13), (-36, 14), (-34, 17), (-35, 20)]),
    (KYLJET, 1, HALKI, [(-25, -18), (-23, -15), (-25, -12), (-23, -9)]),
    (KYLJET, 1, HALKI, [(-6, -13), (-5, -11), (-6, -8)]),
    (KYLJET, 1, HALKI, [(8, -7), (7, -4), (8, -1)]),
    (HANTA, 1, HALKI, [(35, 6), (33, 9), (36, 12), (34, 15)]),
    (HANTA, 1, HALKI, [(-6, 21), (-4, 25), (-6, 28), (-4, 31)]),
    (KASI_ALAS, 1, HALKI, [(-4, -5), (-1, -2), (-3, 1), (0, 4)]),
    (KASI_YLOS, 1, HALKI, [(-6, -4), (-3, -1), (-5, 2), (-1, 6)]),
    (KASI_SUORA, 1, HALKI, [(-4, -4), (-1, -1), (-3, 3), (1, 7)]),
    (KASI_VARO_ALA, 1, HALKI, [(-6, -4), (-3, -1), (-5, 2), (-1, 6)]),
    (KASI_VARO_YLA, 1, HALKI, [(-4, -5), (-1, -2), (-3, 1), (0, 4)]),
    # --- 2: palasia puuttuu
    (PAA, 2, HALKI, [(-27, 3), (-29, 7), (-26, 10), (-28, 13)]),
    (PAA, 2, HALKI, [(-29, -3), (-34, -1), (-36, 2), (-40, 3)]),
    (PAA, 2, HALKI, [(-13, -24), (-11, -20), (-14, -17), (-11, -13), (-13, -9)]),
    (PAA, 2, HALKI, [(-11, -20), (-7, -18), (-5, -20)]),
    (PAA, 2, HALKI, [(-8, 4), (-10, 8), (-7, 11), (-9, 15), (-6, 19)]),
    (PAA, 2, HALKI, [(23, -30), (21, -27), (24, -24), (22, -20)]),
    (PAA, 2, POIS, [(-20, -19), (-12, -24), (-14, -20), (-17, -17)]),
    (PAA, 2, POIS, [(19, 23), (28, 23), (28, 31), (21, 31), (18, 28), (20, 26)]),
    (KYLJET, 2, POIS, [(-3, -12), (4, -12), (2, -9), (4, -6), (-4, -6), (-2, -9)]),
    (KYLJET, 2, HALKI, [(-24, -6), (-22, -3), (-25, 0), (-22, 3), (-24, 6)]),
    (KYLJET, 2, HALKI, [(20, -12), (21, -9), (19, -7)]),
    (KYLJET, 2, HALKI, [(21, 5), (20, 8), (22, 11)]),
    (HANTA, 2, POIS, [(-48, 16), (-33, 16), (-33, 30), (-48, 30)]),
    (HANTA, 2, HALKI, [(-10, 24), (-13, 26), (-11, 29)]),
    (HANTA, 2, HALKI, [(34, 15), (31, 18), (33, 22)]),
    (HANTA, 2, HALKI, [(4, 0), (6, 3), (3, 6), (5, 10)]),
    (HANTA, 2, HALKI, [(9, 17), (12, 19), (10, 22)]),
    (NISKA, 2, HALKI, [(-6, -5), (-3, -2), (-5, 1), (-2, 4)]),
    (KASI_YLOS, 2, HALKI, [(37, -22), (39, -20), (38, -17)]),
    (KASI_SUORA, 2, HALKI, [(33, -1), (35, 2), (33, 5)]),
    (KASI_ALAS, 2, HALKI, [(9, 13), (11, 15), (10, 18)]),
    (KASI_YLOS, 2, HALKI, [(15, -14), (17, -11), (14, -9), (16, -6)]),
    (KASI_SUORA, 2, HALKI, [(19, -3), (21, 0), (18, 2), (20, 5)]),
    # --- 3: vain rippeet
    (KASI_YLOS, 3, HALKI, [(66, -32), (68, -29), (66, -27)]),
    (KASI_YLOS, 3, HALKI, [(78, -34), (80, -31), (79, -28)]),
    (KASI_YLOS, 3, HALKI, [(5, -8), (7, -5), (6, -2), (9, 0)]),
    (KASI_SUORA, 3, HALKI, [(9, -3), (11, 0), (9, 3), (12, 5)]),
    (KASI_ALAS, 3, HALKI, [(4, 2), (7, 4), (5, 7)]),
    (PAA, 3, HALKI, [(-5, -6), (-8, -3), (-6, 0), (-9, 2)]),
    (PAA, 3, HALKI, [(4, -14), (2, -11), (5, -8), (3, -4), (6, -1)]),
    (PAA, 3, HALKI, [(12, -20), (10, -23), (12, -26)]),
    (PAA, 3, HALKI, [(-22, 6), (-20, 10), (-23, 13), (-20, 16)]),
    (PAA, 3, POIS, [(-43, -14), (-37, -11), (-34, -7), (-36, -4), (-34, -1), (-38, 1), (-43, 2)]),
    (PAA, 3, POIS, [(-36, 18), (-32, 16), (-28, 20), (-31, 25), (-38, 25)]),
    (PAA, 3, POIS, [(29, -31), (35, -31), (35, -26), (32, -25), (30, -27)]),
    (KYLJET, 3, POIS, [(-13, -7), (-9, -7), (-10, -4), (-8, 0), (-14, 0), (-12, -4)]),
    (KYLJET, 3, POIS, [(10, -8), (18, -10), (24, -12), (27, -8), (17, -4), (16, 0), (10, 0), (12, -4)]),
    (KYLJET, 3, POIS, [(22, -13), (32, -14), (32, 8), (25, 8), (23, 4), (25, 1), (22, -3), (24, -8)]),
    (KYLJET, 3, POIS, [(-33, -8), (-28, -10), (-27, -6), (-29, -4), (-33, -4)]),
    (HANTA, 3, POIS, [(-33, 14), (-16, 14), (-16, 31), (-33, 31)]),
    (HANTA, 3, POIS, [(37, 3), (47, 3), (47, 16), (40, 17), (38, 14), (40, 11), (37, 8)]),
    (HANTA, 3, HALKI, [(28, 12), (30, 15), (27, 18), (29, 21)]),
    (HANTA, 3, HALKI, [(2, 19), (4, 22), (2, 25), (5, 28)]),
    (NISKA, 3, HALKI, [(5, -5), (3, -2), (6, 1), (4, 5)]),
    # --- 4 ja 5: lentävä pää
    (PAA, 4, HALKI, [(-19, 7), (-15, 10), (-17, 13), (-13, 16)]),
    (PAA, 4, HALKI, [(9, -10), (12, -8), (10, -5)]),
    (PAA, 4, HALKI, [(16, -31), (17, -28), (15, -25)]),
    (PAA, 4, POIS, [(-9, -26), (-1, -26), (-3, -22), (-6, -20), (-8, -22)]),
    (PAA, 4, POIS, [(10, 23), (20, 23), (20, 31), (12, 31), (9, 28), (12, 26)]),
    (PAA, 4, POIS, [(-43, 2), (-39, 3), (-37, 8), (-39, 13), (-43, 13)]),
    (PAA, 5, HALKI, [(-24, -14), (-22, -11), (-24, -8)]),
    (PAA, 5, HALKI, [(-14, 17), (-11, 21), (-14, 24), (-10, 28)]),
    (PAA, 5, POIS, [(-43, -16), (-27, -16), (-28, -11), (-31, -8), (-29, -5), (-33, -3), (-43, 2)]),
    (PAA, 5, POIS, [(-43, 12), (-37, 13), (-35, 17), (-37, 25), (-43, 25)]),
    (PAA, 5, POIS, [(26, -31), (35, -31), (35, -15), (31, -15), (29, -19), (31, -22), (27, -25)]),
    (PAA, 5, POIS, [(3, -10), (8, -11), (7, -7), (4, -5), (2, -7)]),
]


def viiva(pisteet):
    """Murtoviivan pikselit."""
    tulos = set()
    for (x0, y0), (x1, y1) in zip(pisteet, pisteet[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        tulos |= {(x0 + (2 * k * (x1 - x0) + n) // (2 * n), y0 + (2 * k * (y1 - y0) + n) // (2 * n)) for k in range(n + 1)}
    return tulos


def monikulmio(pisteet):
    """Monikulmion pikselit reunoineen."""
    ylin, alin = min(y for _, y in pisteet), max(y for _, y in pisteet)
    tulos = viiva([*pisteet, pisteet[0]])
    for y in range(ylin, alin + 1):
        leikkaukset = sorted(x0 + (y + 0.5 - y0) * (x1 - x0) / (y1 - y0)
                             for (x0, y0), (x1, y1) in zip(pisteet, [*pisteet[1:], pisteet[0]]) if min(y0, y1) <= y < max(y0, y1))
        for a, b in zip(leikkaukset[::2], leikkaukset[1::2]):
            tulos |= {(x, y) for x in range(round(a), round(b) + 1)}
    return tulos


def naapurit(pikselit):
    return {(x + dx, y + dy) for x, y in pikselit for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - pikselit


def osan_kuva(osa, vaihe):
    """Osan muuttuvat pikselit vaiheessa: {(x, y): 1 halkeama, 2 reuna, 3 poissa}."""
    omat = [(laji, pisteet) for o, v, laji, pisteet in PIIRROS if o == osa and v <= vaihe]
    halki = set().union(*(viiva(p) for laji, p in omat if laji == HALKI))
    pois = set().union(*(monikulmio(p) for laji, p in omat if laji == POIS))
    varjo = {(x + 1, y) for x, y in halki}
    return dict.fromkeys(varjo | naapurit(pois), 2) | dict.fromkeys(halki, 1) | dict.fromkeys(pois, 3)


def spritet(rom, symbolit, osa):
    """Osan spritet: (leveys, x, y, ylösalaisin, peilattu, laatta)."""
    kohta = tiedostokohta(symbolit[f"Spritemap_CrocomireCorpse_{osa}"])
    for k in range(kohta + 2, kohta + 2 + 5 * int.from_bytes(rom[kohta:kohta + 2], "little"), 5):
        x, y, a = int.from_bytes(rom[k:k + 2], "little"), rom[k + 2], int.from_bytes(rom[k + 3:k + 5], "little")
        yield 16 if x >> 15 else 8, (x & 0x1FF) - 2 * (x & 0x100), y - 2 * (y & 0x80), a >> 15, a >> 14 & 1, a & 0x1FF


def laatan_paikat(laatta):
    """Laatan paikka tiedostossa Tiles_Crocomire ja näytönohjaimella."""
    lahde = {0x0E: 0x200, 0x0F: 0x400, 0x10: 0x600, 0x11: 0x800}.get(laatta >> 4)
    if lahde is None:
        lahde = laatta - 0x160 + 0x130 if laatta < 0x1A0 else laatta - 0x1A0 + 0xD0
        lahde = lahde * 32 & ~0x1FF | (laatta & 15) * 32
    else:
        lahde += (laatta & 15) * 32
    return lahde, 0x6000 + laatta * 16


def maskit(rom, symbolit, vaihe):
    """{laatta: 64 pikselin lista}, kertyvä vaiheeseen asti."""
    tulos = {}
    for osa in sorted({o for o, *_ in PIIRROS}):
        kuva = osan_kuva(osa, vaihe)
        for leveys, x, y, ylos, peili, laatta in spritet(rom, symbolit, osa):
            for (px, py), arvo in kuva.items():
                sx, sy = px - x, py - y
                if 0 <= sx < leveys and 0 <= sy < leveys:
                    sx, sy = leveys - 1 - sx if peili else sx, leveys - 1 - sy if ylos else sy
                    ruudut = tulos.setdefault(laatta + (sx >> 3) + 16 * (sy >> 3), [0] * 64)
                    kohta = (sy & 7) * 8 + (sx & 7)
                    ruudut[kohta] = max(ruudut[kohta], arvo)
    return tulos


def kaannetyt(rom, symbolit):
    """Pään laatat käännettyinä 90 astetta: {laatta: käännetyn laatan numero}. 16x16-osan sisällä laatat kiertyvät."""
    tulos = {}
    for leveys, _, _, _, _, laatta in spritet(rom, symbolit, PAA):
        for lahde, kohde in ((0x10, 0), (0, 1), (0x11, 0x10), (1, 0x11)) if leveys == 16 else ((0, 0),):
            tulos[laatta + lahde] = laatta + kohde - 0x40
    return tulos


def data(rom, symbolit):
    listat, edellinen = [], {}
    kierto = kaannetyt(rom, symbolit)
    for vaihe, lentava in ((1, False), (2, False), (3, False), (3, True), (4, True), (5, True)):
        nyt = maskit(rom, symbolit, vaihe)
        lista = b""
        if lentava and vaihe == 3:              # kaikki tähän asti haljenneet pään laatat käännetään
            nyt = {laatta: ruudut for laatta, ruudut in nyt.items() if laatta in kierto}
            edellinen = {}
        for laatta in sorted(nyt):
            if nyt[laatta] == edellinen.get(laatta, [0] * 64) or lentava and laatta not in kierto:
                continue
            kaannetty = 0x6000 + kierto[laatta] * 16 if lentava else 0
            lista += b"".join(n.to_bytes(2, "little") for n in (*laatan_paikat(laatta), kaannetty))
            for rivi in range(8):
                ruudut = nyt[laatta][rivi * 8:rivi * 8 + 8]
                lista += bytes(sum((arvo >> bitti & 1) << 7 - x for x, arvo in enumerate(ruudut)) for bitti in (0, 1))
        listat.append(lista + b"\xff\xff")
        edellinen = nyt
    return listat


def main():
    from rakenna import lue_symbolit
    jasennin = argparse.ArgumentParser()
    for nimi in ("--rom", "--sym", "--ulos"):
        jasennin.add_argument(nimi, required=True, type=Path)
    valinnat = jasennin.parse_args()
    for vaihe, lista in enumerate(data(valinnat.rom.read_bytes(), lue_symbolit(valinnat.sym)), 1):
        (valinnat.ulos / f"luuranko{vaihe}.bin").write_bytes(lista)


if __name__ == "__main__":
    main()
