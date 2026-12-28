"""Vaikeutettu Spore Spawn: laskeutuminen pimeässä, myrkkypilvi ja raivon hakeutuvat itiöt."""
import math
import unittest

from kierros import SPORE_SPAWN, kaada, poistu, siirra
from v2apu import Pomotesti, ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

PILVEN_LAATAT = (0x2F70, 0x2F72, 0x2F74, 0x6F72)
TAYNNA = 255                            # suurin säde: koko huone
KUNTO, RAIVORAJA = 1200, 500
LATTIA = 0x2CB
KARJUNTA = 0x2C                         # ääniefektien kirjasto 2
ITION_NOPEUS = 0x140                    # raivossa enintään


def liikkuu(peli):
    return peli.lue("SporeSpawn_function") == osoite(peli, "Function_SporeSpawn_Moving")


def huoneeseen(vaikea):
    return pomohuoneeseen(SPORE_SPAWN, vaikea)


def pilvi(peli):
    """Kuvassa näkyvän pilven säde pikseleinä."""
    return peli.lue("V2_SS_Nakyva")


def keskus(peli):
    return peli.lue("V2_SS_PilviX"), peli.lue("V2_SS_PilviY")


def aseta_sade(peli, sade):
    peli.kirjoita("V2_SS_Pilvi", sade * 256)


