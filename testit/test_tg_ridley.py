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

    def test_voitto_vapauttaa_kiinni_pidetyn_samuksen(self):
        """Jos 12. SBA-osuma osuu Ridleyn pidellessä Samusta, RI_Piilota vapauttaa Samuksen (ei softlockia)."""
        n = kohdasta(R4)
        # Odota Ridleyn ilmestymistä ja nappaa Samus
        n.kunnes(lambda: n.lue("Ridley_holdingSamus") != 0, enintaan=900)
        self.assertNotEqual(n.lue("Ridley_holdingSamus"), 0)
        # Simuloi viimeinen 300 dmg SBA-osuma Ridleyn pidellessä Samusta
        n.peli.kirjoita("RI_SbaVahinko", 3300)
        n.peli.kirjoita("SamusProjectile_Types", 0x9011)
        n.peli.kirjoita("SamusProjectile_PreInstructions", n.peli.osoite("ProjectilePreInstruction_WaveSBA") & 0xFFFF)
        n.peli.kirjoita("Enemy_health", n.lue("RI_EdKunto") - 300)
        n.kunnes(lambda: n.lue("RI_Vaihe") == 5, enintaan=10)
        self.assertEqual((n.lue("Ridley_holdingSamus"), n.lue("TGP_Auki")), (0, 1))
        # Samuksen on päästävä liikkumaan oikealle (ei jumiin ilmaan)
        x0 = n.x
        n.aja(45, "oikea")
        self.assertGreater(n.x, x0 + 30)

    def test_nakymaton_ridley_ei_sylje_tulipalloja_voiton_jalkeen(self):
        """RI_Piilota pysäyttää Ridleyn AI:n ($0700), joten tulipalloja ei synny enää voiton jälkeen."""
        n = kohdasta(R4)
        alku = n.peli.osoite("EnemyProjectile_ID")
        ammukset = lambda: [n.peli.lue(alku + 2 * i) for i in range(18)]
        n.kunnes(lambda: any(ammukset()), enintaan=900)
        n.peli.kirjoita("RI_SbaVahinko", 3300)
        n.peli.kirjoita("SamusProjectile_Types", 0x9011)
        n.peli.kirjoita("SamusProjectile_PreInstructions", n.peli.osoite("ProjectilePreInstruction_WaveSBA") & 0xFFFF)
        n.peli.kirjoita("Enemy_health", n.lue("RI_EdKunto") - 300)
        n.kunnes(lambda: n.lue("RI_Vaihe") == 5, enintaan=10)
        for _ in range(80):
            n.aja(1)
            self.assertFalse(any(ammukset()), "näkymätön Ridley sylki tulipallon voiton jälkeen")

    def test_taso_4_kunto_ei_putoa_kuolinsekvenssiin(self):
        """Tason 4 Charge Wave -ampuminen ei voi käynnistää pelin kuolinsekvenssiä eikä asettaa SRAMMirror_Boss+2-lippua."""
        n = kohdasta(R4)
        n.kunnes(lambda: n.lue("RI_Aika") >= 270, enintaan=320)
        n.peli.kirjoita("Enemy_health", 3500)
        n.peli.kirjoita("RI_EdKunto", 3500)
        n.aja(3)
        self.assertGreaterEqual(n.lue("Enemy_health"), 10000)
        self.assertEqual(n.lue(n.peli.osoite("SRAMMirror_Boss") + 2) & 1, 0)

    def test_xray_pysayttaa_ridleyn_vaiheajan(self):
        """TimeIsFrozenFlag (X-Ray) pysäyttää RI_Aika-laskurin."""
        n = kohdasta(R1)
        aika = n.lue("RI_Aika")
        n.peli.kirjoita("TimeIsFrozenFlag", 1)
        n.aja(30)
        self.assertEqual(n.lue("RI_Aika"), aika)

    def test_morph_pb_ja_muu_vahinko_eivat_kelpaa_xfactoriksi(self):
        """Morph Ball PB ei lukitse RI_Laukaisua eikä ilman SBA-ammusta tehty >=300 vahinko kasvata RI_SbaVahinkoa."""
        n = kohdasta(R3)
        n.aja(3, "alas")
        n.aja(6)
        n.aja(3, "alas")
        n.aja(8)
        n.aja(2, "x")
        n.aja(4)
        self.assertEqual((n.lue("PowerBombs"), n.lue("RI_Laukaisu")), (0, 0))
        n.peli.kirjoita("Enemy_health", 16800)
        n.aja(2)
        self.assertEqual((n.lue("RI_SbaVahinko"), n.lue("RI_Vaihe")), (0, 2))

        # Tasolla 4 ilman SBA-ammusta tehty 900 dmg ei kasvata RI_SbaVahinkoa
        n4 = kohdasta(R4)
        n4.peli.kirjoita("Enemy_health", n4.lue("RI_EdKunto") - 900)
        n4.aja(2)
        self.assertEqual(n4.lue("RI_SbaVahinko"), 0)

    def test_taso_2_ajoituspalkki_rajataan_ikkunaan(self):
        """Tasolla 2 TG_Ajoitus rajaa arvon ikkunan sisään (0..12) vaikka 4 osumaa tulisi myöhäisestä laukaisusta."""
        n = kohdasta(R2)
        n.kunnes(lambda: n.lue("RI_Aika") >= 135, enintaan=180)
        pb0 = n.lue("PowerBombs")
        for _ in range(130):
            n.aja(1, "x")
            if n.lue("PowerBombs") < pb0:
                break
        for dt in range(60):
            n.aja(1, "a") if 20 <= dt < 40 else n.aja(1)
            if n.lue("RI_Vaihe") == 5:
                break
        self.assertEqual((n.lue("RI_Vaihe"), tgapu.palaute(n.peli)), (5, "GOOD"))
        self.assertTrue(0 <= n.lue("TG_PalkkiArvo") < 13)

    def test_taso_4_out_of_power_bombs_laukeaa_vaikka_ampuu_sateita(self):
        """Tasolla 4 tavalliset Wave-laukaukset eivät estä OUT OF POWER BOMBS -laskuria kun PB=0."""
        n = kohdasta(R4)
        n.peli.kirjoita("PowerBombs", 0)
        for i in range(90):
            n.aja(1, "x") if i % 15 == 0 else n.aja(1)
            if n.lue("RI_Vaihe") == 6:
                break
        self.assertEqual((n.lue("RI_Vaihe"), tgapu.palaute(n.peli)), (6, "OUT OF POWER BOMBS"))


if __name__ == "__main__":
    unittest.main()
