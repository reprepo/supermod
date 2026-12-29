"""Varjo-Samuksen taistelu (src/varjo/): voitto, kuolema, hyökkäykset, aseen valinta ja vahingot NORMALissa ja HARDissa."""
import unittest

from kierros import huone, odota_ohjaus
from varjoapu import (ALKU, ENERGIA, HYPPY, JUOKSU, KUOLEMA, OHJUS, PALLO, PALUU, PEILI, POMMI, RAIVOON, SADE, SARJA, SUPER, SYOKSY,
                      VALMIS, VAROITUS, Varjotaistelu)

HYOKKAYKSET = {JUOKSU, HYPPY, SARJA, PALLO, SYOKSY}
RAIVO_RAJA = 7000                       # !VS_RaivoRaja
HAAVOITTUMATON = 60000
PEILIN_VIIVE = 15                      # !VS_PeiliViive_N ja yksi ruutu: varjo liikkuu ennen Samusta


def ammu_varjo(taistelu, enintaan=1200):
    """Samus kääntyy varjoa kohti ja ampuu, kunnes varjo kuolee."""
    peli = taistelu.peli
    for n in range(enintaan):
        if taistelu.tila >= KUOLEMA:
            return
        suunta = "oikea" if peli.lue("Varjo_X") > peli.lue("SamusXPosition") else "vasen"
        peli.aja(1, *((suunta,) if n % 16 < 2 else ("x",) if n % 16 < 8 else ()))
    raise TimeoutError(f"Varjo ei kuollut: tila {taistelu.tila}, kunto {taistelu.kunto}")


class Voitto(unittest.TestCase):
    def voita(self, vaikea):
        taistelu = Varjotaistelu(vaikea)
        peli = taistelu.peli
        taistelu.odota(PEILI)
        self.assertEqual(taistelu.kunto, 16000 if vaikea else 10000)
        peli.kirjoita("SamusInvincibilityTimer", HAAVOITTUMATON)
        if vaikea:
            taistelu.kunto = RAIVO_RAJA + 40
            while taistelu.tila != RAIVOON:
                ammu_varjo_kerran(taistelu)
            tilat = set()
            for _ in range(900):
                peli.aja(1)
                tilat.add(taistelu.tila)
            self.assertFalse(tilat & {PEILI, PALUU}, "raivossa varjo ei enää palaa peilikuvaksi")
            self.assertEqual(peli.lue("Varjo_Peili"), 0)
        for nimi in ("Missiles", "SuperMissiles", "PowerBombs", "ReserveEnergy"):
            peli.kirjoita(nimi, 1)
        peli.kirjoita("Energy", 700)
        taistelu.kunto = 100
        ammu_varjo(taistelu)
        taistelu.odota(VALMIS)
        self.assertEqual([peli.lue(nimi) for nimi in ("Energy", "Missiles", "SuperMissiles", "PowerBombs")], [ENERGIA, 230, 50, 50])
        self.assertEqual(peli.lue("ReserveEnergy"), peli.lue("MaxReserveEnergy"))
        self.assertEqual(peli.lue("VS_Voitettu"), 1)
        self.assertEqual(peli.lue("BR_KelloKay"), 0, "kello ei käy varjon huoneessa")
        tavoite = huone(peli, "RoomHeader_MotherBrain")
        for n in range(900):
            if peli.lue("RoomPointer") == tavoite and peli.lue("GameState") == 8:
                break
            peli.aja(1, "oikea", *(("x",) if n % 30 < 6 else ()))
        self.assertEqual(peli.lue("RoomPointer"), tavoite, "voitto avaa oven Mother Brainiin")
        self.assertEqual((peli.lue("BR_Pomo"), peli.lue("BR_KelloKay"), peli.lue("BR_Vaikea")), (9, 1, vaikea))

    def test_normal(self):
        self.voita(0)

    def test_hard(self):
        self.voita(1)


def ammu_varjo_kerran(taistelu):
    peli = taistelu.peli
    suunta = "oikea" if peli.lue("Varjo_X") > peli.lue("SamusXPosition") else "vasen"
    peli.aja(2, suunta)
    peli.aja(6, "x")
    peli.aja(8)


