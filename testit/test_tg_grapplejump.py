"""Grapple jump: ikkuna on sama kuin pelin, palautteet, pylväs aukeaa vain ketjulla, ja huoneista ei pääse ilman tekniikkaa."""
import functools
import importlib.util
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin

PALKKI = 28                     # palkin suurin leveys
# taso: (hyppyjä, joilla pylväs aukeaa, kielekkeen rivi, tartuntalohkon sarake, kohta, josta Grapple yltää siihen)
TASOT = {2: (1, 30, 16, 202), 3: (3, 31, 16, 202), 4: (4, 32, 16, 202), 5: (5, 36, 12, 138)}

_maaritys = importlib.util.spec_from_file_location("malli_grapplejump", Path(__file__).parent / "mallit/grapplejump.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


def huone(taso):
    return tg.huoneen_numero(f"grapplejump_{taso}")


@functools.cache
def heitetty(taso):
    """Samus on juuri irrotettu heilautuksesta ja nousee."""
    n = Nauhoitin(tgapu.lista(), huone(taso))
    malli.tartu(n, TASOT[taso][3] if taso > 1 else 170)
    malli.irrota(n, 4, *((216, 310) if taso == 4 else ()))
    return n, n.tallenna()


def ilmassa(taso):
    n, tila = heitetty(taso)
    n.lataa(tila)
    return n


def palkki(n):
    arvo = n.lue("TG_PalkkiArvo")
    return n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_PalkkiLeveys")


class Ajoitus(unittest.TestCase):
    def ikkuna(self, taso, hyppyja, enintaan):
        """Painaa hyppyä jokaisella kyykyn ruudulla. Palauttaa pelissä onnistuneet ruudut ja niiden palkit."""
        n = ilmassa(taso)
        for _ in range(hyppyja):
            malli.ilmahyppy(n)
        malli.kyykkyyn(n)
        tila = n.tallenna()
        n.peli.kirjoita("TG_Putki", 5)
        tulokset = []
        for viive in range(enintaan):
            n.lataa(tila)
            n.peli.kirjoita("TG_Putki", 5)
            n.aja(viive)
            n.aja(2, "a")
            tulokset.append((malli.vauhti(n) > 4.5, n.lue("TG_Putki"), palkki(n)))
        return tulokset

    def tarkista(self, tulokset, leveys):
        """leveys = montako ruutua hyppy onnistuu pelissä. Palkin pitää näyttää sama, myös ohi menneestä hypystä."""
        ohi = leveys - min(leveys, PALKKI)                      # palkissa näkyvät leveän ikkunan viimeiset ruudut
        for kohta, (hyppasi, putki, (tulos, arvo, nakyva)) in enumerate(tulokset):
            with self.subTest(kohta=kohta):
                self.assertEqual(hyppasi, kohta < leveys)
                self.assertEqual((putki, tulos), (6, 1) if hyppasi else (0, 2))
                self.assertEqual((arvo, nakyva), (max(0, kohta - ohi), leveys - ohi))

    def test_ikkuna_ilman_hi_jumpia(self):
        self.tarkista(self.ikkuna(4, 1, 40), 27)

    def test_ikkuna_hi_jumpilla(self):
        self.tarkista(self.ikkuna(1, 1, 50), 37)

    def test_hyppy_ennen_kyykkya_on_liian_aikaisin(self):
        n = ilmassa(4)
        malli.ilmahyppy(n)
        n.aja(1, "alas")
        n.aja(1)
        n.kunnes(lambda: n.liike in malli.PALLO, "alas", enintaan=12)
        n.kunnes(lambda: n.liike not in malli.PALLO, "ylos", enintaan=12)
        n.aja(2, "a")
        n.kunnes(lambda: malli.vauhti(n) < 0, enintaan=60)
        n.aja(3)
        tulos, arvo, _ = palkki(n)
        self.assertEqual((tulos, n.lue("TG_Putki")), (0, 0))
        self.assertLess(arvo, 0)


class Palautteet(unittest.TestCase):
    def test_pallona_nousun_loppuun(self):
        n = ilmassa(4)
        malli.ilmahyppy(n)
        n.aja(1, "alas")
        n.aja(1)
        n.kunnes(lambda: n.liike in malli.PALLO, "alas", enintaan=12)
        n.kunnes(lambda: malli.vauhti(n) < 0, enintaan=60)
        n.aja(3)
        self.assertEqual((tgapu.palaute(n.peli), n.lue("TG_Putki")), ("BALL AND BACK FASTER", 0))

    def test_hyppya_ei_painettu(self):
        n = ilmassa(4)
        malli.kyykkyyn(n)
        n.kunnes(lambda: malli.vauhti(n) < 0, enintaan=60)
        n.aja(24)
        self.assertEqual(tgapu.palaute(n.peli), "JUMP BEFORE YOU STOP RISING")

    def test_pelkka_heitto_ei_ole_virhe(self):
        n = ilmassa(1)
        n.peli.kirjoita("TG_Putki", 4)
        n.kunnes(lambda: malli.maassa(n), enintaan=400)
        n.aja(30)
        self.assertEqual((n.lue("TG_Putki"), n.lue("TG_PalkkiAika")), (4, 0))


class Pylvas(unittest.TestCase):
    def test_pylvas_aukeaa_viimeisesta_hypysta(self):
        for taso in (2, 3, 4):
            n = ilmassa(taso)
            for hyppy in range(1, TASOT[taso][0] + 1):
                with self.subTest(taso=taso, hyppy=hyppy):
                    malli.ilmahyppy(n)
                    self.assertEqual(n.lue("TGP_Auki"), int(hyppy == TASOT[taso][0]))

    def test_kahden_noususta_hyppyja_ei_lasketa_yhteen(self):
        n = ilmassa(3)
        for _ in range(2):
            malli.ilmahyppy(n)
        n.kunnes(lambda: malli.maassa(n), enintaan=600)
        n.aja(10)
        malli.tartu(n, 202)
        malli.irrota(n, 4)
        for _ in range(2):
            malli.ilmahyppy(n)
            self.assertEqual(n.lue("TGP_Auki"), 0)
        malli.ilmahyppy(n)
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_uusi_heilautus_aloittaa_ketjun_alusta_paitsi_tasolla_5(self):
        for taso in (3, 5):
            with self.subTest(taso=taso):
                n = Nauhoitin(tgapu.lista(), huone(taso))
                malli.tartu(n, TASOT[taso][3])
                n.peli.kirjoita("GP_Ketju", 2)              # kuin ketjusta olisi tartuttu uudelleen
                malli.heiluta(n, 2)
                self.assertEqual(n.lue("GP_Ketju"), 2 if taso == 5 else 0)

    def test_kiinni_olevan_pylvaan_edessa_kerrotaan_syy(self):
        """Kielekkeelle päässyt ilman hyppyjä ei pääse maaliin."""
        for taso, (_, rivi, _, _) in TASOT.items():
            with self.subTest(taso=taso):
                n = Nauhoitin(tgapu.lista(), huone(taso))
                n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", enintaan=120)
                kartta = (tg.KARTAT / f"grapplejump_{taso}.txt").read_text(encoding="utf-8")
                pylvas = next(int(r.split()[2]) for r in kartta.splitlines() if r.startswith("plm TG_PLM_Este"))
                for nimi, arvo in (("X", pylvas * 16 + 40), ("Y", rivi * 16 - tg.LATTIASTA)):
                    n.peli.kirjoita(f"Samus{nimi}Position", arvo)
                    n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
                n.aja(60)
                self.assertRegex(tgapu.palaute(n.peli), "OPEN|AFTER THE SWING")
                n.aja(40, "vasen", "b")
                n.aja(60, "vasen", "b", "a")
                self.assertFalse(n.maalissa)
                self.assertGreater(n.x, pylvas * 16 + 16)
                n.peli.kirjoita("TGP_Auki", 1)
                n.kunnes(lambda: malli.maassa(n), enintaan=120)
                n.kunnes(lambda: n.maalissa, "vasen", enintaan=120)

    def test_tavallinen_hyppy_ei_ole_grapple_jump(self):
        """Ilman heilautusta pallosta avautuva Samus putoaa."""
        n = Nauhoitin(tgapu.lista(), huone(2))
        malli.kohtaan(n, 120)
        n.aja(3, "a")
        n.aja(1, "alas", "a")
        n.aja(1, "a")
        n.aja(8, "alas", "a")
        n.kunnes(lambda: n.liike not in malli.PALLO, "ylos", "a", enintaan=12)
        n.aja(7)
        n.aja(4, "a")
        self.assertEqual((n.lue("TGP_Auki"), n.lue("TG_Putki"), n.lue("GP_Ketju")), (0, 0, 0))


class Kartat(unittest.TestCase):
    def test_taulukot_vastaavat_karttoja(self):
        peli = tgapu.lista()
        for taso, (tarve, rivi, _, _) in TASOT.items():
            for nimi, arvo in (("GP_Tarve", tarve), ("GP_Lattiat", rivi * 16)):
                osoite = peli.osoite(nimi) + 2 * (taso - 1)
                kohta = (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)
                self.assertEqual(int.from_bytes(peli._rom[kohta:kohta + 2], "little"), arvo, (nimi, taso))

    def test_vaaroja_on_vain_tasoilla_4_ja_5(self):
        for taso in (1, 2, 3):
            kartta = (tg.KARTAT / f"grapplejump_{taso}.txt").read_text(encoding="utf-8").split("[kartta]")[1].split("[tausta]")[0]
            self.assertFalse(set("^v<>~") & set(kartta))


if __name__ == "__main__":
    unittest.main()
