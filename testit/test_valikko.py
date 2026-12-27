"""Boss rushin valinta valikosta, kello, tallennuksen esto ja tulosten näyttö."""
import unittest

from ajuri import Peli
from kierros import aloita_kierros, huone, kello, kierros_valikosta, kokonaisaika, pomoajat


def asetusvalikko():
    peli = Peli()
    peli.asetusvalikkoon()
    peli.aja(8)
    return peli


def aseta_kello(peli, minuutit, sekunnit, ruudut):
    peli.kirjoita("BR_KelloMinuutit", minuutit)
    peli.kirjoita("BR_KelloSekunnit", sekunnit)
    peli.kirjoita("BR_KelloRuudut", ruudut)


def laatat(tavut):
    return [int.from_bytes(tavut[i:i + 2], "little") for i in range(0, len(tavut), 2)]


def teksti(tavut):
    """HUDin ja viestien laatat tekstinä."""
    merkit = {0x0F: " ", 0x0E: " ", 0x70: ":", 0x71: ".", 0x72: "/", 0x09: "0"}
    merkit |= {n: str(n + 1) for n in range(9)} | {0xE0 + n: chr(65 + n) for n in range(26)}
    return "".join(merkit.get(laatta & 0x3FF, "#") for laatta in laatat(tavut))


def hud(peli, rivi):
    return teksti(peli.lue_tavut(f"HUDTilemap_Row{rivi}Minimap", 12))


def bg3(peli, rivi):
    """BG3-kerroksen rivi näytönohjaimen muistista."""
    alku = (0x5800 + rivi * 0x20) * 2
    return teksti(peli.vram()[alku:alku + 64])


def tulosrivi(peli, rivi):
    """Tulosten rivi sarakkeista 4-26: 15 merkkiä tekstiä ja 8 merkkiä aikaa."""
    return bg3(peli, rivi)[4:27]


class Valikko(unittest.TestCase):
    def test_nuolet_kiertavat_rivit_naytossa_olevassa_jarjestyksessa(self):
        peli = asetusvalikko()
        korkeudet = []
        for _ in range(8):
            korkeudet.append(peli.lue("GameOptionsMenuObject_YPositions") or peli.lue(
                peli.osoite("GameOptionsMenuObject_YPositions") + 14))
            peli.paina("alas")
        self.assertEqual(korkeudet, [0x30, 0x48, 0x60, 0x78, 0x88, 0xA0, 0xB8, 0x30])
        peli.paina("ylos")
        self.assertEqual(peli.lue("MenuOptionIndex"), 0)
        peli.paina("ylos")
        self.assertEqual(peli.lue("MenuOptionIndex"), 4)

    def test_boss_rush_ohittaa_intron(self):
        peli = Peli()
        kierros_valikosta(peli)
        self.assertEqual(peli.lue("BR_Tila"), 1)
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Aloitus"))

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
        # ohjaimen asetuksissa paluu on toiseksi viimeinen rivi, erikoisasetuksissa viimeinen
        for painallukset, tila, paluu in ((5, 7, 2), (6, 8, 1)):
            for _ in range(painallukset):
                peli.paina("alas")
            peli.paina("a")
            peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == tila)
            peli.aja(8)
            for _ in range(paluu):
                peli.paina("ylos")
                peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == tila)
            peli.paina("a")
            peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == 3)
            peli.aja(8)
            self.assertEqual(peli.lue_tavut("GameOptionsMenuTilemap", 0x800), alussa)
            while peli.lue("MenuOptionIndex"):
                peli.paina("ylos")

    def test_kielen_vaihto_korostaa_oikean_rivin(self):
        peli = asetusvalikko()
        paletti = lambda rivi: peli.lue(peli.osoite("GameOptionsMenuTilemap") + rivi * 64 + 8) & 0x1C00
        self.assertEqual([paletti(r) for r in (5, 8, 11, 14, 15, 16, 17)], [0, 0, 0, 0, 0, 0x400, 0x400])
        for _ in range(4):
            peli.paina("alas")
        peli.paina("a")
        self.assertEqual(peli.lue("AltText"), 1)
        self.assertEqual([paletti(r) for r in (5, 8, 11, 14, 15, 16, 17)], [0, 0, 0, 0x400, 0x400, 0, 0])


