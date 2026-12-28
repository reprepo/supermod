"""Bounce ballin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def pomppu(n, reuna, hyppy=20):
    """Juoksee altaan reunalle ja hyppää. Hyppynappi pysyy pohjassa muodonmuutoksen yli, ja pallo pomppaa vedessä."""
    n.kunnes(lambda: n.x >= reuna, "oikea", "b", enintaan=600)
    n.aja(hyppy, "oikea", "b", "a")
    n.aja(3, "alas", "b", "a")
    n.aja(3, "b", "a")
    n.aja(3, "alas", "b", "a")
    n.kunnes(lambda: n.lue("MorphBallBounceState") == 1, "oikea", "b", "a", enintaan=150)
    n.kunnes(lambda: n.lue("MorphBallBounceState") == 0, "oikea", "b", enintaan=150)


def seisomaan(n):
    for _ in range(2):
        n.aja(2, "ylos")
        n.aja(16)


def ylos(n, askel):
    """Altaan oikeasta päästä portaan kautta kuivalle."""
    n.kunnes(lambda: n.x >= askel - 30, "oikea", enintaan=400)
    for _ in range(3):
        n.aja(30, "oikea", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=200)
        if n.y < 26 * 16 - 10:
            return
    raise TimeoutError(f"ei noussut altaasta: x {n.x}, y {n.y}")


def taso_1(n):
    pomppu(n, 440)
    n.aja(40)


def taso_2(n):
    pomppu(n, 440)
    seisomaan(n)
    ylos(n, 61 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_3(n):
    pomppu(n, 450)
    seisomaan(n)
    ylos(n, 67 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_4(n):
    pomppu(n, 440)
    seisomaan(n)
    ylos(n, 55 * 16)
    pomppu(n, 1304)
    seisomaan(n)
    ylos(n, 109 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
