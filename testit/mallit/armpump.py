"""Arm pumpingin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def pumppaa(n, ehto, jakso, enintaan=400):
    """Juoksee ja painaa kulmanappia: puolet jaksosta pohjassa, puolet irti."""
    for ruutu in range(enintaan):
        if ehto():
            return
        n.aja(1, "oikea", "b", *(("r",) if ruutu % jakso < jakso // 2 else ()))
    raise TimeoutError(f"ei perillä: x {n.x}")


def taso_1(n):
    pumppaa(n, lambda: n.x >= 1100, 8)
    n.aja(30)


def taso_2(n):
    pumppaa(n, lambda: n.x >= 1076, 6)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=200)


def taso_3(n):
    pumppaa(n, lambda: n.x >= 1350, 4)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=200)
