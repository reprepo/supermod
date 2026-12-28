"""Koko kierros yhtenä pelinä valikosta tuloksiin, NORMAL ja HARD: kaikki pomot ja välihuoneet, kolme vihjettä, salainen ovi,
Varjo-Samus ja Mother Brain. Lisäksi kierros, jolta yksi vihje jää löytymättä, ja reset kesken varjotaistelun.

Kierros on jaettu vaiheisiin. Vaihe jatkaa tarkasti siitä, mihin edellinen jäi, ja sen loppu tallennetaan kuten muutkin alkutilat.
Muistiin kirjoitetaan vain pomojen kaatamiseksi, sekä kierroksen alussa vihjeiden ja puuttuvien kykyjen arvonnan tulos, jotta kulku
ei riipu satunnaisluvuista. Vihjeet haetaan pelkillä napeilla ja niillä kyvyillä, jotka eivät voi puuttua."""
import unittest

from ajuri import Peli
from huoneapu import PELAAMINEN, kavele_oikealle, vali_ovi_y
from kierros import (AMMUKSET, CROCOMIRE, HI_JUMP, KRAID, MOTHER_BRAIN, PLASMA, POMOT, UUSI_KYKY, VALINNAT, VALINNAT_HARD, VARIA,
                     huone, kaada, kello, kierros_valikosta, kokonaisaika, kulje, odota_ohjaus, pomoajat, pomon_huone, poistu,
                     valitse)
from test_puku import KAYTOSSA, aseta, tallessa
from test_v2_kierros import kaada_vaikea_crocomire
from test_valikko import tulosrivi
from test_varjotaistelu import ammu_varjo
from valiapu import Ohjain, pahimmat_kyvyt
from valireitit import REITIT
from varjoapu import PEILI, VALMIS, Varjotaistelu

VIHJEET = {0: {2: 3, 5: 1, 8: 2}, 1: {1: 2, 4: 3, 7: 1}}        # vaikeus -> välihuone -> paikka 1-3
PUUTTUVAT = {KRAID: HI_JUMP, CROCOMIRE: VARIA, 7: PLASMA}       # kun Samus menee välihuoneeseen, jossa on voitettu näin monta
LOYDETYT = ("BR_Vihjeita", "BR_VihjeLoydetyt", "BR_Reitti")
ENNATYKSET = 0x701400                                           # !TGE_Lohko1


def sanat(peli, nimi, arvot=None):
    alku = peli.osoite(nimi)
    if arvot is None:
        return [peli.lue(alku + 2 * k) for k in range(3)]
    for k, arvo in enumerate(arvot):
        peli.kirjoita(alku + 2 * k, arvo)


class Jatkaja(Ohjain):
    """Samus kesken kierroksen: kyvyt ja paikka ovat ne, jotka hänellä jo on, ja vihjeitä voi olla löydetty ennenkin."""

    def __init__(self, peli, n, paikka=0):
        self.peli, self.n, self.paikka, self.kuvat, self.alku = peli, n, paikka, None, peli.ruutu
        self.vihjeita = peli.lue("BR_Vihjeita")

    @property
    def loytyi(self):
        return self.lue("BR_Vihjeita") > self.vihjeita


def vihjeita_oikein(peli):
    """Arvonnan tulos: kolme eri huonetta, ja yksi helppo, yksi perustekniikka ja yksi vaikea paikka."""
    huoneet = sanat(peli, "BR_VihjeHuoneet")
    return len(set(huoneet)) == 3 and set(huoneet) <= set(range(1, 9)) and sorted(sanat(peli, "BR_VihjePaikat")) == [0, 1, 2]


def hae_vihje(peli, n, paikka):
    """Samus hakee vihjeen niillä kyvyillä, jotka hänellä on joka kierroksella: muut on otettu pois kuin taukovalikossa."""
    omat = {nimi: peli.lue(nimi) for nimi in ("EquippedItems", "EquippedBeams", "Missiles", "BR_ViestiNahty")}
    esineet, sateet = pahimmat_kyvyt(n)
    for nimi, arvo in (("EquippedItems", omat["EquippedItems"] & esineet), ("EquippedBeams", omat["EquippedBeams"] & sateet),
                       ("Missiles", 0), ("BR_ViestiNahty", n + 1)):
        peli.kirjoita(nimi, arvo)
    s = Jatkaja(peli, n, paikka)
    REITIT[n, paikka](s)
    assert s.loytyi, s.tilanne()
    for nimi, arvo in omat.items():
        peli.kirjoita(nimi, arvo)


