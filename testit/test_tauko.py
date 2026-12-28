"""Taukovalikko: boss rushissa vain SAMUS-sivu, tavallisessa pelissä kartta kuten ennen."""
import unittest

from ajuri import Peli, rakenna
from huoneapu import HuonePeli
from kierros import POMOT, aloita_kierros, kulje, pomon_huone, samus_ohjattavissa

SAMUS_SIVU = 1                      # PauseMenu_MenuIndex
TYHJA, EXIT_ALKU = 0x2801, 0x28B8   # painikerivin laattoja


def painikerivit(peli):
    """BG2-kerroksen rivit 25 ja 26 näytönohjaimen muistista."""
    vram = peli.vram()
    return [[int.from_bytes(vram[k:k + 2], "little") for k in range(alku, alku + 64, 2)]
            for alku in ((0x3800 + rivi * 0x20) * 2 for rivi in (25, 26))]


def tauolle(peli):
    peli.paina("start")
    peli.aja_pelitilaan(0x0F)
    peli.aja(4)


class BossRush(unittest.TestCase):
    def tarkista_tauko(self, peli):
        """Tauko avaa SAMUS-sivun, L ja R eivät vaihda sitä, ja Start palaa samaan huoneeseen."""
        huone, kyvyt = peli.lue("RoomPointer"), peli.lue("EquippedItems")
        peli.paina("start")
        peli.aja_pelitilaan(0x0E)
        self.assertEqual(peli.lue("PauseMenu_MenuIndex"), SAMUS_SIVU, "kartta ei saa vilahtaa edes kuvan kirkastuessa")
        peli.aja_pelitilaan(0x0F)
        peli.aja(4)
        self.tarkista_sivu(peli)
        ennen = peli.kuva().convert("RGB").crop((0, 196, 256, 220)).tobytes()
        for nappi in ("l", "r"):
            for _ in range(20):
                peli.aja(4, nappi)
                self.assertEqual(peli.lue("PauseMenu_MenuIndex"), SAMUS_SIVU, nappi)
            peli.aja(8)
            self.tarkista_sivu(peli)
        self.assertEqual(peli.kuva().convert("RGB").crop((0, 196, 256, 220)).tobytes(), ennen, "alareunassa ei vilku mitään")
        peli.paina("start", pohjassa=12)
        peli.aja_pelitilaan(8)
        self.assertEqual(peli.lue("RoomPointer"), huone)
        self.assertEqual(peli.lue("EquippedItems"), kyvyt)

    def tarkista_sivu(self, peli):
        self.assertEqual(peli.lue("GameState"), 0x0F)
        kykysivu = peli.lue_tavut("EquipmentScreenBG1Tilemap", 0x800)
        self.assertEqual(peli.vram()[0x6000:0x6800], kykysivu, "näytöllä on SAMUS-sivu")
        for rivi in painikerivit(peli):
            self.assertEqual(rivi[:12] + rivi[20:], [TYHJA] * 24, "L, MAP, SAMUS ja R puuttuvat")
        self.assertEqual(painikerivit(peli)[0][12], EXIT_ALKU, "EXIT on paikallaan")

    def test_uudet_huoneet(self):
        peli = HuonePeli()
        for n in (1, 3, 9, None):                       # 3: happo, 9: pimenevä käytävä, None: tuloshuone
            with self.subTest(n):
                if n:
                    peli.mene_valiin(n)
                else:
                    peli.mene("Ovi_HuoneTulos", 9)
                peli.kirjoita("BR_Tila", 1)
                self.tarkista_tauko(peli)

    def test_voiton_jalkeen_tauko_toimii_tuloksiin_asti(self):
        peli = HuonePeli()
        peli.mene("Ovi_HuoneTulos", 9)
        peli.kirjoita("BR_Tila", 1)
        peli.kirjoita("BR_Valmis", 1)                   # viimeinen pomo on voitettu, tulokset eivät vielä näy
        self.tarkista_tauko(peli)
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        peli.paina("start")
        peli.aja(30)
        self.assertEqual(peli.lue("GameState"), 8, "tuloksissa Start ei avaa taukoa")

    def test_aloituskammio_ja_kyvyn_vaihto(self):
        peli = aloita_kierros()
        self.tarkista_tauko(peli)
        self.tarkista_tauko(peli)                       # toinen tauko avautuu samalle sivulle
        tauolle(peli)
        ennen = peli.lue("EquippedItems")
        for nappi in ("oikea", "alas", "alas"):
            peli.paina(nappi, jalkeen=10)
            peli.paina("a", jalkeen=10)
        self.assertNotEqual(peli.lue("EquippedItems"), ennen, "kyvyn voi kytkeä pois")

    def pomon_huone(self, numero):
        peli = aloita_kierros(numero)
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero))
        self.tarkista_tauko(peli)


for _numero, (_nimi, *_) in enumerate(POMOT):
    setattr(BossRush, f"test_pomo_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.pomon_huone(numero))


class TavallinenPeli(unittest.TestCase):
    def sivut(self, rom):
        """Kuvat taukovalikosta: kartta, R:llä SAMUS, L:llä takaisin karttaan ja paluu peliin."""
        peli = Peli(rom)
        peli.alkuun(samus_ohjattavissa)
        tauolle(peli)
        kuvat, sivut = [peli.kuva().tobytes()], [peli.lue("PauseMenu_MenuIndex")]
        for nappi in ("r", "l"):
            peli.paina(nappi, pohjassa=12)
            peli.aja(90)
            kuvat.append(peli.kuva().tobytes())
            sivut.append(peli.lue("PauseMenu_MenuIndex"))
        self.assertEqual(sivut, [0, SAMUS_SIVU, 0])
        peli.paina("start", pohjassa=12)
        peli.aja_pelitilaan(8)
        return kuvat

    def test_tauko_on_sama_kuin_alkuperaisessa(self):
        modi, alkuperainen = self.sivut(None), self.sivut(rakenna.ALKUP_ROM)
        for nimi, a, b in zip(("kartta", "SAMUS", "kartta uudestaan"), modi, alkuperainen):
            self.assertTrue(a == b, nimi)


if __name__ == "__main__":
    unittest.main()
