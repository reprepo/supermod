"""Yhden seinän wall jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
import importlib.util
from pathlib import Path

_maaritys = importlib.util.spec_from_file_location("malli_mockball", Path(__file__).with_name("mockball.py"))
_mockball = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(_mockball)


def kiipea(n, hyppyja, pois=14):
    """Hyppy seinään ja siitä monta seinähyppyä. Jokaisen jälkeen ohjataan pois ja sitten takaisin."""
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    for _ in range(hyppyja - 1):
        n.aja(pois, "vasen", "a")
        n.seinahyppy("oikea")


def reunalle(n):
    """Viimeisestä hypystä seinän päälle."""
    n.aja(8, "vasen", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", "a")


def taso_1(n):
    n.kunnes(lambda: n.x >= 250, "oikea")
    kiipea(n, 2)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "vasen")
    n.kunnes(lambda: n.x >= 250, "oikea")
    kiipea(n, 5)
    reunalle(n)
    n.aja(30)


def taso_2(n):
    n.kunnes(lambda: n.x >= 250, "oikea")
    kiipea(n, 2)
    reunalle(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 250, "oikea")
    kiipea(n, 4)
    reunalle(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    n.kunnes(lambda: n.x >= 180, "oikea", "b")
    kiipea(n, 5)
    reunalle(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    n.kunnes(lambda: n.x >= 180, "oikea", "b")
    kiipea(n, 3)
    reunalle(n)
    n.kunnes(lambda: n.x <= 332, "vasen")
    _mockball.juokse(n, 490)
    _mockball.mockball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")
