"""Vaikeutetun pomon alku ja loppu ovat puhtaat, eikä NORMAL-pomo saa vaikeutetun koodia."""
import unittest

from kierros import (CROCOMIRE, DRAYGON, GOLDEN_TORIZO, KRAID, MOTHER_BRAIN, POMOT, SPORE_SPAWN, aloita_kierros, ammu_kunnes, kaada, kulje,
                     mother_brainin_sateeseen, mother_brainin_toiseen_vaiheeseen, odota_funktiota, siirra, viimeistele_mother_brain)
from test_devmode import KUOLEMATON, RAIVO, VAIKEUS, paan_kunto, pomolista, taisteluun
from test_v2_crocomire import LENTAA, OHJUS, osu, tila
from test_v2_bomb_torizo import aloita, kaskylista, tavallinen_taistelu
from test_v2_golden_torizo import SUPEROHJUS, alakertaan, ammu_pomoon, taisteluun as golden_torizo
from v2apu import ammukset, osoite, pomohuoneeseen, taustan_kirkkaus

# Taustan paletit 2-7, joiden pitää palata taistelun valoon. Muut ovat pomon omia, tai peli vaihtaa niitä kuolemassa.
PALETIT = ((2, 3, 4, 5, 6, 7), (2, 3, 4, 5, 6, 7), (2, 3, 4, 5), (2, 3, 4, 5, 6, 7), (7,), (3, 4, 5, 6, 7), (2, 3, 4, 6, 7),
           (2, 7), (2, 7), (2, 3, 5, 6))
# Spore Spawnin huoneessa peli hehkuttaa paletin 7 värejä 1-3 koko taistelun. Kuolemassa hehku jää siihen vaiheeseen, jossa se on.
HEHKU = {(SPORE_SPAWN, 7): slice(2, 8)}
V2_MUISTI = 0x200                                       # BR_Vaikea ja sen jälkeen koko V2:n oma muisti


class RaivonLoppu(unittest.TestCase):
    def raivoon(self, peli, numero):
        if numero == GOLDEN_TORIZO:
            alakertaan(peli)
        if numero == DRAYGON:
            siirra(peli, 0x80, 0x1B0)
        if numero == CROCOMIRE:
            siirra(peli, 0x260, 0x9B)
        if numero == MOTHER_BRAIN:
            mother_brainin_toiseen_vaiheeseen(peli)
        peli.aja_kunnes(lambda: peli.lue("V2_Vaihe") == 2, 4000)

    def viimeistele(self, peli, numero):
        if numero == CROCOMIRE:
            peli.aja_kunnes(lambda: peli.lue("Crocomire_deathSequenceIndex") == 0x48, 1000)
            osu(peli, OHJUS, 9999)
            peli.aja_kunnes(lambda: tila(peli) == LENTAA, 900)
            osu(peli, OHJUS, 9999)
            peli.aja_kunnes(lambda: peli.lue("BR_Pomo") > numero, 600)
        elif numero == MOTHER_BRAIN:
            peli.kirjoita(paan_kunto(peli), 1)
            ammu_kunnes(peli, lambda: peli.lue(paan_kunto(peli)) == 0, vihollinen=1)
            peli.kirjoita("Energy", 1499)
            odota_funktiota(peli, "MotherBrainBody_function", "Function_MBBody_Phase2_FiringRainbowBeam_StartFiringRainbowBeam")
            viimeistele_mother_brain(peli)
        elif numero == GOLDEN_TORIZO:
            ammu_kunnes(peli, lambda: peli.lue("BR_Pomo") > numero, ohjuksilla=False)
        else:
            kaada(peli, numero)

    def paletit(self, peli, paikka):
        tavut = peli.lue_tavut(paikka, 0xC0)
        return {n: tavut[(n - 2) * 32:(n - 1) * 32] for n in range(2, 8)}

    def valo_palaa(self, numero):
        """Kuolema raivon alun pimeydessä ja himmeässä valossa: huone kirkastuu, eikä musiikki jää vaiti."""
        peli = pomolista()
        taisteluun(peli, numero, VAIKEUS, KUOLEMATON, RAIVO)
        self.raivoon(peli, numero)
        alku = peli.tallenna()
        for ruutuja in (5, 400):
            with self.subTest(ruutuja=ruutuja):
                peli.lataa(alku)
                peli.aja(ruutuja)
                self.viimeistele(peli, numero)
                peli.aja(100)
                self.assertEqual([peli.lue(f"V2_{nimi}") for nimi in ("Vaihe", "Pimea", "ValoTaso", "Hiljaisuus")], [3, 0, 0, 0])
                nyt, valoisa = (self.paletit(peli, paikka) for paikka in (peli.osoite("Palettes") + 0x40, "V2_Varit"))
                self.assertGreater(taustan_kirkkaus(peli), 0)
                for paletti in PALETIT[numero]:
                    hehku = HEHKU.get((numero, paletti))
                    if hehku:
                        self.assertTrue(any(nyt[paletti][hehku]), "hehku ei jää mustaksi")
                        nyt[paletti], valoisa[paletti] = (v[:hehku.start] + v[hehku.stop:] for v in (nyt[paletti], valoisa[paletti]))
                    self.assertEqual(nyt[paletti], valoisa[paletti], f"paletti {paletti}")


