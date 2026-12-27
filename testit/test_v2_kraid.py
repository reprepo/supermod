"""Vaikeutettu Kraid: kimpoilevat kynnet, putoavat kivet, tömistys, murenevat tasanteet ja se, ettei mikään muutu ilman kytkintä."""
import unittest

from kierros import KRAID, ammu_kunnes, aseta_funktio, odota_funktiota, poistu, siirra
from v2apu import ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

KIVI = "V2_Ammus_KraidinKivi"
VASEN_TASANNE = 18 * 32 + 7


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


def tasanne(peli):
    return [peli.lue(peli.osoite("LevelData") + 2 * (VASEN_TASANNE + n)) for n in range(3)]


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
            self.assertEqual(tasanne(peli), [0x8109] * 3)
        self.assertEqual(peli.lue("V2_Vaihe"), 0)


class Alku(unittest.TestCase):
    def test_nousee_pimeassa_ja_karjuu_kivia_katosta(self):
        peli = pomohuoneeseen(KRAID, 1)
        self.assertEqual(peli.lue("Enemy_health"), 3000)
        peli.aja(200)
        pimea = taustan_kirkkaus(peli)
        ajattelee(peli)
        peli.aja(2)
        self.assertEqual(peli.lue("V2_Vaihe"), 1)
        self.assertGreater(taustan_kirkkaus(peli), pimea)
        peli.aja_kunnes(lambda: ammukset(peli, KIVI), 120)
        kivi = ammukset(peli, KIVI)[0]
        katossa = ammus(peli, kivi, "YPositions")
        self.assertLess(abs(ammus(peli, kivi, "XPositions") - peli.lue("SamusXPosition")), 0x48)
        peli.aja(40)
        self.assertEqual(ammus(peli, kivi, "YPositions"), katossa, "varoittaa ennen putoamista")
        peli.aja(30)
        self.assertGreater(ammus(peli, kivi, "YPositions"), katossa + 8)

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

    def ruutu(self):
        self.peli.kirjoita("Energy", 1499)
        self.peli.kirjoita("SamusInvincibilityTimer", 60)
        self.peli.aja(1)

    def kunnes(self, ehto, enintaan):
        for _ in range(enintaan):
            if ehto():
                return
            self.ruutu()
        self.fail("ei toteutunut: " + self.peli.tilanne())

    def raivoon(self):
        self.peli.kirjoita("Enemy_health", 1100)
        self.kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 900)

    def kynsi(self, kentta, n):
        return self.peli.lue(self.peli.osoite(kentta) + 0x40 * n)

    def test_kynsi_varoittaa_kimpoaa_ja_tahtaa_samukseen(self):
        def uusi():
            return next((n for n in (6, 7) if self.kynsi("V2_KR_KynsiTila", n) == 44), None)
        siirra(self.peli, 0x38, 0x18B)
        self.kunnes(lambda: uusi() is not None, 1500)
        n = uusi()
        paikka = self.kynsi("Enemy_XPosition", n)
        for _ in range(40):
            self.ruutu()
            self.assertEqual(self.kynsi("Enemy_XPosition", n), paikka, "varoittaa ennen lähtöä")
        self.kunnes(lambda: self.kynsi("V2_KR_KynsiKimmot", n) == 1, 400)
        paikka = self.kynsi("Enemy_XPosition", n)
        suunta = etumerkilla(self.kynsi("V2_KR_KynsiX", n))
        self.kunnes(lambda: self.kynsi("V2_KR_KynsiTila", n) == 1, 30)
        self.assertEqual(self.kynsi("Enemy_XPosition", n), paikka, "pysähtyy seinään")
        ero = self.peli.lue("SamusYPosition") - self.kynsi("Enemy_YPosition", n)
        nopeus = etumerkilla(self.kynsi("V2_KR_KynsiY", n))
        self.assertEqual(nopeus > 0, ero > 0, "lähtee Samuksen korkeutta kohti")
        self.ruutu()
        self.ruutu()
        self.assertEqual(self.kynsi("Enemy_XPosition", n) > paikka, suunta > 0)

    def test_kynsi_vilkkuu_valkoisena_ennen_lahtoa(self):
        siirra(self.peli, 0x38, 0x18B)
        self.kunnes(lambda: self.kynsi("V2_KR_KynsiTila", 6) > 30, 1500)
        paletit = []
        while self.kynsi("V2_KR_KynsiTila", 6) > 1:
            self.ruutu()
            paletit.append(self.kynsi("Enemy_palette", 6))
        self.assertGreaterEqual(paletit.count(0), 12)
        self.assertGreaterEqual(paletit.count(0x0E00), 12)
        self.ruutu()
        self.assertEqual(self.kynsi("Enemy_palette", 6), 0x0E00, "lentää omassa värissään")

    def test_kynsi_katoaa_ja_kasvaa_uudestaan(self):
        siirra(self.peli, 0x38, 0x18B)
        self.kunnes(lambda: self.kynsi("V2_KR_KynsiKimmot", 6) == 5, 3600)
        self.assertTrue(self.kynsi("Enemy_properties", 6) & 0x100, "näkymätön")
        self.kunnes(lambda: self.kynsi("V2_KR_KynsiTila", 6) > 1, 1200)
        self.assertEqual(self.kynsi("V2_KR_KynsiKimmot", 6), 0)

    def test_raivo_tomistaa_ja_pudottaa_kivia_koko_ajan(self):
        valo = taustan_kirkkaus(self.peli)
        self.raivoon()
        self.assertTrue(self.peli.lue("V2_Pimea"))
        self.kunnes(lambda: not self.peli.lue("V2_Pimea"), 200)
        self.assertLess(taustan_kirkkaus(self.peli), valo)
        aallot = kivia = 0
        for _ in range(5 * 130):
            ennen = self.peli.lue("EarthquakeTimer")
            self.ruutu()
            aallot += self.peli.lue("EarthquakeTimer") > ennen
            maara = len(ammukset(self.peli, KIVI))
            kivia = max(kivia, maara)
            self.assertLessEqual(maara, 4)
        self.assertGreaterEqual(aallot, 4)
        self.assertGreaterEqual(kivia, 2)

    def test_tasanne_murenee_raivossa_ja_palaa(self):
        siirra(self.peli, 0x88, 0x100)
        for _ in range(200):
            self.ruutu()
        self.assertEqual(tasanne(self.peli), [0x8109] * 3, "kestää ennen raivoa")
        self.raivoon()
        siirra(self.peli, 0x88, 0x100)
        while self.peli.lue("V2_Pimea"):
            self.assertEqual(tasanne(self.peli), [0x8109] * 3, "varoitus ei näkyisi pimeässä")
            self.ruutu()
        siirra(self.peli, 0x88, 0x100)
        self.kunnes(lambda: tasanne(self.peli)[0] == 0x8180, 200)
        for _ in range(45):
            self.assertTrue(all(lohko & 0x8000 for lohko in tasanne(self.peli)), "varoittaa ennen murenemista")
            self.ruutu()
        self.kunnes(lambda: tasanne(self.peli) == [0x0131, 0x0130, 0x0131], 60)
        for _ in range(300):                                        # ei palaa Samuksen päälle
            self.peli.kirjoita("SamusXPosition", 0x88)
            self.peli.kirjoita("SamusYPosition", 0x120)
            self.peli.kirjoita("SamusYSpeed", 0)
            self.ruutu()
            self.assertEqual(tasanne(self.peli)[0], 0x0131)
        siirra(self.peli, 0x38, 0x18B)
        self.kunnes(lambda: tasanne(self.peli) == [0x8109] * 3, 60)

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


if __name__ == "__main__":
    unittest.main()
