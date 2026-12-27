"""Gate glitch: palkki on samaa mieltä pelin kanssa, neuvot, ja portit sulkeutuvat uutta yritystä varten."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin

SININEN, VIHREA = 41, 42                # tasot 2 ja 3: portti sarakkeessa 4
KOSKETUS = 4 * 16 + 21


@functools.cache
def paikalla(huone, vali):
    """Samus katsoo vasemmalle, ja kosketukseen on vali pikseliä. Vihreällä superohjus on valittu."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 148, "oikea")
    n.aja(12)
    if huone == VIHREA:
        n.aja(2, "select")
        n.aja(3)
    n.aja(2, "vasen")
    n.aja(14)
    n.peli.kirjoita("SamusXPosition", KOSKETUS + vali)
    n.aja(4)
    return n, n.tallenna()


class GateGlitch(unittest.TestCase):
    def hyppaa(self, huone, vali, ruutu, tahtays="r", ase=None):
        """Hyppää porttia kohti ja ampuu annetulla ruudulla. Palauttaa (aukesiko, putki)."""
        n, tila = paikalla(huone, vali)
        n.lataa(tila)
        if ase is not None:
            n.peli.kirjoita("SelectedHUDItem", ase)
        n.peli.kirjoita("TG_Putki", 5)
        tahtays = [tahtays] if tahtays else []
        n.aja(3, *tahtays)
        for k in range(26 + ruutu):
            n.aja(1, "vasen", *tahtays, *(["a"] if k < 26 else []), *(["x"] if k == ruutu else []))
        self.n = n
        return not n.lue("GG_Kiinni"), n.lue("TG_Putki")

    def test_sininen_aukeaa_muutaman_ruudun_ajan_ja_palkki_on_samaa_mielta(self):
        onnistui = []
        for ruutu in range(3, 18):
            auki, putki = self.hyppaa(SININEN, 16, ruutu)
            self.assertEqual(putki, 6 if auki else 0, ruutu)
            if auki:
                self.assertEqual(self.n.lue("TG_PalkkiTulos"), 1)
                onnistui.append(ruutu)
        self.assertGreaterEqual(len(onnistui), 3)
        self.assertEqual(onnistui, list(range(onnistui[0], onnistui[0] + len(onnistui))))

    def test_vihrea_aukeaa_vain_kosketuksen_ruudulla(self):
        kohdat = {}
        for ruutu in range(1, 10):
            auki, putki = self.hyppaa(VIHREA, 4, ruutu)
            self.assertEqual(putki, 6 if auki else 0, ruutu)
            arvo = self.n.lue("TG_PalkkiArvo")
            kohdat[ruutu] = auki, arvo - 0x10000 * (arvo > 0x7FFF)
        onnistui = [ruutu for ruutu, (auki, _) in kohdat.items() if auki]
        self.assertEqual(len(onnistui), 1)
        for ruutu, (_, arvo) in kohdat.items():
            self.assertEqual(arvo, ruutu - onnistui[0], ruutu)

    def test_ilman_tahtaysta_tai_vaaralla_aseella_tulee_neuvo(self):
        for huone, tahtays, ase in ((SININEN, None, None), (VIHREA, None, None), (VIHREA, "r", 0)):
            with self.subTest(huone=huone, ase=ase):
                n, tila = paikalla(huone, 4)
                n.lataa(tila)
                n.peli.kirjoita("TG_PalkkiAika", 0)
                self.assertFalse(self.hyppaa(huone, 4, 5, tahtays, ase)[0])
                self.assertGreater(self.n.lue("TG_PalkkiAika"), 0)

    def test_lahtoviiva_sulkee_portin_ja_sama_temppu_onnistuu_uudestaan(self):
        ruutu = next(r for r in range(3, 18) if self.hyppaa(SININEN, 16, r)[0]) + 1     # ikkunan keskeltä
        self.assertTrue(self.hyppaa(SININEN, 16, ruutu)[0])
        n = self.n
        n.aja(80)
        n.kunnes(lambda: n.x >= 160, "oikea")
        n.kunnes(lambda: n.lue("GG_Kiinni"), enintaan=150)
        n.aja(2, "vasen")
        n.aja(14)
        n.peli.kirjoita("SamusXPosition", KOSKETUS + 16)
        n.aja(4)
        n.aja(3, "r")
        for k in range(26):
            n.aja(1, "vasen", "r", "a", *(["x"] if k == ruutu else []))
        self.assertFalse(n.lue("GG_Kiinni"))


if __name__ == "__main__":
    unittest.main()