class Kuolema(unittest.TestCase):
    def kuole(self, vaikea):
        """Samus seisoo paikallaan, ja varjo tappaa hänet omilla hyökkäyksillään."""
        taistelu = Varjotaistelu(vaikea)
        peli = taistelu.peli
        taistelu.odota(PEILI)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 60)
        peli.aja_pelitilaan(0x13, enintaan=2400)
        peli.aja_pelitilaan(0x1A)
        peli.aja_pelitilaan(8, enintaan=3000, hakkaa=("a",))
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Aloitus"))
        self.assertEqual((peli.lue("BR_Pomo"), peli.lue("BR_Tila"), peli.lue("BR_Vaikea"), peli.lue("VS_Voitettu")), (0, 1, vaikea, 0))

    def test_yhtaaikainen_kuolema_ei_ole_voitto(self):
        for vaikea in (0, 1):
            taistelu = Varjotaistelu(vaikea)
            peli = taistelu.peli
            taistelu.odota(PEILI)
            peli.kirjoita("ReserveEnergy", 0)
            peli.kirjoita("Energy", 0)
            taistelu.kunto = 0
            peli.aja_pelitilaan(0x1A)
            self.assertEqual(peli.lue("VS_Voitettu"), 0)
            self.assertNotEqual(peli.lue(0x70133C) ^ 0xFFFF, peli.lue(0x70133E), "pukua ei saa")

    def test_voiton_jalkeen_uudella_kierroksella_ovi_on_kiinni(self):
        taistelu = Varjotaistelu(0)
        peli = taistelu.peli
        taistelu.odota(PEILI)
        taistelu.kunto = 0
        taistelu.odota(VALMIS)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x1A)
        peli.aja_pelitilaan(8, enintaan=3000, hakkaa=("a",))
        odota_ohjaus(peli)
        peli.kirjoita("BR_Pomo", 9)
        taistelu.tule_huoneeseen()
        taistelu.odota(PEILI)
        for n in range(400):
            peli.kirjoita("SamusInvincibilityTimer", 1000)
            peli.aja(1, "oikea", *(("x",) if n % 30 < 6 else ()))
        self.assertEqual((peli.lue("RoomPointer"), peli.lue("GameState")), (huone(peli, "Huone_Varjo"), 8))

    def test_normal(self):
        self.kuole(0)

    def test_hard(self):
        self.kuole(1)


class Hyokkaykset(unittest.TestCase):
    def seuraa(self, vaikea, ruutuja, kunto=None):
        """Palauttaa tilat ja tarkistaa joka ruudulla, että varjo on huoneessa eikä peli jää jumiin yhteen tilaan."""
        taistelu = Varjotaistelu(vaikea)
        peli = taistelu.peli
        taistelu.odota(PEILI)
        if kunto:
            taistelu.kunto = kunto
        tilat, sama = [], 0
        for n in range(ruutuja):
            peli.kirjoita("SamusInvincibilityTimer", 1000)
            peli.aja(1, *(("oikea",) if n % 500 < 200 else ("vasen",) if n % 500 < 400 else ()))
            tila = taistelu.tila
            sama = sama + 1 if tilat and tilat[-1] == tila else 0
            if not sama:
                tilat.append(tila)
            self.assertLess(sama, 700, f"jumissa tilassa {tila}")
            if tila in HYOKKAYKSET | {VAROITUS}:
                x, y = peli.lue("Varjo_X"), peli.lue("Varjo_Y")
                self.assertTrue(16 <= x <= 240 and 50 <= y <= 192, f"varjo on kohdassa {x}, {y} tilassa {tila}")
        return tilat

    def test_normal_palaa_peilikuvaksi_joka_hyokkayksen_jalkeen(self):
        tilat = self.seuraa(0, 3600)
        self.assertGreaterEqual(len(set(tilat) & HYOKKAYKSET), 2)
        self.assertNotIn(SYOKSY, tilat)
        for ennen, jalkeen in zip(tilat, tilat[1:]):
            self.assertIn((ennen, jalkeen), {(PEILI, VAROITUS), (PALUU, PEILI), (PALUU, VAROITUS)} | {(VAROITUS, h) for h in HYOKKAYKSET}
                          | {(h, PALUU) for h in HYOKKAYKSET})

    def test_hard_ilman_raivoa(self):
        tilat = self.seuraa(1, 3000)
        self.assertIn(PEILI, tilat)
        self.assertNotIn(SYOKSY, tilat)

    def test_hardin_raivossa_varjo_syoksyy_eika_peilaa(self):
        tilat = self.seuraa(1, 3600, RAIVO_RAJA - 1)
        self.assertIn(RAIVOON, tilat)
        tilat = tilat[tilat.index(RAIVOON):]
        self.assertIn(SYOKSY, tilat)
        self.assertFalse({PEILI, PALUU} & set(tilat))

    def test_normalissa_ei_ole_raivoa(self):
        self.assertNotIn(RAIVOON, self.seuraa(0, 700, 500))


