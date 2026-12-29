"""Training Groundsin runko: valikkorivi, lista, huone, yritys, maali, ovi, tauko, hidastus, kuolema ja ennätykset."""
import unittest

from ajuri import Peli
from kierros import aloita_kierros
from test_valikko import asetusvalikko
from tgapu import (ASETUKSET, HIDASTUS, LISTA, NAPIT, RIVI_TG, SEKOITUS, aja_malli, harjoitus, huoneeseen, lista, listalle, odota_huone,
                   odota_lista)
import tg

WJ1, WJ2 = 0, 1
SB2 = 36                                                # Spring Ball -hyppy, helppo


def sivut():
    """Listan sivut: olemassa olevat tekniikat järjestyksessä."""
    tasot = {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")}
    return [rivit for sivu in tg.SIVUT.values()
            if (rivit := [t for t in sivu if (tg.KOODI / f"{t}.asm").is_file() and tg.listalla(t, tasot)])]


def kartan_rivi(peli, rivi):
    return peli.lue_tavut(peli.osoite("GameOptionsMenuTilemap") + rivi * 64, 64)[::2]


def pelaa_maaliin(peli):
    """Wall jump, taso 2, pelaajan napeilla: samat kuin mallissa."""
    for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "walljump_2.txt"):
        for _ in range(ruutuja):
            ennen = peli.lue("TG_Ruudut")
            while peli.lue("TG_Ruudut") == ennen:
                peli.aja(1, *[n for n, b in tg.NAPIT.items() if bitit & b])
            if peli.lue("TG_Maalissa"):
                return


class Lista(unittest.TestCase):
    def test_rivi_avaa_listan_ja_b_palaa(self):
        peli = asetusvalikko()
        while peli.lue("MenuOptionIndex") != RIVI_TG:
            peli.paina("alas")
        peli.paina("a")
        odota_lista(peli)
        self.assertEqual(peli.lue("TG_Valikossa"), 1)
        peli.paina("b")
        peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == ASETUKSET, 300)

    def rivit(self, peli):
        """Alas painamalla kuljettu kierros sivulla: [(kohta, rivi ruudulla, sulut näkyvissä)]. Osoittimen rivillä on aina nimi."""
        osoitin = peli.osoite("GameOptionsMenuObject_YPositions") + 2 * 7
        kuljetut = []
        while not kuljetut or peli.lue("TG_Kohta") != kuljetut[0][0]:
            peli.aja(2)
            rivi = (peli.lue(osoitin) - 4) // 8
            laatat = kartan_rivi(peli, rivi)
            self.assertNotEqual(laatat[3], 0x0F, (peli.lue("TG_Kohta"), "nimi puuttuu"))
            kuljetut.append((peli.lue("TG_Kohta"), rivi, 0x8A in laatat[21:30]))
            self.assertLess(len(kuljetut), 20)
            peli.paina("alas")
        return kuljetut

    def test_sivut_ovat_aiheittain_ja_kohdistin_kiertaa(self):
        """Osoitin, nimi ja sulut ovat samalla rivillä, ja sivulla ovat vain olemassa olevat tekniikat järjestyksessä.

        Lopputasot ovat tässä lukossa, joten niiden rivillä ei ole sulkuja."""
        peli = lista()
        for sivu in sivut():
            with self.subTest(sivu):
                tekniikat = [(tg.TEKNIIKAT.index(t), 7 + k, t not in tg.LOPUT) for k, t in enumerate(sivu)]
                self.assertEqual(self.rivit(peli), tekniikat + [(HIDASTUS + k, 19 + k, False) for k in range(5)])
                peli.paina("ylos")
                self.assertEqual(peli.lue("TG_Kohta"), SEKOITUS)
                for _ in range(5):
                    peli.paina("ylos")
                self.assertEqual(peli.lue("TG_Kohta"), tekniikat[-1][0])
                peli.kirjoita("TG_Kohta", tekniikat[0][0])
                peli.paina("r")
        self.assertEqual(peli.lue("TG_ListaSivu"), 0, "viimeiseltä sivulta ensimmäiselle")

    def test_sivun_numero_kertoo_montako_sivua_on(self):
        """Nimirivillä näkyvät vain saman ryhmän sivut, joten muista kertoo vain numero."""
        peli = lista()
        osoite = peli.osoite("TG_ValikkoMerkit")
        kohta = (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)
        for k in range(len(sivut())):
            teksti = f"PAGE {k + 1} OF {len(sivut())}"
            peli.aja(2)
            self.assertEqual(peli.lue("TG_ListaSivu"), k)
            self.assertEqual(list(kartan_rivi(peli, 5)[3:3 + len(teksti)]), [peli._rom[kohta + ord(m) - 0x20] for m in teksti])
            peli.paina("r")

    def test_sivu_vaihtuu_samalle_riville_tai_viimeiselle(self):
        peli = lista()
        maara = len(sivut())
        for nappi, suunta in (("r", 1), ("l", -1)):
            for alku in range(maara):
                for rivi in range(len(sivut()[alku])):
                    peli.kirjoita("TG_ListaSivu", alku)
                    peli.kirjoita("TG_Kohta", tg.TEKNIIKAT.index(sivut()[alku][rivi]))
                    peli.paina(nappi)
                    uusi = sivut()[(alku + suunta) % maara]
                    self.assertEqual(peli.lue("TG_Kohta"), tg.TEKNIIKAT.index(uusi[min(rivi, len(uusi) - 1)]))
        peli.kirjoita("TG_Kohta", NAPIT)
        sivu = peli.lue("TG_ListaSivu")
        peli.paina("r")
        self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_ListaSivu")), (NAPIT, (sivu + 1) % maara))

    def test_taso_vaihtuu_ja_kiertaa(self):
        peli = lista()
        for odotettu in (1, 2, 3, 4, 0):
            peli.paina("oikea")
            self.assertEqual(peli.lue("TG_Taso"), odotettu)
        peli.paina("vasen")
        self.assertEqual(peli.lue("TG_Taso"), 4)

    def test_kytkimet(self):
        peli = lista()
        peli.kirjoita("TG_Kohta", HIDASTUS)
        peli.paina("a")
        self.assertEqual(peli.lue("TG_Hidastus"), 1)
        peli.kirjoita("TG_Kohta", NAPIT)
        peli.paina("oikea")
        self.assertEqual(peli.lue("TG_NaytaNapit"), 0)


