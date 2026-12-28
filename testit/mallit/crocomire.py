"""Crocomire quick killin mallisuoritukset. Käyttö: testit/mallitekija.py

Suu sulkeutuu 8 ruutua ensimmäisen osuman jälkeen. Kun Samus seisoo noin 100 pikselin päässä ja tähtää vinosti ylös, kaksi ohjusta
10 ruudun välein tai ohjus ja 12 ruudun päästä super osuvat molemmat samaan avautumiseen.
"""
ETAISYYS = 105
VALI = 10
REAKTIO = 8
OHJUS, SUPER = 1, 2
SYLKEE = 8                      # Crocomire_fightFunctionIndex
PALLON_PERAAN = 13


def vaihe(n):
    return n.lue("CR_Vaihe")


def etaisyys(n):
    return n.lue("Enemy_XPosition") - n.x


def suu_auki(n, muisti={}):
    """Onko Crocomiren kuvassa osuma-alue, johon ammus tehoaa. Luetaan ROMista: kuva -> osuma-alueet -> osuman rutiini."""
    kuva = n.lue("Enemy_spritemap")
    if kuva not in muisti:
        def sana(osoite):
            kohta = 0x24 * 0x8000 + (osoite & 0x7FFF)
            return int.from_bytes(n.peli._rom[kohta:kohta + 2], "little")
        suu = n.peli.osoite("EnemyShot_Crocomire_OpenMouth") & 0xFFFF
        alueet = [sana(kuva + 8 + 8 * i) for i in range(min(sana(kuva), 12))] if kuva >= 0x8000 else []
        muisti[kuva] = any(sana(a + 12 + 12 * j) == suu for a in alueet for j in range(min(sana(a), 8)))
    return muisti[kuva]


def perantyy(n):
    return n.lue("CR_Taakse") != 0


def seuraa(n, *muut, ero=ETAISYYS, paikallaan=False):
    """Yksi ruutu: Samus pitää etäisyyden ja tähtää vinosti ylös. Perääntyessä hän katsoo poispäin, joten sen jälkeen hän kääntyy takaisin."""
    d = etaisyys(n)
    selin = n.lue("PoseXDirection") & 0xFF == 4
    if d < ero - (0 if selin else 6) and not paikallaan:
        suunta = ("vasen",)
    else:
        suunta = ("oikea",) if selin or d > ero + (8 if paikallaan else 0) else ()
    n.aja(1, "r", *suunta, *muut)


def valitse(n, ase, ero=ETAISYYS):
    for _ in range(6):
        if n.lue("SelectedHUDItem") == ase:
            return
        for napit in (("select",), ("select",), (), (), ()):
            seuraa(n, *napit, ero=ero)
    raise TimeoutError(f"asetta {ase} ei voi valita")


def aloita(n):
    valitse_heti = n.lue("SelectedHUDItem") != OHJUS
    if valitse_heti:
        n.aja(3, "select")
        n.aja(3)
    n.kunnes(lambda: vaihe(n) == 2, "oikea", enintaan=60)


def sarja(n, laukauksia=2, super_viive=0, reaktio=REAKTIO, vali=VALI, ero=ETAISYYS):
    """Odottaa suun aukeamista ja ampuu: laukauksia ohjusta tai ohjuksen ja superin. Palaa, kun hän lähtee perääntymään tai suu on kiinni."""
    kiinni = False
    for _ in range(900):
        if vaihe(n) != 2 or kiinni and suu_auki(n):
            break
        kiinni = not suu_auki(n) and not perantyy(n) and ero - 12 <= etaisyys(n) <= ero + 5
        seuraa(n, ero=ero)
    if n.lue("Crocomire_fightFunctionIndex") == SYLKEE:
        pallo = n.lue("Crocomire_projectileCounter")      # tulipallo pysäyttää ohjuksen: ammutaan heti edellisen pallon perään
        for _ in range(60):
            if n.lue("Crocomire_projectileCounter") > pallo or not suu_auki(n):
                break
            seuraa(n, ero=ero)
        reaktio = PALLON_PERAAN
    laukaukset = [0, super_viive] if super_viive else [vali * i for i in range(laukauksia)]
    for ruutu in range(-reaktio, laukaukset[-1] + 28):
        napit = ["x"] * any(k <= ruutu < k + 3 for k in laukaukset)
        napit += ["select"] * (super_viive > 0 and ruutu in (4, 5))
        seuraa(n, *napit, ero=ero, paikallaan=ruutu <= laukaukset[-1] + 3)
    if super_viive and vaihe(n) == 2 and n.lue("Missiles"):
        valitse(n, OHJUS, ero)


def taistele(n, enintaan=60, **kwargs):
    """Sarjoja, kunnes Crocomire on perillä tai yritys epäonnistuu. Palauttaa työntöjen määrän."""
    for _ in range(enintaan):
        if vaihe(n) != 2:
            break
        sarja(n, **kwargs)
    return n.lue("CR_Tyonnot")


def taso_1(n):
    aloita(n)
    for _ in range(4):
        sarja(n)
    n.kunnes(lambda: n.lue("TG_Putki") > 0, enintaan=60)


def taso_2(n):
    aloita(n)
    taistele(n)
    n.kunnes(lambda: n.maalissa, enintaan=5)


taso_3 = taso_2


def taso_4(n):
    aloita(n)
    taistele(n, super_viive=12)
    n.kunnes(lambda: n.maalissa, enintaan=5)
