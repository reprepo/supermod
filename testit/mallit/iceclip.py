"""Ice clipin mallisuoritukset, X-Ray climbin tasot 6 ja 7. Käyttö: testit/mallitekija.py"""
from xrayclimb import XRAY, nouse

PINTA, YLAREUNA = 128, 20 * 16


def ripperin_reuna(n):
    """Pikseleinä seinän pinnasta sisään päin."""
    return n.lue("Enemy_XPosition") - 8 - PINTA


def sisaan(n):
    """Juoksee Ripperiin. Jos askel jää vajaaksi, peruuttaa ja yrittää uudestaan."""
    for _ in range(6):
        n.aja(30, "oikea", "b")
        n.aja(4)
        if n.lue("TGP_Kiinni"):
            return
        n.aja(10, "vasen")
    raise TimeoutError(f"Samus ei päässyt seinän sisään: x {n.x}")


def ylos(n):
    n.aja(2, "select")
    n.kunnes(lambda: n.lue("SelectedHUDItem") == XRAY)
    nouse(n, lambda: n.y <= YLAREUNA - 21)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_1(n):
    sisaan(n)
    ylos(n)


def taso_2(n):
    n.kunnes(lambda: n.x >= 90, "oikea")
    n.kunnes(lambda: ripperin_reuna(n) == 1, enintaan=600)
    n.aja(2, "x")
    n.kunnes(lambda: n.lue("Enemy_freezeTimer"), enintaan=30)
    sisaan(n)
    ylos(n)
