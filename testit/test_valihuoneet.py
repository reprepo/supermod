"""Vihjeet välihuoneissa: jokaiseen paikkaan pääsee pelkillä napeilla huonoimmalla arvonnalla, ja kolme avaa reitin."""
import unittest
from collections import Counter

from huoneapu import PELAAMINEN, HuonePeli, vali_ovi_y, vali_tiedot
from kierros import MOTHER_BRAIN, aloita_kierros, huone, mene_ovesta, siirra
from valiapu import PAIKKOJA, VIHJEHUONEET, Ohjain
from valireitit import REITIT
from varjoapu import PEILI, VALMIS, Varjotaistelu
import huoneet  # noqa: E402  (ajuri lisää tyokalut-kansion polkuun)


class Paikat(unittest.TestCase):
    """Yksi testi jokaista paikkaa kohti: Samus hakee vihjeen ja kävelee oikeasta ovesta ulos."""

    def hae(self, n, paikka):
        s = Ohjain(n, paikka)
        self.assertEqual(s.lue("BR_VihjePaikka"), paikka - 1)
        REITIT[n, paikka](s)
        self.assertTrue(s.loytyi, s.tilanne())
        s.ovelle()


for _n, _paikka in REITIT:
    setattr(Paikat, f"test_huone_{_n}_paikka_{_paikka}", lambda self, n=_n, paikka=_paikka: self.hae(n, paikka))


class Vihjeet(unittest.TestCase):
    def vihjeet(self, peli):
        return [(peli.lue(peli.osoite("BR_VihjeHuoneet") + 2 * k), peli.lue(peli.osoite("BR_VihjePaikat") + 2 * k)) for k in range(3)]

    def arvo(self, peli, kertoja):
        """Uusia kierroksia kuolemalla: jokainen arpoo vihjeet uudestaan."""
        tulokset = []
        for _ in range(kertoja):
            peli.kirjoita("BR_Vihjeita", 2)
            peli.kirjoita("BR_VihjeLoydetyt", 5)
            peli.kirjoita("BR_Reitti", 1)
            peli.kirjoita("ReserveEnergy", 0)
            peli.kirjoita("Energy", 0)
            peli.aja_pelitilaan(0x1A)
            peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
            peli.aja_pelitilaan(PELAAMINEN, hakkaa=("a",))
            self.assertEqual([peli.lue(nimi) for nimi in ("BR_Vihjeita", "BR_VihjeLoydetyt", "BR_Reitti")], [0, 0, 0])
            tulokset.append(self.vihjeet(peli))
        return tulokset

    def test_kuolema_arpoo_vihjeet_uudestaan(self):
        tulokset = self.arvo(aloita_kierros(), 6)
        for vihjeet in tulokset:
            huoneet, paikat = zip(*vihjeet)
            self.assertEqual(len(set(huoneet)), 3, vihjeet)
            self.assertLessEqual(set(huoneet), set(VIHJEHUONEET))
            self.assertEqual(sorted(paikat), [0, 1, 2], "yksi helppo, yksi perustekniikka ja yksi vaikea")
        self.assertGreater(len(set(map(tuple, tulokset))), 3)

    def test_roska_muistissa_ei_haittaa(self):
        """Käynnistys ei nollaa välihuoneiden aluetta."""
        peli = HuonePeli()
        lahto = peli._lahto
        peli.lataa(lahto)
        peli.kirjoita_tavut(0x7FF000, b"\xA5" * 0x7C0)
        peli.kirjoita_tavut(0x7FFA02, b"\xA5" * 0x7E)
        peli._lahto = peli.tallenna()
        for n in (1, 9):
            peli.mene_valiin(n)
            self.assertTrue(peli.on_huoneessa(f"Huone_Vali_{n}"))
            self.assertEqual(peli.lue("BR_VihjePaikka"), 0xFFFF)

    def kosketa(self, peli, n, paikka):
        x, y = vali_tiedot(n)[1][paikka]
        peli.kirjoita("SamusXPosition", x * 16 + 8)
        peli.kirjoita("SamusYPosition", y * 16 + 8)

    def test_kolme_vihjetta_avaa_reitin(self):
        peli = aloita_kierros()
        huoneet = Counter()
        for k, (n, paikka) in enumerate(self.vihjeet(peli), 1):
            peli.kirjoita("BR_Pomo", n)
            peli.kirjoita("BR_ViestiNahty", n + 1)          # uusien kykyjen viesti ei tule väliin
            mene_ovesta(peli, f"Ovi_Vali_{n}")
            self.assertEqual(peli.lue("BR_VihjePaikka"), paikka)
            self.kosketa(peli, n, paikka + 1)
            peli.aja(80)
            self.assertEqual((peli.lue("BR_Vihjeita"), peli.lue("BR_Reitti")), (k, int(k == 3)))
            peli.paina("a")
            peli.aja(60)
            mene_ovesta(peli, f"Ovi_Vali_{n}")
            self.assertEqual(peli.lue("BR_VihjePaikka"), 0xFFFF, "löydetty vihje ei palaa")
            huoneet[n] += 1
        self.assertEqual(len(huoneet), 3)

    def test_vihje_odottaa_tauon_hamartyessa(self):
        """PLM:t pyörivät myös tauon häivytyksissä: viesti ei saa aueta himmeään kuvaan ja pysäyttää peliä."""
        peli = HuonePeli()
        peli.kirjoita("BR_VihjeLukko", 1)
        peli._lahto = peli.tallenna()
        for viive in (0, 8, 16):
            with self.subTest(viive=viive):
                peli.mene_valiin(1)
                peli.paina("start", pohjassa=4)
                peli.aja(viive)
                self.assertNotEqual(peli.lue("GameState"), PELAAMINEN)
                self.kosketa(peli, 1, 1)
                peli.aja_pelitilaan(0x0F, enintaan=200)
                self.assertEqual(peli.lue("BR_Vihjeita"), 0)
                peli.aja(60)
                peli.paina("start", pohjassa=12)
                peli.aja_kunnes(lambda: peli.lue("BR_Vihjeita") == 1, 400)
                self.assertEqual(peli.lue("GameState"), PELAAMINEN)

    def test_jokaisella_huoneella_on_kolme_paikkaa(self):
        for n in VIHJEHUONEET:
            self.assertEqual(set(vali_tiedot(n)[1]), set(PAIKKOJA), n)


