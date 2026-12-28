"""JUMPS-sivun lopputaso: tekniikan vaihto kesken huoneen, varusteet, pylväät ja taulukot. Läpäisyn todistaa malli (test_tg_mallit)."""
import unittest

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin  # mallit-kansio tulee polkuun tästä
import crouchjump
import cwj
import damageboost
import grapplejump
import gravityjump
import loppujumps as malli
from test_tg_kraidquick import Pelaaja as Ohjaaja
from test_tg_ovet import ovesta

ASKELMA, PILARI = 25 * 16, 30 * 16     # osa 1: askelman ja pilarin oikea reuna
OSA1 = tg.TEKNIIKAT.index("loppujumps") * tg.TASOJA
GRAVITY, MORPH, SPRING = 0x20, 0x04, 0x02


def osa(numero):
    n = Nauhoitin(tgapu.lista(), OSA1 + numero - 1)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=120)
    n.aja(12)
    return n


def taso(numero):
    return tg.Taso(tg.KARTAT / f"loppujumps_{numero}.txt")


def pylvas(numero):
    return next((x, y + 4) for nimi, x, y, _ in taso(numero).plmt if nimi == "TG_PLM_Este")


def siirra(n, x, rivi):
    """Samus seisomaan sarakkeeseen x rivin rivi lattialle."""
    for nimi, arvo in (("X", x * 16 + 8), ("Y", rivi * 16 - tg.LATTIASTA)):
        n.peli.kirjoita(f"Samus{nimi}Position", arvo)
        n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
    n.aja(60)


class Pylvaat(unittest.TestCase):
    def test_pylvas_on_kiinni_ilman_tekniikkaa_ja_syy_kerrotaan(self):
        for numero, teksti in ((1, "KICK OFF THE PILLAR FIRST"), (2, "DAMAGE BOOST OPENS THIS"),
                               (3, "SPRING BALL JUMP OPENS THIS"), (4, "FOUR JUMPS OPEN THIS")):
            with self.subTest(osa=numero):
                n = osa(numero)
                x, rivi = pylvas(numero)
                siirra(n, x - 2, rivi)
                self.assertEqual(tgapu.palaute(n.peli), teksti)
                n.aja(40, "oikea", "b")
                n.aja(60, "oikea", "b", "a")
                self.assertEqual((n.lue("TGP_Auki"), n.maalissa), (0, False))
                self.assertLess(n.x, x * 16)
                n.peli.kirjoita("TGP_Auki", 1)
                n.kunnes(lambda: damageboost.maassa(n), enintaan=120)
                n.kunnes(lambda: n.maalissa, "oikea", enintaan=120)

    def test_grapple_jumpin_pylvas_aukeaa_neljannesta_hypysta(self):
        n = osa(4)
        grapplejump.tartu(n, 202)
        grapplejump.irrota(n, 4, vasen=224, oikea=250)
        for hyppy in range(1, 5):
            grapplejump.ilmahyppy(n, 12)
            self.assertEqual(n.lue("TGP_Auki"), int(hyppy == 4))


