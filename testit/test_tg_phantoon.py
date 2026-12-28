"""Phantoon Doppler: lähdön ikkuna, ampuminen paikaltaan, uudet yritykset, silmän avauslaukaus ja se, ettei pomo jätä jälkiä."""
import random
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin  # noqa: F401  (lisää mallit-kansion polkuun)
from mallit import phantoon as malli
from test_tg_kraidquick import Pelaaja

P1 = tg.TEKNIIKAT.index("phantoon") * tg.TASOJA
TASOT = 2, 3, 4
KUNTO = 2500


def harjoitus(taso):
    peli = tgapu.harjoitus(P1 + taso - 1)
    return Pelaaja(peli), peli


def lennossa(taso):
    """Samus odottaa vasemmassa reunassa ohjukset valittuina, ja lento on alkanut."""
    n, peli = harjoitus(taso)
    malli.aloita(n)
    if taso == 4:
        malli.silmaan(n)
        malli.vasemmalle(n)
    n.kunnes(lambda: malli.vaihe(n) == 2, enintaan=300)
    return n, peli


def paikalla(n, ruutuja=400, vali=6):
    """Ampuu paikaltaan niin tiheään kuin voi, kunnes lento loppuu."""
    for ruutu in range(ruutuja):
        n.aja(1, *["x"] * (ruutu % vali < vali // 2))
        if malli.vaihe(n) != 2:
            break
    return n.lue("PH_Osumat")


class Ikkuna(unittest.TestCase):
    def test_lahto_ratkaisee(self):
        for taso in TASOT:
            n, peli = lennossa(taso)
            n.kunnes(lambda: n.lue("PH_Aika") >= 175, enintaan=300)
            tila = peli.tallenna()
            for lahto, kelpaa in ((190, False), (203, True), (212, True), (224, True), (235, False)):
                with self.subTest(taso=taso, lahto=lahto):
                    peli.lataa(tila)
                    osumat = malli.lento(n, lahto)
                    self.assertEqual((osumat >= 5, bool(peli.lue("TG_Maalissa"))), (kelpaa, kelpaa), osumat)

    def test_rytmi_saa_vaihdella(self):
        n, peli = lennossa(3)
        n.kunnes(lambda: n.lue("PH_Aika") >= 175, enintaan=300)
        tila = peli.tallenna()
        for vali in (8, 10, 11, 12):
            with self.subTest(vali):
                peli.lataa(tila)
                self.assertGreaterEqual(malli.lento(n, 210, vali), 4 if vali == 8 else 5)

    def test_paikaltaan_tulee_enintaan_nelja(self):
        for taso in TASOT:
            n, peli = lennossa(taso)
            tila = peli.tallenna()
            for odotus in range(0, 260, 20):
                with self.subTest(taso=taso, odotus=odotus):
                    peli.lataa(tila)
                    n.aja(odotus)
                    self.assertLessEqual(paikalla(n), 4)
                    self.assertEqual(peli.lue("TG_Maalissa"), 0)

    def test_sateet_eivat_kelpaa(self):
        n, peli = lennossa(2)
        peli.kirjoita("SelectedHUDItem", 0)
        malli.lento(n, 205)
        self.assertEqual((peli.lue("PH_Osumat"), peli.lue("TG_Maalissa")), (0, 0))


class Yritykset(unittest.TestCase):
    def test_merkki_vain_tasoilla_1_ja_2(self):
        for taso in (1, 2, 3, 4):
            with self.subTest(taso):
                n, peli = lennossa(taso)
                n.kunnes(lambda: n.lue("PH_Aika") >= 195, enintaan=300)
                self.assertEqual(tgapu.palaute(peli) == "WALK AND FIRE", taso < 3)

    def test_uusi_lento_tulee_samassa_huoneessa_ja_nollaa_kellon(self):
        for taso in (1, 2, 3, 4):
            with self.subTest(taso):
                n, peli = lennossa(taso)
                osumat = paikalla(n)
                self.assertEqual(tgapu.palaute(peli), f"HITS {osumat}")
                peli.kirjoita("Missiles", 1)
                peli.kirjoita("Energy", 50)
                n.kunnes(lambda: malli.vaihe(n) == 1, enintaan=200)
                self.assertEqual(peli.lue("TG_Siirto"), 0)
                self.assertLess(peli.lue("TG_Aika"), 3)
                self.assertEqual([peli.lue(x) for x in ("Missiles", "Energy", "Enemy_health", "PH_Osumat")], [20, 299, KUNTO, 0])

    def test_viivan_yli_voi_palata_kesken_lennon(self):
        n, peli = lennossa(2)
        ennen = n.lue("PH_Aika")
        n.kunnes(lambda: n.x > 56, "oikea")
        n.kunnes(lambda: n.x <= 42, "vasen")
        self.assertEqual(malli.vaihe(n), 2)
        self.assertGreater(n.lue("PH_Aika"), ennen)

    def test_phantoon_odottaa_lahtoviivaa(self):
        n, peli = harjoitus(2)
        n.aja(900)
        self.assertEqual((malli.vaihe(n), peli.lue("TG_Kesken")), (0, 0))
        self.assertTrue(malli.toiminto(n, "FightIntro_SpawnCircleOfFlames"))
        self.assertEqual(peli.lue("Energy"), 299)

    def test_vapaalla_tasolla_putki_kasvaa_ja_nollautuu(self):
        n, peli = lennossa(1)
        for monesko in (1, 2):
            self.assertGreaterEqual(malli.lento(n), 5)
            self.assertEqual(peli.lue("TG_Putki"), monesko)
            malli.vasemmalle(n)
        n.kunnes(lambda: malli.vaihe(n) == 2, enintaan=300)
        self.assertLess(paikalla(n), 5)
        self.assertEqual(peli.lue("TG_Putki"), 0)


class Silma(unittest.TestCase):
    def test_silma_aukeaa_aina_samassa_paikassa(self):
        for odotus in range(12):
            with self.subTest(odotus):
                n, peli = harjoitus(4)
                n.aja(odotus)
                peli.kirjoita("NMI_FrameCounter", odotus * 7)
                malli.aloita(n)
                n.kunnes(lambda: malli.toiminto(n, "Figure8_VulnerableWindow"), enintaan=400)
                self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")), (84, 128))
                self.assertIn(peli.lue("Phantoon_functionTimer"), (59, 60))

    def test_ohi_mennyt_ja_liian_moni_osuma(self):
        for maara, teksti in ((0, "HIT THE EYE WHEN IT OPENS"), (3, "TOO MANY HITS AT THE EYE")):
            with self.subTest(teksti):
                n, peli = harjoitus(4)
                malli.aloita(n)
                n.kunnes(lambda: malli.toiminto(n, "Figure8_VulnerableWindow"), enintaan=400)
                if maara:
                    peli.kirjoita("Phantoon_roundDamage", 200)
                    n.kunnes(lambda: n.x >= 58, "oikea")
                    n.aja(6, "r")
                    n.aja(2, "r", "x")
                n.kunnes(lambda: malli.vaihe(n) == 3, enintaan=200)
                self.assertEqual(tgapu.palaute(peli), teksti)
                n.kunnes(lambda: malli.vaihe(n) == 1, enintaan=300)
                malli.vasemmalle(n)
                malli.silmaan(n)
                self.assertEqual(malli.vaihe(n), 2)


class Jaljet(unittest.TestCase):
    """Phantoon ei kuole, joten voittolippu ei tule, eikä mikään jää muihin huoneisiin tai peliin."""

    def test_onnistunut_yritys_avaa_oven_ja_phantoon_jaa_piiloon(self):
        n, peli = lennossa(2)
        malli.lento(n)
        self.assertEqual((peli.lue("TG_Maalissa"), peli.lue("TGP_Auki")), (2, 1))
        peli.aja(400)
        self.assertEqual(malli.vaihe(n), 4)
        self.assertTrue(malli.toiminto(n, "HidingBeforeFigure8_Hiding"))
        self.assertGreater(peli.lue("Enemy_health"), 0)
        self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))
        for ruutu in range(300):
            peli.aja(1, "oikea", *["x"] * (ruutu % 20 < 3))
            if peli.lue("TG_Siirto") or peli.lue("GameState") != 8:
                break
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Huone"), P1 + 2)

    def test_ovi_on_kiinni_ennen_onnistumista(self):
        for taso in TASOT:
            with self.subTest(taso):
                n, peli = lennossa(taso)
                for ruutu in range(300):
                    n.aja(1, "oikea", *["x"] * (ruutu % 20 < 3))
                self.assertLess(n.x, 208)
                self.assertEqual(peli.lue("TG_Huone"), P1 + taso - 1)

    def test_maaliovelta_tultaessa_phantoon_on_piilossa_ja_viiva_aloittaa_alusta(self):
        n, peli = harjoitus(3)
        tgapu.vaihda_huone(peli, P1 + 1 | tg.MAALIOVELLE)
        peli.aja(300)
        self.assertEqual((malli.vaihe(n), peli.lue("Energy")), (0, 299))
        self.assertGreater(n.x, 200)
        n.kunnes(lambda: n.x <= 41, "vasen")
        n.kunnes(lambda: peli.lue("TG_Siirto"), "oikea")
        tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_Paluulla")), (P1 + 1, 0))

    def test_listaan_palaaminen_kesken_lennon(self):
        """Phantoonin taustakerros, läpikuultavuus ja lippu eivät jää listalle eivätkä seuraavaan huoneeseen."""
        def seuraava(alku):
            peli = alku()
            tila = peli.lue_tavut("SRAMMirror_Boss", 8)
            peli.kirjoita("TG_Kohta", 0)
            tgapu.huoneeseen(peli, 0)
            peli.aja(60)
            return tila, peli.lue("LayerBlending_Config"), peli.lue("BossID"), peli.kuva().tobytes()

        def kesken():
            n, peli = lennossa(2)
            n.aja(60)
            peli.kirjoita("TG_Kohde", 0xFFFF)
            peli.kirjoita("TG_Siirto", 1)
            tgapu.odota_lista(peli)
            return peli
        jalkeen, puhdas = seuraava(kesken), seuraava(tgapu.lista)
        self.assertEqual(jalkeen[:3], puhdas[:3])
        self.assertTrue(jalkeen[3] == puhdas[3], "seuraava huone näyttää toiselta")

    def test_phantoon_ei_vahingoita_lapaisyn_jalkeen(self):
        """CLEAR!-hetken jälkeen Phantoon häipyy aineettomana eikä vahingoita tai tapa Samusta."""
        n, peli = harjoitus(4)
        malli.aloita(n)
        malli.silmaan(n)
        malli.vasemmalle(n)
        malli.lento(n)
        self.assertNotEqual(peli.lue("TG_Maalissa"), 0)
        peli.kirjoita("Energy", 40)
        for _ in range(60):
            n.aja(1, "oikea")
            self.assertEqual(peli.lue("TG_Siirto"), 0)
        self.assertEqual(peli.lue("Energy"), 40)

    def test_omat_varusteet_eivat_tapa_eika_sateita_lasketa_ohjuksiksi(self):
        """Omien varusteiden vahvat säteet eivät tapa Phantoonia, eivät avaa ovea eivätkä aseta voittolippua."""
        for sateet in (0x100B, 0x1008):
            with self.subTest(sateet=hex(sateet)):
                peli = tgapu.lista()
                peli.kirjoita("TG_OmatVarusteet", 1)
                peli.kirjoita("TG_OmatEsineet", 0x8004)
                peli.kirjoita("TG_OmatSateet", sateet)
                tgapu.huoneeseen(peli, P1 + 1)
                n = Pelaaja(peli)
                n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=60)
                malli.vasemmalle(n)
                peli.kirjoita("SelectedHUDItem", 5)
                n.kunnes(lambda: malli.vaihe(n) == 2, enintaan=300)
                n.kunnes(lambda: n.lue("PH_Aika") >= 150, enintaan=300)
                for _ in range(95):
                    n.aja(1, "x")
                    if peli.lue("Enemy_XPosition") < 160 and peli.lue("PH_Aika") > 200:
                        break
                n.aja(2)
                for _ in range(10):
                    n.aja(5, "b")
                    n.aja(5)
                n.aja(60)
                self.assertEqual(peli.lue("Enemy_health"), KUNTO)
                self.assertEqual(peli.lue("PH_Osumat"), 0)
                self.assertEqual(peli.lue("TG_Maalissa"), 0)
                self.assertEqual(peli.lue("TGP_Auki"), 0)
                self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))

    def test_xray_lennon_alussa_ei_katkaise_yritysta(self):
        """X-Rayn käyttö lennon aloitusruudulla ei päätä yritystä HITS 0 -virheeseen."""
        peli = tgapu.lista()
        peli.kirjoita("TG_OmatVarusteet", 1)
        peli.kirjoita("TG_OmatEsineet", 0x8004)
        peli.kirjoita("TG_OmatSateet", 0)
        tgapu.huoneeseen(peli, P1 + 1)
        n = Pelaaja(peli)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=60)
        malli.vasemmalle(n)
        peli.kirjoita("SelectedHUDItem", 5)
        n.kunnes(lambda: malli.vaihe(n) == 2, enintaan=300)
        n.aja(6, "b")
        self.assertEqual(malli.vaihe(n), 2)
        self.assertEqual(tgapu.palaute(peli), "")
        n.aja(20)
        self.assertEqual(malli.vaihe(n), 2)
        self.assertTrue(malli.toiminto(n, "Swooping_Opaque"))


class Satunnaiset(unittest.TestCase):
    def test_satunnaiset_napit_eivat_vie_maaliin(self):
        """Napit vaihtuvat 5-40 ruudun välein. Neljä erilaista pelaajaa tasoa kohti, kullakin noin kymmenen lentoa."""
        for taso in TASOT:
            for siemen in range(4):
                with self.subTest(taso=taso, siemen=siemen):
                    arpa = random.Random(100 * taso + siemen)
                    n, peli = lennossa(taso)
                    napit, jaljella = (), 0
                    for ruutu in range(5000):
                        if not jaljella:
                            napit = [b for b, osuus in (("a", .3), ("r", .2), ("b", .2)) if arpa.random() < osuus]
                            napit += [arpa.choice(("vasen", "oikea", "ylos", "alas"))] * (arpa.random() < .7)
                            jaljella = arpa.randint(5, 40)
                        jaljella -= 1
                        peli.aja(1, *napit, *["x"] * (arpa.random() < .5))
                        if peli.lue("TG_Maalissa"):
                            break
                    self.assertEqual(peli.lue("TG_Maalissa"), 0, f"ruutu {ruutu}")


if __name__ == "__main__":
    unittest.main()
