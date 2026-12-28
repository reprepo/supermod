"""Botwoon X-factor & D-factor -mallisuoritukset. Käyttö: testit/mallitekija.py"""


def valitse_ase(n, haluttu):
    """Paina Select kunnes SelectedHUDItem == haluttu (2 = Super Missiles, 3 = Power Bombs)."""
    for _ in range(8):
        if n.lue("SelectedHUDItem") == haluttu:
            return
        n.aja(2, "select")
        n.aja(2)


def xfactor_reikaan(n, lataus_alku=144, h_ennen=14):
    """Ylittää lähtöviivan, asettuu reiän 0 alle, valitsee Power Bombin ja tekee 0-vahingon 4-osuman X-factorin."""
    n.kunnes(lambda: n.lue("BO_Vaihe") == 2, "oikea", enintaan=120)
    n.kunnes(lambda: n.x >= 56, "oikea", enintaan=60)
    n.aja(15)
    valitse_ase(n, 3)
    n.kunnes(lambda: n.lue("BO_Aika") >= lataus_alku, enintaan=200)
    # Lataa Wave SBA (120 ruutua), hyppää lopussa reiän 0 korkeudelle
    for i in range(130):
        if i >= 120 - h_ennen:
            n.aja(1, "x", "a")
        else:
            n.aja(1, "x")
        if n.lue("BO_Laukaisu") != 0:
            break
    # Väistä heti vasemmalle pois Botwoonin pään tieltä (0 vahinkoa, D-factor)
    for dt in range(50):
        if dt < 22:
            n.aja(1, "vasen")
        else:
            n.aja(1)
        if n.lue("BO_Vaihe") != 2:
            break


def taso_1(n):
    xfactor_reikaan(n, lataus_alku=144)
    n.aja(30)


def taso_2(n):
    xfactor_reikaan(n, lataus_alku=144)
    n.kunnes(lambda: n.lue("BO_Vaihe") == 4, enintaan=60)
    n.aja(20)
    n.kunnes(lambda: n.x >= 460, "oikea", enintaan=300)


def taso_3(n):
    xfactor_reikaan(n, lataus_alku=144)
    n.kunnes(lambda: n.lue("BO_Vaihe") == 4, enintaan=60)
    n.aja(20)
    n.kunnes(lambda: n.x >= 460, "oikea", enintaan=300)


def vartalo_tiella(n, sx, sy, bx, by):
    """True jos jokin Botwoonin vartalopallo on Samuksen ja pään välisellä ampumalinjalla."""
    body_id = n.peli.osoite("EnemyProjectile_BotwoonsBody") & 0xFFFF
    id_alku = n.peli.osoite("EnemyProjectile_ID")
    x_alku = n.peli.osoite("EnemyProjectile_XPositions")
    y_alku = n.peli.osoite("EnemyProjectile_YPositions")
    ax, ay = sx, sy - 6
    vx, vy = bx - ax, by - ay
    pituus2 = vx * vx + vy * vy
    if pituus2 < 1:
        return False
    for k in range(18):
        if n.peli.lue(id_alku + 2 * k) != body_id:
            continue
        px = n.peli.lue(x_alku + 2 * k)
        py = n.peli.lue(y_alku + 2 * k)
        if px == 0 and py == 0:
            continue
        # Projektio janalle (0..1)
        t = ((px - ax) * vx + (py - ay) * vy) / pituus2
        if 0.05 < t < 0.92:
            cx, cy = ax + t * vx, ay + t * vy
            if (px - cx) ** 2 + (py - cy) ** 2 <= 18 ** 2:
                return True
    return False


