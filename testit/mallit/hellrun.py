"""Hell runin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from mockball import juokse, mockball, nouse


def loikka(n, x, ruutuja):
    """Juoksee kohtaan x ja hyppää. Hyppynappi on pohjassa vain tarvittavan ajan."""
    juokse(n, x)
    n.aja(ruutuja, "oikea", "b", "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b")


def esteen_yli(n, sarake, ruutuja=16):
    loikka(n, sarake * 16 - 44, ruutuja)


def raon_yli(n, sarake, ruutuja=9):
    loikka(n, sarake * 16 - 16, ruutuja)


def tunnelin_lapi(n, alku, loppu):
    """Mockball vauhdissa tunneliin, ja heti sen jälkeen ylös."""
    juokse(n, alku * 16 - 106)
    mockball(n)
    n.kunnes(lambda: n.x >= (loppu + 1) * 16 + 4, "oikea", "b")
    nouse(n)


def perille(n):
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=600)


def taso_1(n):
    esteen_yli(n, 18)
    esteen_yli(n, 30)
    juokse(n, 38 * 16)
    n.aja(20)


def taso_2(n):
    esteen_yli(n, 18)
    esteen_yli(n, 28)
    raon_yli(n, 37)
    esteen_yli(n, 50)
    perille(n)


def taso_3(n):
    esteen_yli(n, 18)
    tunnelin_lapi(n, 36, 46)
    esteen_yli(n, 57)
    raon_yli(n, 69)
    tunnelin_lapi(n, 84, 94)
    perille(n)


def taso_4(n):
    esteen_yli(n, 18)
    raon_yli(n, 31)
    esteen_yli(n, 46, 9)
    tunnelin_lapi(n, 67, 77)
    raon_yli(n, 87)
    esteen_yli(n, 101)
    raon_yli(n, 111, 12)
    esteen_yli(n, 126)
    perille(n)
