"""Corner jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def reunalle(n, reuna, aiemmin=2, juoksu=("b",)):
    """Juoksee eteenpäin, kunnes putoamiseen on aiemmin ruutua."""
    n.kunnes(lambda: n.x >= reuna - 24, "oikea", *juoksu, enintaan=400)
    alku, pituus = n.tallenna(), len(n.ruudut)
    n.kunnes(lambda: n.liike == 6, "oikea", *juoksu, enintaan=60)
    ruutuja = len(n.ruudut) - pituus
    n.lataa(alku)
    n.aja(ruutuja - aiemmin, "oikea", *juoksu)


def hyppy(n, reuna, aiemmin=2, kaannos=4, juoksu=("b",)):
    """Kääntyy juuri ennen putoamista ja hyppää, kun Samus on jo reunan ulkopuolella."""
    reunalle(n, reuna, aiemmin, juoksu)
    n.aja(kaannos, "vasen")
    n.aja(45, "oikea", "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.liike != 3, "oikea", enintaan=120)


def taso_1(n):
    hyppy(n, 496)
    n.aja(30)


def taso_2(n):
    hyppy(n, 496)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_3(n):
    hyppy(n, 496)
    hyppy(n, 784)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_4(n):
    for reuna in (496, 704, 912):
        hyppy(n, reuna)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)
