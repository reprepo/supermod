"""Pseudo screw attackin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle

TAYSI = 80                              # ampumisnapin pito, josta säde on varmasti täynnä


def kunto(n, k):
    return n.lue(n.peli.osoite("PS_Kunnot") + 2 * k)


def voltti(n, suunta="oikea", hyppy=20):
    """Lataus on valmis ja ampumisnappi pohjassa: voltti suuntaan ja alas asti."""
    n.aja(4, suunta, "x")
    n.aja(hyppy, suunta, "a", "x")
    n.kunnes(lambda: n.liike not in (2, 3), suunta, "x", enintaan=90)


def kaada(n, k, x):
    """Paikallaan leijuva vihollinen k: lataus kohdassa x ja voltti sen läpi."""
    paikalle(n, x)
    n.aja(TAYSI, "x")
    voltti(n)
    if kunto(n, k):
        raise TimeoutError(f"vihollinen {k} ei kaatunut: x {n.x}")
    n.aja(10)


def taso_1(n):
    for putki, (x, suunta) in enumerate(((186, "oikea"), (310, "vasen")), 1):
        paikalle(n, x)
        n.aja(TAYSI, "x")
        voltti(n, suunta)
        n.aja(20)
        if n.lue("TG_Putki") != putki:
            raise TimeoutError(f"voltti {suunta} ei osunut: x {n.x}")
    n.aja(40)


def taso_2(n):
    kaada(n, 0, 186)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_3(n):
    for k, x in enumerate((154, 314, 474)):
        kaada(n, k, x)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_4(n):
    for k, x in ((0, 180), (1, 180)):
        paikalle(n, x)
        n.aja(TAYSI, "x")

        def yrita(odotus, suunta):
            n.aja(odotus, "x")
            voltti(n, suunta, 14)
        n.kokeile([lambda o=o, s=s: yrita(o, s) for o in range(0, 400, 12) for s in ("vasen", "oikea")],
                  lambda: not kunto(n, k) and n.lue("Energy") == 99)
        n.aja(10)
    for reuna in (13 * 16, 27 * 16):
        n.kunnes(lambda: n.x >= reuna - 12, "oikea")
        n.aja(30, "oikea", "a")
        n.kunnes(lambda: n.liike not in (2, 3), "oikea", enintaan=90)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
