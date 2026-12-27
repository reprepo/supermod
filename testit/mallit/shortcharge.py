"""Short chargen mallisuoritukset. Käyttö: testit/mallitekija.py"""


def porras(n):
    return n.lue("SamusBoostCounter") & 0xFF


def lataa(n, kesto, suunta="oikea"):
    """Neljä napautusta. Jokainen kestää saman ajan ja päättyy ruutuun, jolla juoksuanimaatio alkaa alusta."""
    for tavoite in range(1, 5):
        n.kokeile([lambda viive=viive: (n.aja(viive, suunta), n.aja(kesto, suunta, "b")) for viive in range(40)],
                  lambda: porras(n) == tavoite)


def taso_1(n):
    """Vauhti oikealle, käännös seinällä ja vauhti takaisin."""
    lataa(n, 4)
    n.kunnes(lambda: n.x > 640, "oikea")
    n.aja(30)
    n.aja(2, "vasen")
    n.kunnes(lambda: n.liike == 1, "vasen")
    lataa(n, 4, "vasen")
    n.kunnes(lambda: n.x < 160, "vasen")
    n.aja(40)


def taso_2(n):
    lataa(n, 10)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_3(n):
    lataa(n, 6)
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_4(n):
    lataa(n, 3)
    n.kunnes(lambda: n.x >= 380, "oikea", "b")
    n.aja(12, "oikea", "b", "a")
    n.kunnes(lambda: n.maalissa, "oikea", "b")


def taso_5(n):
    """Lataus talteen kyykyssä, wall jump kuilua ylös ja shinespark ennen kuin lataus loppuu."""
    lataa(n, 6)
    n.kunnes(lambda: n.x >= 390, "oikea", "b")
    n.aja(8, "alas")
    n.aja(4, "ylos")
    n.kunnes(lambda: n.x >= 460, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", "a")
    n.aja(6)
    n.aja(3, "a")
    n.kunnes(lambda: n.maalissa, "oikea", "a")
