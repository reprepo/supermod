"""Pudotusten seuranta testeihin: mitä pomot ja niiden ammukset pudottavat ja milloin."""
import struct

from kierros import CROCOMIRE, MOTHER_BRAIN

PAIKKOJA = 18


def ammus(peli, nimi, n):
    return peli.osoite("EnemyProjectile_" + nimi) + 2 * n


def pudotukset(peli):
    """Ammuspaikat, joissa on kerättävä tavara. Arvonnan tulos "ei mitään" käyttää samaa ammusta mutta toista rutiinia."""
    kerattava = peli.osoite("PreInstruction_EnemyProjectile_Pickup") & 0xFFFF
    tunnukset, rutiinit = (struct.unpack(f"<{PAIKKOJA}H", peli.lue_tavut("EnemyProjectile_" + nimi, 2 * PAIKKOJA))
                           for nimi in ("ID", "PreInstructions"))
    return {n for n in range(PAIKKOJA) if tunnukset[n] and rutiinit[n] == kerattava}


def vajaaksi(peli):
    """Kaikkea voi pudota: mikään ei ole täynnä, eikä energia ole vähissä."""
    for nimi, arvo in (("Energy", 1000), ("Missiles", 100), ("MaxSuperMissiles", 50), ("SuperMissiles", 20),
                       ("MaxPowerBombs", 50), ("PowerBombs", 20)):
        peli.kirjoita(nimi, arvo)


def kuollut(peli, numero):
    if numero == CROCOMIRE:
        return peli.lue("Crocomire_deathSequenceIndex") != 0
    if numero == MOTHER_BRAIN:
        return peli.lue("MotherBrainBody_form") == 4 and peli.lue(peli.osoite("Enemy_health") + 0x40) == 0
    return peli.lue("Enemy_health") == 0


class Seuranta:
    """Kirjaa jokaisella ruudulla uudet pudotukset sen mukaan, oliko pomo jo kuollut."""

    def __init__(self, peli, numero):
        self.peli, self.numero, self.aja = peli, numero, peli.aja
        self.elossa = self.kuolleena = 0
        self.nyt = pudotukset(peli)
        self.oli_kuollut = False
        self.kun_putoaa = lambda: None
        peli.aja = self.ruudut

    def lopeta(self):
        self.peli.aja = self.aja

    def ruudut(self, maara=1, *napit):
        for _ in range(maara):
            self.aja(1, *napit)
            nyt = pudotukset(self.peli)
            uusia = len(nyt - self.nyt)
            if self.oli_kuollut:                        # viimeisen osuman ruutu voi vielä kuulua taisteluun
                self.kuolleena += uusia
                if uusia:
                    self.kun_putoaa()
            else:
                self.elossa += uusia
            self.nyt = nyt
            self.oli_kuollut = self.oli_kuollut or kuollut(self.peli, self.numero)
