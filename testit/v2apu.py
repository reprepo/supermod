"""Vaikeutettujen pomojen testien apufunktiot."""
import unittest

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


def varatankki_tayttyy(peli, maara=60):
    """Energia loppuu, ja varatankki alkaa täyttää sitä. Aika seisoo niin monta ruutua kuin tankissa on energiaa."""
    for nimi, arvo in (("Energy", 1), ("ReserveEnergy", maara), ("MaxReserveEnergy", 100), ("ReserveTankMode", 1), ("PeriodicDamage", 40)):
        peli.kirjoita(nimi, arvo)
    peli.aja_kunnes(lambda: peli.lue("GameState") == 0x1B, 5)


def taustan_kirkkaus(peli):
    varit = peli.lue_tavut(peli.osoite("Palettes") + 0x40, 0xC0)
    return sum(int.from_bytes(varit[i:i + 2], "little") >> siirto & 31 for i in range(0, 0xC0, 2) for siirto in (0, 5, 10))


def spriteoliot(peli):
    """Pölyn, räjähdysten ja muiden pelin omien spriteolioiden paikat."""
    lue = lambda nimi, n: peli.lue(peli.osoite("SpriteObjects_" + nimi) + 2 * n)
    return [(lue("XPositions", n), lue("YPositions", n)) for n in range(32) if lue("InstListPointers", n)]


def etumerkilla(arvo):
    return arvo - 0x10000 if arvo & 0x8000 else arvo


def spriteja(peli, laatta):
    """Montako kuvassa olevaa spriteä käyttää annettua laattaa ja ominaisuuksia."""
    oam = peli.lue_tavut("OAMLow", 512)
    return sum(oam[n + 1] < 0xE0 and int.from_bytes(oam[n + 2:n + 4], "little") == laatta for n in range(0, 512, 4))


def kuuntele(peli, kirjasto, ruutuja, aja):
    """Äänet, jotka peli panee ääniefektien jonoon seuraavien ruutujen aikana. aja() ajaa yhden ruudun."""
    jono = f"APU_SoundQueueLib{kirjasto}"
    peli.kirjoita_tavut(jono, bytes(16))
    kuultu = set()
    for _ in range(ruutuja):
        aja()
        kuultu |= set(peli.lue_tavut(jono, 16))
    return kuultu


class Pomotesti(unittest.TestCase):
    """Testiluokan pohja. Aliluokka asettaa pelin muuttujaan self.peli."""

    def ruutu(self, *napit):
        """Yksi ruutu niin, ettei Samus kuole eikä lennä osumista."""
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("SamusInvincibilityTimer", 0x60)
        self.peli.aja(1, *napit)

    def kunnes(self, ehto, enintaan):
        for _ in range(enintaan):
            self.ruutu()
            if ehto():
                return
        self.fail(f"ehto ei täyttynyt {enintaan} ruudussa: {self.peli.tilanne()}")

    def aanet(self, kirjasto, ruutuja):
        return kuuntele(self.peli, kirjasto, ruutuja, self.ruutu)