class Pilari(unittest.TestCase):
    """Osa 1: raon voi ylittää juosten, joten pylväs vaatii potkun pilarista ja molemmat crouch jumpit."""

    def setUp(self):
        self.n = osa(1)
        siirra(self.n, 25, 28)
        cwj.seinaan(self.n)

    def potkaise(self):
        cwj.hyppy(self.n, ASKELMA, [(PILARI, 2)])

    def reunoille(self, n, xt):
        for x in xt:
            n.kunnes(lambda: n.x >= x, "oikea")
            crouchjump.nousu(n)
        n.aja(10)

    def test_juosten_ylitetty_rako_ei_riita(self):
        n = self.n
        n.aja(14, "oikea", "b")
        n.aja(40, "oikea", "b", "a")
        n.kunnes(lambda: damageboost.maassa(n), "oikea", "b")
        self.assertGreater(n.x, 35 * 16 - 8)
        self.reunoille(n, malli.KYYKYT)
        self.assertEqual((n.lue("LJ_Vaihe"), n.lue("LJ_Potkaistu"), n.lue("TGP_Auki")), (3, 0, 0))
        n.aja(60, "oikea", "a")
        self.assertFalse(n.maalissa)

    def test_potku_ei_yksin_avaa_pylvasta(self):
        self.potkaise()
        self.assertEqual((self.n.lue("LJ_Potkaistu"), self.n.lue("TGP_Auki")), (1, 0))
        self.reunoille(self.n, malli.KYYKYT[:1])
        self.assertEqual((self.n.lue("LJ_Potkaistu"), self.n.lue("TGP_Auki")), (1, 0))
        self.reunoille(self.n, malli.KYYKYT[1:])
        self.assertEqual(self.n.lue("TGP_Auki"), 1)

    def test_kuoppaan_putoaminen_vie_potkun(self):
        self.potkaise()
        self.n.peli.kirjoita("Energy", 900)                     # laava tappaisi heti
        siirra(self.n, 32, 29)
        self.assertEqual((self.n.lue("LJ_Vaihe"), self.n.lue("LJ_Potkaistu")), (1, 0))

    def test_laavarako_reunojen_valissa_ei_vie_potkua(self):
        self.potkaise()
        self.n.peli.kirjoita("Energy", 900)
        siirra(self.n, 51, 28)
        self.assertEqual((self.n.lue("LJ_Vaihe"), self.n.lue("LJ_Potkaistu")), (3, 1))


class Pelaaja(Ohjaaja):
    """Mallien liikkeet oikealla ohjaimella: peli luulee pelaajan pelaavan, joten kello, ovet ja ennätys toimivat."""
    y = property(lambda self: self.lue("SamusYPosition"))
    liike = property(lambda self: self.lue("MovementType") & 0xFF)
    maalissa = property(lambda self: self.lue("TG_Maalissa") != 0)
    kunnes, kunnes_pysahtyy, seinahyppy = Nauhoitin.kunnes, Nauhoitin.kunnes_pysahtyy, Nauhoitin.seinahyppy

    def aja(self, ruutuja, *napit):
        """Tauon latausruutuja ei lasketa: niillä peli ei lue nappeja."""
        for _ in range(ruutuja):
            self.peli.aja(1, *napit)
            while self.lue("GameState") in (0xD, 0xE, 0x10, 0x11):
                self.peli.aja(1, *napit)

    def tallenna(self):
        return self.peli.tallenna()

    def lataa(self, tila):
        self.peli.lataa(tila)


class KokoTaso(unittest.TestCase):
    def test_osasta_1_osaan_4_yhtena_suorituksena(self):
        peli = tgapu.harjoitus(OSA1)
        ajat = []
        for numero in range(1, 5):
            self.assertEqual(peli.lue("TG_Huone"), OSA1 + numero - 1)
            n = Pelaaja(peli)
            getattr(malli, f"taso_{numero}")(n)
            peli.aja(2)
            ajat.append(peli.lue(peli.osoite("TG_Ennatykset") + 2 * (OSA1 + numero - 1)))
            if numero < 4:
                n.kunnes(lambda: n.x >= taso(numero).ovi[0] * 16 - 24, "oikea")
                self.assertEqual(ovesta(peli, tg.SEURAAVA), OSA1 + numero)
        self.assertEqual(ajat, sorted(ajat))
        self.assertGreater(ajat[0], 0)
        self.assertEqual((peli.lue("TG_Maalissa"), ajat[3]), (2, peli.lue("TG_Aika")))     # 2 = uusi ennätys


