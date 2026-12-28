"""Mochtroid clipin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def mochtroid_paikka(n, slotti=0):
    """Aktiivisen Mochtroidin (x, y, freezeTimer) RAMista."""
    ex = n.peli.lue(n.peli.osoite("Enemy_XPosition") + slotti)
    ey = n.peli.lue(n.peli.osoite("Enemy_YPosition") + slotti)
    frz = n.peli.lue(n.peli.osoite("Enemy_freezeTimer") + slotti)
    return ex, ey, frz


def jaadyta(n, slotti=0):
    """Kyykistyy, odottaa että Mochtroid asettuu Samuksen keskikohtaan ja jäädyttää sen kulmanapilla."""
    n.aja(4, "alas")
    n.aja(6)
    n.kunnes(lambda: abs(mochtroid_paikka(n, slotti)[0] - n.x) <= 1 and abs(mochtroid_paikka(n, slotti)[1] - n.y) <= 1, enintaan=300)
    n.aja(2, "r")
    for _ in range(6):
        n.aja(2, "r", "x")
        n.aja(14, "r")
        if mochtroid_paikka(n, slotti)[2]:
            break
    else:
        raise TimeoutError("Mochtroid ei jäätynyt")


def paalle_ja_lapi(n, katto, slotti=0):
    """Hyppää tähdätystä kyykystä, painaa alas 2 ruudun päästä, nousee seisomaan ja hyppää katon läpi."""
    n.aja(2, "r")
    n.aja(2, "a")
    n.aja(8, "a", "alas")
    n.aja(20, "alas")
    n.aja(4, "ylos")
    n.aja(4)
    n.kunnes(lambda: n.y + n.lue("SamusYRadius") <= katto - 16, "a", enintaan=30)
    n.aja(4, "a")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)


def klippaa(n, katto, slotti=0):
    jaadyta(n, slotti)
    paalle_ja_lapi(n, katto, slotti)


def taso_1(n):
    n.kunnes(lambda: n.x >= 268, "oikea")
    klippaa(n, 10 * 16)
    n.aja(20)
    # Paluu alas ja toinen kerta (vapaa taso)
    n.kunnes(lambda: n.x <= 160, "vasen", enintaan=300)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0)
    n.kunnes(lambda: n.x <= 50, "vasen", enintaan=300)
    n.kunnes(lambda: n.x >= 268, "oikea", enintaan=400)
    klippaa(n, 10 * 16)
    n.aja(40)


def taso_2(n):
    n.kunnes(lambda: n.x >= 280, "oikea")
    klippaa(n, 10 * 16)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 280, "oikea")
    klippaa(n, 26 * 16, slotti=0)
    n.aja(10)
    klippaa(n, 22 * 16, slotti=0x40)
    n.kunnes(lambda: n.maalissa, "oikea")
