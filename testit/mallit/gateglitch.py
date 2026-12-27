"""Gate glitchin mallisuoritukset. Käyttö: testit/mallitekija.py"""
SUPERIT = 2                             # SelectedHUDItem
KOSKETUS = 21                           # Samuksen x portin vasemmasta reunasta, kun hän on kiinni portissa


def auki(n):
    return not n.lue("GG_Kiinni")


def valitse(n, ase):
    for _ in range(4):
        if n.lue("SelectedHUDItem") == ase:
            return
        n.aja(2, "select")
        n.aja(4)
    raise TimeoutError(f"ase {ase} ei tule valituksi")


def viereen(n, portti, vali):
    """Kävelee vasemmalle, kunnes portin kosketukseen on enintään vali pikseliä, ja pysähtyy."""
    kohta = portti * 16 + KOSKETUS
    n.kunnes(lambda: n.x <= kohta + vali + 14, "vasen")
    n.aja(10)
    for _ in range(30):
        if n.x <= kohta + vali:
            break
        n.aja(1, "vasen")
        n.aja(4)
    n.aja(6)


def sininen(n, portti):
    kohta = portti * 16 + KOSKETUS

    def yritys(vali, matka):
        viereen(n, portti, vali)
        n.aja(4, "r")
        n.kunnes(lambda: n.x <= kohta + matka, "r", "a", "vasen", enintaan=60)
        n.aja(2, "r", "a", "vasen", "x")
        n.aja(6, "vasen")
    n.kokeile([lambda v=v, m=m: yritys(v, m) for v in (18, 16, 14, 12) for m in (9, 8, 10, 7)], lambda: auki(n))


def vihrea(n, portti):
    """Pieni hyppy 2-5 pikselin päästä. Jos Samus on aivan kiinni, hän ottaa ensin askeleen taaksepäin."""
    kohta = portti * 16 + KOSKETUS

    def yritys(vali, viive, taakse):
        if n.x < kohta + 2:
            n.aja(taakse, "oikea")
            n.aja(6)
            n.aja(1, "vasen")
            n.aja(10)
        viereen(n, portti, vali)
        n.aja(4, "r")
        n.aja(viive, "r", "a")
        n.kunnes(lambda: n.x <= kohta, "r", "a", "vasen", enintaan=60)
        n.aja(2, "r", "a", "vasen", "x")
        n.aja(6, "vasen")
    n.kokeile([lambda v=v, k=k, t=t: yritys(v, k, t) for v in (6, 8, 7, 5) for k in (0, 2, 4) for t in (6, 7, 8, 9)], lambda: auki(n))


def napista(n, portti):
    """Portin läpi oikealle: ammutaan sen nappiin vasemmalta."""
    def yritys(vali, kesto):
        n.kunnes(lambda: n.x >= portti * 16 - vali, "oikea")
        n.aja(8)
        n.aja(kesto, "a")
        n.aja(2, "a", "x")
        n.aja(50)
    n.kokeile([lambda v=v, k=k: yritys(v, k) for v in (40, 56) for k in (8, 11, 14, 17, 20)], lambda: auki(n))
    n.kunnes(lambda: n.x >= portti * 16 + 80, "oikea")
    n.kunnes(lambda: not auki(n), enintaan=300)


def taso_1(n):
    napista(n, 10)
    sininen(n, 10)
    n.aja(60)
    n.kunnes(lambda: n.x < 100, "vasen")


def taso_2(n):
    n.kunnes(lambda: n.x >= 150, "oikea")
    sininen(n, 4)
    n.kunnes(lambda: n.maalissa, "vasen")


def taso_3(n):
    n.kunnes(lambda: n.x >= 150, "oikea")
    valitse(n, SUPERIT)
    vihrea(n, 4)
    n.kunnes(lambda: n.maalissa, "vasen")


def piikkien_yli(n, reuna, portti):
    """Volttihyppy vasemmalle portin viereen."""
    def hyppy(lahto, kesto):
        n.kunnes(lambda: n.x <= lahto, "vasen")
        n.aja(kesto, "vasen", "a")
        n.kunnes(lambda: n.liike in (0, 1, 0x15), "vasen", enintaan=60)
        n.aja(20)
    energia = n.lue("Energy")
    n.kokeile([lambda a=a, k=k: hyppy(reuna + a, k) for a in (8, 4, 12) for k in range(2, 24, 2)],
              lambda: n.lue("Energy") == energia and n.x < portti * 16 + 32)


def taso_4(n):
    n.kunnes(lambda: n.x >= 150, "oikea")
    valitse(n, SUPERIT)
    piikkien_yli(n, 112, 3)
    vihrea(n, 3)
    n.kunnes(lambda: n.maalissa, "vasen")


def taso_5(n):
    n.kunnes(lambda: n.x >= 200, "oikea", enintaan=200)
    n.kunnes(lambda: n.y >= 420, enintaan=200)
    n.aja(20)
    sininen(n, 9)
    n.aja(60)
    n.kunnes(lambda: n.x <= 150, "vasen")
    valitse(n, SUPERIT)
    piikkien_yli(n, 112, 3)
    vihrea(n, 3)
    n.kunnes(lambda: n.maalissa, "vasen")
