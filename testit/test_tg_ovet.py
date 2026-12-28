"""Saman tekniikan tasojen väliset ovet: eteen ja taakse, tulo maaliovelle ja paluureitti alkuun."""
import json
import shutil
import tempfile
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import paluureitti
import tg

VARUSTEET = ("Energy", "Missiles", "SuperMissiles", "PowerBombs", "EquippedItems", "EquippedBeams")
KYTKIMET = ("TG_Hidastus", "TG_NaytaNapit", "TG_OmatVarusteet")


def taso(huone):
    return tg.Taso(tg.KARTAT / f"{tg.TEKNIIKAT[huone // tg.TASOJA]}_{huone % tg.TASOJA + 1}.txt")


def tasoja(tekniikka):
    return sum((tg.KARTAT / f"{tg.TEKNIIKAT[tekniikka]}_{t + 1}.txt").is_file() for t in range(tg.TASOJA))


def puoli(huone, numero):
    return next(p for p, _, n in taso(huone).kartta.ovien_paikat if n == numero)


def suljettu(huone):
    """Mother Brainin areenalla ei ole ovia: edellisen tason ovesta pääsee sisään, ja voitto vie listaan."""
    return taso(huone).pomo == "motherbrain"


def ovesta(peli, numero, odota=tgapu.odota_huone):
    """Kävelee lähellä olevalle ovelle, ampuu sen auki ja menee läpi. Palauttaa huoneen, johon tuli."""
    suunta = puoli(peli.lue("TG_Huone"), numero)
    siirtyi = peli.lue("TG_Siirto")
    for _ in range(60):
        siirtyi = siirtyi or peli.lue("TG_Siirto")
        peli.aja(1, *() if siirtyi else (suunta,))
    if siirtyi:                                                 # ovi oli jo auki
        odota(peli)
        return peli.lue("TG_Huone")
    peli.aja(10)
    peli.paina("x", jalkeen=25)
    peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 300, suunta)
    odota(peli)
    return peli.lue("TG_Huone")


def paikka(peli):
    return peli.lue("SamusXPosition"), peli.lue("SamusYPosition")


def alkupaikka(huone):
    x, y = taso(huone).alku
    return x * 16 + 8, y * 16 - tg.LATTIASTA


def ovipaikka(huone):
    x, y, _ = taso(huone).ovi
    return x * 16 + 8, y * 16 - tg.LATTIASTA


class Ovet(unittest.TestCase):
    def molempiin_suuntiin(self, tekniikka):
        for huone in range(tekniikka * tg.TASOJA + 1, tekniikka * tg.TASOJA + tasoja(tekniikka)):
            with self.subTest(huone=huone):
                edellinen = huone - 1
                peli = tgapu.harjoitus(edellinen)
                varusteet = [peli.lue(nimi) for nimi in VARUSTEET]
                tgapu.vaihda_huone(peli, huone)
                if suljettu(huone):
                    tgapu.vaihda_huone(peli, edellinen | tg.MAALIOVELLE)
                else:
                    self.assertEqual(ovesta(peli, tg.EDELLINEN), edellinen)
                for ruutuja in (1, 60):         # Samus pysyy paikallaan eikä kello käynnisty
                    peli.aja(ruutuja)
                    self.assertEqual(paikka(peli), ovipaikka(edellinen))
                    self.assertEqual([peli.lue(n) for n in ("TG_Kesken", "TG_Aika", "TG_Maalissa", "TG_Malli")], [0] * 4)
                self.assertEqual(peli.lue("PoseXDirection") & 0xFF, 4 if puoli(edellinen, tg.SEURAAVA) == "oikea" else 8)
                self.assertEqual([peli.lue(nimi) for nimi in VARUSTEET], varusteet)
                self.assertEqual(peli.lue("TG_Taso"), edellinen % tg.TASOJA)
                self.assertEqual(ovesta(peli, tg.SEURAAVA), huone)
                x, y = alkupaikka(huone)
                self.assertEqual(paikka(peli), (x, y + 8 * suljettu(huone)))    # areenan lattia on puolikasta laattaa kuten pelissä
                self.assertEqual(peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA), bytes(10 * tg.PAIKKOJA))