def valihuoneen_lapi(peli, n, vihje=True):
    """Valinta, mahdollinen vihje ja oikeasta ovesta seuraavan pomon luo."""
    assert peli.lue("RoomPointer") == huone(peli, f"Huone_Vali_{n}"), peli.tilanne()
    vaikea = peli.lue("BR_Vaikea")
    aika = kello(peli)
    assert peli.lue("BR_Valinta") == int(n in (VALINNAT_HARD if vaikea else VALINNAT)), n
    if peli.lue("BR_Valinta"):
        puuttuu = peli.lue("BR_PuuttuuEsineet") or peli.lue("BR_PuuttuuSateet")
        valitse(peli, UUSI_KYKY if puuttuu else AMMUKSET)
    paikka = VIHJEET[vaikea].get(n)
    assert peli.lue("BR_VihjePaikka") == (paikka - 1 if paikka else 0xFFFF)
    if paikka and vihje:
        hae_vihje(peli, n, paikka)
    assert kulje(peli, "oikea", 2400), f"välihuone {n}: {peli.tilanne()}"
    assert peli.lue("RoomPointer") == pomon_huone(peli, n)
    assert kello(peli) <= (aika[0], aika[1] + 1, 60), "kello ei käy välihuoneessa"


def pomon_yli(peli, numero):
    """Pomo ja matka seuraavaan välihuoneeseen."""
    vaikea = peli.lue("BR_Vaikea")
    assert (peli.lue("BR_Pomo"), peli.lue("BR_KelloKay")) == (numero, 1)
    if numero == CROCOMIRE and vaikea:
        kaada_vaikea_crocomire(peli)
    else:
        kaada(peli, numero)
    peli.kirjoita("BR_ArvontaLukko", PUUTTUVAT.get(numero + 1, 0))
    assert poistu(peli, numero), peli.tilanne()
    assert (peli.lue("BR_Pomo"), peli.lue("BR_KelloKay"), peli.lue("BR_Vaikea")) == (numero + 1, 0, vaikea)


def valikosta(peli, vaikea):
    """Valitsee asetusvalikosta BOSS RUSHin ja sen vaikeuden."""
    if not vaikea:
        return kierros_valikosta(peli)
    peli.asetusvalikkoon()
    peli.aja(8)
    peli.paina("alas")
    peli.paina("oikea")
    peli.paina("a")
    peli.aja_pelitilaan(PELAAMINEN)
    odota_ohjaus(peli)


def vaihe_1(peli, vaikea):
    """Valikosta kolmen pomon yli välihuoneeseen 3."""
    valikosta(peli, vaikea)
    assert (peli.lue("BR_Tila"), peli.lue("BR_Vaikea"), peli.lue("BR_Pomo")) == (1, vaikea, 0)
    assert vihjeita_oikein(peli)
    assert [peli.lue(nimi) for nimi in LOYDETYT] == [0] * 3
    sanat(peli, "BR_VihjeHuoneet", VIHJEET[vaikea])
    sanat(peli, "BR_VihjePaikat", [paikka - 1 for paikka in VIHJEET[vaikea].values()])
    assert kulje(peli, "oikea")
    pomon_yli(peli, 0)
    for n in (1, 2):
        valihuoneen_lapi(peli, n)
        pomon_yli(peli, n)


def vaihe_2(peli, vaikea):
    """Välihuoneesta 3 välihuoneeseen 6."""
    peli.alkuun(VAIHEET[vaikea][0])
    for n in (3, 4, 5):
        valihuoneen_lapi(peli, n)
        pomon_yli(peli, n)
    assert peli.lue("BR_Reitti") == 0, "reitti aukeaa vasta kolmannesta vihjeestä"


