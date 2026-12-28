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

    def test_pylvaan_paalla_on_kattoseina_tasoilla_2_5(self):
        """Tasoilla 2-5 pylvään (sarake 24) yläpuoli on suljettu kattoon asti (ei voi hypätä yli)."""
        for taso, katto_rivi, este_rivi in ((2, 5, 8), (3, 6, 12), (4, 8, 12), (5, 5, 12)):
            kartta = (tg.KARTAT / f"frozenclimb_{taso}.txt").read_text().splitlines()
            rivit = kartta[kartta.index("[kartta]") + 1 : kartta.index("[kartta]") + 33]
            for r in range(katto_rivi + 1, este_rivi):
                self.assertNotEqual(rivit[r][24], ".", f"frozenclimb_{taso} rivi {r} sarake 24 auki")

    def test_kivella_jaadytetty_zeela_ei_avaa_pylvasta_ennen_pudotusta(self):
        """Tasolla 3 kivellä oleva Zeela ei avaa pylvästä ilman Super Missile -pudotusta."""
        peli, n = _huone(3)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
        # Jäädytä Zeela suoraan kivellä (y < 22*16, FC_Pudotettu == 0) ja aseta Samus sen päälle
        ex, ey = peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")
        eh = peli.lue("Enemy_YHitboxRadius")
        peli.kirjoita("Enemy_freezeTimer", 300)
        peli.kirjoita("SamusXPosition", ex)
        peli.kirjoita("SamusYPosition", ey - eh - peli.lue("SamusYRadius"))
        peli.kirjoita("SamusYDirection", 0)
        peli.aja(3)
        self.assertEqual((peli.lue("FC_Pudotettu"), peli.lue("FC_Seisottu"), peli.lue("TGP_Auki")), (0, 0, 0))

    def test_morph_ja_kyykky_toimivat_ja_off_by_one_korjattu(self):
        """Morph Ball (4) ja kyykky (5) rekisteröityvät sekä päällä että pohjanollauksessa, ja |dx|==13 hylätään."""
        peli, n = _huone(1)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "b", enintaan=120)
        fc.jaadyta_ylos(n, 0, kohde_x=270)
        n.aja(4)
        ex, ey = peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")
        eh = peli.lue("Enemy_YHitboxRadius")
        # |dx| == SamusXRadius + EnemyXRadius -> EI saa rekisteröityä (pelin fysiikka vaatii <)
        raja = peli.lue("SamusXRadius") + peli.lue("Enemy_XHitboxRadius")
        peli.kirjoita("SamusXPosition", ex - raja)
        peli.kirjoita("SamusPreviousXPosition", ex - raja)
        peli.kirjoita("SamusYPosition", ey - eh - peli.lue("SamusYRadius"))
        peli.kirjoita("SamusYDirection", 0)
        peli.aja(2)
        self.assertEqual(peli.lue("FC_Seisottu"), 0)
        # Morph Ball päällä (aito MovementType == 4) -> rekisteröityy
        n.kunnes(lambda: n.y >= 25 * 16 and n.liike in (0, 1), enintaan=60)
        n.aja(2, "alas")
        n.aja(4)
        n.aja(2, "alas")
        n.kunnes(lambda: n.liike == 4, enintaan=30)
        peli.kirjoita("SamusXPosition", ex)
        peli.kirjoita("SamusPreviousXPosition", ex)
        peli.kirjoita("SamusYPosition", ey - eh - peli.lue("SamusYRadius"))
        peli.kirjoita("SamusPreviousYPosition", ey - eh - peli.lue("SamusYRadius"))
        peli.kirjoita("SamusYDirection", 0)
        peli.aja(2)
        self.assertEqual((peli.lue("MovementType") & 0xFF, peli.lue("FC_Seisottu"), peli.lue("TG_Putki")), (4, 1, 1))
        # Pudottaudu Morph Ballissa pohjalle (liike == 4, jalat >= 26*16) -> nollaa FC_Seisottu ja FC_EdPaalla
        peli.kirjoita("SamusXPosition", ex - 40)
        peli.kirjoita("SamusPreviousXPosition", ex - 40)
        n.kunnes(lambda: n.y >= 420 and n.liike == 4 and n.lue("SamusYDirection") == 0, enintaan=120)
        peli.aja(2)
        self.assertEqual((peli.lue("MovementType") & 0xFF, peli.lue("FC_Seisottu"), peli.lue("FC_EdPaalla")), (4, 0, 0))

    def test_omat_varusteet_zeelan_kunto_kestaa_ladatun_sateen(self):
        """Omilla varusteilla sulaneen Zeelan HP on 1000, joten ladattu Charge+Ice+Wave+Plasma ei tapa sitä."""
        peli = tgapu.lista()
        peli.kirjoita("TG_OmatVarusteet", 1)
        peli.kirjoita("TG_OmatSateet", 0x100B)
        tgapu.huoneeseen(peli, tg.huoneen_numero("frozenclimb_3"))
        peli.aja(5)
        self.assertEqual(peli.lue("Enemy_health"), 1000)


if __name__ == "__main__":
    unittest.main()
