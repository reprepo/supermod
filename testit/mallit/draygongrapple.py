"""Draygon grapple killin mallisuoritukset. Käyttö: testit/mallitekija.py

Taso 1 (vapaa): tykit ovat valmiiksi rikki. Kävele oikean alatykin lähelle, valitse Grapple, anna liman osua ja
Draygonin tarttua, ja kiinnity yläviistoon oikealle kipinöivään tykkiin.
Tasot 2-3: riko oikea alatykki Super Missilellä (x ~ 368, yläviistoon oikealle), vaihda Grappleen, anna tarttua ja
tapa sähköllä. Taso 3 on ilman Gravitya (RBO).
"""
SUPER = 2
GRAPPLE = 4
OIKEA_YLA_TYKKI = 0x7E8806
OIKEA_TYKKI = 0x7E8808


def vaihe(n):
    return n.lue("DG_Vaihe")


def toiminto(n, nimi):
    return n.lue("DraygonBody_function") == (n.peli.osoite("Function_DraygonBody_" + nimi) & 0xFFFF)


def valitse(n, ase):
    for _ in range(8):
        if n.lue("SelectedHUDItem") == ase:
            return
        n.aja(2, "select")
        n.aja(4)
    raise TimeoutError(f"asetta {ase} ei voi valita")


def mene_x(n, kohde, toleranssi=6, *napit):
    for _ in range(450):
        if abs(n.x - kohde) <= toleranssi or vaihe(n) != 2:
            return
        suunta = "oikea" if n.x < kohde else "vasen"
        n.aja(1, suunta, *napit)


def aloita(n):
    n.kunnes(lambda: vaihe(n) == 1, enintaan=10)
    n.kunnes(lambda: vaihe(n) == 2, "oikea", enintaan=80)


def riko_oikea_tykki(n):
    """Rikkoo oikean ylätykin (29,15) ja tarvittaessa alatykin (29,21) Super Missilellä."""
    valitse(n, SUPER)
    # Oikea ylätykki (29,15): x=472, y=256 -> maasta x=285 yläviistoon r+x osuu suoraan 45° kulmassa!
    mene_x(n, 290, 4, "b")
    for x_k in (290, 276, 304):
        if n.lue(OIKEA_YLA_TYKKI) or vaihe(n) != 2:
            break
        mene_x(n, x_k, 4)
        n.aja(4, "oikea", "r")
        n.aja(2, "oikea", "r", "x")
        for _ in range(48):
            if n.lue(OIKEA_YLA_TYKKI) or vaihe(n) != 2:
                break
            n.aja(1, "r")


def tartu_ja_sahkota(n, x_odotus=385, enintaan=1400):
    """Odottaa limaa ja Draygonin otetta, kiinnittyy Grapplella rikottuun tykkiin ja pitää pohjassa kuolemaan asti."""
    valitse(n, GRAPPLE)
    mene_x(n, x_odotus, 5, "b")
    for f in range(enintaan):
        if vaihe(n) >= 3:
            return
        if n.lue("GrappleConnectedFlags") & 1:
            n.aja(1, "x")
            continue
        otteessa = (
            toiminto(n, "GrabbedSamus_MovingToTargetPosition")
            or toiminto(n, "GrabbedSamus_RisingSpiralMovement")
        )
        if otteessa:
            sx = n.x
            sy = n.lue("SamusYPosition")
            suunta = n.lue("DraygonBody_facingDirection")
            if suunta:
                # Katsoo oikealle -> oikea alatykki (464..479, 336..367): yläviistoon r+x osuu kun sx ~ 378..398
                if sx > 396:
                    n.aja(1)
                    continue
                ty = 352 if sy > 295 else 256
            else:
                # Katsoo vasemmalle -> vasen alatykki (32..47, 288..319) tai vasen ylätykki (32..47, 176..207)
                ty = 304 if sy > 240 else 192
            dy = sy - ty
            if f % 20 < 16:
                if dy > 22:
                    n.aja(1, "r", "x")
                elif dy < -22:
                    n.aja(1, "l", "x")
                else:
                    n.aja(1, "x")
            else:
                n.aja(1)
        else:
            if not n.lue("XSpeedDivisor") and abs(n.x - x_odotus) > 12:
                suunta = "oikea" if n.x < x_odotus else "vasen"
                n.aja(1, suunta)
            else:
                n.aja(1)


def taso_1(n):
    aloita(n)
    tartu_ja_sahkota(n, x_odotus=385)
    n.kunnes(lambda: n.lue("TG_Putki") > 0, enintaan=30)


def taso_2(n):
    aloita(n)
    riko_oikea_tykki(n)
    tartu_ja_sahkota(n, x_odotus=385)
    n.kunnes(lambda: n.maalissa, enintaan=30)


def taso_3(n):
    aloita(n)
    riko_oikea_tykki(n)
    tartu_ja_sahkota(n, x_odotus=385)
    n.kunnes(lambda: n.maalissa, enintaan=30)