def vaihe_3(peli, vaikea):
    """Välihuoneesta 6 viimeiseen käytävään."""
    peli.alkuun(VAIHEET[vaikea][1])
    for n in (6, 7, 8):
        valihuoneen_lapi(peli, n)
        pomon_yli(peli, n)
    assert (peli.lue("BR_Vihjeita"), peli.lue("BR_Reitti"), peli.lue("BR_VihjeLoydetyt")) == (3, 1, 7)


def vaihe_4(peli, vaikea):
    """Käytävän lattian läpi salaiselle ovelle ja Varjo-Samuksen eteen."""
    peli.alkuun(VAIHEET[vaikea][2])
    if peli.lue("BR_Valinta"):
        valitse(peli, AMMUKSET)
    peli.kirjoita("BR_ViestiNahty", MOTHER_BRAIN + 1)
    s = Jatkaja(peli, 9)
    kavele_oikealle(peli, 80 * 16)
    s.aja(60)
    for _ in range(2):
        s.x_kohtaan(84 * 16 + 8)
        s.putoa(enintaan=300)
    s.kunnes(lambda: s.y > 24 * 16 and s.maassa, "vasen", enintaan=200)
    for ruutu in range(400):                                    # hypyt veisivät takaisin tasoille
        if peli.lue("GameState") != PELAAMINEN:
            break
        s.aja(1, "oikea", *(("x",) if ruutu % 10 < 3 else ()))
    peli.aja_pelitilaan(PELAAMINEN, enintaan=600)
    assert peli.lue("RoomPointer") == huone(peli, "Huone_Varjo"), peli.tilanne()
    Varjotaistelu(peli=peli).odota(PEILI)


def vaihe_5(peli, vaikea):
    """Voitto Varjo-Samuksesta ja ovi Mother Brainin luo."""
    peli.alkuun(VAIHEET[vaikea][3])
    aika = kello(peli)
    taistelu = Varjotaistelu(peli=peli)
    taistelu.kunto = 100
    peli.kirjoita("SamusInvincibilityTimer", 60000)
    ammu_varjo(taistelu)
    taistelu.odota(VALMIS)
    assert (peli.lue("VS_Voitettu"), kello(peli)) == (1, aika)
    assert tallessa(peli) == (KAYTOSSA, KAYTOSSA), "ensimmäinen voitto antaa puvun"
    assert kulje(peli, "oikea")
    assert peli.lue("RoomPointer") == pomon_huone(peli, MOTHER_BRAIN)
    assert (peli.lue("BR_Pomo"), peli.lue("BR_KelloKay"), peli.lue("BR_Vaikea")) == (MOTHER_BRAIN, 1, vaikea)


def tee_vaihe(vaihe, vaikea):
    def alku(peli):
        vaihe(peli, vaikea)
    alku.__name__ = f"koko{vaihe.__name__}_{'hard' if vaikea else 'normal'}"      # tallennuksen nimi
    return alku


VAIHEET = {vaikea: [tee_vaihe(vaihe, vaikea) for vaihe in (vaihe_1, vaihe_2, vaihe_3, vaihe_4, vaihe_5)] for vaikea in (0, 1)}


def vaiheen_loppu(vaikea, numero):
    peli = Peli()
    peli.alkuun(VAIHEET[vaikea][numero - 1])
    return peli


class Kierros(unittest.TestCase):
    """Vaiheet 1-5 tarkistavat itsensä matkalla. Tulokset jatkaa niistä kierroksen loppuun."""

    def tulokset(self, vaikea):
        peli = vaiheen_loppu(vaikea, 5)
        kaada(peli, MOTHER_BRAIN)
        self.assertEqual((peli.lue("BR_Valmis"), peli.lue("BR_KelloKay")), (1, 0))
        self.assertTrue(poistu(peli, MOTHER_BRAIN), peli.tilanne())
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Tulos"))
        ajat = pomoajat(peli)
        self.assertEqual(len([aika for aika in ajat if aika > 0]), len(POMOT), ajat)
        self.assertEqual(sum(ajat), kokonaisaika(peli))
        kavele_oikealle(peli, 0x78)                             # valo ja tulokset tulevat huoneen keskellä
        peli.aja_kunnes(lambda: "PRESS START" in tulosrivi(peli, 19), 900)
        self.assertIn("HARD CLEAR" if vaikea else "CLEAR TIME", tulosrivi(peli, 6))
        minuutit, sekunnit, _ = kello(peli)
        self.assertIn(f"{minuutit}:{sekunnit:02}.", tulosrivi(peli, 6))
        peli.paina("start")
        peli.aja_pelitilaan(1)
        self.assertEqual(peli.lue("BR_Tila"), 0)
        self.assertEqual(tallessa(peli), (KAYTOSSA, KAYTOSSA))


