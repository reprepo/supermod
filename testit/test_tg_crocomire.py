"""Crocomire quick kill: parin ajoitus, muiden ampumistapojen riittämättömyys, uudet yritykset ja se, ettei pomo jätä jälkiä."""
import random
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin  # noqa: F401  (lisää mallit-kansion polkuun)
from mallit import crocomire as malli
from test_tg_kraidquick import Pelaaja

C1 = tg.TEKNIIKAT.index("crocomire") * tg.TASOJA
TASOT = 2, 3, 4
RAJA = {2: 9, 3: 15, 4: 7}
AMMUKSIA = {2: (30, 0), 3: (45, 0), 4: (15, 12)}
ALKU = {1: 300, 2: 480, 3: 300, 4: 260}


def taistelu(taso):
    peli = tgapu.harjoitus(C1 + taso - 1)
    n = Pelaaja(peli)
    malli.aloita(n)
    return n, peli


def siemenet(peli, *arvot):
    """Sama lähtötilanne eri satunnaisluvuilla: ne ratkaisevat, milloin Crocomire sylkee."""
    tila = peli.tallenna()
    for siemen in arvot:
        peli.lataa(tila)
        peli.kirjoita("RandomNumberSeed", siemen * 7919 & 0xFFFF)
        yield siemen


def hakkaa(n, vali, enintaan=4000):
    """Ampuu tasaisesti suusta välittämättä."""
    for ruutu in range(enintaan):
        if malli.vaihe(n) != 2:
            break
        malli.seuraa(n, *["x"] * (ruutu % vali < 3))


def pelkat_superit(n):
    """Yksi super jokaiseen avautumiseen."""
    malli.valitse(n, malli.SUPER)
    for _ in range(30):
        if malli.vaihe(n) != 2:
            break
        malli.sarja(n, laukauksia=1)


class Oikein(unittest.TestCase):
    def lapi(self, taso, siemen, **tapa):
        n, peli = taistelu(taso)
        for _ in siemenet(peli, siemen):
            tyontoja = malli.taistele(n, **tapa)
            peli.aja(3)
            self.assertTrue(peli.lue("TG_Maalissa"), (tgapu.palaute(peli), tyontoja, peli.lue("Enemy_XPosition")))
            self.assertLessEqual(tyontoja, RAJA[taso])

    def test_taso_2_parit(self):
        self.lapi(2, 1)

    def test_taso_2_hitaampi_reaktio(self):
        self.lapi(2, 2, reaktio=16)

    def test_taso_3_parit(self):
        self.lapi(3, 1)

    def test_taso_3_toinen_arvonta(self):
        self.lapi(3, 2)

    def test_taso_4_ohjus_ja_super(self):
        self.lapi(4, 1, super_viive=12)

    def test_taso_4_toinen_arvonta(self):
        self.lapi(4, 2, super_viive=12)


class Vaarin(unittest.TestCase):
    def ei_lapi(self, taso, tapa, *arvot):
        n, peli = taistelu(taso)
        for siemen in siemenet(peli, *arvot):
            with self.subTest(taso=taso, siemen=siemen):
                tapa(n)
                self.assertEqual(peli.lue("TG_Maalissa"), 0, peli.lue("CR_Tyonnot"))
                if malli.vaihe(n) == 6:
                    self.assertIn(tgapu.palaute(peli), ("OUT OF PUSHES", "OUT OF AMMO"))

    def test_taso_2_yksi_kerrallaan(self):
        self.ei_lapi(2, lambda n: malli.taistele(n, laukauksia=1), 1)

    def test_taso_3_yksi_kerrallaan(self):
        self.ei_lapi(3, lambda n: malli.taistele(n, laukauksia=1), 1)

    def test_taso_4_yksi_super_kerrallaan(self):
        self.ei_lapi(4, pelkat_superit, 1)

    def test_taso_4_ohjusparit(self):
        self.ei_lapi(4, malli.taistele, 1)

    def test_hakkaaminen(self):
        for taso in TASOT:
            self.ei_lapi(taso, lambda n: hakkaa(n, 10), 1, 2)
            self.ei_lapi(taso, lambda n: hakkaa(n, 24), 3)