class Huone(unittest.TestCase):
    def test_viiva_aloittaa_ajan_ja_paluu_aloittaa_alusta(self):
        peli = harjoitus(WJ2)
        peli.aja(60)
        self.assertEqual((peli.lue("TG_Kesken"), peli.lue("TG_OhjeNakyy")), (0, 1))
        peli.aja(40, "oikea")
        self.assertEqual((peli.lue("TG_Kesken"), peli.lue("TG_OhjeNakyy")), (1, 0))
        peli.aja(200)
        self.assertGreater(peli.lue("TG_Aika"), 190)
        peli.aja(60, "vasen")
        peli.aja(45, "oikea")
        self.assertLess(peli.lue("TG_Aika"), 60)

    def test_maali_tekee_ennatyksen_ja_ovi_vie_seuraavalle_tasolle(self):
        peli = harjoitus(WJ2)
        pelaa_maaliin(peli)
        self.assertEqual(peli.lue("TG_Maalissa"), 2)
        aika = peli.lue("TG_Aika")
        self.assertEqual(peli.lue(peli.osoite("TG_Ennatykset") + 2 * WJ2), aika)
        sram = peli.sram()
        self.assertEqual(sram[0x1400:0x1402], b"TG")
        peli.aja(30)
        peli.paina("x")
        peli.aja(30)
        peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 200, "oikea")
        peli.aja_kunnes(lambda: not peli.lue("TG_Siirto") and peli.lue("GameState") in (2, 8), 900)
        self.assertEqual(peli.lue("TG_Huone"), WJ2 + 1)
        odota_huone(peli)
        peli.aja(30)
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(40)
        peli.paina("select")
        odota_lista(peli)
        self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), (0, 2), "kohdistin on tasolla, jolta poistuttiin")

    def test_ennatys_sailyy_ja_rikkinainen_lohko_nollataan(self):
        for riko in (False, True):
            with self.subTest(riko=riko):
                peli = harjoitus(WJ2)
                pelaa_maaliin(peli)
                aika = peli.lue("TG_Aika")
                if riko:
                    peli.kirjoita(0x701408 + 2 * WJ2, aika + 1)
                sram = peli.sram()[0x1400:0x1500]
                peli = Peli()
                peli.kirjoita_tavut(0x701400, sram)
                listalle(peli)
                self.assertEqual(peli.lue(peli.osoite("TG_Ennatykset") + 2 * WJ2), 0 if riko else aika)

    def test_hidastettu_maali_ei_ole_ennatys(self):
        peli = harjoitus(WJ2)
        peli.kirjoita("TG_Hidastus", 1)
        ruutu = peli.ruutu
        pelaa_maaliin(peli)
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        self.assertGreater(peli.ruutu - ruutu, 2 * peli.lue("TG_Aika"))
        self.assertEqual(peli.lue(peli.osoite("TG_Ennatykset") + 2 * WJ2), 0)

    def test_hidastus_ei_hukkaa_yhden_ruudun_painallusta(self):
        for viive in (0, 1):
            with self.subTest(viive=viive):
                peli = harjoitus(WJ2)
                peli.kirjoita("TG_Hidastus", 1)
                peli.aja(41 + viive)
                peli.aja(1, "a")
                peli.aja(6)
                self.assertIn(peli.lue("MovementType") & 0xFF, (2, 6))

    def test_energia_ei_lopu_helpoilla_tasoilla(self):
        peli = harjoitus(WJ2)
        peli.kirjoita("Energy", 0)
        peli.aja(5)
        self.assertEqual((peli.lue("Energy"), peli.lue("TG_Siirto")), (99, 0))

    def test_kuolema_aloittaa_vaikean_huoneen_alusta(self):
        peli = harjoitus(WJ2)
        peli.kirjoita("TG_Huone", 3)                # kuolema katsoo vain tason numeroa
        peli.kirjoita("Energy", 0)
        peli.aja(5)
        self.assertEqual(peli.lue("TG_Siirto"), 1)


