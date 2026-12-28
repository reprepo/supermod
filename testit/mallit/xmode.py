"""X-Moden mallisuoritukset. Käyttö: testit/mallitekija.py"""

XRAY = 5


def valitse_xray(n):
    while n.lue("SelectedHUDItem") != XRAY:
        n.aja(2, "select")
        n.aja(2)


def pommi_xmode(n):
    """Laskee pommin, avaa pallon, astuu hieman oikealle ja kävelee takaisin räjähdykseen X-Ray + juoksu pohjassa."""
    valitse_xray(n)
    n.aja(2, "alas")
    n.aja(4)
    n.aja(2, "alas")
    n.kunnes(lambda: n.liike == 4)
    n.aja(2, "x")
    n.aja(2, "ylos")
    n.kunnes(lambda: n.liike == 5)
    n.aja(1)
    n.aja(2, "ylos")
    n.kunnes(lambda: n.liike == 0)
    n.aja(10, "oikea")
    n.aja(1, "vasen")
    n.aja(22)
    n.aja(5, "vasen")
    n.aja(1, "vasen", "b")
    n.aja(3, "b")


def taso_1(n):
    n.kunnes(lambda: n.x >= 13 * 16, "oikea")
    n.aja(6)
    pommi_xmode(n)
    n.aja(30, "b")
    n.aja(20)


def taso_2(n):
    n.kunnes(lambda: n.x >= 13 * 16, "oikea")
    n.aja(6)
    pommi_xmode(n)
    n.aja(15, "b")
    n.aja(8)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    # Lataa speed booster suoralla ja talleta spark kyykyllä
    n.aja(120, "oikea", "b")
    n.aja(2, "alas")
    n.aja(4)
    # Pommi-X-Mode spark tallessa -> pystyspark X-Modessa -> irrota B ennen kattoa -> blue suit
    pommi_xmode(n)
    n.aja(2, "b", "a")
    n.aja(27, "b")
    n.aja(10)
    # Blue suit rikkoo vauhtilohkot kävellen
    n.kunnes(lambda: n.maalissa, "oikea")
