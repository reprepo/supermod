"""Mid-air morphin tunnistus: palkki näyttää GOOD täsmälleen silloin, kun pallo pääsee rakoon."""
import functools
import re
import unittest
from pathlib import Path

import tgapu                    # lisää tyokalut-kansion polkuun
import huoneet
import tg
from mallitekija import Nauhoitin

ALKU = tg.TEKNIIKAT.index("midairmorph") * tg.TASOJA
ASM = Path(__file__).parents[1] / "src/tg/tekniikat/midairmorph.asm"
SUUT = {1: 12, 2: 11}           # taso (0 = vapaa): ensimmäisen raon suu laattoina


@functools.cache
def raon_alla(taso):
    n = Nauhoitin(tgapu.lista(), ALKU + taso)
    n.kunnes(lambda: n.x >= SUUT[taso] * 16 - 8, "oikea")
    n.aja(20)
    return n, n.tallenna()


class Rako(unittest.TestCase):
    def hyppy(self, taso, painallus, pito=99, eteen=("oikea",), pallo=True):
        """Painallus = hypyn ruutu, jolla alas painetaan toisen kerran.

        Palauttaa (pääsi rakoon, TG_PalkkiTulos, TG_PalkkiArvo, putki, palaute)."""
        n, tila = raon_alla(taso)
        n.lataa(tila)
        for nimi, arvo in (("TG_Putki", 5), ("TG_PalkkiAika", 0), ("TG_PalkkiTulos", 9)):
            n.peli.kirjoita(nimi, arvo)
        paasi, teksti = False, ""
        for ruutu in range(130):
            napit = ["a"] if ruutu < pito else []
            if pallo and ruutu in (painallus - 3, painallus - 2, painallus):
                napit.append("alas")
            elif ruutu > painallus:
                napit += eteen
            n.aja(1, *napit)
            paasi = paasi or n.x >= SUUT[taso] * 16 + 20
            if n.lue("TG_PalkkiAika") and not teksti:
                teksti = tgapu.palaute(n.peli) or "-"
        arvo = n.lue("TG_PalkkiArvo")
        return paasi, n.lue("TG_PalkkiTulos"), arvo - 0x10000 * (arvo > 0x7FFF), n.lue("TG_Putki"), teksti

    def tarkista_ikkuna(self, taso):
        tulokset = {p: self.hyppy(taso, p) for p in range(6, 90, 2)}
        viimeinen = max(p for p, tulos in tulokset.items() if tulos[0])
        self.assertTrue(all(tulokset[p][0] for p in tulokset if p <= viimeinen), "ikkunassa ei ole aukkoja")
        for painallus in range(viimeinen - 3, viimeinen + 5):
            tulokset[painallus] = self.hyppy(taso, painallus)
        for painallus, (paasi, tulos, arvo, putki, _) in tulokset.items():
            with self.subTest(painallus=painallus):
                self.assertEqual((tulos, putki), (1, 6) if paasi else (2, 0))
                self.assertEqual(arvo < 16, paasi)

    def test_helppo_rako(self):
        self.tarkista_ikkuna(1)

    def test_neuvot(self):
        for odotettu, valinnat in (
                ("TWICE", {"pallo": False}),
                ("UNTIL THE TOP", {"painallus": 14, "pito": 12}),
                ("FORWARD", {"eteen": ()})):
            with self.subTest(odotettu):
                paasi, tulos, _, putki, teksti = self.hyppy(1, **{"painallus": 24, **valinnat})
                self.assertEqual((paasi, tulos, putki), (False, 9, 0))    # 9 = ei palkkia, vaan neuvo
                self.assertIn(odotettu, teksti)


class Raot(unittest.TestCase):
    def test_taulukko_on_sama_kuin_kartoissa(self):
        """Raon suu: lattialla kaksi tyhjää laattaa ja niiden vieressä yksi."""
        taulukot = re.findall(r"^  \.t(\d): dw (.*), 0$", ASM.read_text(encoding="utf-8"), re.M)
        self.assertEqual(len(taulukot), 5)
        for taso, rivi in taulukot:
            luvut = [int(osa.removesuffix("*16")) for osa in rivi.split(", ")]
            kartta = next(k for k in huoneet.kartat(huoneet.KARTAT / "tg") if k.nimi == f"midairmorph_{taso}")
            ilmaa = [[s >> 12 == huoneet.TYYPIT["ilma"] for s, _ in laatat] for laatat in kartta.etuala]
            loydot = set()
            for y in range(3, len(ilmaa) - 1):
                for x in range(1, len(ilmaa[0]) - 1):
                    if [ilmaa[y + dy][x] for dy in (-3, -2, -1, 0)] != [False, True, True, False]:
                        continue
                    for suunta, askel in ((0, 1), (1, -1)):
                        if [ilmaa[y + dy][x + askel] for dy in (-2, -1, 0)] == [False, True, False]:
                            loydot.add((x + suunta, y, suunta))
            self.assertEqual({tuple(luvut[i:i + 3]) for i in range(0, len(luvut), 3)}, loydot, kartta.nimi)


if __name__ == "__main__":
    unittest.main()
