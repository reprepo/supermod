"""Zebetite skipin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def clip_lapi(n):
    """Vino shinespark ulkoneman alta seinään (x=819), kyykky, lyhyt alas+A ja hyppy oikealle Zebetiten läpi."""
    n.kunnes(lambda: n.x >= 811, "oikea", "b", enintaan=220)
    n.aja(4, "oikea")
    n.aja(6, "a")
    n.aja(25, "a", "r")
    n.kunnes(lambda: n.lue("Pose") != 0xCD, "alas", enintaan=90)
    n.aja(4, "alas")
    n.aja(3, "alas", "a")
    n.aja(2, "alas")
    n.aja(25, "oikea", "a")
    n.aja(10, "oikea")


def lataa_suoralla(n):
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 >= 4, "oikea", "b", enintaan=300)
    n.aja(1, "alas")
    n.aja(6)


def taso_1(n):
    lataa_suoralla(n)
    clip_lapi(n)
    n.kunnes(lambda: n.lue("TG_Putki") >= 1, "oikea", enintaan=60)
    n.aja(10)


def taso_2(n):
    lataa_suoralla(n)
    clip_lapi(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)


def taso_3(n):
    # Lataa shinespark ennen piikkikuoppaa (cols 37..42 = x 592..687), hyppää kuopan yli ja tee Zebetite skip
    lataa_suoralla(n)
    n.kunnes(lambda: n.x >= 575, "oikea", "b", enintaan=120)
    n.aja(16, "oikea", "b", "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b", enintaan=80)
    clip_lapi(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)
