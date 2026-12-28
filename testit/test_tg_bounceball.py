"""Bounce ball: vain juoksuvauhdin säilyttänyt pallo kelpaa, ja jokainen allas kerran."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import bounceball               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, YKSI, PIIKIT, KAKSI = (tg.TEKNIIKAT.index("bounceball") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class BounceBall(unittest.TestCase):
    def alku(self, huone):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        return self.n

    def tulos(self):
        return self.n.lue("TG_Putki"), tgapu.palaute(self.n.peli)

    def hyppaa(self, n, morph, *pohjassa, juoksu=0):
        """Hyppy altaaseen. Alas-painallukset alkavat, kun hypystä on kulunut morph ruutua, ja niiden aikana pohjassa ovat napit."""
        n.kunnes(lambda: n.x >= juoksu, "oikea", enintaan=400)              # tähän asti kävellen
        n.kunnes(lambda: n.x >= 440, "oikea", "b", enintaan=400)
        n.aja(20, "oikea", "b", "a")
        n.aja(morph - 20, "oikea", "b", *pohjassa)
        for napit in (("alas",), (), ("alas",)):
            n.aja(3, *napit, "b", *pohjassa)
        n.aja(100, "oikea", "b", *pohjassa)

    def test_hyppynappi_sailyttaa_vauhdin(self):
        self.hyppaa(self.alku(YKSI), 26, "a")
        self.assertEqual((self.n.lue("TGP_Auki"), *self.tulos()), (1, 1, ""))

    def test_ilman_hyppynappia_vauhti_katoaa(self):
        self.hyppaa(self.alku(YKSI), 26)
        self.assertEqual((self.n.lue("TGP_Auki"), *self.tulos()), (0, 0, "HOLD JUMP AS YOU MORPH"))

    def test_lyhyesta_juoksusta_neuvotaan_juoksemaan_pidempaan(self):
        self.hyppaa(self.alku(YKSI), 26, "a", juoksu=432)
        self.assertEqual((self.n.lue("TGP_Auki"), *self.tulos()), (0, 0, "RUN LONGER BEFORE YOU JUMP"))

    def test_jaloin_altaaseen_ei_aukea(self):
        n = self.alku(YKSI)
        n.kunnes(lambda: n.x >= 440, "oikea", "b", enintaan=400)
        n.aja(20, "oikea", "b", "a")
        n.aja(150, "oikea", "b")
        self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki")), (0, 0))

    def test_molemmat_altaat_tarvitaan(self):
        n = self.alku(KAKSI)
        bounceball.pomppu(n, 440)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki")), (0, 1))
        bounceball.seisomaan(n)
        bounceball.ylos(n, 55 * 16)
        bounceball.pomppu(n, 1304)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki")), (1, 2))

    def test_piikkeihin_osuva_pallo_ottaa_vahinkoa(self):
        n = self.alku(PIIKIT)
        n.kunnes(lambda: n.x >= 340, "oikea", "b", enintaan=400)            # liian aikaisin: pomppu ei kanna piikkien yli
        for ruutuja, napit in ((8, ("oikea", "b", "a")), (3, ("alas", "a")), (3, ("a",)), (3, ("alas", "a"))):
            n.aja(ruutuja, *napit)
        n.kunnes(lambda: n.lue("Energy") < 299, "oikea", "b", enintaan=300)
        n.aja(20)
        self.assertEqual((n.lue("TGP_Auki"), *self.tulos()), (0, 0, "LAND ON THE LIGHT STONES"))
