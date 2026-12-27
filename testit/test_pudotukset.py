"""Kuollut pomo ei pudota mitään boss rushissa. Taistelun aikana ja tavallisessa pelissä pudotukset ovat ennallaan.

Jokaisen pomon kuoleman jälkeinen aika boss rushissa on testissä test_kulku.Pomot, joka pelaa samat taistelut."""
import unittest

from kierros import CROCOMIRE, MOTHER_BRAIN, POMOT, SPORE_SPAWN, aloita_kierros, kaada, kulje
from pudotukset import Seuranta, ammus, pudotukset, vajaaksi

PHANTOON = 4


def pomon_luona(numero):
    peli = aloita_kierros(numero)
    assert kulje(peli, "oikea")
    vajaaksi(peli)
    return peli


class TavallinenPeli(unittest.TestCase):
    """Vastakoe: kun boss rush ei ole päällä, sama pomo pudottaa tavaraa kuollessaan."""
    def pudottaa(self, numero):
        peli = pomon_luona(numero)
        seuranta = Seuranta(peli, numero)
        peli.kirjoita("BR_Tila", 0)
        seuranta.kun_putoaa = lambda: peli.kirjoita("BR_Pomo", numero + 1)      # kaada() odottaa voittoa, jota ei nyt kirjata
        kaada(peli, numero)
        self.assertGreater(seuranta.kuolleena, 0)


class Ammukset(unittest.TestCase):
    """Ammuttu liekki, itiö tai sylky pudottaa tavaraa taistelun aikana mutta ei enää, kun pomo on kuollut."""
    AMMUKSET = {PHANTOON: ("PhantoonDestroyableFlames", "Shot_PhantoonDestroyableFlames"),
                SPORE_SPAWN: ("SporeSpawnSpores", "Shot_Spores"),
                CROCOMIRE: ("CrocomiresProjectile", "Shot_CrocomiresProjectile")}

    def pudonneet(self, peli, numero, kuollut=False, asemaksimi=50):
        """Mitä lajeja putoaa, kun 80 ammusta hajoaa pelin omalla osumalistalla. Peli palaa lopuksi lähtötilaan."""
        lahto = peli.tallenna()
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
        peli.lataa(lahto)
        return lajit

    def test_vain_taistelun_aikana(self):
        for numero in self.AMMUKSET:
            with self.subTest(pomo=POMOT[numero][0]):
                peli = pomon_luona(numero)
                self.assertGreater(len(self.pudonneet(peli, numero)), 5)
                self.assertEqual(self.pudonneet(peli, numero, kuollut=True), [])

    def test_asetta_jota_ei_ole_ei_putoa(self):
        """Superohjukset ja power bombit putoavat vasta, kun ne on saatu."""
        SUPEROHJUS, POWER_BOMB = 5, 3
        peli = pomon_luona(CROCOMIRE)
        ilman = self.pudonneet(peli, CROCOMIRE, asemaksimi=0)
        self.assertGreater(len(ilman), 5)
        self.assertFalse(set(ilman) & {SUPEROHJUS, POWER_BOMB}, ilman)
        self.assertTrue(set(self.pudonneet(peli, CROCOMIRE)) & {SUPEROHJUS, POWER_BOMB})


for _numero, (_nimi, *_) in enumerate(POMOT):
    if _numero != MOTHER_BRAIN:                         # se ei pudota kuollessaan mitään alkuperäisessäkään
        setattr(TavallinenPeli, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.pudottaa(numero))


if __name__ == "__main__":
    unittest.main()