class MallinAlku(unittest.TestCase):
    def malliin(self, *napit):
        """Pyytää mallin ja pitää napit pohjassa siihen asti, että kuva on kirkastunut."""
        peli = harjoitus(WJ2)
        peli.kirjoita("TG_MalliPyynto", 1)
        kirkastui = 0
        while not (peli.lue("GameState") == 8 and kirkastui):
            peli.aja(1, *napit)
            kirkastui += peli.lue("GameState") == 7
            self.assertLess(kirkastui, 100)
        return peli

    def test_pohjassa_oleva_nappi_ei_siirra_samusta_mallin_alusta(self):
        for napit in ((), ("vasen",), ("oikea",)):
            with self.subTest(napit=napit):
                peli = self.malliin(*napit)
                self.assertEqual((peli.lue("TG_Malli"), peli.lue("SamusXPosition")), (2, 40))
                peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 3, 600)
                self.assertEqual(peli.lue("TG_Maalissa"), 1)


class Ohje(unittest.TestCase):
    def test_tasojen_ohjeet_mahtuvat_tauosta_kertovan_rivin_ylapuolelle(self):
        """Ohje alkaa riviltä 10, rivi 13 jää tyhjäksi ja rivillä 14 lukee, että poistuminen on tauolla."""
        peli = lista()

        def rom(osoite, tavuja):
            kohta = (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)
            return peli._rom[kohta:kohta + tavuja]
        katsottu = 0
        for i in range(len(tg.TEKNIIKAT)):
            tiedot = int.from_bytes(rom(peli.osoite("TG_Tekniikat") + 3 * i, 3), "little")
            if not tiedot:
                continue
            tasoja = sum((tg.KARTAT / f"{tg.TEKNIIKAT[i]}_{n}.txt").is_file() for n in range(1, 6))
            osia = tasoja if tg.TEKNIIKAT[i] in tg.LOPUT else 0
            for taso in range(tasoja):
                siirto = 18 * taso if osia else 2 * taso                # lopputason jokaisella osalla on oma taulukko: %TG_Osa
                ohje = int.from_bytes(rom(tiedot + 14 + siirto, 2), "little")           # !TGK_Ohjeet
                if osia:
                    self.assertGreaterEqual(ohje, 0x8000, (i, taso + 1))
                if ohje:
                    teksti = rom(tiedot & 0xFF0000 | ohje, 120).split(b"\0")[0]
                    self.assertLessEqual(teksti.count(b"\n"), 2, (i, taso + 1, teksti))
                    katsottu += 1
        self.assertGreater(katsottu, 40)


