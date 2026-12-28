"""Moonfallin mallisuoritukset. Käyttö: testit/mallitekija.py"""
REUNA = 142                 # hyppy onnistuu, kun x on 138-148


def moonwalk(n, x=REUNA):
    """Katse vasemmalle ja selkä edellä oikealle."""
    n.aja(2, "vasen")
    n.aja(20)
    n.kunnes(lambda: n.x >= x, "oikea", "x", "r", enintaan=400)


def putoaa(n):
    return n.lue("MF_Tila") > 0


def moonfall(n, x=REUNA):
    moonwalk(n, x)
    n.aja(1, "oikea", "x", "r", "a")
    n.kunnes(lambda: putoaa(n), "oikea", "x", "r")


def palloksi(n):
    for _ in range(2):
        n.aja(3, "alas")
        n.aja(3)


def ovelle(n):
    n.kunnes(lambda: n.maalissa, "vasen")


def taso_1(n):
    moonfall(n)
    n.kunnes(lambda: n.x <= 60, "vasen")


def taso_2(n):
    moonfall(n)
    ovelle(n)


def taso_3(n):
    moonfall(n)
    ovelle(n)


def taso_4(n):
    """Piikkien välissä: ensin irti vasemmasta seinästä, piikkien alapuolella ovelle."""
    moonfall(n)
    n.aja(16, "oikea")
    n.aja(42)
    ovelle(n)


def taso_5(n):
    """Pallo kesken putoamisen."""
    moonfall(n)
    n.aja(20)
    palloksi(n)
    ovelle(n)
