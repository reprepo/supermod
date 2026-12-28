"""Wrap-around shotin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle


def laukaus(n, x):
    """Seisoo kohdassa x, tähtää ylös oikealle ja ampuu huoneen reunan yli."""
    paikalle(n, x)
    n.aja(2, "oikea")
    n.aja(8, "r")
    n.aja(2, "r", "x")


def alas(n):
    n.kunnes(lambda: n.x > 185, "oikea")
    n.kunnes(lambda: n.y > 400 and n.liike in (0, 1), enintaan=200)
    n.aja(6)


def osu(n, x, bitti):
    laukaus(n, x)
    n.kunnes(lambda: n.lue("TGP_Taulut") & bitti, "r", enintaan=60)


def taso_1(n):
    alas(n)
    for x, bitti in ((200, 1), (152, 2), (136, 4)):
        osu(n, x, bitti)
        n.aja(20)
    n.aja(40)


def taso_2(n):
    alas(n)
    osu(n, 152, 1)
    n.aja(30)
    n.kunnes(lambda: n.maalissa, "vasen", enintaan=300)


def taso_3(n):
    alas(n)
    for x, bitti in ((200, 1), (156, 2), (136, 4)):
        osu(n, x, bitti)
    n.kunnes(lambda: n.maalissa, "vasen", enintaan=300)
