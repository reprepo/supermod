"""Huonepakkaaja ja tekstikartat ilman peliä."""
import random
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "tyokalut"))
import huoneet  # noqa: E402
import rakenna  # noqa: E402
import tg  # noqa: E402
from huoneet_kuva import Laatasto, lue, tiedostokohta  # noqa: E402
from huoneet_pakkaus import pakkaa, pura  # noqa: E402


class Pakkaus(unittest.TestCase):
    def tarkista(self, data):
        pakattu = pakkaa(data)
        purettu, luettu = pura(pakattu)
        self.assertEqual(purettu, bytes(data))
        self.assertEqual(luettu, len(pakattu))
        return pakattu

    def test_jokainen_komento(self):
        sekalaista = bytes(random.Random(1).randrange(256) for _ in range(300))
        self.tarkista(b"")
        self.tarkista(b"\x05")
        self.assertLessEqual(len(self.tarkista(b"\x07" * 1024)), 4)
        self.assertLessEqual(len(self.tarkista(b"\x07" * 1025)), 6)
        self.assertLessEqual(len(self.tarkista(b"\x12\x34" * 300)), 5)
        self.assertLessEqual(len(self.tarkista(bytes(range(200)))), 4)
        self.assertLess(len(self.tarkista(sekalaista * 2)), 320)             # kopio yli 255 tavun takaa
        self.assertLess(len(self.tarkista(sekalaista[:100] * 2)), 120)       # kopio läheltä

    def test_satunnainen_data(self):
        arpa = random.Random(2)
        for _ in range(60):
            kirjaimet = arpa.choice((2, 5, 256))
            self.tarkista(bytes(arpa.randrange(kirjaimet) for _ in range(arpa.randrange(1, 2500))))

    def test_pelin_omat_kentat(self):
        rom = rakenna.ALKUP_ROM.read_bytes()
        rakenna.GENEROITU.mkdir(parents=True, exist_ok=True)
        rakenna.tee_alkuperaiset_nimet()
        symbolit = rakenna.lue_symbolit(rakenna.ALKUP_SYM)
        tilat = sorted({o for n, o in symbolit.items() if n.startswith("RoomState_") and n.endswith("levelData")})[::25]
        self.assertGreater(len(tilat), 5)
        for tila in tilat:
            purettu, luettu = pura(rom, tiedostokohta(lue(rom, tila, 3)))
            self.assertLessEqual(len(self.tarkista(purettu)), luettu)


KAIKKI_KARTAT = [k for kansio in (huoneet.KARTAT, *huoneet.alikansiot(huoneet.KARTAT)) for k in huoneet.kartat(kansio)]

KARTTA = """merkisto _merkit.txt
koko 1 1
laatasto 4
ovi oikea 6 1

[kartta]
{etuala}

[leimaukset]
2 3 pari
5 3 pari h
"""
MERKIT = """[merkit]
. FF
X 121|122 kiintea
/ 1A6hv rinne 12

[leimat]
pari:
/ 10/kiintea
. 11/rinne/05
"""


def koulun_kartat():
    """Training Groundsin huoneet ilman pomohuoneita: niillä on pelin oma laatasto eikä koulun merkkejä tai jadelattiaa."""
    return [k for k in huoneet.kartat(huoneet.KARTAT / "tg") if not any(sanat[0] == "pomo" for _, sanat in k.lisat)]


