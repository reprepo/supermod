"""Murder beamin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle

TAUKO, SAAPPAAT, KAIKKI = 0xF, 3, 0x100F
PAA = 0x40                      # Mother Brainin pää on toinen vihollinen
SATEEN_PAIKKA = 12              # säde jää näin paljon Samuksen vasemmalle puolelle
OSUU = 14                       # säde osuu, kun se on enintään näin kaukana pään keskeltä


def ammu(n, x):
    """Kävelee paikkaan x, kääntyy vasemmalle ja ampuu täydellä latauksella."""
    paikalle(n, x + 8)
    n.kunnes(lambda: n.x <= x + 3, "vasen", enintaan=60)
    n.aja(6)
    n.aja(66, "x")
    n.aja(2)
    n.kunnes(lambda: n.lue("MU_Aika") == 0, enintaan=60)
    n.aja(6)


def kytke_sateet(n):
    """Tauko, kohdistin saappaisiin ja vasen + A samalla ruudulla."""
    n.kunnes(lambda: n.lue("GameState") == TAUKO, "start", enintaan=60)
    n.aja(40)
    n.aja(3, "oikea")
    n.aja(20)
    for _ in range(6):                                      # puvut ja muut esineet ovat ennen saappaita
        if n.lue("PauseMenu_EquipmentScreenCategoryIndex") & 0xFF == SAAPPAAT:
            break
        n.aja(3, "alas")
        n.aja(8)
    n.aja(3, "vasen", "a")
    n.aja(40)
    if n.lue("EquippedBeams") & KAIKKI != KAIKKI:
        raise TimeoutError("säteet eivät tulleet päälle")
    n.kunnes(lambda: n.lue("GameState") != TAUKO, "start", enintaan=60)
    n.kunnes(lambda: n.lue("GameState") == 8)
    n.aja(10)


def taso_1(n):
    n.kunnes(lambda: n.x >= 100, "oikea")
    for _ in range(2):
        ammu(n, 130)


def taso_2(n):
    n.kunnes(lambda: n.x >= 90, "oikea")
    kytke_sateet(n)
    ammu(n, 110)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 90, "oikea")
    for x in (252, 180, 284):
        ammu(n, x)
    n.kunnes(lambda: n.maalissa, "oikea")


def paa(n, nimi):
    return n.lue((n.peli.osoite("Enemy_" + nimi) & 0xFFFF) + PAA)


def sateet(n):
    """Huoneeseen jääneiden murder beamien sarakkeet."""
    def luku(nimi, k):
        return n.lue((n.peli.osoite("SamusProjectile_" + nimi) & 0xFFFF) + k)
    return [luku("XPositions", k) for k in range(0, 10, 2) if luku("Types", k) & 0x101F == 0x101F]


def taso_4(n):
    """Säde pään alle. Kun pää siirtyy pois säteiden kohdalta, uusi säde sen uuteen paikkaan."""
    n.aja(30)
    kytke_sateet(n)
    n.kunnes(lambda: n.lue("MU_Pomo") == 2, "vasen")
    n.aja(6, "oikea")
    n.kunnes(lambda: n.lue("MotherBrainBody_form") == 2, enintaan=600)
    n.aja(200)
    voita(n)


def ammu(n, paikka):
    """Yksi askel kohti laukausta, jonka säde jää paikan vasemmalle puolelle. Palauttaa True, kun laukaus lähti."""
    if abs(n.x - paikka) > 6:
        n.aja(1, "vasen" if n.x > paikka else "oikea", "x")
        return False
    n.aja(1, "x")
    if n.lue("SamusProjectile_FlareCounter") < 60:
        return False
    n.aja(2, "vasen", "x")
    n.aja(3)
    return True


def voita(n):
    while not n.maalissa:
        if len(n.ruudut) > 7200:
            raise TimeoutError("Mother Brain ei lannistunut")
        kohde = paa(n, "XPosition")
        if any(abs(x - kohde) <= OSUU for x in sateet(n)):
            n.aja(1)
        else:
            ammu(n, kohde + SATEEN_PAIKKA)
