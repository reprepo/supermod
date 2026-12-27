"""Gravity jump: palkin ikkuna on sama kuin pelin, palautteet, puvun palautuminen, veden väri ja huoneet, joista ei pääse ilman temppua."""
import functools
import importlib.util
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin

GRAVITY = 0x0020
HIMMENNYS = 31                  # Startin jälkeisistä ruuduista 1-30 hyppy ehtii vielä alkaa
# taso: (ikkunan leveys ruutuina, hyppypaikka, suunta, kielekkeen rivi)
TASOT = {2: (28, 280, "oikea", 17), 3: (20, 280, "oikea", 30), 4: (10, 248, "oikea", 25), 5: (7, 248, "oikea", 28)}

_maaritys = importlib.util.spec_from_file_location("malli_gravityjump", Path(__file__).parent / "mallit/gravityjump.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


@functools.cache
def valmiina(taso):
    """Samus seisoo kielekkeen alla puku päällä."""
    n = Nauhoitin(tgapu.lista(), tg.huoneen_numero(f"gravityjump_{taso}"))
    if taso == 5:
        malli.lavalle(n)
    else:
        malli.kohtaan(n, TASOT[taso][1] if taso > 1 else 168)
    return n, n.tallenna()


def paikalla(taso):
    n, tila = valmiina(taso)
    n.lataa(tila)
    return n


def huippu(n, ruutuja=200):
    """Nousu pikseleinä hyppynappi pohjassa."""
    alku = ylin = n.y
    for _ in range(ruutuja):
        n.aja(1, "a")
        ylin = min(ylin, n.y)
    return alku - ylin


def arvo(n):
    a = n.lue("TG_PalkkiArvo")
    return a - 0x10000 * (a > 0x7FFF)


class Ajoitus(unittest.TestCase):
    def paasee(self, n, suunta, jalat):
        """Ohjaa kielekkeen päälle eri korkeuksilta: matalimmasta riittävästä noususta pääsee vain, jos ohjaa ajoissa."""
        nousu = n.tallenna()
        for vara in (-8, 0, 16, 32, 64):
            n.lataa(nousu)
            try:
                n.kunnes(lambda: n.y + 21 < jalat + vara, "a", enintaan=200)
                n.kunnes(lambda: malli.maassa(n), suunta, "a", enintaan=200)
            except TimeoutError:
                continue
            if n.y + 21 <= jalat:
                return True
        return False

    def kokeile(self, taso):
        """Ikkunan reunoilla: palkin tulos ja pääsy kielekkeelle ovat samat."""
        leveys, _, suunta, rivi = TASOT[taso]
        for viive in sorted({1, HIMMENNYS - leveys - 1, HIMMENNYS - leveys, HIMMENNYS - leveys + 1, HIMMENNYS - 1} - {0, -1}):
            with self.subTest(taso=taso, viive=viive):
                n = paikalla(taso)
                malli.painovoima(n, viive)
                n.aja(2, "a")
                ikkunassa = viive >= HIMMENNYS - leveys
                self.assertEqual((n.lue("TG_PalkkiTulos"), arvo(n)), (int(ikkunassa), viive - HIMMENNYS + leveys))
                self.assertEqual(n.lue("TG_PalkkiLeveys"), leveys)
                paasi = self.paasee(n, suunta, rivi * 16)
                self.assertEqual(paasi, ikkunassa)

    def test_taso_2(self):
        self.kokeile(2)

    def test_taso_3(self):
        self.kokeile(3)

    def test_taso_4(self):
        self.kokeile(4)

    def test_taso_5(self):
        self.kokeile(5)

    def test_hyppy_tauon_jalkeen_on_myohassa(self):
        for odotus in (0, 5):
            with self.subTest(odotus=odotus):
                n = paikalla(2)
                n.aja(1, "start")
                n.kunnes(lambda: malli.tila(n) == 0xF, enintaan=60)
                malli.pois_puku(n)
                n.kunnes(lambda: malli.tila(n) == 0x12, enintaan=60)
                n.aja(1 + odotus)
                n.aja(2, "a")
                self.assertEqual(n.lue("TG_PalkkiTulos"), 2)
                self.assertGreaterEqual(arvo(n), TASOT[2][0])
                self.assertLess(huippu(n), 60)


class Palautteet(unittest.TestCase):
    def test_puku_jai_paalle(self):
        n = paikalla(1)
        malli.tauolle(n, 25)
        n.aja(8)
        n.kunnes(lambda: malli.tila(n) != 0xF, "start", enintaan=40)
        n.kunnes(lambda: malli.tila(n) == 0x12, "a", enintaan=60)
        n.aja(2, "a")
        self.assertEqual((tgapu.palaute(n.peli), n.lue("TG_Putki")), ("TAKE THE GRAVITY SUIT OFF", 0))

    def test_hyppy_paastettiin_irti(self):
        n = paikalla(1)
        malli.tauolle(n, 25)
        malli.pois_puku(n)
        n.kunnes(lambda: malli.tila(n) == 0x12, enintaan=60)
        n.aja(2)
        self.assertEqual((tgapu.palaute(n.peli), n.lue("TG_Putki")), ("HOLD JUMP AS IT RETURNS", 0))
        self.assertLess(huippu(n), 30)

    def test_tavallinen_tauko_ei_nollaa_putkea(self):
        n = paikalla(1)
        n.peli.kirjoita("TG_Putki", 3)
        n.aja(1, "start")
        n.kunnes(lambda: malli.tila(n) == 0xF, enintaan=60)
        n.aja(8)
        n.kunnes(lambda: malli.tila(n) != 0xF, "start", enintaan=40)
        n.kunnes(lambda: malli.tila(n) == 8, enintaan=60)
        n.aja(60)
        self.assertEqual((n.lue("TG_Putki"), n.lue("TG_PalkkiAika")), (3, 0))


class Puku(unittest.TestCase):
    def test_puku_palaa_vasta_maassa(self):
        n = paikalla(1)
        malli.painovoima(n, 25)
        n.aja(20, "a")
        self.assertEqual((n.lue("EquippedItems"), n.lue("CollectedItems")), (0, GRAVITY))
        n.aja(5)
        n.kunnes(lambda: malli.maassa(n), enintaan=400)
        n.aja(3)
        self.assertEqual(n.lue("EquippedItems"), GRAVITY)
        self.assertEqual(n.lue("TG_OmatVarusteet"), 0)          # tauolla riisuminen ei ole omien varusteiden käyttöä

    def test_lahtoviivan_ylitys_lennossa_ei_palauta_pukua(self):
        n = Nauhoitin(tgapu.lista(), tg.huoneen_numero("gravityjump_1"))
        n.kunnes(lambda: n.x >= 62, "oikea")
        n.aja(12)
        malli.painovoima(n, 25)
        n.kunnes(lambda: n.lue("TG_Kesken"), "oikea", "a", enintaan=90)
        n.aja(2, "a")
        self.assertNotEqual(n.lue("SamusYDirection"), 0)
        self.assertEqual(n.lue("EquippedItems"), 0)


class Huoneet(unittest.TestCase):
    def test_tavallinen_hyppy_ei_yla_kielekkeelle(self):
        for taso, (_, _, _, rivi) in TASOT.items():
            for suunta in ((), ("oikea",)):
                with self.subTest(taso=taso, suunta=suunta):
                    n = paikalla(taso)
                    if suunta:                                  # vauhdilla
                        malli.kohtaan(n, n.x - 40)
                        n.aja(14, "oikea", "b")
                    ylin = n.y
                    for _ in range(60):
                        n.aja(1, "a", *suunta)
                        ylin = min(ylin, n.y)
                    self.assertGreater(ylin + 21, (rivi + 1) * 16)

    def kiipea(self, n, suunta, hyppyja):
        """Kiipeää yhtä seinää seinähypyillä ja lähtee viimeisestä juoksuhypyn vauhdilla poispäin. Palauttaa ylimmän kohdan jaloille."""
        pois = "oikea" if suunta == "vasen" else "vasen"
        ylin = n.y

        def aja(ruutuja, *napit):
            nonlocal ylin
            for _ in range(ruutuja):
                n.aja(1, *napit)
                ylin = min(ylin, n.y)
        n.kunnes(lambda: n.x < 48 if suunta == "vasen" else n.x > 464, suunta, enintaan=400)
        aja(2, suunta, "b")
        aja(34, suunta, "b", "a")
        for hyppy in range(hyppyja):
            aja(3, pois, "b")
            aja(2, pois, "b", "a")
            if n.liike != 0x14:
                break
            if hyppy < hyppyja - 1:
                aja(10, pois, "b", "a")
                aja(26, suunta, "b", "a")
        aja(100, pois, "b", "a")
        return ylin + 21

    def test_seinahypyt_eivat_vie_aukosta(self):
        """Tasolla 1 ei ole kattoa, joten siellä samat hypyt nousevat korkeammalle kuin mihin tasoilla 2 ja 3 pitäisi päästä."""
        self.assertLess(self.kiipea(paikalla(1), "vasen", 4), (43 - 13) * 16)
        for taso in (2, 3):
            for suunta in ("vasen", "oikea"):
                for hyppyja in (1, 2, 3, 4):
                    with self.subTest(taso=taso, suunta=suunta, hyppyja=hyppyja):
                        self.assertGreater(self.kiipea(paikalla(taso), suunta, hyppyja), (TASOT[taso][3] + 1) * 16)


class Vesi(unittest.TestCase):
    def test_vari_ulottuu_kuvan_reunasta_reunaan(self):
        """Myös tekstirivien ylä- ja alapuolella ja tauon jälkeen."""
        n = paikalla(1)
        for vaihe in ("alussa", "tauon jälkeen"):
            with self.subTest(vaihe=vaihe):
                if vaihe != "alussa":
                    malli.painovoima(n, 28)
                    n.aja(90, "a")
                kuva = n.peli.kuva()
                rivit = {y for y in range(224) if any(kuva.getpixel((x, y))[2] > kuva.getpixel((x, y))[0] + 40 for x in range(256))}
                self.assertLessEqual(set(range(32, 40)) | set(range(214, 224)), rivit)


if __name__ == "__main__":
    unittest.main()
