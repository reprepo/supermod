"""Damage boost: palkin ikkuna on sama kuin pelin, palautteet, ja kuilujen yli ei pääse juosten hyppäämällä."""
import functools
import importlib.util
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import tg
from mallitekija import Nauhoitin

LEVEYS = 5
LENTO, TONAISY = 0x19, 0x0A
# taso: (paikka, josta juoksu alkaa, lavan oikea reuna, lavan rivi, seuraavan lavan rivi) jokaiselle kuilulle. Lavan vasen reuna tai
# sitä edeltävä askelma: sieltä hypätään lavalle ja jatketaan vauhdilla.
KUILUT = {2: [((18, 16), 21, 19), ((11, 19), 21, 19)], 3: [((18, 28), 21, 31), ((11, 31), 21, 31), ((34, 31), 37, 34)],
          4: [((10, 22), 13, 25), ((2, 27), 13, 25), ((26, 25), 29, 26)], 5: [((10, 38), 13, 41), ((2, 43), 13, 41), ((33, 24), 37, 27)]}

_maaritys = importlib.util.spec_from_file_location("malli_damageboost", Path(__file__).parent / "mallit/damageboost.py")
malli = importlib.util.module_from_spec(_maaritys)
_maaritys.loader.exec_module(malli)


def huone(taso):
    return tg.huoneen_numero(f"damageboost_{taso}")


@functools.cache
def alla():
    """Samus katsoo oikealle ripperin alla. Mukana ruudut hyppynapista osumaan."""
    n = Nauhoitin(tgapu.lista(), huone(1))
    malli.alle(n, 23 * 16 + 4, "oikea")
    tila = n.tallenna()
    return n, tila, n.kunnes(lambda: n.lue("SamusKnockbackTimer"), "a", enintaan=40)


class Ajoitus(unittest.TestCase):
    def yrita(self, ennen, *napit, jalkeen=3, pito=("a",)):
        """Napit painetaan ruudulla osuma + ennen. Palauttaa (lensikö, tulos, arvo, putki, palkin aika)."""
        n, tila, osuma = alla()
        n.lataa(tila)
        n.peli.kirjoita("TG_Putki", 5)
        n.peli.kirjoita("TG_PalkkiAika", 0)
        n.aja(osuma - 1 + ennen, *pito)
        lensi = False
        for _ in range(jalkeen + max(0, -ennen)):
            n.aja(1, *napit)
            lensi |= n.liike == LENTO
        arvo = n.lue("TG_PalkkiArvo")
        return lensi, n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_Putki"), n.lue("TG_PalkkiAika")

    def test_ikkuna_on_sama_kuin_pelissa(self):
        for kohta in range(-8, 16):
            with self.subTest(kohta=kohta):
                lensi, tulos, arvo, putki, aika = self.yrita(kohta, "vasen", "a")
                self.assertEqual(lensi, 0 <= kohta < LEVEYS)
                self.assertEqual(tulos, 1 if lensi else 0 if kohta < 0 else 2)
                self.assertEqual((arvo, putki), (kohta, 6 if lensi else 0))
                self.assertGreater(aika, 0)

    def test_osuma_ilman_yritysta_ei_nollaa_putkea(self):
        self.assertEqual(self.yrita(0, jalkeen=40)[3:], (5, 0))

    def test_puuttuva_nappi_kerrotaan(self):
        for napit, teksti in ((("vasen",), "KEEP HOLDING JUMP TOO"), (("a",), "PRESS AWAY AS IT HITS")):
            with self.subTest(napit):
                self.assertEqual(self.yrita(0, *napit, jalkeen=25)[3], 0)
                self.assertEqual(tgapu.palaute(alla()[0].peli), teksti)

    def test_vihollista_kohti_painava_ei_nouse_maasta(self):
        n = Nauhoitin(tgapu.lista(), huone(1))
        malli.hyppaa(n, "oikea", 33 * 16, 35 * 16 + 8)            # aitauksen reunan yli
        n.kunnes(lambda: n.lue("SamusKnockbackTimer"), "oikea", enintaan=400)
        self.assertGreaterEqual(n.lue("KnockbackDirection"), 4)
        n.aja(3, "vasen", "a")
        self.assertEqual(tgapu.palaute(n.peli), "LET GO OF FORWARD SOONER")


