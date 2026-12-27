"""Ajaa rakennettua peliä snes9x-ytimellä ilman ikkunaa: napit, muisti, tilatallennukset ja kuvakaappaukset.

    from ajuri import Peli
    peli = Peli()                         # rakentaa modin ja käynnistää sen
    peli.aloita_peli()                    # valikoiden läpi tavalliseen peliin
    peli.aja(60, "oikea", "b")            # 60 ruutua napit pohjassa
    peli.lue("Energy"); peli.kirjoita("Energy", 99)
    tila = peli.tallenna(); peli.lataa(tila)
    peli.kuva("/tmp/kuva.png")
    peli = Peli(); peli.alkuun(Peli.aloita_peli)    # sama kuin aloita_peli(), mutta toisella kerralla tallennuksesta

Osoite on joko nimi (disassemblyn tai modin symboli, myös "Enemy.health") tai 24-bittinen luku.
"""
import ctypes as C
import fcntl
import functools
import hashlib
import os
import re
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tyokalut"))
import rakenna  # noqa: E402

VALMIIKSI_RAKENNETTU = "SUPERMOD_RAKENNETTU"  # aja.py asettaa tämän: se on rakentanut modin juuri ennen testejä
YDIN = rakenna.PAAKOPIO / "Emulator core/snes9x_libretro.so"
NAPIT = {"b": 0, "y": 1, "select": 2, "start": 3, "ylos": 4, "alas": 5,
         "vasen": 6, "oikea": 7, "a": 8, "x": 9, "l": 10, "r": 11}

ALUT = rakenna.RAKENNUS / "alkutilat"
ENV_PIKSELIMUOTO = 10
ENV_KUVA_JA_AANI = 47 | 0x10000
KUVA, AANI = 1, 2
PIKSELIMUOTO_RGB565 = 2
MUISTI_SRAM, MUISTI_WRAM, MUISTI_VRAM = 0, 2, 3

ENV_CB = C.CFUNCTYPE(C.c_bool, C.c_uint, C.c_void_p)
VIDEO_CB = C.CFUNCTYPE(None, C.c_void_p, C.c_uint, C.c_uint, C.c_size_t)
AANI_CB = C.CFUNCTYPE(None, C.c_int16, C.c_int16)
AANIERA_CB = C.CFUNCTYPE(C.c_size_t, C.c_void_p, C.c_size_t)
KYSELY_CB = C.CFUNCTYPE(None)
NAPPI_CB = C.CFUNCTYPE(C.c_int16, C.c_uint, C.c_uint, C.c_uint, C.c_uint)


class PeliTiedot(C.Structure):
    _fields_ = [("polku", C.c_char_p), ("data", C.c_void_p), ("koko", C.c_size_t), ("meta", C.c_char_p)]


@functools.cache
def rakennettu_modi():
    """Rakentaa modin kerran testiajoa kohti, jotta testit eivät aja vanhaa ROMia."""
    if not os.environ.get(VALMIIKSI_RAKENNETTU):
        rakenna.rakenna()
    return rakenna.ROM


class Symbolit:
    """Asarin wla-symbolitiedostojen nimet. Tiedostoissa on satojatuhansia rivejä, joten nimi haetaan vasta kysyttäessä.

    Enemy.health ja Enemy_health ovat sama nimi: disassembly käyttää pistettä ja modi alaviivaa.
    Jos nimi on monta kertaa, ensimmäinen tiedosto voittaa, ja tiedoston sisällä viimeinen rivi."""

    def __init__(self, *polut):
        self._sisallot = [b"\n" + Path(polku).read_bytes().replace(b".", b"_") for polku in polut]
        self._loydetyt = {}

    def get(self, nimi, oletus=None):
        if nimi not in self._loydetyt:
            self._loydetyt[nimi] = self._hae(nimi)
        osoite = self._loydetyt[nimi]
        return oletus if osoite is None else osoite

    def __getitem__(self, nimi):
        osoite = self.get(nimi)
        if osoite is None:
            raise KeyError(nimi)
        return osoite

    def _hae(self, nimi):
        haku = b" " + nimi.replace(".", "_").encode()
        rivi = re.compile(rb"\n([0-9A-Fa-f]{2}):([0-9A-Fa-f]{4})" + re.escape(haku) + rb"\r?\n")
        for sisalto in self._sisallot:
            loppu = len(sisalto)
            while (kohta := sisalto.rfind(haku, 0, loppu)) >= 0:
                if osuma := rivi.match(sisalto, max(0, kohta - 8)):     # "\n80:8000 nimi"
                    return int(osuma[1] + osuma[2], 16)
                loppu = kohta
        return None