class Vaisto(unittest.TestCase):
    def laukaus(self, vaikea):
        """Samus ampuu kerran peilikuvaa kaukaa. Palauttaa varjon tilat, menetetyn kunnon ja korkeimman kohdan."""
        taistelu = Varjotaistelu(vaikea)
        peli = taistelu.peli
        taistelu.odota(PEILI)
        peli.kirjoita("SamusInvincibilityTimer", HAAVOITTUMATON)
        peli.aja(50)
        tilat, kunto, korkein = set(), taistelu.kunto, peli.lue("Varjo_Y")
        for n in range(45):
            peli.aja(1, *(("x",) if n < 4 else ()))
            tilat.add(taistelu.tila)
            korkein = min(korkein, peli.lue("Varjo_Y"))
        return tilat, kunto - taistelu.kunto, korkein

    def test_normalin_peilikuva_hyppaa_laukauksen_yli_ja_hyokkaa(self):
        tilat, vahinko, korkein = self.laukaus(0)
        self.assertEqual((tilat, vahinko), ({PEILI, VAROITUS}, 0))
        self.assertLess(korkein, 130)

    def test_hardin_peilikuva_ei_vaista(self):
        tilat, vahinko, _ = self.laukaus(1)
        self.assertEqual((tilat, vahinko), ({PEILI}, 150))

    def test_paikallaan_ampuminen_ei_voita_nopeasti(self):
        """Samus seisoo, kääntyy varjoa kohti ja ampuu superohjuksia. Ennen väistöä tämä voitti 19 sekunnissa yhdellä hyökkäyksellä."""
        taistelu = Varjotaistelu(0, {SUPER: 5000})
        peli = taistelu.peli
        peli.paina("select")
        peli.paina("select")
        self.assertEqual(peli.lue("SelectedHUDItem"), 2)
        hyokkayksia, edellinen, vahinko, energia = 0, None, 0, ENERGIA
        for n in range(30 * 60):
            suunta = "oikea" if peli.lue("Varjo_X") > peli.lue("SamusXPosition") else "vasen"
            peli.aja(1, *((suunta,) if n % 30 < 2 else ("x",) if n % 14 < 3 else ()))
            hyokkayksia += taistelu.tila == VAROITUS != edellinen
            edellinen = taistelu.tila
            vahinko += max(0, energia - peli.lue("Energy"))
            peli.kirjoita("Energy", ENERGIA)
        self.assertLess(taistelu.tila, KUOLEMA)
        self.assertGreaterEqual(hyokkayksia, 4)
        self.assertGreater(vahinko, 300)


