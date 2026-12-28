"""Lopputasot: lukitus listalla, kello osasta toiseen ja kuoleman yli, ja ennätys koko tason ajasta."""
import unittest
from unittest import mock

import tgapu
import tg
from mallitekija import Nauhoitin  # mallit-kansio tulee polkuun tästä
import charge
import crystalflash
import cwbj
import gateglitch
import lopputricks as tricks
import test_tg_murderbeam as mb
from test_tg_kraidquick import Pelaaja, malli
from test_tg_ovet import alkupaikka, ovesta, paikka, puoli
from test_tg_runko import kartan_rivi

LOPPU = "lopputricks"
K = tg.TEKNIIKAT.index(LOPPU)
OSA1 = K * tg.TASOJA
OSIA = sum((tg.KARTAT / f"{LOPPU}_{k}.txt").exists() for k in range(1, tg.TASOJA + 1))
VIKA = OSA1 + OSIA - 1


def ennatys(peli, huone, arvo=None):
    osoite = peli.osoite("TG_Ennatykset") + 2 * huone
    return peli.lue(osoite) if arvo is None else peli.kirjoita(osoite, arvo)


def viivan_yli(peli):
    peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")


def maaliin(peli):
    """Siirtää Samuksen maaliin tai kaataa pomon."""
    taso = tg.Taso(tg.KARTAT / f"{LOPPU}_{peli.lue('TG_Huone') - OSA1 + 1}.txt")
    if taso.pomo:                                               # maali on pomon kaato
        return malli.nelja_superia(Pelaaja(peli))
    x0, _, x1, y = taso.maali                                   # maalin reuna, joka on kauempana oven kuoresta
    x, y = (x0 if puoli(peli.lue("TG_Huone"), tg.SEURAAVA) == "oikea" else x1) * tg.RUUTU + 8, (y + 1) * tg.RUUTU - tg.LATTIASTA
    peli.kirjoita("SamusXPosition", x)
    peli.kirjoita("SamusYPosition", y)
    for nimi, arvo in (("X", x // 256 * 256), ("Y", max(0, min(y - 128, taso.kartta.korkeus * 256 - 256)))):
        peli.kirjoita(f"Layer1{nimi}Position", arvo)
    peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 20)


def kuole(peli):
    peli.kirjoita("Energy", 0)
    peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 60)
    tgapu.odota_huone(peli)


def rivilla(peli, kohta=K):
    """Listan kohdistin lopputason riville napeilla."""
    sivu = next(k for k, s in enumerate(tg.SIVUT.values()) if tg.TEKNIIKAT[kohta] in s)
    for _ in range(sivu):
        peli.paina("r")
    for _ in range(12):
        if peli.lue("TG_Kohta") == kohta:
            return
        peli.paina("alas")
    raise AssertionError("lopputason riviä ei löytynyt")


