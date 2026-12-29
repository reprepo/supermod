"""G-Moden mallisuoritukset. Käyttö: testit/mallitekija.py"""


def aktivoi_ja_heraa(n, hold=27):
    """Aktivoi G-Mode 3 ruudun ikkunassa kynnyksellä ja odota Ripperin herättävän vapaan liikkeen."""
    n.kunnes(lambda: n.x >= 162, "oikea")
    n.aja(2, "b")
    n.aja(hold, "b")
    n.kunnes(lambda: n.lue("GM_Tila") == 3, enintaan=250)


def taso_1(n):
    aktivoi_ja_heraa(n)
    n.kunnes(lambda: n.x >= 490, "oikea", enintaan=250)
    n.aja(10)


def taso_2(n):
    aktivoi_ja_heraa(n)
    n.kunnes(lambda: n.x >= 535, "oikea", enintaan=550)
    n.aja(22, "oikea", "a")
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)


def taso_3(n):
    aktivoi_ja_heraa(n)
    n.kunnes(lambda: n.x >= 774, "oikea", enintaan=700)
    n.aja(22, "oikea", "a")
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)