class Kello(unittest.TestCase):
    def kellon_paletti(self, peli):
        return laatat(peli.lue_tavut("HUDTilemap_Row3Minimap", 10))[1] & 0x1C00

    def test_kello_kay_vain_luvalla(self):
        peli = aloita_kierros()
        peli.aja(100)
        self.assertEqual(kello(peli), (0, 0, 0))
        peli.kirjoita("BR_KelloKay", 1)
        peli.aja(700)
        self.assertEqual(kello(peli), (0, 11, 40))
        peli.kirjoita("BR_KelloKay", 0)
        peli.aja(100)
        self.assertEqual(kello(peli), (0, 11, 40))

    def test_minuutti_vaihtuu_ja_katto_pitaa(self):
        peli = aloita_kierros()
        peli.kirjoita("BR_KelloKay", 1)
        aseta_kello(peli, 60, 59, 59)
        peli.aja(1)
        self.assertEqual(kello(peli), (61, 0, 0))
        aseta_kello(peli, 99, 59, 58)
        peli.aja(300)
        self.assertEqual(kello(peli), (99, 59, 59))

    def test_pomojen_ajat_laskevat_yhteen_kokonaisajan(self):
        peli = aloita_kierros()
        odotetut = [0] * 10
        for numero, (ennen_voittoa, voiton_jalkeen) in enumerate(((100, 50), (3700, 20), (1, 1))):
            peli.kirjoita("BR_KelloKay", 1)
            peli.aja(ennen_voittoa)
            peli.kirjoita("BR_Pomo", numero + 1)    # voitto: kello käy vielä ovelle asti
            peli.aja(voiton_jalkeen)
            peli.kirjoita("BR_KelloKay", 0)
            peli.aja(10)
            odotetut[numero] = ennen_voittoa + voiton_jalkeen
        self.assertEqual(pomoajat(peli), odotetut)
        self.assertEqual(kokonaisaika(peli), sum(odotetut))

    def test_hud_nayttaa_pomon_ja_ajan(self):
        peli = aloita_kierros()
        peli.kirjoita("BR_Pomo", 2)
        aseta_kello(peli, 2, 34, 0)
        peli.aja(2)
        self.assertEqual([hud(peli, r) for r in (1, 2, 3)], ["BOSS  ", " 3/10 ", " 2:34 "])
        self.assertEqual(self.kellon_paletti(peli), 0x1400)
        peli.kirjoita("BR_Pomo", 9)
        aseta_kello(peli, 12, 5, 0)
        peli.kirjoita("BR_KelloKay", 1)
        peli.aja(2)
        self.assertEqual([hud(peli, r) for r in (2, 3)], ["10/10 ", "12:05 "])
        self.assertEqual(self.kellon_paletti(peli), 0x0C00)

    def test_tauko_pysayttaa_kellon(self):
        peli = aloita_kierros()
        peli.kirjoita("BR_KelloKay", 1)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        ennen = kello(peli)
        peli.aja(120)
        self.assertEqual(kello(peli), ennen)
        self.assertEqual(hud(peli, 1), "BOSS  ")
        self.assertEqual(self.kellon_paletti(peli), 0x1400)
        peli.paina("start", pohjassa=12)
        peli.aja_pelitilaan(8)
        peli.aja(2)
        self.assertEqual(self.kellon_paletti(peli), 0x0C00)

    def test_tavallisen_pelin_kartta_sailyy(self):
        peli = Peli()
        peli.alkuun(Peli.aloita_peli)
        peli.aja(30)
        self.assertNotIn("BOSS", hud(peli, 1))
        self.assertIn("#", hud(peli, 1))


class Tallennus(unittest.TestCase):
    def test_vain_tavallinen_peli_tallentaa(self):
        for boss_rush_paalla in (0, 1):
            peli = Peli()
            peli.alkuun(Peli.aloita_peli)
            peli.kirjoita("BR_Tila", boss_rush_paalla)
            ennen = peli.sram()
            peli.kirjoita("GameState", 0x21)        # siirtymä Ceresistä: kuva pimenee ja peli tallennetaan
            peli.aja_pelitilaan(0x22)
            self.assertEqual(peli.sram() == ennen, bool(boss_rush_paalla))


