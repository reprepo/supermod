"""Tavallinen peli on sama kuin alkuperäisessä ROMissa: samat napit molempiin, ja työmuistia verrataan ruutu ruudulta.

Modin koukut vievät hieman laskenta-aikaa, joten raskaassa huoneessa modi voi hidastua eri ruudulla kuin alkuperäinen. Siksi
napit ja vertailu seuraavat pelin omaa laskuria (NMI_FrameCounter) eivätkä kelloa. Jos ruutu valmistuu aivan kuvan vaihtuessa, se
jää näkemättä ja vertailusta pois. Kelloeroa rajoittaa HIDASTUS ja näkemättömiä ruutuja OHI."""
import ctypes as C
import random
import unittest
import zlib

from ajuri import MUISTI_WRAM, Peli, rakenna
from kierros import POMOT, aseta_kyvyt, pomon_aseet, samus_ohjattavissa

RUUTUJA = 1100
HIDASTUS = 15                               # ruutua enemmän kuin alkuperäisessä. Mitattu 28.12.2026: enintään 4 / 1500
OHI = 10                                    # vertailusta puuttuvia ruutuja enintään, molemmat ajot yhteensä
# Alkuperäisen pelin ovi pomon huoneeseen ja Samuksen paikka huoneessa.
OVET = {"BombTorizo": ("Door_Flyway_1", 0x30, 0x8B), "SporeSpawn": ("Door_SporeSpawnKihunters_1", 0x40, 0x2CB),
        "Kraid": ("Door_KraidEyeDoor_1", 0x30, 0x18B), "Crocomire": ("Door_CrocomireSpeedway_4", 0x378, 0x9B),
        "Phantoon": ("Door_Basement_2", 0x30, 0x8B), "Botwoon": ("Door_BotwoonHallway_1", 0x30, 0x8B),
        "Draygon": ("Door_SpaceJump_0", 0x30, 0x18B), "GoldenTorizo": ("Door_AcidStatue_0", 0x30, 0x8B),
        "Ridley": ("Door_RidleyETank_0", 0x30, 0x18B), "MotherBrain": ("Door_RinkaShaft_2", 0x3D0, 0x8B)}
# Verrattavat alueet. Pois jäävät nollasivun työmuuttujat, pino ($1E00-1FFF) ja modin oma muisti ($7FFA02-).
ALA, YLA = (0x0100, 0x1E00), (0x2000, 0x1FA02)
# Oven siirtymässä peli purkaa grafiikkaa alueelle YLA monen ruudun ajan, ja keskeytys asettaa NMI_Requestin silti joka ruudulla.
# Näyte osuisi kesken purun, joten alue verrataan vasta siirtymän jälkeen.
OVEN_SIIRTYMA = 0x0B
SALLITUT = {*range(0x05B8, 0x05BC),         # NMI_Counter ja NMI_LagCounter laskevat myös hidastuneet ruudut
            *range(0x0641, 0x0688),         # äänijonot purkautuvat kellon tahtiin, ja täyteen jonoon ei tule uutta ääntä
            0x0E2A, 0x0E2B,                 # Temp_neverRead0E2A: peli ei lue tätä mistään
            *range(0x1784, 0x1788)}         # EnemyAIPointer: koukku, joka kutsuu alkuperäistä tekoälyä