def moykyt(peli):
    """Pilven reunan näkyvien möykkyjen paikat kuvassa. Vasemman reunan yli menevän paikka on negatiivinen."""
    oam, ylatavut = peli.lue_tavut("OAMLow", 512), peli.lue_tavut("OAMHigh", 32)
    return [(oam[n] - 256 * (ylatavut[n // 16] >> n // 4 % 4 * 2 & 1), oam[n + 1]) for n in range(0, 512, 4)
            if oam[n + 1] < 0xE0 and int.from_bytes(oam[n + 2:n + 4], "little") in PILVEN_LAATAT]


def juovien_kuorma(peli):
    """Eniten spritejä ja kahdeksan pikselin laattoja yhdellä kuvan juovalla."""
    oam, ylatavut = peli.lue_tavut("OAMLow", 512), peli.lue_tavut("OAMHigh", 32)
    spritet, laatat = [0] * 256, [0] * 256
    for n in range(128):
        bitit = ylatavut[n // 4] >> n % 4 * 2
        koko, x = 16 if bitit & 2 else 8, oam[4 * n] - 256 * (bitit & 1)
        nakyvia = sum(-8 < x + 8 * i < 256 for i in range(koko // 8))
        for juova in range(oam[4 * n + 1], oam[4 * n + 1] + koko):
            spritet[juova % 256] += nakyvia > 0
            laatat[juova % 256] += nakyvia
    return max(spritet[:224]), max(laatat[:224])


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


class Taistelu(Pomotesti):
    def setUp(self):
        self.peli = huoneeseen(1)

    def kunnes(self, ehto, enintaan):
        self.peli.aja_kunnes(lambda: (self.ruutu(), ehto())[1], enintaan)

    def taisteluun(self):
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 1, 500)

    def auki(self):
        """Kuori on juuri auennut, ja pilvi alkaa levitä."""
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
        self.assertEqual(peli.lue("Enemy_health"), KUNTO)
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
        self.kunnes(lambda: pilvi(peli), 10)
        x, y = keskus(peli)
        self.assertEqual((x, y), (peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")), "pilvi alkaa ytimestä")
        self.assertLess(pilvi(peli), 10)

    def test_pilvi_leviaa_ytimesta_ja_kuori_pysyy_auki(self):
        peli = self.peli
        self.auki()
        kunto, hitaita, laskuri, edellinen = peli.lue("Enemy_health"), 0, peli.lue("NMI_FrameCounter"), 0
        ydin = peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition")
        tavoitti = {}
        for ruutu in range(700):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1, *(("x",) if ruutu % 8 < 4 else ()))     # ammukset kuormittavat peliä
            nyt = peli.lue("NMI_FrameCounter")
            hitaita += nyt == laskuri
            laskuri = nyt
            self.assertGreaterEqual(pilvi(peli), edellinen)
            edellinen = pilvi(peli)
            for sade in (90, 230):
                if edellinen >= sade:
                    tavoitti.setdefault(sade, ruutu)
            self.assertFalse(liikkuu(peli))
            self.assertEqual(keskus(peli), ydin)
            for x, y in moykyt(peli) if edellinen > 20 else ():
                etaisyys = math.dist((x + 8, y + 9 + peli.lue("Layer1YPosition")), ydin)
                self.assertLess(abs(etaisyys - edellinen), 9, "möykyt ovat pilven reunalla")
        self.assertEqual((edellinen, peli.lue("Enemy_health")), (TAYNNA, kunto))
        self.assertLessEqual(hitaita, 3)
        self.assertIn(tavoitti[90], range(110, 160), "lattialla seisova ehtii reagoida noin 2 sekuntia")
        self.assertIn(tavoitti[230], range(270, 370))

    def test_vahinko_tulee_juuri_silta_alueelta_jonka_kuva_nayttaa(self):
        """Samus viedään eri suuntiin ytimestä juuri reunan sisä- ja ulkopuolelle."""
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) >= 40, 200)
        x, y = keskus(peli)
        alku, tutkittu = peli.tallenna(), 0
        for kulma in range(0, 360, 30):
            for sade in (60, 100, 150):
                dx, dy = math.cos(math.radians(kulma)), math.sin(math.radians(kulma))
                for ero, sisalla in ((-14, True), (14, False)):
                    sx, sy = round(x + (sade + ero) * dx), round(y + (sade + ero) * dy)
                    if not (0x20 < sx < 0xE0 and 0x238 < sy < 0x2C8):
                        continue
                    tutkittu += 1
                    peli.lataa(alku)
                    peli.kirjoita("Energy", 1000)
                    peli.kirjoita("SubUnitEnergy", 0)
                    for _ in range(25):
                        aseta_sade(peli, sade)
                        peli.kirjoita("SamusXPosition", sx)
                        peli.kirjoita("SamusYPosition", sy)
                        peli.kirjoita("SamusInvincibilityTimer", 0x60)
                        peli.aja(1)
                    self.assertEqual(peli.lue("Energy") < 1000, sisalla, (kulma, sade, ero))
        self.assertGreater(tutkittu, 20)

    def kuva_sateella(self, alku, sade):
        """Kuva samasta hetkestä, kun pilvi on annetun kokoinen."""
        self.peli.lataa(alku)
        for _ in range(12):
            aseta_sade(self.peli, sade)
            self.ruutu()
        return self.peli.kuva().convert("RGB")

    def test_kuvassa_varjaytyy_juuri_pilven_ympyra(self):
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) >= 10, 60)
        alku, (x, y) = peli.tallenna(), keskus(peli)
        y -= peli.lue("Layer1YPosition")
        ilman = self.kuva_sateella(alku, 4)
        for sade in (30, 50, 75, 110, 160):
            kuva, sisalla, muuttui = self.kuva_sateella(alku, sade), 0, 0
            for px in range(0, 256, 2):
                for py in range(0, 224, 2):
                    etaisyys, sama = math.dist((px, py), (x, y)), kuva.getpixel((px, py)) == ilman.getpixel((px, py))
                    if etaisyys > sade + 14 or py < 31:
                        self.assertTrue(sama, ("ulkopuoli ja HUD eivät muutu", sade, px, py))
                    elif etaisyys < sade - 6 and py > 64 and abs(px - x) > 50:
                        sisalla += 1                            # pomon sivulla ja katon varren alla näkyy huoneen tausta
                        muuttui += not sama
            self.assertGreaterEqual(muuttui, sisalla * 0.97, sade)

    def test_pilvi_ei_vie_pomosta_paloja(self):
        """Konsoli piirtää juovalle enintään 32 spriteä ja 34 laattaa. Liian tiheät möykyt jättäisivät pomoon aukkoja."""
        peli = self.peli
        self.taisteluun()
        alku = peli.tallenna()
        for odotus in (0, 120, 205, 300):                       # pomo aukeaa eri paikoissa
            peli.lataa(alku)
            for _ in range(odotus):
                self.ruutu()
            peli.kirjoita("Enemy_instTimer", 2)
            self.kunnes(lambda: pilvi(peli), 200)
            while pilvi(peli) < 120:
                self.ruutu()
                spriteja, laattoja = juovien_kuorma(peli)
                self.assertLessEqual(spriteja, 32, (odotus, pilvi(peli)))
                self.assertLessEqual(laattoja, 34, (odotus, pilvi(peli)))

    def test_energia_laskee_15_sekunnissa(self):
        peli = self.peli
        self.auki()
        siirra(peli, 0x35, LATTIA)
        self.kunnes(lambda: pilvi(peli) == TAYNNA, 500)
        peli.kirjoita("Energy", 1000)
        for _ in range(160):
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            peli.aja(1)
        self.assertAlmostEqual(1000 - peli.lue("Energy"), 40, delta=1)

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
        self.assertIn(ruutuja, range(120, 200), "pilvi haihtuu muutamassa sekunnissa")
        self.assertEqual(moykyt(peli), [])
        for _ in range(300):
            self.ruutu()
            self.assertEqual(pilvi(peli), 0, "pilvi ei palaa, kun kuori on kiinni")

    def test_haihtuvan_pilven_reuna_on_ehja_kun_pomo_on_lahtenyt(self):
        """Kuoren taakse jääviä möykkyjä ei piirretä, mutta osuman jälkeen kuori ei ole enää niiden edessä."""
        peli = self.peli
        self.auki()
        self.kunnes(lambda: pilvi(peli) >= 110, 300)
        self.osu()
        tutkittu = 0
        while pilvi(peli) > 24:
            self.ruutu()
            (x, y), sade = keskus(peli), pilvi(peli)
            if not 24 <= sade <= 60 or math.dist((x, y), (peli.lue("Enemy_XPosition"), peli.lue("Enemy_YPosition"))) < 24:
                continue
            tutkittu += 1
            y -= peli.lue("Layer1YPosition")
            kulmat = [math.degrees(math.atan2(my + 9 - y, mx + 8 - x)) for mx, my in moykyt(peli)]
            kulmat = sorted([0, 180] + [k for k in kulmat if 0 < k < 180])      # yläreuna voi jäädä HUDin alle
            aukko = max(b - a for a, b in zip(kulmat, kulmat[1:]))
            self.assertLess(aukko, 32, (sade, "aukko pilven reunassa"))
            spriteja, laattoja = juovien_kuorma(peli)
            self.assertLessEqual(spriteja, 32, sade)
            self.assertLessEqual(laattoja, 34, sade)
        self.assertGreater(tutkittu, 10)

    def test_ladattu_laukaus_sulkee_kuoren(self):
        """Ohjusten loputtua kuoren saa kiinni säteellä. Lataamaton laukaus ei tehoa, kuten ei tavallisestikaan."""
        peli = self.peli
        self.auki()
        peli.kirjoita("Missiles", 0)
        kunto = peli.lue("Enemy_health")
        for ladattu in (False, True):
            for n in range(130):
                peli.kirjoita("Energy", 1499)
                peli.kirjoita("SamusInvincibilityTimer", 0x60)
                peli.aja(1, *(("x",) if n < (90 if ladattu else 2) else ()))
                for ammus_ in range(0, 10, 2):
                    if peli.lue(peli.osoite("SamusProjectile_Types") + ammus_) and (n >= 90 or not ladattu):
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
        self.kunnes(lambda: pilvi(peli) >= 70, 300)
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
        peli.kirjoita("Enemy_health", RAIVORAJA - 10)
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

    def test_raivossa_itio_kiihtyy_samusta_kohti_huippunopeuteen(self):
        peli = self.peli
        self.taisteluun()
        peli.kirjoita("Enemy_health", RAIVORAJA - 10)
        self.kunnes(lambda: peli.lue("V2_Vaihe") == 2, 5)
        siirra(peli, 0x80, LATTIA)
        self.kunnes(lambda: ammukset(peli, "EnemyProjectile_SporeSpawnSpores"), 600)
        itio, alussa = ammukset(peli, "EnemyProjectile_SporeSpawnSpores")[0], peli.tallenna()
        for x in (0x20, 0xE0):
            with self.subTest(x=x):
                peli.lataa(alussa)
                for _ in range(80):                             # kaukana sivulla ja alhaalla: nopeus ehtii kattoon
                    peli.kirjoita(peli.osoite("EnemyProjectile_XPositions") + 2 * itio, 0x80)
                    peli.kirjoita(peli.osoite("EnemyProjectile_YPositions") + 2 * itio, 0x240)
                    siirra(peli, x, LATTIA)
                    self.ruutu()
                self.assertEqual(etumerkilla(ammus(peli, itio, "XVelocity")), ITION_NOPEUS if x > 0x80 else -ITION_NOPEUS)
                self.assertEqual(etumerkilla(ammus(peli, itio, "YVelocity")), ITION_NOPEUS)

    def test_taistelu_ja_raivo_alkavat_karjunnalla(self):
        peli = self.peli
        kuultu = set()
        while peli.lue("V2_Vaihe") == 0:
            kuultu = self.aanet(2, 1)
        self.assertIn(KARJUNTA, kuultu)
        self.aanet(2, 30)
        peli.kirjoita("Enemy_health", RAIVORAJA - 10)
        self.assertIn(KARJUNTA, self.aanet(2, 5))
        self.assertEqual(peli.lue("V2_Vaihe"), 2)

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
