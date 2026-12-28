"""Vaikeutettu Kraid: painosta hajoavat tasanteet, raivon putoavat kivet ja se, ettei mikään muutu ilman kytkintä."""
import unittest

from ajuri import rakenna, symbolit
from kierros import KRAID, ammu_kunnes, aseta_funktio, aseta_kyvyt, odota_funktiota, poistu, siirra
from v2apu import ammukset, ammus, kuuntele, osoite, pomohuoneeseen, spriteoliot, taustan_kirkkaus

KIVI = "V2_Ammus_KraidinKivi"
VASEN, OIKEA = 7, 14                                             # tasanteiden vasemmat sarakkeet rivillä 18
SEINAHYPPY = [(("vasen",), 2), (("a", "vasen"), 14), (("vasen",), 3), (("oikea",), 3), (("a", "oikea"), 31), (("oikea",), 25)]
KIVEN_AANI = 0x1E                                                # ääniefektien kirjasto 3
EHJA, POISSA = [0x8109] * 3, [0x130, 0x131]
TARINA = 0x146                                                   # tärisevän tasanteen lohko


def ajattelee(peli):
    odota_funktiota(peli, "Kraid_function", "Function_Kraid_MainLoop_Thinking", 2500)


def toiseen_vaiheeseen(vaikea):
    peli = pomohuoneeseen(KRAID, vaikea)
    ajattelee(peli)
    peli.kirjoita("Enemy_health", peli.lue("Enemy_health") * 3 // 4)
    peli.aja_kunnes(lambda: peli.lue("Enemy_YPosition") < 300, 1500)
    for _ in range(2500):
        peli.kirjoita("Energy", 1499)
        peli.aja(1)
        if peli.lue("Kraid_function") == osoite(peli, "Function_Kraid_MainLoop_Thinking"):
            return peli
    raise AssertionError("toinen vaihe ei alkanut: " + peli.tilanne())


def tasanne(peli, sarake=VASEN):
    return [peli.lue(peli.osoite("LevelData") + 2 * (18 * 32 + sarake + n)) for n in range(3)]


def poissa(peli, sarake=VASEN):
    return all(lohko in POISSA for lohko in tasanne(peli, sarake))


def sanat(tavut):
    return [int.from_bytes(tavut[n:n + 2], "little") for n in range(0, len(tavut), 2)]


def lohkon_laatat(peli, lohko):
    return [sana & 0x3FF for sana in sanat(peli.lue_tavut(peli.osoite("TileTable") + 8 * lohko, 8))]


def tarinan_kuva(peli):
    kuva = peli.vram()
    return [kuva[32 * laatta:32 * laatta + 32] for laatta in lohkon_laatat(peli, TARINA)]


class KytkinPoisPaalta(unittest.TestCase):
    def test_taistelussa_ei_ole_mitaan_uutta(self):
        peli = pomohuoneeseen(KRAID, 0)
        self.assertEqual(peli.lue("Enemy_health"), 1000)
        valo = taustan_kirkkaus(peli)
        ajattelee(peli)
        self.assertEqual(taustan_kirkkaus(peli), valo)
        peli = toiseen_vaiheeseen(0)
        siirra(peli, 0x88, 0x100)
        peli.kirjoita("Enemy_health", 100)
        for _ in range(900):
            peli.kirjoita("Energy", 1499)
            peli.aja(1)
            self.assertFalse(ammukset(peli, KIVI))
            self.assertEqual(tasanne(peli), EHJA)
        self.assertEqual(peli.lue("V2_Vaihe"), 0)


class Alku(unittest.TestCase):
    def test_nousun_tarina_ei_tuo_kirkasta_raitaa_pimean_huoneen_reunaan(self):
        """Sivuttainen tärinä näyttäisi huoneen reunan takaa laattoja, joiden paletti on piikkien eikä siksi himmene."""
        peli = pomohuoneeseen(KRAID, 1)
        tarisi = set()
        while peli.lue("Kraid_function") != osoite(peli, "Function_Kraid_MainLoop_Thinking"):
            peli.aja(1)
            if peli.lue("V2_Pimea"):
                self.assertEqual(peli.lue("DP_BG1XScroll") % 256, 0)
                tarisi.add(peli.lue("DP_BG1YScroll"))
        self.assertGreater(len(tarisi), 1, "maa tärisee yhä")

    def test_nousee_pimeassa_ja_karjuu_ilman_kivia(self):
        peli = pomohuoneeseen(KRAID, 1)
        self.assertEqual(peli.lue("Enemy_health"), 3000)
        peli.aja(200)
        pimea = taustan_kirkkaus(peli)
        ajattelee(peli)
        peli.aja(2)
        self.assertEqual(peli.lue("V2_Vaihe"), 1)
        self.assertGreater(taustan_kirkkaus(peli), pimea)
        for _ in range(250):
            peli.kirjoita("Energy", 1499)
            peli.aja(1)
            self.assertFalse(ammukset(peli, KIVI), "kivet tulevat vasta raivossa")

    def test_suu_ei_jaa_auki_kun_kraid_alkaa_kasvaa(self):
        """Alkuperäisessä pelissä Kraidin voi kaataa ensimmäiseen vaiheeseen, kun suu jää auki."""
        peli = pomohuoneeseen(KRAID, 1)
        ajattelee(peli)
        odota_funktiota(peli, "Kraid_function", "Function_KraidMainLoop_AttackingWithMouthOpen", 60)
        peli.aja_kunnes(lambda: peli.lue("Kraid_instructionTimer") > 0x30, 200)
        peli.kirjoita("Enemy_health", 2600)
        odota_funktiota(peli, "Kraid_function", "Function_Kraid_ProcessKraidInstruction", 60)
        peli.aja(2)
        self.assertLess(peli.lue("Kraid_instructionTimer"), 0x0B)


class Taistelu(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.peli = toiseen_vaiheeseen(1)
        cls.alku = cls.peli.tallenna()

    def setUp(self):
        self.peli.lataa(self.alku)

    def ruutu(self, *napit):
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("SamusInvincibilityTimer", 60)
        self.peli.aja(1, *napit)

    def kunnes(self, ehto, enintaan):
        for _ in range(enintaan):
            if ehto():
                return
            self.ruutu()
        self.fail("ei toteutunut: " + self.peli.tilanne())

    def raivoon(self):
        self.peli.kirjoita("Enemy_health", 1100)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 900)

    def seiso(self, x, ruutuja=8):
        siirra(self.peli, x, 0x10B)
        for _ in range(ruutuja):
            self.ruutu()

    def test_kynnet_ovat_kuten_tavallisena(self):
        for nimi in ("KraidNail", "KraidNailBad"):
            paikka = self.peli.osoite("EnemyHeaders_" + nimi) + 0x18
            alku = (paikka >> 16 & 0x7F) * 0x8000 + (paikka & 0x7FFF)
            tekoaly = rakenna.ROM.read_bytes()[alku:alku + 2]
            self.assertEqual(int.from_bytes(tekoaly, "little"), osoite(self.peli, "MainAI_" + nimi))

    def test_karjuu_itse_ilman_etta_paahan_osuu(self):
        siirra(self.peli, 0x38, 0x18B)
        self.peli.kirjoita("Kraid_thinkingTimer", 0)
        karjunnat, ennen = 0, None
        for _ in range(1500):
            self.ruutu()
            nyt = self.peli.lue("Kraid_function")
            karjunnat += nyt != ennen and nyt == osoite(self.peli, "Function_KraidMainLoop_AttackingWithMouthOpen")
            ennen = nyt
        self.assertGreaterEqual(karjunnat, 2)

    def test_tasanne_tarisee_hajoaa_ja_palaa(self):
        peli = self.peli
        siirra(peli, 0x38, 0x18B)
        for _ in range(200):
            self.ruutu()
        self.assertEqual(tasanne(peli), EHJA, "kestää, kun kukaan ei seiso sillä")
        self.seiso(0x88)
        nahdyt = set()
        for aika in range(200):
            if not tasanne(peli)[0] & 0x8000:
                break
            nahdyt.add(tasanne(peli)[0])
            self.ruutu()
        self.assertIn(aika, range(48, 66), "varoittaa noin sekunnin")
        self.assertEqual(nahdyt, {0x8109, 0x8146}, "tärisee")
        self.assertEqual(tasanne(peli, OIKEA), EHJA)
        self.assertIn(self.poissaolo(), range(145, 151), "palaa 2,5 sekunnissa")

    def poissaolo(self):
        """Tasanne katosi juuri. Montako ruutua kuluu, kunnes se on taas kiinteä, kun Samus ei ole tiellä."""
        alku = self.peli.lue("NMI_FrameCounter")
        siirra(self.peli, 0x38, 0x18B)
        self.kunnes(lambda: tasanne(self.peli) == EHJA, 300)
        return self.peli.lue("NMI_FrameCounter") - alku & 0xFFFF

    def test_tasanne_palaa_raivossa_yhta_nopeasti(self):
        self.raivoon()
        self.kunnes(lambda: not self.peli.lue("V2_Pimea"), 300)
        self.seiso(0x88)
        self.kunnes(lambda: not tasanne(self.peli)[0] & 0x8000, 200)
        self.assertIn(self.poissaolo(), range(145, 151))

    def test_hajoava_tasanne_polyaa_samuksen_jaloista(self):
        peli = self.peli
        self.seiso(0x88)
        self.kunnes(lambda: tasanne(peli) != EHJA, 100)
        self.assertTrue([x for x, y in spriteoliot(peli) if abs(x - peli.lue("SamusXPosition")) < 16 and 0x110 < y < 0x140])

    def test_tarisevan_tasanteen_kuva_on_sama_mutta_alempana(self):
        kuva = self.peli.vram()

        def rivit(laatat):
            return [kuva[32 * laatta + 2 * rivi:][:2] + kuva[32 * laatta + 16 + 2 * rivi:][:2] for laatta in laatat for rivi in range(8)]
        yla_v, yla_o, ala, ala_o = lohkon_laatat(self.peli, TARINA)
        self.assertEqual(ala, ala_o, "vapaita laattoja on vain kolme: alareuna toistuu")
        self.assertEqual(rivit((yla_v, ala)), [bytes(4)] * 2 + rivit((0x34B, 0x35B))[:-2])
        self.assertEqual(rivit((yla_o,)), [bytes(4)] * 2 + rivit((0x34C,))[:-2])

    def test_molemmat_tasanteet_voivat_olla_poissa(self):
        self.seiso(0x88)
        self.seiso(0xE8)
        self.kunnes(lambda: poissa(self.peli) and poissa(self.peli, OIKEA), 200)
        siirra(self.peli, 0x38, 0x18B)
        self.kunnes(lambda: tasanne(self.peli) == EHJA == tasanne(self.peli, OIKEA), 200)

    def test_ohi_hyppaava_ei_hajota_tasannetta(self):
        for x in (0x64, 0xAC):
            siirra(self.peli, x, 0xE0)
            for _ in range(60):
                self.ruutu()
        self.assertEqual(tasanne(self.peli), EHJA)

    def test_tasanne_ei_palaa_samuksen_paalle(self):
        peli = self.peli
        self.seiso(0x88)
        self.kunnes(lambda: poissa(peli), 200)
        hajalla = peli.tallenna()
        for x in (0x66, 0x88, 0xA8):
            for y in (0x105, 0x128, 0x14A):
                with self.subTest(x=x, y=y):
                    peli.lataa(hajalla)
                    for _ in range(250):
                        for nimi, arvo in (("SamusXPosition", x), ("SamusYPosition", y), ("SamusYSpeed", 0), ("SamusYSubSpeed", 0)):
                            peli.kirjoita(nimi, arvo)
                        self.ruutu()
                        self.assertFalse(tasanne(peli)[0] & 0x8000)
        siirra(peli, 0x38, 0x18B)
        self.kunnes(lambda: tasanne(peli) == EHJA, 60)

    def test_tasanne_ei_palaa_kynnen_paalle(self):
        peli = self.peli
        self.seiso(0x88)
        self.kunnes(lambda: poissa(peli), 200)
        siirra(peli, 0x38, 0x18B)
        kynsi = 0x40 * 6
        for _ in range(250):
            for nimi, arvo in (("Enemy_XPosition", 0x88), ("Enemy_YPosition", 0x128), ("Kraid_function", osoite(peli, "Function_KraidNail_Fire"))):
                peli.kirjoita(peli.osoite(nimi) + kynsi, arvo)
            self.ruutu()
            self.assertFalse(tasanne(peli)[0] & 0x8000)
        peli.kirjoita(peli.osoite("Enemy_XPosition") + kynsi, 0x40)
        self.kunnes(lambda: tasanne(peli) == EHJA, 120)

    def test_tauko_ei_sotke_tasannetta(self):
        peli = self.peli
        self.seiso(0x88, 20)
        laatat = tarinan_kuva(peli)
        peli.aja(4, "start")
        peli.aja(200)
        self.assertEqual(peli.lue("GameState"), 0x0F)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        self.assertEqual(tarinan_kuva(peli), laatat)
        self.kunnes(lambda: poissa(peli), 200)
        siirra(peli, 0x38, 0x18B)
        self.kunnes(lambda: tasanne(peli) == EHJA, 200)

    def test_tasanteet_eivat_nay_aukkoina_kraidissa_kun_huone_pimenee(self):
        peli = self.peli
        tasanteet = lambda: peli.lue_tavut(peli.osoite("Palettes") + 0x80, 32)
        self.raivoon()
        self.ruutu()
        pimeassa = tasanteet()
        self.assertTrue(peli.lue("V2_Pimea"))
        self.assertTrue(any(pimeassa))
        self.assertFalse(any(peli.lue_tavut(peli.osoite("Palettes") + 0xC0, 32)), "taustan pitää olla musta")
        self.kunnes(lambda: not peli.lue("V2_Pimea"), 300)
        self.assertEqual(tasanteet(), pimeassa, "sama himmeys kuin raivossa")

    def test_raivossa_karjunta_pudottaa_kivia_poly_varoittaa(self):
        peli = self.peli
        valo = taustan_kirkkaus(peli)
        self.raivoon()
        siirra(peli, 0x88, 0x10B, askel=16)                         # nopeammin kuin Samus putoaa: perillä ennen kuin valo palaa
        self.assertTrue(peli.lue("V2_Pimea"))
        while peli.lue("V2_Pimea"):
            self.assertEqual(tasanne(peli), EHJA, "varoitus ei näkyisi pimeässä")
            self.assertFalse(ammukset(peli, KIVI))
            self.ruutu()
        self.assertLess(taustan_kirkkaus(peli), valo)
        odottaa, putosi, eniten = {}, 0, 0
        for _ in range(900):
            self.ruutu()
            self.assertLess(peli.lue("EarthquakeTimer"), 20, "vain pomon omat askeleet tärisyttävät")
            kivet = ammukset(peli, KIVI)
            eniten = max(eniten, len(kivet))
            for n in kivet:
                paikka = ammus(peli, n, "XPositions"), ammus(peli, n, "YPositions")
                if ammus(peli, n, "Properties") & 0x2000:            # ei vielä osu eikä näy
                    alku, ruutuja = odottaa.get(n, (paikka, 0))
                    self.assertEqual(paikka, alku)
                    odottaa[n] = alku, ruutuja + 1
                elif n in odottaa:
                    alku, ruutuja = odottaa.pop(n)
                    self.assertGreaterEqual(ruutuja, 43)
                    self.assertEqual(paikka[0], alku[0], "putoaa pölyn kohdalta")
                    putosi += 1
        self.assertGreaterEqual(putosi, 4)
        self.assertGreaterEqual(eniten, 3)

    def polya(self, x, y):
        return any(abs(a - x) < 10 and abs(b - y) < 24 for a, b in spriteoliot(self.peli))

    def test_kivesta_kuuluu_aani_ja_se_polyaa_ennen_putoamista_ja_lattialla(self):
        peli = self.peli
        self.raivon_valoon()
        siirra(peli, 0x38, 0x18B)
        for _ in range(900):
            kuultu = kuuntele(peli, 3, 1, self.ruutu)
            if ammukset(peli, KIVI):
                break
        self.assertIn(KIVEN_AANI, kuultu)
        kivi = ammukset(peli, KIVI)[0]
        x, y = ammus(peli, kivi, "XPositions"), ammus(peli, kivi, "YPositions")
        for _ in range(6):
            self.ruutu()
        self.assertTrue(self.polya(x, y), "pöly varoittaa katossa")
        viimeksi = y
        while kivi in ammukset(peli, KIVI) and ammus(peli, kivi, "XPositions") == x:
            viimeksi = ammus(peli, kivi, "YPositions")
            self.ruutu()
        self.assertGreater(viimeksi, y + 40)
        self.assertTrue(self.polya(x, viimeksi), "pöly näkyy, kun kivi osuu maahan")

    def raivon_valoon(self):
        self.raivoon()
        self.kunnes(lambda: not self.peli.lue("V2_Pimea"), 300)

    def osuman_vahinko(self, n):
        """Montako energiaa ammus n vie Samukselta. Kynnet pidetään poissa tieltä."""
        peli = self.peli
        for _ in range(20):
            for kynsi in (6, 7):
                peli.kirjoita(peli.osoite("Enemy_XPosition") + 0x40 * kynsi, 0x1F0)
            siirra(peli, ammus(peli, n, "XPositions"), ammus(peli, n, "YPositions"), askel=0x400)
            peli.kirjoita("SamusInvincibilityTimer", 0)
            peli.kirjoita("Energy", 1000)
            peli.aja(1)
            if peli.lue("Energy") != 1000:
                break
        return 1000 - peli.lue("Energy")

    def test_putoava_kivi_ja_sylki_vievat_energiaa(self):
        """Varia Suitia ei vielä ole: kivi vie 50 ja sylki 30."""
        peli = self.peli
        self.raivon_valoon()
        siirra(peli, 0x60, 0x18B)
        for nimi, vahinko in ((KIVI, 50), ("EnemyProjectile_KraidRockSpit", 30)):
            with self.subTest(nimi):
                osuvat = lambda: [n for n in ammukset(peli, nimi)
                                  if ammus(peli, n, "Properties") & 0x8000 and ammus(peli, n, "XPositions") < 0xC0]
                self.kunnes(osuvat, 900)
                self.assertEqual(self.osuman_vahinko(osuvat()[0]), vahinko)

    def test_kiven_voi_ampua(self):
        peli = self.peli
        self.raivon_valoon()
        siirra(peli, 0x60, 0x18B)
        self.kunnes(lambda: ammukset(peli, KIVI), 900)
        kivi = ammukset(peli, KIVI)[0]
        siirra(peli, ammus(peli, kivi, "XPositions"), 0x18B)
        for ruutu in range(100):
            if not ammukset(peli, KIVI).count(kivi):
                break
            korkeus = ammus(peli, kivi, "YPositions")
            self.ruutu("ylos", *(("x",) if ruutu % 8 < 4 else ()))
        self.assertLess(korkeus, 0x160, "hajoaa ilmassa eikä lattiassa")

    def test_kivet_eivat_putoa_seinan_sisaan(self):
        peli = self.peli
        self.raivon_valoon()
        siirra(peli, 0x28, 0x18B)
        paikat = set()
        for _ in range(700):
            peli.kirjoita("SamusXPosition", 0x28)
            self.ruutu()
            paikat |= {ammus(peli, n, "XPositions") for n in ammukset(peli, KIVI)}
        self.assertGreaterEqual(len(paikat), 4)
        self.assertGreaterEqual(min(paikat), 0x38)

    def test_ilman_hi_jumpia_paasee_tasanteelle_ja_osuu_suuhun(self):
        peli = self.peli
        aseta_kyvyt(peli, 0x1004, 0x1000)
        with self.subTest("seinähypyllä vasemmalle tasanteelle"):
            self.assertTrue(any(self.nouseeko_seinahypylla(odotus) for odotus in range(0, 300, 60)))
        peli.lataa(self.alku)                                       # Kraid kävelee edestakaisin. Kaukaa ohjus ehtii suuhun huonommin
        ajattelee = lambda: peli.lue("Kraid_function") == osoite(peli, "Function_Kraid_MainLoop_Thinking")
        hetket = []
        for _ in range(6):
            self.kunnes(lambda: ajattelee() and peli.lue("Kraid_thinkingTimer") > 30, 6000)
            hetket.append((peli.lue("Enemy_XPosition"), peli.tallenna()))
            self.kunnes(lambda: not ajattelee(), 600)
        hetket.sort(key=lambda hetki: hetki[0])
        for x in (0x9C, 0xE8):
            with self.subTest("ohjus suuhun ennen kuin tasanne hajoaa", x=x):
                self.assertTrue(any(self.osuuko_suuhun(hetki, x, hyppy, laukaus)
                                    for _, hetki in hetket for hyppy in range(0, 50, 7) for laukaus in (0, 3, 6)))

    def nouseeko_seinahypylla(self, odotus):
        """Kynsi tai kivi voi osua hyppyyn, joten pelaajakin valitsee hetken."""
        peli = self.peli
        peli.lataa(self.alku)
        aseta_kyvyt(peli, 0x1004, 0x1000)
        siirra(peli, 0x40, 0x18B)
        for _ in range(20 + odotus):
            self.ruutu()
        for napit, kesto in SEINAHYPPY:
            for _ in range(kesto):
                self.ruutu(*napit)
        for _ in range(30):
            if tasanne(peli)[0] == TARINA | 0x8000:
                return True
            self.ruutu()
        return False

    def osuuko_suuhun(self, alku, x, hyppy, laukaus):
        """Hyppii tasanteella ja ampuu, kun suu aukeaa. Osuma riippuu siitä, missä vaiheessa hyppy ja laukaus ovat silloin."""
        peli = self.peli
        peli.lataa(alku)
        aseta_kyvyt(peli, 0x1004, 0x1000)
        siirra(peli, x, 0x10B, askel=16)
        peli.kirjoita("Kraid_thinkingTimer", 2)
        peli.kirjoita("Missiles", 20)
        peli.kirjoita("SelectedHUDItem", 1)
        kunto = peli.lue("Enemy_health")
        for ruutu in range(110):
            self.ruutu(*(("a",) if (ruutu + hyppy) % 50 < 14 else ()), *(("x",) if (ruutu + laukaus) % 10 < 2 else ()))
        return peli.lue("Enemy_health") <= kunto - 100

    def test_kivet_katoavat_kuollessa(self):
        peli = self.peli
        self.raivoon()
        self.kunnes(lambda: len(ammukset(peli, KIVI)) >= 2 and
                    peli.lue("Kraid_function") == osoite(peli, "Function_Kraid_MainLoop_Thinking"), 2500)
        peli.kirjoita("Enemy_health", 0)
        aseta_funktio(peli, "Kraid_function", "KraidDeath_Initialize")
        peli.aja(5)
        self.assertFalse(ammukset(peli, KIVI))

    def test_kuolema_palauttaa_valon_ja_ovi_aukeaa_ilman_ammuksia(self):
        for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
            self.peli.kirjoita(nimi, 0)
        self.raivoon()
        ammu_kunnes(self.peli, lambda: self.peli.lue("BR_Pomo") > KRAID, ohjuksilla=False)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 3)
        self.assertFalse(ammukset(self.peli, KIVI))
        self.assertTrue(poistu(self.peli, KRAID))


