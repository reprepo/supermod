"""Crystal Flashin mallisuoritukset. Käyttö: testit/mallitekija.py"""
SUPERIT, POMMIT = 2, 3                  # SelectedHUDItem
KAIKKI = ("l", "r", "alas", "x")
PALLONA = (4, 8)                        # MovementType: pallona maassa tai putoamassa


def valitse(n, ase):
    for _ in range(6):
        if n.lue("SelectedHUDItem") == ase:
            return
        n.aja(2, "select")
        n.aja(4)
    raise TimeoutError(f"ase {ase} ei tule valituksi")


def palloksi(n):
    n.aja(12)
    for _ in range(4):
        if n.liike in PALLONA:
            break
        n.aja(3, "alas")
        n.aja(8)
    n.aja(20)


def pystyyn(n):
    for _ in range(4):
        if n.liike not in PALLONA:
            break
        n.aja(3, "ylos")
        n.aja(8)


def pommi(n):
    """Laskee power bombin ja odottaa, että räjähdys on ohi."""
    n.aja(2, "x")
    n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)
    n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), enintaan=400)
    n.aja(10)


def crystal_flash(n):
    palloksi(n)
    n.aja(2, "x")
    n.aja(20)
    n.kunnes(lambda: n.liike == 0x1B, *KAIKKI, enintaan=400)
    n.kunnes(lambda: n.liike != 0x1B, enintaan=400)
    n.aja(10)


def tunneli(n, eteen, pommin_paikka, ulos):
    """Superohjus tunnelin suuhun, power bomb toiseen lohkoon ja läpi pallona."""
    valitse(n, SUPERIT)
    n.kunnes(lambda: n.x >= eteen, "oikea")
    n.aja(10)
    n.aja(2, "x")
    n.aja(40)
    n.aja(12, "oikea", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea")
    valitse(n, POMMIT)
    palloksi(n)
    n.kunnes(lambda: n.x >= pommin_paikka, "oikea")
    pommi(n)
    n.kunnes(lambda: n.x >= ulos, "oikea")


def maaliin(n):
    pystyyn(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_1(n):
    valitse(n, POMMIT)
    n.kunnes(lambda: n.x >= 144, "oikea")
    crystal_flash(n)
    n.aja(40)


def taso_2(n):
    valitse(n, POMMIT)
    n.kunnes(lambda: n.x >= 116, "oikea")
    crystal_flash(n)
    maaliin(n)


def taso_3(n):
    tunneli(n, 100, 180, 340)
    crystal_flash(n)
    maaliin(n)


def taso_4(n):
    valitse(n, POMMIT)
    n.kunnes(lambda: n.x >= 228, "oikea")
    crystal_flash(n)
    maaliin(n)


def taso_5(n):
    tunneli(n, 84, 164, 232)
    pystyyn(n)
    n.kunnes(lambda: n.lue("Energy") < 50, "oikea")
    n.kunnes(lambda: n.x >= 280, "oikea")
    n.aja(14, "oikea", "a")
    n.kunnes(lambda: n.x >= 316, "oikea")
    n.kunnes(lambda: n.liike in (0, 1))
    crystal_flash(n)
    maaliin(n)