class Keskella(unittest.TestCase):
    def test_keskella_seisova_ei_ole_turvassa(self):
        """Varjo ei voi palata peilikuvaksi Samuksen päälle, joten se hyökkää seinän vierestä."""
        for vaikea in (0, 1):
            for x, seinalla in ((0x78, 0xC0), (0x88, 0x40)):
                with self.subTest(vaikea=vaikea, x=x):
                    taistelu = Varjotaistelu(vaikea)
                    peli = taistelu.peli
                    taistelu.odota(PEILI)
                    hyokkayksia = 0
                    for _ in range(3):
                        while taistelu.tila != PALUU:
                            self.pysy(taistelu, x)
                        ruutuja = 0
                        while taistelu.tila == PALUU:
                            self.pysy(taistelu, x)
                            ruutuja += 1
                            self.assertLess(ruutuja, 120, "varjo odottaa loputtomiin")
                        self.assertEqual(taistelu.tila, VAROITUS)
                        self.assertLess(abs(peli.lue("Varjo_X") - seinalla), 4)
                        self.assertEqual((peli.lue("Varjo_Peili"), peli.lue("Varjo_Nakyy")), (0, 1))
                        hyokkayksia += 1
                    self.assertEqual(hyokkayksia, 3)

    def test_paluu_ei_katoa_eika_teleporttaa(self):
        """Hyökkäyksen jälkeen varjo siirtyy näkyvästi takaisin peilikuvaan ilman katoamista, teleporttausta tai yhden ruudun väärää asentoa."""
        for vaikea in (0, 1):
            with self.subTest(vaikea=vaikea):
                taistelu = Varjotaistelu(vaikea)
                peli = taistelu.peli
                taistelu.odota(PEILI)
                paluita = 0
                for _ in range(2):
                    while taistelu.tila != PALUU:
                        peli.kirjoita("SamusInvincibilityTimer", 60)
                        peli.kirjoita("Energy", ENERGIA)
                        peli.aja(1, "vasen")
                    edellinen = (peli.lue("Varjo_X"), peli.lue("Varjo_Y"))
                    ruutuja = 0
                    while taistelu.tila == PALUU:
                        peli.kirjoita("SamusInvincibilityTimer", 60)
                        peli.kirjoita("Energy", ENERGIA)
                        peli.aja(1, "vasen")
                        nyt = (peli.lue("Varjo_X"), peli.lue("Varjo_Y"))
                        self.assertEqual(peli.lue("Varjo_Nakyy"), 1, "varjo ei katoa paluussa")
                        self.assertLessEqual(abs(nyt[0] - edellinen[0]), 6, f"x hyppäsi {edellinen} -> {nyt}")
                        self.assertLessEqual(abs(nyt[1] - edellinen[1]), 12, f"y hyppäsi {edellinen} -> {nyt}")
                        edellinen = nyt
                        ruutuja += 1
                        self.assertLess(ruutuja, 120, "paluu jäi jumiin")
                    self.assertEqual(taistelu.tila, PEILI)
                    self.assertEqual(peli.lue("Varjo_Nakyy"), 1)
                    if not vaikea:
                        self.assertEqual(peli.lue("Varjo_Asento"), peli.lue("Pose"), "ensimmäisellä peiliruudulla oikea asento")
                    paluita += 1
                self.assertEqual(paluita, 2)

    def test_varoitus_ei_vilauta_vanhaa_asentoa(self):
        """Siirtymä peilikuvasta varoitukseen vaihtaa heti kyykkyyn/putoamiseen eikä käännä peiliasentoa väärin päin."""
        for vaikea in (0, 1):
            with self.subTest(vaikea=vaikea):
                taistelu = Varjotaistelu(vaikea)
                peli = taistelu.peli
                taistelu.odota(PEILI)
                while taistelu.tila == PEILI:
                    peli.kirjoita("SamusInvincibilityTimer", 60)
                    peli.aja(1, "oikea")
                self.assertEqual(taistelu.tila, VAROITUS)
                self.assertIn(peli.lue("Varjo_Asento"), (0x27, 0x28, 0x29, 0x2A))
                self.assertEqual(peli.lue("Varjo_Peili"), 0)

    def pysy(self, taistelu, x):
        taistelu.peli.kirjoita("SamusXPosition", x)
        taistelu.peli.kirjoita("SamusInvincibilityTimer", 60)
        taistelu.peli.kirjoita("Energy", ENERGIA)
        taistelu.peli.aja(1)


