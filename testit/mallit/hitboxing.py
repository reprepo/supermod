"""Hitboxingin mallisuoritukset. Käyttö: testit/mallitekija.py"""
OIKEALLE = "oikea", "b"


def ammu(n, vihollinen, etaisyys=50, suunta="oikea"):
    """Juoksee vihollista kohti ja ampuu, kun matkaa on etaisyys pikseliä."""
    merkki = 1 if suunta == "oikea" else -1
    n.kunnes(lambda: (vihollinen - n.x) * merkki <= etaisyys, suunta, "b", enintaan=400)
    n.aja(2, suunta, "b", "x")


def viholliset(n):
    return [n.lue(n.peli.osoite("Enemy_XPosition") + 64 * k) for k in range(6) if n.lue(n.peli.osoite("Enemy_ID") + 64 * k)]


def taso_1(n):
    ammu(n, 392)
    n.kunnes(lambda: n.x >= 500, *OIKEALLE)
    n.aja(30)
    ammu(n, 392, suunta="vasen")
    n.kunnes(lambda: n.x <= 300, "vasen", "b")
    n.aja(40)


def maaliin(n):
    n.kunnes(lambda: n.maalissa, *OIKEALLE, enintaan=400)


def taso_2(n):
    ammu(n, 392)
    maaliin(n)


def taso_3(n):
    for x in viholliset(n):
        ammu(n, x)
    maaliin(n)


def taso_4(n):
    """Ikkuna on lähellä: parin ensimmäiseen on matkaa 30 pikseliä."""
    for x in viholliset(n)[::2]:
        ammu(n, x, 30)
    maaliin(n)
