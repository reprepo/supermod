"""Wrap-around shot: lohko kelpaa vain huoneen oikean reunan yli, ja etäisyys reunasta valitsee rivin."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import wraparound               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, YKSI, KOLME = (tg.TEKNIIKAT.index("wraparound") * tg.TASOJA + k for k in range(3))
AIKAA = 360                     # !WA_Aikaa


@functools.cache
def alhaalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    wraparound.alas(n)
    return n, n.tallenna()


class WrapAround(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = alhaalla(huone)
        self.n.lataa(tila)
        return self.n

    def ammu(self, huone, x, *napit, suunta="oikea"):
        """Laukaus kohdasta x. Palauttaa osutut kohteet ja neuvon."""
        n = self.alku(huone)
        wraparound.paikalle(n, x)
        n.aja(2, suunta)
        n.aja(8, *napit)
        n.aja(2, *napit, "x")
        n.aja(60, *napit)
        return n.lue("TGP_Taulut"), tgapu.palaute(n.peli)

    def test_etaisyys_reunasta_valitsee_rivin(self):
        for x, tulos in ((148, (1, "")), (158, (1, "")), (115, (0, "TOO HIGH   STEP RIGHT")), (190, (0, "TOO LOW   STEP LEFT"))):
            with self.subTest(x):
                osutut, neuvo = self.ammu(YKSI, x, "r")
                self.assertEqual((osutut, " ".join(neuvo.split())), (tulos[0], " ".join(tulos[1].split())))
                self.assertEqual(self.n.lue("TGP_Auki"), osutut)

    def test_vaakaan_ammuttu_ei_tule_takaisin(self):
        self.assertEqual(self.ammu(YKSI, 152), (0, "AIM DIAGONALLY"))

    def test_suora_osuma_seinan_lapi_ei_kelpaa(self):
        """Wave osuu lohkoon myös vasemmalta seinän läpi: lohko särkyy, mutta pylväs pysyy kiinni."""
        self.assertEqual(self.ammu(YKSI, 113, "r", suunta="vasen"), (0, "HIT IT OVER THE RIGHT EDGE"))
        self.assertEqual((self.n.lue("TGP_Auki"), self.n.lue("WA_Ehjat")), (0, 0))

    def test_kolmesta_lohkosta_kaksi_ei_riita(self):
        n = self.alku(KOLME)
        for x, bitti in ((200, 1), (156, 2)):
            wraparound.osu(n, x, bitti)
        self.assertEqual((n.lue("TGP_Taulut"), n.lue("TGP_Auki")), (3, 0))
        wraparound.osu(n, 136, 4)
        n.aja(1)
        self.assertEqual((n.lue("TGP_Taulut"), n.lue("TGP_Auki"), n.lue("TG_Putki")), (7, 1, 1))

    def test_aika_loppuu_ja_lohkot_palautuvat(self):
        n = self.alku(KOLME)
        wraparound.osu(n, 200, 1)
        n.aja(AIKAA - 5)
        self.assertEqual(n.lue("TGP_Taulut"), 1)
        n.aja(10)
        self.assertEqual((n.lue("TGP_Taulut"), tgapu.palaute(n.peli)), (0, "TOO SLOW"))
        n.aja(80)
        self.assertEqual(n.lue("WA_Ehjat"), 7)
        wraparound.osu(n, 200, 1)

    def test_vapaalla_tasolla_valo_sammuu_kun_lohko_palautuu(self):
        n = self.alku(VAPAA)
        wraparound.osu(n, 200, 1)
        self.assertEqual(n.lue("TG_Putki"), 1)
        n.kunnes(lambda: not n.lue("TGP_Taulut"), enintaan=450)
        self.assertEqual((n.lue("WA_Ehjat"), n.lue("TG_Putki")), (7, 1))

    def test_koodin_rivit_ovat_kartan_lohkot_ja_valot(self):
        for huone in (VAPAA, YKSI, KOLME):
            with self.subTest(huone):
                taso = tg.Taso(tg.KARTAT / f"wraparound_{huone % tg.TASOJA + 1}.txt")
                lohkot = [y for y, rivi in enumerate(taso.kartta.etuala) if rivi[0][0] >> 12 == tg.TYYPIT["ammuttava"]]
                valot = {arvo: y for nimi, _, y, arvo in taso.plmt if nimi == "TG_PLM_Taulu"}
                self.assertEqual(lohkot, sorted(valot.values()))
                n = self.alku(huone)
                peli = n.peli
                osoite = peli.symbolit[f"WA_Tasot_t{huone % tg.TASOJA + 1}"]
                kohta = tgapu.rom_kohta(osoite)
                rivit = [int.from_bytes(peli._rom[kohta + 2 * k:kohta + 2 * k + 2], "little") for k in range(len(valot))]
                self.assertEqual(rivit, [valot[1 << k] for k in range(len(valot))])


if __name__ == "__main__":
    unittest.main()
