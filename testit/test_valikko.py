"""Boss rushin valinta valikosta, kello, tallennuksen esto ja tulosten näyttö."""
import unittest

from ajuri import Peli, MUISTI_SRAM

TYHJA = 0x2C0F


def asetusvalikko():
    peli = Peli()
    peli.aja_pelitilaan(4, hakkaa=("start",))
    peli.aja_pelitilaan(2, hakkaa=("a",))
    peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == 3)
    peli.aja(8)
    return peli


def tallennushuoneeseen(peli):
    """Aloitus Brinstarin tallennushuoneesta: siinä ei ole vihollisia eikä BG3-efektiä."""
    peli.kirjoita("AreaIndex", 1)
    peli.kirjoita("LoadStationIndex", 0)


def boss_rush():
    peli = asetusvalikko()
    tallennushuoneeseen(peli)
    peli.paina("alas")
    peli.paina("a")
    peli.aja_pelitilaan(8)
    return peli


def aseta_kello(peli, minuutit, sekunnit, ruudut):
    peli.kirjoita("BR_KelloMinuutit", minuutit)
    peli.kirjoita("BR_KelloSekunnit", sekunnit)
    peli.kirjoita("BR_KelloRuudut", ruudut)


def kello(peli):
    return tuple(peli.lue(f"BR_Kello{osa}") for osa in ("Minuutit", "Sekunnit", "Ruudut"))


def laatat(tavut):
    return [int.from_bytes(tavut[i:i + 2], "little") for i in range(0, len(tavut), 2)]


def teksti(tavut):
    """HUDin ja viestien laatat tekstinä."""
    merkit = {0x0F: " ", 0x70: ":", 0x71: ".", 0x72: "/", 0x09: "0"}
    merkit |= {n: str(n + 1) for n in range(9)} | {0xE0 + n: chr(65 + n) for n in range(26)}
    return "".join(merkit.get(laatta & 0x3FF, "#") for laatta in laatat(tavut))


def hud(peli, rivi):
    return teksti(peli.lue_tavut(f"HUDTilemap_Row{rivi}Minimap", 12))


def bg3(peli, rivi):
    """BG3-kerroksen rivi näytönohjaimen muistista."""
    alku = (0x5800 + rivi * 0x20) * 2
    return teksti(peli.vram()[alku:alku + 64])


class Valikko(unittest.TestCase):
    def test_nuolet_kiertavat_rivit_naytossa_olevassa_jarjestyksessa(self):
        peli = asetusvalikko()
        korkeudet = []
        for _ in range(7):
            korkeudet.append(peli.lue("GameOptionsMenuObject_YPositions") or peli.lue(
                peli.osoite("GameOptionsMenuObject_YPositions") + 14))
            peli.paina("alas")
        self.assertEqual(korkeudet, [0x30, 0x48, 0x68, 0x80, 0x98, 0xB0, 0x30])
        peli.paina("ylos")
        self.assertEqual(peli.lue("MenuOptionIndex"), 0)
        peli.paina("ylos")
        self.assertEqual(peli.lue("MenuOptionIndex"), 4)

    def test_boss_rush_ohittaa_intron(self):
        peli = boss_rush()
        self.assertEqual(peli.lue("BR_Tila"), 1)
        self.assertEqual(peli.lue("RoomPointer"), 0xA184)

    def test_start_game_aloittaa_tavallisen_pelin_introsta(self):
        peli = asetusvalikko()
        peli.kirjoita("BR_Tila", 0)
        peli.paina("a")
        peli.aja_pelitilaan(0x1E)
        self.assertEqual(peli.lue("BR_Tila"), 0)

    def test_valikon_avaaminen_nollaa_tilan(self):
        peli = asetusvalikko()
        peli.kirjoita("BR_Tila", 1)
        peli.paina("b")
        peli.aja_pelitilaan(4)
        peli.aja_pelitilaan(2, hakkaa=("a",))
        peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == 3)
        self.assertEqual(peli.lue("BR_Tila"), 0)

    def test_muut_asetukset_toimivat(self):
        peli = asetusvalikko()
        alussa = peli.lue_tavut("GameOptionsMenuTilemap", 0x800)
        for painallukset, tila in ((4, 7), (5, 8)):  # ohjaimen asetukset, erikoisasetukset
            for _ in range(painallukset):
                peli.paina("alas")
            peli.paina("a")
            peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == tila)
            peli.aja(8)
            peli.paina("ylos")  # viimeinen rivi on paluu
            peli.paina("a")
            peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == 3)
            peli.aja(8)
            self.assertEqual(peli.lue_tavut("GameOptionsMenuTilemap", 0x800), alussa)
            while peli.lue("MenuOptionIndex"):
                peli.paina("ylos")

    def test_kielen_vaihto_korostaa_oikean_rivin(self):
        peli = asetusvalikko()
        paletti = lambda rivi: peli.lue(peli.osoite("GameOptionsMenuTilemap") + rivi * 64 + 8) & 0x1C00
        self.assertEqual([paletti(r) for r in (5, 8, 12, 13, 15, 16)], [0, 0, 0, 0, 0x400, 0x400])
        for _ in range(3):
            peli.paina("alas")
        peli.paina("a")
        self.assertEqual(peli.lue("AltText"), 1)
        self.assertEqual([paletti(r) for r in (5, 8, 12, 13, 15, 16)], [0, 0, 0x400, 0x400, 0, 0])


