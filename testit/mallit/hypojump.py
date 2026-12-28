"""Hypo jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def viivastetty_hyppy(n, alku_x, viive=6, ylhaalle=True):
    """Juoksee kohtaan alku_x, volttihyppää oikeaan seinään, odottaa viive ruutua $0B-kuvassa ja kiertää ulkoneman."""
    n.kunnes(lambda: n.x >= alku_x, "oikea", enintaan=250)
    n.aja(1, "oikea", "a")
    n.kunnes_pysahtyy("oikea", enintaan=60)
    n.kunnes(lambda: n.lue("SamusAnimationFrame") == 0x0B, "vasen", enintaan=15)
    if viive > 0:
        n.aja(viive, "vasen")
    n.aja(1, "vasen", "a")
    if ylhaalle:
        n.aja(18, "vasen", "a")
        n.aja(22, "oikea", "a")
        n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=120)


def taso_1(n):
    viivastetty_hyppy(n, 17 * 16 + 14, viive=5, ylhaalle=False)
    n.aja(25, "vasen", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=120)
    n.aja(20)


def taso_2(n):
    viivastetty_hyppy(n, 17 * 16 + 14, viive=6)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)


def taso_3(n):
    viivastetty_hyppy(n, 18 * 16 + 6, viive=7)
    viivastetty_hyppy(n, 25 * 16 + 14, viive=7)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
