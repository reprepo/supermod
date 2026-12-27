"""Murder beamin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle

TAUKO, KAIKKI = 0xF, 0x100F


def ammu(n, x):
    """Kävelee paikkaan x, kääntyy vasemmalle ja ampuu täydellä latauksella."""
    paikalle(n, x + 8)
    n.kunnes(lambda: n.x <= x + 3, "vasen", enintaan=60)
    n.aja(6)
    n.aja(66, "x")
    n.aja(2)
    n.kunnes(lambda: n.lue("MU_Aika") == 0, enintaan=60)
    n.aja(6)


def kytke_sateet(n):
    """Tauko, kohdistin saappaisiin ja vasen + A samalla ruudulla."""
    n.kunnes(lambda: n.lue("GameState") == TAUKO, "start", enintaan=60)
    n.aja(40)
    n.aja(3, "oikea")
    n.aja(20)
    n.aja(3, "vasen", "a")
    n.aja(40)
    if n.lue("EquippedBeams") & KAIKKI != KAIKKI:
        raise TimeoutError("säteet eivät tulleet päälle")
    n.kunnes(lambda: n.lue("GameState") != TAUKO, "start", enintaan=60)
    n.kunnes(lambda: n.lue("GameState") == 8)
    n.aja(10)


def taso_1(n):
    n.kunnes(lambda: n.x >= 100, "oikea")
    for _ in range(2):
        ammu(n, 130)


def taso_2(n):
    n.kunnes(lambda: n.x >= 90, "oikea")
    kytke_sateet(n)
    ammu(n, 110)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 90, "oikea")
    for x in (252, 180, 284):
        ammu(n, x)
    n.kunnes(lambda: n.maalissa, "oikea")
