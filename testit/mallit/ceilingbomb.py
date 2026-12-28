"""Ceiling bomb jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from bombjump import palloksi
from mockball import nouse

VALI = 18                       # ruutua pommista seuraavaan: 17-19 pitää pallon katossa
REUNA = 14 * 16                 # tunnelin lattia loppuu
VIIVE = 6                       # ohjaus katsoo pallon paikkaa näin monta ruutua sitten


def edella(n):
    """Montako pikseliä pallo on seuraavaksi räjähtävän pommin oikealla puolella."""
    peli = n.peli
    ajat, paikat = peli.osoite("SamusProjectile_BombTimers"), peli.osoite("SamusProjectile_XPositions") + 10
    pommit = [(aika, n.x - peli.lue(paikat + 2 * k)) for k in range(5) if (aika := peli.lue(ajat + 2 * k)) > 8]
    return min(pommit)[1] if pommit else 0


def ketju(n, loppu, vali=lambda: VALI, paikallaan=6, naputus=6, enintaan=4000):
    """Pommi vali() ruudun välein. Oikealle naputetaan pommin kohdalla, kun pallo ei ole pommien edellä.

    loppu(n) päättää ketjun. Palauttaa False, jos pallo putosi kuoppaan."""
    nahty, seuraava, oikealle, pommeja, nappi = [0] * (VIIVE + 1), 0, 0, 0, 0
    for ruutu in range(enintaan):
        if loppu(n):
            return True
        if n.y > 14 * 16:
            return False
        nahty.append(edella(n))
        if ruutu >= seuraava:
            nappi, seuraava, pommeja = ruutu + 2, ruutu + vali(), pommeja + 1
            if pommeja > paikallaan and nahty[-1 - VIIVE] < 1:
                oikealle = ruutu + naputus
        n.aja(1, *(("x",) if ruutu < nappi else ()), *(("oikea",) if ruutu < oikealle else ()))
    raise TimeoutError(f"ketju ei päättynyt: x {n.x}, y {n.y}")


def tunneliin(n, x=200):
    n.kunnes(lambda: n.x >= 120, "oikea")
    palloksi(n)
    n.kunnes(lambda: n.x >= x, "oikea")
    n.aja(20)


def raon_yli(n, reuna):
    tunneliin(n)
    if not ketju(n, lambda n: n.x >= reuna + 10):
        raise TimeoutError(f"pallo putosi: x {n.x}")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)
    n.aja(20)
    nouse(n)
    n.aja(8, "oikea", "a")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_1(n):
    tunneliin(n)
    ketju(n, lambda n: n.x >= REUNA + 40)


def taso_2(n):
    raon_yli(n, 19 * 16)


def taso_3(n):
    raon_yli(n, 24 * 16)
