"""Jokaisen huoneen mallisuoritus pääsee maaliin (vapaalla tasolla onnistuu ainakin kerran). Testit syntyvät huonetiedostoista."""
import unittest

import tgapu
import tg


class Mallit(unittest.TestCase):
    def tarkista(self, huone, taso):
        peli = tgapu.harjoitus(huone)
        maalissa, aika, putki = tgapu.aja_malli(peli)
        tiedot = tg.Taso(tg.KARTAT / f"{tg.TEKNIIKAT[huone // tg.TASOJA]}_{taso}.txt")
        if tiedot.maali is None and taso == 1:
            self.assertGreater(putki, 0)
        else:
            self.assertEqual(maalissa, 1, peli.tilanne())   # 1 = ei uusi ennätys
        self.assertEqual(peli.lue_tavut("TG_Ennatykset", 10 * tg.PAIKKOJA), bytes(10 * tg.PAIKKOJA))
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
