"""Vie Samuksen uusiin huoneisiin testeissä. Komentoriviltä ottaa kuvat kaikista huoneista:

    python testit/huoneapu.py <kuvakansio>      (väliaikaiskansioon, ei repoon)
"""
import struct
import sys
from pathlib import Path

from ajuri import Peli
from kierros import mene_ovesta, samus_ohjattavissa, siirra

import huoneet  # noqa: F401  (ajuri lisää tyokalut-kansion polkuun)

PELAAMINEN = 8
OVI_X, OVI_Y = 0x30, 0x8B           # samat kuin !Huone_OviX ja !Huone_OviY
ALKU_X, ALKU_Y = 0x90, 0xBB         # !Huone_AlkuSamusX ruudun keskeltä ja !Huone_AlkuSamusY
SAMUKSEN_JALAT = 21                 # seisovan Samuksen keskikohdasta lattiaan
VALIHUONEITA = 9
RAM_OVI = 0x7E1E80                  # pankin $83 alku peilaa RAMia, joten ovi voi olla täällä


def vali_kartta(n):
    return huoneet.lue_kartta(huoneet.KARTAT / f"vali_{n}.txt")


def vali_tiedot(n):
    """Välihuoneen n asetukset kartasta: (nimi -> sanat, paikka 1-3 -> vihjeen laatta)."""
    return huoneet.vali_tiedot(vali_kartta(n))


def vali_ovi_y(n, puoli="vasen"):
    """Seisovan Samuksen y välihuoneen n ovella."""
    return next(rivi for ovi, rivi, _ in vali_kartta(n).ovien_paikat if ovi == puoli) * 16 + OVI_Y - 6 * 16


def oikealla_ovella(n):
    """Samuksen paikka välihuoneen n oikean oven edessä."""
    return vali_kartta(n).laattoja[0] * 16 - 0x40, vali_ovi_y(n, "oikea")


def jalustat(n):
    """Välihuoneen n jalustat: (sarakkeet: energia, ammukset ja kyky, esineiden rivi)."""
    rivi, *sarakkeet = map(int, vali_tiedot(n)[0]["jalustat"])
    return sarakkeet, rivi


def viestin_paikka(n):
    """Samuksen x, jonka jälkeen välihuone n kertoo seuraavan pomon kyvyt."""
    return int(vali_tiedot(n)[0]["viesti"][0]) * 16


def viestin_eteen(peli):
    """Samus välihuoneen lattialle juuri ennen kohtaa, jossa uudet kyvyt kerrotaan."""
    n = peli.lue("BR_Valihuone")
    siirra(peli, viestin_paikka(n) - 8, vali_ovi_y(n), askel=8)
    peli.aja_kunnes(lambda: peli.lue("SamusYDirection") == 0, 60)


def kavele_oikealle(peli, x, enintaan=900):
    """Kävelee oikealle, kunnes Samuksen x on vähintään annettu. Hyppää vain, kun askelma tai laatikko pysäyttää."""
    paikat = [-1] * 8
    for _ in range(enintaan):
        nyt = peli.lue("SamusXPosition")
        if nyt >= x:
            return
        paikat = [*paikat[1:], nyt]
        este = len(set(paikat)) == 1
        peli.aja(30 if este else 1, "oikea", *(("a",) if este else ()))
    raise TimeoutError(f"Kohtaan x {x} ei päästy: {peli.tilanne()}, x {peli.lue('SamusXPosition')}")


def hyppaa_jalustalle(peli, valinta, enintaan=120):
    """Hyppää välihuoneen lattialta jalustalle (valinta 1-3 kuten BR_Valitse) sen vasemmalta puolelta. Palauttaa hypyn ruudut."""
    sarakkeet, rivi = jalustat(peli.lue("BR_Valihuone"))
    vasen, paalla = sarakkeet[valinta - 1] * 16, (rivi + 1) * 16 - SAMUKSEN_JALAT
    kavele_oikealle(peli, vasen - 30)
    while peli.lue("SamusXPosition") > vasen - 24:          # hyppy laatikon yli vei liian lähelle
        peli.aja(1, "vasen")
    peli.aja(25)
    for ruutu in range(enintaan):
        if peli.lue("SamusYPosition") == paalla and peli.lue("SamusYSpeed") == 0 and ruutu > 30:
            return ruutu
        suunta = ("oikea",) if peli.lue("SamusYPosition") < paalla + 8 and peli.lue("SamusXPosition") < vasen + 3 else ()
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

    def mene_valiin(self, n, **muut):
        """Välihuoneeseen n, kun n pomoa on voitettu."""
        self.mene(f"Ovi_Vali_{n}", n, y=vali_ovi_y(n), **muut)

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
        kavele_oikealle(self, x, enintaan)

    def kentta(self, tavuja):
        """Pelin purkama kenttä: laatat ja BTS."""
        return self.lue_tavut("LevelData", tavuja), self.lue_tavut("BTS", tavuja // 2)


def kuvaa(kansio):
    kansio = Path(kansio)
    kansio.mkdir(parents=True, exist_ok=True)
    peli = HuonePeli()
    peli.mene_aloitukseen()
    peli.kuva(kansio / "aloitus.png")
    # HARD-kierroksella jalustoja on muuallakin kuin huoneissa 2, 4, 6 ja 8, mutta huoneissa 1 ja 3 niitä ei ole koskaan.
    for n, kyky in zip(range(1, VALIHUONEITA + 1), (None, 4, None, 9, 6, 12, 13, 15, 14)):
        peli.mene_valiin(n, kyky=kyky)
        peli.kuva(kansio / f"vali_{n}_vasen.png")
        x, y = oikealla_ovella(n)
        siirra(peli, x, y, askel=8)
        peli.kuva(kansio / f"vali_{n}_oikea.png")
        if kyky:
            peli.mene_valiin(n, kyky=kyky)
            peli.kavele_oikealle(jalustat(n)[0][0] * 16)
            peli.aja(3)
            peli.kuva(kansio / f"vali_{n}_valinta.png")
    peli.mene("Ovi_HuoneTulos", 9)
    peli.kuva(kansio / "tulos_1_pimea.png")
    peli.aja(80, "oikea")
    peli.aja(150)
    peli.kuva(kansio / "tulos_2_valo.png")


if __name__ == "__main__":
    kuvaa(sys.argv[1])
