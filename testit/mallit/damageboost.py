"""Damage boostin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def maassa(n):
    return n.lue("SamusYDirection") == 0


def katso(n, suunta):
    if n.lue("PoseXDirection") & 0xFF != (4 if suunta == "vasen" else 8):
        n.aja(2, suunta)
    n.aja(12)


def kohtaan(n, x):
    """Kävelee kohtaan x muutaman pikselin tarkkuudella. Juoksu liukuu hetken, joten loppu tulee lyhyin painalluksin."""
    def suunta():
        return "oikea" if n.x < x else "vasen"
    n.kunnes(lambda: abs(n.x - x) <= 14, suunta())
    n.aja(12)
    for _ in range(30):
        if abs(n.x - x) <= 3:
            return
        n.aja(2, suunta())
        n.aja(8)
    raise TimeoutError(f"kohtaan {x} ei päästy: x {n.x}, y {n.y}")


def hyppaa(n, suunta, x, kohde, ylos=18):
    """Kohdasta x seuraavalle askelmalle: ensin ylös, jotta askelman reuna ei pysäytä, ja kohteen päälle."""
    kohtaan(n, x)
    katso(n, suunta)
    n.aja(ylos, "a")
    n.kunnes(lambda: (n.x >= kohde) == (suunta == "oikea"), suunta, "a")
    n.kunnes(lambda: maassa(n))
    n.aja(8)


def alle(n, x, katse):
    """Ripperin alle katsomaan poispäin maalista, ja odotus, kunnes Samus ei enää hohda."""
    kohtaan(n, x)
    katso(n, katse)
    n.kunnes(lambda: n.lue("SamusInvincibilityTimer") == 0)


def lento(n, suunta="oikea", viive=2):
    """Suoraan ylös ripperiin, ja osumasta poispäin hyppynappi yhä pohjassa."""
    n.kunnes(lambda: n.lue("SamusKnockbackTimer"), "a", enintaan=40)
    n.aja(viive, "a")
    n.aja(5, suunta, "a")
    n.kunnes(lambda: maassa(n), suunta, "a")


def taso_1(n):
    n.kunnes(lambda: n.x >= 23 * 16, "oikea")
    n.aja(20)
    lento(n, "vasen")
    n.kunnes(lambda: n.x >= 23 * 16, "oikea")
    n.kunnes(lambda: n.lue("SamusInvincibilityTimer") == 0)
    n.aja(20)
    lento(n, "vasen")
    n.aja(30)


def taso_2(n):
    hyppaa(n, "oikea", 244, 272)
    hyppaa(n, "vasen", 264, 204)
    hyppaa(n, "oikea", 218, 308, 11)
    alle(n, 19 * 16 + 8, "vasen")
    lento(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    hyppaa(n, "oikea", 182, 212)
    hyppaa(n, "oikea", 232, 270)
    hyppaa(n, "vasen", 264, 204)
    hyppaa(n, "oikea", 218, 308, 11)
    alle(n, 19 * 16 + 8, "vasen")
    lento(n)
    alle(n, 35 * 16 + 8, "vasen")
    lento(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def ripper_tulee(n, k, etaisyys):
    """Odottaa, että ripper k lentää vasemmalle enintään näin kaukana oikealla."""
    paikka = n.peli.osoite("Enemy_XPosition") + 64 * k
    ennen = n.lue(paikka)

    def tulee():
        nonlocal ennen
        nyt = n.lue(paikka)
        vasemmalle, ennen = nyt < ennen, nyt
        return vasemmalle and 0 < nyt - n.x <= etaisyys
    n.kunnes(tulee, enintaan=500)


def taso_4(n):
    hyppaa(n, "oikea", 146, 176)
    alle(n, 11 * 16 + 8, "vasen")
    ripper_tulee(n, 0, 24)
    lento(n)
    alle(n, 27 * 16 + 8, "vasen")
    lento(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    hyppaa(n, "oikea", 146, 176)
    alle(n, 11 * 16 + 8, "vasen")
    lento(n)
    n.kunnes(lambda: n.x >= 30 * 16 - 8, "oikea")
    n.aja(1, "oikea", "a")
    def ylos(pareja):
        for _ in range(pareja):
            n.seinahyppy("oikea")
            n.seinahyppy("vasen")
        n.kunnes(lambda: maassa(n), "oikea", "a")
    n.kokeile([lambda k=k: ylos(k) for k in (1, 2, 3)], lambda: n.y < 24 * 16 and n.lue("Energy") == 35)
    alle(n, 35 * 16 + 8, "vasen")
    lento(n)
    n.kunnes(lambda: n.maalissa, "oikea")
