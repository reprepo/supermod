"""Sekoitus: kymmenen arvottua huonetta yhdellä kellolla. Sivu, arvonta, kulku huoneesta toiseen ja ennätykset."""
import unittest

import tgapu
from ajuri import Peli  # noqa: F401  (lisää tyokalut-kansion polkuun)
import tg
import test_tg_murderbeam as mb
from test_tg_kraidquick import Pelaaja
from test_tg_loppu import kuole
from test_tg_ovet import ovesta, puoli

CLEAR = 3                                       # rivi TG_Riveissä
SRAM, SRAM_LOPPU = 0x701880, 0x701900
ALOITA, TASOT, KOODI, UUSI = range(4)           # SK_Kohta
TASOLISTA = {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")}
LUETTELOT = tg.sekoituksen_luettelot(TASOLISTA)


def sanat(peli, nimi, maara):
    alku = peli.osoite(nimi)
    return [peli.lue(alku + 2 * k) for k in range(maara)]


def sivu(koodi=None, vaikeus=0, kirjain=0):
    peli = tgapu.lista()
    peli.kirjoita("TG_Kohta", tgapu.SEKOITUS)
    peli.paina("a")
    peli.aja(3)
    if koodi is not None:
        aseta(peli, koodi, vaikeus, kirjain)
    return peli


def aseta(peli, koodi, vaikeus=0, kirjain=0):
    peli.kirjoita("SK_Kirjain", kirjain)
    for k, numero in enumerate(f"{koodi:04}"):
        peli.kirjoita(peli.osoite("SK_Numerot") + 2 * k, int(numero))
    peli.kirjoita("SK_Vaikeus", vaikeus)


def aloita(peli, huoneet=None):
    """huoneet: nämä arvottujen sijaan."""
    peli.kirjoita("SK_Kohta", ALOITA)
    peli.paina("a")
    peli.aja_kunnes(lambda: peli.lue("SK_Kaynnissa"), 300)
    tgapu.odota_huone(peli)
    if huoneet:
        for k, nimi_ in enumerate(huoneet):
            peli.kirjoita(peli.osoite("SK_Huoneet") + 2 * k, tg.huoneen_numero(nimi_))
        tgapu.vaihda_huone(peli, tg.huoneen_numero(huoneet[0]))
    return peli


def nimi(huone):
    return f"{tg.TEKNIIKAT[huone // tg.TASOJA]}_{huone % tg.TASOJA + 1}"


def huone(peli):
    return nimi(peli.lue("TG_Huone"))


def viivan_yli(peli):
    peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")


def siirra_ovelle(peli):
    """Maalin reunaan oven puolelle. Vapaalla tasolla ei ole maalia: oven eteen."""
    taso = tg.Taso(tg.KARTAT / f"{huone(peli)}.txt")
    oikealle = puoli(peli.lue("TG_Huone"), tg.SEURAAVA) == "oikea"
    if taso.maali:
        x0, _, x1, y = taso.maali
        x, y = x0 if oikealle else x1, y + 1
    else:
        x, y = taso.ovi[0] + (-2 if oikealle else 2), taso.ovi[1]
    x, y = x * tg.RUUTU + 8, y * tg.RUUTU - tg.LATTIASTA
    for muuttuja, arvo in (("SamusXPosition", x), ("SamusYPosition", y), ("Layer1XPosition", x // 256 * 256),
                           ("Layer1YPosition", max(0, min(y - 128, taso.kartta.korkeus * 256 - 256)))):
        peli.kirjoita(muuttuja, arvo)
    peli.aja(2)


def maaliin(peli):
    siirra_ovelle(peli)
    peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 20)


SARJA = ("walljump_2", "walljump_3", "crouchjump_2", "gravityjump_2", "springball_2", "mockball_2", "shinespark_2", "moonfall_2",
         "speedball_2", "walljump_2")


class Sivu(unittest.TestCase):
    def test_a_avaa_sivun_ja_b_palaa_samalle_riville(self):
        peli = sivu()
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("SK_Kohta")), (2, 0))
        peli.paina("b")
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("TG_Kohta")), (0, tgapu.SEKOITUS))
        peli.paina("oikea")
        self.assertEqual(peli.lue("TG_Sivu"), 0, "sivulle painallus ei avaa sivua")

    def test_kohdistin_kiertaa_ja_vaikeus_vaihtuu(self):
        peli = sivu()
        kohdat = []
        for _ in range(4):
            peli.paina("alas")
            kohdat.append(peli.lue("SK_Kohta"))
        self.assertEqual(kohdat, [TASOT, KOODI, UUSI, ALOITA])
        peli.paina("ylos")
        self.assertEqual(peli.lue("SK_Kohta"), UUSI)
        peli.kirjoita("SK_Kohta", TASOT)
        arvot = []
        for nappi in ("oikea", "oikea", "oikea", "vasen"):
            peli.paina(nappi)
            arvot.append(peli.lue("SK_Vaikeus"))
        self.assertEqual(arvot, [1, 2, 0, 2])

    def test_koodia_muutetaan_numero_kerrallaan(self):
        peli = sivu(koodi=1909, kirjain=0)
        peli.kirjoita("SK_Kohta", KOODI)
        # Kirjain (A->B), sitten numerot: 1->0 (alas, alas->9? ei, 1->0), 9->0, 0->0, 9->0
        for nappi in ("a", "ylos", "oikea", "alas", "oikea", "ylos", "oikea", "oikea", "ylos", "a"):
            peli.paina(nappi)
        self.assertEqual((peli.lue("SK_Kirjain"), sanat(peli, "SK_Numerot", 4), peli.lue("SK_Muokkaus")), (1, [0, 0, 0, 0], 0))
        self.assertEqual(peli.lue("SK_Kohta"), KOODI, "numeroa vaihtaessa kohdistin pysyy")

    def test_koodin_edessa_nakyy_kirjain(self):
        for kirjain, laatta in ((0, 0x6A), (1, 0x6B)):
            peli = sivu(koodi=1234, kirjain=kirjain)
            peli.kirjoita("SK_Kohta", KOODI)
            peli.paina("a")
            peli.paina("a")
            rivi = peli.lue_tavut(peli.osoite("GameOptionsMenuTilemap") + 10 * 64 + 17 * 2, 10)[::2]
            self.assertEqual(list(rivi), [laatta, 0x61, 0x62, 0x63, 0x64], f"{chr(65 + kirjain)}1234")

    def test_uusi_koodi_vaihtuu_ja_on_numeroita(self):
        peli = sivu()
        peli.kirjoita("SK_Kohta", UUSI)
        koodit = set()
        for _ in range(12):
            peli.paina("a")
            self.assertEqual(peli.lue("SK_Kirjain"), len(tg.sekoituksen_erat(TASOLISTA)) - 1)
            koodit.add(tuple(sanat(peli, "SK_Numerot", 4)))
        self.assertGreater(len(koodit), 9)
        self.assertLessEqual(max(map(max, koodit)), 9)

    def test_hidastuksesta_ja_omista_varusteista_varoitetaan(self):
        peli = tgapu.lista()
        for hidastus in (0, 1):
            peli.kirjoita("TG_Hidastus", hidastus)
            peli.kirjoita("TG_Kohta", tgapu.SEKOITUS)
            peli.paina("a")
            peli.aja(3)
            rivi = peli.lue_tavut(peli.osoite("GameOptionsMenuTilemap") + 19 * 64, 64)
            self.assertEqual(rivi[2 * 3] != 0x0F, bool(hidastus))
            peli.paina("b")
            peli.aja(3)


