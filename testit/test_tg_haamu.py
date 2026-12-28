"""Haamu (src/tg/haamu.asm): nauhoitus, toisto, mallien haamut, tallennus ja kytkin."""
import unittest

import tgapu
from ajuri import MUISTI_SRAM
import tg
from test_tg_kraidquick import Pelaaja, malli as kraidquick

KYTKIN = tg.PAIKKOJA + 3                                # TG_Kohta
POIS, PARAS, MALLI = range(3)                           # TG_Haamu
WJ2, WJ3, RIPPER = (tg.huoneen_numero(n) for n in ("walljump_2", "walljump_3", "damageboost_3"))
LOHKO, DATA, LOPPU = 0x1900, 0x1908, 0x1FE0             # tallennusmuistissa
TILAA = LOPPU - DATA
TAHTI = 4


def etumerkki(tavu):
    return tavu - 256 if tavu > 127 else tavu


def pura(haamu):
    """Haamun näytteet: [(x, y, asento), ...], yksi neljää ruutua kohti."""
    x, y, asento, k, vx, vy = int.from_bytes(haamu[:2], "little"), int.from_bytes(haamu[2:4], "little"), haamu[4], 5, 0, 0
    ulos = [(x, y, asento)]
    while haamu[k] != 0xFF:
        merkki, toistoja, uusi = haamu[k], 1, haamu[k] & 0x40
        k += 1
        if merkki < 0x80:
            vx, vy = vx + (merkki >> 3 & 7) - 4, vy + (merkki & 7) - 4
        elif merkki < 0xC0:
            toistoja, uusi = (merkki & 0x3F) + 1, 0
        else:
            vx, vy, uusi = etumerkki(haamu[k]), etumerkki(haamu[k + 1]), merkki & 1
            k += 2
        if uusi:
            asento = haamu[k]
            k += 1
        for _ in range(toistoja):
            x, y = x + vx, y + vy
            ulos.append((x, y, asento))
    return ulos


def lohko(haamut):
    """Tallennuslohko: haamut = [(huone, tavut), ...] vanhimmasta uusimpaan."""
    data = b"".join(h.to_bytes(2, "little") + len(t).to_bytes(2, "little") + t for h, t in haamut)
    summa = len(data) ^ 0x5A17
    for k in range(len(data) - 2, -1, -2):
        summa = (summa << 1 | summa >> 15) & 0xFFFF
        summa ^= int.from_bytes(data[k:k + 2], "little")
    return b"GH" + b"\1\0" + summa.to_bytes(2, "little") + len(data).to_bytes(2, "little") + data


def haamut(peli):
    """Tallennetut haamut. Tarkistaa samalla lohkon muodon."""
    sram = peli.sram()
    kaytossa = int.from_bytes(sram[LOHKO + 6:LOHKO + 8], "little")
    k, ulos = DATA, []
    while k < DATA + kaytossa:
        huone, pituus = (int.from_bytes(sram[k + s:k + s + 2], "little") for s in (0, 2))
        ulos.append((huone, bytes(sram[k + 4:k + 4 + pituus])))
        k += 4 + pituus
    assert bytes(sram[LOHKO:DATA + kaytossa]) == lohko(ulos), "lohkon tunniste, summa tai pituus on väärin"
    return ulos


def huoneeseen(huone, kytkin=POIS, tallennetut=None):
    peli = tgapu.lista()
    if tallennetut is not None:
        muisti = peli._muistit[MUISTI_SRAM]
        muisti[LOHKO:LOHKO + len(tallennetut)] = tallennetut
        avaa_lista_uudestaan(peli)
    peli.kirjoita("TG_Haamu", kytkin)
    tgapu.huoneeseen(peli, huone)
    return peli


def avaa_lista_uudestaan(peli):
    peli.paina("b")
    peli.aja_kunnes(lambda: peli.lue("GameOptionsMenuIndex") == tgapu.ASETUKSET, 300)
    while peli.lue("MenuOptionIndex") != tgapu.RIVI_TG:
        peli.paina("alas")
    peli.paina("a")
    tgapu.odota_lista(peli)


def tauolla(peli, ruutuja=60):
    """Tauko päälle ja pois. Pois pääsee vain pitämällä Startia pohjassa."""
    peli.aja_pelitilaan(0xF, hakkaa=("start",))
    peli.aja(ruutuja)
    peli.aja(20, "start")
    peli.aja_pelitilaan(8)


def viivalle(peli):
    """Samus ylittää lähtöviivan. Haamun ruutu 0 on se ruutu, jolla kello alkaa."""
    peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")


