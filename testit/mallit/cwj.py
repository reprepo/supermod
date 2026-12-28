"""Continuous wall jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mockball import juokse, mockball


def vapaa(n):
    """Potku onnistuu nyt: hyppynappi irti kaksi ruutua ja uudestaan pohjaan. Epäonnistunut kokeilu perutaan."""
    tila = n.tallenna()
    n.aja(2, "oikea")
    n.aja(2, "oikea", "a")
    onnistui = n.liike == 0x14
    n.lataa(tila)
    return onnistui


def potku(n, pilari, myohassa=0):
    """Pyörivä lento pilarin yli hyppynappi pohjassa. Potku ikkunan ruudulla myohassa (0 = ensimmäinen)."""
    n.kunnes(lambda: n.x >= pilari - 4, "oikea", "a")
    n.kunnes(lambda: vapaa(n), "oikea", "a")
    n.aja(myohassa, "oikea", "a")
    n.aja(2, "oikea")
    n.aja(2, "oikea", "a")


def seinaan(n):
    """Kiinni vasemmalla olevaan seinään tai askelmaan ja kasvot oikealle."""
    n.aja(24, "vasen")
    n.aja(10)
    n.kunnes(lambda: n.lue("PoseXDirection") & 0xFF == 8, "oikea")
    n.aja(10)


def alkuun(n):
    """Alusta askelmalta alas ja sen viereen."""
    n.kunnes(lambda: n.x >= 168, "oikea")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)
    seinaan(n)


def hyppy(n, seina, pilarit):
    """Seinän vierestä vauhtia muutama pikseli ja hyppy. pilarit: [(oikea reuna, potkun ruutu)]."""
    n.kunnes(lambda: n.x >= seina + 10, "oikea")
    n.aja(4, "oikea", "a")
    for pilari, myohassa in pilarit:
        potku(n, pilari, myohassa)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "a")


def taso_1(n):
    alkuun(n)
    hyppy(n, 160, [(256, 2)])
    n.aja(30)


def taso_2(n):
    alkuun(n)
    hyppy(n, 160, [(256, 2)])
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    alkuun(n)
    hyppy(n, 160, [(240, 2)])
    n.kunnes(lambda: n.maalissa, "oikea")


def tunneliin(n, seina):
    """Laskeutumisen jälkeen pallona seinän ali ja sen toiselle puolelle kiinni seinään."""
    n.kunnes_pysahtyy("oikea")
    n.aja(4)
    n.aja(2, "alas")
    n.aja(6)
    n.aja(2, "alas")
    n.aja(6)
    n.kunnes(lambda: n.x >= seina + 12, "oikea")
    for _ in range(2):                          # pallosta kyykkyyn ja kyykystä seisomaan
        n.aja(2, "ylos")
        n.aja(10)
    seinaan(n)


def taso_4(n):
    alkuun(n)
    hyppy(n, 160, [(256, 2)])
    tunneliin(n, 448)
    hyppy(n, 448, [(528, 2)])
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    alkuun(n)
    hyppy(n, 160, [(240, 2)])
    tunneliin(n, 416)
    hyppy(n, 416, [(512, 2)])
    juokse(n, 690)
    mockball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")
