"""X-Ray climbin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mallitekija import VASTAKKAINEN

XRAY = 5                                # SelectedHUDItem


def ovelle(n, aukko, *hypyt):
    """Valitsee X-Rayn ja kävelee oviaukkoon. hypyt = x:t, joissa hypätään piikkien yli."""
    n.aja(2, "select")
    n.kunnes(lambda: n.lue("SelectedHUDItem") == XRAY)
    for x in hypyt:
        n.kunnes(lambda: n.x >= x, "oikea")
        n.aja(22, "oikea", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea")
    n.kunnes(lambda: n.x >= aukko + 3, "oikea")
    n.kunnes(lambda: n.lue("TGP_Kiinni") == 1, enintaan=60)
    n.aja(12)


def nouse(n, ehto, suunta="vasen", tauko=4, enintaan=150):
    """Askelia, kunnes ehto() on tosi. Palauttaa seuraavan käännöksen suunnan."""
    for _ in range(enintaan):
        if ehto():
            return suunta
        n.aja(3, "alas")
        n.aja(3)
        n.aja(12, "b")
        n.aja(2, suunta)
        n.aja(tauko)
        suunta = VASTAKKAINEN[suunta]
    raise TimeoutError(f"nousu ei onnistu: x {n.x}, y {n.y}")


def ylos(n, aukko, tasanne):
    """Seinän päälle: jalat ovat tasanteen korkeudella."""
    nouse(n, lambda: n.y <= tasanne - 21)


def taso_1(n):
    ovelle(n, 9 * 16)
    nouse(n, lambda: n.y <= 171 - 40, tauko=14)
    n.aja(30)
    n.aja(40, "vasen")
    n.aja(40)


def taso_2(n):
    ovelle(n, 9 * 16)
    nouse(n, lambda: n.maalissa, tauko=10)


def taso_3(n):
    ovelle(n, 9 * 16)
    ylos(n, 9 * 16, 14 * 16)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    ovelle(n, 9 * 16, 78)
    ylos(n, 9 * 16, 16 * 16)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    ovelle(n, 9 * 16, 78)
    ylos(n, 9 * 16, 18 * 16)
    n.kunnes(lambda: n.x >= 156, "oikea")
    n.aja(6, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.seinahyppy("oikea")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