class Tauko(unittest.TestCase):
    def tauolle(self, peli):
        peli.aja(30)
        peli.aja_pelitilaan(0xF, hakkaa=("start",))
        peli.aja(40)

    def test_select_palaa_listaan(self):
        peli = harjoitus(WJ1)
        self.tauolle(peli)
        peli.paina("select")
        odota_lista(peli)
        self.assertEqual((peli.lue("TG_Tila"), peli.lue("TG_Valikossa"), peli.lue("TG_Kohta")), (0, 1, 0))
        huoneeseen(peli, WJ2)
        self.assertEqual(peli.lue("TG_Huone"), WJ2)

    def painikkeet(self, peli):
        """Tauon alareunan rivi 26 tekstinä."""
        rivi = peli.lue_tavut(peli.osoite("PauseMenuTilemap") + 26 * 64, 64)
        sanat = [int.from_bytes(rivi[i:i + 2], "little") for i in range(0, 64, 2)]
        return "".join(chr(sana - 0x2430 + 65) if 0x2430 <= sana < 0x244A else " " if sana == 0x2801 else "?" for sana in sanat)

    def test_tauko_kertoo_napit_eika_start_muuta_niita(self):
        peli = harjoitus(WJ1)
        self.tauolle(peli)
        napit = " LEAVE ROOM  RESUME  WATCH DEMO "
        self.assertEqual(self.painikkeet(peli), napit)
        for _ in range(20):
            peli.aja(1, "start")
            if peli.lue("GameState") == 0x10:
                break
        peli.aja(1)
        self.assertEqual((peli.lue("GameState"), self.painikkeet(peli)), (0x10, napit))
        self.assertEqual(peli.lue("PauseMenu_ButtonPressedHighlightTimer"), 0)

    def test_boss_rushin_tauolla_on_valikon_painikkeet(self):
        peli = aloita_kierros()
        self.tauolle(peli)
        self.assertEqual(self.painikkeet(peli), " MAIN MENU   RESUME             ")

    def test_x_kaynnistaa_mallin_ja_nappi_lopettaa_sen(self):
        peli = harjoitus(WJ2)
        self.tauolle(peli)
        peli.paina("x")
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 900)
        peli.aja(100)
        self.assertGreater(peli.lue("SamusXPosition"), 60)
        peli.paina("a")
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 0, 100)
        peli.aja(10)
        odota_huone(peli)
        self.assertEqual(peli.lue("SamusXPosition"), 40)

    def test_start_heti_tauon_jalkeen_ei_jumita_mallin_pyyntoa(self):
        """Startia painetaan juuri, kun X on sulkenut tauon eikä malli ole vielä alkanut."""
        peli = harjoitus(WJ2)
        self.tauolle(peli)
        peli.paina("x")
        peli.aja_pelitilaan(0x12)
        while peli.lue("GameState") == 0x12:
            ennen = peli.tallenna()
            peli.aja(1)
        for viive in range(3):
            with self.subTest(viive=viive):
                peli.lataa(ennen)
                peli.aja(viive)
                peli.aja(2, "start")
                peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 900)

    def test_kuolema_toisen_tauon_alkaessa_ei_jumita_taukoa(self):
        """Tasoilla 4 ja 5 kuolema aloittaa huoneen alusta, ja peli sulkee tauon itse pitämällä Startia pohjassa. Sen on kelvattava,
        vaikka edellinen tauko suljettiin samalla napilla."""
        peli = harjoitus(WJ1 + 3)
        self.tauolle(peli)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        peli.aja(30)
        peli.aja_pelitilaan(0xC, hakkaa=("start",))
        peli.kirjoita("Energy", 0)
        peli.aja(3)
        self.assertEqual(peli.lue("TG_Siirto"), 1)
        peli.aja_pelitilaan(0xF)
        peli.aja_kunnes(lambda: peli.lue("GameState") == 8 and not peli.lue("TG_Siirto"), 900)
        self.assertEqual(peli.lue("SamusXPosition"), 40)

    def test_ylospain_lentavat_vihollisen_ammukset_eivat_jumita_taukoa(self):
        """Huoneen tila tehdään latauksessa samaan muistiin, jossa pelin aikana ovat ammusten nopeudet. Tauolta palatessa ja X-Rayssa
        peli lukee tilaa, joten sen on oltava silloin jo muualla."""
        peli = harjoitus(0)
        for k in range(18):
            peli.kirjoita(peli.osoite("EnemyProjectile_YVelocity") + 2 * k, 0xFF00)
        tila = 0x8F0000 + peli.lue("RoomStatePointer")
        self.assertGreaterEqual(tila, 0x8F8000)
        self.tauolle(peli)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        ennen = peli.lue("TG_Ruudut")
        peli.aja(30)
        self.assertGreater(peli.lue("TG_Ruudut"), ennen + 20)

    def test_start_jatkaa_harjoitusta(self):
        peli = harjoitus(WJ1)
        self.tauolle(peli)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        peli.aja(40)
        self.assertEqual((peli.lue("TG_Siirto"), peli.lue("TG_Huone")), (0, WJ1))


