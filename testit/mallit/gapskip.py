"""Gap skipin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def yli(n, vasen, oikea, viive=2, pito=14):
    """Juoksee raon vasemmalta reunalta: alas viive ruutua irtoamisen jälkeen, ja eteen, kun pito on ohi."""
    n.kunnes(lambda: n.x >= vasen - 20, "oikea", "b", enintaan=400)
    n.kunnes(lambda: n.liike == 6, "oikea", "b", enintaan=30)
    n.aja(viive, "oikea", "b")
    n.aja(pito, "alas", "b")
    n.kunnes(lambda: n.x >= oikea + 8 and n.lue("SamusYDirection") == 0, "oikea", "b", enintaan=40)


def taso_1(n):
    yli(n, 416, 448, pito=10)
    yli(n, 592, 624, pito=10)
    n.aja(30, "oikea", "b")


def taso_2(n):
    yli(n, 416, 448, pito=10)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_3(n):
    yli(n, 416, 448, pito=8)
    yli(n, 560, 592, pito=10)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_4(n):
    yli(n, 416, 448, pito=10)
    yli(n, 624, 688)
    yli(n, 864, 896, pito=10)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)