def _lisaa():
    for k, nimi in enumerate(tg.TEKNIIKAT):
        if tasoja(k) and nimi not in tg.LOPUT:          # lopputasossa ei ole ovia taaksepäin: test_tg_loppu
            setattr(Ovet, f"test_{nimi}", lambda self, k=k: self.molempiin_suuntiin(k))


_lisaa()


class Maaliovelta(unittest.TestCase):
    def saavu(self, huone):
        """Seuraavan tason ovesta taaksepäin huoneen maaliovelle."""
        peli = tgapu.harjoitus(huone + 1)
        self.assertEqual(ovesta(peli, tg.EDELLINEN), huone)
        return peli

    def test_kytkimet_ja_omat_varusteet_sailyvat(self):
        peli = tgapu.lista()
        for nimi, arvo in zip(KYTKIMET, (1, 0, 1)):
            peli.kirjoita(nimi, arvo)
        peli.kirjoita("TG_OmatEsineet", 0x1004)
        tgapu.huoneeseen(peli, 2)
        self.assertEqual(ovesta(peli, tg.EDELLINEN), 1)
        self.assertEqual([peli.lue(nimi) for nimi in KYTKIMET], [1, 0, 1])
        self.assertEqual(peli.lue("EquippedItems"), 0x1004)

    def test_tulo_kertoo_tason(self):
        peli = self.saavu(8)
        self.assertEqual(tgapu.palaute(peli), "BACK TO 4 HARD")
        peli.aja(125)
        self.assertEqual(tgapu.palaute(peli), "")

    def test_ovi_ja_lattia_nakyvat_heti(self):
        """Kamera pysyy paikallaan, kunnes pelaaja hyppää, joten Samus ei saa seistä kellon takana eikä aivan kuvan alareunassa."""
        for polku in sorted(tg.KARTAT.glob("*_[0-9].txt")):
            with self.subTest(huone=polku.stem):
                ovi = tg.Taso(polku).tiedot(False, 0, 0)[0][3]
                _, samus_y, _, kamera_y, _ = map(int, ovi.split("dw")[1].split(","))
                if kamera_y:                    # huoneen yläreunassa kamera ei pääse ylemmäs
                    self.assertGreaterEqual(samus_y + tg.LATTIASTA - 4 * tg.RUUTU - kamera_y, 56, "ovi kellon alla")
                self.assertLessEqual(samus_y + tg.LATTIASTA - kamera_y, 224 - tg.RUUTU, "lattian ylin rivi kuvassa")

    def test_portin_neuvo_nakyy_kunnes_portti_aukeaa(self):
        ensimmainen = tg.TEKNIIKAT.index("gateglitch") * tg.TASOJA
        for taso_, neuvo in ((2, "SHOOT THE BUTTON ABOVE"), (3, "HIT THE BUTTON WITH A SUPER"), (4, "HIT THE BUTTON WITH A SUPER")):
            with self.subTest(taso_):
                peli = self.saavu(ensimmainen + taso_ - 1)
                peli.aja(200)                                   # sitä ennen lukee, mille tasolle tultiin
                self.assertEqual(tgapu.palaute(peli), neuvo)
                peli.paina("select", jalkeen=10)
                peli.aja(14, "oikea")
                peli.aja(8)
                peli.aja(10, "ylos")
                peli.aja(4, "ylos", "x")
                peli.aja(170)
                self.assertEqual((peli.lue("GG_Kiinni"), tgapu.palaute(peli)), (0, ""))

    def test_reunalta_voi_pudota_kun_laava_ei_nay_ylhaalta(self):
        for taso_, ylhaalla in ((4, 91), (5, 331)):
            with self.subTest(taso_):
                huone = tg.TEKNIIKAT.index("yksiseina") * tg.TASOJA + taso_ - 1
                peli = tgapu.harjoitus(huone)
                paluureitti.maaliovelle(peli, huone)
                for nimi, arvo in (("X", 20 * 16 + 14), ("Y", ylhaalla)):
                    peli.kirjoita(f"Samus{nimi}Position", arvo)
                    peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
                energia = peli.lue("Energy")
                peli.aja(20, "vasen")
                peli.aja(400)
                self.assertEqual((peli.lue("SamusYPosition"), peli.lue("Energy")), (alkupaikka(huone)[1], energia))

    def test_kuolema_ja_malli_alkavat_huoneen_alusta(self):
        for syy in ("kuolema", "malli"):
            with self.subTest(syy):
                peli = self.saavu(3)
                if syy == "kuolema":
                    peli.kirjoita("Energy", 0)
                else:
                    peli.kirjoita("TG_MalliPyynto", 1)
                peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 60)
                tgapu.odota_huone(peli)
                self.assertEqual((paikka(peli), peli.lue("TG_Paluulla"), peli.lue("TG_Huone")), (alkupaikka(3), 0, 3))

    def test_paluureitti_on_auki_lahtoviivaan_asti(self):
        """Maaliovesta tultaessa ja alusta alettaessa laatat ovat oikein, ja lähtöviiva palauttaa ne."""
        for huone in range(len(tg.TEKNIIKAT) * tg.TASOJA):
            if huone % tg.TASOJA >= tasoja(huone // tg.TASOJA) - 1:         # viimeisen tason maaliovi vie listaan
                continue
            tiedot = taso(huone)
            if not tiedot.paluut:
                continue
            with self.subTest(tiedot.nimi):
                peli = self.saavu(huone)
                leveys = tiedot.kartta.laattoja[0]

                def laatat():
                    return [tuple(peli.lue(peli.osoite("LevelData") + 2 * (y * leveys + x + k)) for k in range(len(omat)))
                            for x, y, _, omat in tiedot.paluut]
                self.assertEqual(laatat(), [uudet for *_, uudet, _ in tiedot.paluut])
                x, y = alkupaikka(huone)
                for nimi, arvo in (("X", x), ("Y", y)):
                    peli.kirjoita(f"Samus{nimi}Position", arvo)
                    peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
                peli.kirjoita("TG_EdellinenX", x)
                peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 120, "oikea")
                peli.aja(3)
                self.assertEqual(laatat(), [omat for *_, omat in tiedot.paluut])

    def test_murenevat_lohkot_eivat_palaa_paluureitille(self):
        """Lohkot särkyvät juuri ennen maalia ja palautuisivat vasta sen jälkeen. Reitin pitää silti jäädä auki."""
        for nimi in ("mockball_4", "yksiseina_5"):
            with self.subTest(nimi):
                peli = tgapu.harjoitus(paluureitti.numero(nimi))
                paluut, leveys = taso(peli.lue("TG_Huone")).paluut, taso(peli.lue("TG_Huone")).kartta.laattoja[0]
                peli.kirjoita("TG_MalliPyynto", 1)
                peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 600)
                peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 6000)
                peli.kirjoita("TG_Malli", 0)                    # Samus jää maaliin eikä huone ala alusta
                peli.aja(200)
                for x, y, uudet, _ in paluut:
                    self.assertEqual(tuple(peli.lue(peli.osoite("LevelData") + 2 * (y * leveys + x + k)) for k in range(len(uudet))),
                                     uudet, (x, y))

    def test_paluureitin_laatalla_ei_saa_olla_muuta(self):
        """Paluureitti poistaa laattojensa muut PLM:t, joten este tai portti samassa kohdassa katoaisi."""
        with tempfile.TemporaryDirectory() as kansio:
            kartat = Path(kansio) / "tg"
            shutil.copytree(tg.KARTAT, kartat)
            polku = kartat / "mockball_4.txt"
            teksti = polku.read_text(encoding="utf-8")
            for sarake, kielletty in ((45, False), (46, True), (53, True), (54, False)):
                polku.write_text(teksti.replace("\n[kartta]", f"plm TG_PLM_Este {sarake} 11 0\n\n[kartta]", 1), encoding="utf-8")
                with self.subTest(sarake):
                    if kielletty:
                        self.assertRaisesRegex(tg.Karttavirhe, "paluureitin laatalla", tg.Taso, polku)
                    else:
                        tg.Taso(polku)

    def test_este_ei_saa_olla_oven_luukun_paalla(self):
        with tempfile.TemporaryDirectory() as kansio:
            kartat = Path(kansio) / "tg"
            shutil.copytree(tg.KARTAT, kartat)
            polku = kartat / "charge_5.txt"
            polku.write_text(polku.read_text(encoding="utf-8").replace("TG_PLM_Este 13 4", "TG_PLM_Este 14 4"), encoding="utf-8")
            self.assertRaisesRegex(tg.Karttavirhe, "este on oven luukun päällä", tg.Taso, polku)

    def test_maalin_on_oltava_oven_edessa(self):
        with tempfile.TemporaryDirectory() as kansio:
            kartat = Path(kansio) / "tg"
            shutil.copytree(tg.KARTAT, kartat)
            polku = kartat / "charge_3.txt"
            polku.write_text(polku.read_text(encoding="utf-8").replace("maali 13 8", "maali 14 8"), encoding="utf-8")
            self.assertRaisesRegex(tg.Karttavirhe, "maali on vasta oven luukun kohdalla", tg.Taso, polku)


