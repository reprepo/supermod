"""Vaikeutettu Golden Torizo: ohjusten nappaus, hakeutuvat ohjukset, paineaallot, lattia ja se, ettei mikään muutu ilman kytkintä."""
import unittest

from kierros import GOLDEN_TORIZO, ammu_kunnes, poistu, siirra
from v2apu import ammukset, ammus, etumerkilla, osoite, pomohuoneeseen, taustan_kirkkaus

LATTIAN_LOHKOT = (0x8191, 0x8192, 0x8592)
PIIKKI = 0xA056
OHJUS, SUPEROHJUS = 0x100, 0x200


def alakertaan(peli):
    for x, y in ((0x68, 0x8B), (0x68, 0x130), (0x178, 0x190)):
        siirra(peli, x, y)


def taisteluun(vaikea):
    peli = pomohuoneeseen(GOLDEN_TORIZO, vaikea)
    alakertaan(peli)
    odota_taistelua(peli)
    return peli


def odota_taistelua(peli):
    peli.aja_kunnes(lambda: peli.lue("Torizo_function") == osoite(peli, "Function_GoldenTorizo_NormalMovement"), 1500)


def lattia(peli):
    rivi = peli.lue_tavut(peli.osoite("LevelData") + 26 * 64, 64)
    return [int.from_bytes(rivi[i:i + 2], "little") for i in range(4, 60, 2)]


def kaskylista(peli, nimi):
    peli.kirjoita("Torizo_linkInstruction", osoite(peli, "InstList_GoldenTorizo_WalkingLeft_RightLegMoving"))
    peli.kirjoita("Enemy_instList", osoite(peli, nimi))
    peli.kirjoita("Enemy_instTimer", 1)


def ammu_pomoon(peli, tyyppi, edesta=True):
    """Yksi Samuksen ammus pomon kohdalle. Pomo katsoo Samukseen päin tai poispäin."""
    peli.aja_kunnes(lambda: peli.lue("Enemy_flashTimer") == 0 and peli.lue("Enemy_instTimer") > 2
                    and peli.lue("Torizo_function") == osoite(peli, "Function_GoldenTorizo_NormalMovement")
                    and peli.lue("Torizo_movementFunction") == osoite(peli, "Function_GoldenTorizo_Movement_Walking"), 600)
    x, y = 0x100, peli.lue("Enemy_YPosition")                   # keskellä huonetta: Samus mahtuu kummallekin puolelle
    peli.kirjoita("Enemy_XPosition", x)
    oikealle = peli.lue("Torizo_graphicalProperties") >= 0x8000
    peli.kirjoita("SamusXPosition", x + (64 if oikealle == edesta else -64))
    peli.kirjoita("SelectedHUDItem", 1 if tyyppi == OHJUS else 2)
    peli.aja(2, "x")
    for n in range(0, 10, 2):
        if peli.lue(peli.osoite("SamusProjectile_Types") + n):
            peli.kirjoita(peli.osoite("SamusProjectile_XPositions") + n, x)
            peli.kirjoita(peli.osoite("SamusProjectile_YPositions") + n, y)
    peli.aja(2)
    peli.kirjoita("SelectedHUDItem", 0)


