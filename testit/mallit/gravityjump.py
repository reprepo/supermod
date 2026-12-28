"""Gravity jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from damageboost import katso, kohtaan, maassa


def tila(n):
    return n.lue("GameState")


def pois_puku(n):
    """Tauolla: kohdistin on valmiiksi Gravity-puvussa. Start pohjassa sulkee tauon."""
    n.aja(8)
    n.aja(1, "a")
    n.aja(5)
    n.kunnes(lambda: tila(n) != 0xF, "start", enintaan=40)


def tauolle(n, viive):
    """Start, ja hyppy viive ruutua sen jälkeen (1-30). Hyppynappi jää pohjaan, kunnes kuva on pimeä."""
    n.aja(1, "start")
    n.aja(viive - 1)
    n.kunnes(lambda: tila(n) == 0xF, "a", enintaan=60)


def painovoima(n, viive=28):
    """Paluu tauolta hyppynappi pohjassa. Samus nousee, kun kuva palaa."""
    tauolle(n, viive)
    pois_puku(n)
    n.kunnes(lambda: tila(n) == 0x12, "a", enintaan=60)


def lenna(n, suunta, x, jalat):
    """Nousee ylös, kunnes jalat ovat kielekkeen yläpuolella, ja ohjaa sitten sen päälle."""
    n.kunnes(lambda: n.y + 21 < jalat - 8, "a", enintaan=200)
    n.kunnes(lambda: (n.x >= x) == (suunta == "oikea"), suunta, "a", enintaan=300)
    n.kunnes(lambda: maassa(n), enintaan=200)
    n.aja(6)


def taso_1(n):
    kohtaan(n, 168)
    painovoima(n, 24)
    lenna(n, "oikea", 210, 34 * 16)
    n.aja(20)
    kohtaan(n, 17 * 16)
    painovoima(n, 20)
    lenna(n, "oikea", 24 * 16 + 8, 29 * 16)
    n.aja(30)


def taso_2(n):
    kohtaan(n, 17 * 16 + 8)
    painovoima(n, 16)
    lenna(n, "oikea", 20 * 16 + 8, 17 * 16)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    kohtaan(n, 17 * 16 + 8)
    painovoima(n, 22)
    lenna(n, "oikea", 21 * 16 + 8, 30 * 16)
    kohtaan(n, 20 * 16 + 8)
    katso(n, "vasen")
    tauolle(n, 24)
    pois_puku(n)
    n.kunnes(lambda: n.x <= 18 * 16 + 8, "vasen", "a", enintaan=90)     # katto on kielekkeen yllä
    lenna(n, "vasen", 9 * 16 + 8, 17 * 16)
    n.kunnes(lambda: n.maalissa, "vasen")


def taso_4(n):
    kohtaan(n, 14 * 16)
    painovoima(n, 25)
    lenna(n, "oikea", 18 * 16 + 8, 25 * 16)
    n.kunnes(lambda: n.maalissa, "oikea")


def lavalle(n):
    """Tason 5 alku: wall jump -kuilu ylös laavan viereen."""
    n.kunnes(lambda: n.x >= 120, "oikea")
    n.aja(1, "oikea", "a")

    def ylos(pareja):
        for _ in range(pareja):
            n.seinahyppy("oikea")
            n.seinahyppy("vasen")
        n.kunnes(lambda: maassa(n), "oikea", "a")
    n.kokeile([lambda k=k: ylos(k) for k in (1, 2, 3)], lambda: n.y < 48 * 16)
    n.aja(10)
    kohtaan(n, 15 * 16 + 8)
    katso(n, "oikea")


def taso_5(n):
    lavalle(n)
    painovoima(n, 27)
    lenna(n, "oikea", 23 * 16, 28 * 16)
    n.kunnes(lambda: n.maalissa, "oikea")
