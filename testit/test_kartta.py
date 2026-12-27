"""Boss rushissa peli ei piirrä kellon alle jäävää pikkukarttaa, mutta käydyt ruudut merkitään samoin kuin pelissä."""
import unittest

from ajuri import Peli, rakenna
from huoneapu import HuonePeli
from kierros import aloita_kierros, kulje, valikosta_ceresiin
from v2apu import pomohuoneeseen

KARTTA = 0x100                  # tavuja: alueen 64 x 32 ruutua
ESTO = 1                        # DisableMinimap: pelin oma esto pomon huoneessa


def kartta(peli):
    return peli.lue_tavut("MapTilesExplored", KARTTA)


class Merkinta(unittest.TestCase):
    def pelin_omin_keinoin(self, peli):
        """Sama tilanne tavallisena pelinä: BR_Ruutu ei tee mitään, ja Update_Minimap merkitsee ruudut."""
        peli.kirjoita("BR_Tila", 0)
        if peli.lue("DisableMinimap") != ESTO:
            peli.kirjoita("DisableMinimap", 0)

    def vertaa(self, peli, liiku):
        """liiku(peli) samasta tilanteesta kahdesti. Palauttaa merkittyjen ruutujen määrän."""
        peli.kirjoita_tavut("MapTilesExplored", bytes(KARTTA))
        if peli.lue("DisableMinimap") != ESTO:
            peli.kirjoita("DisableMinimap", 0)
        alku = peli.tallenna()
        tulokset = []
        for oma in (True, False):
            peli.lataa(alku)
            if not oma:
                self.pelin_omin_keinoin(peli)
            liiku(peli)
            tulokset.append((peli.lue("SamusXPosition"), peli.lue("SamusYPosition"), kartta(peli)))
        self.assertEqual(*tulokset)
        return sum(tavu.bit_count() for tavu in tulokset[0][2])

    def joka_ruutuun(self, peli):
        """Samus siirretään huoneen jokaiseen ruutuun ja myös huoneen ulkopuolelle."""
        leveys, korkeus = peli.lue("RoomWidthBlocks") // 16, peli.lue("RoomHeightBlocks") // 16
        for y in range(korkeus):
            for x in range(leveys):
                peli.kirjoita("SamusXPosition", x * 256 + 128)
                peli.kirjoita("SamusYPosition", y * 256 + 128)
                peli.aja(2)
        peli.kirjoita("SamusXPosition", leveys * 256 + 128)
        peli.aja(2)

    def pomon_huone(self, numero):
        peli = pomohuoneeseen(numero, 0)
        ruutuja = peli.lue("RoomWidthBlocks") // 16 * (peli.lue("RoomHeightBlocks") // 16)
        estetty = peli.lue("DisableMinimap") == ESTO
        self.assertEqual(self.vertaa(peli, self.joka_ruutuun), 0 if estetty else ruutuja)

    def test_kavellen_hallissa(self):
        peli = HuonePeli()
        peli.mene_aloitukseen()
        self.assertGreater(self.vertaa(peli, lambda p: [p.aja(1, "oikea") for _ in range(120)]), 0)

    def test_piirto_jaa_valiin_ja_kello_nakyy(self):
        peli = aloita_kierros()
        peli.aja(5)
        self.assertGreaterEqual(peli.lue("DisableMinimap"), 0x8000)
        peli.kirjoita("BR_KelloKay", 1)
        kello = peli.lue_tavut("HUDTilemap_Row3Minimap", 10)
        peli.aja(130)
        self.assertNotEqual(peli.lue_tavut("HUDTilemap_Row3Minimap", 10), kello)


for _numero in range(9):
    setattr(Merkinta, f"test_pomon_{_numero}_huone", lambda self, n=_numero: self.pomon_huone(n))


class TavallinenPeli(unittest.TestCase):
    def kulku(self, rom):
        peli = Peli(rom)
        peli.alkuun(Peli.aloita_peli)
        jalki = []
        for x, y in ((0x480, 0x48B), (0x300, 0x48B), (0x40, 0x48B)):
            peli.kirjoita("SamusXPosition", x)
            peli.kirjoita("SamusYPosition", y)
            peli.aja(30)
            jalki.append((peli.lue("DisableMinimap"), kartta(peli), *(peli.lue_tavut(f"HUDTilemap_Row{r}Minimap", 10) for r in (1, 2, 3))))
        self.assertTrue(kulje(peli, "vasen"), peli.tilanne())
        peli.aja(30)
        jalki.append((peli.lue("DisableMinimap"), kartta(peli), *(peli.lue_tavut(f"HUDTilemap_Row{r}Minimap", 10) for r in (1, 2, 3))))
        return jalki

    def test_pikkukartta_on_sama_kuin_alkuperaisessa(self):
        modin = self.kulku(None)
        self.assertEqual(modin, self.kulku(rakenna.ALKUP_ROM))
        self.assertEqual({esto for esto, *_ in modin}, {0})
        self.assertGreater(sum(tavu.bit_count() for tavu in modin[-1][1]), 3)

    def test_boss_rush_ei_jata_estoa_tavalliseen_peliin(self):
        """Uusi tavallinen peli heti boss rushin jälkeen: Ceresissä pikkukartta toimii."""
        peli = Peli()
        peli.asetusvalikkoon()
        peli.kirjoita("DisableMinimap", 0x8001)
        valikosta_ceresiin(peli)
        self.assertEqual(peli.lue("DisableMinimap"), 0)


if __name__ == "__main__":
    unittest.main()