class Huoneet(unittest.TestCase):
    def test_kuilun_yli_ei_paase_juosten(self):
        """Samus juoksee lavan koko matkan ja hyppää eri kohdista. Hän ei saa päästä seuraavan lavan päälle."""
        for taso, kuilut in KUILUT.items():
            n = Nauhoitin(tgapu.lista(), huone(taso))
            for (x, rivi), oikea, toinen in kuilut:
                for nimi, arvo in (("X", x * 16 + 8), ("Y", rivi * 16 - tg.LATTIASTA)):
                    n.peli.kirjoita(f"Samus{nimi}Position", arvo)
                    n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
                n.aja(40)
                alku = n.tallenna()
                for hyppy in range(-4, 24, 2):
                    with self.subTest(taso=taso, alku=x, hyppy=hyppy):
                        n.lataa(alku)
                        n.peli.kirjoita("SamusInvincibilityTimer", 0xFF)
                        if rivi != {2: 16, 3: 28, 4: 22, 5: 38}[taso] and x < oikea - 3:
                            for loikka in (30, 40, 50, 60):
                                n.lataa(alku)
                                n.peli.kirjoita("SamusInvincibilityTimer", 0xFF)
                                if self.lavalle(n, oikea, loikka):
                                    break
                            else:
                                continue
                        self.assertFalse(self.yli(n, oikea * 16 - hyppy, toinen), f"x {n.x}, y {n.y}")

    def lavalle(self, n, oikea, loikka):
        """Juosten askelmalta tai lattialta lavalle vauhti yllä. False, jos hyppy ei osunut lavalle."""
        n.kunnes(lambda: n.x >= (oikea - 3) * 16 - loikka, "oikea", "b")
        n.kunnes(lambda: malli.maassa(n) and n.liike in (0, 1), "oikea", "b", "a")
        return (oikea - 3) * 16 - 8 < n.x < oikea * 16 - 24

    def yli(self, n, x, rivi):
        for _ in range(60):
            if n.x >= x or not malli.maassa(n):
                break
            n.aja(1, "oikea", "b")
        for _ in range(140):
            n.aja(1, "oikea", "b", "a")
            if n.lue("TG_Siirto") or malli.maassa(n):
                break
        return not n.lue("TG_Siirto") and n.y < rivi * 16

    def test_laavakuilun_yli_ei_paase_seinahypylla(self):
        """Juoksuhyppy vastakkaiseen seinään ja siitä seinähyppy takaisin sen päälle."""
        for taso, vasen, oikea, rivi, toinen in ((4, 26, 29, 25, 26), (5, 33, 37, 24, 27)):
            n = Nauhoitin(tgapu.lista(), huone(taso))
            for nimi, arvo in (("X", vasen * 16 + 8), ("Y", rivi * 16 - tg.LATTIASTA)):
                n.peli.kirjoita(f"Samus{nimi}Position", arvo)
                n.peli.kirjoita(f"SamusPrevious{nimi}Position", arvo)
            n.aja(40)
            alku = n.tallenna()
            for hyppy in range(0, 12, 2):
                n.lataa(alku)
                n.kunnes(lambda: n.x >= oikea * 16 - hyppy, "oikea", "b")
                if not self.seinaan(n):
                    continue
                seinalla = n.tallenna()
                for odota in range(0, 8, 2):
                    for viive in (1, 3, 5):
                        with self.subTest(taso=taso, hyppy=hyppy, odota=odota, viive=viive):
                            n.lataa(seinalla)
                            for napit in [("oikea", "a")] * odota + [("vasen",)] * viive + [("vasen", "a")] * 8 + [("oikea", "a")] * 90:
                                n.aja(1, *napit)
                                if malli.maassa(n) or n.lue("TG_Siirto"):
                                    break
                            self.assertFalse(malli.maassa(n) and not n.lue("TG_Siirto") and n.y < toinen * 16, f"x {n.x}, y {n.y}")

    def seinaan(self, n):
        """Juoksuhyppy, kunnes seinä pysäyttää Samuksen. False, jos hän putoaa ensin laavaan."""
        ennen = None
        for ruutu in range(130):
            n.aja(1, "oikea", "b", "a")
            if n.lue("TG_Siirto") or (ruutu > 10 and malli.maassa(n)):
                return False
            if ruutu > 10 and n.x == ennen:
                return True
            ennen = n.x
        return False

    def test_putoaminen_ei_tapa_helpoilla_tasoilla(self):
        for taso in (1, 2, 3):
            kartta = (tg.KARTAT / f"damageboost_{taso}.txt").read_text(encoding="utf-8").split("[kartta]")[1].split("[tausta]")[0]
            self.assertFalse(set("^v<>~") & set(kartta))


if __name__ == "__main__":
    unittest.main()
