"""Charge-hyökkäysten mallisuoritukset. Käyttö: testit/mallitekija.py"""
POMMIT = 3                              # SelectedHUDItem


def valitse(n):
    n.kunnes(lambda: n.x >= 66, "oikea")
    n.aja(2, "select")
    n.aja(2)
    if n.lue("SelectedHUDItem") != POMMIT:
        raise TimeoutError("power bomb ei tullut valituksi")


def paikalle(n, x):
    if n.x < x:
        n.kunnes(lambda: n.x >= x - 6, "oikea")
    else:
        n.kunnes(lambda: n.x <= x + 6, "vasen")
    n.aja(12)
    for _ in range(12):
        if abs(n.x - x) <= 3:
            break
        n.aja(1, "oikea" if n.x < x else "vasen")
        n.aja(6)


def hyokkaa(n, loppuun=True):
    pommeja = n.lue("PowerBombs")
    n.kunnes(lambda: n.lue("PowerBombs") < pommeja, "x", enintaan=200)
    if loppuun:
        n.aja(3)
        n.kunnes(lambda: not n.lue("TGP_Hyokkays"), enintaan=480)
        n.aja(10)


def taso_1(n):
    valitse(n)
    paikalle(n, 136)
    for _ in range(4):
        hyokkaa(n)


def taso_2(n):
    valitse(n)
    paikalle(n, 104)
    hyokkaa(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    valitse(n)
    for x in (152, 104, 136, 120):
        paikalle(n, x)
        hyokkaa(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def hyppaa(n, lahto, x):
    """Volttihyppy paikkaan x. Hyppynapin kesto määrää pituuden, ja se haetaan kokeilemalla."""
    n.kunnes(lambda: n.x >= lahto, "oikea")
    energia = n.lue("Energy")

    def hyppy(kesto):
        n.aja(kesto, "oikea", "a")
        n.kunnes(lambda: n.liike in (0, 1, 0x15), "oikea", enintaan=90)
        n.aja(4)
    n.kokeile([lambda k=k: hyppy(k) for k in range(2, 34, 2)], lambda: n.lue("Energy") == energia and abs(n.x - x) <= 14)
    paikalle(n, x)


def taso_4(n):
    valitse(n)
    hyppaa(n, 88, 136)
    hyokkaa(n)
    hyppaa(n, 148, 232)
    hyokkaa(n)
    hyppaa(n, 244, 328)
    hyokkaa(n)
    hyppaa(n, 340, 416)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    valitse(n)
    paikalle(n, 132)
    hyokkaa(n, loppuun=False)
    n.kunnes(lambda: n.x >= 144, "oikea")
    n.aja(12, "oikea", "a")
    for suunta in ("oikea", "vasen", "oikea", "vasen"):
        n.seinahyppy(suunta)
    n.kunnes(lambda: n.maalissa, "oikea", "a")
