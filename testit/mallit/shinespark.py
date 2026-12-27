"""Shinesparkin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mockball import juokse, mockball, nouse


def lataa(n, suunta="oikea"):
    """Juoksee, kunnes Samus välkkyy, ja lataa."""
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 4, suunta, "b")
    n.aja(1, "alas")


def lenna(n, *suunta):
    """Hyppynappi ja sen kanssa suunta. Palaa, kun lento on loppunut."""
    n.aja(3)
    n.aja(6, "a")
    n.aja(30, "a", *suunta)
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)


def taso_1(n):
    lataa(n)
    n.aja(8)
    lenna(n, "ylos")
    n.kunnes(lambda: n.liike in (0, 1), enintaan=200)


def taso_2(n):
    juokse(n, 600)
    lataa(n)
    n.aja(8)
    lenna(n, "ylos")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    lataa(n)
    n.aja(8)
    lenna(n, "oikea")
    n.aja(20, "oikea")
    n.aja(5)
    n.kunnes(lambda: n.x >= 1212, "oikea", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea")
    juokse(n, 1400)
    lataa(n)
    n.aja(8)
    lenna(n, "r")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    juokse(n, 560)
    lataa(n)
    n.aja(30)
    n.kunnes(lambda: n.x >= 640, "oikea")
    lenna(n, "ylos")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    lataa(n)
    n.aja(14)
    juokse(n, 735)
    mockball(n)
    n.kunnes(lambda: n.x >= 1020, "oikea", "b")
    nouse(n)
    n.aja(4)
    lenna(n, "ylos")
    n.kunnes(lambda: n.maalissa, "oikea")
