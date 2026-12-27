"""Omien varusteiden sivu: valinnat, liikkuminen, vaikutus huoneessa ja listan otsikon väri."""
import unittest

import tgapu
from ajuri import Peli  # noqa: F401  (lisää tyokalut-kansion polkuun)
import tg

KYTKIN = tg.PAIKKOJA + 2                     # TG_Kohta: listan rivi EQUIPMENT
OLETUS = 17                     # TG_VarusteKohta: USE ROOM DEFAULT
MORPH, BOMBS = 0x0004, 0x1000
SPAZER, PLASMA = 4, 8
OTSIKKO = (1 * 0x40) + 8 * 2


def sivu():
    peli = tgapu.lista()
    peli.kirjoita("TG_Kohta", KYTKIN)
    peli.paina("a")
    peli.aja(3)
    return peli


class Sivu(unittest.TestCase):
    def valitse(self, peli, kohta):
        peli.kirjoita("TG_VarusteKohta", kohta)
        peli.paina("a")

    def test_a_avaa_sivun_ja_b_palaa_listaan(self):
        peli = sivu()
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("TG_OmatVarusteet")), (1, 0))
        peli.paina("b")
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("TG_Kohta")), (0, KYTKIN))
        peli.paina("oikea")                     # sivulle painallus vaihtaa kytkimen avaamatta sivua
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("TG_OmatVarusteet")), (0, 1))

    def test_varusteen_vaihto_ottaa_omat_kayttoon(self):
        peli = sivu()
        esineet = peli.lue("TG_OmatEsineet")
        self.valitse(peli, 2)
        self.assertEqual((peli.lue("TG_OmatEsineet"), peli.lue("TG_OmatVarusteet")), (esineet ^ BOMBS, 1))
        self.valitse(peli, OLETUS)
        self.assertEqual((peli.lue("TG_OmatEsineet"), peli.lue("TG_OmatVarusteet")), (esineet ^ BOMBS, 0))

    def test_spazer_ja_plasma_eivat_ole_yhta_aikaa(self):
        peli = sivu()
        for kohta, odotettu in ((13, SPAZER), (14, PLASMA), (14, 0), (13, SPAZER)):
            self.valitse(peli, kohta)
            self.assertEqual(peli.lue("TG_OmatSateet") & (SPAZER | PLASMA), odotettu)

    def test_kohdistin_kay_kaikissa_kohdissa(self):
        peli = sivu()

        def reitti(*napit):
            kohdat = []
            for nappi in napit:
                peli.paina(nappi)
                kohdat.append(peli.lue("TG_VarusteKohta"))
            return kohdat
        self.assertEqual(reitti(*["alas"] * 11), [*range(1, 10), OLETUS, 0])
        self.assertEqual(reitti("alas", "oikea", "ylos"), [1, 10, 0])
        self.assertEqual(reitti("ylos", "ylos", "oikea", "alas", "ylos"), [OLETUS, 9, 16, OLETUS, 9])
        self.assertEqual(reitti("oikea", "vasen"), [16, 7])

    def test_omat_varusteet_ovat_huoneessa_eika_ennatysta_saa(self):
        peli = sivu()
        self.valitse(peli, 2)
        self.valitse(peli, 13)
        esineet, sateet = peli.lue("TG_OmatEsineet"), peli.lue("TG_OmatSateet")
        peli.paina("b")
        tgapu.huoneeseen(peli, 1)
        peli.aja(60)
        peli.aja(40, "oikea")                   # lähtöviivan yli
        self.assertEqual((peli.lue("EquippedItems"), peli.lue("EquippedBeams")), (esineet, sateet))
        self.assertEqual(peli.lue("TG_EiEnnatysta"), 1)


class Malli(unittest.TestCase):
    """Malli käyttää huoneen varusteita, vaikka pelaajalla olisi omat."""

    def tarkista(self, tekniikka, taso):
        peli = tgapu.lista()
        peli.kirjoita("TG_OmatVarusteet", 1)
        tgapu.huoneeseen(peli, tg.TEKNIIKAT.index(tekniikka) * tg.TASOJA + taso - 1)
        omat = peli.lue("EquippedItems"), peli.lue("EquippedBeams")
        self.assertEqual(omat, (peli.lue("TG_OmatEsineet"), peli.lue("TG_OmatSateet")))
        self.assertEqual(tgapu.aja_malli(peli)[0], 1, peli.tilanne())
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 0, 900)
        tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("EquippedItems"), peli.lue("EquippedBeams")), omat, "pelaaja saa omansa takaisin")

    def test_hyppykengat_eivat_haittaa_wall_jumpia(self):
        self.tarkista("walljump", 2)

    def test_mallilla_on_chargen_vaiheen_sade(self):
        self.tarkista("charge", 2)


class Otsikko(unittest.TestCase):
    def test_vari_vaihtuu_kun_kaikki_on_suoritettu(self):
        peli = sivu()
        osoite = peli.osoite("GameOptionsMenuTilemap") + OTSIKKO
        valmiit = [k * tg.TASOJA + taso for k, nimi in enumerate(tg.TEKNIIKAT) for taso in range(tg.TASOJA)
                   if (tg.KARTAT / f"{nimi}_{taso + 1}.txt").exists()]
        for huoneet, paletti in ((valmiit[:-1], 0), (valmiit, 5)):
            for huone in huoneet:
                peli.kirjoita(peli.osoite("TG_Ennatykset") + 2 * huone, 100)
            peli.paina("b" if peli.lue("TG_Sivu") else "a")
            peli.aja(2)
            self.assertEqual(peli.lue(osoite) >> 10 & 7, paletti)


if __name__ == "__main__":
    unittest.main()
