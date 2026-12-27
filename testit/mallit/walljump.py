"""Wall jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def taso_1(n):
    """Kapean kuilun pohjalta seinien välissä ylös ja takaisin alas."""
    n.kunnes(lambda: n.x >= 104, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", "a")
    n.aja(30)


def taso_2(n):
    n.kunnes(lambda: n.x >= 136, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
