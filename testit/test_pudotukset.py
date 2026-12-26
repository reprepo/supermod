"""Kuollut pomo ei pudota mitään boss rushissa. Taistelun aikana ja tavallisessa pelissä pudotukset ovat ennallaan."""
import unittest

from kierros import CROCOMIRE, MOTHER_BRAIN, POMOT, SPORE_SPAWN, aloita_kierros, kaada, kulje

PHANTOON = 4
PAIKKOJA = 18


def ammus(peli, nimi, n):
    return peli.osoite("EnemyProjectile_" + nimi) + 2 * n


def pudotukset(peli):
    """Ammuspaikat, joissa on kerättävä tavara. Arvonnan tulos "ei mitään" käyttää samaa ammusta mutta toista rutiinia."""
    kerattava = peli.osoite("PreInstruction_EnemyProjectile_Pickup") & 0xFFFF
    return {n for n in range(PAIKKOJA) if peli.lue(ammus(peli, "ID", n)) and peli.lue(ammus(peli, "PreInstructions", n)) == kerattava}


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


def pomon_luona(numero):
    peli = aloita_kierros(numero)
    assert kulje(peli, "oikea")
    vajaaksi(peli)
    return peli, Seuranta(peli, numero)


class KuollutPomo(unittest.TestCase):
    def ei_pudota(self, numero):
        peli, seuranta = pomon_luona(numero)
        kaada(peli, numero)
        vajaaksi(peli)
        peli.aja(500)                                   # pudotus katoaa itsestään 400 ruudussa
        self.assertTrue(seuranta.oli_kuollut)
        self.assertEqual(seuranta.kuolleena, 0)
        self.assertEqual(pudotukset(peli), set(), "huoneeseen ei jää kerättävää")
        self.assertEqual(peli.lue("BR_Pomo"), numero + 1)


class TavallinenPeli(unittest.TestCase):
    """Vastakoe: kun boss rush ei ole päällä, sama pomo pudottaa tavaraa kuollessaan."""
    def pudottaa(self, numero):
        peli, seuranta = pomon_luona(numero)
        peli.kirjoita("BR_Tila", 0)
        seuranta.kun_putoaa = lambda: peli.kirjoita("BR_Pomo", numero + 1)      # kaada() odottaa voittoa, jota ei nyt kirjata
        kaada(peli, numero)
        self.assertGreater(seuranta.kuolleena, 0)


class Ammukset(unittest.TestCase):
    """Ammuttu liekki, itiö tai sylky pudottaa tavaraa taistelun aikana mutta ei enää, kun pomo on kuollut."""
    AMMUKSET = {PHANTOON: ("PhantoonDestroyableFlames", "Shot_PhantoonDestroyableFlames"),
                SPORE_SPAWN: ("SporeSpawnSpores", "Shot_Spores"),
                CROCOMIRE: ("CrocomiresProjectile", "Shot_CrocomiresProjectile")}

    def pudonneet(self, numero, kuollut=False, asemaksimi=50):
        """Mitä lajeja putoaa, kun 80 ammusta hajoaa pelin omalla osumalistalla."""
        peli, _ = pomon_luona(numero)
        otsikko, lista = self.AMMUKSET[numero]
        for nimi in ("MaxSuperMissiles", "MaxPowerBombs"):
            peli.kirjoita(nimi, asemaksimi)
        for nimi in ("SuperMissiles", "PowerBombs"):
            peli.kirjoita(nimi, min(asemaksimi, 20))
        if kuollut:
            peli.kirjoita("Crocomire_deathSequenceIndex" if numero == CROCOMIRE else "Enemy_health", 2 if numero == CROCOMIRE else 0)
        kentat = {"ID": "EnemyProjectile_" + otsikko, "PreInstructions": "RTS_869A44",
                  "InstListPointers": "InstList_EnemyProjectile_" + lista}
        alku, lajit = peli.tallenna(), []
        for siemen in range(1, 11):
            peli.lataa(alku)
            peli.kirjoita("RandomNumberSeed", siemen * 0x1357)
            for n in range(8):
                for kentta, nimi in kentat.items():
                    peli.kirjoita(ammus(peli, kentta, n), peli.osoite(nimi) & 0xFFFF)
                for kentta, arvo in (("InstructionTimers", 1), ("XPositions", 0x80), ("YPositions", 0x80), ("Properties", 0x3000)):
                    peli.kirjoita(ammus(peli, kentta, n), arvo)
            nahdyt = set()
            for _ in range(60):
                peli.aja(1)
                uudet = pudotukset(peli) - nahdyt
                lajit += [peli.lue(ammus(peli, "Var0", n)) // 2 for n in uudet]
                nahdyt |= uudet
        return lajit

    def test_vain_taistelun_aikana(self):
        for numero in self.AMMUKSET:
            with self.subTest(pomo=POMOT[numero][0]):
                self.assertGreater(len(self.pudonneet(numero)), 5)
                self.assertEqual(self.pudonneet(numero, kuollut=True), [])

    def test_asetta_jota_ei_ole_ei_putoa(self):
        """Superohjukset ja power bombit putoavat vasta, kun ne on saatu."""
        SUPEROHJUS, POWER_BOMB = 5, 3
        ilman = self.pudonneet(CROCOMIRE, asemaksimi=0)
        self.assertGreater(len(ilman), 5)
        self.assertFalse(set(ilman) & {SUPEROHJUS, POWER_BOMB}, ilman)
        self.assertTrue(set(self.pudonneet(CROCOMIRE)) & {SUPEROHJUS, POWER_BOMB})


for _numero, (_nimi, *_) in enumerate(POMOT):
    setattr(KuollutPomo, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.ei_pudota(numero))
    if _numero != MOTHER_BRAIN:                         # se ei pudota kuollessaan mitään alkuperäisessäkään
        setattr(TavallinenPeli, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.pudottaa(numero))


if __name__ == "__main__":
    unittest.main()
