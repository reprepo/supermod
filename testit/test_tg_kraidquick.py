"""Kraid quick kill: osumaikkuna, ammukset, epäonnistuminen, voitto ja se, ettei pomohuone jätä jälkiä muualle."""
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin  # noqa: F401  (lisää mallit-kansion polkuun)
from mallit import kraidquick as malli

K1 = tg.TEKNIIKAT.index("kraidquick") * tg.TASOJA
WJ1 = 0
IKKUNA = 10
SUU = 0x18, -0x58               # suun keskikohta Kraidin paikasta
AMMUKSIA = {1: (10, 10), 2: (10, 10), 3: (2, 6), 4: (0, 4), 5: (2, 3)}


class Pelaaja:
    """Mallin funktiot ohjaavat tätä ilman nauhaa."""

    def __init__(self, peli):
        self.peli = peli
        self.lue = peli.lue

    @property
    def x(self):
        return self.lue("SamusXPosition")

    def aja(self, ruutuja, *napit):
        self.peli.aja(ruutuja, *napit)

    def kunnes(self, ehto, *napit, enintaan=300):
        for kulunut in range(enintaan):
            if ehto():
                return kulunut
            self.peli.aja(1, *napit)
        raise TimeoutError(f"ehto ei täyttynyt {enintaan} ruudussa: {self.peli.tilanne()}")


def taistelu(taso):
    peli = tgapu.harjoitus(K1 + taso - 1)
    malli.taisteluun(Pelaaja(peli))
    return peli


def suu_aukeaa(peli):
    """Säde päähän ja superit valmiiksi. Palaa ruudulla, jolla suu alkaa aueta."""
    n = Pelaaja(peli)
    malli.avaa_suu(n, 2, 1)
    n.kunnes(lambda: malli.toiminto(n, "Function_Kraid_KraidShot_KraidsMouthIsOpen"), enintaan=5)


def osuma(peli, ruutu):
    """Super suuhun annetulla ruudulla suun aukeamisesta: ammus viedään perille, joten testi mittaa vain ajoitusta."""
    peli.aja(ruutu - 2)
    peli.aja(1, "x")
    for k in (0, 2):
        if peli.lue(peli.osoite("SamusProjectile_Types") + k):
            for nimi, akseli, siirto in zip(("SamusProjectile_XPositions", "SamusProjectile_YPositions"), "XY", SUU):
                peli.kirjoita(peli.osoite(nimi) + k, peli.lue(f"Enemy_{akseli}Position") + siirto)
    peli.aja(2)


class Ajoitus(unittest.TestCase):
    def test_ikkuna_on_kymmenen_ruutua(self):
        peli = taistelu(4)
        suu_aukeaa(peli)
        tila = peli.tallenna()
        tulokset = {}
        for ruutu in (*range(17, 23), *range(27, 33)):
            peli.lataa(tila)
            osuma(peli, ruutu)
            self.assertEqual(peli.lue("Enemy_health"), 700)
            tulokset[ruutu] = peli.lue("TG_PalkkiTulos"), peli.lue("TG_Putki")
        ajoissa = [r for r, (tulos, putki) in tulokset.items() if putki == 1]
        self.assertEqual((ajoissa[0], ajoissa[-1]), (ajoissa[0], ajoissa[0] + IKKUNA - 1), tulokset)
        self.assertTrue(all(tulos != 1 for r, (tulos, _) in tulokset.items() if r not in ajoissa))

    def test_merkki_vain_tasoilla_1_ja_2(self):
        for taso in (1, 2, 3):
            with self.subTest(taso):
                peli = taistelu(taso)
                malli.avaa_suu(Pelaaja(peli), 2, 22)          # merkki tulee 20 ruutua ennen aukeamista
                self.assertNotEqual(tgapu.palaute(peli), "JUMP AND FIRE")
                peli.aja(3)
                self.assertEqual(tgapu.palaute(peli) == "JUMP AND FIRE", taso < 3)


