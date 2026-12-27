"""Wall jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mockball import juokse, mockball, nouse
from shinespark import lataa, lenna


def taso_1(n):
    """Kapean kuilun pohjalta seinien välissä ylös ja takaisin alas."""
    n.kunnes(lambda: n.x >= 104, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", "a")
    n.aja(30)


def taso_2(n):
    n.kunnes(lambda: n.x >= 136, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")


def taso_3(n):
    n.kunnes(lambda: n.x >= 136, "oikea")
    n.aja(1, "oikea", "a")
    for suunta in ("oikea", "vasen", "oikea", "vasen", "oikea"):
        n.seinahyppy(suunta)
    n.kunnes(lambda: n.liike in (0, 1), "vasen", "a")       # vasemmalle reunalle ja siitä kuilun yli
    n.kunnes(lambda: n.x >= 104, "oikea")
    n.aja(20, "oikea", "a")
    n.kunnes(lambda: n.maalissa, "oikea", "a")


def taso_4(n):
    n.kunnes(lambda: n.x >= 150, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")


def taso_5(n):
    juokse(n, 210)
    mockball(n)
    n.kunnes(lambda: n.x >= 458, "oikea", "b")
    nouse(n)
    n.kunnes(lambda: n.x >= 488, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.x >= 540 and n.liike in (0, 1), "oikea", "a")
    lataa(n)
    n.aja(8)
    n.kunnes(lambda: n.x >= 1125, "oikea")
    lenna(n, "ylos")
    n.kunnes(lambda: n.maalissa, "oikea")
