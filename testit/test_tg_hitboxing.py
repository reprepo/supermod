"""Hitboxing: Plasman osuma antaa 16 ruutua aikaa juosta vihollisen läpi. Yksi laukaus kelpaa, osuma tai hakkaaminen ei."""
import functools
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin
import hitboxing                # mallitekija lisää kansion testit/mallit polkuun

VAPAA, YKSI, KOLME, PARIT = (tg.huoneen_numero(f"hitboxing_{t}") for t in (1, 2, 3, 4))
JUOSTEN, KAVELLEN = ("oikea", "b"), ("oikea",)
PYLVAS = "ONE SHOT EACH AND NO DAMAGE"
OHI = 430                       # ainoan vihollisen (x 392) oikealla puolella


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


def viivalta(huone):
    n, tila = viivalla(huone)
    n.lataa(tila)
    return n


def ohitettuja(n):
    return sum(n.lue(n.peli.osoite("HB_Ohitettu") + 2 * k) for k in range(6))


def ohi(n, x, napit=JUOSTEN, laukaus=lambda k: k < 2, viive=0):
    """Viiveen jälkeen kulkee kohtaan x ja ampuu niillä ruuduilla, joilla laukaus on tosi. Palauttaa, selvisikö Samus osumatta."""
    energia = n.lue("Energy")
    n.aja(viive, *napit)
    for k in range(120):
        if n.x >= x:
            break
        n.aja(1, *napit, *(("x",) if laukaus(k) else ()))
    return n.lue("Energy") == energia


class Ikkuna(unittest.TestCase):
    def leveys(self, mista, napit, viiveet):
        """Laukaisu eri ruuduilla: ohitus lasketaan täsmälleen silloin, kun peli päästää läpi, ja neuvo kertoo suunnan."""
        n = viivalta(YKSI)
        n.kunnes(lambda: n.x >= mista, *napit, enintaan=400)
        tila, tulokset = n.tallenna(), []
        for viive in viiveet:
            n.lataa(tila)
            osumatta = ohi(n, OHI, napit, viive=viive)
            self.assertEqual((ohitettuja(n), n.lue("TGP_Auki")), (osumatta, osumatta), viive)
            tulokset.append(tgapu.palaute(n.peli))
        hyvia = tulokset.count("GOOD")
        aikaisia = tulokset.index("GOOD")
        self.assertEqual(tulokset, ["EARLY"] * aikaisia + ["GOOD"] * hyvia + ["LATE"] * (len(tulokset) - aikaisia - hyvia))
        self.assertTrue(aikaisia and tulokset[-1] == "LATE", tulokset)
        return hyvia

    def test_juosten_noin_20_ruutua(self):
        for mista in (268, 271):
            self.assertAlmostEqual(self.leveys(mista, JUOSTEN, range(26)), 20, delta=1)

    def test_kavellen_noin_8_ruutua(self):
        self.assertAlmostEqual(self.leveys(330, KAVELLEN, range(4, 24)), 8, delta=1)

    def parin_leveys(self, numero, vali):
        n = viivalta(PARIT)
        viholliset = hitboxing.viholliset(n)
        for x in viholliset[:2 * numero:2]:
            hitboxing.ammu(n, x, 30)
        ensimmainen, toinen = viholliset[2 * numero:][:2]
        self.assertEqual(toinen - ensimmainen, vali)
        n.kunnes(lambda: n.x >= ensimmainen - 90, *JUOSTEN)
        tila, onnistuneita = n.tallenna(), 0
        for viive in range(20):
            n.lataa(tila)
            osumatta = ohi(n, toinen + 20, viive=viive)
            self.assertEqual(ohitettuja(n), 2 * numero + 2 if osumatta else 0, viive)    # osuma vie myös edelliset
            onnistuneita += osumatta
        return onnistuneita

    def test_parin_vali_kaventaa_ikkunaa(self):
        for numero, (vali, leveys) in enumerate(((40, 11), (52, 8), (64, 6))):
            with self.subTest(vali=vali):
                self.assertAlmostEqual(self.parin_leveys(numero, vali), leveys, delta=1)    # vaihtelee askeleen mukaan


class Saannot(unittest.TestCase):
    def test_ilman_laukausta_ja_kestosuojan_aikana_ei_kelpaa(self):
        n = viivalta(YKSI)
        self.assertFalse(ohi(n, OHI, laukaus=lambda k: False))
        self.assertEqual((n.lue("SamusInvincibilityTimer") > 0, ohitettuja(n), tgapu.palaute(n.peli)),
                         (True, 0, "SHOOT JUST BEFORE YOU TOUCH"))
        n.kunnes(lambda: n.x >= 650, *JUOSTEN)
        n.aja(5)
        self.assertEqual((n.lue("TGP_Auki"), tgapu.palaute(n.peli)), (0, PYLVAS))

    def test_hakkaaminen_vie_lapi_mutta_ei_kelpaa(self):
        n = viivalta(YKSI)
        self.assertTrue(ohi(n, OHI, laukaus=lambda k: k % 6 < 2))
        self.assertEqual((ohitettuja(n), tgapu.palaute(n.peli)), (0, "SHOOT ONLY ONCE"))

    def test_pylvas_aukeaa_vasta_kolmannesta(self):
        n, auki = viivalta(KOLME), []
        for x in hitboxing.viholliset(n):
            hitboxing.ammu(n, x)
            ohi(n, x + 20, laukaus=lambda k: False)
            auki.append(n.lue("TGP_Auki"))
        self.assertEqual(auki, [0, 0, 1])

    def test_unohtuneen_vihollisen_voi_ohittaa_uudestaan(self):
        n = viivalta(YKSI)
        ohi(n, OHI, laukaus=lambda k: False)
        n.kunnes(lambda: n.x <= 280, "vasen", enintaan=400)
        n.kunnes(lambda: n.lue("SamusInvincibilityTimer") == 0)
        hitboxing.ammu(n, 392)
        self.assertTrue(ohi(n, OHI, laukaus=lambda k: False))
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_vapaalla_tasolla_molemmat_suunnat_ja_vihollinen_ei_kuole(self):
        n = viivalta(VAPAA)
        hitboxing.taso_1(n)
        self.assertEqual((n.lue("TG_Putki"), n.lue("Energy"), n.lue("Enemy_health")), (2, 99, 1000))


class Ohitus(unittest.TestCase):
    """Test_tg_ohitus ei ammu: tässä ovat pomppiminen ja ampuminen yhtä aikaa."""

    def test_pomppimalla_ja_ampumalla_ei_paase(self):
        for huone, pylvas in ((YKSI, 42 * 16), (KOLME, 74 * 16), (PARIT, 90 * 16)):
            for nimi, hyppy, laukaus in (("nappi pohjassa", 0, 60), ("hakkaus", 0, 2), ("hyppy ja hakkaus", 20, 2)):
                with self.subTest(huone=huone, tapa=nimi):
                    n = viivalta(huone)
                    for k in range(600):
                        n.aja(1, *JUOSTEN, *(("a",) if k % 30 < hyppy else ()), *(("x",) if k % 6 < laukaus else ()))
                        if n.x > pylvas - 24:
                            break
                    self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))


if __name__ == "__main__":
    unittest.main()