class Kulku(unittest.TestCase):
    def test_ammukset_tasoittain(self):
        for taso, maarat in AMMUKSIA.items():
            with self.subTest(taso):
                peli = tgapu.harjoitus(K1 + taso - 1)
                peli.aja(2)
                nimet = "Missiles", "SuperMissiles"
                self.assertEqual(tuple(map(peli.lue, nimet)), maarat)
                peli.kirjoita("SuperMissiles", 1)
                for _ in range(40):
                    peli.aja(1, "oikea")
                    if peli.lue("TG_Kesken"):
                        break
                peli.aja(1)
                self.assertEqual(tuple(map(peli.lue, nimet)), maarat, "lähtöviiva antaa tason ammukset")

    def test_kraid_nousee_vasta_lahtoviivan_jalkeen(self):
        """Muuten hänet voisi kaataa alkupaikalta ilman tulosta, tai odottaa ennen viivaa ja saada paremman ajan."""
        peli = tgapu.harjoitus(K1 + 1)
        odottaa = peli.osoite("Function_Kraid_RestrictSamusXPositionToFirstScreen") & 0xFFFF
        peli.aja(400)
        self.assertEqual((peli.lue("Kraid_function"), peli.lue("TG_Kesken")), (odottaa, 0))
        n = Pelaaja(peli)
        n.kunnes(lambda: peli.lue("TG_Kesken"), "oikea", enintaan=60)
        self.assertIn(n.kunnes(lambda: peli.lue("Kraid_function") != odottaa), range(50, 70))

    def test_vapaan_tason_putki_kasvaa_vain_ajoissa_tulleesta_osumasta(self):
        for ajoissa in (True, False):
            with self.subTest(ajoissa=ajoissa):
                peli = taistelu(1)
                if ajoissa:
                    malli.avaa_suu(Pelaaja(peli), 2, 2)
                    for _ in range(2):
                        malli.hyppy(Pelaaja(peli), 12, 33)
                else:
                    peli.kirjoita("Enemy_health", 800)          # osuma väärään aikaan, sitten tavallinen kaato
                    peli.aja(2)
                    peli.kirjoita("Enemy_health", 0)
                peli.aja_kunnes(lambda: peli.lue("Enemy_health") == 0, 60)
                peli.aja(5)
                ennatys = peli.lue(peli.osoite("TG_Ennatykset") + 2 * K1)
                self.assertEqual((peli.lue("TG_Putki"), ennatys), (int(ajoissa),) * 2)

    def test_nousu_aloittaa_huoneen_alusta(self):
        peli = taistelu(2)
        peli.kirjoita("Enemy_health", 800)
        peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 400)
        tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("Enemy_health"), peli.lue("TG_Kesken")), (K1 + 1, 1000, 0))

    def test_vapaalla_tasolla_taistelu_jatkuu_ja_alkaa_alusta_vasemmalta(self):
        peli = taistelu(1)
        peli.kirjoita("Enemy_health", 800)
        peli.aja_kunnes(lambda: tgapu.palaute(peli) == "GO LEFT TO TRY AGAIN", 400)
        peli.aja(30)
        self.assertEqual(peli.lue("TG_Siirto"), 0)
        peli.kirjoita("SuperMissiles", 0)
        peli.aja(2)
        self.assertEqual(peli.lue("SuperMissiles"), 10)
        Pelaaja(peli).kunnes(lambda: peli.lue("TG_Siirto"), "vasen", enintaan=200)
        tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("Enemy_health")), (K1, 1000))

    def test_lahtoviiva_ei_keskeyta_taistelua(self):
        peli = taistelu(4)
        peli.kirjoita("SuperMissiles", 2)
        aika = peli.lue("TG_Aika")
        n = Pelaaja(peli)
        n.kunnes(lambda: n.x < 44, "vasen", enintaan=60)
        n.kunnes(lambda: n.x > 56, "oikea", enintaan=60)
        self.assertGreater(peli.lue("TG_Aika"), aika)
        self.assertEqual((peli.lue("SuperMissiles"), peli.lue("Enemy_YPosition"), peli.lue("Enemy_health")), (2, 456, 1000))


