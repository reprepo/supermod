"""Varjo-Samuksen taistelun testien apuluokka."""
from huoneapu import mene_ovesta
from kierros import MOTHER_BRAIN, aloita_kierros

ALKU, PEILI, VAROITUS, JUOKSU, HYPPY, SARJA, PALLO, SYOKSY, PALUU, RAIVOON, KUOLEMA, VALMIS = range(12)     # VS_Tila
SADE, OHJUS, SUPER, POMMI = range(4)                                                                       # VS_Ase
PELAAMINEN = 8
ENERGIA = 1499


class Varjotaistelu:
    """Kierros, jossa yhdeksän pomoa on voitettu ja Samus on juuri tullut Varjo-Samuksen huoneeseen."""

    def __init__(self, vaikea=0, vahingot=None, roskaa=False, peli=None):
        self.peli = peli
        if peli:                                            # taistelu on jo alkanut oikeaa reittiä pitkin
            return
        self.peli = peli = aloita_kierros(MOTHER_BRAIN)
        peli.kirjoita("BR_Vaikea", vaikea)
        for ase, maara in (vahingot or {}).items():
            peli.kirjoita(self.muuttuja("VS_AseVahinko", 2 * ase), maara)
        if roskaa:
            peli.kirjoita_tavut(peli.osoite("Varjo_Nakyy"), b"\xA5" * 0x20)
            peli.kirjoita_tavut(peli.osoite("VS_Tila"), b"\xA5" * 0x3C0)
        self.tule_huoneeseen()
        peli.kirjoita("Energy", ENERGIA)
        peli.kirjoita("MaxEnergy", ENERGIA)

    def tule_huoneeseen(self):
        for nimi, arvo in (("BR_PaikkaX", 0x30), ("BR_PaikkaY", 0xAB)):         # muuten ne asettaa BR_OviKohde
            self.peli.kirjoita(nimi, arvo)
        mene_ovesta(self.peli, "Ovi_Varjo")
        self.peli.aja(5)

    def muuttuja(self, nimi, siirto=0):
        return self.peli.osoite(nimi) + siirto

    @property
    def tila(self):
        return self.peli.lue("VS_Tila")

    @property
    def vihollinen(self):
        """Varjon paikka vihollisten taulukossa tavuina."""
        tunnus = self.peli.osoite("VS_Otsikko") & 0xFFFF
        for paikka in range(0, 0x800, 0x40):
            if self.peli.lue(self.muuttuja("Enemy.ID", paikka)) == tunnus:
                return paikka
        raise LookupError("Varjoa ei ole")

    @property
    def kunto(self):
        return self.peli.lue(self.muuttuja("Enemy.health", self.vihollinen))

    @kunto.setter
    def kunto(self, arvo):
        self.peli.kirjoita(self.muuttuja("Enemy.health", self.vihollinen), arvo)

    def odota(self, *tilat, enintaan=1500, napit=()):
        self.peli.aja_kunnes(lambda: (self.peli.aja(1, *napit), self.tila in tilat)[1], enintaan)
