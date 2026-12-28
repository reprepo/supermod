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

    def test_dfactor_vaisto_vasemmalle_ei_nollaa_voittoa_eika_sekoitusta(self):
        """D-factor-väistö vasemmalle (x < 48) + kävely oikealle maaliovelle ei resetoi huonetta eikä sekoituksen kelloa."""
        n = kohdasta(B3)
        n.kunnes(lambda: n.lue("BO_Aika") >= 144, enintaan=220)
        for i in range(130):
            n.aja(1, "x", "a") if i >= 106 else n.aja(1, "x")
            if n.lue("BO_Laukaisu") != 0:
                break
        n.kunnes(lambda: n.lue("BO_Vaihe") == 4, "vasen", enintaan=80)
        self.assertLess(n.x, 48, "väistön piti viedä lähtöviivan vasemmalle puolelle")
        self.assertTrue(n.lue("TG_Maalissa"))
        # Kävele oikealle yli lähtöviivan (x=48) kohti maaliovea -> ei resettiä
        n.kunnes(lambda: n.x >= 200, "oikea", enintaan=200)
        self.assertEqual((n.lue("BO_Vaihe"), n.lue("TGP_Auki"), n.lue("TG_Siirto")), (4, 1, 0))
        self.assertTrue(n.lue("TG_Maalissa"))
        # Jos pelaaja nyt palaa tarkoituksella lähtöviivan taakse ja ylittää sen uudestaan -> uusi yritys alkaa
        n.kunnes(lambda: n.x < 44, "vasen", enintaan=200)
        n.kunnes(lambda: n.lue("TG_Siirto") != 0, "oikea", enintaan=80)
        self.assertNotEqual(n.lue("TG_Siirto"), 0)

        # Sekoituksen 10. huone (botwoon_1): läpäisyn jälkeen käynti vasemmalla ja paluu oikealle ei nollaa voittoa/kelloa
        from test_tg_sekoitus import aloita, sivu
        peli = aloita(sivu(koodi=1), ("botwoon_1", "walljump_2"))
        peli.kirjoita("SK_Vuoro", 9)
        peli.kirjoita("TG_LoppuKello", 1)
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "botwoon_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n_ for n_, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    break
            if peli.lue("TG_Maalissa"):
                break
        aika = peli.lue("TG_Aika")
        self.assertEqual((peli.lue("TG_Maalissa"), peli.lue("TG_LoppuKello")), (2, 2))
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") < 44, 120, "vasen")
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") >= 70, 120, "oikea")
        peli.aja(10)
        self.assertEqual((peli.lue("TG_Siirto"), peli.lue("TG_Maalissa"), peli.lue("TG_LoppuKello"), peli.lue("TG_Aika")),
                         (0, 2, 2, aika))

    def test_voitto_poistaa_ilmassa_olevat_sylkyt(self):
        """BO_Piilota poistaa vartalon lisäksi ilmassa olevat Botwoonin sylkyt."""
        n = kohdasta(B4)
        aja_xfactor(n, 144)
        self.assertEqual(n.lue("BO_Vaihe"), 3)
        spit = n.peli.osoite("EnemyProjectile_BotwoonsSpit") & 0xFFFF
        alku = n.peli.osoite("EnemyProjectile_ID")
        ammukset = lambda: [n.peli.lue(alku + 2 * i) for i in range(18)]
        n.kunnes(lambda: spit in ammukset(), enintaan=1500)
        self.assertIn(spit, ammukset())
        n.peli.kirjoita("Enemy_health", 0)
        n.kunnes(lambda: n.lue("BO_Vaihe") == 4, enintaan=15)
        self.assertFalse(any(ammukset()), "ilmassa olevien sylkyjen pitää kadota voitossa")

    def test_xray_pysayttaa_botwoonin_vaiheajan(self):
        """TimeIsFrozenFlag (X-Ray) pysäyttää BO_Aika-laskurin."""
        n = kohdasta(B2)
        aika = n.lue("BO_Aika")
        n.peli.kirjoita("TimeIsFrozenFlag", 1)
        n.aja(30)
        self.assertEqual(n.lue("BO_Aika"), aika)

    def test_morph_pb_ja_muu_vahinko_eivat_sotke_sba_laskentaa(self):
        """Morph Ball PB ei lukitse BO_Laukaisua eikä ennen SBA:ta tehty vahinko lasketa SBA-osumiksi."""
        n = kohdasta(B2)
        n.aja(3, "alas")
        n.aja(6)
        n.aja(3, "alas")
        n.aja(8)
        n.aja(2, "x")
        n.aja(4)
        self.assertEqual((n.lue("PowerBombs"), n.lue("BO_Laukaisu")), (9, 0))
        n.peli.kirjoita("Enemy_health", 2700)
        n.aja(2)
        self.assertEqual((n.lue("BO_EdKunto"), n.lue("BO_SbaVahinko")), (2700, 0))
        # Nouse pystyyn, odota räjähdyksen loppu (PowerBombs=9) ja tee aito 4-osuman X-factor -> ajoituspalkki ikkunassa
        n.aja(4, "ylos")
        n.aja(8)
        n.aja(4, "ylos")
        n.kunnes(lambda: n.lue("PowerBombExplosionStatus") == 0, enintaan=220)
        # Varmista että Morph PB ei sotkenut BO_Laukaisu:ta eikä BO_AlkuPB:tä uuteen X-factoriin
        n.peli.kirjoita("Enemy_health", 3000)
        n.peli.kirjoita("BO_EdKunto", 3000)
        n.peli.kirjoita("BO_Aika", 140)
        n.peli.kirjoita("Botwoon_initTimer", 256 - 140)
        vah, _, pal = aja_xfactor(n, 144)
        self.assertEqual((vah, pal, n.lue("BO_Vaihe")), (1200, "GOOD", 4))
        self.assertTrue(0 <= n.lue("TG_PalkkiArvo") < 7)

    def test_kuolinsekvenssisuoja_pysayttaa_myos_body_death_flagin(self):
        """Jos Botwoonin HP putoaa nollaan X-factor- tai uusintavaiheessa hännän ollessa esillä, kuolinsekvenssi katkaistaan."""
        for vaihe in (2, 5):
            with self.subTest(vaihe=vaihe):
                n = kohdasta(B2)
                n.kunnes(lambda: n.lue("Botwoon_tailShowingFlag") != 0, enintaan=400)
                if vaihe == 2:
                    n.peli.kirjoita("BO_Vaihe", 2)
                    n.peli.kirjoita("BO_Aika", 200)
                n.peli.kirjoita("Enemy_health", 0)
                n.peli.kirjoita("Botwoon_deathFlag", 1)
                n.aja(5)
                self.assertEqual(n.lue("BO_Vaihe"), 5)
                self.assertEqual(n.lue("Botwoon_bodyDeathFlag"), 0)
                self.assertEqual(n.lue("Botwoon_function"), n.peli.osoite("Function_Botwoon_Initial") & 0xFFFF)


if __name__ == "__main__":
    unittest.main()
