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

REUNA, PILARI = malli.REUNA, malli.PILARI
IKKUNAT = {20: 5, 19: 5, 18: 4, 17: 3, 16: 2, 15: 2, 14: 1, 12: 6, 11: 5, 10: 4, 9: 3, 8: 2, 7: 1, 5: 4, 4: 4, 3: 4, 2: 2, 1: 1}
# osan 1 rako: montako pikseliä ennen reunaa hyppy lähtee kävelystä: monellako ruudulla potku onnistuu vähintään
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


class Rako(unittest.TestCase):
    """Osa 1: raon voi ylittää juosten, joten pylväs vaatii potkun pilarista ja molemmat crouch jumpit."""

    def setUp(self):
        self.n = osa(1)
        siirra(self.n, 18, 26)
        self.n.peli.kirjoita("Energy", 900)                     # laava tappaisi heti

    def reunoille(self, xt):
        for x in xt:
            self.n.kunnes(lambda: self.n.x >= x, "oikea")
            crouchjump.nousu(self.n)
        self.n.aja(10)

    def kavelylahdot(self, alku):
        """Kävely sarakkeesta 18 + alku pikseliä ja hyppy nappi pohjassa jokaisella ruudulla ennen reunaa.
        Uusi painallus pilarin takana on potku niin monella ruudulla kuin IKKUNAT kertoo, ja jokainen potku lasketaan."""
        n = self.n
        n.peli.kirjoita("SamusXPosition", n.x + alku)
        n.kunnes(lambda: n.x >= REUNA - 22, "oikea")
        lahdot, ikkunat = [], {}
        while n.x < REUNA:
            lahdot.append((REUNA - n.x, n.tallenna()))
            n.aja(1, "oikea")
        for lahto, tila in lahdot:
            n.lataa(tila)
            n.aja(72, "oikea", "a")
            ikkunat[lahto] = 0
            for _ in range(22):
                jatko = n.tallenna()
                n.aja(2, "oikea")
                n.aja(2, "oikea", "a")
                if n.liike == 0x14:
                    n.aja(1, "oikea", "a")
                    self.assertEqual(n.lue("LJ_Potkaistu"), 1, (lahto, n.x, n.y))
                    ikkunat[lahto] += 1
                n.lataa(jatko)
                n.aja(1, "oikea", "a")
        for lahto, ruutuja in ikkunat.items():                  # pikselin osat voivat lisätä yhden ruudun
            self.assertIn(ruutuja - IKKUNAT.get(lahto, 0), (0, 1), ikkunat)
        self.assertGreaterEqual(len(ikkunat), 7)

    def test_ohjeen_mukainen_lahto_johtaa_potkuun_1(self):
        self.kavelylahdot(0)

    def test_ohjeen_mukainen_lahto_johtaa_potkuun_2(self):
        self.kavelylahdot(1)

    def test_ohjeen_mukainen_lahto_johtaa_potkuun_3(self):
        self.kavelylahdot(2)

    def test_juosten_ylitetty_rako_ei_riita(self):
        n = self.n
        n.kunnes(lambda: n.x >= REUNA - 12, "oikea", "b")
        n.aja(40, "oikea", "b", "a")
        n.kunnes(lambda: damageboost.maassa(n), "oikea", "b")
        self.assertGreater(n.x, 38 * 16 - 8)
        n.aja(2)
        self.assertIn("LESS SPEED", tgapu.palaute(n.peli))
        self.reunoille(malli.KYYKYT)
        self.assertEqual((n.lue("LJ_Vaihe"), n.lue("LJ_Potkaistu"), n.lue("TGP_Auki")), (3, 0, 0))
        self.assertEqual(tgapu.palaute(n.peli), "KICK OFF THE PILLAR FIRST")
        n.aja(60, "oikea", "a")
        self.assertFalse(n.maalissa)

    def test_hypysta_neuvotaan_kuten_harjoituksissa(self):
        n, tila = self.n, self.n.tallenna()
        for ennen, napit, teksti in ((34, (), "JUMP CLOSER TO THE EDGE"), (12, ("b",), "LESS SPEED")):
            with self.subTest(teksti=teksti):
                n.lataa(tila)
                n.peli.kirjoita("SamusXPosition", 15 * 16)
                cwj.hyppy(n, REUNA - ennen, *napit)
                for _ in range(150):
                    if tgapu.palaute(n.peli):
                        break
                    n.aja(1, "oikea", "a", *napit)
                self.assertIn(teksti, tgapu.palaute(n.peli))

    def test_potku_ei_yksin_avaa_pylvasta(self):
        malli.raon_yli(self.n)
        self.assertEqual((self.n.lue("LJ_Potkaistu"), self.n.lue("TGP_Auki")), (1, 0))
        self.reunoille(malli.KYYKYT[:1])
        self.assertEqual((self.n.lue("LJ_Potkaistu"), self.n.lue("TGP_Auki")), (1, 0))
        self.reunoille(malli.KYYKYT[1:])
        self.assertEqual(self.n.lue("TGP_Auki"), 1)

    def test_kuoppaan_putoaminen_vie_potkun(self):
        malli.raon_yli(self.n)
        for x, rivi in ((31, 28), (32, 30), (35, 32)):
            with self.subTest(sarake=x):
                self.n.peli.kirjoita("LJ_Potkaistu", 1)
                siirra(self.n, x, rivi)
                self.assertEqual((self.n.lue("LJ_Vaihe"), self.n.lue("LJ_Potkaistu")), (1, 0))

    def test_laavarako_reunojen_valissa_ei_vie_potkua(self):
        malli.raon_yli(self.n)
        siirra(self.n, 51, 28)
        self.assertEqual((self.n.lue("LJ_Vaihe"), self.n.lue("LJ_Potkaistu")), (3, 1))

    def test_vain_lahtotasanteelta_alkanut_hyppy_kelpaa(self):
        """Sama potku kahdesti: toisella kerralla hypyn alku siirretään ilmassa pilarin päälle."""
        n = self.n
        cwj.hyppy(n, REUNA - 12)
        alku = n.tallenna()
        for lahto, tulos in ((REUNA + 4, 1), (PILARI - 4, 0)):
            with self.subTest(lahto=lahto):
                n.lataa(alku)
                n.peli.kirjoita("CWJ_Lahto", lahto)
                cwj.potku(n, PILARI)
                n.aja(1, "oikea", "a")
                self.assertEqual((n.liike, n.lue("LJ_Potkaistu")), (0x14, tulos))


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


