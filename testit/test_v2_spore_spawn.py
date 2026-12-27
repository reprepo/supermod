"""Vaikeutettu Spore Spawn: laskeutuminen pimeässä, myrkkypilvi ja raivon hakeutuvat itiöt."""
import unittest

from kierros import SPORE_SPAWN, kaada, poistu, siirra
from v2apu import ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

PILVEN_LAATAT = (0x2F70, 0x2F72, 0x2F74, 0x6F70, 0x6F72, 0x6F74)
PILVEN_HUIPPU = 0x220
TAYNNA = 208
LATTIA = 0x2CB


def liikkuu(peli):
    return peli.lue("SporeSpawn_function") == osoite(peli, "Function_SporeSpawn_Moving")


def huoneeseen(vaikea):
    return pomohuoneeseen(SPORE_SPAWN, vaikea)


def pilvi(peli):
    return peli.lue("V2_SS_Pilvi") >> 8


def moykyt(peli):
    """Pilven reunan näkyvien möykkyjen paikat kuvassa."""
    oam = peli.lue_tavut("OAMLow", 512)
    return [(oam[n], oam[n + 1]) for n in range(0, 512, 4)
            if oam[n + 1] < 0xE0 and int.from_bytes(oam[n + 2:n + 4], "little") in PILVEN_LAATAT]


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = huoneeseen(0)
        self.assertEqual(peli.lue("Enemy_health"), 960)
        auki, aukeamisia = 0, []
        for _ in range(1700):                                   # laskeutuminen, kuoren aukeaminen ja sulkeutuminen
            energia = peli.lue("Energy")
            peli.aja(1)
            self.assertIn(energia - peli.lue("Energy"), (0, 4, 12), "alkuperäinen vahinko on 4 tai 12")
            self.assertEqual(moykyt(peli), [])
            if peli.lue("Enemy_YPosition") >= 0x240 and not liikkuu(peli):
                auki += 1
            elif auki:
                aukeamisia.append(auki)
                auki = 0
        self.assertTrue(aukeamisia and aukeamisia[-1] < 260, "kuori sulkeutuu itsestään")
        self.assertEqual(etumerkilla(peli.lue("SporeSpawn_angleDelta")), 1)
        self.assertEqual(peli.lue_tavut("V2_Pimea", 0x0E), bytes(0x0E))
        self.assertEqual(peli.lue_tavut(peli.osoite("V2_SS_Pilvi"), 0x60), bytes(0x60))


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

    def auki(self):
        """Kuori on juuri auennut, ja pilvi alkaa laskeutua."""
        self.taisteluun()
        self.ruutu()
        self.peli.kirjoita("Enemy_instTimer", 120)              # lyhentää odotusta
        self.kunnes(lambda: not liikkuu(self.peli), 200)

    def osu(self):
        """Yksi ohjus osuu ytimeen."""
        peli = self.peli
        kunto = peli.lue("Enemy_health")
        self.kunnes(lambda: peli.lue("Enemy_invincibilityTimer") == 0, 60)
        peli.kirjoita("SelectedHUDItem", 1)
        for n in range(200):
            peli.kirjoita("Energy", 1499)
            peli.aja(1, *(("x",) if n % 12 < 3 else ()))
            if peli.lue("Enemy_health") < kunto:
                return
            for ammus_ in range(0, 10, 2):
                if peli.lue(peli.osoite("SamusProjectile_Types") + ammus_):
                    for suunta in "XY":
                        peli.kirjoita(peli.osoite(f"SamusProjectile_{suunta}Positions") + ammus_, peli.lue(f"Enemy_{suunta}Position"))
        self.fail("ohjus ei osunut")

    def test_laskeutuu_pimeassa_ja_hiljaisuudessa(self):
        peli = self.peli
        self.assertEqual(peli.lue("Enemy_health"), 1800)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 0, 100)
        pimeassa = taustan_kirkkaus(peli)
        self.taisteluun()
        self.ruutu()
        self.assertGreater(taustan_kirkkaus(peli), pimeassa)
        self.kunnes(lambda: peli.lue("MusicTrackIndex") == 5, 60)

    def test_aukeaminen_varoittaa_pilvesta(self):
        peli = self.peli
        self.taisteluun()
        kiinni = 0
        while not peli.lue("V2_Pimea"):
            self.ruutu()
            kiinni += 1
            self.assertEqual(pilvi(peli), 0)
            self.assertLess(kiinni, 900)
        self.assertGreater(kiinni, 700, "kuori on kiinni yhtä kauan kuin tavallisesti")
        varoitus = 0
        while not peli.lue("V2_SS_Pilvi"):
            self.ruutu()
            varoitus += 1
            self.assertLess(varoitus, 80)
        self.assertGreaterEqual(varoitus, 40)
        self.assertEqual(moykyt(peli), [])

    def test_pilvi_tayttaa_huoneen_ja_kuori_pysyy_auki(self):
        peli = self.peli
        self.auki()
        kunto, hitaita, laskuri, edellinen, nahty = peli.lue("Enemy_health"), 0, peli.lue("NMI_FrameCounter"), 0, set()
        for _ in range(900):
            self.ruutu()
            nyt = peli.lue("NMI_FrameCounter")
            hitaita += nyt == laskuri
            laskuri = nyt
            self.assertGreaterEqual(pilvi(peli), edellinen)
            edellinen = pilvi(peli)
            self.assertFalse(liikkuu(peli))
            reuna = PILVEN_HUIPPU + edellinen - peli.lue("Layer1YPosition")
            if 50 < reuna < 210:                                # möykyt kulkevat reunan mukana koko kuvan leveydellä
                self.assertGreaterEqual(len(moykyt(peli)), 16)
                self.assertTrue(all(abs(y + 8 - reuna) < 16 for _, y in moykyt(peli)))
                nahty.add(reuna)
        self.assertGreater(len(nahty), 90)
        self.assertEqual((edellinen, moykyt(peli), peli.lue("Enemy_health")), (TAYNNA, [], kunto))
        self.assertLessEqual(hitaita, 3)

    def test_pilvi_nakyy_vihreana_reunansa_ylapuolella(self):
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) == 90, 300)
        reuna = PILVEN_HUIPPU + 90 - peli.lue("Layer1YPosition")
        kuva = peli.kuva().convert("RGB")
        vihreys = lambda rivit: sum(kuva.getpixel((x, y))[1] for y in rivit for x in range(40, 80)) / (40 * len(rivit))
        self.assertGreater(vihreys(range(40, reuna - 40)), vihreys(range(reuna + 16, reuna + 40)) + 40)
        self.assertEqual(kuva.getpixel((160, 4)), (0, 0, 0), "HUD ei värjäydy")

    def test_energia_laskee_vain_pilvessa(self):
        peli = self.peli
        self.auki()
        siirra(peli, 0x35, LATTIA)
        for korkeus, pilvessa in ((120, False), (TAYNNA, True)):
            self.kunnes(lambda: pilvi(peli) >= korkeus, 500)
            alku = peli.tallenna()
            peli.kirjoita("Energy", 1000)
            for _ in range(160):
                peli.kirjoita("SamusInvincibilityTimer", 0x60)
                peli.kirjoita("V2_SS_Pilvi", korkeus * 256)
                peli.aja(1)
            self.assertAlmostEqual(1000 - peli.lue("Energy"), 20 if pilvessa else 0, delta=1)
            peli.lataa(alku)

    def test_osuma_sulkee_kuoren_ja_pilvi_haihtuu(self):
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) == TAYNNA, 500)
        self.osu()
        self.assertTrue(liikkuu(peli), "kuori sulkeutuu osumasta")
        self.ruutu()                                            # osuman jälkeen pomon oma toiminto ei aja joka ruudulla
        ruutuja, edellinen = 0, peli.lue("V2_SS_Pilvi")
        while edellinen:
            self.ruutu()
            ruutuja += 1
            self.assertLessEqual(peli.lue("V2_SS_Pilvi"), edellinen)
            edellinen = peli.lue("V2_SS_Pilvi")
        self.assertIn(ruutuja, range(90, 240), "pilvi haihtuu muutamassa sekunnissa")
        self.assertEqual(moykyt(peli), [])
        for _ in range(300):
            self.ruutu()
            self.assertEqual(pilvi(peli), 0, "pilvi ei palaa, kun kuori on kiinni")

    def test_ladattu_laukaus_sulkee_kuoren(self):
        """Ohjusten loputtua kuoren saa kiinni säteellä. Lataamaton laukaus ei tehoa, kuten ei tavallisestikaan."""
        peli = self.peli
        self.auki()
        peli.kirjoita("Missiles", 0)
        kunto = peli.lue("Enemy_health")
        for ladattu in (False, True):
            for n in range(130):
                peli.kirjoita("Energy", 1499)
                peli.aja(1, *(("x",) if n < (90 if ladattu else 2) else ()))
                for ammus_ in range(0, 10, 2):
                    if peli.lue(peli.osoite("SamusProjectile_Types") + ammus_) and (n > 90 or not ladattu):
                        for suunta in "XY":
                            peli.kirjoita(peli.osoite(f"SamusProjectile_{suunta}Positions") + ammus_,
                                          peli.lue(f"Enemy_{suunta}Position"))
            self.assertEqual((liikkuu(peli), peli.lue("Enemy_health") < kunto), (ladattu, ladattu))

    def test_samus_voi_kuolla_pilveen(self):
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) == TAYNNA, 500)
        peli.kirjoita("Energy", 5)
        peli.kirjoita("ReserveEnergy", 0)
        for _ in range(60):
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1)
        self.assertEqual(peli.lue("Energy"), 0)
        peli.aja_kunnes(lambda: peli.lue("GameState") == 0x1A, 1200)

    def test_tauko_ei_sotke_pilvea(self):
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) == 90, 300)
        laatat = peli.vram()[2 * 0x7700:2 * 0x7760]
        self.assertTrue(any(laatat))
        peli.aja(1, "start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.aja(20, "start")
        peli.aja_pelitilaan(0x08)
        for _ in range(20):
            self.ruutu()
        self.assertGreaterEqual(len(moykyt(peli)), 16)
        self.assertEqual(peli.vram()[2 * 0x7700:2 * 0x7760], laatat, "tauko ei vie pilven laattoja")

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

    def voita(self):
        peli = self.peli
        kaada(peli, SPORE_SPAWN)
        self.assertEqual(peli.lue("BR_Pomo"), 2)
        peli.kirjoita("Energy", 1499)
        peli.aja(700)
        self.assertEqual((peli.lue("V2_SS_Pilvi"), moykyt(peli)), (0, []))
        self.assertGreater(taustan_kirkkaus(peli), 0)
        self.assertEqual(peli.lue("MusicTrackIndex"), 5)
        self.assertTrue(poistu(peli, SPORE_SPAWN))
        self.assertEqual(moykyt(peli), [])

    def test_voitto_ja_poistuminen_huoneesta(self):
        self.taisteluun()
        self.voita()

    def test_voitto_pilven_keskella(self):
        self.auki()
        self.kunnes(lambda: pilvi(self.peli) == TAYNNA, 500)
        self.voita()


if __name__ == "__main__":
    unittest.main()
