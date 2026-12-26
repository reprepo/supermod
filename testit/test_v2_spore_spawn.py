"""Vaikeutettu Spore Spawn: laskeutuminen pimeässä, piikkiviuhka, suunnanvaihdot, hakeutuvat itiöt ja lattian piikit."""
import unittest

from kierros import SPORE_SPAWN, aloita_kierros, kaada, kulje, poistu, siirra
from test_v2_bomb_torizo import ammukset, ammus, osoite, taustan_kirkkaus

PIIKIT = (0xA1E5, 0xA1E6)
OVEN_KANSI = range(6, 10)
KIRKAS_PALETTI = 0x60                   # paletti 5 paletista 2 laskien


def liikkuu(peli):
    return peli.lue("SporeSpawn_function") == osoite(peli, "Function_SporeSpawn_Moving")


def huoneeseen(vaikea):
    peli = aloita_kierros(1)
    peli.kirjoita("BR_Vaikea", vaikea)
    assert kulje(peli, "oikea")
    return peli


def lohkot(peli):
    """Huoneen kolme alinta lattiariviä: {(rivi, sarake): lohko}."""
    alku = peli.osoite("LevelData")
    return {(rivi, sarake): peli.lue(alku + 2 * (16 * rivi + sarake)) for rivi in (0x2C, 0x2D, 0x2E) for sarake in range(16)}


def etumerkilla(arvo):
    return arvo - 0x10000 if arvo & 0x8000 else arvo


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = huoneeseen(0)
        alussa = lohkot(peli)
        self.assertEqual(peli.lue("Enemy_health"), 960)
        for _ in range(1700):                                   # laskeutuminen, kuoren aukeaminen ja sulkeutuminen
            energia = peli.lue("Energy")
            peli.aja(1)
            self.assertIn(energia - peli.lue("Energy"), (0, 4, 12), "alkuperäinen vahinko on 4 tai 12")
            self.assertFalse(ammukset(peli, "V2_Ammus_Piikki"))
        self.assertEqual(lohkot(peli), alussa)
        self.assertEqual(etumerkilla(peli.lue("SporeSpawn_angleDelta")), 1)
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x0E), bytes(0x0E))