class PuhdasAlku(unittest.TestCase):
    def muisti(self, numero, roska):
        peli = aloita_kierros(numero)
        peli.kirjoita("BR_Vaikea", 1)
        alku = peli.osoite("V2_Pimea")
        koko = peli.osoite("BR_Vaikea") + V2_MUISTI - alku
        peli.kirjoita_tavut(alku, bytes([roska]) * koko)
        self.assertTrue(kulje(peli, "oikea"))
        tavut = bytearray(peli.lue_tavut(alku, koko))
        # Kappale ja osuman ruutu saavat arvon vasta käytössä, ja $16-1F on jakamatta.
        for nimi, pituus in (("V2_Kappale", 2), ("V2_OsumaRuutu", 2), ("V2_Kirkkaat", 12)):
            paikka = peli.osoite(nimi) - alku
            ohi = 2 * (nimi == "V2_Kirkkaat")
            tavut[paikka + ohi:paikka + pituus] = bytes(pituus - ohi)
        return bytes(tavut)

    def edellisesta_ei_jaa_mitaan(self, numero):
        self.assertEqual(self.muisti(numero, 0x01).hex(), self.muisti(numero, 0).hex())


class Normaali(unittest.TestCase):
    """Vaikeutetun pomon koodi käyttää aina V2:n muistia. NORMAL-taistelu ei saa koskea siihen."""

    def taistele(self, numero):
        peli = pomohuoneeseen(numero, 0)
        self.assertEqual(peli.lue_tavut("BR_Vaikea", V2_MUISTI), bytes(V2_MUISTI), "alustus")
        if numero not in (KRAID, CROCOMIRE, MOTHER_BRAIN):
            for jakaja in (2, 4, 10):                                   # HARDin raivorajojen ohi, jokaisesta osuma
                if numero == GOLDEN_TORIZO and jakaja == 2:
                    alakertaan(peli)
                kunto = peli.lue("Enemy_health") // jakaja + 1
                peli.kirjoita("Enemy_health", kunto)
                peli.aja(150)
                peli.kirjoita("Energy", 1499)
                self.assertEqual(peli.lue_tavut("BR_Vaikea", V2_MUISTI), bytes(V2_MUISTI), f"kunto {kunto}")
        if numero == MOTHER_BRAIN:
            mother_brainin_sateeseen(peli)
            odota_funktiota(peli, "MotherBrainBody_function", "Function_MBBody_Phase3_Fighting_Main", 12000)
            siirra(peli, 0xC0, 0xC0)
            for _ in range(900):                                        # renkaat ovat vaikeutettuina erilaiset
                peli.kirjoita("Energy", 1499)
                peli.aja(1)
            viimeistele_mother_brain(peli)
        else:
            kaada(peli, numero)
        peli.aja(60)
        self.assertEqual(peli.lue_tavut("BR_Vaikea", V2_MUISTI), bytes(V2_MUISTI), "voitto")

    def test_bomb_torizo_hajoaa_alkuperaisilla_rajoilla(self):
        peli = aloita(tavallinen_taistelu)
        for kunto, hajonnut in ((800, 0), (351, 0), (340, 0x8000), (101, 0x8000), (90, 0xC000)):        # vatsa, sitten pää
            peli.kirjoita("Enemy_health", kunto)
            for _ in range(400):
                peli.kirjoita("Energy", 1499)
                peli.aja(1)
            self.assertEqual(peli.lue("Torizo_behavioralProperties") & 0xC000, hajonnut, kunto)

    def test_bomb_torizon_kaaria_tulee_nelja_paria(self):
        peli = aloita(tavallinen_taistelu)
        kaskylista(peli, "InstList_Torizo_FacingRight_SonicBooms_RightFootForward_0")
        peli.aja(4)
        self.assertEqual(peli.lue("Enemy_loopCounter"), 4)

    def test_golden_torizo_munii_ja_vaihtaa_varia_alkuperaisilla_rajoilla(self):
        def varit(vaikea, kunto):
            peli = golden_torizo(vaikea)
            peli.kirjoita("Enemy_health", kunto)
            ammu_pomoon(peli, OHJUS, edesta=False)                      # väri vaihtuu osumasta
            self.assertLess(peli.lue("Enemy_health"), kunto)
            peli.aja(60)
            return peli.lue_tavut(peli.osoite("Palettes") + 0x120, 0x40)
        normaali = varit(0, 5000)
        self.assertEqual(normaali, varit(1, 10000), "väri vaihtuu vaikeutettuna puolet hitaammin")
        self.assertNotEqual(normaali, varit(0, 2500))
        peli = golden_torizo(0)
        ammu_pomoon(peli, SUPEROHJUS)
        peli.aja(10)
        self.assertEqual(peli.lue_tavut("BR_Vaikea", V2_MUISTI), bytes(V2_MUISTI), "nappaa superohjuksen kuten ennenkin")
        peli.kirjoita("Enemy_health", 0x700)
        def munia():
            peli.kirjoita("Energy", 1499)
            return ammukset(peli, "EnemyProjectile_GoldenTorizoEgg")
        peli.aja_kunnes(munia, 4000)


for _numero, _pomo in enumerate(POMOT):
    _loppu = f"{_numero + 1:02}_{_pomo[0]}"
    setattr(RaivonLoppu, f"test_valo_palaa_{_loppu}", lambda self, numero=_numero: self.valo_palaa(numero))
    setattr(PuhdasAlku, f"test_puhdas_alku_{_loppu}", lambda self, numero=_numero: self.edellisesta_ei_jaa_mitaan(numero))
    setattr(Normaali, f"test_normaali_{_loppu}", lambda self, numero=_numero: self.taistele(numero))


if __name__ == "__main__":
    unittest.main()