@functools.cache
def alkuperaiset_symbolit():
    rakennettu_modi()
    return Symbolit(rakenna.ALKUP_SYM)


@functools.cache
def symbolit():
    rakennettu_modi()
    return Symbolit(rakenna.SYM, rakenna.ALKUP_SYM)


@functools.cache
def _ajon_tiiviste(alun_tiedosto):
    """Muuttuu, kun ydin tai pelin ohjauskoodi muuttuu: silloin sama ROM voi päätyä eri tilaan."""
    kansio = Path(__file__).parent
    return b"".join(hashlib.sha1(Path(tiedosto).read_bytes()).digest()
                    for tiedosto in (YDIN, kansio / "ajuri.py", kansio / "kierros.py", alun_tiedosto))


class _Ydin:
    """Ytimessä on yhteinen tila koko prosessille, joten siitä on vain yksi kopio."""

    def __init__(self):
        self.kuva = None
        self.piirra = False                     # ruutu piirretään vain kuvaa varten: se on kolmannes ajan kulusta
        self.napit = frozenset()
        self.lib = lib = C.CDLL(str(YDIN))
        lib.retro_load_game.restype = C.c_bool
        lib.retro_get_memory_data.restype = C.c_void_p
        lib.retro_get_memory_size.restype = C.c_size_t
        lib.retro_serialize_size.restype = C.c_size_t
        lib.retro_serialize.restype = C.c_bool
        lib.retro_serialize.argtypes = lib.retro_unserialize.argtypes = [C.c_void_p, C.c_size_t]
        lib.retro_unserialize.restype = C.c_bool
        # Viitteet pidetään tallessa, ettei roskienkeruu vapauta takaisinkutsuja.
        self.kutsut = {
            "environment": ENV_CB(self._ymparisto),
            "video_refresh": VIDEO_CB(self._video),
            "audio_sample": AANI_CB(lambda v, o: None),
            "audio_sample_batch": AANIERA_CB(lambda data, maara: maara),
            "input_poll": KYSELY_CB(lambda: None),
            "input_state": NAPPI_CB(lambda portti, laite, indeksi, nappi: portti == 0 and nappi in self.napit),
        }
        for nimi, kutsu in self.kutsut.items():
            getattr(lib, f"retro_set_{nimi}")(kutsu)
        lib.retro_init()

    def _ymparisto(self, komento, data):
        if komento == ENV_PIKSELIMUOTO:
            return C.cast(data, C.POINTER(C.c_uint))[0] == PIKSELIMUOTO_RGB565
        if komento == ENV_KUVA_JA_AANI:
            C.cast(data, C.POINTER(C.c_int))[0] = AANI | (KUVA if self.piirra else 0)
            return True
        return False

    def _video(self, data, leveys, korkeus, rivi):
        if data and self.piirra:
            self.kuva = (C.string_at(data, rivi * korkeus), leveys, korkeus, rivi)


@functools.cache
def _ydin():
    return _Ydin()


