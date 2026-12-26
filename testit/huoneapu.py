"""Vie Samuksen uusiin huoneisiin testeissä. Komentoriviltä ottaa kuvat kaikista huoneista ja hallin vaiheista:

    python testit/huoneapu.py <kuvakansio>      (väliaikaiskansioon, ei repoon)
"""
import struct
import sys
from pathlib import Path

from ajuri import Peli

import huoneet  # noqa: F401  (ajuri lisää tyokalut-kansion polkuun)

PELAAMINEN, OVISIIRTYMA = 8, 9
OVI_X, OVI_Y = 0x30, 0x8B           # samat kuin !Huone_OviX ja !Huone_OviY
ALKU_X, ALKU_Y = 0x90, 0xBB         # !Huone_AlkuSamusX ruudun keskeltä ja !Huone_AlkuSamusY
RAM_OVI = 0x7E1E80                  # pankin $83 alku peilaa RAMia, joten ovi voi olla täällä


class HuonePeli(Peli):
    """Tavallinen peli, josta pääsee suoraan uuteen huoneeseen."""

    def __init__(self):
        super().__init__()
        self.aloita_peli()
        self.aja(420)               # Samus nousee aluksesta
        self._lahto = self.tallenna()

    def huone(self):
        return self.lue("RoomPointer")

    def on_huoneessa(self, nimi):
        return self.huone() == self.osoite(nimi) & 0xFFFF and self.lue("GameState") == PELAAMINEN

    def mene(self, ovi, voitot=0, x=OVI_X, y=OVI_Y):
        """Menee ovesta (nimi tai osoite) ja asettaa Samuksen huoneen sisälle."""
        self.lataa(self._lahto)
        self.kirjoita("BR_Pomo", voitot)
        self.kirjoita("DoorPointer", self.osoite(ovi) & 0xFFFF)
        self.kirjoita("DoorTransitionFunction", self.osoite("DoorTransitionFunction_HandleElevator") & 0xFFFF)
        self.kirjoita("GameState", OVISIIRTYMA)
        self.aja(5)
        self.aja_pelitilaan(PELAAMINEN, enintaan=900)
        # Lähtöpaikka ei ole oikea ovi, joten Samus jäisi huoneen ulkopuolelle.
        self.kirjoita("SamusXPosition", x)
        self.kirjoita("SamusYPosition", y)
        self.aja(30)

    def mene_aloitukseen(self):
        """Aloituskammioon ei vie yksikään ovi, joten ovi tehdään RAMiin."""
        kohde = self.osoite("Huone_Aloitus") & 0xFFFF
        self.lataa(self._lahto)
        ovi = struct.pack("<H6BHH", kohde, 0, 0, 0, 0, 0, 0, 0x8000, 0)
        self._lahto, vanha = self._ovi_ramiin(ovi), self._lahto
        self.mene(RAM_OVI, 0, ALKU_X, ALKU_Y)
        self._lahto = vanha

    def _ovi_ramiin(self, ovi):
        self.kirjoita_tavut(RAM_OVI, ovi)
        return self.tallenna()

    def kulje_oikealle(self, huone, enintaan=2400):
        """Kävelee, hyppii ja ampuu oikealle, kunnes Samus on annetussa huoneessa. Palauttaa kuluneet ruudut."""
        alku = self.ruutu
        while not self.on_huoneessa(huone):
            if self.ruutu - alku > enintaan:
                raise TimeoutError(f"Huoneeseen {huone} ei päästy: {self.tilanne()}, x {self.lue('SamusXPosition')}")
            self.aja(3, "oikea", "x")
            self.aja(6, "oikea")
            self.aja(14, "oikea", "a")
            self.aja(6, "oikea")
        return self.ruutu - alku

    def kavele_oikealle(self, x, enintaan=900):
        """Kävelee (ei hypi) oikealle, kunnes Samuksen x on vähintään annettu."""
        for _ in range(enintaan):
            if self.lue("SamusXPosition") >= x:
                return
            self.aja(1, "oikea")
        raise TimeoutError(f"Kohtaan x {x} ei päästy: {self.tilanne()}, x {self.lue('SamusXPosition')}")

    def kentta(self, tavuja):
        """Pelin purkama kenttä: laatat ja BTS."""
        return self.lue_tavut("LevelData", tavuja), self.lue_tavut("BTS", tavuja // 2)


def kuvaa(kansio):
    kansio = Path(kansio)
    kansio.mkdir(parents=True, exist_ok=True)
    peli = HuonePeli()
    peli.mene_aloitukseen()
    peli.kuva(kansio / "aloitus.png")
    for voitot in range(1, 10):
        peli.mene("Ovi_HuoneHalli", voitot)
        peli.kuva(kansio / f"halli_{voitot}_vasen.png")
        peli.kavele_oikealle(0x100)
        peli.aja(60, "oikea")
        peli.kuva(kansio / f"halli_{voitot}_oikea.png")
    peli.mene("Ovi_HuoneKaytava", 9)
    for ruutu, x in enumerate((0x80, 0x180, 0x280, 0x3A0), 1):
        peli.kavele_oikealle(x)
        peli.kuva(kansio / f"kaytava_{ruutu}.png")
    peli.mene("Ovi_HuoneTulos", 9)
    peli.kuva(kansio / "tulos_1_pimea.png")
    peli.aja(80, "oikea")
    peli.aja(150)
    peli.kuva(kansio / "tulos_2_valo.png")


if __name__ == "__main__":
    kuvaa(sys.argv[1])
