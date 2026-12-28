"""Baby skipin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def _torju_ja_juokse(n, lopeta_x, eka_juoksu=12, eka_hyppy=18, sj_alas=16, sj_ylos=12):
    n.aja(eka_juoksu, "oikea", "b")
    n.aja(eka_hyppy, "oikea", "b", "a")
    for _ in range(25):
        if n.maalissa or n.lue("TG_Putki") >= 1 or n.lue("BK_Kiinni"):
            break
        if n.x < lopeta_x:
            n.aja(sj_alas, "oikea", "b")
            if n.maalissa or n.lue("TG_Putki") >= 1 or n.lue("BK_Kiinni"):
                break
            if n.x < lopeta_x:
                n.aja(sj_ylos, "oikea", "b", "a")
        else:
            break


def taso_1(n):
    _torju_ja_juokse(n, lopeta_x=600)
    n.kunnes(lambda: n.lue("TG_Putki") >= 1, "oikea", "b", enintaan=60)
    n.aja(10)


def taso_2(n):
    _torju_ja_juokse(n, lopeta_x=260)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=220)


def taso_3(n):
    _torju_ja_juokse(n, lopeta_x=395, eka_juoksu=12, eka_hyppy=16, sj_alas=16, sj_ylos=12)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=220)
