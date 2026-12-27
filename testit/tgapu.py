"""Training Groundsin testien apufunktiot: listalle, huoneeseen ja mallin ohjaus RAMista."""
from ajuri import Peli

LISTA, ASETUKSET, RIVI_TG = 0x10, 3, 6                  # GameOptionsMenuIndex ja valikkorivin numero
TEKNIIKOITA, TASOJA = 12, 5
HIDASTUS, NAPIT = 12, 13                                # TG_Kohta


def listalle(peli):
    peli.asetusvalikkoon()
    peli.aja(8)
    for _ in range(10):
        if peli.lue("MenuOptionIndex") == RIVI_TG:
            break
        peli.paina("alas")
    peli.paina("a")
    odota_lista(peli)


def odota_lista(peli, enintaan=900):
    ruutuja = peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, LISTA), enintaan)
    peli.aja(4)
    return ruutuja


def lista():
    peli = Peli()
    peli.alkuun(listalle)
    return peli


def huoneeseen(peli, huone, malli=False):
    """Listalta huoneeseen valitsematta sitä napeilla."""
    peli.kirjoita("TG_Kohta", huone // TASOJA)
    peli.kirjoita("TG_Taso", huone % TASOJA)
    peli.paina("a")
    peli.aja_kunnes(lambda: peli.lue("GameState") != 2, 300)
    odota_huone(peli)


def odota_huone(peli, enintaan=900):
    """Huone on alustettu ja Samus tottelee."""
    return peli.aja_kunnes(lambda: peli.lue("GameState") == 8 and not peli.lue("TG_Uusi") and not peli.lue("TG_Siirto"), enintaan)