class Vaiheet(unittest.TestCase):
    def test_vaihe_seuraa_lattiaa_jolla_samus_seisoo(self):
        for numero, sarake in ((1, 20), (2, 22), (3, 24)):
            with self.subTest(osa=numero):
                n = osa(numero)
                self.assertEqual(n.lue("LJ_Vaihe"), 1)
                kartta = taso(numero).kartta
                rivi = next(y for y in range(12, 40) if kartta.etuala[y][sarake][0] >> 12 and not kartta.etuala[y - 1][sarake][0] >> 12
                            and not kartta.etuala[y - 3][sarake][0] >> 12)
                siirra(n, sarake, rivi)
                self.assertEqual(n.lue("LJ_Vaihe"), 2)
                if numero == 1:
                    siirra(n, 45, rivi)
                    self.assertEqual(n.lue("LJ_Vaihe"), 3)
                siirra(n, 7, taso(numero).alku[1])
                self.assertEqual(n.lue("LJ_Vaihe"), 1)

    def test_osan_3_varusteet_vaihtuvat_vaiheen_mukana(self):
        def varusteet():
            return tuple(n.lue(nimi) & (GRAVITY | MORPH | SPRING) for nimi in ("CollectedItems", "EquippedItems"))
        n = osa(3)
        self.assertEqual(varusteet(), (GRAVITY, GRAVITY))
        siirra(n, 18, 25)                                       # kieleke veden alla
        self.assertEqual(varusteet(), (GRAVITY, GRAVITY))
        siirra(n, 24, 21)
        self.assertEqual(varusteet(), (MORPH | SPRING, MORPH))
        siirra(n, 14, 43)
        self.assertEqual(varusteet(), (GRAVITY, GRAVITY))


class GravityJump(unittest.TestCase):
    def test_ikkuna_on_sama_kuin_pelissa(self):
        """Osan 3 kielekkeelle yltävät samat hypyt, joista palkki sanoo GOOD."""
        n = osa(3)
        damageboost.kohtaan(n, 14 * 16)
        tila = n.tallenna()
        paasi, hyva = [], []
        for viive in range(12, 31):
            n.lataa(tila)
            gravityjump.painovoima(n, viive)
            if n.lue("TG_PalkkiTulos") == 1:
                hyva.append(viive)
            try:
                n.kunnes(lambda: n.y + 22 < 25 * 16, "a", enintaan=120)
                n.kunnes(lambda: damageboost.maassa(n), "oikea", "a", enintaan=200)
            except TimeoutError:
                continue
            if n.y < 25 * 16:
                paasi.append(viive)
        self.assertEqual(paasi, hyva)


class Kartat(unittest.TestCase):
    def test_taulukot_vastaavat_karttoja(self):
        peli = tgapu.lista()

        def rom(nimi, k):
            osoite = peli.osoite(nimi) + 2 * k
            kohta = (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)
            return int.from_bytes(peli._rom[kohta:kohta + 2], "little")
        for numero in (2, 3):
            lattia, reuna = rom("LJ_Lattiat", numero - 1), rom("LJ_Reunat", numero - 1)
            etuala = taso(numero).kartta.etuala
            self.assertTrue(any(etuala[lattia // 16][x][0] >> 12 == 8 and not etuala[lattia // 16 - 1][x][0] >> 12 for x in range(12, 45)))
            x, rivi = pylvas(numero)
            self.assertTrue(etuala[rivi][reuna // 16][0] >> 12 == 8 and reuna // 16 < x)
        self.assertEqual(rom("GP_Lattiat", 5), pylvas(4)[1] * 16)
        self.assertEqual([rom("CJ_Lattiat_loppu", k) for k in range(3)], [20 * 16, pylvas(1)[1] * 16, 0])
        self.assertEqual([rom("CWJ_Mitat_loppu", k) for k in range(4)], [28 * 16, 0x7FFF, PILARI, 0])
        kiinteaa = [s >> 12 == 8 for s, _ in taso(1).kartta.etuala[27][24:43]]
        self.assertEqual([x + 24 for x, on in enumerate(kiinteaa) if on], [ASKELMA // 16 - 1, PILARI // 16 - 1])

    def test_plmia_on_enintaan_40(self):
        for numero in range(1, 5):
            self.assertLessEqual(len(taso(numero).plmt), 40)


if __name__ == "__main__":
    unittest.main()
