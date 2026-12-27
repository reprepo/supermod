"""Lopputasot: lukitus listalla, kello osasta toiseen ja kuoleman yli, ja ennätys koko tason ajasta."""
import unittest

import tgapu
import tg
from test_tg_ovet import alkupaikka, ovesta, ovipaikka, paikka

LOPPU = "loppuball"
K = tg.TEKNIIKAT.index(LOPPU)
OSA1 = K * tg.TASOJA
OSIA = sum((tg.KARTAT / f"{LOPPU}_{k}.txt").exists() for k in range(1, tg.TASOJA + 1))
VIKA = OSA1 + OSIA - 1


def ennatys(peli, huone, arvo=None):
    osoite = peli.osoite("TG_Ennatykset") + 2 * huone
    return peli.lue(osoite) if arvo is None else peli.kirjoita(osoite, arvo)


def viivan_yli(peli):
    peli.aja_kunnes(lambda: peli.lue("TG_Kesken"), 200, "oikea")


def maaliin(peli):
    """Siirtää Samuksen maaliin oven eteen."""
    taso = tg.Taso(tg.KARTAT / f"{LOPPU}_{peli.lue('TG_Huone') - OSA1 + 1}.txt")
    x, y = ovipaikka(peli.lue("TG_Huone"))
    peli.kirjoita("SamusXPosition", x - 24)
    peli.kirjoita("SamusYPosition", y)
    for nimi, arvo in (("X", x // 256 * 256), ("Y", max(0, min(y - 128, taso.kartta.korkeus * 256 - 256)))):
        peli.kirjoita(f"Layer1{nimi}Position", arvo)
    peli.aja_kunnes(lambda: peli.lue("TG_Maalissa"), 20)


def kuole(peli):
    peli.kirjoita("Energy", 0)
    peli.aja_kunnes(lambda: peli.lue("TG_Siirto"), 60)
    tgapu.odota_huone(peli)


def rivilla(peli):
    """Listan kohdistin lopputason riville napeilla."""
    sivu = next(k for k, s in enumerate(tg.SIVUT.values()) if LOPPU in s)
    for _ in range(sivu):
        peli.paina("r")
    for _ in range(12):
        if peli.lue("TG_Kohta") == K:
            return
        peli.paina("alas")
    raise AssertionError("lopputason riviä ei löytynyt")


class Lista(unittest.TestCase):
    def yrita(self, peli):
        peli.paina("a")
        peli.aja(120)
        return peli.lue("GameState") != 2

    def test_aukeaa_vasta_kun_kaikki_vaatimukset_tayttyvat(self):
        peli = tgapu.lista()
        ryhmat = tg.vaatimukset(LOPPU, {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")})
        huoneet = tgapu.avaa_loppu(peli, LOPPU, ryhmia=len(ryhmat) - 1)
        rivilla(peli)
        self.assertEqual((peli.lue("TG_LoppuTehty"), peli.lue("TG_LoppuTarve")), (len(ryhmat) - 1, len(ryhmat)))
        self.assertFalse(self.yrita(peli))
        viimeinen = tg.huoneen_numero(ryhmat[-1][0])
        ennatys(peli, viimeinen - 1, 500)                       # taso 3 ei riitä
        self.assertFalse(self.yrita(peli))
        ennatys(peli, tg.huoneen_numero(ryhmat[-1][-1]), 500)   # taso 5 riittää tason 4 sijaan
        self.assertNotIn(tg.huoneen_numero(ryhmat[-1][-1]), huoneet)
        self.assertTrue(self.yrita(peli))
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Huone"), OSA1)

    def test_osia_ei_voi_valita(self):
        peli = tgapu.lista()
        tgapu.avaa_loppu(peli, LOPPU)
        rivilla(peli)
        for suunta in ("oikea", "vasen"):
            peli.paina(suunta)
            self.assertEqual((peli.lue("TG_Kohta"), peli.lue("TG_Taso")), (K, 0))

    def test_vaatimuksissa_ovat_kaikki_sivun_tekniikat(self):
        tasot = {p.stem for p in tg.KARTAT.glob("[a-z]*.txt")}
        ryhmat = tg.vaatimukset("lopputricks", tasot)
        vaikein = max(t for t in tasot if t.startswith("murderbeam_"))      # taso 4, tai vaikein, jos sitä ei ole
        self.assertIn([vaikein], ryhmat)
        self.assertIn(["xrayclimb_4", "xrayclimb_5", "iceclip_1", "iceclip_2"], ryhmat)
        self.assertEqual(tg.vaatimukset(tg.FINAALI, tasot), [[f"{LOPPU}_{OSIA}"]])


class Kello(unittest.TestCase):
    def test_kello_kay_osasta_toiseen_ja_kuoleman_yli(self):
        peli = tgapu.harjoitus(OSA1)
        viivan_yli(peli)
        peli.aja(50)
        maaliin(peli)
        vali = ennatys(peli, OSA1)
        self.assertGreaterEqual(vali, 50)
        self.assertEqual(ovesta(peli, tg.SEURAAVA), OSA1 + 1)
        self.assertEqual(paikka(peli), alkupaikka(OSA1 + 1))
        aika = peli.lue("TG_Aika")
        self.assertGreater(aika, vali, "matka ovelle lasketaan mukaan")
        peli.aja(30)
        self.assertEqual(peli.lue("TG_Aika"), aika + 30, "kello käy jo ennen lähtöviivaa")
        viivan_yli(peli)
        self.assertGreater(peli.lue("TG_Aika"), aika + 30)
        aika = peli.lue("TG_Aika")
        kuole(peli)
        self.assertEqual(peli.lue("TG_Huone"), OSA1 + 1)
        self.assertEqual(paikka(peli), alkupaikka(OSA1 + 1))
        self.assertGreaterEqual(peli.lue("TG_Aika"), aika)
        viivan_yli(peli)
        for _ in range(OSIA - 2):
            maaliin(peli)
            ovesta(peli, tg.SEURAAVA)
            viivan_yli(peli)
        maaliin(peli)
        loppu = peli.lue("TG_Aika")
        self.assertEqual((peli.lue("TG_Maalissa"), ennatys(peli, VIKA)), (2, loppu))
        self.assertGreater(loppu, aika)
        peli.aja(30)
        self.assertEqual(peli.lue("TG_Aika"), loppu, "kello pysähtyy viimeisen osan maaliin")

    def test_kuolema_osassa_1_aloittaa_kellon_alusta(self):
        peli = tgapu.harjoitus(OSA1)
        viivan_yli(peli)
        peli.aja(100)
        kuole(peli)
        self.assertEqual((peli.lue("TG_Huone"), peli.lue("TG_Aika"), peli.lue("TG_LoppuKello")), (OSA1, 0, 0))

    def test_kesken_aloitetusta_ei_saa_ennatysta(self):
        peli = tgapu.harjoitus(VIKA)
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual((peli.lue("TG_Maalissa"), ennatys(peli, VIKA)), (1, 0))

    def test_hidastus_osassa_1_estaa_koko_tason_ennatyksen(self):
        peli = tgapu.harjoitus(OSA1)
        peli.kirjoita("TG_Hidastus", 1)
        viivan_yli(peli)
        peli.kirjoita("TG_Hidastus", 0)
        maaliin(peli)
        ovesta(peli, tg.SEURAAVA)
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual([ennatys(peli, h) for h in (OSA1, OSA1 + 1)], [0, 0])

    def test_malli_kesken_suorituksen_ei_tallenna_eika_lopeta_sita(self):
        peli = tgapu.harjoitus(OSA1)
        viivan_yli(peli)
        maaliin(peli)
        while ovesta(peli, tg.SEURAAVA) != VIKA:
            viivan_yli(peli)
            maaliin(peli)
        ennen = peli.lue("TG_Aika")
        self.assertEqual(tgapu.aja_malli(peli)[0], 1)
        self.assertEqual(ennatys(peli, VIKA), 0)
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 0, 600)
        tgapu.odota_huone(peli)
        self.assertGreater(peli.lue("TG_Aika"), ennen)
        viivan_yli(peli)
        maaliin(peli)
        self.assertEqual((peli.lue("TG_Maalissa"), ennatys(peli, VIKA)), (2, peli.lue("TG_Aika")))


class Varusteet(unittest.TestCase):
    def test_osilla_on_omat_varusteet_ja_ohjeet(self):
        esineet = []
        for osa in (1, 2):
            peli = tgapu.harjoitus(OSA1 + osa - 1)
            esineet.append(peli.lue("EquippedItems"))
        self.assertEqual(esineet, [0x0004, 0x3004])


if __name__ == "__main__":
    unittest.main()
