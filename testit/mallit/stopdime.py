"""Stop on a dimen mallisuoritukset. Käyttö: testit/mallitekija.py"""


def pysahdy(n, x, *napit):
    """Juoksee ja irrottaa suunnan kohdassa x. Napit ovat pohjassa heti irrotuksesta."""
    n.kunnes(lambda: n.x >= x, "oikea", "b", enintaan=400)
    n.aja(20, *(napit or ("r",)))
    n.aja(4)


def taso_1(n):
    for x in (300, 560):
        pysahdy(n, x)
    n.aja(30)


def taso_2(n):
    pysahdy(n, 604)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_3(n):
    for x in (325, 565, 805):
        pysahdy(n, x)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)
