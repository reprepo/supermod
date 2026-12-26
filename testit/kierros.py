"""Apufunktiot boss rushin testeihin: kierroksen aloitus, ovet ja pomojen kaataminen."""
from ajuri import Peli

HALLI = 0xCF54
TILA = ("Energy", "MaxEnergy", "ReserveEnergy", "MaxReserveEnergy", "Missiles", "MaxMissiles",
        "SuperMissiles", "MaxSuperMissiles", "PowerBombs", "MaxPowerBombs")
KYVYT = ("CollectedItems", "EquippedItems", "CollectedBeams", "EquippedBeams")


def huone(peli, nimi):
    return peli.osoite(nimi) & 0xFFFF


def valikkoon(peli):
    """Ajaa tyhjän tallennuspaikan asetusvalikkoon."""
    peli.aja_pelitilaan(4, hakkaa=("start",))
    peli.aja_pelitilaan(2, hakkaa=("a",))
    peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == 3)


def odota_ohjaus(peli):
    """Odottaa, että Samusta voi ohjata (aloituksen musiikki on ohi)."""
    x = peli.lue("SamusXPosition")
    peli.aja_kunnes(lambda: (peli.aja(1, "oikea"), peli.lue("SamusXPosition") != x)[1], 900)


def aloita_kierros():
    """Uusi boss rush -kierros. Samus on hallissa ja häntä voi ohjata."""
    peli = Peli()
    valikkoon(peli)
    peli.kirjoita("BR_Tila", 1)
    peli.aja_pelitilaan(8, hakkaa=("start",))
    odota_ohjaus(peli)
    return peli


def tila(peli, nimet=TILA):
    return {nimi: peli.lue(nimi) for nimi in nimet}


def kulje(peli, suunta, enintaan=900, hyppien=False):
    """Kävelee ja ampuu, kunnes ovi vie seuraavaan huoneeseen. Palauttaa False, jos ovi ei aukea."""
    lahto = peli.lue("RoomPointer")
    for ruutu in range(enintaan):
        if peli.lue("GameState") != 8:
            break
        peli.aja(1, suunta, *(("x",) if ruutu % 8 < 4 else ()), *(("a",) if hyppien and ruutu % 80 < 40 else ()))
    else:
        return False
    peli.aja_pelitilaan(8)
    assert peli.lue("RoomPointer") != lahto
    return True


def kaada_kraid(peli):
    # Kraid nousee ensin täyteen kokoon. Kuolema alkaa samasta tilasta kuin viimeisestä osumasta.
    peli.kirjoita("Enemy_health", 1)
    peli.aja_kunnes(lambda: peli.lue("Enemy_YPosition") < 300)
    odota_funktiota(peli, "Kraid_function", "Function_Kraid_MainLoop_Thinking")
    peli.kirjoita("Enemy_health", 0)
    aseta_funktio(peli, "Kraid_function", "KraidDeath_Initialize")


def kaada_phantoon(peli):
    odota_funktiota(peli, "Phantoon_function", "Function_Phantoon_Figure8_VulnerableWindow")
    peli.kirjoita("Enemy_health", 0)
    peli.kirjoita("Enemy_properties", peli.lue("Enemy_properties") | 0x400)
    peli.kirjoita("Phantoon_fadeCompleteFlag", 0)
    aseta_funktio(peli, "Phantoon_function", "Function_Phantoon_DeathSequence_FadingInAndOut")


def odota_funktiota(peli, muuttuja, rutiini):
    kohde = peli.osoite(rutiini) & 0xFFFF
    peli.aja_kunnes(lambda: peli.lue(muuttuja) == kohde)


def aseta_funktio(peli, muuttuja, rutiini):
    peli.kirjoita(muuttuja, peli.osoite(rutiini) & 0xFFFF)


def odota_voitto(peli, voitettuja):
    peli.aja_kunnes(lambda: peli.lue("BR_Pomo") == voitettuja)