class GameOver(unittest.TestCase):
    PIENI = {0x0F: " ", 0x8C: ":", 0x8A: "(", 0x8B: ")", 0x84: "!"} | {
        0x60 + n: str(n) for n in range(10)} | {0x6A + n: chr(65 + n) for n in range(26)}

    def rivit(self, peli):
        """Game Over -ruudun tilannerivi ja YES-rivin selite."""
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x1A)
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        kartta = peli.lue_tavut("MenuTilemap", 0x800)
        return ["".join(self.PIENI.get(l & 0x3FF, "#") for l in laatat(kartta[r * 64 + s * 2:r * 64 + 60])).strip()
                for r, s in ((14, 0), (20, 11))]

    def test_boss_rush_kertoo_mihin_kierros_paattyi(self):
        for pomo, aika, odotus in ((2, (12, 34, 0), "BOSS 3   TIME 12:34"), (9, (4, 5, 0), "BOSS 10  TIME  4:05")):
            peli = aloita_kierros()
            peli.kirjoita("BR_Pomo", pomo)
            aseta_kello(peli, *aika)
            self.assertEqual(self.rivit(peli), [odotus, "(START OVER)"])
        self.assertEqual(kello(peli), aika)
        peli.kirjoita_tavut("BR_PomoAjat", bytes(range(40)))
        peli.aja_pelitilaan(8, hakkaa=("a",))
        self.assertEqual(kello(peli), (0, 0, 0))
        self.assertEqual(pomoajat(peli), [0] * 10)

    def test_hard_nakyy_rivin_alussa(self):
        for pomo, aika, odotus in ((2, (12, 34, 0), "HARD  BOSS 3   TIME 12:34"), (9, (4, 5, 0), "HARD  BOSS 10  TIME  4:05")):
            peli = aloita_kierros()
            peli.kirjoita("BR_Vaikea", 1)
            peli.kirjoita("BR_Pomo", pomo)
            aseta_kello(peli, *aika)
            self.assertEqual(self.rivit(peli), [odotus, "(START OVER)"])
            rivi = peli.lue_tavut("MenuTilemap", 0x800)[14 * 64:15 * 64]
            nakyvat = [n for n, laatta in enumerate(laatat(rivi)) if laatta & 0x3FF != 0x0F]
            self.assertEqual((nakyvat[0], nakyvat[-1]), (4, 28), "rivi on keskellä")

    def test_tavallisen_pelin_tekstit_sailyvat(self):
        peli = Peli()
        peli.alkuun(Peli.aloita_peli)
        peli.aja(600)
        self.assertEqual(self.rivit(peli), ["FIND THE METROID LARVA!", "(RETURN TO GAME)"])


class Tulokset(unittest.TestCase):
    def tulokset(self):
        peli = aloita_kierros()
        aseta_kello(peli, 20, 52, 41)
        peli.kirjoita("BR_KelloKay", 1)
        peli.kirjoita("BR_Valmis", 1)
        peli.aja(30)
        return peli

    def test_tulokset_odottavat_valoa_ja_kello_seisoo(self):
        peli = self.tulokset()
        self.assertNotIn("CLEAR TIME", bg3(peli, 6))
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        self.assertEqual(tulosrivi(peli, 6), " CLEAR TIME    20:52.68")
        self.assertNotIn("PRESS START", bg3(peli, 19))
        aseta_kello(peli, 4, 38, 33)
        peli.aja(4)
        self.assertEqual(tulosrivi(peli, 6), " CLEAR TIME     4:38.55")
        peli.aja(80)
        self.assertEqual(tulosrivi(peli, 19).rstrip(), "   PRESS START")
        # Teksti myös näkyy, vaikka hallin oma efekti käyttäisi samaa kerrosta.
        rivi = peli.kuva().convert("RGB").crop((40, 48, 120, 56))
        oranssit = [vari for _, vari in rivi.getcolors() if vari[0] > 200 and 130 < vari[1] < 210 and vari[2] < 40]
        self.assertTrue(oranssit)

    def test_hard_nakyy_otsikossa(self):
        peli = self.tulokset()
        peli.kirjoita("BR_Vaikea", 1)
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        self.assertEqual(tulosrivi(peli, 6), " HARD CLEAR    20:52.68")
        self.assertEqual(tulosrivi(peli, 7), " " * 23)
        self.assertEqual(tulosrivi(peli, 8)[:13], " BOMB TORIZO ")

    def test_lista_nayttaa_jokaisen_pomon_ajan(self):
        peli = self.tulokset()
        for numero in range(10):                    # minuutit 0, 2, 4, ... ja ruudut 0, 397, 794, ...
            peli.kirjoita_tavut(peli.osoite("BR_PomoAjat") + 4 * numero,
                                (2 * numero).to_bytes(2, "little") + (397 * numero).to_bytes(2, "little"))
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        self.assertEqual([tulosrivi(peli, r) for r in range(7, 19)], [
            " " * 23,
            " BOMB TORIZO    0:00.00",
            " SPORE SPAWN    2:06.61",
            " KRAID          4:13.23",
            " CROCOMIRE      6:19.85",
            " PHANTOON       8:26.46",
            " BOTWOON       10:33.08",
            " DRAYGON       12:39.70",
            " GOLDEN TORIZO 14:46.31",
            " RIDLEY        16:52.93",
            " MOTHER BRAIN  18:59.55",
            " " * 23])

    def test_start_kelpaa_vasta_kun_teksti_nakyy(self):
        peli = self.tulokset()
        peli.kirjoita("BR_Valmis", 2)
        peli.aja(10)
        peli.paina("start")
        peli.aja(80)
        self.assertEqual(peli.lue("GameState"), 8)
        self.assertEqual(peli.lue("BR_TulosLoppu"), 0)
        peli.paina("a")
        self.assertEqual(peli.lue("BR_TulosLoppu"), 0, "A on hyppynappi eikä saa ohittaa tuloksia")
        peli.paina("start")
        peli.aja_pelitilaan(1)
        self.assertEqual(peli.lue("BR_Tila"), 0)
        self.assertEqual(kello(peli), (0, 0, 0))


if __name__ == "__main__":
    unittest.main()