class Lista(unittest.TestCase):
    def yrita(self, peli):
        peli.paina("a")
        peli.aja(120)
        return peli.lue("GameState") != 2

    def test_aukeaa_vasta_kun_kaikki_vaatimukset_tayttyvat(self):
        peli = tgapu.lista()
        ryhmat = tg.vaatimukset(LOPPU, {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")})
        huoneet = tgapu.avaa_loppu(peli, LOPPU, ryhmia=len(ryhmat) - 1)
        rivilla(peli)
        self.assertEqual((peli.lue("TG_LoppuTehty"), peli.lue("TG_LoppuTarve")), (len(ryhmat) - 1, len(ryhmat)))
        self.assertFalse(self.yrita(peli))
        viimeinen = tg.huoneen_numero(ryhmat[-1][0])
        ennatys(peli, viimeinen - 1, 500)                       # taso 3 ei riitä
        self.assertFalse(self.yrita(peli))
        ennatys(peli, tg.huoneen_numero(ryhmat[-1][-1]), 500)   # taso 5 riittää tason 4 sijaan
        self.assertNotIn(tg.huoneen_numero(ryhmat[-1][-1]), huoneet)
        self.assertTrue(self.yrita(peli))
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Huone"), OSA1)

    def test_avattu_pysyy_auki_vaikka_vaatimuksia_tulisi_lisaa(self):
        peli = tgapu.lista()
        rivilla(peli)
        self.assertFalse(self.yrita(peli))
        ennatys(peli, OSA1, 500)                                # suoritus on ollut ainakin kesken
        self.assertTrue(self.yrita(peli))
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Huone"), OSA1)

    def test_koko_taso_on_oletus_ja_osat_valitaan_sen_jalkeen(self):
        peli = tgapu.lista()
        peli.kirjoita("TG_Taso", 3)
        rivilla(peli)
        for suunta in ("oikea", "vasen"):                       # lukossa ei ole valittavaa
            peli.paina(suunta)
            self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), (K, 0))
        tgapu.avaa_loppu(peli, LOPPU)
        for suunta, valinnat in (("oikea", [*range(1, OSIA + 1), 0]), ("vasen", [*range(OSIA, 0, -1), 0])):
            for valinta in valinnat:
                peli.paina(suunta)
                self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), (K, valinta))
        peli.paina("vasen")
        peli.paina("ylos")
        self.assertLess(peli.lue("TG_Taso"), tg.TASOJA)
        peli.paina("alas")
        self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), (K, 0))

    def test_sulut_ovat_koko_tason_tai_yhden_osan_ymparilla(self):
        peli = tgapu.lista()
        tgapu.avaa_loppu(peli, LOPPU)
        rivilla(peli)
        rivi = (peli.lue(peli.osoite("GameOptionsMenuObject_YPositions") + 2 * 7) - 4) // 8
        for valinta in range(OSIA + 1):
            laatat = kartan_rivi(peli, rivi)
            odotus = (21, 21 + 2 * OSIA) if valinta == 0 else (19 + 2 * valinta, 21 + 2 * valinta)
            self.assertEqual((laatat.index(0x8A), laatat.index(0x8B)), odotus, valinta)
            peli.paina("oikea")

    def test_vaatimuksissa_ovat_kaikki_sivun_tekniikat(self):
        tasot = {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")}
        ryhmat = tg.vaatimukset("lopputricks", tasot)
        vaikein = max(t for t in tasot if t.startswith("murderbeam_"))      # taso 4, tai vaikein, jos sitä ei ole
        self.assertIn([vaikein], ryhmat)
        self.assertIn(["xrayclimb_4", "xrayclimb_5", "iceclip_1", "iceclip_2"], ryhmat)
        self.assertIn([f"{LOPPU}_{OSIA}"], tg.vaatimukset(tg.FINAALI, tasot))


class Piilossa(unittest.TestCase):
    def test_piilotettu_ei_ole_listassa_eika_vaatimuksissa_mutta_pitaa_paikkansa(self):
        tasot = {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")} | {"loppujumps_1"}
        for tekniikka in ("ceilingbomb",):
            self.assertTrue(tg.listalla(tekniikka, tasot))
            with mock.patch.object(tg, "PIILOSSA", (tekniikka,)):
                self.assertFalse(tg.listalla(tekniikka, tasot))
                vaaditut = {nimi[:-2] for loppu in tg.LOPUT[:-1] for ryhma in tg.vaatimukset(loppu, tasot) for nimi in ryhma}
            self.assertNotIn(tekniikka, vaaditut)
            self.assertIn(tekniikka, tg.TEKNIIKAT)
            huone = tg.huoneen_numero(f"{tekniikka}_1")
            self.assertEqual(huone, tg.TEKNIIKAT.index(tekniikka) * tg.TASOJA)


class UusiVaatimus(unittest.TestCase):
    def test_ceiling_bomb_jump_vaaditaan_ellei_lopputasosta_ole_ennatysta(self):
        """Käyttäjän päätös 28.12.2026: ceiling bomb jump kuuluu BALL FINALin vaatimuksiin versiosta 3.9.0 alkaen."""
        tasot = {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")}
        self.assertIn("ceilingbomb_1", tasot)
        peli = tgapu.lista()
        for tekniikka in ("mockball", "midairmorph", "bombjump", "doublebomb", "vinobomb", "cwbj", "speedball", "springball"):
            for taso in (4, 5):
                if tekniikka in tg.SIVUT["BALL"] and f"{tekniikka}_{taso}" in tasot:
                    ennatys(peli, tg.huoneen_numero(f"{tekniikka}_{taso}"), 500)
        alku = peli.tallenna()
        for lisaksi, auki in ((None, False), ("ceilingbomb_2", False), ("ceilingbomb_3", True), ("loppuball_1", True)):
            with self.subTest(lisaksi=lisaksi):
                peli.lataa(alku)
                if lisaksi:
                    ennatys(peli, tg.huoneen_numero(lisaksi), 500)
                rivilla(peli, tg.TEKNIIKAT.index("loppuball"))
                peli.aja(2)
                if not auki:
                    self.assertEqual(peli.lue("TG_LoppuTehty"), peli.lue("TG_LoppuTarve") - 1)
                peli.paina("a")
                peli.aja(120)
                self.assertEqual(peli.lue("GameState") != 2, auki)


class Kello(unittest.TestCase):
    def test_kello_kay_osasta_toiseen_ja_kuoleman_yli(self):
        peli = tgapu.harjoitus(OSA1)
        viivan_yli(peli)
        peli.aja(50)
        maaliin(peli)
        vali = ennatys(peli, OSA1)
        self.assertGreaterEqual(vali, 50)
        self.assertEqual(ovesta(peli, tg.SEURAAVA), OSA1 + 1)
        self.assertEqual(paikka(peli), alkupaikka(OSA1 + 1))
        aika = peli.lue("TG_Aika")
        self.assertGreater(aika, vali, "matka ovelle lasketaan mukaan")
        peli.aja(30)
        self.assertEqual(peli.lue("TG_Aika"), aika + 30, "kello käy jo ennen lähtöviivaa")
        viivan_yli(peli)
        self.assertGreater(peli.lue("TG_Aika"), aika + 30)
        aika = peli.lue("TG_Aika")
        kuole(peli)
        self.assertEqual(peli.lue("TG_Huone"), OSA1 + 1)
        self.assertEqual(paikka(peli), alkupaikka(OSA1 + 1))
        self.assertGreaterEqual(peli.lue("TG_Aika"), aika)
        viivan_yli(peli)
        for _ in range(OSIA - 2):
            maaliin(peli)
            ovesta(peli, tg.SEURAAVA)
            viivan_yli(peli)
        maaliin(peli)
        loppu = peli.lue("TG_Aika")
        self.assertEqual((peli.lue("TG_Maalissa"), ennatys(peli, VIKA)), (2, loppu))
        self.assertGreater(loppu, aika)
        peli.aja(30)
        self.assertEqual(peli.lue("TG_Aika"), loppu, "kello pysähtyy viimeisen osan maaliin")

    def test_kuolema_osassa_1_aloittaa_kellon_alusta(self):
        peli = tgapu.harjoitus(OSA1)
        viivan_yli(peli)
        peli.aja(100)
        kuole(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_Aika"), peli.lue("TG_LoppuKello")), (OSA1, 0, 0))

    def test_yksi_osa_on_harjoittelua_ja_sen_ovi_vie_listaan(self):
        for osa in range(1, OSIA):                              # viimeinen on Kraid, ja ovelle on pitkä matka
            with self.subTest(osa=osa):
                peli = tgapu.lista()
                tgapu.avaa_loppu(peli, LOPPU)
                rivilla(peli)
                for _ in range(osa):
                    peli.paina("oikea")
                peli.paina("a")
                peli.aja_kunnes(lambda: peli.lue("GameState") != 2, 300)
                tgapu.odota_huone(peli)
                self.assertEqual(peli.lue("TG_Huone"), OSA1 + osa - 1)
                viivan_yli(peli)
                kuole(peli)
                self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_Aika")), (OSA1 + osa - 1, 0))
                viivan_yli(peli)
                maaliin(peli)
                self.assertEqual((peli.lue("TG_Maalissa"), peli.lue("TG_LoppuKello") & 1), (1, 0))
                ovesta(peli, tg.SEURAAVA, odota=tgapu.odota_lista)
                self.assertEqual([ennatys(peli, OSA1 + k) for k in range(OSIA)], [0] * OSIA)
                self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), (K, osa))
                peli.paina("vasen")                             # koko taso on taas tavallinen suoritus
                while peli.lue("TG_Taso"):
                    peli.paina("vasen")
                peli.paina("a")
                peli.aja_kunnes(lambda: peli.lue("GameState") != 2, 300)
                tgapu.odota_huone(peli)
                viivan_yli(peli)
                self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_LoppuKello")), (OSA1, 1))

    def test_kesken_aloitetusta_ei_saa_ennatysta(self):
        peli = tgapu.harjoitus(VIKA)
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual((peli.lue("TG_Maalissa"), ennatys(peli, VIKA)), (1, 0))

    def test_hidastus_osassa_1_estaa_koko_tason_ennatyksen(self):
        peli = tgapu.harjoitus(OSA1)
        peli.kirjoita("TG_Hidastus", 1)
        viivan_yli(peli)
        peli.kirjoita("TG_Hidastus", 0)
        maaliin(peli)
        ovesta(peli, tg.SEURAAVA)
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual([ennatys(peli, h) for h in (OSA1, OSA1 + 1)], [0, 0])

    def test_malli_kesken_suorituksen_ei_tallenna_eika_lopeta_sita(self):
        peli = tgapu.harjoitus(OSA1)
        viivan_yli(peli)
        maaliin(peli)
        while ovesta(peli, tg.SEURAAVA) != VIKA:
            viivan_yli(peli)
            maaliin(peli)
        ennen = peli.lue("TG_Aika")
        self.assertEqual(tgapu.aja_malli(peli)[0], 1)
        self.assertEqual(ennatys(peli, VIKA), 0)
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 0, 600)
        tgapu.odota_huone(peli)
        self.assertGreater(peli.lue("TG_Aika"), ennen)
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual((peli.lue("TG_Maalissa"), ennatys(peli, VIKA)), (2, peli.lue("TG_Aika")))


class Varusteet(unittest.TestCase):
    def test_osilla_on_omat_varusteet_ja_ohjeet(self):
        esineet = []
        for osa in (1, 2):
            peli = tgapu.harjoitus(OSA1 + osa - 1)
            esineet.append(peli.lue("EquippedItems"))
        self.assertEqual(esineet, [0x0004, 0x8004])


class TricksOsat(unittest.TestCase):
    """Osat, joissa on kaksi tekniikkaa samassa huoneessa. Läpäisyn todistaa malli (test_tg_mallit)."""

    def osa(self, numero):
        return Nauhoitin(tgapu.lista(), OSA1 + numero - 1)

    def test_osa_1_alkaa_alusta_kun_kuiluun_putoaa_ilman_moonfallia(self):
        n = self.osa(1)
        n.kunnes(lambda: n.x >= 374, "oikea")
        gateglitch.valitse(n, gateglitch.SUPERIT)
        gateglitch.piikkien_yli(n, 21 * 16, tricks.PORTTI)
        gateglitch.vihrea(n, tricks.PORTTI)
        n.kunnes(lambda: n.lue("TG_Siirto"), "vasen", enintaan=900)
        self.assertEqual((n.lue("TG_Kohde"), n.lue("TG_Maalissa")), (OSA1, 0))

    def test_osa_3_este_aukeaa_vasta_crystal_flashista(self):
        n = self.osa(3)
        n.kunnes(lambda: n.x >= 66, "oikea")
        crystalflash.valitse(n, crystalflash.POMMIT)
        for lahto, x in ((88, 136), (148, 232)):
            self.assertEqual(n.lue("LT_Vaihe"), 0)
            charge.hyppaa(n, lahto, x)
            charge.hyokkaa(n)
        n.kunnes(lambda: n.lue("LT_Vaihe") == 2, enintaan=400)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("PowerBombs")), (0, 11))
        charge.hyppaa(n, 244, 20 * 16 + 16)
        n.kunnes(lambda: n.lue("Energy") < 50, "oikea")
        n.kunnes(lambda: n.x >= 29 * 16, "oikea")
        crystalflash.crystal_flash(n)
        n.kunnes(lambda: n.lue("TGP_Auki"), enintaan=600)

    def test_osa_4_kolme_sadetta_on_kytkettava_tauolla(self):
        n = self.osa(4)
        self.assertEqual(n.lue("EquippedBeams") & 8, 0)
        self.assertEqual(n.lue("CollectedBeams") & 0xF, 0xF)


