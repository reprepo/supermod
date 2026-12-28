"""Bomb spreadin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle

LYHYT, TAYSI = 6, 200                   # alas-napin pito pallona


def heita(n, pito, lataus=70):
    """Lataus, palloksi ja heitto. Ampumisnappi on pohjassa koko ajan."""
    n.aja(lataus, "x")
    n.aja(3, "alas", "x")
    n.aja(3, "x")
    n.kunnes(lambda: n.liike in (4, 8), "alas", "x", enintaan=20)
    n.kunnes(lambda: n.lue("SamusProjectile_BombSpreadChargeTimeoutCounter") >= pito or n.lue("BS_Heitto"), "alas", "x", enintaan=260)
    n.kunnes(lambda: n.lue("BS_Heitto"), "x", enintaan=10)


def odota_ja_nouse(n):
    n.kunnes(lambda: not n.lue("BS_Heitto"), enintaan=200)
    n.aja(3, "ylos")
    n.aja(10)
    n.aja(3, "ylos")
    n.aja(10)


def taso_1(n):
    paikalle(n, 248)
    for _ in range(2):
        heita(n, LYHYT)
        odota_ja_nouse(n)


def maaliin(n, *heitot):
    for x, pito in heitot:
        paikalle(n, x)
        heita(n, pito)
        odota_ja_nouse(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_2(n):
    maaliin(n, (248, LYHYT))


def taso_3(n):
    maaliin(n, (248, TAYSI))


def taso_4(n):
    maaliin(n, (184, LYHYT), (328, TAYSI), (472, LYHYT))
