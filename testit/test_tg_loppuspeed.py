"""SPEED-sivun lopputason osat 2 ja 3: vain oikea tekniikka avaa pylvään, ja epäonnistunut yritys alkaa aina uudestaan."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import crystalspark
import loppuspeed
import shinespark
import tempblue
from crystalflash import KAIKKI, POMMIT, valitse

OSA2, OSA3 = tg.huoneen_numero("loppuspeed_2"), tg.huoneen_numero("loppuspeed_3")
HYLLY = (57 * 16, 299)                          # osan 2 hyllyn reuna ja seisovan Samuksen korkeus
NAPIT = {bitti: nimi for nimi, bitti in tg.NAPIT.items()}
FLASH = (0xD3, 0xD4)                            # Pose: Crystal Flash


@functools.cache
def sinisena():
    n = Nauhoitin(tgapu.lista(), OSA2)
    n.kunnes(lambda: tempblue.sininen(n), "oikea", "b")
    return n, n.tallenna()


@functools.cache
def mallista(vaihe):
    """Osan 3 malli siihen asti, kun LS_Vaihe on vaihe (1 = spark tallessa, 2 = blue suit) ja Samus on taas maassa."""
    n = Nauhoitin(tgapu.lista(), OSA3)
    ruudut = [[nimi for bitti, nimi in NAPIT.items() if bitit & bitti]
              for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "loppuspeed_3.txt") for _ in range(ruutuja)]
    for napit in ruudut:
        n.aja(1, *napit)
        if n.lue("LS_Vaihe") == vaihe:
            break
    n.aja(10)
    n.kunnes(lambda: n.liike in (0, 1) and n.lue("SamusYDirection") == 0, enintaan=500)
    n.aja(5)
    return n, n.tallenna()


class Osa2(unittest.TestCase):
    def test_pylvas_vaatii_kaksi_ketjuhyppya_ja_sulkeutuu_pohjalla(self):
        n, tila = sinisena()
        for linkkeja in range(4):
            with self.subTest(linkkeja=linkkeja):
                n.lataa(tila)
                tempblue.kyykky(n)
                n.peli.kirjoita("TB_Linkit", linkkeja)
                n.aja(10, "a", tempblue.TAHTAYS)
                self.assertEqual(n.lue("TGP_Auki"), int(linkkeja >= 2))
                n.kunnes(lambda: n.liike == 0, tempblue.TAHTAYS)
                n.aja(5)
                self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_kyykylle_on_kaksi_kuuden_ruudun_ikkunaa(self):
        """Ruudut siitä, kun Samus muuttuu siniseksi. Aikaisempi kyykky tarvitsee yhden ketjuhypyn enemmän."""
        n, tila = sinisena()
        for lattiat, ruudut in (((26, 26, 25), range(0, 6)), ((26, 25), range(10, 16))):
            for ruutu in ruudut:
                with self.subTest(ruutu=ruutu):
                    n.lataa(tila)
                    n.aja(ruutu, "oikea", "b")
                    tempblue.kyykky(n)
                    for lattia in lattiat:
                        tempblue.linkki(n, lattia)
                    tempblue.hyppy_lapi(n, HYLLY[1])
                    n.kunnes(lambda: n.maalissa, "oikea", enintaan=150)

    def test_juoksuhypylla_paasee_hyllylle_mutta_ei_maaliin(self):
        n, tila = sinisena()
        hyllylla, tekstit = 0, set()
        for x in (610, 642, 674):
            n.lataa(tila)
            n.kunnes(lambda: n.x >= x, "oikea", "b")
            n.aja(60, "oikea", "b", "a")
            n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "b", enintaan=120)
            n.aja(1, "oikea", "b")
            n.aja(50, "oikea", "b", "a")
            for ruutu in range(200):
                n.aja(1, "oikea", *(("a",) if ruutu % 40 < 25 else ()))
                self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))
                tekstit.add(tgapu.palaute(n.peli))
            hyllylla += n.x >= HYLLY[0] and n.y <= HYLLY[1]
        self.assertGreater(hyllylla, 0)
        self.assertIn("BLUE CROUCH JUMPS OPEN THIS", tekstit)


class Osa3(unittest.TestCase):
    def alkaa_alusta(self, n, *napit):
        n.peli.aja_kunnes(lambda: n.lue("TG_Siirto"), 400, *napit)
        self.assertEqual((n.lue("TG_Kohde"), n.lue("TG_Maalissa")), (OSA3, 0))

    def test_spike_suit_ei_viela_avaa_pylvasta(self):
        n, tila = mallista(1)
        n.lataa(tila)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("SpecialPaletteTimer"), n.lue("Energy")), (0, 1, 50))
        self.assertEqual((n.lue("Missiles"), n.lue("SuperMissiles"), n.lue("PowerBombs")), (10, 10, 11))

    def test_talteen_jaanyt_spark_hukkaan_aloittaa_alusta(self):
        n, tila = mallista(1)
        n.lataa(tila)
        n.aja(6, "a")
        n.kunnes(lambda: n.lue("LS_Loppu"), "a", "ylos")
        self.assertEqual(tgapu.palaute(n.peli), "THE STORED SPARK IS GONE")
        self.alkaa_alusta(n)

    def test_uusi_lataus_ei_kelpaa_talteen_jaaneen_tilalle(self):
        n, tila = mallista(1)
        n.lataa(tila)
        n.peli.kirjoita("SpecialSamusPaletteType", 1)                   # kuten kyykky täydestä vauhdista
        n.peli.kirjoita("SpecialPaletteTimer", 180)
        n.aja(5)
        self.assertEqual((n.lue("LS_Vaihe") == 1, n.lue("LS_Loppu") > 0), (True, True))
        self.alkaa_alusta(n)

    def test_piikit_tappavat_kun_spark_on_tallessa(self):
        n, tila = mallista(1)
        n.lataa(tila)
        self.alkaa_alusta(n, "oikea")

    def test_blue_suitin_menetys_sulkee_pylvaan_ja_aloittaa_alusta(self):
        n, tila = mallista(2)
        n.lataa(tila)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("KS_Puku")), (1, 1))
        n.kunnes(lambda: not n.lue("KS_Puku"), "vasen", "b", enintaan=60)
        n.aja(3)
        self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, "THE BLUE SUIT IS GONE"))
        self.alkaa_alusta(n)

    def test_crystal_spark_tavallisella_latauksella_ei_avaa(self):
        n = Nauhoitin(tgapu.lista(), OSA3)
        valitse(n, POMMIT)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
        shinespark.lataa(n)
        n.peli.kirjoita("Energy", 50)
        n.aja(10)
        n.aja(2, "ylos")
        n.aja(4, "vasen")
        crystalspark.laske_pommi(n, 27 * 16, "vasen")
        n.kunnes(lambda: n.liike == 4, enintaan=60)
        n.aja(2, "ylos")
        n.aja(6)
        n.aja(2, "ylos")
        n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)
        alku = n.tallenna()
        kesto = n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), enintaan=300)
        n.lataa(alku)

        def yritys(ennen):
            n.aja(kesto - ennen)
            n.aja(2, "a")
            n.kunnes(lambda: n.lue("Pose") in FLASH, *KAIKKI, enintaan=50)
        n.kokeile([lambda e=e: yritys(e) for e in crystalspark.ENNEN_LOPPUA], lambda: n.lue("Pose") in FLASH)
        n.kunnes(lambda: n.liike != 0x1B, enintaan=400)
        self.assertEqual(n.lue("SamusBoostTimer"), 0x400)               # blue suit tuli, mutta väärästä sparkista
        self.assertEqual((n.lue("LS_Vaihe"), n.lue("TGP_Auki")), (0, 0))


if __name__ == "__main__":
    unittest.main()
