"""X-Mode: pommi-X-Moden 1 ruudun ikkuna, aikainen ja myöhäinen yritys, neuvot, esteet ja blue suit."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import xmode
import tg

VAPAA, ESTE, SININEN = (tg.TEKNIIKAT.index("xmode") * tg.TASOJA + k for k in range(3))


@functools.cache
def pommilla(huone, ladattu=False):
    """Pommi on laskettu, pallo avattu, astuttu oikealle ja käännytty vasemmalle odottamaan räjähdystä."""
    n = Nauhoitin(tgapu.lista(), huone)
    if ladattu:
        n.aja(120, "oikea", "b")
        n.aja(2, "alas")
        n.aja(4)
    else:
        n.kunnes(lambda: n.x >= 13 * 16, "oikea")
        n.aja(6)
    xmode.valitse_xray(n)
    n.aja(2, "alas")
    n.aja(4)
    n.aja(2, "alas")
    n.kunnes(lambda: n.liike == 4)
    n.aja(2, "x")
    n.aja(2, "ylos")
    n.kunnes(lambda: n.liike == 5)
    n.aja(1)
    n.aja(2, "ylos")
    n.kunnes(lambda: n.liike == 0)
    n.aja(10, "oikea")
    n.aja(1, "vasen")
    return n, n.tallenna()


class XMode(unittest.TestCase):
    def alku(self, huone, ladattu=False):
        self.n, tila = pommilla(huone, ladattu)
        self.n.lataa(tila)
        return self.n

    def yrita(self, odotus):
        n = self.n
        n.aja(odotus)
        n.aja(5, "vasen")
        n.aja(1, "vasen", "b")
        n.aja(3, "b")

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def test_ikkuna_on_yksi_ruutu_ja_palkki_nayttaa_aikaisen_ja_myohaisen(self):
        tulokset = []
        for odotus in range(20, 25):
            n = self.alku(VAPAA)
            self.yrita(odotus)
            xmodessa = bool(n.lue("TimeIsFrozenFlag") and n.lue("PoseInputHandler") == (n.peli.osoite("SamusPoseInputHandler_Normal") & 0xFFFF))
            tulokset.append((xmodessa, n.lue("TG_Putki"), n.lue("TG_PalkkiTulos")))
        # Vain odotus == 22 osuu ruudulle bt == 8 -> X-Mode ja GOOD (1); aikainen = 0 (EARLY), myöhäinen = 2 (LATE)
        self.assertEqual([t[0] for t in tulokset], [False, False, True, False, False])
        self.assertEqual([t[1] for t in tulokset], [0, 0, 1, 0, 0])
        self.assertEqual([t[2] for t in tulokset], [0, 0, 1, 2, 2])
        # 1 ruudun myöhäinen yritys (odotus == 23) näyttää TG_PalkkiArvo == +1 eikä +3
        n = self.alku(VAPAA)
        self.yrita(23)
        self.assertEqual((n.lue("TG_PalkkiTulos"), n.lue("TG_PalkkiArvo")), (2, 1))

    def test_putki_kasvaa_perakkaisissa_xmodeissa(self):
        """Toinen peräkkäinen pommi-X-Mode kasvattaa TG_Putken arvoon 2 (ei nollaa ensin LATE:lla)."""
        n = Nauhoitin(tgapu.lista(), VAPAA)
        n.kunnes(lambda: n.x >= 13 * 16, "oikea")
        n.aja(6)
        xmode.pommi_xmode(n)
        self.assertEqual(n.lue("TG_Putki"), 1)
        n.aja(15)
        n.kunnes(lambda: n.x >= 16 * 16, "oikea")
        n.aja(6)
        xmode.pommi_xmode(n)
        self.assertEqual(n.lue("TG_Putki"), 2)

    def test_taso3_xm_spark_nollautuu_ja_vauhtilohkoseina_muistuttaa(self):
        """XM_Spark nollautuu X-Modesta poistuttaessa, ja vauhtilohkoseinään kävely näyttää muistutuksen."""
        n = self.alku(SININEN, ladattu=True)
        self.yrita(22)
        n.aja(2, "b", "a")
        n.aja(50, "b")
        n.aja(10)
        self.assertEqual(self.neuvo(), "LET GO BEFORE CRASHING")
        # Toinen tavallinen X-Mode ilman sparkia ei saa toistaa LET GO BEFORE CRASHING -virhettä
        n.aja(6, "oikea")
        n.aja(10)
        xmode.pommi_xmode(n)
        n.aja(10, "b")
        n.aja(10)
        self.assertEqual(n.lue("XM_Spark"), 0)
        self.assertNotEqual(self.neuvo(), "LET GO BEFORE CRASHING")

        # Vauhtilohkoseinään (sarake 56) kävely näyttää GET BLUE SUIT IN X-MODE
        peli = tgapu.harjoitus(SININEN)
        peli.aja(400, "oikea")
        self.assertEqual(tgapu.palaute(peli), "GET BLUE SUIT IN X MODE")

    def test_este_aukeaa_vain_xmodella_lahtoviivan_jalkeen(self):
        n = self.alku(ESTE)
        # Ilman X-Modea este pysyy kiinni ja muistuttaa
        n.kunnes(lambda: n.x >= 24 * 16 - 20, "oikea")
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(self.neuvo(), "ENTER X MODE FIRST")
        # Oikea X-Mode avaa esteen
        n = self.alku(ESTE)
        self.yrita(22)
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_taso3_vaatii_xmode_blue_suitin_eika_tormays_riita(self):
        # X-Mode + spark + irrotus ennen kattoa -> blue suit ja este auki
        n = self.alku(SININEN, ladattu=True)
        self.yrita(22)
        n.aja(2, "b", "a")
        n.aja(27, "b")
        n.aja(10)
        self.assertEqual(n.lue("SamusBoostCounter") & 0xFF, 4)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertEqual(self.neuvo(), "X MODE BLUE SUIT")

        # Jos B:tä pitää pohjassa kattoon asti -> ei blue suitia, este kiinni, neuvo
        n = self.alku(SININEN, ladattu=True)
        self.yrita(22)
        n.aja(2, "b", "a")
        n.aja(50, "b")
        n.aja(10)
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(self.neuvo(), "LET GO BEFORE CRASHING")

    def test_taso3_vauhtilohkojen_lapi_ilman_xmodea_ei_avaa_estetta(self):
        n = Nauhoitin(tgapu.lista(), SININEN)
        n.aja(200, "oikea", "b")
        self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertEqual(n.maalissa, False)


if __name__ == "__main__":
    unittest.main()