class SalainenReitti(unittest.TestCase):
    """Huoneen 9 lattia murenee vain, kun kaikki kolme vihjettä on löydetty."""
    MURENEVA = [(x, y) for y in range(10, 14) for x in range(83, 86)]

    def kaytavaan(self, reitti):
        peli = HuonePeli()
        peli.kirjoita("BR_Reitti", reitti)
        peli._lahto = peli.tallenna()
        peli.mene_valiin(9)
        return peli

    def lattia(self, peli):
        return {peli.lue(peli.osoite("LevelData") + 2 * (y * 96 + x)) >> 12 for x, y in self.MURENEVA}

    def test_ilman_vihjeita_lattia_kestaa(self):
        peli = self.kaytavaan(0)
        siirra(peli, 88 * 16, vali_ovi_y(9), askel=8)
        peli.aja(90)
        self.assertEqual(self.lattia(peli), {8})
        self.assertEqual(peli.lue("Layer1YPosition"), 0)

    def test_reitti_aukeaa_ja_takaisin_paasee(self):
        peli = self.kaytavaan(1)
        self.assertEqual(self.lattia(peli), {8})
        siirra(peli, 77 * 16, vali_ovi_y(9), askel=8)
        peli.aja(8)
        self.assertEqual(self.lattia(peli), {8}, "lattia murenee vasta lähellä")
        s = Ohjain.__new__(Ohjain)
        s.n, s.paikka, s.kuvat, s.peli, s.alku = 9, 0, None, peli, peli.ruutu
        s.x_kohtaan(80 * 16)
        s.aja(60)
        self.assertEqual(self.lattia(peli), {0})
        s.x_kohtaan(84 * 16 + 8)
        s.putoa(enintaan=300)
        s.x_kohtaan(84 * 16 + 8)
        s.putoa(enintaan=300)
        s.kunnes(lambda: s.y > 24 * 16 and s.maassa, "vasen", enintaan=200)
        self.assertEqual(peli.lue("Layer1YPosition"), 256)
        s.asetu(85 * 16 + 4)                                # takaisin ylös tasoja pitkin, ilman Hi-Jumpia
        s.hyppaa("oikea", 22, 86 * 16)
        s.asetu(86 * 16 + 4)
        s.hyppaa("vasen", 18, 84 * 16)
        s.asetu(83 * 16 + 8)
        s.hyppaa("oikea", 14, 85 * 16)
        s.asetu(85 * 16 + 8)
        s.hyppaa("oikea", 10, 86 * 16)

    def juokse(self, peli, alku, *napit, hyppy=None):
        """Samus lähtee paikaltaan ja juoksee, kunnes on pudonnut tai aukon toisella puolella. Palauttaa suurimman vauhdin."""
        peli.mene_valiin(9)
        for nimi in ("CollectedItems", "EquippedItems"):
            peli.kirjoita(nimi, 0xF32F if "b" in napit else 0x1004)
        siirra(peli, alku, vali_ovi_y(9), askel=8)
        peli.aja(10)
        nopein = 0
        for _ in range(900):
            x, y = peli.lue("SamusXPosition"), peli.lue("SamusYPosition")
            if x > 88 * 16 or y > 12 * 16:
                return nopein
            nopein = max(nopein, peli.lue("TotalSamusXSpeed"))
            peli.aja(1, "oikea", *napit, *(("a",) if hyppy and x >= hyppy else ()))
        self.fail(f"alku {alku}: {peli.tilanne()}, x {peli.lue('SamusXPosition')}")

    def test_juoksija_putoaa_aukkoon_taydellakin_vauhdilla(self):
        """Lattian on oltava poissa ennen kuin Speed Boosterilla juokseva Samus on sen kohdalla."""
        peli, nopeimmat = self.kaytavaan(1), []
        for napit in ((), ("b",)):
            for alku in (450, 520, 600, 700, 800, 900, 1000, 1100, 1200, 1250, 1290):
                with self.subTest(napit=napit, alku=alku):
                    nopeimmat.append(self.juokse(peli, alku, *napit))
                    self.assertGreater(peli.lue("SamusYPosition"), 12 * 16, "juoksi aukon yli")
        self.assertEqual(max(nopeimmat), 9, "täysi vauhti")

    def test_aukon_yli_paasee_hyppaamalla(self):
        peli = self.kaytavaan(1)
        self.juokse(peli, 1000, "b", hyppy=81 * 16)
        self.assertGreater(peli.lue("SamusXPosition"), 86 * 16)
        self.assertLessEqual(peli.lue("SamusYPosition"), vali_ovi_y(9))

    def test_salainen_ovi_vie_varjon_kautta_mother_brainiin(self):
        peli = aloita_kierros(MOTHER_BRAIN)
        peli.kirjoita("BR_Reitti", 1)
        mene_ovesta(peli, "Ovi_Vali_9")
        peli.kirjoita("SamusXPosition", 0x30)
        peli.kirjoita("SamusYPosition", vali_ovi_y(9))
        peli.aja(30)
        siirra(peli, 80 * 16, vali_ovi_y(9), askel=8)
        peli.aja(60)
        siirra(peli, 90 * 16, 22 * 16 + 40, askel=8)
        peli.aja(20, "oikea")                               # aloitusasennossa Samus ei ammu
        peli.aja(4, "x")
        peli.aja(30)
        peli.aja_kunnes(lambda: peli.lue("GameState") != PELAAMINEN, 200, "oikea")
        peli.aja_pelitilaan(PELAAMINEN, enintaan=600)
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Varjo"))
        self.assertEqual((peli.lue("SamusXPosition"), peli.lue("SamusYPosition"), peli.lue("BR_KelloKay")), (0x30, 0xAB, 0))
        taistelu = Varjotaistelu(peli=peli)
        taistelu.odota(PEILI)
        taistelu.kunto = 0
        taistelu.odota(VALMIS)
        for n in range(900):
            if peli.lue("RoomPointer") == huone(peli, "RoomHeader_MotherBrain") and peli.lue("GameState") == PELAAMINEN:
                break
            peli.aja(1, "oikea", *(("x",) if n % 30 < 6 else ()))
        self.assertEqual((peli.lue("RoomPointer"), peli.lue("BR_Pomo"), peli.lue("BR_KelloKay")), (huone(peli, "RoomHeader_MotherBrain"), 9, 1))

    def test_varjo_putoaa_aukkoon_kun_reitti_aukeaa(self):
        peli = self.kaytavaan(1)
        x0, y0 = peli.lue("Varjo_X"), peli.lue("Varjo_Y")
        siirra(peli, 77 * 16, vali_ovi_y(9), askel=8)
        peli.aja(8)
        self.assertEqual((peli.lue("Varjo_X"), peli.lue("Varjo_Y"), peli.lue("BR_VarjoVilahti")), (x0, y0, 0))
        siirra(peli, 80 * 16, vali_ovi_y(9), askel=8)
        peli.aja_kunnes(lambda: peli.lue("BR_VarjoVilahti") == 1, 60)
        self.assertEqual((peli.lue("Varjo_X"), peli.lue("Varjo_Asento")), (x0, 0x2A))
        korkein_y = y0
        for _ in range(80):
            peli.aja(1)
            self.assertEqual(peli.lue("Varjo_X"), x0, "varjo putoaa suoraan aukkoon eikä juokse sivulle")
            korkein_y = max(korkein_y, peli.lue("Varjo_Y"))
            if peli.lue("BR_VarjoVilahti") == 2:
                break
        self.assertGreater(korkein_y, 240)
        self.assertEqual((peli.lue("BR_VarjoVilahti"), peli.lue("Varjo_Nakyy")), (2, 0))


