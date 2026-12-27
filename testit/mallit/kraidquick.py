"""Kraid quick killin mallisuoritukset. Käyttö: testit/mallitekija.py

Säde päähän avaa suun 62 ruudun päästä. Ammus osuu suuhun, kun Samuksen y on 341-352: 15 ruudun hypyssä hän on siinä 19 ruutua,
joten yhteen hyppyyn mahtuu kaksi laukausta.
"""
HYPPY = 15
KAISTALLA = 12              # hypyn ruutu, jolla ammutaan ensimmäinen


def toiminto(n, nimi):
    return n.lue("Kraid_function") == n.peli.osoite(nimi) & 0xFFFF


def hyppy(n, *laukaukset, vaihto=None):
    """Hyppää ja ampuu hypyn ruuduilla laukaukset. vaihto = ruutu, jolla ase vaihdetaan."""
    for ruutu in range(70):
        napit = ["a"] * (ruutu < HYPPY) + ["x"] * any(ruutu in (k, k + 1) for k in laukaukset)
        n.aja(1, *napit, *["select"] * (vaihto is not None and ruutu in (vaihto, vaihto + 1)))
        if ruutu > max(HYPPY, *laukaukset) and n.lue("SamusYDirection") == 0:
            return


def valitse(n, ase):
    """0 = säde, 1 = ohjukset, 2 = superohjukset."""
    n.kunnes(lambda: toiminto(n, "Function_Kraid_KraidShot_GlowEye") or ase == 0, enintaan=60)
    for _ in range(4):
        if n.lue("SelectedHUDItem") == ase:
            return
        n.aja(2, "select")
        n.aja(3)
    raise TimeoutError(f"asetta {ase} ei voi valita")


def taisteluun(n):
    n.kunnes(lambda: n.x >= 50, "oikea")                # liukuu noin 16 pikseliä
    n.kunnes(lambda: toiminto(n, "Function_Kraid_MainLoop_Thinking"), enintaan=1500)


def avaa_suu(n, ase, ennen):
    """Ampuu säteen päähän ja valitsee aseen. Palaa, kun suun aukeamiseen on ennen ruutua."""
    for yritys in range(4):
        hyppy(n, KAISTALLA)                             # maasta ammuttu säde osuu usein käteen, hypystäkin joskus
        try:
            n.kunnes(lambda: toiminto(n, "Function_Kraid_KraidShot_GlowEye"), enintaan=60)
            break
        except TimeoutError:
            if yritys == 3:
                raise
    valitse(n, ase)
    n.kunnes(lambda: toiminto(n, "Function_Kraid_KraidShot_UnglowEye"))
    n.aja(32 - ennen)


def nelja_superia(n):
    taisteluun(n)
    avaa_suu(n, 2, 2)
    hyppy(n, KAISTALLA, KAISTALLA + 21)
    hyppy(n, KAISTALLA, KAISTALLA + 21)


def ovelle(n):
    """Kraid vajoaa, ja oikea ovi tulee näkyviin."""
    n.aja(260)


def taso_1(n):
    nelja_superia(n)
    ovelle(n)


def taso_2(n):
    nelja_superia(n)
    n.kunnes(lambda: n.maalissa)


def taso_3(n):
    nelja_superia(n)
    n.kunnes(lambda: n.maalissa)


def taso_4(n):
    nelja_superia(n)
    n.kunnes(lambda: n.maalissa)


def taso_5(n):
    """Ensimmäinen ohjus ei vielä laukaise nousua, joten sen hetkellä ei ole väliä. Toinen osuu seuraavalla avautumisella ajoissa."""
    taisteluun(n)
    avaa_suu(n, 1, 4)
    hyppy(n, 11)
    valitse(n, 0)
    n.kunnes(lambda: toiminto(n, "Function_Kraid_MainLoop_Thinking"))
    avaa_suu(n, 1, 6)
    hyppy(n, 11, 27, vaihto=14)
    hyppy(n, KAISTALLA, KAISTALLA + 21)
    n.kunnes(lambda: n.maalissa, enintaan=60)