class Peruspeli(unittest.TestCase):
    def kulku(self, rom, nimi, vaikea=0):
        """Pomon huoneeseen ja RUUTUJA ruutua satunnaisia nappeja. Palauttaa muistin ruuduittain ja kuluneen ajan."""
        peli = Peli(rom)
        peli.alkuun(samus_ohjattavissa)
        if vaikea:
            peli.kirjoita("V2_PeliValinta", 1)
        numero = [pomo for pomo, *_ in POMOT].index(nimi)
        aseta_kyvyt(peli, *POMOT[numero][1:])
        for muuttuja, arvo in {**pomon_aseet(numero), "MaxEnergy": 1499, "Missiles": 230, "MaxMissiles": 230}.items():
            peli.kirjoita(muuttuja, arvo)
        ovi, x, y = OVET[nimi]
        lahto = peli.lue("RoomPointer")
        peli.kirjoita("DoorPointer", peli.osoite(ovi) & 0xFFFF)
        peli.kirjoita("DoorTransitionFunction", peli.osoite("DoorTransitionFunction_HandleElevator") & 0xFFFF)
        peli.kirjoita("GameState", 9)
        peli.aja_kunnes(lambda: peli.lue("RoomPointer") != lahto and peli.lue("GameState") == 8, 900)
        self.assertEqual(peli.lue("RoomPointer"), peli.osoite(f"RoomHeader_{nimi}") & 0xFFFF)
        peli.kirjoita("SamusXPosition", x)
        peli.kirjoita("SamusYPosition", y)
        muisti = C.addressof(peli._muistit[MUISTI_WRAM])
        arpa, jalki, alku = random.Random(numero), {}, peli.ruutu
        napit = [[n for n, osuus in (("vasen", .4), ("oikea", .4), ("ylos", .3), ("a", .5), ("x", .5)) if arpa.random() < osuus]
                 for _ in range(RUUTUJA // 12 + 1)]
        laskuri = lambda: peli.lue("NMI_FrameCounter")
        alkulaskuri = laskuri()
        peli.kirjoita("Energy", 1499)
        while (ruutu := laskuri() - alkulaskuri) < RUUTUJA:
            peli.aja(1, *napit[ruutu // 12])                # napit lukee se keskeytys, joka kasvattaa laskuria
            if peli.lue("NMI_Request", 1):                  # peli on laskenut ruudun valmiiksi ja odottaa seuraavaa
                kesken = peli.lue("GameState") == OVEN_SIIRTYMA
                jalki[laskuri()] = (C.string_at(muisti + ALA[0], ALA[1] - ALA[0]),
                                    None if kesken else zlib.crc32(C.string_at(muisti + YLA[0], YLA[1] - YLA[0])))
                peli.kirjoita("Energy", 1499)
        return jalki, peli.ruutu - alku

    def erot(self, a, b):
        """Ensimmäinen eroava ruutu ja sen osoitteet, None = ei eroja."""
        yhteiset = sorted(a.keys() & b.keys())
        self.assertGreaterEqual(len(yhteiset), RUUTUJA - OHI)
        for ruutu in yhteiset:
            (ala1, yla1), (ala2, yla2) = a[ruutu], b[ruutu]
            if ala1 != ala2 or yla1 != yla2:
                osoitteet = [ALA[0] + n for n in range(len(ala1)) if ala1[n] != ala2[n] and ALA[0] + n not in SALLITUT]
                if osoitteet or yla1 != yla2:
                    return ruutu, [f"${osoite:04X}" for osoite in osoitteet[:20]], "muisti $7E2000- eroaa" if yla1 != yla2 else ""
        return None

    def pomo(self, nimi):
        alkuperainen, aika = self.kulku(rakenna.ALKUP_ROM, nimi)
        modi, modin_aika = self.kulku(None, nimi)
        self.assertIsNone(self.erot(alkuperainen, modi))
        self.assertLessEqual(modin_aika - aika, HIDASTUS)

    def test_vertailu_huomaa_vaikean_pomon(self):
        """Vertailu ei saa olla sokea: kun HARD on päällä, sen on löydettävä ero."""
        self.assertIsNotNone(self.erot(self.kulku(None, "Kraid")[0], self.kulku(None, "Kraid", vaikea=1)[0]))


for _nimi in OVET:
    setattr(Peruspeli, f"test_{_nimi}", lambda self, nimi=_nimi: self.pomo(nimi))


if __name__ == "__main__":
    unittest.main()