class Valot(unittest.TestCase):
    def test_hylyn_valot_sammuvat_yksi_kerrallaan_eivatka_valky(self):
        """Nopea välkyntä on vaarallista valoherkille: valo vain himmenee, porras kerrallaan."""
        peli = HuonePeli()
        peli.mene_valiin(4)
        valot = [peli.lue("Huone_ValoNyt")]
        for x in (0x98, 0xF8, 0x158, 0x1B0, 0x40, 0x1B0):
            siirra(peli, x, vali_ovi_y(4), askel=8)
            for _ in range(60):
                peli.aja(1)
                valot.append(peli.lue("Huone_ValoNyt"))
            valot.append(None)
        tasot = [valot[k - 1] for k in range(len(valot)) if valot[k] is None]
        self.assertEqual(tasot, [12, 10, 7, 5, 5, 5])
        valot = [v for v in valot if v is not None]
        muutokset = [k for k in range(1, len(valot)) if valot[k] != valot[k - 1]]
        self.assertTrue(all(0 <= a - b <= 1 for a, b in zip(valot, valot[1:])), "valo ei syty uudestaan")
        self.assertTrue(all(b - a >= 4 for a, b in zip(muutokset, muutokset[1:])), muutokset)



class Vilahdukset(unittest.TestCase):
    """Varjo seisoo huoneessa ja pakenee, kun Samus tulee lähelle. Joka huoneessa se päästää lähemmäs."""

    def lahesty(self, peli, n):
        """Samus kulkee varjoa kohti. Palauttaa etäisyyden, jolla varjo lähti pakoon."""
        peli.mene_valiin(n)
        self.assertEqual((peli.lue("Varjo_Nakyy"), peli.lue("BR_VarjoVilahti")), (1, 0), "varjo on huoneessa heti")
        x, y = peli.lue("Varjo_X"), peli.lue("Varjo_Y")
        siirra(peli, x - 140, y, askel=8)
        peli.aja(5)
        self.assertEqual((peli.lue("Varjo_X"), peli.lue("Varjo_Asento"), peli.lue("BR_VarjoVilahti")), (x, 2, 0), "katsoo Samukseen")
        for etaisyys in range(139, 0, -1):
            peli.kirjoita("SamusXPosition", x - etaisyys)
            peli.kirjoita("SamusYPosition", y)
            peli.aja(1)
            if peli.lue("BR_VarjoVilahti"):
                return x - peli.lue("SamusXPosition")
        self.fail("varjo ei lähtenyt")

    def test_varjo_paastaa_joka_huoneessa_lahemmas_ja_katoaa(self):
        peli, etaisyydet = HuonePeli(), []
        for n in range(1, 10):
            with self.subTest(huone=n):
                etaisyydet.append(self.lahesty(peli, n))
                x = peli.lue("Varjo_X")
                peli.aja(10)
                self.assertEqual(peli.lue("Varjo_Asento"), 9, "juoksee poispäin")
                self.assertGreater(peli.lue("Varjo_X"), x + 20)
                peli.aja(30)
                self.assertEqual((peli.lue("Varjo_Nakyy"), peli.lue("BR_VarjoVilahti")), (0, 2))
        self.assertEqual(etaisyydet, sorted(set(etaisyydet), reverse=True), "yhä lähempänä")
        self.assertLess(etaisyydet[-1], 40)

    def test_varjo_ei_koske_samukseen(self):
        peli = HuonePeli()
        peli.mene_valiin(9)
        energia = peli.lue("Energy")
        siirra(peli, peli.lue("Varjo_X") - 60, peli.lue("Varjo_Y"), askel=8)
        for _ in range(120):
            peli.aja(1, "oikea", "x")
        self.assertEqual((peli.lue("Energy"), peli.lue("BR_VarjoVilahti")), (energia, 2))

    def test_kuva_sailyy_tauon_yli(self):
        """Taukovalikko käyttää samaa videomuistia, joten laatat ja värit on saatava takaisin."""
        peli = HuonePeli()
        peli.mene_valiin(1)
        siirra(peli, peli.lue("Varjo_X") - 140, peli.lue("Varjo_Y"), askel=8)
        peli.aja(10)

        def kuvat(ruutuja):
            """Animaation kuva -> laatat ja värit. Laatat siirtyvät videomuistiin ruudun lopussa."""
            nahdyt = {}
            for _ in range(ruutuja):
                kuva = peli.lue("Varjo_KuvaRuutu")
                peli.aja(1)
                if peli.lue("Varjo_KuvaRuutu") == kuva:
                    nahdyt.setdefault(kuva, set()).add((peli.vram()[2 * 0x7000:2 * 0x7100], peli.lue_tavut("Palettes_SpriteP1", 32)))
            return nahdyt

        ennen = kuvat(90)
        self.assertGreater(len(ennen), 1)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        jalkeen = kuvat(90)
        self.assertEqual(jalkeen, ennen)



