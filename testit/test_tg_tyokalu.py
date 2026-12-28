"""Training Groundsin karttatyökalu: tasojen järjestys, jatko, viholliset ja vesi. Ei tarvitse peliä."""
import re
import tempfile
import unittest
from pathlib import Path

import tgapu  # noqa: F401  lisää työkalujen polun
import huoneet
import tg


class Ketjut(unittest.TestCase):
    def test_vanhojen_tekniikoiden_paikat_eivat_muutu(self):
        """Paikka on tallennuksessa: julkaistut 12 ensimmäistä ovat pysyvästi näissä."""
        self.assertEqual(tg.TEKNIIKAT[:12], ("walljump", "bombjump", "mockball", "shinespark", "shortcharge", "yksiseina", "vinobomb",
                                             "springball", "gateglitch", "xrayclimb", "crystalflash", "charge"))
        self.assertLessEqual(len(tg.TEKNIIKAT), tg.PAIKKOJA)
        self.assertEqual(len(set(tg.TEKNIIKAT)), len(tg.TEKNIIKAT))
        self.assertEqual(tg.TEKNIIKAT[12:34], ("crouchjump", "midairmorph", "damageboost", "gravityjump", "doublebomb", "speedball",
                                               "cwj", "cwbj", "ceilingbomb", "moonfall", "grapplejump", "kraidquick", "tempblue",
                                               "spikesuit", "crystalspark", "iceclip", "murderbeam", "loppujumps", "loppuball",
                                               "loppuspeed", "lopputricks", "finaali"), "paikka on ennätysten paikka")
        # versiosta 3.5.0 alkaen. Lisää tähän jokaisen version uudet tekniikat ennen julkaisua (src/tg/LUEMINUT.md)
        for nimi, paikka in {"armpump": 34, "stopdime": 35, "quickdrop": 36, "bounceball": 42,
                             "pseudoscrew": 49, "heroshot": 50, "bombspread": 51, "midairspark": 61,
                             "gapskip": 37, "cornerjump": 38, "whomple": 40, "sidebomb": 43, "lavadive": 44, "hellrun": 45, "waterwall": 47, "frozenclimb": 48,
                             "sparkcarry": 62, "speedkeep": 63, "chainblue": 64, "wraparound": 52, "hitboxing": 53, "kago": 54, "xplasma": 55,
                             "mochtroidclip": 56, "ceilingclip": 57, "phantoon": 69, "crocomire": 70,
                             "bluesuit": 65, "flashsuit": 66, "slopespark": 67}.items():
            self.assertEqual(tg.TEKNIIKAT.index(nimi), paikka, f"{nimi}: paikka on ennätysten paikka")
        self.assertEqual([n for n in tg.NIMET.values() if len(n) > 18], [], "nimi ei mahdu listalle")

    def test_huoneen_tiedot_luetaan_oikeasta_pankista(self):
        """Tiedot olivat ennen pankissa $B8. Muista haaroista tuleva koodi voi vielä lukea niitä sieltä."""
        for polku in (tg.REPO / "src/tg").rglob("*.asm"):
            self.assertNotIn("$B80000+!TGT", polku.read_text(encoding="utf-8"), f"{polku.name}: käytä !TG_TiedotPankki+!TGT_...")

    def test_koodi_menee_vain_pankkeihin_joissa_tyomuisti_nakyy(self):
        lohkot = {"ROM_TG_Tekniikat": (0x808000, 0x810FFF), "ROM_TG_UudetTekniikat1": (0x89F800, 0x89FFFF),
                  "ROM_TG_UudetTekniikat2": (0x8EF000, 0x8EFFFF)}
        vanhat, uudet = tg.TEKNIIKAT[:2], tg.TEKNIIKAT[tg.KIINTEITA:][:3]
        paikat = tg.koodin_paikat(dict.fromkeys(vanhat, 1024) | dict(zip(uudet, (512, 2048, 1536))), lohkot)
        self.assertEqual(paikat, {vanhat[0]: (0x808000, 1024), vanhat[1]: (0x808400, 1024),
                                  uudet[1]: (0x89F800, 2048), uudet[2]: (0x8EF000, 1536), uudet[0]: (0x8EF600, 512)})
        with self.assertRaisesRegex(tg.Karttavirhe, "ei mahdu"):
            tg.koodin_paikat(dict.fromkeys(uudet, 2560), lohkot)
        with self.assertRaisesRegex(tg.Karttavirhe, "pankeissa"):
            tg.koodin_paikat({}, lohkot | {"ROM_TG_UudetTekniikat3": (0xE58000, 0xE5FFFF)})

    def test_jokainen_sivu_nakyy_omassa_ryhmassaan(self):
        ryhmat = tg.sivujen_ryhmat(list(tg.SIVUT))
        self.assertEqual(ryhmat[:4], [(0, 8)] * 4, "neljä ensimmäistä sivua näkyvät kuten ennen")
        for k, (alku, loppu) in enumerate(ryhmat):
            self.assertTrue(alku <= 2 * k < loppu)
            self.assertLessEqual(len(" ".join(list(tg.SIVUT)[alku // 2:loppu // 2])), tg.SIVURIVI)

    def test_jatko_tulee_viidennen_tason_peraan(self):
        nimet = {f"xrayclimb_{k}" for k in range(1, 6)} | {"iceclip_1", "iceclip_2", "spikesuit_1", "spikesuit_2"}
        ketjut = [k for k in tg.ketjut(nimet) if k]
        self.assertEqual(ketjut, [[*(f"xrayclimb_{k}" for k in range(1, 6)), "iceclip_1", "iceclip_2"], ["spikesuit_1", "spikesuit_2"]])

    def test_jatkon_tekstit(self):
        olemassa = [*tg.TEKNIIKAT[:12], "iceclip"]
        rivit = "\n".join(tg.listan_taulukot(olemassa, {"iceclip_1", "iceclip_2"}))
        self.assertIn('db "6-7  ",0', rivit)
        self.assertIn('db "6 7       ",0', rivit)


class Huone(unittest.TestCase):
    def lue(self, *asetukset, nimi="crouchjump_2"):
        teksti = (tg.KARTAT / "walljump_2.txt").read_text(encoding="utf-8")
        with tempfile.TemporaryDirectory() as kansio:
            for polku in tg.KARTAT.glob("_*.txt"):
                (Path(kansio) / polku.name).write_text(polku.read_text(encoding="utf-8"), encoding="utf-8")
            polku = Path(kansio) / f"{nimi}.txt"
            polku.write_text(teksti.replace("[kartta]", "\n".join(asetukset) + "\n[kartta]", 1), encoding="utf-8")
            return tg.Taso(polku)

    def test_vihollisen_paikka_laattoina_ja_pikseleina(self):
        taso = self.lue("vihollinen Zoomer 4 5", "vihollinen Zoomer 197px 91px 1 A000 0 2 0")
        luettelo, joukko = taso.viholliskappaleet()
        self.assertEqual(luettelo[0][1:3], ["    dw EnemyHeaders_Zoomer, 72, 88, $0000, $2000, $0000, $0000, $0000",
                                            "    dw EnemyHeaders_Zoomer, 197, 91, $0001, $A000, $0000, $0002, $0000"])
        self.assertEqual((luettelo[1], joukko[0][1], joukko[1]), (35, "    dw EnemyHeaders_Zoomer, 1", 6))

    def test_virheet(self):
        for asetus in ("vihollinen Zoomer 4", "vihollinen Zoomer 400 5", "vihollinen Zoomer 4 5 G 0 0 0 0", "vesi 999", "laava 999", "vesi 5\nlaava 5", "kuuma\nvesi 5", "kuuma 5"):
            with self.subTest(asetus), self.assertRaises(huoneet.Karttavirhe):
                self.lue(asetus)



class Muisti(unittest.TestCase):
    def test_muuttujilla_on_omat_paikat(self):
        """Rinnakkain tehdyt haarat voivat ottaa saman vapaan paikan, eikä asar huomaa sitä."""
        paikat = {}
        for nimi, osoite in re.findall(r"^!?(\w+)\s*= \$(7[EF][0-9A-F]{4})", (tg.REPO / "src/muisti.asm").read_text(encoding="utf-8"), re.M):
            # Rajat eivät ole muuttujia: Dev_Kytkimet = kytkinten alku, BR_ValintaMuistiLoppu = valinnan muuttujien loppu,
            # BR_V4Muisti = nollattavan alueen alku
            if nimi not in ("Dev_Kytkimet", "BR_ValintaMuistiLoppu", "BR_V4Muisti") and not nimi.endswith(("_Alku", "_Loppu")):
                paikat.setdefault(osoite, []).append(nimi)
        self.assertGreater(len(paikat), 50)
        self.assertEqual([nimet for nimet in paikat.values() if len(nimet) > 1], [])


if __name__ == "__main__":
    unittest.main()
