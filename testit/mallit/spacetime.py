"""Spacetime beamin mallisuoritus. Käyttö: testit/mallitekija.py"""

TAUKO, SATEET, SAAPPAAT = 0xF, 1, 3
SPACETIME = 0x100E


def kytke_spacetime(n):
    """Tauko: ota Wave pois päältä, siirry saappaisiin ja paina vasen + A samalla ruudulla."""
    n.kunnes(lambda: n.lue("GameState") == TAUKO, "start", enintaan=60)
    n.aja(40)
    # Kursori alkaa Beams-sarakkeen riviltä 0 (Charge -> Ice -> Wave)
    n.aja(3, "alas"); n.aja(8)
    n.aja(3, "alas"); n.aja(8)
    n.aja(3, "a"); n.aja(12)
    if n.lue("EquippedBeams") & 0x0001:
        raise TimeoutError(f"Wave ei sammunut: {n.lue('EquippedBeams'):04X}")
    # Siirry oikealle saappaisiin ja paina vasen + A samalla ruudulla (Spazer + Plasma!)
    n.aja(3, "oikea"); n.aja(20)
    for _ in range(6):
        if n.lue("PauseMenu_EquipmentScreenCategoryIndex") & 0xFF == SAAPPAAT:
            break
        n.aja(3, "alas")
        n.aja(8)
    n.aja(3, "vasen", "a")
    n.aja(40)
    if n.lue("EquippedBeams") & 0x100F != SPACETIME:
        raise TimeoutError(f"Spacetime-säteet eivät tulleet päälle: {n.lue('EquippedBeams'):04X}")
    n.kunnes(lambda: n.lue("GameState") != TAUKO, "start", enintaan=60)
    n.kunnes(lambda: n.lue("GameState") == 8)
    n.aja(10)


def taso_1(n):
    n.kunnes(lambda: n.x >= 160, "oikea")
    kytke_spacetime(n)
    n.aja(10, "vasen")
    n.aja(2, "x")
    n.aja(10)
    n.kunnes(lambda: n.maalissa, "oikea")
