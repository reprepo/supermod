"""Climbing with frozen enemies -mallisuoritukset. Käyttö: testit/mallitekija.py"""


def _vx(n, idx):
    return n.peli.lue(n.peli.osoite("Enemy_XPosition") + idx * 0x40)


def _vy(n, idx):
    return n.peli.lue(n.peli.osoite("Enemy_YPosition") + idx * 0x40)


def _jaa(n, idx):
    return n.peli.lue(n.peli.osoite("Enemy_freezeTimer") + idx * 0x40)


def _jalat(n):
    return n.y + n.lue("SamusYRadius")


def kavele_kohtaan(n, kohde_x, juokse=False):
    napit = ("b",) if juokse else ()
    if n.x < kohde_x - 3:
        n.kunnes(lambda: n.x >= kohde_x - 2, "oikea", *napit, enintaan=400)
    elif n.x > kohde_x + 3:
        n.kunnes(lambda: n.x <= kohde_x + 2, "vasen", *napit, enintaan=400)


def jaadyta_ylos(n, idx, kohde_x):
    """Menee kohtaan kohde_x, tähtää ylös ja ampuu heti kun vihollinen idx saapuu yläpuolelle."""
    kavele_kohtaan(n, kohde_x, juokse=True)
    n.aja(2, "ylos")
    for _ in range(6):
        if _jaa(n, idx) > 30:
            return
        n.kunnes(lambda: abs(_vx(n, idx) - n.x) <= 6, "ylos", enintaan=600)
        n.aja(2, "ylos", "x")
        n.aja(12, "ylos")
        if _jaa(n, idx) > 30:
            return
    raise AssertionError(f"Vihollinen {idx} ei jäätynyt: x={_vx(n, idx)} y={_vy(n, idx)} samus=({n.x},{n.y})")


def jaadyta_paalta(n, idx, min_x, max_x):
    """Jäädyttää ylemmän Ripperin 45° yläviistoon seisten alemman vihollisen päällä."""
    vasemmalle = n.x >= 270
    if vasemmalle and n.peli.lue(0x7E0A1E, 1) == 8:
        n.aja(1, "vasen")
    elif not vasemmalle and n.peli.lue(0x7E0A1E, 1) == 4:
        n.aja(1, "oikea")
    for _ in range(450):
        if _jaa(n, idx) > 30:
            return
        vx = _vx(n, idx)
        dx = (n.x - vx) if vasemmalle else (vx - n.x)
        if min_x <= vx <= max_x and 18 <= dx <= 36:
            n.aja(1, "r", "x")
            n.aja(4, "r")
        else:
            n.aja(1, "r")
    raise AssertionError(f"Vihollinen {idx} ei jäätynyt päältä: x={_vx(n, idx)} y={_vy(n, idx)} samus=({n.x},{n.y})")


def hyppaa_paalle(n, idx, vesi=False):
    """Hyppää jäädytetyn vihollisen idx päälle."""
    ex = _vx(n, idx)
    eh = n.peli.lue(n.peli.osoite("Enemy_YHitboxRadius") + idx * 0x40)
    ey_top = _vy(n, idx) - eh
    if _jalat(n) >= 428:
        sivu = ex - (30 if not vesi else 26)
        if sivu < 40:
            sivu = ex + 28
        kavele_kohtaan(n, sivu)
    suunta = "oikea" if n.x < ex else "vasen"
    # Pieni alkuliike sivuun vain jos ollaan suoraan vihollisen alla (esim. toisen vihollisen päältä)
    ohjaus_y = ey_top + (26 if not vesi else 34)
    n.aja(1, "a")
    for _ in range(140):
        if (n.lue("FC_Seisottu") & (1 << idx)) and n.liike in (0, 1) and n.lue("SamusYDirection") == 0:
            n.aja(3)
            return
        dx = ex - n.x
        napit = []
        if _jalat(n) > ey_top - 4 and n.lue("SamusYDirection") != 2:
            napit.append("a")
        if _jalat(n) <= ohjaus_y or abs(dx) >= (34 if vesi else 24):
            if dx > 2:
                napit.append("oikea")
            elif dx < -2:
                napit.append("vasen")
        n.aja(1, *napit)
    raise AssertionError(f"Ei päässyt vihollisen {idx} päälle: samus=({n.x},{_jalat(n)}) vih=({ex},{ey_top}) seis={n.lue('FC_Seisottu')}")


