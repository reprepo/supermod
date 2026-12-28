"""Jatkuvan vinon bomb jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from vinobomb import palloksi, suunta_annettu

OIKEALLE = 3


def tyontoon(n, *vaiheet):
    """Ajaa seuraavaan työntöön asti. vaiheet: (alku, loppu, nappi) ruutuina edellisestä työnnöstä."""
    ruutu, irti = 0, False
    while not (irti and suunta_annettu(n)):
        irti = irti or not suunta_annettu(n)
        n.aja(1, *(nappi for alku, loppu, nappi in vaiheet if alku <= ruutu < loppu))
        ruutu += 1
        if ruutu > 75 or irti and n.lue("SamusYDirection") == 0:
            raise TimeoutError(f"työntö ei osunut: x {n.x}, y {n.y}")
    if suunta_annettu(n) != OIKEALLE:
        raise TimeoutError(f"työntö ei vienyt oikealle: x {n.x}, y {n.y}")


def ketju(n, tyontoja):
    """Maasta vinosti oikealle ja ilmassa vielä tyontoja kertaa. Joka toinen työntö nostaa, joka toinen siirtää."""
    n.aja(1, "x")
    n.aja(2, "oikea")
    n.kunnes(lambda: suunta_annettu(n) == OIKEALLE)
    ketju_jatkuu(n, tyontoja)


def ketju_jatkuu(n, tyontoja):
    """Työnnöt ilmassa ensimmäisen jälkeen."""
    for i in range(tyontoja):
        if i % 2 == 0:
            tyontoon(n, (0, 1, "x"), (12, 99, "vasen"), (28, 29, "x"))
        else:
            tyontoon(n, (10, 26, "oikea"))


def tasanteelle(n, alku, tyontoja):
    """Pallona kohtaan alku, ketju siitä ja lento tasanteelle."""
    n.kunnes(lambda: n.x >= alku - 20, "oikea")
    palloksi(n)
    while n.x < alku:
        n.aja(1, "oikea")
        n.aja(3)
    ketju(n, tyontoja)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea")


def taso_1(n):
    tasanteelle(n, 100, 6)
    n.aja(30)


def taso_2(n):
    tasanteelle(n, 170, 2)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    tasanteelle(n, 165, 4)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    tasanteelle(n, 165, 4)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    tasanteelle(n, 165, 6)
    n.kunnes(lambda: n.maalissa, "oikea")
