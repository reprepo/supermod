"""Speedkeepin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from speedball import sininen, speedball


def osuma(n, hyppy=8, lento=12, suunta="oikea"):
    """Täydestä vauhdista hyppy, pallo ilmassa ja lento piikkeihin. Palaa osuman ruudun jälkeen."""
    n.aja(hyppy, suunta, "b", "a")
    n.aja(lento, suunta, "b")
    n.aja(1, "alas", "b")
    n.aja(1, "a", "b")
    n.aja(1, "alas", "b")
    n.kunnes(lambda: n.lue("SamusKnockbackTimer") != 0, suunta, "b", enintaan=90)


def speedkeep(n, reuna=500, suunta="oikea"):
    sininen(n, suunta)
    n.kunnes(lambda: n.x >= reuna if suunta == "oikea" else n.x <= reuna, suunta, "b")
    osuma(n, suunta=suunta)
    n.aja(3, suunta, "b", "ylos")


def taso_1(n):
    """Kerran oikealle ja kerran takaisin."""
    speedkeep(n, 610)
    n.kunnes(lambda: n.x >= 1690, "oikea", "b")
    n.aja(20)
    speedkeep(n, 1170, "vasen")
    n.kunnes(lambda: n.x <= 500, "vasen", "b")


def taso_2(n):
    speedkeep(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_3(n):
    """Speedball vierii käytävään ja piikkeihin."""
    sininen(n)
    speedball(n)
    n.kunnes(lambda: n.lue("SamusKnockbackTimer") != 0, "oikea", "b")
    n.aja(3, "oikea", "b", "ylos")
    n.kunnes(lambda: n.maalissa, "oikea", "b")
