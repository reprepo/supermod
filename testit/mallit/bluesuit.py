"""Blue suitin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from crystalspark import lataus_ja_temppu

VAALEA = 9 * 16 + 8                     # lattia, jolta puvun saa


def pue(n, x=VAALEA):
    """Kävelee vaalealle lattialle. Puku tulee ilman pysähdystä, kunhan juoksunappi on irti."""
    n.kunnes(lambda: n.x >= x, "oikea")
    n.aja(6)


def kavele(n, x, enintaan=600):
    n.kunnes(lambda: n.x >= x, "oikea", enintaan=enintaan)


def nouse_lentoon(n):
    """Kyykky lataa puvun ansiosta ilman juoksua, ja hyppy ylös lähettää lennon."""
    n.aja(8)
    n.aja(2, "alas")
    n.aja(10)
    n.aja(6, "a")
    n.aja(30, "a", "ylos")
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)


def taso_1(n):
    pue(n)
    kavele(n, 40 * 16)
    n.aja(30)


def taso_2(n):
    pue(n)
    kavele(n, 23 * 16)
    n.kunnes(lambda: n.y < 23 * 16 and n.liike in (0, 1), "oikea", "a", enintaan=120)
    kavele(n, 39 * 16)
    n.kunnes(lambda: n.x > 46 * 16 + 8, "oikea", "a", enintaan=120)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_3(n):
    pue(n)
    kavele(n, 42 * 16 + 8)
    nouse_lentoon(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_4(n):
    lataus_ja_temppu(n, 432)
    kavele(n, 45 * 16)
    n.kunnes(lambda: n.x > 52 * 16 + 8, "oikea", "a", enintaan=120)
    kavele(n, 68 * 16)
    nouse_lentoon(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
