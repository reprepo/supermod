"""Speedballin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mockball import nouse


def sininen(n, suunta="oikea"):
    """Juoksee täyteen vauhtiin."""
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 4, suunta, "b")


def speedball(n, hyppy=3, lento=15, suunta="oikea"):
    """Täydestä vauhdista lyhyt hyppy ja pallo juuri ennen laskeutumista. Hyppynappi on pohjassa alas-painallusten välissä."""
    n.aja(hyppy, suunta, "b", "a")
    n.aja(lento, suunta, "b")
    n.aja(1, "alas", "b")
    n.aja(1, "a", "b")
    n.aja(1, "alas", "b")
    n.kunnes(lambda: n.liike == 4, suunta, "b", enintaan=8)


def taso_1(n):
    """Kerran oikealle ja kerran takaisin."""
    sininen(n)
    speedball(n)
    n.kunnes(lambda: n.x >= 1010, "oikea", "b")
    nouse(n)
    n.kunnes(lambda: n.x >= 1690, "oikea", "b")
    n.aja(20)
    sininen(n, "vasen")
    speedball(n, suunta="vasen")
    n.kunnes(lambda: n.x <= 840, "vasen", "b")
    nouse(n)


def taso_2(n):
    sininen(n)
    speedball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_3(n):
    sininen(n)
    speedball(n)
    n.kunnes(lambda: n.x >= 970, "oikea", "b")
    nouse(n)
    sininen(n)
    speedball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def laavan_yli(n, reuna):
    sininen(n)
    n.kunnes(lambda: n.x >= reuna, "oikea", "b")
    speedball(n)


def taso_4(n):
    laavan_yli(n, 710)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_5(n):
    laavan_yli(n, 680)
    n.kunnes(lambda: n.x >= 1126, "oikea", "b")
    nouse(n)
    n.kunnes(lambda: n.x <= 1101, "vasen")
    n.kunnes(lambda: n.x >= 1128, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