class Kynnenjaljet(unittest.TestCase):
    def test_oma_kuva_on_samuksen_takana_ja_sailyy_tauon_yli(self):
        """Pelin laatassa on tumma pohja, joka näkyi seinällä nelikulmiona. Tauko lataa sen takaisin."""
        kuva = huoneet.lue_kuva(huoneet.KARTAT / "_kynnet.txt")
        peli = HuonePeli()
        peli.mene_valiin(8)
        peli.aja(5)

        def ladattu():
            vram = peli.vram()
            return vram[2 * 0x1900:2 * 0x1920] + vram[2 * 0x1A00:2 * 0x1A20] == kuva

        self.assertTrue(ladattu())
        self.assertEqual([peli.lue(peli.osoite("TileTable") + 8 * 0x13E + 2 * k) & 0x2000 for k in range(4)], [0] * 4)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(30)
        peli.aja(20, "start")
        peli.aja_pelitilaan(8)
        peli.aja(3)
        self.assertTrue(ladattu())


class Alakerta(unittest.TestCase):
    def test_huone_9_hard_alakerrassa_bg3_ei_kierra_hudia(self):
        """Huoneen 9 HARD-alakerrassa BG3YPosition pysyy nollassa eikä kierrä HUDia ruudun alareunaan."""
        from huoneapu import OVI_X, kavele_oikealle
        from kierros import ENERGIA
        p = aloita_kierros(MOTHER_BRAIN)
        p.kirjoita("BR_Vaikea", 1)
        p.kirjoita("BR_Pomo", 9)
        p.kirjoita("BR_ViestiNahty", 10)
        p.kirjoita("BR_Valinta", 1)
        p.kirjoita("BR_ValintaKyky", 14)
        p.kirjoita("BR_Valittu", 0)
        p.kirjoita("BR_Reitti", 1)
        p.kirjoita("BR_PaikkaX", OVI_X)
        p.kirjoita("BR_PaikkaY", vali_ovi_y(9))
        mene_ovesta(p, "Ovi_Vali_9")
        p.aja(15)
        p.kirjoita("BR_Valittu", ENERGIA)
        p.aja(10)
        kavele_oikealle(p, 84 * 16)
        p.aja_kunnes(lambda: (p.aja(1, "oikea"), p.lue("SamusYPosition") > 350)[1], 240)
        p.aja(20)
        self.assertEqual(p.lue("BG3YPosition"), 0)

    def test_vihjeen_kypara_sailyy_taukovalikon_yli(self):
        """Taukovalikosta palatessa vihjekypärän VRAM-laatat latautuvat pankista $89 eivätkä korruptoidu."""
        from huoneapu import OVI_X
        p = aloita_kierros(1)
        p.kirjoita("BR_ViestiNahty", 2)
        p.kirjoita("BR_VihjeLukko", 1)
        p.kirjoita("BR_PaikkaX", OVI_X)
        p.kirjoita("BR_PaikkaY", vali_ovi_y(1))
        mene_ovesta(p, "Ovi_Vali_1")
        p.aja(30)
        vram0 = p.vram()[0x7C00:0x7C40]
        p.aja(4, "start")
        p.aja_kunnes(lambda: p.lue("GameState") == 0x0F, 180)
        p.aja(20)
        p.aja_kunnes(lambda: (p.aja(16, "start"), p.aja(10), p.lue("GameState") != 0x0F)[2], 600)
        p.aja_kunnes(lambda: p.lue("GameState") == 8, 180)
        p.aja(10)
        self.assertEqual(p.vram()[0x7C00:0x7C40], vram0)


class Nopeus(unittest.TestCase):
    def test_yksikaan_huone_ei_hidasta(self):
        """Tehosteet, varjo, jalustat ja ampuva Samus yhtä aikaa. Pelin laskuri jää jälkeen, kun ruudun laskenta ei ehdi valmiiksi."""
        peli, hitaat = HuonePeli(), {}
        for n in range(1, 10):
            peli.mene_valiin(n)
            hitaat[n], ennen = 0, peli.lue("NMI_FrameCounter")
            for ruutu in range(400):
                peli.aja(1, "oikea" if ruutu % 200 < 140 else "vasen", *(("x",) if ruutu % 10 < 3 else ()), *(("a",) if ruutu % 60 < 25 else ()))
                if peli.lue("GameState") != PELAAMINEN:
                    break
                nyt = peli.lue("NMI_FrameCounter")
                hitaat[n], ennen = hitaat[n] + (nyt == ennen), nyt
        self.assertEqual(hitaat, dict.fromkeys(range(1, 10), 0))


if __name__ == "__main__":
    unittest.main()
