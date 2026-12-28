"""Chain temporary bluen mallisuoritukset. Käyttö: testit/mallitekija.py"""
from speedball import sininen, speedball
from tempblue import TAHTAYS


def aloitus(n, raja, avaus, tahtays=0, irti=3):
    """Täysi vauhti, speedball kohdasta raja eteenpäin ja pallon avaus sinisenä kohdassa avaus. tahtays ja irti = ruutuja
    avauksesta siihen, kun tähtäysnappi menee pohjaan ja eteen päästetään irti."""
    sininen(n)
    n.kunnes(lambda: n.x >= raja, "oikea", "b")
    speedball(n)
    n.kunnes(lambda: n.x >= avaus, "oikea", "b")
    for ruutu in range(12):
        n.aja(1, *(("ylos",) if ruutu < 4 else ()), *((TAHTAYS,) if ruutu >= tahtays else ()), *(("oikea",) if ruutu < irti else ()))


def kerros(n, lattia, ylos=16, korkeus=14, eteen=0):
    """Sininen hyppy suoraan ylös lohkorivin läpi, pallo oikealle ja avaus kyykkyyn seuraavan kerroksen lattialla (rivi lattia).
    eteen = ruutuja oikealle ennen palloa, kun hypyn on kannettava kuopan yli."""
    n.aja(ylos, "a", TAHTAYS)
    n.aja(eteen, "a", "oikea", TAHTAYS)
    n.aja(3, "a", "alas")
    n.aja(3, "a")
    n.aja(3, "a", "alas")
    n.kunnes(lambda: n.lue("SamusYDirection") == 2 and n.y >= 16 * lattia - 7 - korkeus, "oikea")
    n.aja(4, "oikea", "ylos", TAHTAYS)
    n.aja(16, TAHTAYS)


def ylimpaan(n, lattia):
    """Viimeinen sininen hyppy lohkorivin läpi pallona, ja nousu pallosta ylimmässä kerroksessa."""
    kerros(n, lattia)
    n.aja(10)
    n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=60)


def taso_1(n):
    aloitus(n, 560, 780)
    kerros(n, 23)
    kerros(n, 19)
    n.aja(30, TAHTAYS)


def taso_2(n):
    aloitus(n, 640, 1090)
    kerros(n, 22)
    ylimpaan(n, 18)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    aloitus(n, 640, 1030)
    kerros(n, 22, 8)
    kerros(n, 18)
    ylimpaan(n, 14)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    aloitus(n, 570, 930)
    kerros(n, 22, 8)
    kerros(n, 22, eteen=28)
    kerros(n, 17, 6)
    ylimpaan(n, 13)
    n.kunnes(lambda: n.maalissa, "oikea")
