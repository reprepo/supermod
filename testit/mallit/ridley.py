"""Ridley: alkuosumat ja X-factor -mallisuoritukset. Käyttö: testit/mallitekija.py"""


def valitse_ase(n, haluttu):
    """Paina Select kunnes SelectedHUDItem == haluttu (2 = Super Missiles, 3 = Power Bombs)."""
    for _ in range(8):
        if n.lue("SelectedHUDItem") == haluttu:
            return
        n.aja(2, "select")
        n.aja(2)


def alku_xfactor(n, lataus_alku=126):
    """Ylittää lähtöviivan, asettuu Ridleyn kohdalle x~96, valitsee PB:n, laukaisee X-factorin ja väistää oikealle."""
    n.kunnes(lambda: n.lue("RI_Vaihe") in (2, 4), "oikea", enintaan=120)
    n.kunnes(lambda: n.x >= 90, "oikea", enintaan=80)
    n.aja(15)
    valitse_ase(n, 3)
    n.kunnes(lambda: n.lue("RI_Aika") >= lataus_alku, enintaan=180)
    pb0 = n.lue("PowerBombs")
    for _ in range(130):
        n.aja(1, "x")
        if n.lue("PowerBombs") < pb0:
            break
    # Väistä heti oikealle pois Ridleyn alta (0 vahinkoa, kaikki 4 palloa osuvat = 1200 dmg)
    for dt in range(55):
        n.aja(1, "oikea") if dt < 16 else n.aja(1)
        if n.lue("RI_SbaVahinko") >= 1200 and n.lue("SamusProjectile_ProjectileCounter") == 0:
            break


def taso_1(n):
    alku_xfactor(n, lataus_alku=126)
    n.aja(25)


def taso_2(n):
    alku_xfactor(n, lataus_alku=126)
    n.kunnes(lambda: n.lue("RI_Vaihe") == 5, enintaan=60)
    n.aja(20)
    n.kunnes(lambda: n.x >= 216, "oikea", enintaan=200)


def taso_3(n):
    alku_xfactor(n, lataus_alku=126)
    n.kunnes(lambda: n.lue("RI_Vaihe") == 3, enintaan=60)
    valitse_ase(n, 2)
    # Ammu 3+ Super Missileä Ridleyn rintaan sen noustessa (ylävasemmalle r+vasen tai suoraan ylös)
    odota = 0
    for _ in range(170):
        if n.lue("RI_Vaihe") == 5:
            break
        if odota > 0:
            odota -= 1
        rx, ry = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
        sx, sy = n.x, n.y
        cd = n.lue("SamusProjectile_CooldownTimer")
        if abs(rx - sx) <= 24:
            if cd == 0 and odota == 0:
                n.aja(2, "ylos")
                n.aja(2, "ylos", "x")
                odota = 12
            else:
                n.aja(1, "ylos")
        else:
            suunta = "vasen" if rx < sx else "oikea"
            if cd == 0 and odota == 0:
                n.aja(2, suunta, "r")
                n.aja(2, suunta, "r", "x")
                odota = 12
            else:
                n.aja(1, suunta, "r")
    n.kunnes(lambda: n.lue("RI_Vaihe") == 5, enintaan=60)
    n.aja(20)
    n.kunnes(lambda: n.x >= 216, "oikea", enintaan=200)


def taso_4(n):
    # 1. X-factor avauksessa (4/12 palloa = 1200 dmg, 0 vahinkoa)
    alku_xfactor(n, lataus_alku=126)
    # 2. Lisää X-factoreita lentävään Ridleyhyn kunnes 12 palloa (3600 dmg) osunut!
    for _ in range(5):
        if n.lue("RI_Vaihe") == 5:
            break
        # Odota edelliset pallot pois (max 200f), pysytellen Ridleyn lähellä
        for _ in range(200):
            if n.lue("RI_Vaihe") == 5 or n.lue("SamusProjectile_ProjectileCounter") == 0:
                break
            rx, ry = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
            sx = n.x
            kohde = max(64, min(192, rx))
            if sx < kohde - 8:
                n.aja(1, "oikea")
            elif sx > kohde + 8:
                n.aja(1, "vasen")
            else:
                n.aja(1)
        if n.lue("RI_Vaihe") == 5:
            break
        # Valitse Power Bomb ja lataa uusi X-factor (120 ruutua) tasanteella seisten/kävellen
        valitse_ase(n, 3)
        pb0 = n.lue("PowerBombs")
        if pb0 == 0:
            break
        for i in range(180):
            if n.lue("RI_Vaihe") == 5:
                break
            rx, ry = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
            sx = n.x
            kohde = max(64, min(192, rx))
            napit = ["x"]
            # Liiku Ridleyn X-kohdalle loppuvaiheessa (i >= 95), muuten pidä X tasaisesti pohjassa
            if i >= 95:
                if sx < kohde - 10:
                    napit.append("oikea")
                elif sx > kohde + 10:
                    napit.append("vasen")
                elif ry < 350 and n.lue("SamusYDirection") == 0:
                    napit.append("a")
            n.aja(1, *napit)
            if n.lue("PowerBombs") < pb0:
                break
        # Ohjaa pallot Ridleyn läpi seuraamalla Ridleyn X-koordinaattia ja hyppäämällä jos Ridley ylhäällä
        for dt in range(130):
            if n.lue("RI_Vaihe") == 5 or n.lue("SamusProjectile_ProjectileCounter") == 0:
                break
            rx, ry = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
            sx = n.x
            kohde = max(64, min(192, rx))
            if sx < kohde - 8:
                n.aja(1, "oikea")
            elif sx > kohde + 8:
                n.aja(1, "vasen")
            elif ry < 355 and dt % 32 < 16:
                n.aja(1, "a")
            else:
                n.aja(1)
    n.kunnes(lambda: n.lue("RI_Vaihe") == 5, enintaan=60)
    n.aja(20)
    n.kunnes(lambda: n.x >= 216, "oikea", enintaan=200)
