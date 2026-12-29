"""Draygon grapple kill: sähkökuolema, tykin rikkominen, RBO suitless, hylkäykset, tauko, sekoitus ja jäljet."""
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin  # noqa: F401
from mallit import draygongrapple as malli
from test_tg_kraidquick import Pelaaja

D1 = tg.TEKNIIKAT.index("draygongrapple") * tg.TASOJA


def harjoitus(taso):
    peli = tgapu.harjoitus(D1 + taso - 1)
    return Pelaaja(peli), peli


class Oikein(unittest.TestCase):
    def test_taso_1_vapaa_putki_ja_uusinta(self):
        n, peli = harjoitus(1)
        self.assertEqual(peli.lue("MaxSuperMissiles"), 0)
        malli.taso_1(n)
        self.assertEqual(peli.lue("TG_Putki"), 1)
        self.assertEqual(peli.lue("TG_Maalissa"), 0)
        # Odota että vapaa taso latautuu uudestaan putki tallessa
        n.kunnes(lambda: peli.lue("TG_Siirto") != 0, enintaan=120)
        tgapu.odota_huone(peli)
        peli.aja(5)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_Putki"), malli.vaihe(n)), (D1, 1, 1))

    def test_taso_2_riko_tykki_ja_sahkota(self):
        n, peli = harjoitus(2)
        self.assertEqual(peli.lue("MaxSuperMissiles"), 5)
        self.assertEqual(peli.lue(malli.OIKEA_TYKKI), 0)
        malli.taso_2(n)
        self.assertNotEqual(peli.lue("TG_Maalissa"), 0)
        self.assertEqual(peli.lue(malli.OIKEA_TYKKI), 1)
        self.assertEqual(malli.vaihe(n), 4)
        self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))

    def test_taso_3_suitless_rbo(self):
        n, peli = harjoitus(3)
        self.assertEqual(peli.lue("EquippedItems") & 0x0021, 0, "ei Gravitya eikä Variaa")
        self.assertEqual(peli.lue("MaxEnergy"), 399)
        malli.taso_3(n)
        self.assertNotEqual(peli.lue("TG_Maalissa"), 0)
        self.assertGreater(peli.lue("Energy"), 20)
        self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))


class VaarinJaRajat(unittest.TestCase):
    def test_odottaa_lahtoviivaa(self):
        n, peli = harjoitus(2)
        peli.aja(200)
        self.assertEqual((malli.vaihe(n), peli.lue("TG_Kesken"), peli.lue("Energy")), (1, 0, 299))

    def test_ampuminen_ilman_sahkoa_hylataan(self):
        n, peli = harjoitus(2)
        malli.aloita(n)
        peli.aja(20)
        peli.kirjoita("DG_Sahko", 0)
        peli.kirjoita("Enemy_health", 0)
        peli.aja(5)
        self.assertEqual(peli.lue("TG_Maalissa"), 0)
        self.assertEqual(tgapu.palaute(peli), "KILL WITH GRAPPLE SHOCK")
        n.kunnes(lambda: peli.lue("TG_Siirto") != 0, enintaan=120)
        tgapu.odota_huone(peli)
        peli.aja(5)
        self.assertEqual((peli.lue("TG_Huone"), malli.vaihe(n)), (D1 + 1, 1))

    def test_taso_3_energian_loppuminen_hylataan(self):
        n, peli = harjoitus(3)
        malli.aloita(n)
        peli.aja(20)
        peli.kirjoita("Energy", 2)
        peli.aja(5)
        self.assertEqual(peli.lue("TG_Maalissa"), 0)
        self.assertEqual(tgapu.palaute(peli), "OUT OF ENERGY")
        n.kunnes(lambda: peli.lue("TG_Siirto") != 0, enintaan=120)

    def test_sekoituksen_vapaa_taso_ei_nollaa_lapaisya(self):
        """Sekoituksessa vapaan tason läpäisy avaa oven eikä käynnistä TG_UusiYritystä."""
        n, peli = harjoitus(1)
        peli.kirjoita("SK_Kaynnissa", 1)
        peli.kirjoita("SK_Vuoro", 0)
        malli.aloita(n)
        malli.tartu_ja_sahkota(n, x_odotus=385)
        peli.aja(5)
        self.assertNotEqual(peli.lue("TG_Maalissa"), 0)
        peli.aja(120)
        self.assertEqual(malli.vaihe(n), 4)
        self.assertNotEqual(peli.lue("TG_Maalissa"), 0)
        self.assertEqual(peli.lue("TG_Siirto"), 0)

    def test_tauko_ja_paluu_pitavat_hdman_kunnossa(self):
        n, peli = harjoitus(2)
        peli.aja(10)
        peli.aja(2, "start")
        peli.aja(30)
        peli.aja(2, "start")
        peli.aja(40)
        self.assertEqual(peli.lue("GameState"), 8)
        taulut = [peli.lue(peli.osoite("HDMAObject_TablePointers") + i) for i in range(0, 12, 2)]
        sallitut = {peli.osoite("DG_MainLayersPalla") & 0xFFFF, peli.osoite("DG_MainLayersPois") & 0xFFFF}
        self.assertTrue(sallitut & set(taulut), "oma BG3-tekstit säilyttävä HDMA-taulukko on aktiivinen tauon jälkeen")


if __name__ == "__main__":
    unittest.main()