class Taistelu(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.peli = taisteluun(1)
        cls.alku = cls.peli.tallenna()

    def setUp(self):
        self.peli.lataa(self.alku)

    def raivoon(self):
        self.peli.kirjoita("Enemy_health", 7900)
        self.peli.aja_kunnes(lambda: self.peli.lue("V2_Vaihe") == 2, 60)

    def odota_heittoa(self, n):
        self.peli.aja_kunnes(lambda: ammus(self.peli, n, "PreInstructions") == osoite(self.peli, "V2_Ohjus_Liike"), 80)

    def test_taistelu_alkaa_taydella_kunnolla_ja_himmeassa_valossa(self):
        self.assertEqual(self.peli.lue("Enemy_health"), 16000)
        self.assertEqual(self.peli.lue("V2_Vaihe"), 1)
        self.assertGreater(taustan_kirkkaus(self.peli), 0)

    def test_nappaa_edesta_tulevan_ohjuksen_ja_heittaa_sen(self):
        ammu_pomoon(self.peli, OHJUS)
        self.assertEqual(self.peli.lue("Enemy_health"), 16000)
        self.assertTrue(self.peli.lue("Torizo_behavioralProperties") & 0x1000, "kädet ylhäällä")
        self.peli.aja_kunnes(lambda: ammukset(self.peli, "V2_Ammus_Ohjus"), 60)
        n, = ammukset(self.peli, "V2_Ammus_Ohjus")
        self.odota_heittoa(n)
        paikka = ammus(self.peli, n, "XPositions")
        self.peli.aja(5)
        self.assertGreater(abs(ammus(self.peli, n, "XPositions") - paikka), 5)

    def test_selkaan_osuva_ohjus_tehoaa(self):
        ammu_pomoon(self.peli, OHJUS, edesta=False)
        self.assertEqual(self.peli.lue("Enemy_health"), 15900)

    def test_toista_ohjusta_ei_napata_heti_vaan_pomo_loikkaa(self):
        self.peli.kirjoita("V2_GT_NappausTauko", 200)
        ammu_pomoon(self.peli, SUPEROHJUS)
        self.assertEqual(self.peli.lue("Enemy_health"), 16000)
        self.assertEqual(self.peli.lue("Torizo_movementFunction"), osoite(self.peli, "Function_Torizo_Movement_Jumping_Falling"))
        self.assertFalse(ammukset(self.peli, "V2_Ammus_Ohjus"))

    def test_alastulo_lahettaa_aallot_ja_murentaa_lattian_joka_palautuu(self):
        self.peli.kirjoita("Torizo_YVelocity", 0xFB00)
        self.peli.kirjoita("Torizo_YAcceleration", 0x28)
        kaskylista(self.peli, "InstList_Torizo_FacingLeft_JumpingForwards_0")
        self.peli.aja_kunnes(lambda: ammukset(self.peli, "V2_Ammus_KultainenAalto"), 120)
        suunnat = {etumerkilla(ammus(self.peli, n, "XVelocity")) > 0 for n in ammukset(self.peli, "V2_Ammus_KultainenAalto")}
        self.assertEqual(suunnat, {True, False})
        self.peli.aja_kunnes(lambda: PIIKKI in lattia(self.peli), 120)
        # pomo kuolee: uusia lohkoja ei murene, ja vanhat palautuvat
        self.peli.kirjoita("V2_Vaihe", 3)
        self.peli.kirjoita("Enemy_properties", self.peli.lue("Enemy_properties") | 0x200)
        self.peli.aja(400)
        self.assertTrue(set(lattia(self.peli)) <= set(LATTIAN_LOHKOT))

    def test_raivossa_huone_sammuu_ja_palaa_himmeampana(self):
        ennen = taustan_kirkkaus(self.peli)
        self.raivoon()
        self.assertEqual(taustan_kirkkaus(self.peli), 0)
        self.peli.kirjoita("SamusInvincibilityTimer", 300)
        self.peli.aja_kunnes(lambda: taustan_kirkkaus(self.peli), 200)
        self.assertLess(taustan_kirkkaus(self.peli), ennen)

    def test_raivossa_huone_pimenee_ennen_ohjusta(self):
        peli = self.peli
        self.raivoon()
        ohjuksia, ennen = 0, 0
        for _ in range(3000):
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("SamusInvincibilityTimer", 0x60)
            pimea = peli.lue("V2_Pimea")
            peli.aja(1)
            nyt = len(ammukset(peli, "V2_Ammus_Ohjus"))
            if nyt > ennen:
                self.assertGreater(pimea, 0)
                ohjuksia += 1
            if ohjuksia == 2:
                return
            ennen = nyt
        self.fail("ohjuksia ei tullut")

    def test_raivossa_ohjus_hakeutuu_ja_rajahtaa(self):
        self.raivoon()
        ammu_pomoon(self.peli, SUPEROHJUS)
        self.peli.aja_kunnes(lambda: ammukset(self.peli, "V2_Ammus_Ohjus"), 60)
        n = ammukset(self.peli, "V2_Ammus_Ohjus")[0]
        self.odota_heittoa(n)
        # Samus siirtyy ohjuksen toiselle puolelle: se kääntyy perään
        x = 0x40 if etumerkilla(ammus(self.peli, n, "XVelocity")) > 0 else 0x1C0
        suunta = 1 if x > 0x100 else -1
        for _ in range(100):
            self.peli.kirjoita("SamusXPosition", x)
            self.peli.kirjoita("Enemy_instTimer", 50)
            self.peli.aja(1)
            if etumerkilla(ammus(self.peli, n, "XVelocity")) * suunta > 0:
                break
        else:
            self.fail("ohjus ei käänny")
        self.peli.aja_kunnes(lambda: n not in ammukset(self.peli, "V2_Ammus_Ohjus"), 400)


class Kulku(unittest.TestCase):
    def test_huone_on_pimea_heratessa_ja_voiton_jalkeen_valoisa(self):
        peli = pomohuoneeseen(GOLDEN_TORIZO, 1)
        self.assertGreater(taustan_kirkkaus(peli), 0)
        alakertaan(peli)
        self.assertEqual(taustan_kirkkaus(peli), 0)
        odota_taistelua(peli)
        valo = taustan_kirkkaus(peli)
        ammu_kunnes(peli, lambda: peli.lue("BR_Pomo") > GOLDEN_TORIZO, ohjuksilla=False)
        self.assertEqual(peli.lue("V2_Vaihe"), 3)
        self.assertGreaterEqual(taustan_kirkkaus(peli), valo)
        self.assertTrue(poistu(peli, GOLDEN_TORIZO))


class Tavallinen(unittest.TestCase):
    def test_ilman_kytkinta_pomo_on_alkuperainen(self):
        peli = taisteluun(0)
        self.assertEqual(peli.lue("Enemy_health"), 13500)
        ammu_pomoon(peli, OHJUS)
        self.assertEqual(peli.lue("Enemy_health"), 13500)
        self.assertFalse(peli.lue("Torizo_behavioralProperties") & 0x1000, "väistää eikä nappaa")
        peli.aja_kunnes(lambda: peli.lue("Torizo_function") == osoite(peli, "Function_GoldenTorizo_NormalMovement"), 100)
        kaskylista(peli, "InstList_GoldenTorizo_CaughtSuper_FacingLeft_LeftLegFwd")
        peli.aja_kunnes(lambda: ammukset(peli, "EnemyProjectile_GoldenTorizoSuperMissile"), 60)
        for _ in range(600):
            peli.kirjoita("Energy", 1499)
            peli.aja(1)
            self.assertTrue(set(lattia(peli)) <= set(LATTIAN_LOHKOT))
            self.assertFalse(ammukset(peli, "V2_Ammus_KultainenAalto") + ammukset(peli, "V2_Ammus_Ohjus"))


if __name__ == "__main__":
    unittest.main()
