"""10-missile Zebetite killin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def _ammus_x(n):
    a = n.peli.osoite("SamusProjectile_XPositions")
    return max(n.lue(a + 2 * k) for k in range(5))


def _alusta(n):
    """Juoksee korokkeelle, valitsee ohjukset ja asettuu kameran rajan taakse."""
    n.kunnes(lambda: n.x >= 21 * 16, "oikea", "b")
    n.aja(18, "oikea", "b", "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b")
    n.aja(1, "select")
    n.aja(5)
    n.kunnes(lambda: n.x >= 646, "oikea")
    n.aja(12, "vasen", "b")
    n.aja(6)


def _laukaus(n, viimeinen=False):
    """Yksi ohjus ruudun ulkopuolelta: tuodaan Zebetite näkyviin vain osuman ajaksi."""
    while n.lue("Layer1XPosition") < 0x22E:
        n.aja(1, "oikea")
        n.aja(6)
    n.aja(4)
    n.aja(1, "x")
    n.kunnes(lambda: _ammus_x(n) >= 784, enintaan=40)
    n.kunnes(lambda: n.lue("Layer1XPosition") >= 0x230, "oikea", enintaan=15)
    if not viimeinen:
        n.aja(12, "vasen", "b")
        n.aja(6)


def taso_1(n):
    _alusta(n)
    for _ in range(3):
        _laukaus(n)
    n.aja(20)


def taso_2(n):
    _alusta(n)
    for k in range(10):
        _laukaus(n, viimeinen=(k == 9))
    n.kunnes(lambda: n.lue("Enemy_ID") == 0, "oikea", enintaan=40)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=200)


def taso_3(n):
    _alusta(n)
    rx = n.peli.osoite("Enemy_XPosition") + 0x40
    ry = n.peli.osoite("Enemy_YPosition") + 0x40
    for k in range(10):
        # Väistetään lähestyvä Rinka hypyllä ennen laukausta
        for _ in range(120):
            x, y = n.lue(rx), n.lue(ry)
            if x >= n.x - 36 and y >= 98:
                n.aja(18, "a")
                n.kunnes(lambda: n.lue("SamusYDirection") == 0)
                break
            if x > n.x + 16 or y > 138:
                break
            n.aja(1)
        _laukaus(n, viimeinen=(k == 9))
    n.kunnes(lambda: n.lue("Enemy_ID") == 0, "oikea", enintaan=40)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=200)
