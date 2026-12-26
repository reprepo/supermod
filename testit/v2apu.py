"""Vaikeutettujen pomojen testien apufunktiot."""
from kierros import aloita_kierros, kulje


def pomohuoneeseen(numero, vaikea):
    """Pomon huone heti oven jälkeen. Pomot numeroidaan kuten kierros.POMOT."""
    peli = aloita_kierros(numero)
    peli.kirjoita("BR_Vaikea", vaikea)
    assert kulje(peli, "oikea")
    return peli


def osoite(peli, nimi):
    return peli.osoite(nimi) & 0xFFFF


def ammukset(peli, nimi):
    """Ammukset, joiden otsikko on annettu."""
    alku = peli.osoite("EnemyProjectile_ID")
    return [n for n in range(18) if peli.lue(alku + 2 * n) == osoite(peli, nimi)]


def ammus(peli, numero, kentta):
    return peli.lue(peli.osoite("EnemyProjectile_" + kentta) + 2 * numero)


def taustan_kirkkaus(peli):
    varit = peli.lue_tavut(peli.osoite("Palettes") + 0x40, 0xC0)
    return sum(int.from_bytes(varit[i:i + 2], "little") >> siirto & 31 for i in range(0, 0xC0, 2) for siirto in (0, 5, 10))


def etumerkilla(arvo):
    return arvo - 0x10000 if arvo & 0x8000 else arvo
