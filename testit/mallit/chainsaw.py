"""Chainsaw Beamin mallisuoritus. Käyttö: testit/mallitekija.py"""

TAUKO, SAAPPAAT = 0xF, 3
CHAINSAW = 0x000D


def kytke_chainsaw(n):
    """Tauko: ota Charge ja Ice pois, pidä Wave päällä, siirry saappaisiin ja paina vasen + A."""
    n.kunnes(lambda: n.lue("GameState") == TAUKO, "start", enintaan=60)
    n.aja(40)
    # Charge (rivi 0) pois
    n.aja(3, "a"); n.aja(12)
    # Ice (rivi 1) pois
    n.aja(3, "alas"); n.aja(8)
    n.aja(3, "a"); n.aja(12)
    # Siirry oikealle saappaisiin ja paina vasen + A samalla ruudulla (Spazer + Plasma!)
    n.aja(3, "oikea"); n.aja(20)
    for _ in range(6):
        if n.lue("PauseMenu_EquipmentScreenCategoryIndex") & 0xFF == SAAPPAAT:
            break
        n.aja(3, "alas"); n.aja(8)
    n.aja(3, "vasen", "a")
    n.aja(40)
    if n.lue("EquippedBeams") & 0x100F != CHAINSAW:
        raise TimeoutError(f"Chainsaw-säteet eivät tulleet päälle: {n.lue('EquippedBeams'):04X}")
    n.kunnes(lambda: n.lue("GameState") != TAUKO, "start", enintaan=60)
    n.kunnes(lambda: n.lue("GameState") == 8)
    n.aja(10)


def taso_1(n):
    n.kunnes(lambda: n.x >= 160, "oikea")
    kytke_chainsaw(n)
    for _ in range(3):
        n.aja(2, "x")
        n.aja(4)
    n.aja(8)
    n.kunnes(lambda: n.maalissa, "oikea")
