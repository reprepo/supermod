"""Varjo-Samuksen piirto (src/varjo.asm): oma kuva, peilikuva, animaatio ja se, ettei piirto maksa mitään, kun varjo ei näy."""
import unittest

from huoneapu import HuonePeli

LAATAT, SAMUKSEN_LAATAT = 0x7000, 0x6000            # VRAM, sanoina
JUOKSU_OIKEALLE, JUOKSU_VASEMMALLE, SEISOO_OIKEALLE, PALLO_OIKEALLE, KIERRE_OIKEALLE = 9, 0xA, 1, 0x1D, 0x19


class VarjoPeli(HuonePeli):
    """Viimeinen käytävä, jossa testi kutsuu piirtoa. Huoneen oma koodi tekee myöhemmin saman."""

    def __init__(self):
        super().__init__()
        self.mene("Ovi_Vali_9", 9)
        self.kirjoita("BR_VarjoVilahti", 2)             # huoneen oma vilahdus on ohi eikä koske varjoon
        self.aja(120)
        self.kutsu("Varjo_Alusta")
        self.aja(1)

    def kutsu(self, rutiini):
        """Ajaa rutiinin seuraavan ruudun spritejen piirron alussa."""
        osoite = self.osoite(rutiini)
        self.kirjoita("EnemyGraphicsDrawnHook", osoite & 0xFFFF)
        self.kirjoita(self.osoite("EnemyGraphicsDrawnHook") + 2, osoite >> 16)

    def piirra(self, *napit):
        self.kutsu("Varjo_Piirra")
        self.aja(1, *napit)

    def nayta(self, asento, ruutu=0, dx=48, peili=0):
        for nimi, arvo in (("Nakyy", 1), ("X", self.lue("SamusXPosition") + dx), ("Y", self.lue("SamusYPosition")), ("Peili", peili),
                           ("Asento", asento), ("Ruutu", ruutu)):
            self.kirjoita("Varjo_" + nimi, arvo & 0xFFFF)

    def spritet(self, varjo):
        """Varjon tai muut spritet joukkona: (x ja y huoneessa, laatta, määreet ilman palettia, koko). Varjo on paletti 1."""
        oam, tulos = self.lue_tavut("OAMLow", 0x220), set()
        for n in range(128):
            x, y, laatta, maareet = oam[4 * n:4 * n + 4]
            yla = oam[0x200 + n // 4] >> (n % 4 * 2) & 3
            if (maareet >> 1 & 7 == 1) == varjo and y < 0xE0:
                tulos.add((x + (yla & 1) * 256 + self.lue("Layer1XPosition"), y + self.lue("Layer1YPosition"),
                           laatta | (maareet & 1) << 8, maareet & 0xF0, yla >> 1))
        return tulos

    def laatat(self, sana, tavuja):
        return self.vram()[sana * 2:sana * 2 + tavuja]


class Piirto(unittest.TestCase):
    def test_varjo_on_sama_kuva_kuin_samus_samassa_asennossa(self):
        """Seistessä, juostessa, kyykyssä, pallona ja hypyssä: spritet ja laatat ovat samat, vain paletti ja paikka eroavat."""
        peli, nahdyt = VarjoPeli(), set()
        peli.kirjoita("Energy", 1499)
        for napit, kesto in (((), 4), (("oikea",), 40), (("vasen",), 30), (("oikea", "a"), 45), ((), 30), (("alas",), 10), ((), 5),
                             (("alas",), 6), ((), 20), (("oikea",), 20), (("ylos",), 6), ((), 10)):
            for _ in range(kesto):
                peli.nayta(peli.lue("Pose"), peli.lue("SamusAnimationFrame"), dx=0)
                peli.piirra(*napit)
                asento, ruutu = peli.lue("Pose"), peli.lue("SamusAnimationFrame")
                if (peli.lue("Varjo_Asento"), peli.lue("Varjo_Ruutu")) != (asento, ruutu) or peli.lue("SamusInvincibilityTimer"):
                    continue                                # Samus vaihtoi kuvaa tällä ruudulla
                dx, dy = peli.lue("Varjo_X") - peli.lue("SamusXPosition"), peli.lue("Varjo_Y") - peli.lue("SamusYPosition")
                samus = {(x + dx, y + dy, laatta, *loput) for x, y, laatta, *loput in peli.spritet(False) if laatta < 0x20}
                varjo = {(x, y, laatta - 0x100, *loput) for x, y, laatta, *loput in peli.spritet(True) if laatta >= 0x100}
                with self.subTest(asento=hex(asento), ruutu=ruutu, napit=napit):
                    self.assertTrue(varjo)
                    self.assertEqual(varjo, samus)
                nahdyt.add(asento)
        self.assertGreaterEqual(len(nahdyt), 8, nahdyt)

    def test_laatat_ovat_oikeat_ja_siirretaan_vain_kun_kuva_vaihtuu(self):
        peli = VarjoPeli()
        for asento, ruutu in ((JUOKSU_OIKEALLE, 0), (JUOKSU_OIKEALLE, 5), (PALLO_OIKEALLE, 1), (SEISOO_OIKEALLE, 0)):
            peli.nayta(asento, ruutu)
            peli.piirra()
            siirto = peli.lue("Varjo_KuvaAsento"), peli.lue("Varjo_KuvaRuutu")
            self.assertEqual(siirto, (asento, ruutu))
            peli.aja(1)
            kuva = peli.laatat(LAATAT, 0x400)
            self.assertTrue(any(kuva[:0x40]))
            peli.piirra()
            peli.aja(1)
            self.assertEqual(peli.laatat(LAATAT, 0x400), kuva)

    def test_peilikuva_on_samus_kaannettyna(self):
        peli = VarjoPeli()
        for napit in ((), ("oikea",), ("vasen",)):
            for _ in range(12):
                peli.nayta(0, peili=1, dx=0)
                peli.piirra(*napit)
            self.assertEqual((peli.lue("Varjo_Asento"), peli.lue("Varjo_Ruutu")), (peli.lue("Pose"), peli.lue("SamusAnimationFrame")))
            keski, dx = peli.lue("SamusXPosition"), peli.lue("Varjo_X") - peli.lue("SamusXPosition")
            samus = {(2 * keski - x - (16 if iso else 8) + dx, y, laatta, maareet ^ 0x40, iso)
                     for x, y, laatta, maareet, iso in peli.spritet(False) if laatta < 0x20}
            varjo = {s for s in peli.spritet(True) if s[2] < 0x20}
            self.assertTrue(varjo)
            self.assertEqual(varjo, samus)
            self.assertEqual(peli.lue("Varjo_KuvaAsento"), 0xFFFF, "peilikuva ei siirrä laattoja")

    def test_peilikuva_ei_katoa_laskeutumisessa_eika_vilkussa(self):
        """Laskeutumisasennoissa ($A4-$A7) SamusSpritemapYPositionissa on pelin oma 16-bittinen bugi, eikä varjo saa kadota siihen."""
        peli = VarjoPeli()
        nahdyt_laskeutumiset = set()
        for suunta in ("oikea", "vasen"):
            peli.kirjoita("SamusInvincibilityTimer", 90)
            for n in range(70):
                peli.nayta(0, peili=1, dx=0)
                napit = (suunta, "a") if n < 12 else (suunta,) if n < 24 else ()
                peli.piirra(*napit)
                asento = peli.lue("Pose")
                varjo = peli.spritet(True)
                self.assertTrue(varjo, f"varjo katosi asennossa {hex(asento)} (inv={peli.lue('SamusInvincibilityTimer')})")
                if 0xA4 <= asento <= 0xA7:
                    nahdyt_laskeutumiset.add(asento)
                for _, y, *_ in varjo:
                    self.assertLess(abs(y - peli.lue("Varjo_Y")), 48)
        self.assertTrue(nahdyt_laskeutumiset, "yhtään laskeutumisasentoa ($A4-$A7) ei nähty")

    def test_vaakasyoksy_piirtaa_alaosan_ja_pystysyoksy_ei(self):
        """Vaakasuora shinespark ($C9/$CA) piirtää myös jalat, pystysuora ($CB/$CC) ei, eikä tyhjä osoitin ($D7/0) piirrä roskaa."""
        peli = VarjoPeli()
        for asento, odotettu in ((0xC9, 9), (0xCA, 9), (0xCB, 5), (0xCC, 5)):
            peli.nayta(asento, ruutu=0, dx=0)
            peli.piirra()
            self.assertEqual(len(peli.spritet(True)), odotettu, hex(asento))
        peli.kirjoita(0x7E0000, 0x0010)
        peli.nayta(0xD7, ruutu=0, dx=0)
        peli.piirra()
        self.assertGreater(len(peli.spritet(True)), 0)
        self.assertLess(len(peli.spritet(True)), 12)

    def test_nakymaton_varjo_ei_piirra_eika_siirra(self):
        """Muistissa on roskaa ennen alustusta: Varjo_Alusta tekee siitä näkymättömän varjon."""
        peli = VarjoPeli()
        peli.kirjoita_tavut(peli.osoite("Varjo_Nakyy"), b"\xA5" * 0x12)
        peli.kutsu("Varjo_Alusta")
        peli.aja(1)
        self.assertEqual(peli.lue("Varjo_Nakyy"), 0)
        ennen = peli.laatat(LAATAT, 0x400)
        for _ in range(5):
            peli.piirra("oikea")
        self.assertEqual(peli.spritet(True), set())
        self.assertEqual(peli.laatat(LAATAT, 0x400), ennen)

    def test_varjo_ruudun_ulkopuolella_ei_kierra_toiselle_puolelle(self):
        peli = VarjoPeli()
        for dx, dy in ((-600, 0), (600, 0), (0, -400), (0, 400), (0, 130)):
            peli.nayta(SEISOO_OIKEALLE, dx=dx)
            peli.kirjoita("Varjo_Y", peli.lue("SamusYPosition") + dy & 0xFFFF)
            peli.piirra()
            for x, y, *_ in peli.spritet(True):
                self.assertLess(abs(y - peli.lue("SamusYPosition") - dy), 48)
                self.assertLess(abs(x - peli.lue("SamusXPosition") - dx), 48)

    def animoi(self, peli, asento, ruutuja):
        """Varjon kuvat ruuduittain asennon alusta."""
        for nimi, arvo in (("Asento", asento), ("Ruutu", 0), ("Ajastin", 1)):
            peli.kirjoita("Varjo_" + nimi, arvo)
        kuvat = []
        for _ in range(ruutuja):
            peli.kutsu("Varjo_Animoi")
            peli.aja(1)
            kuvat.append((peli.lue("Varjo_Ruutu"), peli.lue("SamusAnimationFrame")))
        return kuvat

    def test_animaatio_kiertaa_taulukon_sisalla(self):
        peli = VarjoPeli()
        for asento, kuvia in ((JUOKSU_OIKEALLE, 10), (KIERRE_OIKEALLE, 8), (PALLO_OIKEALLE, 8)):
            nahdyt = [varjo for varjo, _ in self.animoi(peli, asento, 300)]
            self.assertEqual(len(set(nahdyt)), kuvia, hex(asento))
            self.assertGreater(sum(b < a for a, b in zip(nahdyt, nahdyt[1:])), 1, "alkaa alusta")

    def test_animaation_tahti_on_sama_kuin_samuksella(self):
        """Seisovan Samuksen ja varjon kuvat vaihtuvat yhtä pitkin välein."""
        peli = VarjoPeli()
        for _ in range(8):
            peli.piirra("oikea")
        peli.aja(40)
        self.assertEqual(peli.lue("Pose"), SEISOO_OIKEALLE)
        kuvat = self.animoi(peli, SEISOO_OIKEALLE, 300)
        pituudet = []
        for jono in zip(*kuvat):
            vaihdot = [n for n in range(1, len(jono)) if jono[n] != jono[n - 1]]
            pituudet.append({(jono[a], b - a) for a, b in zip(vaihdot, vaihdot[1:])})
        self.assertGreaterEqual(len(pituudet[0]), 3)
        self.assertEqual(*pituudet)

if __name__ == "__main__":
    unittest.main()
