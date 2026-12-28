"""Mid-air sparkin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from shinespark import lataa


def ilmasta(n, hyppy, *suunta, ennen=lambda n: False, juoksu=12):
    """Ladattu Samus juoksee, hyppää voltin ja painaa ylös hyppy ruudun päästä tai kun ennen(n) on tosi. Suunta lähtöasennossa."""
    n.aja(juoksu, "oikea")
    n.aja(2, "oikea", "a")
    for _ in range(hyppy):
        if ennen(n):
            break
        n.aja(1, "oikea", "a")
    n.aja(2, "oikea")
    n.aja(2, "ylos")
    n.aja(8)
    n.aja(30, "a", *suunta)
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)


def taso_1(n):
    lataa(n)
    n.aja(8)
    ilmasta(n, 14)
    n.kunnes(lambda: n.liike in (0, 1), enintaan=300)
    n.aja(20)


def taso_2(n):
    lataa(n)
    n.aja(8)
    ilmasta(n, 14)
    n.kunnes(lambda: n.liike in (0, 1), enintaan=300)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=500)


def taso_3(n):
    lataa(n)
    n.aja(8)
    n.kokeile([lambda h=h: ilmasta(n, h, "oikea") for h in range(12, 40, 2)], lambda: n.x > 64 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_4(n):
    lataa(n)
    n.aja(8)
    n.kunnes(lambda: n.x >= 44 * 16 - 60, "oikea", enintaan=100)
    n.kokeile([lambda h=h, j=j: (ilmasta(n, h, juoksu=j), n.aja(90, "oikea"))
               for j in (2, 8, 14) for h in range(10, 50, 2)], lambda: n.y < 15 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
