"""Bomb jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mockball import juokse, mockball, nouse

HUIPPU = 32                     # ruutuja nousun alusta seuraavaan pommiin


def palloksi(n):
    n.aja(3)
    n.aja(1, "alas")
    n.aja(12)
    n.aja(1, "alas")
    n.aja(12)


def pommita(n, korkeus):
    """Pommi, toinen räjähdyksen hetkellä ja sitten yksi jokaisen nousun jälkeen, kunnes Samus on korkeudella."""
    n.aja(1, "x")
    n.kunnes(lambda: n.lue("SamusYDirection") == 1)
    pommit, ennen = {0, HUIPPU}, 1
    for ruutu in range(1500):
        if n.y <= korkeus:
            return
        n.aja(1, *(("x",) if ruutu in pommit else ()))
        suunta = n.lue("SamusYDirection")
        if suunta == 1 and ennen != 1:
            pommit.add(ruutu + HUIPPU)
        ennen = suunta
    raise TimeoutError(f"ei noussut: y {n.y}")


def taso_1(n):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    pommita(n, 200)
    n.aja(30)


def hyllylle(n, x, korkeus):
    n.kunnes(lambda: n.x >= x, "oikea")
    palloksi(n)
    pommita(n, korkeus)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_2(n):
    hyllylle(n, 112, 21 * 16 - 9)


def taso_3(n):
    hyllylle(n, 112, 14 * 16 - 9)


def taso_4(n):
    hyllylle(n, 134, 21 * 16 - 9)


def taso_5(n):
    juokse(n, 210)
    mockball(n)
    n.kunnes(lambda: n.x >= 494, "oikea")
    n.aja(12)
    pommita(n, 19 * 16 - 9)
    n.kunnes(lambda: n.x >= 562, "oikea")
    nouse(n)
    n.kunnes(lambda: n.x >= 576, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