class Voitto(unittest.TestCase):
    def voita(self):
        peli = taistelu(2)
        malli.avaa_suu(Pelaaja(peli), 2, 2)
        for _ in range(2):
            malli.hyppy(Pelaaja(peli), 12, 33)
        peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 60)
        return peli

    def test_oikea_ovi_nakyy_ja_kuolinbitti_ei_jaa(self):
        peli = self.voita()
        peli.aja(260)
        peli.kirjoita("Energy", 99)
        for k in range(600):
            peli.aja(1, "oikea", *["a"] * (k % 45 < 25), *["x"] * (k % 20 < 3))
            if peli.lue("SamusXPosition") > 440:
                break
        self.assertGreater(peli.lue("Layer1XPosition"), 200, "kamera seuraa ovelle")
        self.assertEqual(peli.lue("SRAMMirror_Boss") & 1, 1)
        peli.kirjoita("TG_Kohde", 0xFFFF)
        peli.kirjoita("TG_Siirto", 1)
        tgapu.odota_lista(peli)
        self.assertEqual(peli.lue("SRAMMirror_Boss") & 1, 0)

    def test_maaliovelta_tultaessa_kraid_on_kuollut(self):
        peli = tgapu.harjoitus(K1 + 2)
        tgapu.vaihda_huone(peli, K1 + 1 | tg.MAALIOVELLE)
        peli.aja(120)
        self.assertEqual(peli.lue("Kraid_function"),
                         peli.osoite("Function_Kraid_FadeInRegularBG_SetToDead_KraidWasDead") & 0xFFFF)
        self.assertGreater(peli.lue("SamusXPosition"), 400)
        tgapu.vaihda_huone(peli, K1 + 1)
        self.assertEqual((peli.lue("SRAMMirror_Boss") & 1, peli.lue("Enemy_health")), (0, 1000))


class UusiYritys(unittest.TestCase):
    """Pomoa ei voi palauttaa alkuun, joten uusi yritys lataa huoneen."""

    def odota(self, peli, enintaan):
        kului = Pelaaja(peli).kunnes(lambda: peli.lue("TG_Siirto"), enintaan=enintaan)
        tgapu.odota_huone(peli)
        return kului

    def test_vapaan_tason_putki_jatkuu_kaadosta_seuraavaan(self):
        peli = taistelu(1)
        for monesko in (1, 2):
            malli.avaa_suu(Pelaaja(peli), 2, 2)
            for _ in range(2):
                malli.hyppy(Pelaaja(peli), 12, 33)
            peli.aja_kunnes(lambda: peli.lue("Enemy_health") == 0, 60)
            peli.aja_kunnes(lambda: tgapu.palaute(peli) == "GO LEFT TO TRY AGAIN", 600)
            Pelaaja(peli).kunnes(lambda: peli.lue("TG_Siirto"), "vasen", enintaan=200)
            tgapu.odota_huone(peli)
            self.assertEqual((peli.lue("TG_Huone"), peli.lue("Enemy_health"), peli.lue("TG_Putki")), (K1, 1000, monesko))
            malli.taisteluun(Pelaaja(peli))
        tgapu.vaihda_huone(peli, K1 + 1)
        self.assertEqual(peli.lue("TG_Putki"), 0, "putki ei saa siirtyä toiseen huoneeseen")

    def test_myohastynyt_osuma_nollaa_putken(self):
        peli = taistelu(1)
        peli.kirjoita("TG_Putki", 3)
        peli.kirjoita("Enemy_health", 800)
        peli.aja_kunnes(lambda: tgapu.palaute(peli) == "GO LEFT TO TRY AGAIN", 400)
        Pelaaja(peli).kunnes(lambda: peli.lue("TG_Siirto"), "vasen", enintaan=200)
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Putki"), 0)

    def test_ammusten_loppuminen_aloittaa_alusta(self):
        for taso in range(2, 6):
            with self.subTest(taso):
                peli = taistelu(taso)
                peli.kirjoita("Missiles", 0)
                peli.aja(120)
                self.assertEqual(peli.lue("TG_Siirto"), 0, "supereita on vielä")
                peli.kirjoita("SuperMissiles", 0)
                peli.aja(40)
                self.assertEqual(tgapu.palaute(peli), "OUT OF AMMO")
                self.assertIn(self.odota(peli, 80), range(40, 60))
                self.assertEqual((peli.lue("TG_Huone"), peli.lue("Enemy_health"), peli.lue("TG_Kesken")), (K1 + taso - 1, 1000, 0))
                peli.aja(2)
                self.assertEqual((peli.lue("Missiles"), peli.lue("SuperMissiles")), AMMUKSIA[taso])

    def test_viimeisen_superin_osuma_ehtii_voittaa(self):
        """Taso 4: neljäs superi kaataa Kraidin, kun ammuksia ei enää ole."""
        peli = taistelu(4)
        malli.avaa_suu(Pelaaja(peli), 2, 2)
        for _ in range(2):
            malli.hyppy(Pelaaja(peli), 12, 33)
        self.assertEqual(peli.lue("SuperMissiles"), 0)
        peli.aja(200)
        self.assertGreater(peli.lue("TG_Maalissa"), 0)
        self.assertEqual(peli.lue("TG_Siirto"), 0)

    def test_viivalta_uuteen_taisteluun_kun_kraid_on_kuollut(self):
        peli = tgapu.harjoitus(K1 + 2)
        tgapu.vaihda_huone(peli, K1 + 1 | tg.MAALIOVELLE)
        peli.aja(60)
        for nimi, arvo in (("SamusXPosition", 40), ("SamusPreviousXPosition", 40), ("SamusYPosition", 395), ("SamusPreviousYPosition", 395)):
            peli.kirjoita(nimi, arvo)
        peli.aja(10)
        self.assertEqual(peli.lue("TG_Siirto"), 0)
        Pelaaja(peli).kunnes(lambda: peli.lue("TG_Siirto"), "oikea", enintaan=60)
        tgapu.odota_huone(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("Enemy_health"), peli.lue("TG_Paluulla")), (K1 + 1, 1000, 0))


