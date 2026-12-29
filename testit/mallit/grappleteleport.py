"""Grapple Teleportin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def teleporttaa(n):
    """Tartu palikkaan ja heilahda X pohjassa seinään -> aito bank_9B Grapple Teleport seinän läpi."""
    n.kunnes(lambda: n.x >= 230, "oikea")
    n.aja(8)
    n.aja(3, "r")
    n.aja(25, "r", "x")
    n.aja(6, "x", "oikea")
    n.aja(10)


def taso_1(n):
    teleporttaa(n)
    n.aja(15, "oikea")


def taso_2(n):
    teleporttaa(n)
    n.kunnes(lambda: n.maalissa, "oikea")
