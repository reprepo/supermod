"""Ridley: alkuosumat ja X-factor — 4-osuman ikkuna, merkki, tason 3 super-avaus, tason 4 3X, jälkien puuttuminen ja sekoitus."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
from mallit import ridley as ri

R1, R2, R3, R4 = (tg.huoneen_numero(f"ridley_{t}") for t in (1, 2, 3, 4))


@functools.cache
def paikalla(huone):
    """Samus on ylittänyt lähtöviivan, asettunut tasanteelle x~108 ja valinnut Power Bombin."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("RI_Vaihe") in (2, 4), "oikea", enintaan=120)
    n.kunnes(lambda: n.x >= 90, "oikea", enintaan=80)
    n.aja(15)
    ri.valitse_ase(n, 3)
    return n, n.tallenna()


def kohdasta(huone):
    n, tila = paikalla(huone)
    n.lataa(tila)
    return n


def aja_xfactor(n, lataus_alku, vaista=True):
    n.kunnes(lambda: n.lue("RI_Aika") >= lataus_alku, enintaan=220)
    pb0 = n.lue("PowerBombs")
    for _ in range(130):
        n.aja(1, "x")
        if n.lue("PowerBombs") < pb0:
            break
    hp0 = n.lue("Energy")
    for dt in range(140):
        n.aja(1, "oikea") if (vaista and dt < 16) else n.aja(1)
        if n.lue("RI_Vaihe") != 2:
            break
    return n.lue("RI_SbaVahinko"), hp0 - n.lue("Energy"), tgapu.palaute(n.peli)


class IkkunaJaPalaute(unittest.TestCase):
    def test_merkki_ja_neljan_osuman_ikkuna(self):
        """Taso 1: CHARGE NOW! tulee ruudulla 114, 0-vahingon 4-osuman ikkuna 120..132 antaa GOOD ja putken."""
        n = kohdasta(R1)
        n.kunnes(lambda: n.lue("RI_Aika") >= 116, enintaan=140)
        self.assertEqual(tgapu.palaute(n.peli), "CHARGE NOW")

        for alku in (120, 126, 132):
            with self.subTest(lataus_alku=alku):
                n = kohdasta(R1)
                vah, sdmg, pal = aja_xfactor(n, alku)
                self.assertEqual(vah, 1200)
                self.assertEqual(sdmg, 0)
                self.assertEqual(pal, "GOOD")
                self.assertGreaterEqual(n.lue("TG_Putki"), 1)

    def test_aikainen_myohainen_vaara_paikka_ja_ei_sbaa(self):
        """Aikainen antaa EARLY, myöhäinen LATE, väärä paikka ikkunassa STAND AT BOSS, ja laukaisematon POWER BOMB."""
        # Liian aikainen (laukaisu 230: 1. läpikulku f=261 ennen tangiblea 269, 2. läpikulku f=325 kun Ridley jo nousee)
        n = kohdasta(R1)
        vah, _, pal = aja_xfactor(n, 110, vaista=False)
        self.assertLess(vah, 1200)
        self.assertEqual(pal, "EARLY")

        # Liian myöhäinen
        n = kohdasta(R1)
        vah, _, pal = aja_xfactor(n, 168, vaista=False)
        self.assertLess(vah, 1200)
        self.assertEqual(pal, "LATE")

        # Oikea ajoitus ikkunassa, mutta kaukana oikealla x=196 -> STAND AT BOSS
        n = kohdasta(R1)
        n.kunnes(lambda: n.x >= 196, "oikea", enintaan=100)
        vah, _, pal = aja_xfactor(n, 126, vaista=False)
        self.assertLess(vah, 1200)
        self.assertIn("STAND AT BOSS", pal)

        # Ei X-factoria ollenkaan -> POWER BOMB -neuvo
        n = kohdasta(R1)
        n.kunnes(lambda: n.lue("RI_Vaihe") == 6, enintaan=360)
        self.assertIn("POWER BOMB", tgapu.palaute(n.peli))


class TasotJaSekoitus(unittest.TestCase):
    def test_taso_3_hud_ja_super_aikaraja(self):
        """Tasolla 3 on 1 PB ja 5 Superia HUD-kuvakkeineen; ilman 3 superosumaa tulee TOO SLOW eikä este aukea."""
        n = Nauhoitin(tgapu.lista(), R3)
        n.aja(20)
        self.assertEqual(n.lue("AreaIndex"), 2)
        self.assertEqual(n.lue("PowerBombs"), 1)
        self.assertEqual(n.lue("SuperMissiles"), 5)
        self.assertEqual(n.lue("MaxSuperMissiles"), 5)
        hud = n.peli.lue_tavut(n.peli.osoite("HUDTilemap") + 2 * (32 + 14), 4)
        self.assertNotEqual(hud, b"\x0f\x2c\x0f\x2c", "Super Missile -kuvake puuttuu HUDista")

        # 4-osuman X-factor vie vaiheeseen 3 (ei vielä voitto)
        n = kohdasta(R3)
        vah, _, pal = aja_xfactor(n, 126)
        self.assertEqual(vah, 1200)
        self.assertEqual(n.lue("RI_Vaihe"), 3)
        self.assertIn("3 SUPERS", pal)
        self.assertEqual(n.lue("TGP_Auki"), 0)

        # Odota ampumatta supereita -> TOO SLOW
        n.kunnes(lambda: n.lue("RI_Vaihe") == 6, enintaan=210)
        self.assertIn("TOO SLOW", tgapu.palaute(n.peli))
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_taso_4_pb_raja_ja_edistyminen(self):
        """Tasolla 4 on 6 PB:tä; 1. X-factorin jälkeen näkyy ORBS 4/12, ja tavallinen Wave ei kasvata SBA-vahinkoa."""
        n = kohdasta(R4)
        self.assertEqual(n.lue("PowerBombs"), 6)
        self.assertEqual(n.lue("SuperMissiles"), 0)
        n.kunnes(lambda: n.lue("RI_Aika") >= 126, enintaan=150)
        for _ in range(130):
            n.aja(1, "x")
            if n.lue("PowerBombs") < 6:
                break
        for dt in range(55):
            n.aja(1, "oikea") if dt < 16 else n.aja(1)
            if n.lue("RI_SbaVahinko") >= 1200:
                break
        self.assertEqual(n.lue("RI_SbaVahinko"), 1200)
        self.assertEqual(tgapu.palaute(n.peli), "ORBS  4 12")
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_pomo_ei_jata_jalkia_norfairiin(self):
        """Voiton jälkeen Norfairin Ridley-voittolippu pysyy nollana eikä este jää kiinni."""
        n = kohdasta(R2)
        aja_xfactor(n, 126)
        self.assertEqual(n.lue("RI_Vaihe"), 5)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertEqual(n.lue(n.peli.osoite("SRAMMirror_Boss") + 2) & 1, 0)

    def test_sekoituksen_vapaa_taso_ei_nollaa_lapaisya(self):
        """Sekoituksessa ridley_1:n onnistuminen jättää Ridleyn piiloon ja oven auki eikä aloita uutta yritystä."""
        from test_tg_sekoitus import aloita, sivu
        peli = aloita(sivu(koodi=1), ("ridley_1", "walljump_2"))
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "ridley_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    break
            if peli.lue("TG_Maalissa"):
                break
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        peli.aja(2)
        self.assertEqual(peli.lue("RI_Vaihe"), 5)
        peli.aja(150)
        self.assertEqual(peli.lue("RI_Vaihe"), 5)
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        self.assertEqual(peli.lue("TG_LoppuKello"), 1)


if __name__ == "__main__":
    unittest.main()
