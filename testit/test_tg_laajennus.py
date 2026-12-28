"""Rungon osat, joita vain uudet tekniikat käyttävät: jatkotasot, vesi, viholliset ja toinen ennätyslohko.

Testi ohittaa kohdan, kunnes jokin huone käyttää sitä."""
import unittest

import tgapu
import tg
from ajuri import MUISTI_SRAM
from test_tg_ovet import alkupaikka, ovesta, ovipaikka, paikka

TASOT = {p.stem: tg.Taso(p) for p in sorted(tg.KARTAT.glob("[a-z]*.txt"))}


def huoneet_joissa(ehto):
    loytyi = [tg.huoneen_numero(nimi) for nimi, taso in TASOT.items() if ehto(taso)]
    if not loytyi:
        raise unittest.SkipTest("yksikään huone ei käytä tätä vielä")
    return loytyi


class Jatko(unittest.TestCase):
    def setUp(self):
        self.alku, self.jatko = next(iter(tg.JATKOT.items()))
        self.maara = sum(f"{self.jatko}_{k}" in TASOT for k in range(1, tg.TASOJA + 1))
        if not self.maara:
            self.skipTest("jatkolla ei ole vielä huoneita")
        self.viides, self.kuudes = tg.huoneen_numero(f"{self.alku}_{tg.TASOJA}"), tg.huoneen_numero(f"{self.jatko}_1")

    def test_ovet_viidennen_ja_kuudennen_tason_valilla(self):
        peli = tgapu.harjoitus(self.kuudes)
        self.assertEqual(ovesta(peli, tg.EDELLINEN), self.viides)
        self.assertEqual(paikka(peli), ovipaikka(self.viides))
        self.assertEqual(ovesta(peli, tg.SEURAAVA), self.kuudes)
        self.assertEqual(paikka(peli), alkupaikka(self.kuudes))
        self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), divmod(self.kuudes, tg.TASOJA), "listan kohdistin seuraa")

    def test_kuudennella_tasolla_voi_kuolla(self):
        peli = tgapu.harjoitus(self.kuudes)
        peli.kirjoita("Energy", 0)
        peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 60)
        tgapu.odota_huone(peli)
        self.assertEqual(paikka(peli), alkupaikka(self.kuudes))

    def test_listalla_tasot_jatkuvat_samalla_rivilla(self):
        peli = tgapu.lista()
        for nimi, sivu in tg.SIVUT.items():
            if self.alku in sivu:
                break
            peli.paina("r")
        for _ in range(12):
            if peli.lue("TG_Kohta") == self.viides // tg.TASOJA:
                break
            peli.paina("alas")
        tasot = [(self.viides // tg.TASOJA, k) for k in range(tg.TASOJA)] + [(self.kuudes // tg.TASOJA, k) for k in range(self.maara)]
        for suunta, jono in (("oikea", tasot[1:] + tasot[:1]), ("vasen", tasot[::-1])):
            for odotettu in jono:
                peli.paina(suunta)
                self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), odotettu)


class Vesi(unittest.TestCase):
    def test_vedenpinta_on_oikealla_korkeudella(self):
        for huone in huoneet_joissa(lambda t: t.vesi is not None):
            peli = tgapu.harjoitus(huone)
            with self.subTest(huone=huone):
                self.assertEqual(peli.lue("FX_YPosition"), TASOT[f"{tg.TEKNIIKAT[huone // 5]}_{huone % 5 + 1}"].vesi * 16)
                self.assertEqual(peli.lue("FX_Type"), 6)

    def test_laavan_pinta_on_oikealla_korkeudella(self):
        for huone in huoneet_joissa(lambda t: t.laava is not None):
            peli = tgapu.harjoitus(huone)
            with self.subTest(huone=huone):
                self.assertEqual(peli.lue("FX_LavaAcidYPosition"), TASOT[f"{tg.TEKNIIKAT[huone // 5]}_{huone % 5 + 1}"].laava * 16)
                self.assertEqual((peli.lue("FX_Type"), peli.lue("FX_YPosition") >> 15), (2, 1))


class Kuuma(unittest.TestCase):
    def test_samus_hehkuu_ja_savy_peittaa_kuvan(self):
        for huone in huoneet_joissa(lambda t: t.kuuma)[:1]:
            peli = tgapu.harjoitus(huone)
            with self.subTest(huone=huone):
                puvut = set()
                for _ in range(16):
                    peli.aja(8)
                    puvut.add(peli.lue_tavut(peli.osoite("Palettes") + 0x180, 32))
                self.assertGreater(len(puvut), 4)
                self.assertEqual(peli.lue("FX_Type"), 0)
                kuva = peli.kuva()
                self.assertGreater(kuva.getpixel((60, 212))[0], kuva.getpixel((60, 212))[2] + 30)


