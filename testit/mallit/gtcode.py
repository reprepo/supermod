"""GT Coden mallisuoritus. Käyttö: testit/mallitekija.py"""


def taso_1(n):
    n.kunnes(lambda: n.lue("GT_Vaihe") == 1, "oikea")
    n.aja(28, "a", "b", "x", "y")
    n.kunnes(lambda: n.maalissa, "oikea")
