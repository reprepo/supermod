"""Slope sparkin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def tee_slopespark(n, pida=70):
    """Kävelee oikealle Ripperiin eteenpäin pitäen, vaihtaa 4 ruuduksi taakse + hyppyyn, irrottaa ja odottaa."""
    n.kunnes(lambda: n.lue("SamusInvincibilityTimer") > 0, "oikea", enintaan=300)
    n.aja(4, "vasen", "a")
    n.aja(pida)


def laukaise_ylos(n):
    """Laukaisee shinesparkin ylös ja kääntyy ylhäällä oikealle hyllylle."""
    n.aja(4, "ylos", "a")
    n.aja(25, "ylos")
    n.kunnes(lambda: n.liike != 0x1B, "oikea", enintaan=200)


def taso_1(n):
    tee_slopespark(n)
    laukaise_ylos(n)
    n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=200)
    n.aja(20)


def taso_2(n):
    tee_slopespark(n)
    laukaise_ylos(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_3(n):
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 4, "oikea", "b", enintaan=300)
    n.aja(4, "alas")
    n.aja(4)
    tee_slopespark(n)
    laukaise_ylos(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