class TarinanLaatat(unittest.TestCase):
    """Tärisevän tasanteen kolme laattaa kirjoitetaan näyttömuistiin huoneen laattojen päälle. Mikään muu ei saa käyttää niitä missään
    taistelun vaiheessa: Kraidin pää, selkä ja kädet vaihtavat laattojaan karjunnassa ja kuollessa."""

    def seuraa(self, peli, ruutuja):
        """Samus ei seiso tasanteella, joten tärisevä lohko ei ole kuvassa. Palauttaa Kraidin toiminnot."""
        siirra(peli, 0x38, 0x18B)
        omat, toiminnot = set(lohkon_laatat(peli, TARINA)), set()
        for ruutu in range(ruutuja):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 60)
            peli.aja(1)
            toiminnot.add(peli.lue("Kraid_function"))
            if ruutu % 4 == 0:
                # taustojen kartat: Kraid, huone ja HUD. Pelin puskurissa voi olla kuva, joka näkyy vasta myöhemmin
                kartat = peli.vram()[0x8000:0xC000] + peli.lue_tavut(peli.osoite("EnemyBG2Tilemap"), 0x1000)
                self.assertFalse(omat & {sana & 0x3FF for sana in sanat(kartat)}, peli.tilanne())
        lohkot = {sana & 0x3FF for sana in sanat(peli.lue_tavut(peli.osoite("LevelData"), 2 * 32 * 32))}
        self.assertNotIn(TARINA, lohkot)
        self.assertFalse(omat & {laatta for lohko in lohkot for laatta in lohkon_laatat(peli, lohko)})
        return toiminnot

    def test_karjunnassa_ja_raivossa(self):
        peli = toiseen_vaiheeseen(1)
        for kunto in (2000, 1100):
            peli.kirjoita("Enemy_health", kunto)
            self.assertIn(osoite(peli, "Function_KraidMainLoop_AttackingWithMouthOpen"), self.seuraa(peli, 700))
        self.assertEqual(peli.lue("V2_Vaihe"), 2)

    def test_kuolinkohtauksessa_ja_uppoamisessa(self):
        peli = toiseen_vaiheeseen(1)
        peli.kirjoita("Enemy_health", 0)
        aseta_funktio(peli, "Kraid_function", "KraidDeath_Initialize")
        self.seuraa(peli, 700)
        self.assertGreater(peli.lue("BR_Pomo"), KRAID, "kohtaus ehti loppuun")

    def test_paan_kaikissa_asennoissa(self):
        """Kartat luetaan ROMista: suu ei ehdi kaikkiin asentoihin samassa taistelussa."""
        peli, rom = toiseen_vaiheeseen(1), rakenna.ROM.read_bytes()
        omat = set(lohkon_laatat(peli, TARINA))
        for n in range(4):
            alku = symbolit()[f"Tilemap_KraidHead_{n}"]
            kartta = rom[(alku >> 16 & 0x7F) * 0x8000 + (alku & 0x7FFF):][:0x300]
            self.assertFalse(omat & {sana & 0x3FF for sana in sanat(kartta)})

    def test_mikaan_pelin_oma_lohko_ei_kayta_niita(self):
        peli = toiseen_vaiheeseen(1)
        omat = set(lohkon_laatat(peli, TARINA))
        self.assertEqual({n for n in range(0x400) if omat & set(lohkon_laatat(peli, n))}, {TARINA})
        self.assertLess(max(omat), 0x200, "$200-$2FF ovat HUDin, ja laatasta $280 alkaen kuva jäisi seuraaviin huoneisiin")


if __name__ == "__main__":
    unittest.main()
