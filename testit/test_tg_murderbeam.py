"""Murder beam: osuma koko ruutuun, neuvot, säteiden kytkeminen tauolla, kaukaiset kohteet ja taistelu Mother Brainia vastaan."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
from test_tg_kraidquick import Pelaaja
import murderbeam               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, TAUKO_TASO, KAUKANA, TAISTELU = (tg.TEKNIIKAT.index("murderbeam") * tg.TASOJA + k for k in range(4))
KAIKKI, PLASMA = 0x100F, 0x8


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.x >= 100, "oikea")
    n.aja(10)
    return n, n.tallenna()


class MurderBeam(unittest.TestCase):
    def alku(self, huone, x=None, suunta="vasen"):
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        if x:
            self.n.peli.kirjoita("SamusXPosition", x)
        self.n.aja(3, suunta)
        self.n.aja(8)

    def ammu(self, lataus=66):
        self.n.aja(lataus, "x")
        self.n.aja(4)

    def neuvo(self):
        return tgapu.palaute(self.n.peli)

    def test_taysi_laukaus_vasemmalle_osuu_kaikkiin_ja_taulut_palaavat(self):
        self.alku(VAPAA, 130)
        self.ammu()
        self.assertEqual((self.n.lue("TGP_Taulut"), self.n.lue("TG_Putki")), (0x3F, 1))
        self.n.aja(60)
        self.assertEqual(self.n.lue("TGP_Taulut"), 0)
        self.assertEqual(self.n.lue("SamusProjectile_Types"), 0, "säde ei jää huoneeseen")
        self.ammu()
        self.assertEqual(self.n.lue("TG_Putki"), 2)

    def test_neuvo_kertoo_miksi_sade_ei_jaanyt(self):
        for nimi, lataus, suunta, sateet, neuvo in (("vajaa", 50, "vasen", KAIKKI, "CHARGE LONGER"), ("oikealle", 66, "oikea", KAIKKI, "SHOOT STRAIGHT LEFT"),
                                                    ("ei Plasmaa", 66, "vasen", KAIKKI & ~PLASMA, "ALL FIVE BEAMS ARE NEEDED")):
            with self.subTest(nimi):
                self.alku(VAPAA, 130, suunta)
                self.n.peli.kirjoita("EquippedBeams", sateet)
                self.n.peli.kirjoita("TG_Putki", 3)
                self.ammu(lataus)
                self.assertEqual((self.neuvo(), self.n.lue("TG_Putki"), self.n.lue("TGP_Taulut")), (neuvo, 0, 0))

    def test_tason_2_neuvo_kertoo_miten_plasma_kytketaan(self):
        self.alku(TAUKO_TASO, 130)
        self.ammu()
        self.assertEqual(self.neuvo().split(), ["PAUSE", "BOOTS", "A", "TOGETHER"])

    def test_lyhyt_laukaus_ei_neuvo(self):
        self.alku(VAPAA, 130)
        self.ammu(6)
        self.assertEqual(self.n.lue("TG_PalkkiAika"), 0)

    def test_plasma_on_kytkettava_itse_ja_viiva_ottaa_sen_pois(self):
        self.alku(TAUKO_TASO)
        n = self.n
        self.assertEqual(n.lue("EquippedBeams"), KAIKKI & ~PLASMA)
        murderbeam.kytke_sateet(n)
        self.assertEqual(n.lue("EquippedBeams"), KAIKKI)
        n.kunnes(lambda: n.x < 60, "vasen")
        n.kunnes(lambda: n.x > 90, "oikea")
        self.assertEqual(n.lue("EquippedBeams"), KAIKKI & ~PLASMA)

    def test_ennen_viivaa_aloitettu_lataus_ei_kelpaa(self):
        n, _ = viivalla(VAPAA)
        self.alku(VAPAA)
        n.kunnes(lambda: n.x < 56, "vasen")
        n.aja(70, "x")
        n.kunnes(lambda: n.x > 76, "oikea", "x")
        self.assertLess(n.lue("SamusProjectile_FlareCounter"), 20)

    def test_kaukaisiin_osuu_vain_puolivalista(self):
        for x, osuu in ((200, False), (222, False), (236, True), (252, True), (268, True), (286, False)):
            with self.subTest(x=x):
                self.alku(KAUKANA, x)
                self.ammu()
                self.assertEqual(self.n.lue("TGP_Taulut") == 3, osuu)
                self.assertEqual(self.n.lue("TG_Putki"), int(osuu))

    def test_huti_ei_vie_seuraavaan_pariin(self):
        self.alku(KAUKANA, 200)
        self.ammu()
        self.assertEqual(self.neuvo(), "NOT ALL ORBS WERE HIT")
        self.n.aja(60)
        self.assertEqual((self.n.lue("TGP_Esilla"), self.n.lue("TGP_Taulut")), (3, 0))

    def test_lataus_nakyy(self):
        """Pelillä ei ole näille säteille omia värejä: ilman lainattuja lataus olisi musta."""
        self.alku(VAPAA)
        varit = self.n.peli.lue_tavut("Palettes_SpriteP6", 32)
        sini = [int.from_bytes(varit[i:i + 2], "little") >> 10 for i in range(2, 32, 2)]
        self.assertGreater(max(sini), 24)


def rutiini(peli, nimi):
    return peli.lue("MotherBrainBody_function") == peli.osoite("Function_" + nimi) & 0xFFFF


def taistelu():
    """Mother Brainin ensimmäinen hyökkäys on alkamassa, ja pelaaja ohjaa: mallin aikana ei tehdä ennätyksiä eikä palata listaan."""
    n, tila = taistelun_alku()
    n.lataa(tila)
    for nimi in ("TG_Malli", "TG_MalliOhjaus", "TG_EiEnnatysta"):
        n.peli.kirjoita(nimi, 0)
    return n.peli


@functools.cache
def taistelun_alku():
    """Mother Brain on noussut ja alkaa hyökätä. Säteet kytkettiin tauolla ennen viivaa."""
    n = Nauhoitin(tgapu.lista(), TAISTELU)
    n.aja(30)
    murderbeam.kytke_sateet(n)
    n.kunnes(lambda: n.lue("TG_Kesken"), "vasen")
    n.aja(6, "oikea")
    n.kunnes(lambda: rutiini(n.peli, "MotherBrainBody_Phase2_Thinking"), enintaan=900)
    return n, n.tallenna()


class MotherBrain(unittest.TestCase):
    def setUp(self):
        self.peli = taistelu()
        self.n = Pelaaja(self.peli)
        self.kunto = (self.peli.osoite("Enemy_health") & 0xFFFF) + murderbeam.PAA

    def ammu(self, sateet=KAIKKI, suunta=7, siirto=0):
        """Ladattu laukaus pään alta."""
        peli = self.peli
        peli.kirjoita("SamusXPosition", murderbeam.paa(self.n, "XPosition") + murderbeam.SATEEN_PAIKKA + siirto)
        peli.kirjoita("EquippedBeams", sateet)
        peli.kirjoita("SamusProjectile_FlareCounter", 60)
        peli.kirjoita("PoseTransitionShotDirection", 0x100 | suunta)
        self.n.aja(1)

    def voita(self):
        self.peli.kirjoita(self.kunto, 200)
        self.peli.kirjoita("MU_Kunto", 200)
        self.ammu()
        self.n.kunnes(lambda: self.n.lue("TG_Maalissa"), enintaan=200)

    def test_viiva_nostaa_ja_sateet_sailyvat(self):
        self.assertEqual((self.n.lue("EquippedBeams"), self.n.lue(self.kunto)), (KAIKKI, 18000))
        peli = tgapu.harjoitus(TAISTELU)
        self.assertEqual(peli.lue("EquippedBeams"), KAIKKI & ~PLASMA)
        peli.aja(400)
        self.assertEqual((peli.lue("TG_Kesken"), peli.lue("TG_Aika"), peli.lue("Energy")), (0, 0, 499))
        self.assertTrue(rutiini(peli, "MotherBrainBody_FakeDeath_Ascent_ContinuePausing"), "odottaa lattian alla")
        peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 60, "vasen")
        self.assertEqual(peli.lue("Energy"), 499, "viivalle pääsee ilman osumaa")

    def test_ohjeen_tausta_on_musta_viivalle_asti(self):
        """Nousun HDMA ottaisi tekstikerroksen pois pääkuvasta, ja ohje näkyisi huoneen päällä ilman taustaa."""
        peli = tgapu.harjoitus(TAISTELU)
        peli.aja(300)
        tyhja = peli.kuva().convert("RGB").crop((24, 102, 232, 108))       # ohjeen ja taukorivin väli
        self.assertEqual(tyhja.getextrema(), ((0, 0),) * 3)
        self.assertEqual(peli.lue("MotherBrainBody_HDMAObjectIndex"), 0xFFFF)
        peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 60, "vasen")
        self.assertLess(peli.lue("MotherBrainBody_HDMAObjectIndex"), 0x8000, "nousussa jalat ovat lattian takana")

    def test_osuma_vie_200_ja_sade_jaa_osumaan(self):
        kunnot = set()
        for _ in range(3):                                   # pää liikkuu: uusi säde sen alle
            self.ammu()
            for _ in range(40):
                self.n.aja(1)
                kunnot.add(self.n.lue(self.kunto))
        self.assertGreaterEqual(18000 - min(kunnot), 600)
        self.assertEqual(kunnot, set(range(min(kunnot), max(kunnot) + 1, 200)))
        self.assertEqual(len(murderbeam.sateet(self.n)), 3)

    def test_neuvo_kun_sade_jaa_muualle_kuin_paan_kohdalle(self):
        for siirto, neuvotaan in ((0, False), (60, True)):
            with self.subTest(siirto=siirto):
                self.setUp()
                self.ammu(siirto=siirto)
                self.n.aja(4)
                self.assertEqual(len(murderbeam.sateet(self.n)), 1)
                self.assertEqual(tgapu.palaute(self.peli) == "SHOOT UNDER HER HEAD", neuvotaan)

    def test_osuma_paan_reunaan_ei_saa_neuvoa(self):
        """Säde osuu välillä kauempaakin kuin 14 pikselin päästä: se riippuu pään asennosta."""
        reunaan = []
        for siirto in range(-26, 27, 2):
            self.setUp()
            self.ammu(siirto=siirto)
            if self.n.lue(self.kunto) == 18000:
                continue
            sade, = murderbeam.sateet(self.n)
            if abs(sade - murderbeam.paa(self.n, "XPosition")) > 14:
                reunaan.append(siirto)
            self.n.aja(4)
            self.assertNotEqual(tgapu.palaute(self.peli), "SHOOT UNDER HER HEAD", siirto)
        self.assertTrue(reunaan)

    def test_tavallinen_lataus_ei_vie_kuntoa(self):
        """Ilman Plasmaa ladattu säde osuisi 300:lla: taso olisi läpäistävissä ilman murder beamia."""
        self.ammu(KAIKKI & ~PLASMA, 8)                       # vasemmalle ylös, päätä kohti
        ennen, osui = self.n.lue(self.kunto), False
        for _ in range(60):
            for k in range(0, 10, 2):                        # ammus päähän
                if self.n.lue(self.peli.osoite("SamusProjectile_Types") + k):
                    for akseli in "XY":
                        self.peli.kirjoita(self.peli.osoite(f"SamusProjectile_{akseli}Positions") + k, murderbeam.paa(self.n, akseli + "Position"))
            self.n.aja(1)
            osui |= murderbeam.paa(self.n, "flashTimer") != 0
        self.assertTrue(osui)
        self.assertEqual((ennen, self.n.lue(self.kunto), self.n.lue("TG_Maalissa")), (18000, 18000, 0))

    def test_voitto_nayttaa_tuloksen_ja_palaa_listaan_ennen_sateenkaarta(self):
        self.voita()
        aika = self.n.lue("TG_Aika")
        self.peli.kirjoita("Energy", 1)
        for _ in range(140):
            self.n.aja(1)
            self.assertFalse(rutiini(self.peli, "MBBody_Phase2_FiringRainbowBeam_StartFiringRainbowBeam"))
        self.assertEqual((self.n.lue("Energy"), self.n.lue("TG_Aika"), self.n.lue("TG_Siirto")), (499, aika, 0))
        self.assertEqual(self.n.lue(self.peli.osoite("TG_Ennatykset") + 2 * TAISTELU), aika)
        self.assertLessEqual(tgapu.odota_lista(self.peli), 120)

    def test_viiva_ei_aloita_uutta_taistelua_voiton_jalkeen(self):
        """Säde osuu itsekseen, joten voitto voi tulla, kun Samus on viivan oikealla puolella."""
        self.voita()
        self.peli.kirjoita("SamusXPosition", 210)
        self.n.aja(1)
        self.n.kunnes(lambda: self.n.x < 180, "vasen", enintaan=60)
        self.assertEqual((self.n.lue("TG_Siirto"), self.n.lue("TG_Maalissa")), (0, 2))
        self.assertLessEqual(tgapu.odota_lista(self.peli), 260)

    def test_kuolema_aloittaa_nopeasti_alusta(self):
        self.peli.kirjoita("Energy", 0)
        self.assertLess(self.peli.aja_kunnes(lambda: self.peli.lue("TG_Siirto"), 5), 5)
        ruutuja = tgapu.odota_huone(self.peli)
        self.assertLess(ruutuja, 240)
        self.n.aja(10)
        self.assertEqual((self.n.lue("TG_Kesken"), self.n.lue("Energy"), self.n.lue("TG_Huone")), (0, 499, TAISTELU))

    def test_tauko_kesken_taistelun(self):
        """Vartalo on taustakerroksessa, jonka tauko korvaa."""
        peli = self.peli
        alku = (peli.lue("DP_BG2TilemapAddrSize") & 0xFC) << 9
        aika, kartta = peli.lue("TG_Aika"), peli.vram()[alku:alku + 0x800]
        self.assertGreater(len(set(kartta)), 20)
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(200)
        for _ in range(60):
            peli.aja(1, "start")
            if peli.lue("GameState") == 0x10:
                break
        peli.aja_kunnes(lambda: peli.lue("GameState") == 8, 600)
        peli.aja(5)
        self.assertLess(peli.lue("TG_Aika") - aika, 100, "kello käy vain kuvan himmetessä ja kirkastuessa")
        self.assertGreater(len(set(peli.vram()[alku:alku + 0x800])), 20)


class Lataus(unittest.TestCase):
    def test_huoneen_efektit_ovat_kunnossa_latauksen_joka_ruudulla(self):
        """Mother Brainin alustus lataa efektien luettelosta toisen tietueen. Jos siinä on muuta dataa, peli voi kaatua jo latauksessa."""
        peli = tgapu.lista()
        peli.kirjoita("TG_Kohta", TAISTELU // tg.TASOJA)
        peli.kirjoita("TG_Taso", TAISTELU % tg.TASOJA)
        peli.paina("a")
        arvot = set()
        for _ in range(200):
            peli.aja(1)
            arvot |= {peli.lue(f"LayerBlending_{nimi}", 1) for nimi in ("DefaultConfig", "Layer3Config", "Config")}
        self.assertEqual(peli.lue("GameState"), 8)
        self.assertEqual([arvo for arvo in arvot if arvo > 0x34 or arvo % 2], [], "asetusta ei ole pelin taulukossa")


class Hudit(unittest.TestCase):
    def test_viiden_hudin_jalkeen_voi_viela_osua_ja_voittaa(self):
        """Säteet eivät poistu huoneesta, ja peli sallii viisi ammusta. Napeilla alusta loppuun."""
        n, tila = taistelun_alku()
        n.lataa(tila)
        kunto = (n.peli.osoite("Enemy_health") & 0xFFFF) + murderbeam.PAA
        laukauksia = 0
        while laukauksia < 6:
            laukauksia += murderbeam.ammu(n, 200)            # pään x on enintään noin 157
            self.assertLess(len(murderbeam.sateet(n)), 5)
            self.assertLess(len(n.ruudut), 3000)
        self.assertEqual((len(murderbeam.sateet(n)), n.lue(kunto)), (4, 18000))
        murderbeam.voita(n)
        self.assertEqual((n.lue(kunto), n.lue("TG_Maalissa") != 0), (0, True))


class JalkiaEiJaa(unittest.TestCase):
    """Boss rush ja tavallinen peli harjoituksen jälkeen: test_tg_paluu."""

    def test_seuraava_huone_nayttaa_samalta(self):
        kuvat = []
        for ensin in (False, True):
            if ensin:
                peli = taistelu()
                peli.aja(120)
            else:
                peli = tgapu.harjoitus(1)
            tgapu.vaihda_huone(peli, 0)
            peli.aja(60)
            kuvat.append(peli.kuva().tobytes())
        self.assertEqual(*kuvat)

    def test_tallennukset_ja_vanhat_ennatykset_sailyvat(self):
        peli = taistelu()
        ennen, tila = peli.sram(), peli.tallenna()
        for sateet in (KAIKKI, KAIKKI & ~1, KAIKKI & ~2, KAIKKI & ~3):
            for lataus in (0, 60):
                peli.lataa(tila)
                peli.kirjoita("EquippedBeams", sateet)
                for k in range(10):
                    peli.kirjoita("SamusProjectile_FlareCounter", lataus)
                    peli.kirjoita("PoseTransitionShotDirection", 0x100 | k)
                    peli.aja(8, "x")
                self.assertNotEqual(peli.lue("NMI_FrameCounter"), (peli.aja(5), peli.lue("NMI_FrameCounter"))[1], "suojat estävät jumin")
                self.assertEqual(peli.sram(), ennen)


if __name__ == "__main__":
    unittest.main()
