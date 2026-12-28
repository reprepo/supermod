"""X-Plasman mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle

XRAY = 5                                # SelectedHUDItem
RYTMIT = (5, 5), (6, 5), (8, 5), (6, 4)     # X-Rayn painallus ja väli. Tasan 12 ruudun jaksossa X-Ray ei ehdi sammua


def valitse(n):
    n.kunnes(lambda: n.x >= 90, "oikea")
    n.aja(2, "select")
    n.aja(2)
    if n.lue("SelectedHUDItem") != XRAY:
        raise TimeoutError("X-Ray ei tullut valituksi")


def vihollinen(n, k, nimi):
    return n.peli.lue(n.peli.osoite(f"Enemy_{nimi}") + 64 * k)


def lentaa(n):
    return any(n.peli.lue(n.peli.osoite("SamusProjectile_Types") + 2 * k) for k in range(5))


def laukaus(n, k, *tahtays, rytmi=RYTMIT[0]):
    """Ampuu vihollista k ja naputtaa X-Rayta ensimmäisestä osumasta alkaen, kunnes säde on poissa. Palauttaa osumat."""
    kunto = pienin = vihollinen(n, k, "health")

    def aja(ruutuja, *napit):
        nonlocal pienin
        for _ in range(ruutuja):
            n.aja(1, *napit)
            pienin = min(pienin, vihollinen(n, k, "health"))
    aja(2, *tahtays, "x")
    while pienin == kunto and lentaa(n):
        aja(1, *tahtays)
    for _ in range(100):
        if not lentaa(n):
            break
        aja(rytmi[0], *tahtays, "b")
        aja(rytmi[1], *tahtays)
    return (kunto - pienin) // 150


def osumia(n, k, maara, *tahtays):
    """Osumien määrä riippuu siitä, kuinka pian X-Ray alkaa uudestaan. Valitsee rytmin, jolla osumia tulee tarpeeksi."""
    saatu = []
    n.kokeile([lambda r=r: saatu.append(laukaus(n, k, *tahtays, rytmi=r)) for r in RYTMIT], lambda: saatu[-1] >= maara)


def ensimmainen(n, maara):
    valitse(n)
    paikalle(n, 190)
    n.aja(2, "oikea")
    n.aja(8)
    osumia(n, 0, maara)


def taso_1(n):
    ensimmainen(n, 4)
    n.aja(40)
    osumia(n, 0, 5)
    n.aja(60)


def taso_2(n):
    ensimmainen(n, 3)
    n.aja(20)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def toinen(n):
    """Odottaa katon alla lentävän vihollisen melkein yläpuolelle ja ampuu suoraan ylös."""
    paikalle(n, 510)
    n.aja(8, "ylos")
    ero = [vihollinen(n, 1, "XPosition")]

    def tulee():
        ero.append(vihollinen(n, 1, "XPosition"))
        return ero[-1] > ero[-2] and n.x - 14 <= ero[-1] <= n.x - 6
    n.kunnes(tulee, "ylos", enintaan=400)
    osumia(n, 1, 3, "ylos")


def taso_3(n):
    ensimmainen(n, 4)
    n.aja(20)
    toinen(n)
    n.aja(10)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