class ValmisVauhti(unittest.TestCase):
    """Vauhtia tai latausta ei voi hakea ennen lähtöviivaa eikä viedä ovesta seuraavaan huoneeseen."""

    def lataa(self, peli):
        peli.kirjoita("SpecialSamusPaletteType", 1)
        peli.kirjoita("SpecialPaletteTimer", 180)

    def tila(self, peli):
        return peli.lue("SpecialSamusPaletteType"), peli.lue("SpecialPaletteTimer"), peli.lue("SamusBoostTimer") >> 8

    def test_lahtoviiva_poistaa_latauksen(self):
        for tekniikka in ("shinespark", "shortcharge"):
            for taso in range(1, tg.TASOJA):
                with self.subTest((tekniikka, taso + 1)):
                    peli = tgapu.harjoitus(tg.TEKNIIKAT.index(tekniikka) * tg.TASOJA + taso)
                    self.lataa(peli)
                    peli.aja(2)
                    self.assertEqual(peli.lue("SpecialSamusPaletteType"), 1)
                    peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 120, "oikea")
                    self.assertEqual(self.tila(peli), (0, 0, 0))
                    self.assertEqual((peli.lue("TG_EiEnnatysta"), peli.lue("TG_Putki")), (0, 0))

    def test_ovi_poistaa_latauksen(self):
        peli = tgapu.harjoitus(tg.TEKNIIKAT.index("shinespark") * tg.TASOJA + 1)
        self.lataa(peli)
        peli.aja(2)
        tgapu.vaihda_huone(peli, tg.TEKNIIKAT.index("shinespark") * tg.TASOJA + 2)
        self.assertEqual(self.tila(peli), (0, 0, 0))