class Taistelu(unittest.TestCase):
    def setUp(self):
        self.peli = huoneeseen(1)

    def ruutu(self):
        """Yksi ruutu niin, ettei Samus kuole eikä lennä osumista."""
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("SamusInvincibilityTimer", 0x60)
        self.peli.aja(1)

    def kunnes(self, ehto, enintaan):
        self.peli.aja_kunnes(lambda: (self.ruutu(), ehto())[1], enintaan)

    def taisteluun(self):
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 1, 500)

    def test_laskeutuu_pimeassa_ja_hiljaisuudessa(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 1800)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 100)
        kirkas = sum(peli.lue_tavut(peli.osoite("Palettes") + 0x40 + KIRKAS_PALETTI, 0x20))
        self.assertGreater(kirkas, 0, "lattian piikit näkyvät pimeässäkin")
        pimeassa = taustan_kirkkaus(peli)
        self.taisteluun()
        self.ruutu()
        self.assertGreater(taustan_kirkkaus(peli), pimeassa)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5, 60)

    def test_aukeaminen_varoittaa_ja_laukaisee_viuhkan(self):
        peli = self.peli
        self.taisteluun()
        self.kunnes(lambda: peli.lue("V2_Pimea"), 600)
        varoitus = 0
        while not ammukset(peli, "V2_Ammus_Piikki"):
            self.ruutu()
            varoitus += 1
            self.assertLess(varoitus, 80)
        self.assertGreaterEqual(varoitus, 40)
        self.assertFalse(liikkuu(peli), "pomo pysähtyy, kun kuori on auki")
        piikit = ammukset(peli, "V2_Ammus_Piikki")
        self.assertGreaterEqual(len(piikit), 4)
        for piikki in piikit:
            vauhti = (etumerkilla(ammus(peli, piikki, "XVelocity")) ** 2 + etumerkilla(ammus(peli, piikki, "YVelocity")) ** 2) ** 0.5
            self.assertAlmostEqual(vauhti, 0x1C0, delta=4)
        self.kunnes(lambda: not ammukset(peli, "V2_Ammus_Piikki"), 200)

    def test_suunta_vaihtuu_tarinan_jalkeen(self):
        peli = self.peli
        self.taisteluun()
        self.ruutu()
        suunta = etumerkilla(peli.lue("SporeSpawn_angleDelta"))
        self.assertEqual(abs(suunta), 2)
        self.kunnes(lambda: peli.lue("V2_Tauko"), 260)
        kulma, tarina = peli.lue("SporeSpawn_angle"), 0
        while peli.lue("V2_Tauko"):
            self.assertEqual(peli.lue("SporeSpawn_angle"), kulma)
            self.ruutu()
            tarina += 1
        self.assertGreaterEqual(tarina, 18)
        self.ruutu()
        self.assertEqual(etumerkilla(peli.lue("SporeSpawn_angleDelta")), -suunta)

    def test_piikit_kasvavat_samuksen_alle_ja_katoavat(self):
        peli = self.peli
        alussa = lohkot(peli)
        self.taisteluun()
        self.kunnes(lambda: ammukset(peli, "V2_Ammus_Piikki"), 700)
        siirra(peli, 0x48, 0x2CB)                               # sarake 4
        self.kunnes(lambda: lohkot(peli) != alussa, 400)
        nuput = peli.ruutu
        self.assertFalse([lohko for lohko in lohkot(peli).values() if lohko in PIIKIT])
        self.kunnes(lambda: [lohko for lohko in lohkot(peli).values() if lohko in PIIKIT], 200)
        self.assertGreaterEqual(peli.ruutu - nuput, 60)
        self.assertEqual({paikka for paikka, lohko in lohkot(peli).items() if lohko in PIIKIT}, {(0x2E, 4), (0x2E, 5)})
        self.kunnes(lambda: lohkot(peli) == alussa, 400)

    def test_oven_kannella_ei_kasva_piikkeja(self):
        peli = self.peli
        self.taisteluun()
        kasvoi = False
        for _ in range(2200):
            siirra(peli, 0x80, 0x2CB)
            self.ruutu()
            paikat = {sarake for (_, sarake), lohko in lohkot(peli).items() if lohko in PIIKIT}
            self.assertFalse(paikat & set(OVEN_KANSI))
            kasvoi |= bool(paikat)
        self.assertTrue(kasvoi)

    def test_raivossa_itiot_hakeutuvat_samukseen(self):
        peli = self.peli
        self.taisteluun()
        peli.kirjoita("Enemy_health", 690)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 5)
        siirra(peli, 0x80, 0x2CB)
        self.kunnes(lambda: ammukset(peli, "EnemyProjectile_SporeSpawnSpores"), 600)
        itio = ammukset(peli, "EnemyProjectile_SporeSpawnSpores")[0]
        etaisyys = lambda: abs(ammus(peli, itio, "XPositions") - 0x80) + abs(ammus(peli, itio, "YPositions") - 0x2CB)
        alussa = etaisyys()
        for _ in range(110):
            if itio not in ammukset(peli, "EnemyProjectile_SporeSpawnSpores"):
                break                                           # osui jo Samukseen
            viimeksi = etaisyys()
            self.ruutu()
        self.assertLess(viimeksi, alussa / 2)

    def test_pomon_voi_voittaa_ja_huoneesta_paasee(self):
        peli = self.peli
        self.taisteluun()
        kaada(peli, SPORE_SPAWN)
        self.assertEqual(peli.lue("BR_Pomo"), 2)
        peli.aja(700)
        self.assertGreater(taustan_kirkkaus(peli), 0)
        self.assertEqual(peli.lue("MusicTrackIndex"), 5)
        self.assertFalse([lohko for lohko in lohkot(peli).values() if lohko in PIIKIT])
        peli.kirjoita("Energy", 1499)
        self.assertTrue(poistu(peli, SPORE_SPAWN))


if __name__ == "__main__":
    unittest.main()
