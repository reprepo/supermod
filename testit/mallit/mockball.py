"""Mockballin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def mockball(n, hyppy=3, lento=11):
    """Juoksusta lyhyt hyppy ja pallo juuri ennen laskeutumista. Hyppynappi on pohjassa alas-painallusten välissä."""
    n.aja(hyppy, "oikea", "b", "a")
    n.aja(lento, "oikea", "b")
    n.aja(1, "alas", "b")
    n.aja(1, "a", "b")
    n.aja(1, "alas", "b")
    n.kunnes(lambda: n.liike == 4, "oikea", "b", enintaan=8)


def juokse(n, x):
    n.kunnes(lambda: n.x >= x, "oikea", "b")


def nouse(n):
    n.aja(2)
    n.aja(1, "ylos")
    n.aja(10)


def taso_1(n):
    juokse(n, 210)
    mockball(n)
    n.kunnes(lambda: n.x >= 480, "oikea", "b")
    nouse(n)
    juokse(n, 580)
    mockball(n)
    n.aja(20, "oikea", "b")


def taso_2(n):
    juokse(n, 390)
    mockball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_3(n):
    juokse(n, 215)
    mockball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_4(n):
    juokse(n, 200)
    mockball(n)
    n.kunnes(lambda: n.x >= 408, "oikea", "b")
    nouse(n)
    juokse(n, 450)
    n.aja(20, "oikea", "b", "a")
    juokse(n, 630)
    mockball(n)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_5(n):
    juokse(n, 210)
    mockball(n)
    n.kunnes(lambda: n.x >= 458, "oikea", "b")
    nouse(n)
    n.kunnes(lambda: n.x >= 488, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
