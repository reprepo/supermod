"""Spring Ball -hypyn mallisuoritukset. Käyttö: testit/mallitekija.py"""


def tila(n):
    return n.lue("GameState")


def kytke(n):
    """Tauolla: kohdistin alas Spring Balliin ja päälle. Start pohjassa sulkee tauon."""
    n.aja(8)
    n.aja(1, "alas")
    n.aja(5)
    n.aja(1, "a")
    n.aja(5)
    n.kunnes(lambda: tila(n) != 0xF, "start", enintaan=40)


def ilmahyppy(n, suunta=(), start=2, viive=0, pito=45):
    """Samus on juuri lähtenyt hyppyyn, hyppynappi pohjassa. Start heti, palloksi himmennyksen aikana ja hyppy, kun kuva palaa."""
    n.aja(start, *suunta, "a")
    n.aja(1, *suunta, "a", "start")
    n.aja(6, *suunta, "a")
    n.aja(2, "alas", "a")
    n.aja(2, "a")
    n.aja(2, "alas", "a")
    n.kunnes(lambda: tila(n) == 0xF, *suunta, "a", enintaan=60)
    kytke(n)
    n.aja(viive + 1)
    n.aja(pito, *suunta, "a")


def laskeudu(n, *napit):
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, *napit)


def nouse_seisomaan(n):
    n.aja(10)
    n.aja(6, "ylos")
    n.aja(12)


def taso_1(n):
    n.kunnes(lambda: n.x >= 130, "oikea")
    n.aja(12)
    n.aja(1, "a")
    ilmahyppy(n, pito=30)
    n.aja(14, "oikea", "a")
    laskeudu(n, "oikea")
    nouse_seisomaan(n)
    n.aja(30)


def taso_2(n):
    n.kunnes(lambda: n.x >= 230, "oikea")
    n.aja(12)
    n.aja(1, "a")
    ilmahyppy(n, pito=20)
    n.aja(25, "oikea", "a")
    laskeudu(n, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 260, "oikea")
    n.aja(12)
    n.aja(1, "a")
    ilmahyppy(n, viive=6, pito=30)
    n.aja(25, "oikea", "a")
    laskeudu(n, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    n.kunnes(lambda: n.x >= 225, "oikea", "b")
    n.aja(1, "oikea", "a")
    ilmahyppy(n, ("oikea",), viive=4, pito=30)
    laskeudu(n, "oikea")
    n.kunnes(lambda: n.x >= 31 * 16 + 8, "oikea")
    nouse_seisomaan(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    n.kunnes(lambda: n.x >= 150, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.aja(5, "a")                                               # pilarista irti, sen päällä on piikit
    ilmahyppy(n, ("oikea",), start=0, viive=4, pito=40)
    laskeudu(n, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")
