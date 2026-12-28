"""Phantoon Dopplerin mallisuoritukset. Käyttö: testit/mallitekija.py

Phantoon lentää oikealta takaisin. Kun Samus lähtee kävelemään lennon ruudulla 200-222 ja ampuu 10-12 ruudun välein, osumia tulee
vähintään viisi. Ruudun 210 lähdöstä niitä tulee seitsemän.
"""
LAHTO = 208
ODOTUS = 41                 # Samuksen paikka vasemmassa reunassa
VALI, POHJASSA = 10, 4


def vaihe(n):
    return n.lue("PH_Vaihe")


def toiminto(n, nimi):
    return n.lue("Phantoon_function") == n.peli.osoite(f"Function_Phantoon_{nimi}") & 0xFFFF


def aloita(n):
    """Ohjukset valituiksi, lähtöviivan yli ja takaisin vasempaan reunaan."""
    n.aja(3, "select")
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=60)
    vasemmalle(n)


def vasemmalle(n):
    n.kunnes(lambda: n.x <= ODOTUS, "vasen")
    n.aja(2, "oikea")


def lento(n, lahto=LAHTO, vali=VALI):
    """Odottaa lennon ruutuun lahto ja kävelee ampuen Phantoonia kohti, kunnes lento loppuu. Palauttaa osumat."""
    n.kunnes(lambda: vaihe(n) == 2, enintaan=300)
    n.kunnes(lambda: n.lue("PH_Aika") >= lahto, enintaan=300)
    osumat = 0
    for ruutu in range(200):
        n.aja(1, "oikea", *["x"] * (ruutu % vali < POHJASSA))
        osumat = n.lue("PH_Osumat")
        if vaihe(n) != 2:
            break
    return osumat


def silmaan(n, viive=6):
    """Taso 4: ohjus auenneeseen silmään vinosti alhaalta. Osuu paikoista x 57-79 ja oikealta puolelta 97-121."""
    n.kunnes(lambda: n.x >= 58, "oikea")
    n.kunnes(lambda: toiminto(n, "Figure8_VulnerableWindow"), "r", enintaan=400)
    n.aja(viive, "r")
    n.aja(2, "r", "x")
    n.kunnes(lambda: vaihe(n) != 1, "r")


def taso_1(n):
    aloita(n)
    lento(n)
    n.aja(30)


def taso_2(n):
    aloita(n)
    lento(n)
    n.kunnes(lambda: n.maalissa, enintaan=5)


taso_3 = taso_2


def taso_4(n):
    aloita(n)
    silmaan(n)
    vasemmalle(n)
    lento(n)
    n.kunnes(lambda: n.maalissa, enintaan=5)
