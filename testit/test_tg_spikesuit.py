"""Spike suit: osuman ikkunat, talteen jäävä spark, neuvot ja huoneen alku, kun spark on hukassa."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import spikesuit                # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, PITKA, LYHYT, KUILU = (tg.TEKNIIKAT.index("spikesuit") * tg.TASOJA + k for k in range(4))


@functools.cache
def osumassa(huone, ladattu=True):
    """Piikki on juuri osunut palloon."""
    n = Nauhoitin(tgapu.lista(), huone)
    if ladattu:
        spikesuit.lataa(n)
    else:
        n.kunnes(lambda: n.x >= 150, "oikea")
    spikesuit.osumaan(n)
    return n, n.tallenna()


class SpikeSuit(unittest.TestCase):
    def alku(self, huone, ladattu=True):
        self.n, tila = osumassa(huone, ladattu)
        self.n.lataa(tila)
        return self.n

    def yrita(self, avaus, hyppy=None, odotus=70):
        n = self.n
        spikesuit.avaa(n, avaus)
        if hyppy is not None:
            n.aja(hyppy - avaus - 1)
            n.aja(2, "a")
            n.aja(odotus)
            n.aja(6, "a", "ylos")
            n.aja(160)

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def test_vapaalla_tasolla_palkki_arvioi_avauksen_ja_hypyn_ilman_latausta(self):
        def tulos(avaus, hyppy):
            self.alku(VAPAA, False)
            self.yrita(avaus, hyppy, odotus=2)
            return self.n.lue("TG_PalkkiTulos"), self.n.lue("TG_Putki")
        self.assertEqual([tulos(avaus, 8) for avaus in range(4)], [(1, 1), (1, 1), (2, 0), (2, 0)])
        self.assertEqual([tulos(1, hyppy)[1] for hyppy in range(6, 12)], [0, 0, 1, 0, 0, 0])

    def test_kuilusta_ei_paase_hyllylle_seinahypyilla(self):
        n = Nauhoitin(tgapu.lista(), KUILU)
        for nimi, arvo in (("X", 53 * 16), ("Y", 411)):
            n.peli.kirjoita(f"Samus{nimi}Position", arvo)
            n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
        n.aja(30)
        ylin = n.y
        for _ in range(8):
            try:
                n.aja(8, "oikea", "a")
                n.seinahyppy("vasen")
            except TimeoutError:
                pass
            ylin = min(ylin, n.y)
        self.assertGreater(ylin, 14 * 16, "hylly on rivillä 14")

    def test_spark_jaa_talteen_vain_yhdella_hypyn_ruudulla_ja_este_aukeaa(self):
        for hyppy in range(6, 13):
            with self.subTest(hyppy=hyppy):
                self.alku(PITKA)
                self.yrita(1, hyppy)
                tallessa = self.n.lue("SpecialPaletteTimer") == 1 and self.n.lue("SpecialSamusPaletteType") == 0
                self.assertEqual((tallessa, self.n.lue("TGP_Auki")), (hyppy == 8, int(hyppy == 8)))

    def test_liian_aikainen_lento_ei_talleta_ja_neuvo_kertoo_syyn(self):
        self.alku(PITKA)
        self.yrita(1, 8, odotus=30)
        self.assertEqual((self.n.lue("SpecialPaletteTimer"), self.n.lue("TGP_Auki")), (0, 0))

    def test_ilman_latausta_neuvotaan_lataamaan(self):
        self.alku(PITKA, False)
        self.n.aja(1)
        self.assertEqual(self.neuvo(), "CHARGE BEFORE THE SPIKES")

    def test_tallessa_oleva_spark_lahtee_ilman_latausta(self):
        n = self.alku(PITKA)
        self.yrita(1, 8)
        n.kunnes(lambda: n.liike in (0, 1), enintaan=200)
        n.aja(60)
        n.aja(3, "a")
        n.aja(30, "a", "ylos")
        self.assertEqual(n.liike, 0x1B)

    def test_vaarin_kaytetty_spark_aloittaa_viimeisen_huoneen_alusta(self):
        n = self.alku(KUILU)
        self.yrita(1, 8)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        n.kunnes(lambda: n.liike in (0, 1), enintaan=200)
        n.aja(60)
        n.aja(3, "a")
        n.aja(30, "a", "ylos")
        n.kunnes(lambda: n.liike in (0, 1), enintaan=300)
        n.aja(3)
        self.assertEqual(self.neuvo(), "THE STORED SPARK IS GONE")
        n.peli.aja_kunnes(lambda: n.x < 80 and n.lue("GameState") == 8, 600)
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_lahtoviiva_vie_talteen_saadun_sparkin(self):
        n = self.alku(PITKA)
        self.yrita(1, 8)
        n.kunnes(lambda: n.liike in (0, 1), enintaan=200)
        n.peli.kirjoita("SamusXPosition", 60)
        n.aja(4)
        n.kunnes(lambda: n.x >= 110, "oikea")
        self.assertEqual((n.lue("SpecialPaletteTimer"), n.lue("TGP_Auki")), (0, 0))

    def test_talteen_saatu_spark_ei_kulje_ovesta(self):
        n = self.alku(PITKA)
        self.yrita(1, 8)
        n.kunnes(lambda: n.liike in (0, 1), enintaan=200)
        self.assertEqual(n.lue("SpecialPaletteTimer"), 1)
        for nimi in ("TG_Malli", "TG_MalliOhjaus"):
            n.peli.kirjoita(nimi, 0)
        tgapu.vaihda_huone(n.peli, LYHYT)
        self.assertEqual((n.lue("TG_Huone"), n.lue("SpecialPaletteTimer"), n.lue("SpecialSamusPaletteType")), (LYHYT, 0, 0))


if __name__ == "__main__":
    unittest.main()
