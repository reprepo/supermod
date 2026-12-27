"""Vie Samuksen uusiin huoneisiin testeissä. Komentoriviltä ottaa kuvat kaikista huoneista ja hallin vaiheista:

    python testit/huoneapu.py <kuvakansio>      (väliaikaiskansioon, ei repoon)
"""
import struct
import sys
from pathlib import Path

from ajuri import Peli
from kierros import mene_ovesta, samus_ohjattavissa

import huoneet  # noqa: F401  (ajuri lisää tyokalut-kansion polkuun)

PELAAMINEN = 8
OVI_X, OVI_Y = 0x30, 0x8B           # samat kuin !Huone_OviX ja !Huone_OviY
ALKU_X, ALKU_Y = 0x90, 0xBB         # !Huone_AlkuSamusX ruudun keskeltä ja !Huone_AlkuSamusY
JALUSTAT = (14, 18, 22)             # !Valinta_X1-X3: energia, ammukset ja kyky
JALUSTAN_PAALLA = 107               # seisovan Samuksen y jalustan kannella
RAM_OVI = 0x7E1E80                  # pankin $83 alku peilaa RAMia, joten ovi voi olla täällä


def hyppaa_jalustalle(peli, valinta, enintaan=120):
    """Hyppää hallin lattialta jalustalle (valinta 1-3 kuten BR_Valitse) sen vasemmalta puolelta. Palauttaa hypyn ruudut."""
    vasen = JALUSTAT[valinta - 1] * 16
    while peli.lue("SamusXPosition") < vasen - 30:
        peli.aja(1, "oikea")
    peli.aja(25)
    for ruutu in range(enintaan):
        if peli.lue("SamusYPosition") == JALUSTAN_PAALLA and peli.lue("SamusYSpeed") == 0 and ruutu > 30:
            return ruutu
        suunta = ("oikea",) if peli.lue("SamusYPosition") < JALUSTAN_PAALLA + 8 and peli.lue("SamusXPosition") < vasen + 3 else ()
        peli.aja(1, "a", *suunta)
    raise TimeoutError(f"Jalustalle {valinta} ei päästy: {peli.tilanne()}, "
                       f"x {peli.lue('SamusXPosition')}, y {peli.lue('SamusYPosition')}")


class HuonePeli(Peli):
    """Tavallinen peli, josta pääsee suoraan uuteen huoneeseen."""

    def __init__(self):
        super().__init__()
        self.alkuun(samus_ohjattavissa)
        self._lahto = self.tallenna()

    def on_huoneessa(self, nimi):
        return self.lue("RoomPointer") == self.osoite(nimi) & 0xFFFF and self.lue("GameState") == PELAAMINEN

    def mene(self, ovi, voitot=0, x=OVI_X, y=OVI_Y, ram_ovi=b"", kyky=None):
        """Menee ovesta (nimi tai osoite) ja asettaa Samuksen huoneen sisälle. kyky = hallissa on valinta ja tämä kyky tarjolla."""
        self.lataa(self._lahto)
        self.kirjoita("BR_Valinta", int(kyky is not None))
        self.kirjoita("BR_ValintaKyky", kyky or 0)
        self.kirjoita_tavut(RAM_OVI, ram_ovi)
        self.kirjoita("BR_Pomo", voitot)
        mene_ovesta(self, ovi)
        # Lähtöpaikka ei ole oikea ovi, joten Samus jäisi huoneen ulkopuolelle.
        self.kirjoita("SamusXPosition", x)
        self.kirjoita("SamusYPosition", y)
        self.aja(30)

    def mene_aloitukseen(self):
        """Aloituskammioon ei vie yksikään ovi, joten ovi tehdään RAMiin."""
        kohde = self.osoite("Huone_Aloitus") & 0xFFFF
        self.mene(RAM_OVI, 0, ALKU_X, ALKU_Y, struct.pack("<H6BHH", kohde, 0, 0, 0, 0, 0, 0, 0x8000, 0))

    def kulje_oikealle(self, huone, enintaan=2400):
        """Kävelee, hyppii ja ampuu oikealle, kunnes Samus on annetussa huoneessa."""
        alku = self.ruutu
        while not self.on_huoneessa(huone):
            if self.ruutu - alku > enintaan:
                raise TimeoutError(f"Huoneeseen {huone} ei päästy: {self.tilanne()}, x {self.lue('SamusXPosition')}")
            self.aja(3, "oikea", "x")
            self.aja(6, "oikea")
            self.aja(14, "oikea", "a")
            self.aja(6, "oikea")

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
    for voitot, kyky in ((2, 4), (4, 9), (5, 6), (6, 12), (7, 13), (8, 15), (9, 14)):
        peli.mene("Ovi_HuoneHalli", voitot, kyky=kyky)
        peli.kavele_oikealle(0xE0)
        peli.aja(3)
        peli.kuva(kansio / f"halli_{voitot}_valinta.png")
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
