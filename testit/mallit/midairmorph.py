"""Mid-air morphin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def kavele(n, x):
    n.kunnes(lambda: n.x >= x, "oikea")


def palloksi(n):
    """Alas kahdesti ilmassa, hyppynappi pohjassa."""
    n.aja(2, "alas", "a")
    n.aja(2, "a")
    n.aja(2, "alas", "a")


def rakoon(n, suunta="oikea"):
    """Pallo vierii raon läpi, ja Samus nousee seisomaan, kun yläpuolella on tilaa."""
    n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.liike == 4, suunta, "a", enintaan=150)


def seisomaan(n, x):
    kavele(n, x)
    n.aja(10)
    n.aja(2, "ylos")
    n.aja(12)
    n.aja(2, "ylos")
    n.aja(12)


def pystysta(n, x, painallus):
    """Hyppy suoraan ylös raon alta."""
    kavele(n, x)
    n.aja(14)
    n.aja(painallus, "a")
    palloksi(n)
    rakoon(n)


def taso_1(n):
    pystysta(n, 128, 22)
    n.kunnes(lambda: n.x >= 252, "oikea")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, enintaan=80)
    seisomaan(n, 262)
    pystysta(n, 286, 24)
    n.aja(20, "oikea")


def taso_2(n):
    pystysta(n, 182, 22)
    seisomaan(n, 300)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    for suu, painallus in ((11, 22), (23, 24), (35, 24)):
        pystysta(n, suu * 16 - 8, painallus)
        seisomaan(n, (suu + 5) * 16 + 12)
    n.kunnes(lambda: n.maalissa, "oikea")


def yli(n, reuna, lento):
    """Hyppy laavakuopan yli: vauhtia reunalta, palloksi matkalla."""
    kavele(n, reuna)
    n.aja(lento, "oikea", "a")
    palloksi(n)
    rakoon(n)


def taso_4(n):
    for suu in (13, 25, 37):
        yli(n, (suu - 4) * 16 - 12, 14)
        seisomaan(n, (suu + 4) * 16 + 12)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    kavele(n, 84)
    n.aja(12, "oikea", "a")
    for suunta in ("oikea", "vasen") * 4:
        if suunta == "oikea" and n.y < 28 * 16:
            break
        n.seinahyppy(suunta)
    n.aja(6, "oikea", "a")
    palloksi(n)
    rakoon(n)
    seisomaan(n, 13 * 16 + 12)
    yli(n, 22 * 16 - 12, 14)
    seisomaan(n, 30 * 16 + 12)
    n.kunnes(lambda: n.maalissa, "oikea")
