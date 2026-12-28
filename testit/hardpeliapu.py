"""Tavallinen peli HARD-pomoilla: pomon huoneeseen pelin omasta ovesta ja sieltä pois."""
from ajuri import Peli
from kierros import POMOT, aseta_kyvyt, huone, pomon_aseet, pomon_huone, samus_ohjattavissa
from test_peruspeli import OVET


def siirry_ovesta(peli, ovi, x=None, y=None):
    """Kuin Samus olisi kulkenut ovesta. Jos lähtöpaikka ei ole oikea ovi, paikka uudessa huoneessa on annettava."""
    lahto = peli.lue("RoomPointer")
    peli.kirjoita("DoorPointer", peli.osoite(ovi) & 0xFFFF)
    peli.kirjoita("DoorTransitionFunction", peli.osoite("DoorTransitionFunction_HandleElevator") & 0xFFFF)
    peli.kirjoita("GameState", 9)
    peli.aja_kunnes(lambda: peli.lue("RoomPointer") != lahto and peli.lue("GameState") == 8, 900)
    if x is not None:
        peli.kirjoita("SamusXPosition", x)
        peli.kirjoita("SamusYPosition", y)


def pelissa(vaikea=1):
    """Tavallinen peli laskeutumispaikalla. vaikea = pelin alussa valittu vaikeus."""
    peli = Peli()
    peli.alkuun(samus_ohjattavissa)
    peli.kirjoita("V2_PeliValinta", vaikea)
    return peli


def pomon_luokse(numero, vaikea=1, peli=None):
    peli = peli or pelissa(vaikea)
    nimi = POMOT[numero][0]
    aseta_kyvyt(peli, *POMOT[numero][1:])
    for muuttuja, arvo in {**pomon_aseet(numero), "Energy": 1499, "MaxEnergy": 1499, "ReserveEnergy": 400,
                          "MaxReserveEnergy": 400, "ReserveTankMode": 1, "Missiles": 230, "MaxMissiles": 230}.items():
        peli.kirjoita(muuttuja, arvo)
    siirry_ovesta(peli, *OVET[nimi])
    assert peli.lue("RoomPointer") == pomon_huone(peli, numero)
    return peli
