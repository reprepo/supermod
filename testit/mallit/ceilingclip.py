"""Ceiling clipin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from xrayclimb import XRAY

KATTO = 9 * 16                          # katon alapinta kaikissa huoneissa


def rako(n):
    """Ripperin yläreunasta kattoon."""
    return n.lue("Enemy_YPosition") - 4 - KATTO


def lapi(n):
    """Jalat ovat katon päällä olevan lattian tasolla tai ylempänä."""
    return n.y + n.lue("SamusYRadius") <= KATTO - 16


def ripperille(n, ponnistus):
    """Kävelee ponnistuspaikkaan, hyppää voltilla Ripperin päälle ja kyykistyy."""
    n.kunnes(lambda: n.x >= ponnistus, "oikea")
    n.aja(8, "oikea", "a")
    keskella = n.lue("Enemy_XPosition") - 4
    for _ in range(60):
        n.aja(1, *() if n.x >= keskella else ("oikea",))
        if n.lue("CC_Paalla"):
            break
    n.aja(14)                           # laskeutumisen viimeisellä ruudulla painettu alas ei tehoa
    n.aja(4, "alas")
    n.aja(10)


def hyppaa(n):
    n.kunnes(lambda: lapi(n), "a", enintaan=30)
    n.aja(4, "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)


def takaisin(n, alku):
    """Tason 1 lautan vasemman reunan yli takaisin lattialle."""
    n.kunnes(lambda: n.x <= alku, "vasen", enintaan=400)
    n.aja(10)


def taso_1(n):
    ripperille(n, 246)
    hyppaa(n)
    n.aja(20)
    takaisin(n, 160)
    ripperille(n, 246)
    hyppaa(n)
    n.aja(40)


def jaadyta(n, kohta=35):
    """Odottaa ja ampuu niin, että Ripper jäätyy, kun rako on kohta."""
    n.kunnes(lambda: n.lue("CC_Suunta") == 1 and rako(n) == 31, enintaan=600)       # matkalla alas
    tila = n.tallenna()
    for viive in range(0, 80, 2):
        n.lataa(tila)
        n.aja(viive)
        n.aja(2, "x")
        for _ in range(40):
            n.aja(1)
            if n.lue("Enemy_freezeTimer"):
                break
        if n.lue("Enemy_freezeTimer") and rako(n) == kohta:
            return
    raise TimeoutError("Ripper ei jäätynyt oikealle korkeudelle")


def taso_2(n):
    n.kunnes(lambda: n.x >= 230, "oikea")
    n.aja(10)
    jaadyta(n)
    ripperille(n, n.lue("Enemy_XPosition") - 34)
    hyppaa(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def pallolla_ripperille(n):
    """Tason 3 hyllylle, palloksi ja tunnelin läpi Ripperin päälle."""
    n.aja(2, "select")
    n.kunnes(lambda: n.lue("SelectedHUDItem") == XRAY)
    n.kunnes(lambda: n.x >= 86, "oikea")
    n.aja(24, "a")
    n.kunnes(lambda: n.x >= 130, "oikea", "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)
    for _ in range(2):
        n.aja(3, "alas")
        n.aja(12)
    n.kunnes(lambda: n.x >= n.lue("Enemy_XPosition") - 6, "oikea")
    n.aja(20)


def nouse_xraylla(n):
    n.aja(3, "ylos")
    n.aja(14)
    n.aja(12, "b")
    n.aja(2, "vasen")
    n.aja(12)


def taso_3(n):
    pallolla_ripperille(n)
    nouse_xraylla(n)
    hyppaa(n)
    n.kunnes(lambda: n.maalissa, "oikea")
