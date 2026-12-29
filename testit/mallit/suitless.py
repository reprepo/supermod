"""Suitless Maridian mallisuoritukset. Käyttö: testit/mallitekija.py"""


def _jalat(n):
    return n.y + n.lue("SamusYRadius")


def _vx(n):
    return n.lue("Enemy_XPosition")


def _vy(n):
    return n.lue("Enemy_YPosition")


def _jaa(n):
    return n.lue("Enemy_freezeTimer")


def ylitse_hiekan(n, kohde_x):
    """Kulkee vedenalaisen juoksuhiekan yli toistuvilla hypyillä."""
    i = 0
    while n.x < kohde_x and i < 900:
        napit = ["oikea"]
        if i % 24 < 20:
            napit.append("a")
        n.aja(1, *napit)
        i += 1
    assert n.x >= kohde_x, f"Ei päässyt kohtaan {kohde_x}: x={n.x} y={n.y}"


def hiekkapommitus(n, kuoppa_x, pohja_y, tunneli_loppu_x, yla_y):
    """Uppoaa juoksuhiekkaan pohjalle asti, morphaa, pommittaa lohkon, vierii läpi, nousee ja hyppää tasanteelle."""
    n.kunnes(lambda: n.x >= kuoppa_x, "oikea", enintaan=350)
    n.aja(3)
    n.aja(1, "alas")
    n.aja(12)
    n.aja(1, "alas")
    n.aja(12)
    # Uppoaa pohjalle asti oikeaa seinää vasten
    n.kunnes(lambda: n.y >= pohja_y, "oikea", enintaan=350)
    n.aja(15, "oikea")
    # Laske pommi ja odota räjähdys (70 ruutua)
    n.aja(2, "x")
    n.aja(70)
    # Vieri tunnelin läpi tyhjään tilaan
    n.kunnes(lambda: n.x >= tunneli_loppu_x, "oikea", enintaan=250)
    # Nouse ylös pallosta
    n.aja(2, "ylos")
    n.aja(12)
    n.aja(2, "ylos")
    n.aja(12)
    # Hyppää tasanteelle oikealle
    n.aja(1, "a", "oikea")
    for _ in range(140):
        if n.maalissa or (_jalat(n) <= yla_y + 2 and n.x >= tunneli_loppu_x + 12 and n.liike in (0, 1)):
            return
        napit = ["oikea"]
        if n.lue("SamusYDirection") != 2:
            napit.append("a")
        n.aja(1, *napit)
    raise AssertionError(f"Ei noussut tunnelista: x={n.x} jalat={_jalat(n)}")


def taso_1(n):
    ylitse_hiekan(n, 21 * 16)
    n.kunnes(lambda: n.lue("TG_Putki") >= 1, "oikea", enintaan=150)
    n.aja(15)


def taso_2(n):
    ylitse_hiekan(n, 42 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)


def taso_3(n):
    hiekkapommitus(n, kuoppa_x=13 * 16, pohja_y=12 * 16 + 7, tunneli_loppu_x=21 * 16, yla_y=10 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=250)


def taso_4(n):
    # 1) Ensimmäisen juoksuhiekka-altaan yli
    ylitse_hiekan(n, 21 * 16)
    n.kunnes(lambda: n.liike in (0, 1) and n.lue("SamusYDirection") == 0, enintaan=120)
    # 2) Jäädytä Ripper sopivaan kohtaan (x ~ 370) ja kiipeä ylätasanteelle (row 16)
    if n.x < 370:
        n.kunnes(lambda: n.x >= 368, "oikea", enintaan=250)
    else:
        n.kunnes(lambda: n.x <= 374, "vasen", enintaan=250)
    n.aja(2, "ylos")
    for _ in range(6):
        if _jaa(n) > 30:
            break
        n.kunnes(lambda: abs(_vx(n) - n.x) <= 6, "ylos", enintaan=600)
        n.aja(2, "ylos", "x")
        n.aja(12, "ylos")
    assert _jaa(n) > 30, f"Ripper ei jäätynyt: x={_vx(n)} samus={n.x}"
    ex = _vx(n)
    ey_top = _vy(n) - 4
    # Siirry hieman Ripperin vasemmalle puolelle ja hyppää täyskorkeuteen (101 px) päälle
    n.kunnes(lambda: n.x <= ex - 20, "vasen", enintaan=200)
    n.aja(2)
    n.aja(1, "a")
    for _ in range(180):
        if n.lue("SM_Ripper") and n.liike in (0, 1) and n.lue("SamusYDirection") == 0:
            break
        dx = ex - n.x
        napit = []
        if n.lue("SamusYDirection") == 1:
            napit.append("a")
        if _jalat(n) <= ey_top + 16:
            if dx > 2:
                napit.append("oikea")
            elif dx < -2:
                napit.append("vasen")
        n.aja(1, *napit)
    assert n.lue("SM_Ripper"), f"Ei päässyt Ripperin päälle: x={n.x} jalat={_jalat(n)} ex={ex} ey={ey_top}"
    # Hyppää ylätasanteelle (row 16, x >= 26*16+10)
    n.aja(1, "a", "oikea")
    for _ in range(160):
        if n.x >= 26 * 16 + 10 and _jalat(n) <= 16 * 16 + 2 and n.liike in (0, 1):
            break
        napit = []
        if n.lue("SamusYDirection") == 1:
            napit.append("a")
        if n.x < 26 * 16 - 10 or _jalat(n) <= 16 * 16 + 12:
            napit.append("oikea")
        n.aja(1, *napit)
    # 3) Toinen hiekkakuoppa + pommitunneli -> maaliin!
    hiekkapommitus(n, kuoppa_x=32 * 16 + 8, pohja_y=18 * 16 + 7, tunneli_loppu_x=39 * 16, yla_y=16 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=250)