class Kavely(unittest.TestCase):
    """Maaliovelta pääsee alkuun kävellen ja hyppien, ilman osumaa ja ilman tekniikoita. Reitit etsii testit/paluureitti.py."""

    def kavele(self, tekniikka):
        reitit = json.loads(paluureitti.REITIT.read_text(encoding="utf-8"))
        if not tasoja(tekniikka):
            self.skipTest("huoneita ei vielä ole")
        peli = tgapu.lista()
        tgapu.huoneeseen(peli, tekniikka * tg.TASOJA)
        for huone in range(tekniikka * tg.TASOJA, tekniikka * tg.TASOJA + tasoja(tekniikka)):
            if suljettu(huone):
                continue
            nimi = f"{tg.TEKNIIKAT[tekniikka]}_{huone % tg.TASOJA + 1}"
            with self.subTest(nimi):
                paluureitti.maaliovelle(peli, huone)
                if ovipaikka(huone)[1] != alkupaikka(huone)[1]:
                    self.assertEqual(peli.lue("TG_OhjeNakyy"), 2)       # ohje peittäisi Samuksen
                for liike in reitit[nimi].split():
                    self.assertTrue(paluureitti.liiku(peli, liike), (liike, paikka(peli)))
                self.assertTrue(paluureitti.Matka(peli, nimi).perilla(), paikka(peli))
                if not peli.lue("TG_Kesken"):                   # muuten reitti ylitti jo lähtöviivan
                    peli.aja_kunnes(lambda: peli.lue("TG_OhjeNakyy") == 1, 240, "vasen")


