"""Underwater wall jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""

SEINA_X = 26 * 16 - 5          # x = 411 (oikean kiipeilyseinän pinta)
PINTA_Y = 12 * 16              # y = 192 (vedenpinta, yhden laatan tasanteen alapuolella)


def kiipea_seinalta(n, v=7, ai=2, h=1, b=3, max_hyppyja=90):
    """Kun Samus on jo seinällä voltissa, kiipeää vedenpinnan yli tasanteelle y = 11."""
    for _ in range(max_hyppyja):
        # Pintakerros (y <= PINTA_Y - 10 = 182): vaakaliike on jo kuivaa (nopeaa), jalat vielä vedessä (y+19 > 192)
        if n.y <= PINTA_Y - 10:
            break
        if v > ai:
            n.aja(v - ai, "vasen", "a")
        n.aja(ai, "vasen")
        n.aja(2, "vasen", "a")
        if n.liike != 0x14:
            for _ in range(45):
                n.aja(1, "oikea", "a")
                if n.x >= SEINA_X:
                    break
            continue
        if h:
            n.aja(h, "vasen", "a")
        n.aja(b, "oikea", "a")
    # Pintakerroksen (y = 182 -> 173) läpi: palaa seinään kiinni, lyhyt 2 ruudun vasen + a, heti oikealle
    for _ in range(25):
        if n.x >= 424 and n.lue("SamusYDirection") == 0:
            break
        for _ in range(50):
            n.aja(1, "oikea", "a")
            if n.x >= SEINA_X or (n.x >= 424 and n.lue("SamusYDirection") == 0):
                break
        if n.x >= 424 and n.lue("SamusYDirection") == 0:
            break
        n.aja(2, "vasen")
        n.aja(2, "vasen", "a")
        if n.liike == 0x14 and n.lue("SamusYSpeed") >= 2 and n.lue("SamusYDirection") == 1:
            # Kuiva seinähyppy lähti (y <= 173, vy = 5.64)! Lennetään reunan yli tasanteelle
            n.aja(5, "vasen", "a")
            n.kunnes(lambda: n.x >= 424 and n.lue("SamusYDirection") == 0, "oikea", "a", enintaan=90)
            break


def kiipea(n, v=7, ai=2, h=1, b=3, max_hyppyja=80):
    """Hyppää pohjalta voltilla seinään ja kiipeää tasanteelle."""
    n.aja(8, "oikea")
    n.aja(1, "oikea", "a")
    for _ in range(110):
        n.aja(1, "oikea", "a")
        if n.x >= SEINA_X and n.lue("SamusYDirection") == 2:
            break
    kiipea_seinalta(n, v=v, ai=ai, h=h, b=b, max_hyppyja=max_hyppyja)


def altaaseen(n, x_kohde=310):
    """Kävelee altaaseen ja pohjalle seinän lähelle."""
    n.kunnes(lambda: n.x >= 235 and n.lue("SamusYDirection") == 0, "oikea", enintaan=400)
    if x_kohde > 235:
        n.kunnes(lambda: n.x >= x_kohde, "oikea", enintaan=300)


def taso_1(n):
    altaaseen(n, 310)
    kiipea(n)
    n.aja(30)


def taso_2(n):
    altaaseen(n, 310)
    kiipea(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    altaaseen(n, 310)
    kiipea(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    # Pudota esteseinän ali vedenalaiselle lähtötasanteelle (x = 8..15, y = 21 -> Samus y = 315)
    n.kunnes(lambda: n.x >= 170, "oikea", enintaan=250)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.y >= 310, "oikea", enintaan=260)
    n.kunnes(lambda: n.x >= 224, "oikea")
    # Pyörimishyppy tappavan kuilun yli suoraan oikeaan seinään (x = 411)
    n.aja(6, "oikea")
    n.aja(1, "oikea", "a")
    for _ in range(160):
        n.aja(1, "oikea", "a")
        if n.x >= SEINA_X:
            break
    kiipea_seinalta(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    # Ilman Hi-Jumpia kokonaan veden alla (vesi 4): kiipeä vasenta seinää (x = 14*16+5 = 229) 5 laattaa ylös
    # ja hyppää oikealle maalitasanteelle (x = 17..30, y = 22 -> Samus y = 331)
    SEINA_VASEN = 14 * 16 + 5  # x = 229
    n.kunnes(lambda: n.x >= 295, "oikea", enintaan=300)
    # Kävele vasemmalle 35 px päähän seinästä ja hyppää voltilla seinään (x = 229)
    n.kunnes(lambda: n.x <= 268, "vasen", enintaan=150)
    n.aja(1, "vasen", "a")
    for _ in range(110):
        n.aja(1, "vasen", "a")
        if n.x <= SEINA_VASEN and n.lue("SamusYDirection") == 2:
            break
    # Kiipeä vasenta seinää ylös (peilikuvarytmi: oikea + a -> vasen) kunnes y <= 306 (reilusti yli y = 22:n = 352)
    for _ in range(110):
        if n.y <= 306:
            break
        n.aja(5, "oikea", "a")
        n.aja(2, "oikea")
        n.aja(2, "oikea", "a")
        if n.liike != 0x14:
            for _ in range(45):
                n.aja(1, "vasen", "a")
                if n.x <= SEINA_VASEN:
                    break
            continue
        n.aja(1, "oikea", "a")
        n.aja(3, "vasen", "a")
    # Viimeinen potku oikealle tasanteen yläpuolelle ja laskeutuminen (x >= 264, y == 331)
    for _ in range(30):
        if n.x <= SEINA_VASEN:
            break
        n.aja(1, "vasen", "a")
    n.aja(2, "oikea")
    n.aja(2, "oikea", "a")
    n.kunnes(lambda: n.x >= 264 and n.lue("SamusYDirection") == 0 and n.y <= 337, "oikea", "a", enintaan=150)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