class Peilikuva(unittest.TestCase):
    def test_hardissa_kuva_on_tarkka_ja_normalissa_se_laahaa(self):
        for vaikea in (0, 1):
            taistelu = Varjotaistelu(vaikea)
            peli = taistelu.peli
            taistelu.odota(PEILI)
            paikat = []
            for n in range(150):
                peli.aja(1, *(("oikea",) if n < 60 else ("vasen",) if n < 110 else ("a",)))
                paikat.append((peli.lue("SamusXPosition"), peli.lue("SamusYPosition")))
                if n > 16:
                    x, y = paikat[n] if vaikea else paikat[n - PEILIN_VIIVE]
                    self.assertEqual((peli.lue("Varjo_X"), peli.lue("Varjo_Y")), (256 - x, y), f"ruutu {n}")

    def test_roskainen_muisti_ei_vaikuta_taisteluun(self):
        """Alue $7FF400-F7BF ei nollaudu missään, joten huoneen on alustettava se itse."""
        for roskaa in (False, True):
            taistelu = Varjotaistelu(1, roskaa=roskaa)
            self.assertEqual((taistelu.tila, taistelu.kunto, taistelu.peli.lue("VS_Raivossa")), (ALKU, 16000, 0))
            taistelu.odota(PEILI, enintaan=200)
            self.assertEqual(taistelu.peli.lue("GameState"), 8)


class Ase(unittest.TestCase):
    def laukaukset(self, ase, ruutuja=1300):
        """Varjon laukausten lajit, kun pelaaja on tehnyt eniten vahinkoa annetulla aseella."""
        taistelu = Varjotaistelu(1, {a: 900 if a == ase else 400 for a in range(4)})
        peli = taistelu.peli
        self.assertEqual(peli.lue("VS_Ase"), ase)
        lajit = set()
        for _ in range(ruutuja):
            peli.kirjoita("SamusInvincibilityTimer", 1000)
            peli.aja(1)
            lajit |= {peli.lue(peli.osoite("VS_KLaji") + 2 * n) for n in range(1, 9)}
        return lajit - {0, 5}

    def test_sade(self):
        self.assertIn(1, self.laukaukset(SADE))

    def test_ohjus(self):
        self.assertLessEqual({2}, self.laukaukset(OHJUS))

    def test_superohjus(self):
        self.assertLessEqual({3}, self.laukaukset(SUPER))

    def test_pommit(self):
        self.assertLessEqual({1, 4}, self.laukaukset(POMMI, 1800))

    def test_ilman_vahinkoja_ase_on_sade(self):
        self.assertEqual(Varjotaistelu(0).peli.lue("VS_Ase"), SADE)