def maaliin(peli, viive=40):
    """Uusi ennätys: Samus siirretään maaliin, kun viivan ylityksestä on kulunut viive."""
    viivalle(peli)
    peli.aja(viive, "oikea")
    rom = peli._rom[tgapu.rom_kohta(tg.lue_lohkot()["ROM_TG_Tiedot"][0] & 0xFF0000 | peli.lue("TG_HuoneTiedot")) + 12:][:4]
    for nimi, k in (("X", 0), ("Y", 2)):
        peli.kirjoita(f"Samus{nimi}Position", int.from_bytes(rom[k:k + 2], "little") + 8)
    peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 20)
    peli.aja(5)                                         # täyden lohkon siirto ja summa vievät yli yhden ruudun


def mallin_haamu(nimi):
    return tg.lue_haamu(tg.HAAMUT / f"{nimi}.txt")


class Nauhoitus(unittest.TestCase):
    def test_naytteet_ovat_samuksen_paikka_joka_neljannella_ruudulla(self):
        """Pelaajan napit: mallin nauha ohjaimesta."""
        peli = huoneeseen(WJ3)
        paikat, nauha = [], tg.lue_nauha(tg.MALLIT / "walljump_3.txt")
        peli.aja(60)
        for bitit in (b for ruutuja, b in nauha for _ in range(ruutuja)):
            peli.aja(1, *(n for n, b in tg.NAPIT.items() if b & bitit))
            if peli.lue("TG_Kesken"):
                paikat.append((peli.lue("SamusXPosition"), peli.lue("SamusYPosition"), peli.lue("Pose")))
        self.assertGreater(len(paikat), 300)
        haamu = tgapu.nauhoitettu_haamu(peli)
        self.assertEqual(pura(haamu), paikat[::TAHTI][:len(pura(haamu))])
        self.assertEqual(len(pura(haamu)), (peli.lue("Haamu_Ruudut") + TAHTI - 1) // TAHTI)
        self.assertEqual([h for h, _ in haamut(peli)], [WJ3], "maaliin päässyt suoritus on uusi ennätys")
        self.assertEqual(haamut(peli)[0][1][:len(haamu)], haamu)

    def test_puskuri_ja_muuttujat_ovat_vapaata_muistia(self):
        """Suurin huone, tauko ja uusi yritys: peli ei kirjoita puskurin loppuun eikä haamun muuttujien perään."""
        koot = {tg.Taso(p).kartta.leveys * tg.Taso(p).kartta.korkeus: p.stem for p in tg.KARTAT.glob("[a-z]*.txt")}
        for nimi in (koot[max(koot)], "kraidquick_2", "murderbeam_4"):
            with self.subTest(huone=nimi):
                peli = huoneeseen(tg.huoneen_numero(nimi))
                alueet = (0x7F5A00, 0xA00), (0x7FEC90, 0x70)
                for paikka, koko in alueet:
                    peli.kirjoita_tavut(paikka, b"\x5A" * koko)
                peli.aja(60, "oikea")
                tauolla(peli)
                peli.aja(120, "oikea", "a")
                for paikka, koko in alueet:
                    self.assertEqual(peli.lue_tavut(paikka, koko), b"\x5A" * koko)

    def test_liian_pitka_suoritus_jaa_ilman_haamua_ja_vie_vanhan(self):
        peli = huoneeseen(WJ2, tallennetut=lohko([(WJ3, b"\1\2\3\4\5\xff"), (WJ2, b"\1\2\3\4\5\xff")]))
        viivalle(peli)
        peli.kirjoita("Haamu_Koko", TILAA - 4 - 8)
        for _ in range(12):
            peli.aja(6, "oikea")
            peli.aja(6, "vasen")
        self.assertEqual(peli.lue("Haamu_Koko"), 0xFFFF)
        maaliin_kesken(peli)
        self.assertEqual([h for h, _ in haamut(peli)], [WJ3])


def maaliin_kesken(peli):
    ennen = peli.lue("TG_Kesken")
    assert ennen
    maaliin(peli, 0)


class Toisto(unittest.TestCase):
    def seuraa(self, huone, nimi, tapa=lambda peli: None, ruutuja=200):
        """Samus jää viivalle. Haamu on joka neljännellä ruudulla mallin paikassa ja niiden välissä kahden näytteen välissä."""
        peli = huoneeseen(huone, MALLI)
        paikat = pura(mallin_haamu(nimi))
        viivalle(peli)
        nahty = set()
        for _ in range(ruutuja):
            f = peli.lue("Haamu_Ruudut") - 1                    # laskuri kasvaa piirron jälkeen
            self.assertEqual(f, peli.lue("TG_Aika") - 1, "sama tahti kuin kellolla")
            if not peli.lue("Haamu_Kay") or f // TAHTI + 1 >= len(paikat):
                break
            (x0, y0, asento), (x1, y1, _) = paikat[f // TAHTI:f // TAHTI + 2]
            x, y = peli.lue("Varjo_X"), peli.lue("Varjo_Y")
            self.assertEqual((x, y, peli.lue("Varjo_Asento")),
                             (x0 + (x1 - x0) * (f % TAHTI) // TAHTI, y0 + (y1 - y0) * (f % TAHTI) // TAHTI, asento), f)
            nahty.add(f)
            tapa(peli)
            peli.aja(1)
        return peli, nahty

    def test_haamu_kulkee_mallin_reittia_ja_loppuu_sen_loppuun(self):
        peli, nahty = self.seuraa(WJ3, "walljump_3", ruutuja=600)
        self.assertEqual(max(nahty), TAHTI * (len(pura(mallin_haamu("walljump_3"))) - 1) - 1)
        peli.aja(5)
        self.assertEqual((peli.lue("Haamu_Kay"), peli.lue("TG_Kesken")), (0, 1))

    def test_hidastus_ei_siirra_tahtia(self):
        peli = tgapu.lista()
        peli.kirjoita("TG_Hidastus", 1)
        _, nahty = self.seuraa(WJ3, "walljump_3", tapa=lambda peli: peli.kirjoita("TG_Hidastus", 1))
        self.assertGreater(len(nahty), 90)

    def test_tauko_ei_siirra_tahtia(self):
        def tauko(peli):
            if peli.lue("Haamu_Ruudut") == 40:
                tauolla(peli)
        _, nahty = self.seuraa(WJ3, "walljump_3", tapa=tauko)
        self.assertGreater(len(nahty), 100)

    def test_uusi_yritys_aloittaa_haamun_alusta(self):
        peli = huoneeseen(WJ3, MALLI)
        viivalle(peli)
        peli.aja(60, "vasen")
        peli.aja_kunnes(lambda: peli.lue("Haamu_Ruudut") < 5, 200, "oikea")
        self.assertEqual((peli.lue("Haamu_Kay"), peli.lue("Haamu_X")), (1, pura(mallin_haamu("walljump_3"))[0][0]))

    def test_haamu_nakyy_samuksen_takana_omalla_paletillaan(self):
        for huone, paletti, perus in ((WJ3, 1, 0x100), (RIPPER, 2, 0x1C0)):
            with self.subTest(huone=huone):
                peli = huoneeseen(huone, MALLI)
                viivalle(peli)
                peli.aja(20)
                oam = peli.lue_tavut("OAMLow", 0x200)
                spritet = [(oam[k + 2] | (oam[k + 3] & 1) << 8, oam[k + 3] >> 1 & 7) for k in range(0, 0x200, 4) if oam[k + 1] < 0xE0]
                haamu = [k for k, (laatta, p) in enumerate(spritet) if p == paletti and laatta & 0x1E0 == perus]
                samus = [k for k, (laatta, p) in enumerate(spritet) if p == 4 and laatta < 0x20]
                self.assertTrue(haamu and samus)
                self.assertGreater(min(haamu), max(samus))

    def test_haamu_ei_ylikirjoita_vihollisten_laattoja(self):
        """Vihollishuoneessa haamu käyttää VRAM-aluetta $7C00-$7DFF eikä koske vihollisen laattoihin $7000-$71FF."""
        from ajuri import MUISTI_VRAM
        for nimi in ("xplasma_2", "kago_1"):
            with self.subTest(huone=nimi):
                huone = tg.huoneen_numero(nimi)
                p0 = huoneeseen(huone, POIS)
                viivalle(p0)
                p0.aja(30, "oikea")
                v0 = bytes(p0._muistit[MUISTI_VRAM][0xE000:0xE400])
                p1 = huoneeseen(huone, MALLI)
                viivalle(p1)
                p1.aja(30, "oikea")
                v1 = bytes(p1._muistit[MUISTI_VRAM][0xE000:0xE400])
                self.assertEqual(v1, v0)
                self.assertTrue(any(p1._muistit[MUISTI_VRAM][0xF800:0xFC00]))

    def test_ei_haamua_pomohuoneessa_mallissa_eika_kytkimen_ollessa_pois(self):
        for nimi, kytkin in (("kraidquick_2", MALLI), ("walljump_3", POIS), ("walljump_3", PARAS)):
            with self.subTest(huone=nimi, kytkin=kytkin):
                peli = huoneeseen(tg.huoneen_numero(nimi), kytkin)
                viivalle(peli)
                peli.aja(5)
                self.assertEqual(peli.lue("Haamu_Kay"), 0)
        peli.kirjoita("TG_Haamu", MALLI)
        kaynyt = []
        peli.kirjoita("TG_MalliPyynto", 1)
        peli.aja_kunnes(lambda: kaynyt.append(peli.lue("Haamu_Kay") and peli.lue("TG_Malli")) or peli.lue("TG_Malli") == 3, 3000)
        self.assertFalse(any(kaynyt[60:]))

    def test_oma_paras_on_edellinen_ennatys(self):
        peli = huoneeseen(WJ2, PARAS)
        maaliin(peli, 90)
        oma = pura(haamut(peli)[0][1])
        tgapu.vaihda_huone(peli, WJ2)
        viivalle(peli)
        for _ in range(15):
            peli.aja(TAHTI)
            f = peli.lue("Haamu_Ruudut") - 1
            self.assertEqual((peli.lue("Varjo_X"), f % TAHTI), (oma[f // TAHTI][0], 0))


class Tallennus(unittest.TestCase):
    def test_vain_uusi_ennatys_tallentuu_ja_korvaa_oman_vanhansa(self):
        peli = huoneeseen(WJ2)
        maaliin(peli, 60)
        eka = haamut(peli)
        for viive, vaihtuu in ((90, False), (20, True)):
            tgapu.vaihda_huone(peli, WJ2)
            maaliin(peli, viive)
            self.assertEqual(haamut(peli) != eka, vaihtuu)
            self.assertEqual([h for h, _ in haamut(peli)], [WJ2])

    def test_vanhimmat_poistuvat_kun_tila_loppuu(self):
        taytto = [(100 + k, bytes([k]) * 430) for k in range(4)]                 # 4 x 434 tavua, vapaana 16
        peli = huoneeseen(WJ2, tallennetut=lohko(taytto))
        self.assertEqual(peli.lue("Haamu_Ehja"), 1)
        maaliin(peli, 60)
        nyt = haamut(peli)
        self.assertEqual(nyt[:-1], taytto[1:])
        self.assertEqual(nyt[-1][0], WJ2)

    def test_keskimmaisen_korvaaminen_ei_sotke_muita(self):
        muut = [(7, b"\7" * 20), (WJ2, b"\1" * 30), (9, b"\x09" * 40)]
        peli = huoneeseen(WJ2, tallennetut=lohko(muut))
        maaliin(peli, 30)
        self.assertEqual(haamut(peli)[:-1], [muut[0], muut[2]])
        self.assertEqual(haamut(peli)[-1][0], WJ2)

    def test_rikkinainen_lohko_on_tyhja_ja_korjautuu(self):
        ehja = lohko([(WJ2, mallin_haamu("walljump_2") + b"\0" * (len(mallin_haamu("walljump_2")) % 2))])
        rikki = [ehja[:20] + bytes([ehja[20] ^ 1]) + ehja[21:], b"\0" + ehja[1:], ehja[:6] + b"\xff\xff" + ehja[8:],
                 b"\xff" * (LOPPU - LOHKO)]
        for tavut, kay in [(ehja, 1)] + [(r, 0) for r in rikki]:
            with self.subTest(alku=tavut[:12].hex()):
                peli = huoneeseen(WJ2, PARAS, tavut)
                self.assertEqual(peli.sram()[LOHKO:LOHKO + len(tavut)], tavut, "listan avaus ei kirjoita tallennusmuistiin")
                viivalle(peli)
                self.assertEqual(peli.lue("Haamu_Kay"), kay)
                peli.aja(4)
                peli.aja(40, "vasen")
                maaliin(peli, 10)
                self.assertEqual([h for h, _ in haamut(peli)], [WJ2])

    def test_ennatykset_ja_pelin_tallennukset_eivat_muutu(self):
        peli = huoneeseen(WJ2, tallennetut=lohko([(100 + k, bytes([k]) * 430) for k in range(4)]))
        ennen = peli.sram()
        maaliin(peli, 60)
        jalkeen = peli.sram()
        self.assertEqual(jalkeen[:0x1400] + jalkeen[0x1480:LOHKO] + jalkeen[LOPPU:], ennen[:0x1400] + ennen[0x1480:LOHKO] + ennen[LOPPU:])
        self.assertEqual(int.from_bytes(jalkeen[0x1408 + 2 * WJ2:][:2], "little"), peli.lue("TG_Aika"))

    def test_pomohuoneen_ennatys_ei_vie_tilaa_muilta_haamuilta(self):
        """Pomohuoneessa haamua ei voi piirtää, joten sitä ei tallenneta."""
        taytto = [(100 + k, bytes([k]) * 430) for k in range(4)]                 # täynnä: uusi haamu poistaisi vanhimman
        huone = tg.huoneen_numero("kraidquick_2")
        peli = huoneeseen(huone, tallennetut=lohko(taytto))
        kraidquick.nelja_superia(Pelaaja(peli))
        peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 900)
        peli.aja(5)
        self.assertGreater(peli.lue(peli.osoite("TG_Ennatykset") + 2 * huone), 0)
        self.assertEqual(haamut(peli), taytto)

    def test_malli_ei_tallenna_haamua(self):
        peli = huoneeseen(WJ2)
        tgapu.aja_malli(peli)
        self.assertNotEqual(peli.sram()[LOHKO:LOHKO + 2], b"GH")


class Mallit(unittest.TestCase):
    def test_haamu_on_jokaisella_mallilla_paitsi_pomoilla(self):
        """Haamun sisällön vertaa malliin test_tg_mallit."""
        def ei_haamua(polku):
            taso = tg.Taso(tg.KARTAT / polku.name)
            return taso.pomo is not None or any(v[0] == "Zebetite" for v in taso.viholliset)
        self.assertEqual({p.stem for p in tg.HAAMUT.glob("*.txt")},
                         {p.stem for p in tg.MALLIT.glob("*.txt") if not ei_haamua(p)})


class Kytkin(unittest.TestCase):
    def teksti(self, peli, rivi, sarake, pituus):
        kartta = peli.lue_tavut(peli.osoite("GameOptionsMenuTilemap") + 2 * (32 * rivi + sarake), 2 * pituus)
        merkit = peli._rom[tgapu.rom_kohta(peli.osoite("TG_ValikkoMerkit")):][:64]
        return "".join(chr(0x20 + merkit.index(m)) if m in merkit and m != 0x0F else " " for m in kartta[::2]).strip()

    def test_kolme_asentoa_kiertaa_ja_selite_vaihtuu(self):
        peli = tgapu.lista()
        self.assertEqual((self.teksti(peli, 22, 3, 10), self.teksti(peli, 22, 22, 5)), ("GHOST", "OFF"))
        peli.kirjoita("TG_Kohta", KYTKIN - 1)
        peli.paina("alas")
        self.assertEqual(peli.lue("TG_Kohta"), KYTKIN)
        for nappi, tila, arvo, selite in (("a", PARAS, "BEST", "RACE YOUR LATEST RECORDS."), ("oikea", MALLI, "DEMO", "RACE THE DEMO RUN."),
                                          ("a", POIS, "OFF", "YOU RUN ALONE."), ("vasen", MALLI, "DEMO", "RACE THE DEMO RUN.")):
            peli.paina(nappi)
            self.assertEqual((peli.lue("TG_Haamu"), self.teksti(peli, 22, 22, 5), self.teksti(peli, 17, 3, 28)), (tila, arvo, selite))
        self.assertEqual(peli.lue("TG_OmatVarusteet"), 0)
        peli.paina("alas")
        self.assertEqual(peli.lue("TG_Kohta"), tgapu.SEKOITUS)
        peli.paina("ylos")
        self.assertEqual(peli.lue("TG_Kohta"), KYTKIN)

    def test_ohje_kertoo_haamun(self):
        merkit = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        for huone, kytkin, teksti in ((WJ3, MALLI, "GHOST DEMO"), (WJ3, PARAS, "GHOST NONE YET"), (WJ3, POIS, ""),
                                      (WJ3 - 2, PARAS, "NO GHOST IN THIS ROOM"),
                                      (tg.huoneen_numero("kraidquick_2"), MALLI, "NO GHOST IN THIS ROOM")):
            with self.subTest(huone=huone, kytkin=kytkin):
                peli = huoneeseen(huone, kytkin)
                rivi = peli.lue_tavut(peli.osoite("TG_Rivit") + (9 - 5) * 64 + 6, 48)[::2]
                self.assertEqual("".join(merkit[m - 0xE0] if 0xE0 <= m < 0xFA else " " for m in rivi).strip(), teksti)


if __name__ == "__main__":
    unittest.main()
