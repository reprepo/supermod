"""Continuous wall jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def vapaa(n):
    """Potku onnistuu nyt: hyppynappi irti kaksi ruutua ja uudestaan pohjaan. Epäonnistunut kokeilu perutaan."""
    tila = n.tallenna()
    n.aja(2, "oikea")
    n.aja(2, "oikea", "a")
    onnistui = n.liike == 0x14
    n.lataa(tila)
    return onnistui


def hyppy(n, kohta, *napit):
    """Oikealle, kunnes Samus on kohdassa, ja pyörivä hyppy hyppynappi pohjassa. napit: ("b",) = juosten."""
    n.kunnes(lambda: n.x >= kohta, "oikea", *napit)
    n.aja(4, "oikea", "a", *napit)


def potku(n, pilari, *napit, myohassa=0):
    """Lento pilarin yli ja potku ikkunan ruudulla myohassa (0 = ensimmäinen). pilari = ylimmän portaan oikea reuna."""
    n.kunnes(lambda: n.x >= pilari - 4, "oikea", "a", *napit)
    n.kunnes(lambda: vapaa(n), "oikea", "a", *napit)
    n.aja(myohassa, "oikea", "a", *napit)
    n.aja(2, "oikea", *napit)
    n.aja(2, "oikea", "a", *napit)


def maahan(n, *napit):
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", *napit)


def rako(n, kohta, pilari, *napit):
    hyppy(n, kohta, *napit)
    potku(n, pilari, *napit)
    maahan(n, "a", *napit)


def taso_1(n):
    rako(n, 176, 272)
    n.aja(30)


def taso_2(n):
    rako(n, 176, 272)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    rako(n, 173, 272)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    rako(n, 173, 272)
    rako(n, 636, 736)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    """The Moat: askelman vierestä juosten."""
    n.kunnes(lambda: n.x >= 150, "oikea")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)
    n.aja(24, "vasen")
    n.aja(10)
    n.kunnes(lambda: n.lue("PoseXDirection") & 0xFF == 8, "oikea")
    n.aja(10)
    rako(n, 203, 400, "b")
    n.kunnes(lambda: n.maalissa, "oikea")
