"""R-Moden mallisuoritukset. Käyttö: testit/mallitekija.py"""


def aktivoi(n, kyykky=False):
    """Kävele kynnykselle, avaa X-Ray ja pidä se pohjassa yli varatankin täytön (R-Mode)."""
    n.kunnes(lambda: n.x >= 162, "oikea")
    if kyykky:
        n.aja(4, "alas")
    n.aja(2, "b")
    n.aja(36, "b")


def taso_1(n):
    aktivoi(n)
    n.aja(12)


def taso_2(n):
    aktivoi(n)
    n.aja(10)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    aktivoi(n, kyykky=True)
    n.aja(2, "vasen", "b")
    n.aja(10, "vasen")
    n.kunnes(lambda: n.maalissa, "oikea")