class MuutTilat(unittest.TestCase):
    def test_kuolinbitti_ei_nay_tavallisessa_pelissa_eika_tallennuksissa(self):
        peli = tgapu.lista()
        tallennukset = peli.sram()
        tgapu.huoneeseen(peli, K1 + 1)
        tgapu.vaihda_huone(peli, K1 + 1 | tg.MAALIOVELLE)
        self.assertEqual(peli.lue("SRAMMirror_Boss") & 1, 1)
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(40)
        peli.paina("select")
        tgapu.odota_lista(peli)
        self.assertEqual(peli.lue("SRAMMirror_Boss"), 0)
        self.assertEqual(peli.sram(), tallennukset)
        peli.paina("b")
        peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, 3), 900)
        while peli.lue("MenuOptionIndex") != 0:
            peli.paina("alas")
        peli.kirjoita("SRAMMirror_LoadingGameState", 5)
        peli.aja_pelitilaan(8, hakkaa=("start",))
        self.assertEqual((peli.lue("TG_Tila"), peli.lue("SRAMMirror_Boss")), (0, 0))


class Kuva(unittest.TestCase):
    def test_seuraava_huone_nayttaa_samalta_kuin_ennen(self):
        kuvat = []
        for ensin in (WJ1 + 1, K1 + 1):
            peli = tgapu.harjoitus(ensin)
            peli.aja(200)
            tgapu.vaihda_huone(peli, WJ1)
            peli.aja(60)
            kuvat.append(peli.kuva().tobytes())
        self.assertEqual(*kuvat)

    def test_tauko_palauttaa_tekstit_ja_kraidin(self):
        peli = taistelu(4)
        merkit = peli.vram()[0x4000:0x5000]
        self.assertTrue(any(merkit))
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(40)
        for _ in range(60):
            peli.aja(1, "start")
            if peli.lue("GameState") == 0x10:
                break
        peli.aja_kunnes(lambda: peli.lue("GameState") == 8, 600)
        peli.aja(3)
        self.assertEqual(peli.vram()[0x4000:0x5000], merkit)
        self.assertEqual((peli.lue("Enemy_health"), peli.lue("DP_BGTilesAddr") >> 8), (1000, 2))


if __name__ == "__main__":
    unittest.main()
