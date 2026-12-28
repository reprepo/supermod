"""X-Plasma: X-Ray kuluttaa vihollisen suoja-ajan, joten sama laukaus osuu monta kertaa. Muuten laukaus osuu kerran."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import xplasma                  # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, KOLME, KAKSI = (tg.TEKNIIKAT.index("xplasma") * tg.TASOJA + k for k in range(3))
VAHINKO = 150                   # !XP_Vahinko


@functools.cache
def paikalla(huone, valittu=True):
    n = Nauhoitin(tgapu.lista(), huone)
    if valittu:
        xplasma.valitse(n)
    xplasma.paikalle(n, 190)
    n.aja(2, "oikea")
    n.aja(8)
    return n, n.tallenna()


class XPlasma(unittest.TestCase):
    def alku(self, huone, valittu=True):
        self.n, tila = paikalla(huone, valittu)
        self.n.lataa(tila)
        self.kunto = xplasma.vihollinen(self.n, 0, "health")
        return self.n

    def kunnossa(self):
        return xplasma.vihollinen(self.n, 0, "health") == self.kunto

    def neuvo(self):
        return " ".join(tgapu.palaute(self.n.peli).split())

    def ammu(self, *painallukset):
        """Yksi laukaus. Painallukset: (ruutuja osumasta, kesto). Palauttaa osumat."""
        n, pienin = self.n, self.kunto
        n.aja(2, "x")
        osumasta = None
        for _ in range(400):
            if not xplasma.lentaa(n):
                break
            pohjassa = osumasta is not None and any(a <= osumasta < a + kesto for a, kesto in painallukset)
            n.aja(1, *(("b",) if pohjassa else ()))
            pienin = min(pienin, xplasma.vihollinen(n, 0, "health"))
            if osumasta is not None:
                osumasta += 1
            elif pienin < self.kunto:
                osumasta = 0
        n.aja(3)
        return (self.kunto - pienin) // VAHINKO

    def test_ilman_xrayta_yksi_osuma(self):
        for huone in (VAPAA, KOLME, KAKSI):
            with self.subTest(huone):
                self.alku(huone)
                self.assertEqual((self.ammu(), self.neuvo()), (1, "TAP X RAY DURING THE HIT"))
                self.assertTrue(self.kunnossa())
                self.assertEqual((self.n.lue("TGP_Auki"), self.n.lue("TG_Putki")), (0, 0))

    def test_osumat_tulevat_painalluksista_eivat_ajasta(self):
        for kesto in (20, 90):
            with self.subTest(kesto):
                self.alku(KOLME)
                self.assertEqual((self.ammu((0, kesto)), self.neuvo()), (2, "2 HITS TAP FASTER"))
                self.assertTrue(self.kunnossa())

    def test_monta_laukausta_ei_kaada(self):
        for huone in (KOLME, KAKSI):
            with self.subTest(huone):
                n = self.alku(huone)
                for ruutu in range(300):
                    n.aja(1, *(("x",) if ruutu % 4 < 2 else ()))
                    self.assertGreater(xplasma.vihollinen(n, 0, "health"), 0)
                n.kunnes(lambda: not xplasma.lentaa(n))
                n.aja(3)
                self.assertEqual(self.neuvo(), "ONE SHOT AT A TIME")
                self.assertTrue(self.kunnossa())
                self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_seuraava_laukaus_edellisen_kadotessa_ei_kaada(self):
        """Uusi laukaus lähtee täsmälleen sillä ruudulla, jolla edellinen katoaa: osumat eivät saa kertyä."""
        n = self.alku(KOLME)
        n.aja(2, "x")
        jakso = 2 + n.kunnes(lambda: not xplasma.lentaa(n))
        for vali in range(jakso - 2, jakso + 2):
            with self.subTest(vali):
                n = self.alku(KOLME)
                for ruutu in range(4 * vali):
                    n.aja(1, *(("x",) if ruutu % vali < 2 else ()))
                    self.assertGreaterEqual(xplasma.vihollinen(n, 0, "health"), self.kunto - VAHINKO)
                self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_xray_pitaa_valita(self):
        n = self.alku(KOLME, valittu=False)
        n.aja(2, "x")
        n.aja(5)
        n.aja(3, "b")
        self.assertEqual(self.neuvo(), "SELECT X RAY")

    def test_vapaa_taso_laskee_osumat(self):
        n = self.alku(VAPAA)
        xplasma.osumia(n, 0, 4)
        n.aja(3)
        self.assertRegex(self.neuvo(), r"^[4-9] HITS( OR MORE)?$")
        self.assertTrue(self.kunnossa())
        self.assertEqual(n.lue("TG_Putki"), 1)

    def test_molemmat_viholliset_pitaa_kaataa(self):
        n = self.alku(KAKSI)
        xplasma.osumia(n, 0, 4)
        n.aja(20)
        self.assertEqual((xplasma.vihollinen(n, 0, "health"), n.lue("TGP_Auki")), (0, 0))
        xplasma.toinen(n)
        n.aja(3)
        self.assertEqual((xplasma.vihollinen(n, 1, "health"), n.lue("TGP_Auki")), (0, 1))

    def liikkuu(self):
        n = self.n
        n.aja(60)
        self.assertEqual(n.lue("TimeIsFrozenFlag"), 0)
        ennen = n.x
        n.aja(30, "oikea")
        self.assertGreater(n.x, ennen + 20)

    def test_peli_jatkuu_kun_vihollinen_kaatuu(self):
        n = self.alku(KOLME)
        xplasma.osumia(n, 0, 3)
        n.aja(120, "b")
        self.liikkuu()

    def test_peli_jatkuu_kun_xray_ei_ehdi_sammua(self):
        """Tasan 12 ruudun naputus pitää X-Rayn päällä niin kauan kuin se jatkuu."""
        n = self.alku(KOLME)
        n.aja(2, "x")
        n.kunnes(lambda: not self.kunnossa(), enintaan=60)
        for _ in range(25):
            n.aja(6, "b")
            n.aja(6)
        self.assertNotEqual(n.lue("TimeIsFrozenFlag"), 0)
        self.liikkuu()
        self.assertTrue(self.kunnossa())

    def test_kartan_viholliset_ovat_koodin_taulukossa(self):
        for huone in (VAPAA, KOLME, KAKSI):
            with self.subTest(huone):
                n = self.alku(huone)
                kohta = tgapu.rom_kohta(n.peli.symbolit["XP_Kunnot"]) + 4 * (huone % tg.TASOJA)
                kunnot = [int.from_bytes(n.peli._rom[kohta + 2 * k:kohta + 2 * k + 2], "little") for k in (0, 1)]
                self.assertEqual([xplasma.vihollinen(n, k, "health") for k in (0, 1)], kunnot)

    def test_power_beam_parantaa_ja_neuvoo_plasman_puuttuessa(self):
        """Jos Plasma otetaan pois tauolla, Power Beam -osuma parantaa vihollisen ja pyytää kytkemään Plasman."""
        n = self.alku(KOLME)
        n.peli.kirjoita("EquippedBeams", 0)
        for _ in range(3):
            n.aja(2, "x")
            n.kunnes(lambda: not xplasma.lentaa(n), enintaan=100)
            n.aja(3)
            self.assertTrue(self.kunnossa())
            self.assertEqual(self.neuvo(), "EQUIP PLASMA")

    def test_tappo_ilman_xrayta_ei_avaa_estetta_eika_jumita(self):
        """Charge+Plasma ilman X-Rayta ja Screw Attack eivät avaa estettä, vaan vihollinen palaa eloon."""
        peli = tgapu.lista()
        peli.kirjoita("TG_OmatVarusteet", 1)
        peli.kirjoita("TG_OmatEsineet", 0x8004)
        peli.kirjoita("TG_OmatSateet", 0x1008)
        tgapu.huoneeseen(peli, KOLME)
        n = Nauhoitin(peli, KOLME)
        xplasma.paikalle(n, 190)
        n.aja(70, "x")
        n.aja(2)
        n.kunnes(lambda: not xplasma.lentaa(n), enintaan=100)
        n.aja(5)
        self.assertEqual(peli.lue("TGP_Auki"), 0)
        self.assertEqual(xplasma.vihollinen(n, 0, "health"), 3 * VAHINKO)

        peli.kirjoita("TG_OmatEsineet", 0x800C)
        peli.kirjoita("TG_OmatSateet", 0x0008)
        tgapu.vaihda_huone(peli, KOLME)
        n = Nauhoitin(peli, KOLME)
        n.kunnes(lambda: n.x >= 256, "oikea", enintaan=250)
        n.aja(3, "oikea")
        n.aja(2, "oikea", "a")
        n.aja(15, "oikea")
        n.aja(5)
        self.assertEqual(peli.lue("TGP_Auki"), 0)
        self.assertEqual(xplasma.vihollinen(n, 0, "health"), 3 * VAHINKO)


if __name__ == "__main__":
    unittest.main()