class Vahingot(unittest.TestCase):
    def test_kierros_kirjaa_pelaajan_aseet(self):
        """Jokainen osuma lisää oman aseensa laskuria kahdeksasosalla vahingosta, ja kunto vähenee saman verran."""
        taistelu = Varjotaistelu(1)
        peli = taistelu.peli
        laskurit = lambda: [peli.lue(taistelu.muuttuja("VS_AseVahinko", 2 * n)) for n in range(4)]
        taistelu.odota(PEILI)
        for valinta, ase, vahinko in ((1, OHJUS, 100), (2, SUPER, 300), (0, SADE, 150)):
            peli.kirjoita("SamusInvincibilityTimer", 0)
            peli.kirjoita("Energy", ENERGIA)
            peli.kirjoita("SelectedHUDItem", valinta)
            peli.aja_kunnes(lambda: (peli.aja(1), peli.lue("SamusProjectile_ProjectileCounter") == 0)[1], 300)   # edellisen aseen ammukset
            ennen, kunto = laskurit(), taistelu.kunto
            for _ in range(40):
                ammu_varjo_kerran(taistelu)
                if taistelu.kunto < kunto:
                    break
            osumia = (kunto - taistelu.kunto) // vahinko
            self.assertGreater(osumia, 0, f"ase {ase}")
            self.assertEqual(kunto - taistelu.kunto, osumia * vahinko)
            muutos = [uusi - vanha for uusi, vanha in zip(laskurit(), ennen)]
            self.assertEqual(muutos, [osumia * (vahinko // 8) if n == ase else 0 for n in range(4)])

    def test_power_bomb_kirjataan_pommeihin(self):
        taistelu = Varjotaistelu(1)
        peli = taistelu.peli
        taistelu.odota(PEILI)
        peli.kirjoita("SelectedHUDItem", 3)
        for _ in range(2):
            peli.paina("alas", jalkeen=12)
        kunto = taistelu.kunto
        for _ in range(12):
            peli.kirjoita("SamusInvincibilityTimer", 1000)
            peli.paina("x", jalkeen=20)
            if taistelu.kunto < kunto:
                break
        self.assertEqual(kunto - taistelu.kunto, 200)
        self.assertEqual(peli.lue(taistelu.muuttuja("VS_AseVahinko", 6)), 25)

    def test_power_bomb_ei_vahingoita_aineetonta_varjoa(self):
        """Aineeton varjo (alku, paluu, raivoon) ei ota vahinkoa power bombista."""
        taistelu = Varjotaistelu(1)
        peli = taistelu.peli
        self.assertEqual(taistelu.tila, ALKU)
        kunto = taistelu.kunto
        peli.kirjoita("SelectedHUDItem", 3)
        for _ in range(2):
            peli.paina("alas", jalkeen=8)
        peli.paina("x", jalkeen=100)
        self.assertEqual(taistelu.kunto, kunto, "alkupimeydessä aineeton varjo ei ota vahinkoa")

    def test_hard_on_kaksinkertainen(self):
        """Paikallaan seisovaan Samukseen osuu sama säde kummallakin vaikeudella. Puku jakaa vahingon neljällä."""
        osumat = []
        for vaikea in (0, 1):
            taistelu = Varjotaistelu(vaikea)
            taistelu.odota(PEILI)
            taistelu.peli.aja_kunnes(lambda: (taistelu.peli.aja(1), taistelu.peli.lue("Energy") < ENERGIA)[1], 400)
            osumat.append(ENERGIA - taistelu.peli.lue("Energy"))
        self.assertEqual(osumat, [25, 50])

    def test_paluu_peiliin_ei_tee_haamuosumaa(self):
        """Kun varjo palaa katoamisesta peilikuvaan, vanha katoamispaikka ei tee kosketusvahinkoa."""
        from varjoapu import PALUU
        for vaikea in (0, 1):
            with self.subTest(vaikea=vaikea):
                taistelu = Varjotaistelu(vaikea)
                peli = taistelu.peli
                taistelu.odota(PALUU, enintaan=2500)
                vx, vy = peli.lue("VS_KX"), peli.lue("VS_KY")
                if 96 <= vx <= 159:
                    vx = 48
                    peli.kirjoita("VS_KX", vx)
                peli.kirjoita("SamusXPosition", vx)
                peli.kirjoita("SamusYPosition", vy)
                peli.kirjoita("SamusInvincibilityTimer", 0)
                e0 = peli.lue("Energy")
                peli.aja(40)
                self.assertEqual(peli.lue("Energy"), e0)


class Tauko(unittest.TestCase):
    def test_varjon_kuva_palaa_tauon_jalkeen(self):
        taistelu = Varjotaistelu(1)
        peli = taistelu.peli
        taistelu.odota(JUOKSU, HYPPY, SARJA, PALLO)
        peli.kirjoita("SamusInvincibilityTimer", 1000)
        peli.aja(5)
        laatat = lambda: peli.vram()[0xE000:0xE400]
        tila = taistelu.tila
        peli.aja(4, "start")
        peli.aja_pelitilaan(0xF)
        peli.aja(30)
        peli.aja_kunnes(lambda: (peli.aja(16, "start"), peli.aja(16), peli.lue("GameState") != 0xF)[2], 900)
        peli.aja_pelitilaan(8)
        self.assertEqual(taistelu.tila, tila)
        peli.kirjoita("VS_Tila", VALMIS)                    # kuva jää paikalleen, joten vain tauko voi vaatia uuden siirron
        peli.aja(3)
        asento, ruutu = peli.lue("Varjo_Asento"), peli.lue("Varjo_Ruutu")
        tauon_jalkeen = laatat()
        peli.kirjoita("Varjo_KuvaAsento", 0xFFFF)
        peli.aja(3)
        self.assertEqual((peli.lue("Varjo_Asento"), peli.lue("Varjo_Ruutu")), (asento, ruutu))
        self.assertEqual(tauon_jalkeen, laatat(), "laatat siirretään uudestaan, kun peli jatkuu")


class Nopeus(unittest.TestCase):
    def hitaat(self, peli, ruutuja, napit_fn):
        hitaat, ennen = 0, peli.lue("NMI_FrameCounter")
        for n in range(ruutuja):
            peli.kirjoita("Energy", ENERGIA)
            peli.aja(1, *napit_fn(n))
            nyt = peli.lue("NMI_FrameCounter")
            hitaat += nyt == ennen
            ennen = nyt
        return hitaat

    def puku_paalle(self, peli):
        peli.kirjoita(0x70133C, 0x5651)
        peli.kirjoita(0x70133E, 0x5651 ^ 0xFFFF)

    def test_taistelu_ei_hidasta_pelia(self):
        """NMI_FrameCounter jää jälkeen ruuduista, jotka peli ei ehdi laskea. Testataan NORMAL ja HARD raivo (säde ja pommit) mustalla puvulla."""
        for vaikea, ase, raivo in ((0, SADE, False), (1, SADE, True), (1, POMMI, True)):
            with self.subTest(vaikea=vaikea, ase=ase, raivo=raivo):
                taistelu = Varjotaistelu(vaikea, {ase: 900})
                peli = taistelu.peli
                self.puku_paalle(peli)
                taistelu.odota(PEILI)
                if raivo:
                    taistelu.kunto = RAIVO_RAJA - 1
                    taistelu.odota(VAROITUS)

                def napit(n):
                    if taistelu.kunto < 4000:
                        taistelu.kunto = 5000 if raivo else 10000
                    suunta = "oikea" if peli.lue("Varjo_X") > peli.lue("SamusXPosition") else "vasen"
                    t = [suunta] if n % 12 < 3 else []
                    if n % 4 < 2:
                        t.append("x")
                    if n % 24 < 12:
                        t.append("a")
                    return t

                self.assertEqual(self.hitaat(peli, 900, napit), 0)

    def test_monta_sadetta_yhta_aikaa_ei_hidasta(self):
        """Viisi samanaikaista ladattua Plasma+Ice+Wave -sädettä (14 spriteä kukin) pelaajan ampuessa ja musta puku päällä."""
        taistelu = Varjotaistelu(1, {SADE: 900})
        peli = taistelu.peli
        self.puku_paalle(peli)
        taistelu.odota(PEILI)
        taistelu.kunto = RAIVO_RAJA - 1
        taistelu.odota(VAROITUS)
        k_laji, k_x, k_y = peli.osoite("VS_KLaji"), peli.osoite("VS_KX"), peli.osoite("VS_KY")
        k_vx, k_vy = peli.osoite("VS_KVX"), peli.osoite("VS_KVY")
        k_lista, k_aika = peli.osoite("VS_KLista"), peli.osoite("VS_KKuvaAika")

        def napit(n):
            if taistelu.kunto < 4000:
                taistelu.kunto = 5000
            for i in range(1, 9):
                if i <= 5:
                    if peli.lue(k_laji + 2 * i) != 1:
                        peli.kirjoita(k_laji + 2 * i, 1)
                        peli.kirjoita(k_x + 2 * i, 40 + i * 24)
                        peli.kirjoita(k_y + 2 * i, 90 + (i % 3) * 25)
                        peli.kirjoita(k_vx + 2 * i, 0x0020)
                        peli.kirjoita(k_vy + 2 * i, 0)
                        peli.kirjoita(k_lista + 2 * i, 0x9D93)
                        peli.kirjoita(k_aika + 2 * i, 2)
                else:
                    peli.kirjoita(k_laji + 2 * i, 0)
            t = ["oikea" if n % 60 < 30 else "vasen"]
            if n % 4 < 2:
                t.append("x")
            if n % 20 < 10:
                t.append("a")
            return t

        self.assertEqual(self.hitaat(peli, 300, napit), 0)


if __name__ == "__main__":
    unittest.main()
