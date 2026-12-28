"""Kagon mallisuoritukset. Käyttö: testit/mallitekija.py"""
OIKEALLE = "oikea", "b"
VASTAKKAINEN = {"vasen": "oikea", "oikea": "vasen"}


def osui(n):
    return n.lue("SamusKnockbackTimer") != 0


def ennen_osumaa(n, ruutuja, *napit):
    """Jatkaa samoilla napeilla ja jää niin monen ruudun päähän osumasta."""
    tila = n.tallenna()
    osuma = n.kunnes(lambda: osui(n), *napit, enintaan=400)
    n.lataa(tila)
    n.aja(osuma - ruutuja, *napit)


def kaannos(n, suunta="oikea", ruutuja=2):
    """Juoksee pesään ja kääntyy: osuma tulee käännöksen toisella ruudulla. Sitten sama suunta uudestaan."""
    ennen_osumaa(n, ruutuja, suunta, "b")
    n.aja(6, VASTAKKAINEN[suunta])


def pallo(n, ruutuja=3):
    """Ilmassa alas kahdesti niin, että pallo sulkeutuu osuessa."""
    ennen_osumaa(n, ruutuja, "oikea")
    n.aja(1, "alas")
    n.aja(2)
    n.aja(1, "alas")
    n.aja(30)


def vilkkuu(n):
    return n.lue("SamusInvincibilityTimer") != 0


def taso_1(n):
    kaannos(n)
    n.kunnes(lambda: n.x >= 520, *OIKEALLE, enintaan=400)
    n.aja(20)
    n.kunnes(lambda: not vilkkuu(n))
    kaannos(n, "vasen")
    n.kunnes(lambda: n.x <= 280, "vasen", "b", enintaan=400)
    n.aja(30)


def taso_2(n):
    kaannos(n)
    n.kunnes(lambda: n.maalissa, *OIKEALLE, enintaan=400)


def seisomaan(n):
    for _ in range(2):
        n.aja(2, "ylos")
        n.aja(12)


def korokkeelle(n):
    """Tason 3 ensimmäisen pesän jälkeen korokkeen reunalle odottamaan, että vilkkuminen loppuu."""
    n.kunnes(lambda: n.x >= 530, *OIKEALLE, enintaan=400)
    n.aja(20)
    n.aja(24, "a")
    n.kunnes(lambda: n.x >= 600, "oikea", "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)
    n.kunnes(lambda: n.x >= 735, "oikea")
    n.aja(14)
    n.kunnes(lambda: not vilkkuu(n))


def taso_3(n):
    kaannos(n)
    korokkeelle(n)
    pallo(n, 3)
    seisomaan(n)
    n.kunnes(lambda: n.maalissa, *OIKEALLE, enintaan=400)
