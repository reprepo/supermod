"""Doorskipin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def valmistele(n):
    """Lataa Shinespark kiitoradalla, kävele merkin kohdalle (x=384) ja palaa tauolta GS $12 alkuun."""
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 4, "oikea", "b")
    n.aja(1, "alas")
    n.aja(12)
    n.aja(2, "ylos")
    n.aja(2)
    n.kunnes(lambda: n.x <= 400, "vasen")
    n.aja(12)
    n.aja(2, "oikea")
    n.aja(10)
    n.kunnes(lambda: n.lue("GameState") == 0x0F, "start", enintaan=60)
    n.aja(40)
    n.kunnes(lambda: n.lue("GameState") != 0x0F, "start", enintaan=60)
    n.kunnes(lambda: n.lue("GameState") == 0x12, enintaan=120)


def taso_1(n):
    valmistele(n)
    n.aja(1)
    n.aja(6, "a")
    n.aja(40, "a", "oikea")


def taso_2(n):
    valmistele(n)
    n.aja(1)
    n.aja(6, "a")
    n.aja(40, "a", "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")