class MalliTauolta(unittest.TestCase):
    """X tauolla käynnistää mallin. Spring Ballin malli käy itsekin tauolla ja jatkuu, kun kuva himmenee ja kirkastuu."""

    def maaliin(self, huone, omat_napit=False, hidastus=False):
        peli = harjoitus(huone)
        if omat_napit:
            hyppy, juoksu = peli.lue("JumpBinding"), peli.lue("DashBinding")
            peli.kirjoita("JumpBinding", juoksu)
            peli.kirjoita("DashBinding", hyppy)
        peli.kirjoita("TG_Hidastus", int(hidastus))
        Tauko.tauolle(self, peli)
        peli.paina("x")
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 900)
        self.assertEqual(peli.lue("SamusXPosition"), 40)
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 3, 2000)
        self.assertEqual(peli.lue("TG_Maalissa"), 1)

    def test_vanha_nauha(self):
        self.maaliin(WJ2)

    def test_vanha_nauha_omilla_napeilla(self):
        self.maaliin(WJ2, omat_napit=True)

    def test_spring_ball(self):
        self.maaliin(SB2)

    def test_spring_ball_omilla_napeilla(self):
        self.maaliin(SB2, omat_napit=True)

    def test_spring_ball_hidastettuna(self):
        self.maaliin(SB2, hidastus=True)

    def test_nappi_lopettaa_mallin_myos_tauolla(self):
        peli = harjoitus(SB2)
        peli.kirjoita("TG_MalliPyynto", 1)
        for tila in (0xC, 0xD, 0xE, 0xF, 0x10, 0x11, 0x12):
            peli.aja_kunnes(lambda: peli.lue("GameState") == tila and peli.lue("TG_Malli") == 2, 1200)
            ennen = peli.tallenna()
            with self.subTest(tila=tila):
                if tila in (0xC, 0xF, 0x12):                    # muut kestävät vain muutaman ruudun
                    peli.aja(3)
                peli.paina("b")
                peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 0, 300)
                odota_huone(peli)
                self.assertEqual(peli.lue("SamusXPosition"), 40)
            peli.lataa(ennen)


class Asetukset(unittest.TestCase):
    def test_malli_toimii_omilla_napeilla(self):
        peli = harjoitus(WJ2)
        hyppy, juoksu = peli.lue("JumpBinding"), peli.lue("DashBinding")
        peli.kirjoita("JumpBinding", juoksu)
        peli.kirjoita("DashBinding", hyppy)
        self.assertEqual(aja_malli(peli)[0], 1)


class MuutTilat(unittest.TestCase):
    def test_tavallinen_peli_harjoituksen_jalkeen(self):
        peli = harjoitus(WJ1)
        peli.aja(60)
        Tauko.tauolle(self, peli)
        peli.paina("select")
        odota_lista(peli)
        peli.paina("b")
        peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, 3), 900)
        self.assertEqual((peli.lue("TG_Tila"), peli.lue("BR_Tila")), (0, 0))
        while peli.lue("MenuOptionIndex") != 0:
            peli.paina("alas")
        peli.kirjoita("SRAMMirror_LoadingGameState", 5)
        peli.aja_pelitilaan(8, hakkaa=("start",))
        self.assertEqual((peli.lue("TG_Tila"), peli.lue("CollectedItems")), (0, 0))

    def test_boss_rush_ei_ole_harjoitus(self):
        peli = aloita_kierros()
        self.assertEqual(peli.lue("TG_Tila"), 0)


if __name__ == "__main__":
    unittest.main()
