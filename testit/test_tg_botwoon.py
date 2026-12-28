"""Botwoon X-factor & D-factor: 4-osuman ikkuna, ajoitusmerkki, D-factorin vahingottomuus, tason 4 ammusraja ja jälkien puuttuminen."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
from mallit import botwoon as bo

B1, B2, B3, B4 = (tg.huoneen_numero(f"botwoon_{t}") for t in (1, 2, 3, 4))


@functools.cache
def viivalla(huone):
    """Samus on ylittänyt lähtöviivan, asettunut reiän 0 alle (x~73) ja valinnut Power Bombin."""
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("BO_Vaihe") == 2, "oikea", enintaan=120)
    n.kunnes(lambda: n.x >= 56, "oikea", enintaan=60)
    n.aja(15)
    bo.valitse_ase(n, 3)
    return n, n.tallenna()


def kohdasta(huone):
    n, tila = viivalla(huone)
    n.lataa(tila)
    return n


def aja_xfactor(n, lataus_alku, h_ennen=14, vaista=True):
    """Lataa ja laukaisee X-factorin ruudulta lataus_alku. Palauttaa (vahinko, osuma_samus, palaute)."""
    n.kunnes(lambda: n.lue("BO_Aika") >= lataus_alku, enintaan=220)
    for i in range(130):
        if h_ennen and i >= 120 - h_ennen:
            n.aja(1, "x", "a")
        else:
            n.aja(1, "x")
        if n.lue("BO_Laukaisu") != 0:
            break
    for dt in range(140):
        if vaista and dt < 22:
            n.aja(1, "vasen")
        else:
            n.aja(1)
        if n.lue("BO_Vaihe") != 2:
            break
    return n.lue("BO_SbaVahinko"), n.lue("BO_OsumaSamus"), tgapu.palaute(n.peli)


class IkkunaJaPalaute(unittest.TestCase):
    def test_merkki_ja_neljan_osuman_ikkuna(self):
        """Taso 1: CHARGE NOW! tulee ruudulla 134, 4-osuman ikkuna 140..146 antaa GOOD ja putken, aikainen/myöhäinen EARLY/LATE."""
        n = kohdasta(B1)
        n.kunnes(lambda: n.lue("BO_Aika") >= 136, enintaan=150)
        self.assertEqual(tgapu.palaute(n.peli), "CHARGE NOW")

        # Ikkunan alku (140), keski (144) ja loppu (146): 1200 vahinkoa, 0 vahinkoa Samukseen, GOOD
        for alku in (140, 144, 146):
            with self.subTest(lataus_alku=alku):
                n = kohdasta(B1)
                vah, osuma, pal = aja_xfactor(n, alku)
                self.assertEqual(vah, 1200)
                self.assertEqual(osuma, 0)
                self.assertEqual(pal, "GOOD")
                self.assertGreaterEqual(n.lue("TG_Putki"), 1)

    def test_aikainen_myohainen_osittainen_ja_ei_sbaa(self):
        """Aikainen antaa EARLY, myöhäinen LATE, osittainen HITS N - JUMP AT HOLE, ja laukaisematon POWER BOMB -neuvon."""
        # Liian aikainen (0 osumaa)
        n = kohdasta(B1)
        vah, _, pal = aja_xfactor(n, 95, h_ennen=0, vaista=False)
        self.assertEqual(vah, 0)
        self.assertEqual(pal, "EARLY")

        # Liian myöhäinen (alle 4 osumaa, laukaisu ikkunan jälkeen -> LATE)
        n = kohdasta(B1)
        vah, _, pal = aja_xfactor(n, 175, h_ennen=0, vaista=False)
        self.assertLess(vah, 1200)
        self.assertEqual(pal, "LATE")

        # Ajoitus ikkunassa mutta maassa ilman hyppyä -> alle 4 osumaa, JUMP AT HOLE
        n = kohdasta(B1)
        vah, _, pal = aja_xfactor(n, 144, h_ennen=0, vaista=False)
        self.assertIn(vah, (0, 300, 600, 900))
        self.assertIn("JUMP AT HOLE", pal)

        # Ei X-factoria ollenkaan -> neuvoo pitämään ampumanappia Power Bomb valittuna
        n = kohdasta(B1)
        n.kunnes(lambda: n.lue("BO_Vaihe") == 5, enintaan=360)
        self.assertIn("POWER BOMB", tgapu.palaute(n.peli))


class DFactorJaTasot(unittest.TestCase):
    def test_dfactor_taso_3_vaatii_vahingottomuuden(self):
        """Taso 3 (D-factor): 4 osumaa ottamalla vahinkoa hylätään (TOOK DAMAGE), 0 vahingolla aukeaa este."""
        # Asetu suoraan reiän kohdalle x=64 ilman väistöä -> Samus ottaa 30 vahinkoa Botwoonista
        n = Nauhoitin(tgapu.lista(), B3)
        n.kunnes(lambda: n.lue("BO_Vaihe") == 2, "oikea", enintaan=120)
        n.peli.kirjoita("SamusXPosition", 64)
        n.peli.kirjoita("SamusPreviousXPosition", 64)
        bo.valitse_ase(n, 3)
        n.kunnes(lambda: n.lue("BO_Aika") >= 145, enintaan=200)
        for i in range(130):
            n.aja(1, "x", "a") if i >= 102 else n.aja(1, "x")
            if n.lue("BO_Laukaisu") != 0:
                break
        for _ in range(85):
            n.aja(1)
            if n.lue("BO_Vaihe") != 2:
                break
        self.assertEqual(n.lue("BO_SbaVahinko"), 1200)
        self.assertEqual(n.lue("BO_OsumaSamus"), 1)
        self.assertIn("TOOK DAMAGE", tgapu.palaute(n.peli))
        self.assertEqual(n.lue("TGP_Auki"), 0)

        # Väistöllä (0 vahinkoa) -> läpi ja este auki!
        n = kohdasta(B3)
        vah, osuma, _ = aja_xfactor(n, 144, h_ennen=14, vaista=True)
        self.assertEqual(vah, 1200)
        self.assertEqual(osuma, 0)
        self.assertEqual(n.lue("BO_Vaihe"), 4)
        self.assertEqual(n.lue("TGP_Auki"), 1)
        self.assertNotEqual(n.lue("TG_Maalissa"), 0)

    def test_taso_4_hud_ja_ammusraja(self):
        """Tasolla 4 on 1 PB ja 7 Superia HUD-kuvakkeineen; superien loppuessa tulee OUT OF SUPERS eikä este aukea."""
        n = Nauhoitin(tgapu.lista(), B4)
        n.aja(20)
        self.assertEqual(n.lue("PowerBombs"), 1)
        self.assertEqual(n.lue("SuperMissiles"), 7)
        self.assertEqual(n.lue("MaxSuperMissiles"), 7)
        # Super Missile -kuvake HUDissa (rivi 0-1, sarake 14-15 -> HUDTilemap)
        hud = n.peli.lue_tavut(n.peli.osoite("HUDTilemap") + 2 * (32 + 14), 4)
        self.assertNotEqual(hud, b"\x0f\x2c\x0f\x2c", "Super Missile -kuvake puuttuu HUDista")

        # 4-osuman X-factor vie viimeistelyvaiheeseen 3 (ei vielä voitto)
        n = kohdasta(B4)
        vah, _, pal = aja_xfactor(n, 144)
        self.assertEqual(vah, 1200)
        self.assertEqual(n.lue("BO_Vaihe"), 3)
        self.assertIn("FINISH WITH SUPERS", pal)
        self.assertEqual(n.lue("TGP_Auki"), 0)

        # Ammu kaikki 7 Superia ohi vasempaan seinään -> OUT OF SUPERS
        bo.valitse_ase(n, 2)
        n.kunnes(lambda: n.x <= 48, "vasen", enintaan=120)
        for _ in range(7):
            n.kunnes(lambda: n.lue("SamusProjectile_CooldownTimer") == 0, "vasen", enintaan=40)
            n.aja(2, "vasen", "x")
        self.assertEqual(n.lue("SuperMissiles"), 0)
        n.kunnes(lambda: n.lue("BO_Vaihe") == 5, enintaan=120)
        self.assertEqual(tgapu.palaute(n.peli), "OUT OF SUPERS")
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_pomo_ei_jata_jalkia_maridiaan(self):
        """Voiton jälkeen Maridian Botwoon-voittolippu pysyy nollana eikä huone riko peruspeliä."""
        n = kohdasta(B2)
        aja_xfactor(n, 144)
        self.assertEqual(n.lue("BO_Vaihe"), 4)
        self.assertEqual(n.lue("SRAMMirror_Boss_Maridia") & 2, 0)
        self.assertEqual(n.lue("Scrolls") & 0xFFFF, 0x0101)

    def test_sekoituksen_vapaa_taso_ei_nollaa_lapaisya(self):
        """Sekoituksessa botwoon_1:n onnistuminen jättää Botwoonin piiloon ja oven auki eikä käynnistä uutta yritystä."""
        from test_tg_sekoitus import aloita, sivu
        peli = aloita(sivu(koodi=1), ("botwoon_1", "walljump_2"))
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "botwoon_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    break
            if peli.lue("TG_Maalissa"):
                break
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        self.assertEqual(peli.lue("BO_Vaihe"), 4)
        peli.aja(150)  # yli BO_UusintaAika (75): uusi yritys ei saa käynnistyä
        self.assertEqual(peli.lue("BO_Vaihe"), 4)
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        self.assertEqual(peli.lue("TG_LoppuKello"), 1)


if __name__ == "__main__":
    unittest.main()
