"""Jokaisen huoneen mallisuoritus pääsee maaliin (vapaalla tasolla onnistuu ainakin kerran). Testit syntyvät huonetiedostoista."""
import unittest

import tgapu
import tg


class Mallit(unittest.TestCase):
    def tarkista(self, huone, taso):
        peli = tgapu.harjoitus(huone)
        maalissa, aika, putki = tgapu.aja_malli(peli)
        haamu = tgapu.nauhoitettu_haamu(peli)
        tiedot = tg.Taso(tg.KARTAT / f"{tg.TEKNIIKAT[huone // tg.TASOJA]}_{taso}.txt")
        if tiedot.maali is None and taso == 1:
            self.assertGreater(putki, 0)
            lopussa = peli.lue("TG_Putki")
            peli.aja(60)                    # nauhan jälkeen napit irtoavat: malli ei saa näyttää epäonnistuneelta
            self.assertEqual((peli.lue("TG_Malli"), peli.lue("TG_Putki")), (3, lopussa))
        else:
            self.assertEqual(maalissa, 1, peli.tilanne())   # 1 = ei uusi ennätys
        self.assertEqual(peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA), bytes(10 * tg.PAIKKOJA))
        if tiedot.pomo is None and not any(v[0] == "Zebetite" for v in tiedot.viholliset):
            self.assertEqual(haamu, tg.lue_haamu(tg.HAAMUT / f"{tiedot.nimi}.txt"),
                             "malli tai huone on muuttunut: aja testit/haamutekija.py")
        tgapu.odota_huone(peli)
        peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 0, 600)     # huone alkaa alusta pelaajalle
        tgapu.odota_huone(peli)
        self.assertEqual(peli.lue("TG_Huone"), huone)
        nimi = f"{tg.TEKNIIKAT[huone // tg.TASOJA]}_{taso}"
        self.assertLess(abs(peli.lue("SamusXPosition") - 16 * tg.Taso(tg.KARTAT / f"{nimi}.txt").alku[0] - 8), 32)


def _lisaa():
    for k, nimi in enumerate(tg.TEKNIIKAT):
        for taso in range(1, tg.TASOJA + 1):
            if (tg.KARTAT / f"{nimi}_{taso}.txt").exists():
                huone = k * tg.TASOJA + taso - 1
                setattr(Mallit, f"test_{nimi}_{taso}", lambda self, h=huone, t=taso: self.tarkista(h, t))


_lisaa()


# Ruutuja huoneen alusta taukoon. Kraid quick kill 5 epäonnistui odotuksilla 0, 176 ja 290, kun satunnaislukua ei lukittu.
ODOTUKSET = (0, 23, 61, 100, 137, 176, 233, 290)
HARVAT = ODOTUKSET[::7]
ARPA = "RandomNumberSeed"


def tauolta(peli, huone, odotus):
    """Malli käyntiin kuten pelaaja: tauko ja X."""
    tgapu.huoneeseen(peli, huone)
    if odotus:
        peli.aja(odotus)
    peli.aja_pelitilaan(0xF, hakkaa=("start",))
    peli.aja(40)
    peli.paina("x")
    peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 900)


class Satunnaisuus(unittest.TestCase):
    """Nauha on sokea, joten pomon ja vihollisten on liikuttava aina samoin. Huoneet, joissa niitä on, testataan eri aluilla."""

    def tarkista(self, nimi, odotukset):
        tekniikka, taso = nimi.rsplit("_", 1)
        for odotus in odotukset:
            with self.subTest(odotus=odotus):
                peli = tgapu.lista()
                tauolta(peli, tg.TEKNIIKAT.index(tekniikka) * tg.TASOJA + int(taso) - 1, odotus)
                tulos = [0, 0]

                def loppui():
                    tulos[:] = max(tulos[0], peli.lue("TG_Maalissa")), max(tulos[1], peli.lue("TG_Putki"))
                    return peli.lue("TG_Malli") != 2
                peli.aja_kunnes(loppui, 6000)
                self.assertTrue(tulos[taso == "1"], peli.tilanne())     # vapaalla tasolla ei ole maalia

    def test_vain_malli_lukitsee_satunnaisluvun(self):
        mallissa, jalkeen = [], []
        for odotus in ODOTUKSET[1:3]:
            peli = tgapu.lista()
            tauolta(peli, tg.TEKNIIKAT.index("murderbeam") * tg.TASOJA + 3, odotus)
            peli.aja_kunnes(lambda: peli.lue("TG_MalliViive") == 0, 100)
            mallissa.append(peli.lue(ARPA))
            peli.paina("a")                                             # pelaaja lopettaa mallin
            tgapu.odota_huone(peli)
            self.assertEqual((peli.lue("TG_Malli"), peli.lue("TG_MalliArpa")), (0, 0))
            jalkeen.append(peli.lue(ARPA))
        self.assertEqual(*mallissa)
        self.assertNotEqual(*jalkeen)


def _lisaa_satunnaiset():
    for polku in sorted(tg.KARTAT.glob("[a-z]*.txt")):
        tiedot = tg.Taso(polku)
        if not (tiedot.pomo or tiedot.viholliset) or not (tg.MALLIT / polku.name).exists():
            continue
        kaikki = ODOTUKSET if polku.stem in ("murderbeam_4", "kraidquick_5") else HARVAT
        for k in range(0, len(kaikki), 2):
            setattr(Satunnaisuus, f"test_{polku.stem}_{k // 2 + 1}",
                    lambda self, n=polku.stem, o=kaikki[k:k + 2]: self.tarkista(n, o))


_lisaa_satunnaiset()