class Viholliset(unittest.TestCase):
    def test_lahtoviiva_palauttaa_viholliset(self):
        """Myös kuollut ja jäätynyt palaavat, oikean värisinä."""
        for huone in huoneet_joissa(lambda t: t.viholliset):
            with self.subTest(huone=huone):
                maara = len(TASOT[f"{tg.TEKNIIKAT[huone // 5]}_{huone % 5 + 1}"].viholliset)
                peli = tgapu.harjoitus(huone)

                def tila(*nimet):
                    return [tuple(peli.lue(peli.osoite(f"Enemy_{n}") + 64 * k) for n in nimet) for k in range(maara)]
                pysyvat = "ID", "palette", "GFXOffset", "health"
                alussa = tila(*pysyvat)
                self.assertNotIn(0, [t[0] for t in alussa])
                for k in range(maara):
                    peli.kirjoita(peli.osoite("Enemy_freezeTimer") + 64 * k, 300)
                    peli.kirjoita(peli.osoite("Enemy_health") + 64 * k, 1)
                peli.kirjoita("Enemy_ID", 0)
                peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")
                self.assertEqual(tila(*pysyvat), alussa)


class Ennatykset(unittest.TestCase):
    def test_uuden_tekniikan_ennatys_on_omassa_lohkossaan(self):
        """Vanha lohko ei muutu, joten 12 tekniikan version ennätykset säilyvät."""
        huone = min(huoneet_joissa(lambda t: t.maali and tg.huoneen_numero(t.nimi) >= 60))
        peli = tgapu.harjoitus(huone)
        sram = peli.sram()
        vanha = bytes(sram[0x1400:0x1480])
        peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")
        rom = peli._rom[tgapu.rom_kohta(tg.lue_lohkot()["ROM_TG_Tiedot"][0] & 0xFF0000 | peli.lue("TG_HuoneTiedot")) + 12:][:4]
        for nimi, k in (("X", 0), ("Y", 2)):
            peli.kirjoita(f"Samus{nimi}Position", int.from_bytes(rom[k:k + 2], "little") + 8)
        peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 20)
        aika = peli.lue(peli.osoite("TG_Ennatykset") + 2 * huone)
        self.assertGreater(aika, 0)
        sram = peli.sram()
        self.assertEqual(bytes(sram[0x1400:0x1480]), vanha)
        self.assertEqual(bytes(sram[0x1480:0x1482]), b"TG")
        self.assertEqual(int.from_bytes(sram[0x1488 + 2 * (huone - 60):][:2], "little"), aika)

    def test_lohkot_ovat_erilliset_ja_rikkinainen_ei_vie_muita(self):
        """36 paikan versiossa oli lohkot 1 ja 2, ja niiden muoto ei muutu. Uudet paikat ovat lohkossa 3."""
        peli = tgapu.lista()
        muisti = peli._muistit[MUISTI_SRAM]
        alku, lohkot = bytes(muisti), {1: (0x1400, 0, 60), 2: (0x1480, 60, 120), 3: (0x1580, 180, 380)}
        self.assertEqual(sum(n for *_, n in lohkot.values()), tg.PAIKKOJA * tg.TASOJA)
        for nro, (kohta, eka, maara) in lohkot.items():
            arvot = [(7 * k + nro) % 30000 for k in range(maara)]
            muisti[kohta:kohta + 8 + 2 * maara] = lohko(nro, arvot)
        self.assertEqual((alku[:0x1400], alku[0x1880:]), (bytes(muisti[:0x1400]), bytes(muisti[0x1880:])))
        for rikki in (None, 1, 2, 3):
            with self.subTest(rikki=rikki):
                if rikki:
                    muisti[lohkot[rikki][0] + 9] ^= 0x40
                peli.paina("b")
                peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == tgapu.ASETUKSET, 300)
                while peli.lue("MenuOptionIndex") != tgapu.RIVI_TG:
                    peli.paina("alas")
                peli.paina("a")
                tgapu.odota_lista(peli)
                luettu = peli.lue_tavut("TG_Ennatykset", 2 * tg.PAIKKOJA * tg.TASOJA)
                for nro, (kohta, eka, maara) in lohkot.items():
                    oikea = bytes(2 * maara) if nro == rikki else bytes(muisti[kohta + 8:kohta + 8 + 2 * maara])
                    self.assertEqual(luettu[2 * eka:2 * (eka + maara)], oikea, nro)
                if rikki:
                    muisti[lohkot[rikki][0] + 9] ^= 0x40


def lohko(versio, arvot):
    """Ennätyslohko tallennusmuistissa: "TG", versio, summa, 0 ja ennätykset (src/tg/ennatykset.asm)."""
    summa = 0x5A17
    for arvo in reversed(arvot):
        summa = (summa << 1 | summa >> 15) & 0xFFFF ^ arvo
    return b"".join(n.to_bytes(2, "little") for n in (0x4754, versio, summa, 0, *arvot))


if __name__ == "__main__":
    unittest.main()