class Yritykset(unittest.TestCase):
    def test_alku_on_aina_sama(self):
        for taso in TASOT:
            with self.subTest(taso):
                n, peli = taistelu(taso)
                self.assertEqual((peli.lue("Missiles"), peli.lue("SuperMissiles")), AMMUKSIA[taso])
                self.assertEqual((peli.lue("Enemy_XPosition"), peli.lue("CR_Tyonnot")), (ALKU[taso], 0))

    def test_ammusten_loppuminen_lataa_huoneen(self):
        n, peli = taistelu(2)
        peli.kirjoita("Missiles", 0)
        n.kunnes(lambda: malli.vaihe(n) == 6, enintaan=200)
        self.assertEqual(tgapu.palaute(peli), "OUT OF AMMO")
        n.kunnes(lambda: peli.lue("TG_Siirto"), enintaan=200)
        tgapu.odota_huone(peli)
        peli.aja(5)
        self.assertEqual([peli.lue(x) for x in ("TG_Huone", "CR_Vaihe", "CR_Tyonnot", "Missiles", "Enemy_XPosition")],
                         [C1 + 1, 1, 0, 30, 480])

    def test_tyontojen_loppuminen(self):
        n, peli = taistelu(3)
        peli.kirjoita("CR_Tyonnot", 14)
        malli.sarja(n)
        n.kunnes(lambda: malli.vaihe(n) == 6, enintaan=200)
        self.assertEqual(tgapu.palaute(peli), "OUT OF PUSHES")
        self.assertEqual(peli.lue("TG_Maalissa"), 0)

    def test_laskuri_nayttaa_jaljella_olevat_tyonnot(self):
        n, peli = taistelu(2)
        for jaljella in (8, 7):
            malli.sarja(n)
            self.assertEqual(tgapu.palaute(peli), f"PUSHES LEFT {jaljella}".replace("LEFT ", "LEFT  "))

    def test_vapaan_tason_putki(self):
        n, peli = taistelu(1)
        for monesko in (1, 2):
            malli.sarja(n)
            self.assertEqual((peli.lue("TG_Putki"), peli.lue("Missiles")), (monesko, 30))
        malli.sarja(n, laukauksia=1)
        self.assertEqual((peli.lue("TG_Putki"), tgapu.palaute(peli)), (0, "STEPS BACK 1"))

    def test_vapaa_taso_alkaa_alusta_vasemmalta(self):
        n, peli = taistelu(1)
        malli.sarja(n)
        peli.kirjoita("Enemy_XPosition", 745)
        n.kunnes(lambda: malli.vaihe(n) == 5, enintaan=100)
        self.assertEqual(peli.lue("TG_Maalissa"), 0)
        n.kunnes(lambda: peli.lue("TG_Siirto"), "vasen", enintaan=400)
        tgapu.odota_huone(peli)
        peli.aja(5)
        self.assertEqual((malli.vaihe(n), peli.lue("Enemy_XPosition"), peli.lue("TG_Putki")), (1, 300, 1))

    def test_ei_sylje_tasoilla_1_ja_2(self):
        for taso in (1, 2):
            n, peli = taistelu(taso)
            for _ in range(2):
                malli.sarja(n)
            for siemen in siemenet(peli, 1, 2, 3):
                with self.subTest(taso=taso, siemen=siemen):
                    for _ in range(600):
                        malli.seuraa(n)
                        self.assertEqual(peli.lue("Crocomire_projectileCounter"), 0)

    def test_eteen_vain_vahan_alkupaikasta(self):
        n, peli = taistelu(3)
        for _ in range(2):
            malli.sarja(n)
        peli.kirjoita("Enemy_XPosition", 300)
        for _ in range(1500):
            peli.kirjoita("Energy", 299)
            malli.seuraa(n)
            self.assertGreaterEqual(peli.lue("Enemy_XPosition"), 248)