def hyppaa_tasanteelle(n, yla_y, vesi=False):
    """Hyppää jäädytetyltä viholliselta oikealle ylätasanteelle (x >= 19*16+10, jalat <= yla_y)."""
    n.aja(1, "a", "oikea")
    for _ in range(140):
        if n.x >= 19 * 16 + 10 and _jalat(n) <= yla_y + 2 and n.liike in (0, 1):
            return
        napit = []
        if _jalat(n) > yla_y - 8 and n.lue("SamusYDirection") != 2:
            napit.append("a")
        if n.x < 292 or _jalat(n) <= yla_y + 6:
            napit.append("oikea")
        n.aja(1, *napit)
    raise AssertionError(f"Ei päässyt ylätasanteelle {yla_y}: samus=({n.x},{_jalat(n)})")


def pudota_ja_jaadyta_sciser(n, haluttu_y, vesi=False):
    """Ampuu Super Missilen seinään pudottaakseen Zeelan, palaa Ice Beamiin ja jäädyttää seinälle."""
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=300)
    if vesi:
        kavele_kohtaan(n, 255, juokse=True)
    n.kunnes(lambda: _vx(n, 0) >= 256 or _vy(n, 0) >= 260, enintaan=300)
    n.aja(1, "oikea")
    n.aja(2, "select")
    n.aja(4)
    n.aja(2, "x")
    n.aja(4)
    if n.peli.lue(0x7E09D2) != 0:
        n.aja(2, "select")
        n.aja(4)
    n.kunnes(lambda: _vy(n, 0) >= 416, enintaan=150)
    if not vesi:
        kavele_kohtaan(n, 235, juokse=True)
    # Odota että Zeela kiipeää oikeaa seinää ylös
    n.kunnes(lambda: _vx(n, 0) >= 290 and _vy(n, 0) <= haluttu_y + (20 if vesi else 12), enintaan=450)
    # Kävele seinään kiinni (x=295, suoraan Zeelan hitboxin x=296 alla) ja ammu ylös!
    kavele_kohtaan(n, 296, juokse=True)
    n.aja(2, "ylos")
    for _ in range(10):
        if _jaa(n, 0) > 30:
            return
        n.aja(2, "ylos", "x")
        n.aja(8, "ylos")
        if _jaa(n, 0) > 30:
            return
    raise AssertionError(f"Zeela ei jäätynyt: x={_vx(n,0)} y={_vy(n,0)} samus=({n.x},{n.y}) hud={n.peli.lue(0x7E09D2)}")


def taso_1(n):
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
    jaadyta_ylos(n, 0, kohde_x=270)
    hyppaa_paalle(n, 0)
    hyppaa_tasanteelle(n, 17 * 16)
    n.aja(15, "oikea")


def taso_2(n):
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
    jaadyta_ylos(n, 0, kohde_x=245)
    hyppaa_paalle(n, 0)
    jaadyta_paalta(n, 1, min_x=265, max_x=285)
    hyppaa_paalle(n, 1)
    hyppaa_tasanteelle(n, 12 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=200)


def taso_3(n):
    pudota_ja_jaadyta_sciser(n, haluttu_y=360)
    hyppaa_paalle(n, 0)
    hyppaa_tasanteelle(n, 16 * 16)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=200)


def taso_4(n):
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=300)
    jaadyta_ylos(n, 0, kohde_x=232)
    hyppaa_paalle(n, 0, vesi=True)
    jaadyta_paalta(n, 1, min_x=235, max_x=275)
    hyppaa_paalle(n, 1, vesi=True)
    jaadyta_paalta(n, 2, min_x=250, max_x=290)
    hyppaa_paalle(n, 2, vesi=True)
    hyppaa_tasanteelle(n, 16 * 16, vesi=True)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=350)


def taso_5(n):
    pudota_ja_jaadyta_sciser(n, haluttu_y=404, vesi=True)
    hyppaa_paalle(n, 0, vesi=True)
    # Zeelalta (x~296) Ripper 1 jäädytetään vasemmalle yläviistoon (suoraan ylös tai vasen+r)
    if n.peli.lue(0x7E0A1E, 1) == 8:
        n.aja(1, "vasen")
    dx_kohde = max(12, (_jalat(n) - 24) - _vy(n, 1))
    n.kunnes(lambda: 245 <= _vx(n, 1) <= 285 and abs((n.x - _vx(n, 1)) - dx_kohde) <= 8, "r", enintaan=600)
    n.aja(2, "r", "x")
    n.aja(10, "r")
    assert _jaa(n, 1) > 30, f"Ripper 1 ei jäätynyt: x={_vx(n,1)} samus={n.x}"
    hyppaa_paalle(n, 1, vesi=True)
    jaadyta_paalta(n, 2, min_x=250, max_x=296)
    hyppaa_paalle(n, 2, vesi=True)
    hyppaa_tasanteelle(n, 16 * 16, vesi=True)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=350)
