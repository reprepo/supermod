"""SPEED-sivun lopputason mallisuoritukset osittain. Käyttö: testit/mallitekija.py"""
from shinespark import lenna
from shortcharge import lataa

KUILU = 56 * 16                # kahden laatan kuilun vasen reuna: Samus liukuu vielä keskelle


def taso_1(n):
    """Laskeutuminen katkaisee vauhdin, joten lataus otetaan talteen jo ennen laavaa."""
    lataa(n, 3)
    n.kunnes(lambda: n.x >= 390, "oikea", "b")
    n.aja(8, "alas")
    n.aja(4, "ylos")
    n.kunnes(lambda: n.x >= 590, "oikea", "b")
    n.aja(20, "oikea", "b", "a")
    n.kunnes(lambda: n.x >= KUILU, "oikea")
    lenna(n, "ylos")
    n.kunnes(lambda: n.maalissa, "oikea")