class Jaljet(unittest.TestCase):
    """Pelin kuolinnäytös ja voittolippu eivät tule, eikä kamera, taustakerros tai pomon tunnus jää muualle."""

    def perilla(self, taso=2):
        n, peli = taistelu(taso)
        peli.kirjoita("Enemy_XPosition", 745)
        n.kunnes(lambda: malli.vaihe(n) == 5, enintaan=100)
        return n, peli

    def test_perilla_ovi_aukeaa_eika_pomo_ole_voitettu(self):
        n, peli = self.perilla()
        self.assertTrue(peli.lue("TG_Maalissa"))
        self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))
        for ruutu in range(900):
            peli.aja(1, "oikea", *["x"] * (ruutu % 20 < 3))
            if peli.lue("TG_Siirto") or peli.lue("GameState") != 8:
                break
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Huone"), C1 + 2)

    def test_crocomiren_lapi_ei_paase(self):
        n, peli = taistelu(2)
        for ruutu in range(900):
            peli.kirjoita("Energy", 299)
            peli.aja(1, "oikea", *["a"] * (ruutu % 60 < 30))
            self.assertLess(n.x, peli.lue("Enemy_XPosition"))

    def test_maaliovelta_tultaessa_crocomire_on_poissa(self):
        n, peli = taistelu(3)
        tgapu.vaihda_huone(peli, C1 + 1 | tg.MAALIOVELLE)
        peli.aja(60)
        self.assertEqual((malli.vaihe(n), peli.lue("Energy")), (5, 299))
        n.kunnes(lambda: n.x <= 41, "vasen", enintaan=900)
        n.kunnes(lambda: peli.lue("TG_Siirto"), "oikea")
        tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_Paluulla")), (C1 + 1, 0))

    def test_seuraava_huone_ja_lista_ovat_puhtaat(self):
        def seuraava(alku):
            peli = alku()
            tila = peli.lue_tavut("SRAMMirror_Boss", 8)
            tgapu.huoneeseen(peli, 0)
            peli.aja(60)
            return tila, *(peli.lue(x) for x in ("BossID", "CameraDistanceIndex", "LayerBlending_Config")), peli.kuva().tobytes()

        def kesken():
            n, peli = taistelu(3)
            malli.sarja(n)
            peli.kirjoita("TG_Kohde", 0xFFFF)
            peli.kirjoita("TG_Siirto", 1)
            tgapu.odota_lista(peli)
            return peli
        jalkeen, puhdas = seuraava(kesken), seuraava(tgapu.lista)
        self.assertEqual(jalkeen[:-1], puhdas[:-1])
        self.assertTrue(jalkeen[-1] == puhdas[-1], "seuraava huone näyttää toiselta")

    def test_tallennukset_eivat_muutu(self):
        peli = tgapu.lista()
        ennen = peli.sram()
        tgapu.huoneeseen(peli, C1 + 1)
        n = Pelaaja(peli)
        malli.aloita(n)
        malli.sarja(n)
        peli.kirjoita("TG_Kohde", 0xFFFF)
        peli.kirjoita("TG_Siirto", 1)
        tgapu.odota_lista(peli)
        self.assertEqual(peli.sram(), ennen)

    def test_tulipallot_poistuvat_lapaisyn_hetkella(self):
        """Ilmassa olevat tulipallot katoavat CLEAR!:n hetkellä eivätkä tapa Samusta voiton jälkeen."""
        n, peli = taistelu(4)
        alku = peli.osoite("EnemyProjectile_ID")
        ammukset = lambda: [peli.lue(alku + 2 * i) for i in range(18)]
        peli.kirjoita("Crocomire_fightFunctionIndex", 8)
        n.kunnes(lambda: any(ammukset()), enintaan=300)
        self.assertTrue(any(ammukset()), "Crocomiren olisi pitänyt sylkeä tulipalloja")
        peli.kirjoita("Enemy_XPosition", 745)
        n.kunnes(lambda: malli.vaihe(n) == 3, enintaan=20)
        self.assertTrue(peli.lue("TG_Maalissa"))
        self.assertFalse(any(ammukset()), "tulipallojen pitää kadota läpäisyssä")

    def test_xray_pysayttaa_crocomiren_vaiheajan(self):
        """Kun X-Ray pysäyttää ajan, CR_Aika ja uppoaminen eivät etene."""
        n, peli = taistelu(2)
        peli.kirjoita("Enemy_XPosition", 745)
        n.kunnes(lambda: malli.vaihe(n) == 3, enintaan=30)
        peli.kirjoita("TimeIsFrozenFlag", 1)
        aika, y = peli.lue("CR_Aika"), peli.lue("Enemy_YPosition")
        peli.aja(15)
        self.assertEqual((peli.lue("CR_Aika"), peli.lue("Enemy_YPosition")), (aika, y))


class Satunnaiset(unittest.TestCase):
    def aja_taso(self, taso):
        """Pelaaja tähtää ja liikkuu miten sattuu, mutta ampuu paljon."""
        for siemen in range(3):
            with self.subTest(taso=taso, siemen=siemen):
                arpa = random.Random(100 * taso + siemen)
                n, peli = taistelu(taso)
                napit, jaljella = (), 0
                for ruutu in range(5000):
                    if not jaljella:
                        napit = ["r"] * (arpa.random() < .8) + ["a"] * (arpa.random() < .2)
                        napit += [arpa.choice(("vasen", "oikea", "oikea"))] * (arpa.random() < .6)
                        jaljella = arpa.randint(5, 40)
                    jaljella -= 1
                    peli.aja(1, *napit, *["x"] * (arpa.random() < .3), *["select"] * (arpa.random() < .01))
                    if peli.lue("TG_Maalissa"):
                        break
                self.assertEqual(peli.lue("TG_Maalissa"), 0, f"ruutu {ruutu}")

    def test_satunnaiset_taso_2(self):
        self.aja_taso(2)

    def test_satunnaiset_taso_3(self):
        self.aja_taso(3)

    def test_satunnaiset_taso_4(self):
        self.aja_taso(4)


if __name__ == "__main__":
    unittest.main()
