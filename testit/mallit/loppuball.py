"""BALL-sivun lopputason mallisuoritukset osittain. Käyttö: testit/mallitekija.py"""
from bombjump import palloksi as pallo, pommita
from midairmorph import seisomaan, yli
from mockball import juokse, mockball, nouse
from speedball import laavan_yli

KUILU = 68 * 16 + 142          # samassa kohdassa kuin bomb jumpin tasolla 4


def taso_1(n):
    juokse(n, 200)
    mockball(n)
    n.kunnes(lambda: n.x >= 408, "oikea", "b")
    nouse(n)
    yli(n, 36 * 16 - 12, 14)
    seisomaan(n, 44 * 16 + 12)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_2(n):
    laavan_yli(n, 710)
    n.kunnes(lambda: n.x >= 1100, "oikea", "b")
    n.aja(60)                                   # pallo pysähtyy kuilun alle
    n.kunnes(lambda: n.x >= KUILU, "oikea")
    n.kunnes(lambda: n.x <= KUILU, "vasen")
    n.aja(20)
    pommita(n, 20 * 16 - 9)                    # selvästi hyllyn yläpuolelle: vajaasta nousee piikkeihin
    n.kunnes(lambda: n.maalissa, "oikea")
