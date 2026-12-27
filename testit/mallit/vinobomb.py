"""Vinon bomb jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def palloksi(n):
    n.aja(6, "alas")
    n.aja(4)
    n.aja(6, "alas")
    n.aja(12)


def suunta_annettu(n):
    return n.lue("BombJumpDirection") & 0xFF


def vino(n, bombi_x, vieri=2):
    """Pommi kohtaan bombi_x, pieni vierähdys oikealle ja työnnön jälkeen oikea pohjassa, kunnes pallo on taas maassa."""
    n.kunnes(lambda: n.x >= bombi_x - 14, "oikea")
    n.aja(6)
    while n.x < bombi_x:
        n.aja(1, "oikea")
        n.aja(3)
    n.aja(1, "x")
    n.aja(vieri, "oikea")
    n.kunnes(lambda: suunta_annettu(n) == 3)
    n.kunnes(lambda: n.lue("SamusYDirection") == 2, "oikea")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")


def taso_1(n):
    n.aja(40, "oikea")
    n.aja(10)
    palloksi(n)
    vino(n, n.x)
    vino(n, 21 * 16 - 5)
    n.aja(40)


def taso_2(n):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    vino(n, 15 * 16 - 5)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    for reuna in (13, 24, 35):
        vino(n, reuna * 16 - 5)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    for reuna in (13, 25, 35):
        vino(n, reuna * 16 - 5)
    n.kunnes(lambda: n.maalissa, "oikea")


def suoraan(n, x):
    """Pommi suoraan alle ja huipulla oikealle solaan."""
    n.kunnes(lambda: n.x >= x - 8, "oikea")
    n.aja(8)
    n.aja(1, "x")
    n.kunnes(lambda: suunta_annettu(n) == 2)
    lattia = n.y
    n.kunnes(lambda: n.y <= lattia - 33)
    n.kunnes(lambda: n.x >= x + 16, "oikea")


def taso_5(n):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    vino(n, 13 * 16 - 5)
    suoraan(n, 25 * 16 - 5)
    suoraan(n, 31 * 16 - 5)
    n.kunnes(lambda: n.x >= 33 * 16 + 5, "oikea")
    n.aja(12)
    n.aja(6, "ylos")
    n.aja(4)
    n.aja(6, "ylos")
    n.aja(10)
    n.kunnes(lambda: n.x <= 33 * 16 + 7, "vasen")
    n.aja(8, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", "a")
    n.kunnes(lambda: n.maalissa, "oikea")
