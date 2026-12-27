"""Crouch jumpin ja down-grabin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def nousu(n, suunta="oikea", ilmassa=6, painallus=44, irrotus=46):
    """Kyykky, hyppy, alas huipulla ja heti eteen. Ruudut ovat hypyn alusta. Samus on jo reunan vieressä."""
    n.aja(12)
    n.aja(1, "alas")
    n.aja(10)
    n.aja(ilmassa, "a")
    n.aja(painallus - ilmassa, suunta, "a")
    n.aja(irrotus - painallus, "alas", "a")
    n.aja(6, suunta)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, suunta, enintaan=60)


def kavele(n, x, suunta="oikea"):
    n.kunnes(lambda: n.x >= x if suunta == "oikea" else n.x <= x, suunta)


def maaliin(n):
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_1(n):
    kavele(n, 118)
    nousu(n)
    kavele(n, 190)
    nousu(n)
    n.aja(20)


def taso_2(n):
    kavele(n, 140)
    nousu(n)
    maaliin(n)


def taso_3(n):
    for x in (140, 252, 364):
        kavele(n, x)
        nousu(n)
    maaliin(n)


def taso_4(n):
    for x in (112, 205, 285):
        kavele(n, x)
        nousu(n)
    maaliin(n)


def taso_5(n):
    kavele(n, 84)
    n.aja(12, "oikea", "a")
    for suunta in ("oikea", "vasen") * 4:
        if suunta == "oikea" and n.y < 27 * 16:           # lentää jo oikealle ja ylittää reunan
            break
        n.seinahyppy(suunta)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.y < 27 * 16, "oikea", "a")
    for x in (236, 330):
        kavele(n, x)
        nousu(n)
    maaliin(n)