def rom(peli, nimi, k):
    """Taulukon k:s sana rakennetusta ROMista."""
    osoite = peli.osoite(nimi) + 2 * k
    kohta = (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)
    return int.from_bytes(peli._rom[kohta:kohta + 2], "little")


class Kartat(unittest.TestCase):
    def test_taulukot_vastaavat_karttoja(self):
        peli = tgapu.lista()
        for numero in (2, 3):
            lattia, reuna = rom(peli, "LJ_Lattiat", numero - 1), rom(peli, "LJ_Reunat", numero - 1)
            etuala = taso(numero).kartta.etuala
            self.assertTrue(any(etuala[lattia // 16][x][0] >> 12 == 8 and not etuala[lattia // 16 - 1][x][0] >> 12 for x in range(12, 45)))
            x, rivi = pylvas(numero)
            self.assertTrue(etuala[rivi][reuna // 16][0] >> 12 == 8 and reuna // 16 < x)
        self.assertEqual(rom(peli, "GP_Lattiat", 5), pylvas(4)[1] * 16)
        self.assertEqual([rom(peli, "CJ_Lattiat_loppu", k) for k in range(3)], [20 * 16, pylvas(1)[1] * 16, 0])

    def test_osan_1_raon_mitat(self):
        """Mitat ovat samat kuin CWJ-harjoituksissa: pienikin muutos vie potkun ohjeen mukaisesta lähdöstä."""
        peli = tgapu.lista()
        lattia, takana, alempi = (peli.osoite("LJ_" + nimi) & 0xFFFF for nimi in ("Lattia", "Takana", "Alempi"))
        self.assertEqual([rom(peli, "CWJ_Mitat_loppu", k) for k in range(8)],
                         [alempi, 0x7FFF, 0, PILARI, 52, REUNA - 19, REUNA - 1, 0])
        etuala = taso(1).kartta.etuala

        def huippu(x):                                          # ylin kiinteä laatta käytävän katon alla
            return next(y for y in range(18, 40) if etuala[y][x][0] >> 12)
        sarakkeet = [huippu(x) - lattia // 16 for x in range(REUNA // 16 - 6, takana // 16 + 3)]
        self.assertEqual(sarakkeet, [0] * 6 + [6] * 4 + [0, 2, 4] + [6] * 5 + [2] * 3)
        self.assertEqual((PILARI - REUNA, takana - REUNA, alempi - lattia), (5 * 16, 12 * 16, 2 * 16))
        for x in range(REUNA // 16 - 6, takana // 16 + 3):
            self.assertEqual([etuala[y][x][0] >> 12 for y in range(lattia // 16 - 9, lattia // 16 - 7)], [8, 0])

    def test_plmia_on_enintaan_40(self):
        for numero in range(1, 5):
            self.assertLessEqual(len(taso(numero).plmt), 40)


if __name__ == "__main__":
    unittest.main()
