"""Superjumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mallit.xmode import pommi_xmode


def superjump(n, pito=33):
    """Lataa speed booster, mene pommi-X-Modeen, aloita pystyspark ja irrota B lennon aikana."""
    n.aja(120, "oikea", "b")
    n.aja(2, "alas")
    n.aja(4)
    pommi_xmode(n)
    n.aja(2, "b", "a")
    n.aja(pito, "b")
    n.aja(20)


def taso_1(n):
    superjump(n)
    n.aja(65)
    n.aja(25, "oikea")


def taso_2(n):
    superjump(n)
    n.kunnes(lambda: n.maalissa, "oikea")
