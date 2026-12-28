"""Temporary bluen mallisuoritukset. Käyttö: testit/mallitekija.py"""
from shortcharge import lataa

TAHTAYS = "r"                       # tähtäysnappi on pohjassa aina, kun Samus ei ole pallona


def sininen(n):
    return n.lue("SamusBoostTimer") >> 8 == 4


def kyykky(n):
    """Täydestä vauhdista kyykkyyn tähtäysnappi pohjassa. Odottaa, että shinespark-lataus sammuu."""
    n.aja(6, TAHTAYS, "alas")
    n.kunnes(lambda: n.lue("SpecialPaletteTimer") == 0, TAHTAYS)
    n.aja(2, TAHTAYS)


def linkki(n, lattia, eteen=20, ylos=0):
    """Sininen hyppy eteenpäin, pallo ilmassa ja avaus kyykkyyn lattian rivillä lattia. eteen = ruutuja ennen palloa,
    ylos = ruutuja suoraan ylös ennen niitä (askelman vieressä)."""
    n.aja(ylos, "a", TAHTAYS)
    n.aja(eteen, "a", TAHTAYS, "oikea")
    n.aja(3, "a", "alas")
    n.aja(3, "a")
    n.aja(3, "a", "alas")
    n.kunnes(lambda: n.lue("SamusYDirection") == 2 and n.y >= 16 * lattia - 27, "oikea")
    n.aja(4, "oikea", "ylos", TAHTAYS)
    n.aja(16, TAHTAYS)


def hyppy_lapi(n, y):
    """Sininen hyppy oikealle speed blockien läpi hyllylle, jolla seisovan Samuksen korkeus on y."""
    n.kunnes(lambda: n.y <= y and n.liike in (0, 1), "oikea", "a", TAHTAYS, enintaan=120)


def hyppy_kahdesti(n, *suunta, siirto=0):
    """Sininen hyppy rikkoo speed blockit, ja heti laskeutumisen jälkeen tavallinen hyppy vie samasta aukosta hyllylle ja maaliin.
    siirto = askeleet hyppyjen välissä pikseleinä. Palauttaa, pääsikö Samus maaliin."""
    n.aja(90, "a", TAHTAYS, *suunta)
    n.aja(25)
    x = n.x + siirto
    n.kunnes(lambda: abs(n.x - x) <= 2, "oikea" if siirto > 0 else "vasen", enintaan=60)
    n.aja(8)
    n.aja(34, "a")
    n.aja(25, "oikea", "a")
    for _ in range(175):
        if n.maalissa:
            break
        n.aja(1, "oikea")
    return n.maalissa


def taso_1(n):
    n.kunnes(lambda: sininen(n), "oikea", "b")
    kyykky(n)
    for _ in range(3):
        linkki(n, 27)
    n.aja(30, TAHTAYS)


def taso_2(n):
    n.kunnes(lambda: sininen(n), "oikea", "b")
    n.kunnes(lambda: n.x >= 620, "oikea", "b")
    kyykky(n)
    hyppy_kahdesti(n)


def taso_3(n):
    n.kunnes(lambda: sininen(n), "oikea", "b")
    n.kunnes(lambda: n.x >= 628, "oikea", "b")
    kyykky(n)
    linkki(n, 26)
    hyppy_kahdesti(n, "oikea")


def taso_4(n):
    n.kunnes(lambda: sininen(n), "oikea", "b")
    n.kunnes(lambda: n.x >= 665, "oikea", "b")
    kyykky(n)
    for _ in range(3):
        linkki(n, 27)
    hyppy_lapi(n, 331)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    lataa(n, 6)
    n.kunnes(lambda: n.x >= 430, "oikea", "b")
    kyykky(n)
    for _ in range(2):
        linkki(n, 43)
    hyppy_lapi(n, 587)
    n.kunnes(lambda: n.x >= 824, "oikea")
    n.aja(1, "oikea", "a")
    for suunta in ("oikea", "vasen", "oikea"):
        n.seinahyppy(suunta)
    n.kunnes(lambda: n.maalissa, "oikea", "a")