class SarkyneetLohkot(unittest.TestCase):
    def test_vauhtilohkot_palaavat_vasta_lahtoviivalla(self):
        """Itsestään palautuva lohko jätti Samuksen sisäänsä, jos juoksu loppui sen kohdalla."""
        for taso_ in range(2, 6):
            with self.subTest(taso_):
                huone = tg.TEKNIIKAT.index("shortcharge") * tg.TASOJA + taso_ - 1
                tiedot = taso(huone)
                peli = tgapu.harjoitus(huone)
                leveys = tiedot.kartta.laattoja[0]
                x, y, _, omat = tiedot.paluut[0]
                self.assertEqual({arvo >> 12 for arvo in omat}, {0xB})
                paikat = [peli.osoite("LevelData") + 2 * ((y + r) * leveys + x + s) for r in range(4) for s in range(2)]
                lohkot = [peli.lue(p) for p in paikat]
                peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 120, "oikea")
                peli.aja(5)
                self.assertEqual([peli.lue(p) for p in paikat], lohkot)
                lattia = (y + 4) * 16 - tg.LATTIASTA          # täydessä vauhdissa lohkojen eteen
                for nimi, arvo in (("XPosition", x * 16 - 60), ("YPosition", lattia)):
                    peli.kirjoita(f"Samus{nimi}", arvo)
                    peli.kirjoita(f"SamusPrevious{nimi}", arvo)
                for _ in range(60):
                    peli.kirjoita("SamusRunningMomentumFlag", 1)
                    peli.kirjoita("SamusBoostTimer", 0x0401)
                    peli.aja(1, "oikea", "b")
                    if peli.lue("SamusXPosition") > x * 16 + 8:
                        break
                self.assertGreater(peli.lue("SamusXPosition"), x * 16 + 8)
                peli.aja(600)
                self.assertNotEqual([peli.lue(p) for p in paikat], lohkot)
                paikalla = peli.lue("SamusXPosition")
                peli.aja(20, "vasen")
                self.assertLess(peli.lue("SamusXPosition"), paikalla - 10, "Samus on jumissa")
                peli.kirjoita("SamusXPosition", tiedot.alku[0] * 16 + 8)
                peli.kirjoita("SamusYPosition", tiedot.alku[1] * 16 - tg.LATTIASTA)
                peli.aja(3)
                kierros = peli.lue("TG_PaluuKierros")
                peli.aja_kunnes(lambda: peli.lue("TG_PaluuKierros") != kierros, 120, "oikea")
                peli.aja(5)
                self.assertEqual([peli.lue(p) for p in paikat], lohkot)


for _k, _nimi in enumerate(tg.TEKNIIKAT):
    if _nimi not in tg.LOPUT:                           # lopputason maaliovelle ei tulla takaisin
        setattr(Kavely, f"test_{_nimi}", lambda self, k=_k: self.kavele(k))


if __name__ == "__main__":
    unittest.main()