class Kello(unittest.TestCase):
    def test_kello_kay_vain_luvalla(self):
        peli = boss_rush()
        peli.aja(100)
        self.assertEqual(kello(peli), (0, 0, 0))
        peli.kirjoita("BR_KelloKay", 1)
        peli.aja(700)
        self.assertEqual(kello(peli), (0, 11, 40))
        peli.kirjoita("BR_KelloKay", 0)
        peli.aja(100)
        self.assertEqual(kello(peli), (0, 11, 40))

    def test_minuutti_vaihtuu_ja_katto_pitaa(self):
        peli = boss_rush()
        peli.kirjoita("BR_KelloKay", 1)
        aseta_kello(peli, 60, 59, 59)
        peli.aja(1)
        self.assertEqual(kello(peli), (61, 0, 0))
        aseta_kello(peli, 99, 59, 58)
        peli.aja(300)
        self.assertEqual(kello(peli), (99, 59, 59))

    def test_hud_nayttaa_pomon_ja_ajan(self):
        peli = boss_rush()
        peli.kirjoita("BR_Pomo", 2)
        aseta_kello(peli, 2, 34, 0)
        peli.aja(2)
        self.assertEqual([hud(peli, r) for r in (1, 2, 3)], ["BOSS  ", " 3/10 ", " 2:34 "])
        himmea = laatat(peli.lue_tavut("HUDTilemap_Row3Minimap", 10))[1]
        peli.kirjoita("BR_Pomo", 9)
        aseta_kello(peli, 12, 5, 0)
        peli.kirjoita("BR_KelloKay", 1)
        peli.aja(2)
        self.assertEqual([hud(peli, r) for r in (2, 3)], ["10/10 ", "12:05 "])
        self.assertEqual(himmea & 0x1C00, 0x1400)
        self.assertEqual(laatat(peli.lue_tavut("HUDTilemap_Row3Minimap", 10))[1] & 0x1C00, 0x0C00)

    def test_tauko_pysayttaa_kellon(self):
        peli = boss_rush()
        peli.kirjoita("BR_KelloKay", 1)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        ennen = kello(peli)
        peli.aja(120)
        self.assertEqual(kello(peli), ennen)
        self.assertEqual(hud(peli, 1), "BOSS  ")

    def test_tavallisen_pelin_kartta_sailyy(self):
        peli = Peli()
        peli.aloita_peli()
        peli.aja(30)
        self.assertNotIn("BOSS", hud(peli, 1))
        self.assertIn("#", hud(peli, 1))


class Tallennus(unittest.TestCase):
    def tallenna_asemalla(self, peli):
        """Hyppää tallennusaseman päällä ja vastaa kyllä. Palauttaa, muuttuiko tallennusmuisti."""
        peli.aja(300)
        ennen = bytes(peli._muistit[MUISTI_SRAM])
        tallennuksia = 0
        for _ in range(4):
            peli.aja(20, "a")
            peli.aja(120)
            peli.paina("a")
            peli.aja(240)
            tallennuksia = bytes(peli._muistit[MUISTI_SRAM]) != ennen
            if tallennuksia:
                break
        return tallennuksia

    def test_tavallinen_peli_tallentaa(self):
        peli = asetusvalikko()
        tallennushuoneeseen(peli)
        peli.kirjoita("SRAMMirror_LoadingGameState", 5)
        peli.paina("a")
        peli.aja_pelitilaan(5)
        tallennushuoneeseen(peli)
        peli.aja_pelitilaan(8, hakkaa=("start",))
        self.assertTrue(self.tallenna_asemalla(peli))

    def test_boss_rush_ei_tallenna(self):
        self.assertFalse(self.tallenna_asemalla(boss_rush()))


class Tulokset(unittest.TestCase):
    def tulokset(self):
        peli = boss_rush()
        aseta_kello(peli, 20, 52, 41)
        peli.kirjoita("BR_KelloKay", 1)
        peli.kirjoita("BR_Valmis", 1)
        peli.aja(30)
        return peli

    def test_tulokset_odottavat_valoa_ja_kello_seisoo(self):
        peli = self.tulokset()
        self.assertNotIn("CLEAR TIME", bg3(peli, 9))
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        self.assertEqual(bg3(peli, 9).strip("# "), "CLEAR TIME")
        self.assertEqual(bg3(peli, 11).strip("# "), "20:52.68")
        self.assertNotIn("PRESS START", bg3(peli, 18))
        peli.aja(80)
        self.assertEqual(bg3(peli, 18).strip("# "), "PRESS START")

    def test_start_kelpaa_vasta_kun_teksti_nakyy(self):
        peli = self.tulokset()
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        peli.paina("start")
        peli.aja(80)
        self.assertEqual(peli.lue("GameState"), 8)
        self.assertEqual(peli.lue("BR_TulosLoppu"), 0)
        peli.paina("start")
        peli.aja_pelitilaan(1)
        self.assertEqual(peli.lue("BR_Tila"), 0)
        self.assertEqual(kello(peli), (0, 0, 0))


if __name__ == "__main__":
    unittest.main()