class Ball3(unittest.TestCase):
    def test_laavarakojen_onnistumiset_eivat_auta_kuilussa(self):
        """Pylväs vaatii yhdeksän nopeaa nousua, joten putki alkaa kuilun alla nollasta, mutta kuilussa se ei nollaudu."""
        peli = tgapu.harjoitus(tg.huoneen_numero("loppuball_3"))
        viivan_yli(peli)
        peli.kirjoita("TG_Putki", 8)
        peli.aja(5)
        self.assertEqual(peli.lue("TG_Putki"), 8)
        peli.kirjoita("SamusXPosition", 40 * 16)
        peli.aja(3)
        self.assertEqual((peli.lue("TG_Putki"), peli.lue("TGP_Auki")), (0, 0))
        peli.kirjoita("TG_Putki", 4)
        peli.aja(5)
        self.assertEqual(peli.lue("TG_Putki"), 4)


class Ball4(unittest.TestCase):
    """Kaksi ketjua: pylväs aukeaa vasta, kun kumpikin tasanne on noustu ketjulla. Läpäisyn todistaa malli (test_tg_mallit)."""

    def osa(self):
        return Nauhoitin(tgapu.lista(), tg.huoneen_numero("loppuball_4"))

    def siirra(self, n, sarake, rivi):
        for nimi, arvo in (("X", sarake * 16 + 8), ("Y", rivi * 16 - tg.LATTIASTA)):
            n.peli.kirjoita(f"Samus{nimi}Position", arvo)
            n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
        n.aja(60)

    def tila(self, n):
        return n.lue("LB_Toinen"), n.lue("TGP_Auki")

    def test_kumpikin_ketju_tarvitaan(self):
        n = self.osa()
        cwbj.tasanteelle(n, 170, 2)
        n.aja(3)
        self.assertEqual(self.tila(n), (1, 0))
        alku = n.tallenna()
        cwbj.tasanteelle(n, 437, 4)
        n.aja(3)
        self.assertEqual(self.tila(n), (1, 1))
        n.lataa(alku)
        n.peli.kirjoita("LB_Toinen", 0)                         # sama ketju, kun alemmalle tasanteelle on vain hypätty
        n.peli.kirjoita("CB_Vaadittu", 2)
        n.peli.kirjoita("CB_Pohja", 0)
        cwbj.tasanteelle(n, 437, 4)
        n.aja(3)
        self.assertEqual(self.tila(n), (0, 0))
        self.assertEqual(tgapu.palaute(n.peli), "START AGAIN FROM THE LEFT")

    def test_reitti_kelpaa_tasanteilla_kaynnin_jalkeen(self):
        """Tasanteelta lähtenyt lento ei saa jäädä estämään seuraavaa ketjua, joka alkaa oikeasta paikasta."""
        n = self.osa()
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=120)
        for sarake, rivi in ((24, 23), (38, 17), (24, 23)):     # tasanteilla käynti ja pommihyppy kummallakin
            self.siirra(n, sarake, rivi)
            cwbj.palloksi(n)
            n.aja(1, "x")
            n.aja(120)
            self.assertEqual((*self.tila(n), n.lue("CB_Ylhaalta")), (0, 0, 1), (sarake, rivi))
            n.kunnes(lambda: n.liike not in (4, 8), "ylos", enintaan=60)
        self.siirra(n, 6, 27)
        cwbj.tasanteelle(n, 170, 2)
        n.aja(3)
        self.assertEqual(self.tila(n), (1, 0))
        cwbj.tasanteelle(n, 437, 4)
        n.aja(3)
        self.assertEqual(self.tila(n), (1, 1))
        n.kunnes(lambda: n.liike not in (4, 8), "ylos", enintaan=60)
        self.siirra(n, 24, 21)                                  # putoaa takaisin alemmalle: ketju uudestaan
        self.assertEqual(self.tila(n), (1, 0))
        cwbj.tasanteelle(n, 437, 4)
        n.aja(3)
        self.assertEqual(self.tila(n), (1, 1))

    def test_lahtolattia_aloittaa_alusta(self):
        n = self.osa()
        cwbj.tasanteelle(n, 170, 2)
        n.aja(3)
        self.siirra(n, 24, 23)
        self.assertEqual(self.tila(n), (1, 0))
        self.siirra(n, 6, 27)
        self.assertEqual((*self.tila(n), n.lue("CB_Vaadittu"), n.lue("CB_Pohja")), (0, 0, 2, 0))

    def test_tasanteille_hyppaaminen_ei_avaa(self):
        n = self.osa()
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=120)
        self.siirra(n, 24, 23)
        self.siirra(n, 38, 17)
        n.aja(60, "oikea")
        self.assertEqual((*self.tila(n), n.maalissa), (0, 0, False))

    def test_mitat_ovat_samat_kuin_kartassa(self):
        peli = tgapu.lista()
        etuala = tg.Taso(tg.KARTAT / "loppuball_4.txt").kartta.etuala
        ylempi, alempi = (peli.osoite(nimi) & 0xFFFF for nimi in ("LB_Ylempi", "LB_Alempi"))
        def huippu(x):
            return next(y for y in range(13, 32) if etuala[y][x][0] >> 12 == 8) * 16
        self.assertEqual({huippu(x) for x in range(17, 30)}, {alempi})
        self.assertEqual((huippu(ylempi // 16), huippu(1)), (17 * 16, alempi + 4 * 16))
        self.assertNotEqual(huippu(ylempi // 16 - 1), 17 * 16)


class Finaali(unittest.TestCase):
    def test_nakyy_vasta_kun_kaikki_lopputasot_ovat_valmiit(self):
        kaikki = {f"{loppu}_{osa}" for loppu in tg.LOPUT for osa in range(1, tg.OSIA[loppu] + 1)}
        with mock.patch.object(tg, "PIILOSSA", ()):
            self.assertTrue(tg.listalla(tg.FINAALI, kaikki | {f"{loppu}_{tg.OSIA[loppu]}" for loppu in tg.LOPUT}))
            for loppu in tg.LOPUT:
                self.assertFalse(tg.listalla(tg.FINAALI, kaikki - {f"{loppu}_{tg.OSIA[loppu]}"}), loppu)

    def test_mother_brainin_kaato_on_koko_finaalin_ennatys_ja_vie_listaan(self):
        eka = tg.huoneen_numero("finaali_1")
        peli = tgapu.harjoitus(eka)
        for osa in range(3):
            peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")
            x0, _, x1, y = tg.Taso(tg.KARTAT / f"finaali_{osa + 1}.txt").maali
            oikealle = puoli(eka + osa, tg.SEURAAVA) == "oikea"
            x, y = (x0 if oikealle else x1) * tg.RUUTU + 8, (y + 1) * tg.RUUTU - tg.LATTIASTA
            taso = tg.Taso(tg.KARTAT / f"finaali_{osa + 1}.txt")
            for nimi, arvo in (("SamusXPosition", x), ("SamusYPosition", y), ("Layer1XPosition", x // 256 * 256),
                               ("Layer1YPosition", max(0, min(y - 128, taso.kartta.korkeus * 256 - 256)))):
                peli.kirjoita(nimi, arvo)
            peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 20)
            self.assertEqual(ovesta(peli, tg.SEURAAVA), eka + osa + 1)
        ennen = peli.lue("TG_Aika")
        self.assertGreater(ennen, 0)
        kuole(peli)
        self.assertEqual(peli.lue("TG_Huone"), eka + 3)
        self.assertGreaterEqual(peli.lue("TG_Aika"), ennen, "kello käy kuoleman yli")
        taistelu = mb.MotherBrain()
        taistelu.peli, taistelu.n = peli, Pelaaja(peli)
        taistelu.kunto = (peli.osoite("Enemy_health") & 0xFFFF) + mb.murderbeam.PAA
        peli.kirjoita("EquippedBeams", mb.KAIKKI)
        peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 60, "vasen")
        taistelu.n.aja(6, "oikea")
        taistelu.n.kunnes(lambda: mb.rutiini(peli, "MotherBrainBody_Phase2_Thinking"), enintaan=900)
        taistelu.voita()
        self.assertEqual(peli.lue("TG_Maalissa"), 2)
        self.assertEqual(ennatys(peli, eka + 3), peli.lue("TG_Aika"))
        self.assertGreater(ennatys(peli, eka + 3), ennen)
        tgapu.odota_lista(peli)


if __name__ == "__main__":
    unittest.main()
