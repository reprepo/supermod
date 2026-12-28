"""Climbing with frozen enemies: jäädytettyjen vihollisten päällä seisominen, pylväs, Super Missile -pudotus ja palaute."""
import unittest

import tgapu
from ajuri import Peli  # noqa: F401
import tg
import mallitekija
from mallit import frozenclimb as fc


def _huone(taso):
    peli = tgapu.lista()
    numero = tg.huoneen_numero(f"frozenclimb_{taso}")
    tgapu.huoneeseen(peli, numero)
    return peli, mallitekija.Nauhoitin(peli, numero)


class Kiipeily(unittest.TestCase):
    def test_vapaalla_tasolla_jaadytetty_ripper_kasvattaa_putkea(self):
        peli, n = _huone(1)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
        fc.jaadyta_ylos(n, 0, kohde_x=270)
        fc.hyppaa_paalle(n, 0)
        self.assertEqual(peli.lue("TG_Putki"), 1)
        self.assertEqual(tgapu.palaute(peli), "NICE STEP")

    def test_seinahyppy_ohi_ei_avaa_pylvasta_ja_neuvoo(self):
        peli, n = _huone(2)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
        # Siirretään Samus suoraan ylätasanteelle (ilman että on seissyt jäädytetyillä Rippereillä)
        peli.kirjoita("SamusXPosition", 22 * 16)
        peli.kirjoita("SamusYPosition", 12 * 16 - 21)
        peli.aja(5)
        self.assertEqual(peli.lue("TGP_Auki"), 0)
        self.assertEqual(tgapu.palaute(peli), "FREEZE THE ENEMIES TO CLIMB")

    def test_molempien_ripperien_paalla_seisominen_avaa_pylvaan(self):
        peli, n = _huone(2)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
        fc.jaadyta_ylos(n, 0, kohde_x=245)
        fc.hyppaa_paalle(n, 0)
        self.assertEqual(peli.lue("FC_Seisottu"), 1)
        self.assertEqual(peli.lue("TGP_Auki"), 0, "yksi Ripper ei vielä avaa pylvästä")
        fc.jaadyta_paalta(n, 1, min_x=265, max_x=285)
        fc.hyppaa_paalle(n, 1)
        self.assertEqual(peli.lue("FC_Seisottu"), 3)
        self.assertEqual(peli.lue("TGP_Auki"), 1)

    def test_super_missile_pudottaa_zeelan_ja_suora_tappo_neuvoo(self):
        peli, n = _huone(3)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
        # Ilman Super Missileä Zeela pysyy ylhäällä kelluvalla kivellä (y <= 304)
        n.aja(120)
        self.assertLessEqual(peli.lue("Enemy_YPosition"), 304)
        # Super Missile seinään pudottaa Zeelan lattialle (y >= 416)
        n.kunnes(lambda: peli.lue("Enemy_XPosition") >= 256 or peli.lue("Enemy_YPosition") >= 260, enintaan=150)
        n.aja(1, "oikea")
        n.aja(2, "select")
        n.aja(4)
        n.aja(2, "x")
        n.kunnes(lambda: peli.lue("Enemy_YPosition") >= 416, enintaan=120)
        self.assertGreaterEqual(peli.lue("Enemy_YPosition"), 416)
        # Jos Zeela tapetaan suoralla osumalla (Enemy_ID == 0), neuvotaan ampumaan seinään
        peli.kirjoita("Enemy_ID", 0)
        peli.aja(3)
        self.assertEqual(tgapu.palaute(peli), "SHOOT THE WALL NOT ZEELA")

    def test_vedenalainen_taso_vaatii_kaikki_kolme_vihollista(self):
        peli, n = _huone(4)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=300)
        peli.kirjoita("FC_Seisottu", 3)
        peli.aja(3)
        self.assertEqual(peli.lue("TGP_Auki"), 0, "kaksi Ripperiä ei riitä")
        peli.kirjoita("FC_Seisottu", 7)
        peli.aja(3)
        self.assertEqual(peli.lue("TGP_Auki"), 1, "kaikki kolme avaavat pylvään")


if __name__ == "__main__":
    unittest.main()