class Kartat(unittest.TestCase):
    def setUp(self):
        self._kansio = tempfile.TemporaryDirectory()
        self.addCleanup(self._kansio.cleanup)
        self.kansio = Path(self._kansio.name)

    def lue(self, teksti, merkit=MERKIT):
        (self.kansio / "_merkit.txt").write_text(merkit, encoding="utf-8")
        (self.kansio / "koe.txt").write_text(teksti, encoding="utf-8")
        return huoneet.lue_kartta(self.kansio / "koe.txt")

    def kartta(self, rivit=None):
        rivit = rivit or ["X" * 16] * 2 + ["." * 16] * 11 + ["X" * 16] * 3
        return self.lue(KARTTA.format(etuala="\n".join(rivit)), MERKIT.replace("/ 10/", ". 10/"))

    def test_laatat_vuorottelevat_ja_leimat_peilautuvat(self):
        kartta = self.kartta()
        self.assertEqual([s for s, _ in kartta.etuala[0][:4]], [0x8121, 0x8122, 0x8121, 0x8122])
        self.assertEqual(kartta.etuala[3][3], (0x8010, 0))
        self.assertEqual(kartta.etuala[4][3], (0x1011, 0x05))
        self.assertEqual(kartta.etuala[3][5], (0x8410, 0))
        self.assertEqual(kartta.etuala[4][5], (0x1411, 0x45))     # rinteen BTS peilautuu laatan mukana

    def test_ovi(self):
        kartta = self.kartta()
        self.assertEqual([r[15] for r in kartta.etuala[6:10]],
                         [(0x9040, 1), (0x9060, 1), (0x9860, 1), (0x9840, 1)])
        self.assertEqual([r[14] for r in kartta.etuala[6:10]],
                         [(0xC00C, 0x40), (0xD02C, 0xFF), (0xD82C, 0xFE), (0xD80C, 0xFD)])

    def test_data(self):
        kartta = self.kartta()
        data = kartta.data()
        self.assertEqual(len(data), 2 + 256 * 3)
        self.assertEqual(data[:4], b"\x00\x02\x21\x81")

    def test_pohja_ja_oma_merkki_korvaavat(self):
        self.kartta()
        (self.kansio / "toinen.txt").write_text("pohja koe.txt\nlaatasto 5\n[merkit]\nX 130 kiintea\n", encoding="utf-8")
        toinen = huoneet.lue_kartta(self.kansio / "toinen.txt")
        self.assertEqual((toinen.laatasto, toinen.etuala[0][0][0]), (5, 0x8130))

    def test_virheista_kerrotaan_rivi(self):
        hyva = ["X" * 16] * 2 + ["." * 16] * 11 + ["X" * 16] * 3
        for rivit, viesti in (
            (hyva[:-1], "15 riviä"),
            (hyva[:-1] + ["X" * 15], "15 merkkiä"),
            (hyva[:-1] + ["X" * 15 + "?"], "koe.txt:22: merkkiä '\\?'"),
        ):
            with self.subTest(viesti), self.assertRaisesRegex(huoneet.Karttavirhe, viesti):
                self.kartta(rivit)

    def test_vaarista_arvoista_kerrotaan_rivi(self):
        hyva = KARTTA.format(etuala="\n".join(["X" * 16] * 2 + ["." * 16] * 11 + ["X" * 16] * 3))
        merkit = MERKIT.replace("/ 10/", ". 10/")
        for vanha, uusi, viesti in (
            ("laatasto 4", "laatasto 100", "koe.txt:3: laatastoa 100 ei ole"),      # katkeaisi laatastoksi 0
            ("laatasto 4", "laatasto 1D", "koe.txt:3: laatastoa 1D ei ole"),
            ("koko 1 1", "koko a b", "koe.txt:2: 'a' ei ole kokonaisluku"),
            ("koko 1 1", "koko -1 -1", "koe.txt:2: koon"),
            ("ovi oikea 6 1", "ovi oikea x 1", "koe.txt:4: 'x' ei ole kokonaisluku"),
            ("ovi oikea 6 1", "ovi oikea 6 128", "koe.txt:4: oven numeron"),        # peli lukisi sen ovena 0
            ("ovi oikea 6 1", "ovi oikea 6 -1", "koe.txt:4: oven numeron"),
            ("2 3 pari", "x 3 pari", "'x' ei ole kokonaisluku"),
            ("[kartta]", "[merkit]\n. -5\n[kartta]", "'-5' ei ole heksaluku"),
            ("_merkit.txt", ".", "tiedostoa .* ei ole"),
        ):
            with self.subTest(uusi), self.assertRaisesRegex(huoneet.Karttavirhe, viesti):
                self.lue(hyva.replace(vanha, uusi, 1), merkit)

    def test_tiedoston_nimi_ja_merkisto_tarkistetaan(self):
        for nimi in ("uusi halli", "uusi-halli", "käytävä"):
            with self.subTest(nimi), self.assertRaisesRegex(huoneet.Karttavirhe, "nimessä saa olla"):
                huoneet.lue_kartta(self.kansio / f"{nimi}.txt")
        (self.kansio / "koe.txt").write_bytes("# käytävä".encode("latin-1"))
        with self.assertRaisesRegex(huoneet.Karttavirhe, "UTF-8"):
            huoneet.lue_kartta(self.kansio / "koe.txt")

    def test_kartan_rivi_voi_nayttaa_osiolta(self):
        kartta = self.lue(KARTTA.format(etuala="\n".join(["[" + "." * 14 + "]"] * 16)),
                          MERKIT.replace("/ 10/", ". 10/").replace("[leimat]", "[ 19A kiintea\n] 19Ah kiintea\n[leimat]"))
        self.assertEqual((kartta.etuala[0][0][0], kartta.etuala[0][15][0]), (0x819A, 0x859A))

    def test_omat_varit_ja_laattakopiot(self):
        tyyli = "[paletti]\n5 1 FF0000 0000FF\n[kopiot]\n310 1EF 7 takana\n311 1EF - edessa\n"
        kartta = self.lue(KARTTA.format(etuala="\n".join(["X" * 16] * 16)), MERKIT.replace("/ 10/", ". 10/") + tyyli)
        self.assertEqual(kartta.paletti, {81: 0x001F, 82: 0x7C00})
        self.assertEqual(kartta.kopiot, {0x310: (0x1EF, 0x3C00, 0x1C00), 0x311: (0x1EF, 0x2000, 0x2000)})
        asm = huoneet.tyyli_asm([kartta])
        self.assertIn("Tyyli_merkit_Varit:", asm)
        self.assertIn("dw $00A2,$001F", asm)
        self.assertIn("dw $1880,$0F78,$C3FF,$1C00", asm)
        rom = rakenna.ALKUP_ROM.read_bytes()
        laatasto = Laatasto(rom, 0xA)
        lahde = laatasto.taulu[8 * 0x1EF:8 * 0x1F0]
        laatasto.muuta(kartta.paletti, kartta.kopiot)
        for k in range(1, 8, 2):
            self.assertEqual(laatasto.taulu[8 * 0x310 + k], lahde[k] & 0xC3 | 0x1C)

    def test_vaarasta_tyylista_kerrotaan_rivi(self):
        for rivit, viesti in (
            ("[paletti]\n8 1 FFFFFF", "paletit ovat 0-7"),
            ("[paletti]\n5 15 FFFFFF FFFFFF", "värit 0-15"),
            ("[paletti]\n5 1 FFF", "RRGGBB"),
            ("[kopiot]\n400 1EF 7", "yli 3FF"),
            ("[kopiot]\n310 1EF 7 ylla", "takana"),
        ):
            with self.subTest(rivit), self.assertRaisesRegex(huoneet.Karttavirhe, viesti):
                self.lue(KARTTA.format(etuala="\n".join(["X" * 16] * 16)), MERKIT.replace("/ 10/", ". 10/") + rivit + "\n")

    def test_repon_kartat_kaantyvat(self):
        nimet = [k.nimi for k in huoneet.kartat(huoneet.KARTAT)]
        self.assertEqual(nimet, ["aloitus", "tulos", *(f"vali_{n}" for n in range(1, 10)), "varjo"])

    def test_tasojen_paalla_mahtuu_seisomaan(self):
        """Kahden laatan korkuiseen koloon mahtuu vain kyykyssä, eikä Samus pääse sieltä kävellen pois.

        Vinon bomb jumpin tunnelit ovat matalia tarkoituksella: niissä ollaan pallona, eikä raon yli voi hypätä.
        Mid-air morphin rakojen suut ovat matalia, jotta niihin pääsee vain pallona. Sama rako on BALL-sivun lopputasossa.
        Ceiling clipin tasolla 3 tasanteelta rullataan pallona matalaan rakoon X-Ray-nousua varten.
        Välihuoneissa 1 ja 5 on myös pommihyppytunneli, ja huoneessa 2 luolan kallion koristeet ovat pelaajan ulottumattomissa."""
        for kartta in KAIKKI_KARTAT:
            if kartta.nimi.startswith(("vinobomb_", "midairmorph_", "loppuball_", "ceilingclip_3", "vali_1", "vali_2", "vali_5")):
                continue
            leveys, korkeus = kartta.laattoja
            ilmaa = [[s >> 12 == huoneet.TYYPIT["ilma"] for s, _ in rivi] for rivi in kartta.etuala]
            kolot = [(x, y) for x in range(leveys) for y in range(2, korkeus - 1)
                     if [ilmaa[y + dy][x] for dy in (-2, -1, 0, 1)] == [False, True, True, False]]
            self.assertEqual(kolot, [], kartta.nimi)

    def test_tasomerkkien_takana_ei_ole_taustaa(self):
        """Merkin kulmat ovat läpinäkyviä, joten taustan pylväs näkyisi niistä."""
        for kartta in koulun_kartat():
            merkit = [(x, y) for y, rivi in enumerate(kartta.etuala) for x, (laatta, _) in enumerate(rivi)
                      if laatta & 0x3FF in (0x1AF, 0x315)]
            self.assertTrue(merkit, kartta.nimi)
            for x, y in merkit:
                self.assertEqual(kartta.tausta[y][x][0] & 0x3FF, 0x80, (kartta.nimi, x, y))

    def test_tasomerkit_ovat_vasemmassa_seinassa_ohjeen_vieressa(self):
        """Muualla ne jäisivät ohjeen taakse tai kuvan ulkopuolelle, ja ilmassa ne olisivat näkymätön taso."""
        for kartta in koulun_kartat():
            alku = next(int(sanat[2]) for _, sanat in kartta.lisat if sanat[0] == "alku")
            tekniikka, _, numero = kartta.nimi.rpartition("_")
            taso = tg.TASOJA if tekniikka in tg.JATKOT.values() else int(numero)     # tasot 6-7: kaikki merkit palavat
            merkit = [(x, y, laatta & 0x3FF) for y, rivi in enumerate(kartta.etuala) for x, (laatta, _) in enumerate(rivi)
                      if laatta & 0x3FF in (0x1AF, 0x315)]
            self.assertEqual(merkit, [(0, alku - 9 + i, 0x1AF if i < 5 - taso else 0x315) for i in range(5)], kartta.nimi)

    def test_lahtoviivan_ja_maalin_alla_on_jadelattia(self):
        """Merkit L ja l. Hyppyseinän (V ja W) päällä viiva voi olla vaalealla kivellä."""
        for kartta in koulun_kartat():
            jalat = [(x, y) for y, rivi in enumerate(kartta.tausta) for x, (laatta, _) in enumerate(rivi)
                     if laatta & 0x3FF == 0x312 and kartta.tausta[y + 1][x][0] & 0x3FF != 0x312]
            maali = next((list(map(int, sanat[1:])) for _, sanat in kartta.lisat if sanat[0] == "maali"), None)
            if maali and kartta.nimi != "xrayclimb_2":      # sen maali on seinän sisällä
                reuna = maali[2] if maali[0] < 8 else maali[0]      # kello pysähtyy tässä: maali on oven vieressä
                self.assertIn(reuna, [x for x, _ in jalat], kartta.nimi)
            self.assertTrue(jalat, kartta.nimi)
            for x, y in jalat:                      # viivan alin laatta on lattian takana tai heti sen yläpuolella
                lattiat = {kartta.etuala[y + dy][x][0] & 0x3FF for dy in (0, 1)}
                self.assertTrue(lattiat & {0x314, 0x316, 0x330}, (kartta.nimi, x, y))

    def test_tausta_ei_peita_samusta(self):
        """Etummainen (prioriteetti 1) taustalaatta piirtyisi Samuksen päälle. Välihuoneen 1 piilotunneli ja huoneen 5 lasiputki tekevät niin tarkoituksella."""
        sallitut = {"vali_1": {"16A", "16E", "196"}, "vali_5": {f"{x:X}" for x in range(0x32B, 0x33F)}}
        rom = rakenna.ALKUP_ROM.read_bytes()
        for kartta in KAIKKI_KARTAT:
            laatasto = Laatasto(rom, kartta.laatasto)
            laatasto.muuta(kartta.paletti, kartta.kopiot)
            taulu = laatasto.taulu
            etummaiset = {f"{s & 0x3FF:X}" for rivi in kartta.tausta or () for s, _ in rivi
                          if any(taulu[(s & 0x3FF) * 8 + k] & 0x20 for k in (1, 3, 5, 7))}
            self.assertEqual(etummaiset - sallitut.get(kartta.nimi, set()), set(), kartta.nimi)


if __name__ == "__main__":
    unittest.main()