for _vaikea, _nimi in enumerate(("normal", "hard")):
    for _numero in range(1, 6):
        setattr(Kierros, f"test_{_nimi}_vaihe_{_numero}", lambda self, v=_vaikea, n=_numero: vaiheen_loppu(v, n))
    setattr(Kierros, f"test_{_nimi}_vaihe_6_tulokset", lambda self, v=_vaikea: self.tulokset(v))


class YksiVihjePuuttuu(unittest.TestCase):
    def test_reitti_pysyy_kiinni_ja_ovi_vie_mother_brainiin(self):
        """NORMAL-kierroksen huoneen 8 vihje jää hakematta."""
        peli = vaiheen_loppu(0, 2)
        self.assertEqual(peli.lue("BR_Vihjeita"), 2)
        for n in (6, 7, 8):
            valihuoneen_lapi(peli, n, vihje=False)
            pomon_yli(peli, n)
        self.assertEqual((peli.lue("BR_Vihjeita"), peli.lue("BR_Reitti")), (2, 0))
        s = Jatkaja(peli, 9)
        peli.kirjoita("BR_ViestiNahty", MOTHER_BRAIN + 1)
        kavele_oikealle(peli, 84 * 16 + 8)
        s.aja(90)
        self.assertEqual((s.y, peli.lue("Layer1YPosition")), (vali_ovi_y(9), 0), "lattia kestää")
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, MOTHER_BRAIN))
        self.assertEqual(peli.lue("BR_KelloKay"), 1)


class Reset(unittest.TestCase):
    def reset(self, vaikea):
        """Konsolin resetistä muistiin jää vanha sisältö, ja vain peli itse voi nollata sen."""
        peli = vaiheen_loppu(vaikea, 4)
        taistelu = Varjotaistelu(peli=peli)
        taistelu.kunto = 100
        aseta(peli, KAYTOSSA)
        for k in range(0x180):                                  # mitä tahansa: tallennukset eivät saa muuttua
            peli.kirjoita(ENNATYKSET + k, k * 7 & 0xFF, 1)
        ennen = peli.sram()
        self.assertEqual(peli.lue("BR_Reitti"), 1)
        peli.ydin.lib.retro_reset()
        peli.aja(5)
        self.assertEqual(peli.sram(), ennen)
        kierros_valikosta(peli)
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Aloitus"))
        self.assertEqual([peli.lue(nimi) for nimi in LOYDETYT], [0] * 3)
        self.assertTrue(vihjeita_oikein(peli))
        self.assertEqual((peli.lue("BR_Pomo"), kello(peli), sum(pomoajat(peli))), (0, (0, 0, 0), 0))
        self.assertEqual([peli.lue(peli.osoite("VS_AseVahinko") + 2 * k) for k in range(4)], [0] * 4)
        self.assertEqual(peli.sram(), ennen, "puku ja ennätykset säilyvät")
        self.assertEqual(peli.lue("Puku_Paalla"), 1)
        peli.kirjoita("BR_Pomo", MOTHER_BRAIN)
        taistelu.tule_huoneeseen()
        taistelu.odota(PEILI)
        self.assertEqual((taistelu.kunto, peli.lue("VS_Voitettu")), (10000, 0), "varjotaistelu alkaa alusta")

    def test_normal(self):
        self.reset(0)

    def test_hard(self):
        self.reset(1)


if __name__ == "__main__":
    unittest.main()
