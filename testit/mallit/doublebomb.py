"""Double bomb jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from bombjump import palloksi

TOINEN = 52                     # toinen pommi lasketaan ensimmäisen räjähtäessä
HUIPPU = 34                     # ruutuja nousun alusta seuraavaan pommiin


def nousee(n):
    return n.lue("BombJumpDirection") & 0xFF != 0


def pommita(n, valmis, viive=HUIPPU, ruutuja=900):
    """Pommit ruuduilla 0 ja TOINEN ja sitten yksi viive ruutua jokaisen nousun alusta, kunnes valmis() on tosi."""
    pommit, ennen = {0, TOINEN}, False
    for ruutu in range(ruutuja):
        if valmis():
            return
        n.aja(1, *(("x",) if ruutu in pommit else ()))
        nyt = nousee(n)
        if nyt and not ennen:
            pommit.add(ruutu + viive)
        ennen = nyt
    raise TimeoutError(f"ei noussut: y {n.y}, pylväs {n.lue('TGP_Auki')}")


def hyllylle(n, x, lattia):
    n.kunnes(lambda: n.x >= x, "oikea")
    palloksi(n)
    pommita(n, lambda: n.lue("TGP_Auki") and n.y <= 16 * lattia - 24 and not nousee(n))


def taso_1(n):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    pommita(n, lambda: n.y <= 400)
    n.aja(30)


def taso_2(n):
    hyllylle(n, 104, 23)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    hyllylle(n, 104, 17)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    hyllylle(n, 114, 21)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    hyllylle(n, 178, 26)
    n.kunnes(lambda: n.x >= 296, "oikea")
    n.aja(6)
    n.aja(1, "ylos")
    n.aja(12)
    n.kunnes(lambda: n.x >= 308, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
