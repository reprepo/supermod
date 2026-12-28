"""Rakennusskriptin virhetilanteet. Ajetaan väliaikaisessa kansiossa, joten työpuun rakennus säilyy."""
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import ajuri  # noqa: F401  (lisää tyokalut-kansion polkuun)
import rakenna


OIKEAT_NIMET = rakenna.ALKUP_SYM, rakenna.ALKUP_ASM


class Rakennus(unittest.TestCase):
    def setUp(self):
        kansio = tempfile.TemporaryDirectory()
        self.addCleanup(kansio.cleanup)
        self.kansio = Path(kansio.name)
        polut = {nimi: self.kansio / getattr(rakenna, nimi).relative_to(rakenna.RAKENNUS)
                 for nimi in ("GENEROITU", "ROM", "BPS", "SYM", "ALKUP_SYM", "ALKUP_ASM")}
        self.vaihda(RAKENNUS=self.kansio, **polut)

    def vaihda(self, **arvot):
        vaihto = mock.patch.multiple(rakenna, **arvot)
        vaihto.start()
        self.addCleanup(vaihto.stop)

    def epaonnistu(self, viesti):
        """Rakennus kertoo virheen, eikä mitään jaettavaksi kelpaavaa jää jäljelle."""
        for vanha in (rakenna.ROM, rakenna.BPS):
            vanha.write_bytes(b"vanha")
        with self.assertRaisesRegex(rakenna.RakennusVirhe, viesti):
            rakenna.rakenna()
        self.assertFalse(rakenna.ROM.exists())
        self.assertFalse(rakenna.BPS.exists())

    def test_puuttuva_tiedosto_kerrotaan(self):
        for nimi in ("ALKUP_ROM", "ASAR", "FLIPS"):
            with self.subTest(nimi), mock.patch.object(rakenna, nimi, self.kansio / "olematon"):
                self.epaonnistu("puuttuu: .*olematon")

    def test_paallekkaiset_rom_lohkot_kerrotaan(self):
        lohkot = "!ROM_A_Alku = $89DF00\n!ROM_A_Loppu = $89EBFF\n!ROM_B_Alku = ${}\n!ROM_B_Loppu = $89FFFF\n"
        rakenna.tarkista_lohkot(lohkot.format("89EC00"))
        with self.assertRaisesRegex(rakenna.RakennusVirhe, "ROM_A ja ROM_B"):
            rakenna.tarkista_lohkot(lohkot.format("89EBFF"))

    def test_vaara_koko_otsikko_tai_tarkistussumma_kerrotaan(self):
        def rom(koko=rakenna.ROM_KOKO, kokotavu=0x0C, summa=None):
            tavut = bytearray(b"\xff" * koko)
            tavut[rakenna.OTSIKKO + 0x17] = kokotavu
            tavut[rakenna.OTSIKKO + 0x1C:rakenna.OTSIKKO + 0x20] = b"\xff\xff\0\0"
            summa = sum(tavut) & 0xFFFF if summa is None else summa
            tavut[rakenna.OTSIKKO + 0x1C:rakenna.OTSIKKO + 0x20] = (summa ^ 0xFFFF | summa << 16).to_bytes(4, "little")
            return bytes(tavut)
        rakenna.tarkista_otsikko(rom())
        for viesti, muutos in (("koko on", {"koko": 0x300000}), ("väärä koko", {"kokotavu": 0x0B}), ("tarkistussumma", {"summa": 1})):
            with self.subTest(viesti), self.assertRaisesRegex(rakenna.RakennusVirhe, viesti):
                rakenna.tarkista_otsikko(rom(**muutos))

    def test_vaara_rom_ei_jata_vanhaa_tulosta(self):
        vaara = self.kansio / "vaara.sfc"
        vaara.write_bytes(bytes(1024))
        self.vaihda(ALKUP_ROM=vaara)
        self.epaonnistu("Väärä alkuperäinen ROM")

    def test_viallinen_bps_ei_jaa_valmiin_nimelle(self):
        rakenna.GENEROITU.mkdir()
        for oikea, oma in zip(OIKEAT_NIMET, (rakenna.ALKUP_SYM, rakenna.ALKUP_ASM)):
            if oikea.exists():                      # nimien kokoaminen kestää, eikä se ole tässä tutkittavana
                shutil.copyfile(oikea, oma)
        flips = self.kansio / "flips"
        flips.write_text('#!/bin/sh\nif [ "$1" = --create ]; then echo roska > "$5"; else cp "$3" "$4"; fi\n')
        flips.chmod(0o755)
        self.vaihda(FLIPS=flips)
        self.epaonnistu("BPS-patch ei tuota samaa")

    def test_keskeytynyt_nimien_kirjoitus_ei_jaa_valimuistiin(self):
        rakenna.GENEROITU.mkdir()
        aito = Path.write_text

        def katkeaa(polku, teksti, **muut):
            aito(polku, teksti[:len(teksti) // 2], **muut)
            raise KeyboardInterrupt

        with mock.patch.object(Path, "write_text", katkeaa), self.assertRaises(KeyboardInterrupt):
            rakenna.tee_alkuperaiset_nimet()
        rakenna.tee_alkuperaiset_nimet()
        self.assertIn("RoomHeader_Kraid = ", rakenna.ALKUP_ASM.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