class Peli:
    """Yksi käynnistetty peli. Kerralla voi olla käytössä vain yksi: uusi korvaa edellisen."""

    _nykyinen = None

    def __init__(self, rom=None):
        polku = Path(rom) if rom else rakennettu_modi()
        self.symbolit = symbolit() if polku == rakenna.ROM else alkuperaiset_symbolit()
        self.ydin = _ydin()
        lib = self.ydin.lib
        if Peli._nykyinen:
            lib.retro_unload_game()
            Peli._nykyinen = None
        self._rom = polku.read_bytes()
        tiedot = PeliTiedot(str(polku).encode(), C.cast(C.c_char_p(self._rom), C.c_void_p), len(self._rom), None)
        if not lib.retro_load_game(C.byref(tiedot)):
            raise RuntimeError(f"Ydin ei lataa ROMia {polku}")
        Peli._nykyinen = self
        self._polku = polku
        self.ruutu = 0
        self._muistit = {}
        for tunnus in (MUISTI_SRAM, MUISTI_WRAM, MUISTI_VRAM):
            koko = lib.retro_get_memory_size(tunnus)
            self._muistit[tunnus] = (C.c_uint8 * koko).from_address(lib.retro_get_memory_data(tunnus))
        # Edellisen pelin tallennukset eivät saa näkyä uudessa.
        sram = self._muistit[MUISTI_SRAM]
        C.memset(sram, 0xFF, len(sram))

    def _tarkista(self):
        if Peli._nykyinen is not self:
            raise RuntimeError("Tämä peli on korvattu uudemmalla Peli-oliolla.")

    # --- ajo ---

    def aja(self, ruutuja=1, *napit):
        """Ajaa ruutuja annetut napit pohjassa."""
        self._tarkista()
        self.ydin.napit = frozenset(NAPIT[n] for n in napit)
        for _ in range(ruutuja):
            self.ydin.lib.retro_run()
        self.ruutu += ruutuja

    def paina(self, *napit, pohjassa=4, jalkeen=4):
        """Painaa nappeja kerran ja päästää ne."""
        self.aja(pohjassa, *napit)
        self.aja(jalkeen)

    def aja_kunnes(self, ehto, enintaan=3600, *hakkaa):
        """Ajaa, kunnes ehto() on tosi, ja painaa samalla toistuvasti nappeja hakkaa. Palauttaa kuluneet ruudut."""
        alku = self.ruutu
        while not ehto():
            kulunut = self.ruutu - alku
            if kulunut >= enintaan:
                raise TimeoutError(f"Ehto ei täyttynyt {enintaan} ruudussa ({self.tilanne()})")
            self.aja(1, *(hakkaa if kulunut % 16 < 4 else ()))
        return self.ruutu - alku

    def aja_pelitilaan(self, *tilat, enintaan=3600, hakkaa=()):
        """Ajaa, kunnes GameState on jokin annetuista."""
        return self.aja_kunnes(lambda: self.lue("GameState") in tilat, enintaan, *hakkaa)

    def asetusvalikkoon(self):
        """Käynnistyksestä tyhjän tallennuspaikan asetusvalikkoon."""
        self.aja_pelitilaan(4, hakkaa=("start",))   # tallennuspaikan valinta
        self.aja_pelitilaan(2, hakkaa=("a",))
        self.aja_kunnes(lambda: self.lue("GameOptionsMenuIndex") == 3)

    def aloita_peli(self):
        """Valikoiden läpi uuteen tavalliseen peliin Zebesin pinnalle, ilman introa ja Ceresiä."""
        self.asetusvalikkoon()
        self.kirjoita("SRAMMirror_LoadingGameState", 5)
        self.aja_pelitilaan(8, hakkaa=("start",))   # pelaaminen

    def alkuun(self, alku):
        """Sama kuin alku(peli) juuri käynnistetylle pelille, mutta alku ajetaan vain kerran samaa ROMia kohti.

        Tallennus on sidottu ROMin, ytimen ja ohjauskoodin tiivisteeseen. Käynnistystä ja valikkoa tutkiva testi ei käytä tätä."""
        if self.ruutu:
            raise RuntimeError("Alkuun pääsee vain juuri käynnistetystä pelistä.")
        polku = self._alun_polku(alku)
        if self._lataa_alku(polku):
            return
        nimi = polku.name.rsplit("-", 1)[0]
        with open(rakenna.RAKENNUS / f"{nimi}.lukko", "w") as lukko:
            fcntl.flock(lukko, fcntl.LOCK_EX)               # yksi testi tekee alun, muut odottavat sitä
            if self._lataa_alku(polku):
                return
            alku(self)
            ALUT.mkdir(parents=True, exist_ok=True)
            for vanha in ALUT.glob(nimi + "-*"):
                vanha.unlink(missing_ok=True)
            kesken = ALUT / f"kesken.{os.getpid()}"         # rinnakkainen testi ei saa nähdä puolikasta tiedostoa
            kesken.write_bytes(self.ruutu.to_bytes(4, "little") + self.tallenna())
            kesken.replace(polku)

    def _lataa_alku(self, polku):
        """Palauttaa False, jos tallennus puuttuu tai on jäänyt vajaaksi."""
        try:
            tallennus = polku.read_bytes()
        except FileNotFoundError:
            return False
        if len(tallennus) != 4 + self.ydin.lib.retro_serialize_size():
            return False
        self.lataa(tallennus[4:])
        self.ruutu = int.from_bytes(tallennus[:4], "little")
        return True

    def _alun_polku(self, alku):
        tiiviste = hashlib.sha1(self._rom + _ajon_tiiviste(alku.__code__.co_filename)).hexdigest()
        return ALUT / f"{alku.__name__}-{self._polku.stem}-{tiiviste}"

    def tilanne(self):
        return (f"ruutu {self.ruutu}, GameState ${self.lue('GameState'):02X}, "
                f"huone ${self.lue('RoomPointer'):04X}, energia {self.lue('Energy')}")

    # --- muisti ---

    def osoite(self, paikka):
        return self.symbolit[paikka] if isinstance(paikka, str) else paikka

    def _kohta(self, paikka, tavuja):
        self._tarkista()
        osoite = self.osoite(paikka)
        pankki, siirto = osoite >> 16, osoite & 0xFFFF
        if pankki in (0x7E, 0x7F):
            muisti, kohta = self._muistit[MUISTI_WRAM], osoite - 0x7E0000
        elif siirto < 0x2000 and pankki & 0x7F < 0x40:
            muisti, kohta = self._muistit[MUISTI_WRAM], siirto
        elif pankki == 0x70 and siirto < 0x2000:
            muisti, kohta = self._muistit[MUISTI_SRAM], siirto
        else:
            raise ValueError(f"${osoite:06X} ei ole RAMia")
        if kohta + tavuja > len(muisti):
            raise ValueError(f"${osoite:06X} + {tavuja} menee muistin yli")
        return muisti, kohta

    def lue(self, paikka, tavuja=2):
        return int.from_bytes(self.lue_tavut(paikka, tavuja), "little")

    def lue_tavut(self, paikka, tavuja):
        muisti, kohta = self._kohta(paikka, tavuja)
        return bytes(muisti[kohta:kohta + tavuja])

    def kirjoita(self, paikka, arvo, tavuja=2):
        self.kirjoita_tavut(paikka, arvo.to_bytes(tavuja, "little"))

    def kirjoita_tavut(self, paikka, tavut):
        muisti, kohta = self._kohta(paikka, len(tavut))
        muisti[kohta:kohta + len(tavut)] = tavut

    def vram(self):
        self._tarkista()
        return bytes(self._muistit[MUISTI_VRAM])

    def kirjoita_vram(self, kohta, tavut):
        """Ydin voi piirtää vanhaa kuvaa, kunnes tila ladataan: kutsu ennen kuvaa tallenna() ja lataa()."""
        self._tarkista()
        self._muistit[MUISTI_VRAM][kohta:kohta + len(tavut)] = tavut

    def sram(self):
        """Pelin tallennukset."""
        self._tarkista()
        return bytes(self._muistit[MUISTI_SRAM])

    # --- tilat ja kuvat ---

    def tallenna(self):
        """Palauttaa tilatallennuksen. Se käy vain samalla ROMilla."""
        self._tarkista()
        puskuri = C.create_string_buffer(self.ydin.lib.retro_serialize_size())
        if not self.ydin.lib.retro_serialize(puskuri, len(puskuri)):
            raise RuntimeError("Tilan tallennus epäonnistui")
        return puskuri.raw

    def lataa(self, tila):
        self._tarkista()
        if not self.ydin.lib.retro_unserialize(tila, len(tila)):
            raise RuntimeError("Tilan lataus epäonnistui")

    def kuva(self, polku=None):
        """Nykyinen tilanne Pillow-kuvana. Jos polku on annettu, tallentaa sen myös tiedostoon.

        Kuva on seuraava ruutu samoilla napeilla. Peli palautetaan sen jälkeen, joten kuva ei vaikuta sen kulkuun."""
        self._tarkista()
        if not self.ruutu:
            raise RuntimeError("Yhtään ruutua ei ole vielä ajettu")
        tila = self.tallenna()
        self.ydin.kuva, self.ydin.piirra = None, True
        try:
            self.ydin.lib.retro_run()
        finally:
            self.ydin.piirra = False
            self.lataa(tila)
        if not self.ydin.kuva:
            raise RuntimeError("Ydin ei piirtänyt ruutua")
        data, leveys, korkeus, rivi = self.ydin.kuva
        kuva = Image.frombytes("RGB", (leveys, korkeus), data, "raw", "BGR;16", rivi)
        if polku:
            kuva.save(polku)
        return kuva


def _komentorivi():
    import argparse
    parseri = argparse.ArgumentParser(description="Käynnistää modin ilman ikkunaa ja tallentaa kuvakaappauksen.")
    parseri.add_argument("kuva", help="PNG-tiedosto väliaikaiskansioon, ei repoon")
    parseri.add_argument("--missa", choices=("alku", "valikko", "asetukset", "peli"), default="peli")
    parseri.add_argument("--ruutuja", type=int, default=300, help="ajettavat ruudut ennen kuvaa (oletus 300)")
    valinnat = parseri.parse_args()
    peli = Peli()
    if valinnat.missa == "valikko":
        peli.aja_pelitilaan(4, hakkaa=("start",))
    elif valinnat.missa == "asetukset":
        peli.asetusvalikkoon()
    elif valinnat.missa == "peli":
        peli.aloita_peli()
    peli.aja(valinnat.ruutuja)
    peli.kuva(valinnat.kuva)
    print(f"{valinnat.kuva}: {peli.tilanne()}")


if __name__ == "__main__":
    _komentorivi()