class Arvonta(unittest.TestCase):
    def test_koodi_maaraa_huoneet(self):
        peli = sivu()
        erat = tg.sekoituksen_erat(TASOLISTA)
        for kirjain, (_, luettelot) in enumerate(erat):
            for koodi, vaikeus in ((0, 0), (9999, 2), (1234, 1)):
                aseta(peli, koodi, vaikeus, kirjain)
                aloita(peli)
                self.assertEqual(sanat(peli, "SK_Huoneet", 10), tg.arvo_sekoitus(luettelot, koodi, vaikeus), (kirjain, koodi, vaikeus))
                self.assertEqual(peli.lue("TG_Huone"), peli.lue("SK_Huoneet"))
                peli.kirjoita("TG_Kohde", 0xFFFF)
                peli.kirjoita("TG_Siirto", 1)
                tgapu.odota_lista(peli)

    def test_kaikki_sarjat_ovat_kelvollisia(self):
        """Joka koodilla kymmenen eri tekniikkaa, vain vaikeuden tasoja, ei lopputasoja, piilotettuja eikä glitchejä helpoimmassa."""
        nahdyt = set()
        for vaikeus, katto in enumerate(tg.SEKOITUS):
            for koodi in range(0, 10000, 7):
                huoneet = tg.arvo_sekoitus(LUETTELOT, koodi, vaikeus)
                nimet = [(tg.TEKNIIKAT[h // 5], h % 5 + 1) for h in huoneet]
                self.assertEqual(len({t for t, _ in nimet}), 10)
                for t, taso in nimet:
                    self.assertIn(f"{t}_{taso}", TASOLISTA)
                    self.assertNotIn(t, (*tg.LOPUT, *tg.PIILOSSA))
                    self.assertLessEqual(taso, katto)
                    self.assertFalse(t in tg.JATKOT.values() and katto < 5)
                    if vaikeus == 0:
                        self.assertNotIn(t, tg.GLITCHIT)
                nahdyt |= {h for h in huoneet if vaikeus == 2}
        self.assertEqual(nahdyt, {eka + k for eka, maara in LUETTELOT[2] for k in range(maara)}, "jokainen huone voi tulla")

    def test_helpoin_sekoitus_ei_sisalla_glitcheja_mutta_vaikeammat_sisaltavat(self):
        easy = {tg.TEKNIIKAT[eka // 5] for eka, _ in LUETTELOT[0]}
        medium = {tg.TEKNIIKAT[eka // 5] for eka, _ in LUETTELOT[1]}
        self.assertFalse(easy & set(tg.GLITCHIT))
        self.assertTrue({"ceilingbomb", "hellrun", "waterwall", "crocomire"} <= easy)
        self.assertTrue({"gateglitch", "xrayclimb", "murderbeam", "spikesuit", "crystalspark", "xplasma", "kago",
                         "ceilingclip", "mochtroidclip", "bluesuit", "flashsuit", "slopespark"} <= medium)

    def test_vanha_kirjain_antaa_samat_huoneet_kun_uusia_temppuja_lisataan(self):
        erat_nyt = tg.sekoituksen_erat(TASOLISTA)
        self.assertEqual([k for k, _ in erat_nyt], ["A", "B"])
        erat_uusi = tg.sekoituksen_erat(TASOLISTA | {"zebetitekill_1", "zebetitekill_2", "cornerjump_5"})
        self.assertEqual([k for k, _ in erat_uusi], ["A", "B", "C"])
        self.assertEqual(erat_uusi[:2], erat_nyt)
        for era in range(2):
            for vaikeus in range(len(tg.SEKOITUS)):
                for koodi in (0, 42, 1234, 9999):
                    self.assertEqual(tg.arvo_sekoitus(erat_uusi[era][1], koodi, vaikeus),
                                     tg.arvo_sekoitus(erat_nyt[era][1], koodi, vaikeus))


class Kulku(unittest.TestCase):
    def test_koko_sarja_yhdella_kellolla(self):
        """Kaikki kymmenen huonetta: ovi vie seuraavaan, kello ei nollaudu, ja lopussa on ennätys ja sivu listalla."""
        peli = aloita(sivu(koodi=42), SARJA)
        ennatykset = sanat(peli, "TG_Ennatykset", tg.PAIKKOJA * tg.TASOJA)
        aika = 0
        for vuoro, odotettu in enumerate(SARJA):
            with self.subTest(vuoro):
                self.assertEqual((huone(peli), peli.lue("SK_Vuoro")), (odotettu, vuoro))
                viivan_yli(peli)
                self.assertEqual((peli.lue("TG_Kesken"), peli.lue("TG_LoppuKello")), (1, 1))
                maaliin(peli)
                self.assertEqual(peli.lue("TG_Maalissa"), 2 if vuoro == 9 else 1)
                self.assertGreater(peli.lue("TG_Aika"), aika)
                aika = peli.lue("TG_Aika")
                ovesta(peli, tg.SEURAAVA, tgapu.odota_huone if vuoro < 9 else tgapu.odota_lista)
        self.assertEqual(peli.lue("TG_LoppuKello"), 2)
        self.assertEqual(sanat(peli, "TG_Ennatykset", tg.PAIKKOJA * tg.TASOJA), ennatykset, "huoneiden ennätykset muuttuivat")
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("TG_Kohta"), peli.lue("SK_Kaynnissa")), (2, tgapu.SEKOITUS, 0))
        self.assertEqual(sanat(peli, "SK_Paikat", 3), [43, 0, aika])
        self.assertEqual("".join(map(str, sanat(peli, "SK_Numerot", 4))), "0042", "koodi säilyy")

    def test_ovi_ei_vie_ennen_lapaisya_eika_taaksepain(self):
        peli = aloita(sivu(koodi=1), ("walljump_2", "walljump_3"))
        with self.assertRaises(TimeoutError):
            siirra_ovelle(peli)                 # lähtöviivaa ei ole ylitetty, joten huonetta ei ole läpäisty
            ovesta(peli, tg.SEURAAVA)
        self.assertEqual((peli.lue("TG_Siirto"), peli.lue("SK_Vuoro")), (0, 0))
        self.assertEqual(tgapu.palaute(peli), "CLEAR THE ROOM FIRST")
        tgapu.vaihda_huone(peli, tg.huoneen_numero("walljump_2"))
        with self.assertRaises(TimeoutError):
            ovesta(peli, tg.EDELLINEN)
        self.assertEqual(tgapu.palaute(peli), "NO WAY BACK IN A MIX")

    def test_kuolema_aloittaa_huoneen_alusta_ja_kello_kay(self):
        peli = aloita(sivu(koodi=1), ("walljump_2", "crouchjump_2"))
        viivan_yli(peli)
        maaliin(peli)
        ovesta(peli, tg.SEURAAVA)
        viivan_yli(peli)
        aika = peli.lue("TG_Aika")
        kuole(peli)
        self.assertEqual((huone(peli), peli.lue("SK_Vuoro"), peli.lue("TG_LoppuKello")), ("crouchjump_2", 1, 1))
        self.assertGreaterEqual(peli.lue("TG_Aika"), aika)
        self.assertGreater(peli.lue("Energy"), 1)

    def test_vapaalla_tasolla_yksi_onnistuminen_avaa_oven(self):
        peli = aloita(sivu(koodi=1), ("mockball_1", "walljump_2"))
        paikka = peli.osoite("TG_Ennatykset") + 2 * tg.huoneen_numero("mockball_1")
        tulokset = set()
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "mockball_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                tulokset.add((min(peli.lue("TG_Putki"), 1), peli.lue("TG_Maalissa")))
        self.assertEqual(tulokset, {(0, 0), (1, 1)}, "ovi aukeaa ensimmäisestä onnistumisesta")
        self.assertEqual((peli.lue("TG_LoppuKello"), peli.lue(paikka)), (1, 0), "kello käy eikä putki ole ennätys")
        peli.paina("ylos")                      # pallosta ylös
        peli.aja(20)
        siirra_ovelle(peli)
        self.assertEqual(nimi(ovesta(peli, tg.SEURAAVA)), "walljump_2")

    def onnistu_vapaalla(self, vuoro):
        """Mockballin vapaa taso mallin napeilla ensimmäiseen onnistumiseen asti."""
        peli = aloita(sivu(koodi=1), ("mockball_1", "walljump_2"))
        peli.kirjoita("SK_Vuoro", vuoro)
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "mockball_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    return peli
        self.fail("ei onnistunut")

    def test_vapaan_tason_clear_havia_ennen_ovea(self):
        peli = self.onnistu_vapaalla(0)
        peli.aja(100)
        self.assertEqual(tgapu.teksti(peli, CLEAR), "CLEAR")
        peli.aja(30)
        self.assertEqual([tgapu.teksti(peli, rivi) for rivi in range(1, 10)], [""] * 9, "paneeli peittää huoneen")
        self.assertEqual(peli.lue("TG_Maalissa"), 1, "ovi on yhä auki")

    def test_viimeisen_vapaan_tason_tulos_jaa_nakyviin(self):
        peli = self.onnistu_vapaalla(9)
        peli.aja(300)
        self.assertEqual(tgapu.teksti(peli, CLEAR), "CLEAR")

    def test_phantoonin_vapaa_taso_jaa_piiloon_lapaisyn_jalkeen(self):
        """Sekoituksessa vapaan tason läpäisy päättää taistelun kuten muillakin tasoilla, ettei Phantoon palaa hyökkäämään."""
        peli = aloita(sivu(koodi=1), ("phantoon_1", "walljump_2"))
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "phantoon_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    break
            if peli.lue("TG_Maalissa"):
                break
        self.assertEqual((peli.lue("TG_Maalissa"), peli.lue("TGP_Auki")), (1, 1))
        energia = peli.lue("Energy")
        peli.aja(300)
        self.assertEqual(peli.lue("PH_Vaihe"), 4)
        self.assertEqual(peli.lue("Phantoon_function"), peli.osoite("Function_Phantoon_HidingBeforeFigure8_Hiding") & 0xFFFF)
        self.assertEqual(peli.lue("Energy"), energia)

    def test_kraidquick_vapaa_taso_vaatii_kaadon_ja_vapauttaa_kameran(self):
        """Sekoituksessa kraidquick_1 ei läpäise ensimmäisestä suuosumasta vaan Kraidin kaadosta, ja kamera aukeaa ovelle."""
        from test_tg_kraidquick import malli as kraidquick
        peli = aloita(sivu(koodi=1), ("kraidquick_1", "walljump_2"))
        kraidquick.nelja_superia(Pelaaja(peli))
        peli.aja(250)
        self.assertEqual(peli.lue("Enemy_health"), 0)
        self.assertEqual((peli.lue("KQ_Vaihe"), peli.lue("TG_Maalissa")), (3, 1))
        self.assertEqual([peli.lue(peli.osoite("Scrolls") + i) & 0xFF for i in range(4)], [2, 2, 1, 1])

    def test_crocomire_vapaa_taso_uppoaa_lapaisyn_jalkeen(self):
        """Sekoituksessa crocomire_1:n ensimmäinen tuplaosuma läpäisee huoneen ja upottaa Crocomiren pois ovelta."""
        peli = aloita(sivu(koodi=1), ("crocomire_1", "walljump_2"))
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "crocomire_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    break
            if peli.lue("TG_Maalissa"):
                break
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        peli.aja(80)
        self.assertEqual(peli.lue("CR_Vaihe"), 5)
        siirra_ovelle(peli)
        self.assertEqual(nimi(ovesta(peli, tg.SEURAAVA)), "walljump_2")

    def test_hellrun_vapaa_taso_lapaisy_avaa_oven(self):
        """Sekoituksessa hellrun_1:n läpäisy asettaa TG_Maalissa-lipun ennen TG_Kesken-nollausta, jotta ovi vie eteenpäin."""
        peli = aloita(sivu(koodi=1), ("hellrun_1", "walljump_2"))
        for ruutuja, bitit in tg.lue_nauha(tg.MALLIT / "hellrun_1.txt"):
            for _ in range(ruutuja):
                peli.aja(1, *(n for n, bitti in tg.NAPIT.items() if bitit & bitti))
                if peli.lue("TG_Maalissa"):
                    break
            if peli.lue("TG_Maalissa"):
                break
        self.assertEqual(peli.lue("TG_Maalissa"), 1)
        siirra_ovelle(peli)
        self.assertEqual(nimi(ovesta(peli, tg.SEURAAVA)), "walljump_2")

    def test_vapaan_tason_ylapalkissa_nakyy_sekoituksen_kello(self):
        """Sekoituksessa myös vapaalla tasolla (_1) yläpalkissa näkyy sekoituksen kello eikä tavallisen TG:n IN A ROW / BEST."""
        peli = tgapu.lista()
        peli.kirjoita(peli.osoite("TG_Ennatykset") + 2 * tg.huoneen_numero("mockball_1"), 7)
        peli.kirjoita("TG_Kohta", tgapu.SEKOITUS)
        peli.paina("a")
        peli.aja(3)
        aloita(peli, ("walljump_2", "mockball_1"))
        viivan_yli(peli)
        maaliin(peli)
        ovesta(peli, tg.SEURAAVA)
        peli.aja(20)
        rivi = tgapu.teksti(peli, 0)
        self.assertNotIn("IN A ROW", rivi)
        self.assertRegex(rivi, r"\d+ \d\d \d\d")

    def test_ohjeessa_lukee_monesko_huone(self):
        peli = aloita(sivu(koodi=1), ("walljump_2", "walljump_3"))
        rivit = []
        for vuoro in (0, 8, 9):
            peli.kirjoita("SK_Vuoro", vuoro)
            tgapu.vaihda_huone(peli, tg.huoneen_numero("walljump_2"))
            rivit.append(tgapu.teksti(peli, 3))
        self.assertEqual([rivi[rivi.index("ROOM"):] for rivi in rivit], ["ROOM 1 OF 10", "ROOM 9 OF 10", "ROOM 10 OF 10"])
        self.assertEqual(len({len(rivi) for rivi in rivit}), 1, "oikea reuna on samassa kohdassa")

    def test_mother_brainin_voitto_vie_seuraavaan(self):
        peli = mb.taistelu()
        for muuttuja, arvo in (("SK_Kaynnissa", 1), ("SK_Vuoro", 0), ("TG_LoppuKello", 1), ("TG_EiEnnatysta", 1)):
            peli.kirjoita(muuttuja, arvo)
        peli.kirjoita(peli.osoite("SK_Huoneet") + 2, tg.huoneen_numero("walljump_2"))
        taistelu = mb.MotherBrain()
        taistelu.peli, taistelu.n = peli, Pelaaja(peli)
        taistelu.kunto = (peli.osoite("Enemy_health") & 0xFFFF) + mb.murderbeam.PAA
        taistelu.voita()
        peli.aja_kunnes(lambda: peli.lue("SK_Vuoro") == 1, 300)
        tgapu.odota_huone(peli)
        self.assertEqual((huone(peli), peli.lue("SK_Vuoro")), ("walljump_2", 1))

    def test_lahtoviiva_poistaa_vauhdin_myos_sekoituksen_seuraavissa_huoneissa(self):
        """Sekoituksen huoneissa 2-10 lähtöviivan ylitys poistaa Blue suitin ja Flash suitin, muttei nollaa kelloa."""
        peli = aloita(sivu(koodi=1), ("walljump_2", "flashsuit_2", "bluesuit_2"))
        viivan_yli(peli)
        maaliin(peli)
        ovesta(peli, tg.SEURAAVA)
        self.assertEqual((huone(peli), peli.lue("SK_Vuoro")), ("flashsuit_2", 1))
        aika = peli.lue("TG_Aika")
        viivan_yli(peli)
        peli.aja_kunnes(lambda: peli.lue("FS_Puku") == 1, 200, "oikea")
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") <= 60, 200, "vasen")
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") >= 100, 200, "oikea")
        peli.aja(4)
        self.assertEqual([peli.lue(k) for k in ("FS_Puku", "SpecialSamusPaletteType", "SpecialPaletteTimer")], [0, 0, 0])
        self.assertGreater(peli.lue("TG_Aika"), aika)

        peli.kirjoita("SK_Vuoro", 2)
        tgapu.vaihda_huone(peli, tg.huoneen_numero("bluesuit_2"))
        viivan_yli(peli)
        peli.aja_kunnes(lambda: peli.lue("BL_Puku") == 1, 200, "oikea")
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") <= 60, 200, "vasen")
        peli.aja_kunnes(lambda: peli.lue("SamusXPosition") >= 100, 200, "oikea")
        peli.aja(4)
        self.assertEqual((peli.lue("BL_Puku"), peli.lue("SamusBoostTimer")), (0, 0))

    def test_tauolta_poistuminen_palaa_sivulle_ja_tavallinen_huone_on_taas_tavallinen(self):
        peli = aloita(sivu(koodi=7))
        peli.kirjoita("TG_Kohde", 0xFFFF)
        peli.kirjoita("TG_Siirto", 1)
        tgapu.odota_lista(peli)
        self.assertEqual((peli.lue("TG_Sivu"), peli.lue("SK_Kaynnissa")), (2, 0))
        peli.paina("b")
        tgapu.huoneeseen(peli, tg.huoneen_numero("walljump_2"))
        self.assertEqual((peli.lue("SK_Kaynnissa"), peli.lue("TG_LoppuKello")), (0, 0))
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual(peli.lue("TG_Maalissa"), 2)


class Ennatykset(unittest.TestCase):
    def tallenna(self, peli, koodi, aika, vaikeus=0, kirjain=0):
        aseta(peli, koodi, vaikeus, kirjain)
        peli.kirjoita("TG_Aika", aika)
        peli.kirjoita("TG_LoppuKello", 1)
        peli.kirjoita("SK_Vuoro", 9)
        peli.kirjoita("TG_Maalissa", 0)
        peli.kirjoita("TG_EiEnnatysta", 1)
        peli.kirjoita("TG_Kesken", 1)
        maaliin(peli)
        return peli.lue("TG_Maalissa") == 2

    def test_paras_aika_koodin_kirjaimen_ja_vaikeuden_mukaan(self):
        peli = aloita(sivu(koodi=5), ("walljump_2",))
        self.assertTrue(self.tallenna(peli, 5, 3000))
        self.assertFalse(self.tallenna(peli, 5, 3000))
        self.assertTrue(self.tallenna(peli, 5, 2500))
        self.assertTrue(self.tallenna(peli, 5, 3500, kirjain=1))
        self.assertTrue(self.tallenna(peli, 5, 4000, vaikeus=2))
        self.assertEqual(sanat(peli, "SK_Paikat", 12), [20006, 0, 4001, 6, 1, 3501, 6, 0, 2501, 0, 0, 0])

    def test_vanhin_poistuu_ja_muu_tallennusmuisti_sailyy(self):
        peli = aloita(sivu(koodi=5), ("walljump_2",))
        for osoite in range(0x700000, 0x702000, 2):
            if not SRAM <= osoite < SRAM_LOPPU:
                peli.kirjoita(osoite, osoite * 7 & 0xFFFF)
        for koodi in range(22):
            self.tallenna(peli, koodi, 1000 + koodi)
        self.assertEqual(sanat(peli, "SK_Paikat", 60), [n for k in range(21, 1, -1) for n in (k + 1, 0, 1001 + k)])
        self.assertEqual([hex(o) for o in range(0x700000, 0x702000, 2)
                          if not SRAM <= o < SRAM_LOPPU and peli.lue(o) != o * 7 & 0xFFFF], [])

    def test_ennatys_sailyy_ja_rikkinainen_tai_vanhojen_huoneiden_lohko_on_tyhja(self):
        peli = aloita(sivu(koodi=5), ("walljump_2",))
        self.tallenna(peli, 5, 3000)
        peli.kirjoita("TG_Kohde", 0xFFFF)
        peli.kirjoita("TG_Siirto", 1)
        tgapu.odota_lista(peli)
        peli.paina("b")                         # sekoituksen sivulta listalle
        ehja = [peli.lue(SRAM + k) for k in range(0, SRAM_LOPPU - SRAM, 2)]
        for kohta, odotettu in ((None, 3001), (1, 0), (2, 0), (5, 0)):     # tunniste, summa ja aika
            for k, arvo in enumerate(ehja):
                peli.kirjoita(SRAM + 2 * k, arvo ^ (k == kohta))
            peli.paina("b")
            peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == tgapu.ASETUKSET, 300)
            peli.aja(8)
            peli.aja_kunnes(lambda: peli.lue("MenuOptionIndex") == tgapu.RIVI_TG, 200, "alas")
            peli.aja(8)
            peli.paina("a")
            tgapu.odota_lista(peli)
            self.assertEqual(peli.lue(peli.osoite("SK_Paikat") + 4), odotettu, kohta)

    def test_hidastus_ei_tee_ennatysta(self):
        peli = aloita(sivu(koodi=5), ("walljump_2",))
        peli.kirjoita("TG_Hidastus", 1)
        self.assertFalse(self.tallenna(peli, 5, 3000))
        self.assertEqual(sanat(peli, "SK_Paikat", 3), [0, 0, 0])


if __name__ == "__main__":
    unittest.main()
