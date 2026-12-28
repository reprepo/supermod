"""Hero shotin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def juoksulaukaus(n, x, taulu=lambda n: n.lue("TGP_Taulut")):
    """Juoksee, ampuu kohdassa x ja jatkaa juoksua, kunnes laukaus osuu."""
    n.kunnes(lambda: n.x >= x, "oikea", "b", enintaan=400)
    n.aja(2, "oikea", "b", "x")
    n.kunnes(lambda: taulu(n), "oikea", "b", enintaan=120)


def taso_1(n):
    juoksulaukaus(n, 290)
    n.aja(50)
    n.kunnes(lambda: n.x <= 200, "vasen", "b", enintaan=400)
    n.aja(20)
    juoksulaukaus(n, 290)
    n.aja(40)


def taso_2(n):
    juoksulaukaus(n, 215)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_3(n):
    juoksulaukaus(n, 300)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_4(n):
    n.kunnes(lambda: n.x >= 164, "oikea", enintaan=200)
    n.kunnes(lambda: n.y > 440, "alas", enintaan=300)
    n.aja(2, "alas", "x")
    n.kunnes(lambda: n.lue("TGP_Taulut"), "alas", enintaan=120)
    n.aja(40)
    n.kunnes(lambda: n.maalissa, "vasen", enintaan=300)