def viimeistele_supereilla(n):
    """Vaihtaa Super Missileihin ja viimeistelee Botwoonin (1800 HP = 6 Superia), varoen vartaloa."""
    valitse_ase(n, 2)
    sylky_fn = n.peli.osoite("Function_Botwoon_Spitting") & 0xFFFF
    ed_bx, ed_by = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
    odota_laukaus = 0
    for _ in range(1400):
        if n.lue("BO_Vaihe") == 4:
            break
        bx, by = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
        vx, vy = bx - ed_bx, by - ed_by
        ed_bx, ed_by = bx, by
        if odota_laukaus > 0:
            odota_laukaus -= 1
        # Odota kun Botwoon on piilossa seinän takana
        if (n.lue("Enemy_properties") & 0x0400) != 0:
            if n.x < 110:
                n.aja(1, "oikea")
            elif n.x > 130:
                n.aja(1, "vasen")
            else:
                n.aja(1)
            continue
        sx, sy = n.x, n.y
        cd = n.lue("SamusProjectile_CooldownTimer")
        sylkee = (n.lue("Botwoon_function") == sylky_fn)
        px = bx + 3 * vx
        py = by + 3 * vy
        dx = px - sx
        dy = py - (sy - 6)
        vapaa = not vartalo_tiella(n, sx, sy, px, py)
        # 1. Sylkivä Botwoon on paikallaan reiässä (varma osuma, ei vartaloa tiellä!)
        if sylkee:
            if by >= 165:
                # Pohjareikä (128, 176): mene 55-80 px sivulle ja ammu suoraan vaakaan
                kohde_x = 188 if sx >= bx else 64
                if abs(sx - kohde_x) > 8:
                    n.aja(1, "oikea" if kohde_x > sx else "vasen")
                    continue
                suunta = "vasen" if bx < sx else "oikea"
                if cd == 0 and odota_laukaus == 0 and n.lue("SamusYDirection") == 0:
                    n.aja(2, suunta)
                    n.aja(2, suunta, "x")
                    odota_laukaus = 20
                    ed_bx, ed_by = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
                else:
                    n.aja(1, suunta)
                continue
            else:
                # Ylä-, vasen tai oikea reikä: mene suoraan alle ja ammu ylös!
                if abs(bx - sx) > 4:
                    n.aja(1, "oikea" if bx > sx else "vasen")
                    continue
                if cd == 0 and odota_laukaus == 0 and n.lue("SamusYDirection") == 0:
                    n.aja(2, "ylos")
                    n.aja(2, "ylos", "x")
                    odota_laukaus = 18
                    ed_bx, ed_by = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
                else:
                    n.aja(1, "ylos")
                continue
        # 2. Liikkuva Botwoon (HP < 1500 ei sylje, nopeus 3-4 px/f): ammu ylös tai vaakaan kun vartalo ei ole tiellä
        if vapaa and py < sy - 18 and abs(dx) <= 6 and abs(bx - sx) <= 28 and cd == 0 and odota_laukaus == 0 and n.lue("SamusYDirection") == 0:
            n.aja(2, "ylos")
            n.aja(2, "ylos", "x")
            odota_laukaus = 16
            ed_bx, ed_by = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
            continue
        if vapaa and abs(dy) <= 10 and 24 <= abs(dx) <= 80 and cd == 0 and odota_laukaus == 0 and n.lue("SamusYDirection") == 0:
            suunta = "oikea" if dx > 0 else "vasen"
            n.aja(2, suunta)
            n.aja(2, suunta, "x")
            odota_laukaus = 16
            ed_bx, ed_by = n.lue("Enemy_XPosition"), n.lue("Enemy_YPosition")
            continue
        # Liiku kohti pään X-koordinaattia (tai pois alta jos pää on lattiassa)
        if by >= 170:
            kohde_x = 190 if sx >= bx else 56
            if sx < kohde_x - 4:
                n.aja(1, "oikea")
            elif sx > kohde_x + 4:
                n.aja(1, "vasen")
            else:
                n.aja(1)
        else:
            if px > sx + 4:
                n.aja(1, "oikea")
            elif px < sx - 4:
                n.aja(1, "vasen")
            else:
                n.aja(1, "ylos")


def taso_4(n):
    xfactor_reikaan(n, lataus_alku=144)
    n.kunnes(lambda: n.lue("BO_Vaihe") == 3, enintaan=60)
    viimeistele_supereilla(n)
    n.kunnes(lambda: n.lue("BO_Vaihe") == 4, enintaan=60)
    n.aja(20)
    n.kunnes(lambda: n.x >= 460, "oikea", enintaan=300)
