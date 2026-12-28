"""Shinechargen kuljetuksen mallisuoritukset. Käyttö: testit/mallitekija.py"""
REAKTIO = 14                        # ruutuja sinisestä kyykkyyn, kuten pelaajalla


def aikaa(n):
    """Ruutuja, jotka latausta on jäljellä."""
    return n.lue("SpecialPaletteTimer") if n.lue("SpecialSamusPaletteType") == 1 else 0


def lataa(n, reaktio=REAKTIO):
    """Juoksee, kunnes Samus välkkyy, ja kyykistyy reaktion päästä."""
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 4, "oikea", "b")
    n.aja(reaktio, "oikea", "b")
    n.aja(1, "alas")


def peruuta(n, x):
    """Laatikon viereen kyykistynyt ottaa ensin askeleen taaksepäin."""
    if n.x > x:
        n.kunnes(lambda: n.x <= x, "vasen", "b")


def hyppy(n, x, ylos=14):
    """Juoksuvoltti kohdasta x. Hyppynappi on pohjassa ylos ruutua, ja juoksu jatkuu laskeutumiseen. Vähintään askel juoksua,
    koska hyppynappi paikaltaan laukaisee sparkin."""
    n.kunnes(lambda: n.liike == 1 and n.x >= x, "oikea", "b")
    n.aja(ylos, "oikea", "b", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", "b", enintaan=100)


def ammu_ylos(n, x):
    """Pysähtyy kohtaan x ja lähtee suoraan ylös. Palauttaa latauksen jäljellä olevat ruudut hyppynapin hetkellä."""
    n.kunnes(lambda: n.x >= x, "oikea", "b")
    n.aja(6)
    jaljella = aikaa(n)
    n.aja(6, "a")
    n.aja(30, "a", "ylos")
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)
    return jaljella


def putki(n, x0, x1):
    """Kohdassa x0 palloksi, putken läpi ja kohdassa x1 takaisin jaloille."""
    n.kunnes(lambda: n.x >= x0, "oikea", "b")
    n.aja(6, "alas")
    n.aja(2)
    n.aja(6, "alas")
    n.kunnes(lambda: n.x >= x1, "oikea", "b")
    n.aja(4, "ylos")
    n.aja(4)
    n.aja(4, "ylos")


def ilmasta(n, x, ruutuja, *suunta):
    """Juoksuvoltti kohdasta x ja ylös ruutuja myöhemmin. Lento suuntaan. Palauttaa latauksen jäljellä olevat ruudut."""
    n.kunnes(lambda: n.liike == 1 and n.x >= x, "oikea", "b")
    n.aja(ruutuja, "oikea", "b", "a")
    jaljella = aikaa(n)
    n.aja(2, "ylos")
    n.aja(6)
    n.aja(30, "a", *suunta)
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)
    return jaljella


def taso_1(n):
    lataa(n)
    n.aja(6)
    hyppy(n, 846, 10)
    putki(n, 948, 998)
    ammu_ylos(n, 1040)
    n.kunnes(lambda: n.liike in (0, 1), enintaan=200)
    n.aja(20)


def taso_2(n, reaktio=REAKTIO, tauko=6):
    lataa(n, reaktio)
    n.aja(tauko)
    hyppy(n, 866, 10)
    jaljella = ammu_ylos(n, 992)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
    return jaljella


def taso_3(n, reaktio=REAKTIO, tauko=6):
    lataa(n, reaktio)
    n.aja(tauko)
    hyppy(n, 766, 10)
    putki(n, 868, 918)
    jaljella = ammu_ylos(n, 944)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
    return jaljella


def taso_4(n, reaktio=REAKTIO, tauko=6):
    lataa(n, reaktio)
    n.aja(tauko)
    hyppy(n, 766, 10)
    hyppy(n, 900)
    jaljella = ilmasta(n, 1004, 14, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
    return jaljella


def taso_5(n, reaktio=REAKTIO, tauko=6):
    lataa(n, reaktio)
    n.aja(tauko)
    hyppy(n, 766, 10)
    putki(n, 868, 918)
    n.kunnes(lambda: n.x >= 956, "oikea", "b")
    n.kunnes(lambda: n.liike in (0, 1))
    n.aja(6)
    jaljella = aikaa(n)
    n.aja(6, "a")
    n.aja(30, "a", "r")
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
    return jaljella
