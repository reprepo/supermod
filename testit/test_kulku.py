"""Boss rushin kulku: ovien kohteet, kyvyt, energian ja ammusten säilyminen, kuolema ja tavallinen peli."""
import unittest

from ajuri import Peli, rakenna
from kierros import (AMMUKSET, ARVONNAT, ASEITA, CROCOMIRE, DRAYGON, GOLDEN_TORIZO, GRAPPLE, HI_JUMP, ICE, KRAID, KYVYT,
                     MOTHER_BRAIN, PLASMA, POMOT, SPACE_JUMP, SPORE_SPAWN, TILA, UUSI_KYKY, VALINNAT, VARIA, aloita_kierros,
                     ammu_kunnes, ceresiin, huone, kaada, kokonaisaika, kulje, mene_ovesta, merkitse_puuttuviksi, odota_funktiota,
                     odota_ohjaus, pakon_merkit, poistu, pomoajat, pomon_aseet, pomon_huone, pomon_kyvyt, siirra,
                     taustan_vinous, tila, valikosta_ceresiin, valitse)
from pudotukset import Seuranta, pudotukset

ALKUTILA = {"Energy": 1499, "MaxEnergy": 1499, "ReserveEnergy": 400, "MaxReserveEnergy": 400,
            "Missiles": 230, "MaxMissiles": 230, "SuperMissiles": 0, "MaxSuperMissiles": 0,
            "PowerBombs": 0, "MaxPowerBombs": 0}
# Tunnistettavat arvot: täyttö tai nollaus näkyisi heti.
KULUTETTU = {"Energy": 1234, "ReserveEnergy": 123, "Missiles": 101, "SuperMissiles": 22, "PowerBombs": 13}


def kulutettu(numero):
    """Kulutetut määrät pomon luona. Ase, jota ei vielä ole, on nollassa."""
    return {nimi: arvo if pomon_aseet(numero).get(nimi, arvo) else 0 for nimi, arvo in KULUTETTU.items()}


def pomon_tila(numero):
    return ALKUTILA | pomon_aseet(numero) | kulutettu(numero)


def hudin_aseet(peli):
    """Mitkä aseet näkyvät HUDissa: kuvake piirtyy tyhjän laatan päälle, ja sen alla on kaksi numeroa."""
    vram = peli.vram()
    laatta = lambda siirto: int.from_bytes(vram[0xB040 + siirto:0xB042 + siirto], "little") & 0x3FF
    return {nimi: laatta(kuvake) != 0x0F and laatta(numerot) != 0x0F
            for nimi, kuvake, numerot in (("SuperMissiles", 0x1C, 0x9C), ("PowerBombs", 0x22, 0xA2))}


def valittavat(peli):
    """Mitkä HUDin kohdat valintanappi käy läpi yhdellä kierroksella."""
    kohdat = []
    for _ in range(7):
        peli.paina("select", pohjassa=2, jalkeen=3)
        kohdat.append(peli.lue("SelectedHUDItem"))
        if kohdat[-1] == 0:
            return kohdat
    raise AssertionError(kohdat)


class Pomot(unittest.TestCase):
    """Jokainen pomo erikseen: ovi sen huoneeseen, voitto ja matka seuraavan huoneen ovelle."""

    def kulje_pomon_yli(self, numero):
        puuttuu = {CROCOMIRE: (VARIA,), GOLDEN_TORIZO: (PLASMA,)}.get(numero, ())
        arvotaan = {SPORE_SPAWN: HI_JUMP, KRAID: ICE, DRAYGON: SPACE_JUMP}.get(numero)
        peli = aloita_kierros(numero)
        merkitse_puuttuviksi(peli, *puuttuu)
        for nimi, arvo in kulutettu(numero).items():
            peli.kirjoita(nimi, arvo)
        self.assertEqual(peli.lue("BR_KelloKay"), 0)
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero))
        self.assertEqual(tila(peli), pomon_tila(numero))
        self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(numero, puuttuu))
        self.assertEqual(peli.lue("PoseXDirection", 1), 4 if numero == MOTHER_BRAIN else 8)
        self.assertEqual(peli.lue("BR_KelloKay"), 1)

        seuranta = Seuranta(peli, numero)
        kaada(peli, numero)
        self.assertEqual(peli.lue("BR_Pomo"), numero + 1)
        self.assertEqual(peli.lue("BR_Valmis"), int(numero == MOTHER_BRAIN))
        self.assertEqual(peli.lue("BR_KelloKay"), int(numero != MOTHER_BRAIN))
        self.assertEqual(pakon_merkit(peli), set(), "pako ei saa alkaa")
        self.tarkista_pudotukset(seuranta)
        for nimi in ("SuperMissiles", "PowerBombs"):
            peli.kirjoita(nimi, kulutettu(numero)[nimi])
        peli.kirjoita("BR_ArvontaLukko", arvotaan or 0)
        self.assertTrue(poistu(peli, numero), peli.tilanne())
        self.assertEqual(taustan_vinous(peli), [0, 0])
        self.assertEqual(peli.lue("BR_KelloKay"), 0)
        ajat = pomoajat(peli)
        self.assertGreater(ajat[numero], 0)
        self.assertEqual(ajat[numero], kokonaisaika(peli), "koko aika kuuluu tälle pomolle, myös matka ovelle")
        self.assertEqual(sum(ajat), ajat[numero])
        self.assertIn(peli.lue("SamusXPosition"), range(0x20, 0x31), "Samus on vasemman oven sisäpuolella")
        self.assertEqual(peli.lue("SamusYPosition"), 0x8B)
        self.assertEqual(peli.lue("PoseXDirection", 1), 8, "Samus katsoo oikealle, pois suljetusta ovesta")
        if numero == MOTHER_BRAIN:
            self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Tulos"))
            return
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Halli"))
        puuttuu += (arvotaan,) if arvotaan else ()
        self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(numero + 1, puuttuu))
        self.assertEqual(peli.lue("BR_Valinta"), int(numero + 1 in VALINNAT))
        self.tarkista_aseet_hallissa(peli, numero)
        if numero + 1 in VALINNAT:
            if puuttuu:
                self.assertEqual(peli.lue("BR_ValintaKyky"), puuttuu[0])
                valitse(peli, UUSI_KYKY)
                self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(numero + 1))
            else:
                self.assertIn(peli.lue("BR_ValintaKyky"), ARVONNAT[GOLDEN_TORIZO], "yksi myöhempi kyky etuajassa")
                valitse(peli, AMMUKSET)

        for nimi, arvo in kulutettu(numero + 1).items():
            peli.kirjoita(nimi, arvo)
        self.assertEqual(peli.lue("BR_ViestiNahty"), numero + 1)
        self.assertFalse(kulje(peli, "vasen", 150), "hallin vasen ovi ei saa aueta")
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("BR_ViestiNahty"), numero + 2, "halli kertoo uudet kyvyt")
        if numero + 1 == MOTHER_BRAIN:
            self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Kaytava"))
            self.assertEqual(peli.lue("BR_KelloKay"), 0)
            self.assertFalse(kulje(peli, "vasen", 150))
            self.assertTrue(kulje(peli, "oikea", 1500))
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, numero + 1))
        self.assertEqual(peli.lue("BR_KelloKay"), 1)
        self.assertEqual(tila(peli), pomon_tila(numero + 1))

    def tarkista_pudotukset(self, seuranta):
        """Kuollut pomo ei pudota mitään, vaikka energiaa ja ohjuksia puuttuu."""
        peli = seuranta.peli
        for nimi, arvo in (("Energy", 1000), ("Missiles", 100)):
            peli.kirjoita(nimi, arvo)
        peli.aja(500)                                   # pudotus katoaa itsestään 400 ruudussa
        seuranta.lopeta()
        self.assertTrue(seuranta.oli_kuollut)
        self.assertEqual(seuranta.kuolleena, 0)
        self.assertEqual(pudotukset(peli), set(), "huoneeseen ei jää kerättävää")

    def tarkista_aseet_hallissa(self, peli, numero):
        """Uusi ase on täynnä, vanha ei ole täyttynyt, ja se, jota ei vielä ole, puuttuu kokonaan."""
        ennen, nyt = pomon_aseet(numero), pomon_aseet(numero + 1)
        for nimi in ("SuperMissiles", "PowerBombs"):
            with self.subTest(ase=nimi):
                self.assertEqual(peli.lue("Max" + nimi), nyt[nimi])
                if ennen[nimi]:                                # taistelun pudotuksista voi tulla muutama lisää
                    self.assertIn(peli.lue(nimi), range(KULUTETTU[nimi], ASEITA))
                else:
                    self.assertEqual(peli.lue(nimi), nyt[nimi])
        if numero + 1 <= KRAID:                                # myöhemmin alkaneella kierroksella vanhat kuvakkeet puuttuvat
            peli.aja(2)
            self.assertEqual(hudin_aseet(peli), {nimi: nyt[nimi] > 0 for nimi in ("SuperMissiles", "PowerBombs")})
            self.assertEqual(valittavat(peli), [1, 2, 0] if numero + 1 == KRAID else [1, 0])
        elif numero + 1 == CROCOMIRE:
            peli.aja(2)
            self.assertTrue(hudin_aseet(peli)["PowerBombs"])
            self.assertEqual(valittavat(peli), [1, 2, 3, 0])


for _numero, (_nimi, *_) in enumerate(POMOT):
    setattr(Pomot, f"test_{_numero + 1:02}_{_nimi}", lambda self, numero=_numero: self.kulje_pomon_yli(numero))


class Kierros(unittest.TestCase):
    def test_alkutila(self):
        peli = aloita_kierros()
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Aloitus"))
        self.assertEqual(tila(peli), ALKUTILA)
        self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(0))
        self.assertEqual(hudin_aseet(peli), {"SuperMissiles": False, "PowerBombs": False})
        self.assertEqual(valittavat(peli), [1, 0])

    def test_viesti_kertoo_uudet_kyvyt_kerran(self):
        odotetut = (["MORPHING BALL", "BOMB"], ["CHARGE BEAM"], ["HI-JUMP BOOTS", "SPAZER", "SUPER MISSILE"],
                    ["VARIA SUIT", "SPEED BOOSTER", "ICE BEAM", "WAVE BEAM", "POWER BOMB"], ["GRAPPLING BEAM"], ["GRAVITY SUIT"], [],
                    ["SPACE JUMP", "SPRING BALL", "PLASMA BEAM"], ["SCREW ATTACK"], ["X-RAY SCOPE", "SPAZER"])
        peli = aloita_kierros()
        alku = peli.tallenna()
        for numero, nimet in enumerate(odotetut):
            with self.subTest(pomo=POMOT[numero][0]):
                peli.lataa(alku)
                peli.kirjoita("BR_Pomo", numero)
                peli.kirjoita("BR_SpazerUusi", int(numero == MOTHER_BRAIN))     # tämän ovi asettaisi: test_valinta.MotherBraininSpazer
                peli.kirjoita_tavut("MessageBoxTilemap", bytes(0x180))
                peli.aja(5)                                    # HUDin pomonumero vaihtuu
                ennen = peli.vram()[0xB000:0xB800]
                peli.aja(60, "oikea")
                self.assertEqual(peli.lue("BR_ViestiNahty"), numero + 1)
                self.assertEqual(self.viestin_rivit(peli), nimet)
                if nimet:
                    self.tarkista_reunat(peli, len(nimet))
                    self.tarkista_keskitys(peli)
                paikka = peli.lue("SamusXPosition")
                peli.aja(60, "oikea")                          # pohjassa oleva nappi ei sulje viestiä
                if nimet:
                    self.assertEqual(peli.lue("SamusXPosition"), paikka)
                peli.paina("a")
                peli.aja(90)
                self.assertEqual(peli.vram()[0xB000:0xB800], ennen, "HUD ja kerros 3 palautuvat")
                peli.kirjoita_tavut("MessageBoxTilemap", bytes(0x180))
                peli.aja(20, "oikea")
                self.assertEqual(self.viestin_rivit(peli), [], "viesti tulee vain kerran")

    def test_viesti_ei_pysayta_pelia_tauon_haivytykseen(self):
        peli = aloita_kierros()
        siirra(peli, 0x9C, 0xBB)
        while peli.lue("GameState") == 8:
            peli.aja(1, "oikea", "start")
        self.assertEqual(peli.lue("BR_ViestiNahty"), 0)
        peli.aja_kunnes(lambda: peli.lue("GameState") == 0x0F, 200, "oikea")
        self.assertEqual(peli.lue("BR_ViestiNahty"), 0)
        peli.aja(60)
        peli.paina("start", pohjassa=12)
        peli.aja_pelitilaan(8)
        peli.aja(60, "oikea")
        self.assertEqual(peli.lue("BR_ViestiNahty"), 1, "viesti tulee tauon jälkeen")

    def test_shinespark_loppuu_oveen_kun_samus_kaannetaan(self):
        """Käytävästä Mother Brainin huoneeseen tullaan eri suunnasta, joten Samus asetetaan seisomaan."""
        peli = aloita_kierros(MOTHER_BRAIN)
        peli.kirjoita("BR_PaikkaX", 0x30)
        peli.kirjoita("BR_PaikkaY", 0x8B)
        mene_ovesta(peli, "Ovi_HuoneKaytava")
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Kaytava"))
        siirra(peli, 0x3A0, 0x8B, askel=8)
        for _ in range(3):
            peli.paina("x", jalkeen=20)                        # ovi auki
        siirra(peli, 0x40, 0x8B, askel=8)
        puku = peli.lue_tavut(peli.osoite("Palettes") + 0x180, 32)
        while peli.lue("SamusBoostTimer") < 0x400:
            peli.aja(1, "oikea", "b")
        peli.paina("alas", pohjassa=6, jalkeen=10)
        peli.aja(8, "ylos")
        peli.aja(4)
        peli.aja(3, "a")
        kasittelija = huone(peli, "SamusMovementHandler_HorizontalShinespark")
        peli.aja(40, "oikea", "a")
        self.assertEqual(peli.lue("MovementHandler"), kasittelija)
        peli.aja_pelitilaan(9, enintaan=400)
        self.assertEqual(peli.lue("MovementHandler"), kasittelija)
        peli.aja_pelitilaan(8)
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, MOTHER_BRAIN))
        energia, paikka = peli.lue("Energy"), peli.lue("SamusXPosition")
        peli.aja(30)
        self.assertEqual((peli.lue("Energy"), peli.lue("SamusXPosition")), (energia, paikka))
        self.assertEqual(peli.lue_tavut(peli.osoite("Palettes") + 0x180, 32), puku, "puvun omat värit palaavat")
        peli.aja(20, "vasen")
        self.assertLess(peli.lue("SamusXPosition"), paikka, "Samus tottelee heti")

    def tarkista_reunat(self, peli, nimia):
        """Ruudun ylä- ja alareuna ovat näyttömuistissa heti nimien ylä- ja alapuolella."""
        alku = 0xB000 + 2 * (0x1C0 if nimia < 3 else 0x1A0 if nimia < 5 else 0x180)
        vram = peli.vram()
        yla, ala = (vram[alku + 0x40 * rivi:alku + 0x40 * (rivi + 1)] for rivi in (0, nimia + 1))
        self.assertGreater(len(set(yla[::2])), 1, "rivillä on muutakin kuin tyhjää")
        self.assertEqual(ala, yla)

    def tarkista_keskitys(self, peli):
        """Jokainen nimi on ruudun sarakkeiden 6-24 keskellä, parillinen pituus puoli laattaa vasemmalla."""
        for rivi in self.viestin_merkit(peli):
            if rivi.strip():
                vasen, oikea = len(rivi) - len(rivi.lstrip()) - 6, 25 - len(rivi.rstrip())
                self.assertIn(oikea - vasen, (0, 1), rivi)

    @staticmethod
    def viestin_merkit(peli):
        laatat = peli.lue_tavut("MessageBoxTilemap", 0x180)[::2]
        merkit = "".join("-" if x == 0xCF else chr(x - 0xE0 + 65) if 0xE0 <= x < 0xFA else " " for x in laatat)
        return [merkit[i:i + 32] for i in range(0, len(merkit), 32)]

    def viestin_rivit(self, peli):
        return [rivi.strip() for rivi in self.viestin_merkit(peli) if rivi.strip()]

    def test_pomoa_ei_voi_jattaa_kesken(self):
        peli = aloita_kierros(KRAID)
        kulje(peli, "oikea")
        self.assertFalse(kulje(peli, "vasen", 200))

    def test_samus_ei_jaa_sulkeutuvan_oven_sisaan(self):
        """Bomb Torizon ovesta tullaan hypyssä ja käännytään heti takaisin: ilmasta mahtuu avoimeen oviaukkoon."""
        peli = aloita_kierros()
        alku = peli.tallenna()
        for viive in (8, 16, 24, 32):
            with self.subTest(viive=viive):
                peli.lataa(alku)
                peli.aja(viive)
                self.assertTrue(kulje(peli, "oikea"))
                peli.aja(120, "vasen")
                ovella = peli.lue("SamusXPosition")
                peli.aja(40, "oikea")
                self.assertGreater(peli.lue("SamusXPosition"), ovella + 16)

    def test_sininen_ovi_pysyy_kiinni_taistelun_ajan(self):
        """Ovesta ei pääse ennen voittoa, joten sen ei pidä näyttääkään avoimelta."""
        for numero, x, y, napit in ((SPORE_SPAWN, 6, 46, ("alas",)), (GOLDEN_TORIZO, 1, 6, ("vasen",)),
                                    (MOTHER_BRAIN, 62, 6, ("oikea",))):
            with self.subTest(POMOT[numero][0]):
                peli = aloita_kierros(numero)
                while peli.lue("RoomPointer") != pomon_huone(peli, numero):
                    self.assertTrue(kulje(peli, "oikea", 1500, hyppien=True))
                if numero == SPORE_SPAWN:
                    siirra(peli, 0x80, 0x2A0)
                luukku = peli.osoite("LevelData") + 2 * (y * peli.lue("RoomWidthBlocks") + x)
                peli.aja_kunnes(lambda: peli.lue(luukku) >> 12 == 0xC, 120)     # ovi sulkeutuu Samuksen perässä
                peli.aja(20)
                kiinni, kumahti = peli.lue(luukku), False
                for _ in range(8):                          # hypystä voi ampua alas
                    peli.aja(12, "a")
                    peli.aja(4, *napit)
                    for ruutu in range(34):
                        peli.aja(1, *napit, *(("x",) if ruutu < 4 else ()))
                        kumahti |= 0x57 in peli.lue_tavut("APU_SoundQueueLib2", 16)
                self.assertEqual(peli.lue("BR_Pomo"), numero)
                self.assertEqual(peli.lue(luukku), kiinni)
                self.assertTrue(kumahti, "lukittu ovi vastaa samalla äänellä kuin pelin omat")

    def test_kraidin_oikea_ovi_vie_halliin_ja_pois_kytketty_kyky_pysyy_poissa(self):
        peli = aloita_kierros(KRAID)
        peli.kirjoita("EquippedItems", 0x1004)                 # Hi-Jump pois päältä
        kulje(peli, "oikea")
        kaada(peli, KRAID)
        peli.kirjoita("BR_ArvontaLukko", GRAPPLE)              # puuttuva kyky, joka ei vielä kuulu tähän
        peli.kirjoita("SamusXPosition", 0x1D0)                 # oikean oven viereen
        peli.kirjoita("SamusYPosition", 0x18B)
        peli.aja(120)
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Halli"))
        self.assertEqual(peli.lue("SamusYPosition"), 0x8B)
        self.assertEqual(peli.lue("CollectedItems"), 0x3105)
        self.assertEqual(peli.lue("EquippedItems"), 0x3005)

    def test_golden_torizon_huijaus_ei_anna_varusteita(self):
        """Alkuperäinen peli täyttää kaiken, jos A, B, X ja Y ovat pohjassa huoneeseen tultaessa."""
        tulokset = []
        for boss_rush in (1, 0):
            peli = aloita_kierros(GOLDEN_TORIZO)
            peli.kirjoita("Missiles", 7)
            peli.kirjoita("BR_ViestiNahty", GOLDEN_TORIZO + 1)  # kykyviesti ei pysäytä matkaa
            siirra(peli, 0xD0, 0x8B)
            for _ in range(200):
                if peli.lue("GameState") != 8:
                    break
                peli.aja(1, "oikea", *(("x",) if peli.ruutu % 8 < 4 else ()))
            peli.kirjoita("BR_Tila", boss_rush)
            for _ in range(600):
                if peli.lue("GameState") == 8:
                    break
                peli.aja(1, "a", "b", "x", "y")
            self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, GOLDEN_TORIZO))
            tulokset.append((peli.lue("Missiles"), peli.lue("CollectedItems")))
        self.assertEqual(tulokset[0], (7, POMOT[GOLDEN_TORIZO][1]))
        self.assertNotEqual(tulokset[1], tulokset[0], "huijaus toimii yhä tavallisessa pelissä")

    def test_draygonin_kuolema_vasemman_reunan_takana_ei_jaa_kesken(self):
        peli = aloita_kierros(DRAYGON)
        self.assertTrue(kulje(peli, "oikea"))
        odota_funktiota(peli, "DraygonBody_function", "Function_DraygonBody_FightIntro_Dance")
        peli.kirjoita("DraygonBody_functionTimer", 0x4CE)       # alkutanssin loppuun
        siirra(peli, 0x80, 0x1B0)
        ammu_kunnes(peli, lambda: peli.lue("Enemy_health") == 0)
        self.assertGreaterEqual(peli.lue("Enemy_XPosition"), 0x8000, "kuoli reunan ulkopuolella")
        peli.aja_kunnes(lambda: peli.lue("BR_Pomo") > DRAYGON, 2500)

    def test_rinkat_pudottavat_ohjuksia_vain_kun_ne_ovat_vahissa(self):
        """Mother Brainin lasi vaatii ohjuksia, joten kierros jäisi muuten jumiin."""
        for ohjuksia, boss_rush in ((0, 1), (50, 1), (0, 0)):    # tavallisessa pelissä ne eivät pudota mitään
            peli = aloita_kierros(MOTHER_BRAIN)
            peli.kirjoita("Missiles", ohjuksia)
            kulje(peli, "oikea")
            siirra(peli, 0x300, 0x8B)
            peli.kirjoita("BR_Tila", boss_rush)
            peli.aja(60)
            rinka = next(i for i in range(32) if peli.lue(peli.osoite("Enemy_ID") + 0x40 * i) == huone(peli, "EnemyHeaders_Rinka"))
            pudotus = huone(peli, "EnemyProjectile_EnemyDeathPickup")

            def pudonnut():
                return any(peli.lue(peli.osoite("EnemyProjectile_ID") + i) == pudotus
                           and peli.lue(peli.osoite("EnemyProjectile_Var0") + i) == 8 for i in range(0, 36, 2))

            if ohjuksia or not boss_rush:
                with self.assertRaises(AssertionError):
                    ammu_kunnes(peli, pudonnut, rinka, ohjuksilla=False, enintaan=1500)
            else:
                ammu_kunnes(peli, pudonnut, rinka, ohjuksilla=False, enintaan=1500)

    def test_kuolemasta_kierros_alkaa_alusta(self):
        peli = aloita_kierros(4)
        sram = peli.sram()
        kulje(peli, "oikea")
        for siirto in (0x1C, 0x22):                            # aseiden kuvakkeet HUDissa
            peli.kirjoita(peli.osoite("HUDTilemap") + siirto, 0x3434)
        peli.kirjoita("SelectedHUDItem", 3)
        peli.kirjoita("AutoCancelHUDItemIndex", 3)
        peli.kirjoita("HyperBeam", 0x8000)                     # kuin kuolema Mother Brainin lopussa
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x1A)
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja_pelitilaan(8, hakkaa=("a",))
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Aloitus"))
        self.assertEqual(peli.lue("BR_Tila"), 1)
        self.assertEqual(peli.lue("BR_Pomo"), 0)
        self.assertEqual(peli.lue("HyperBeam"), 0)
        self.assertEqual(peli.lue_tavut("SRAMMirror_Boss", 8), bytes(8))
        self.assertEqual(tila(peli), ALKUTILA)
        self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(0))
        self.assertEqual(peli.sram(), sram, "kierros ei saa koskea tallennuksiin")
        self.assertEqual((peli.lue("SelectedHUDItem"), peli.lue("AutoCancelHUDItemIndex")), (0, 0))
        self.assertEqual(hudin_aseet(peli), {"SuperMissiles": False, "PowerBombs": False})
        self.assertEqual(peli.lue("BR_ViestiNahty"), 0, "alkuviesti näytetään uudestaan")
        odota_ohjaus(peli)
        self.assertEqual(valittavat(peli), [1, 0])
        self.assertEqual((peli.lue("BR_KelloKay"), kokonaisaika(peli)), (0, 0), "kello lähtee vasta ovesta")


class TavallinenPeli(unittest.TestCase):
    SEURATTAVAT = ("GameState", "RoomPointer", "DoorPointer", "SamusXPosition", "SamusYPosition", "CREBitset",
                   "AreaIndex") + TILA + KYVYT

    def kulku(self, rom):
        """Laskeutumispaikalta ovesta seuraavaan huoneeseen ja takaisin."""
        peli = Peli(rom)
        peli.alkuun(Peli.aloita_peli)
        jalki = [tila(peli, self.SEURATTAVAT)]
        peli.aja(240)
        lahto = peli.lue("RoomPointer")
        peli.kirjoita("SamusXPosition", 0x40)                  # vasemman reunan ovelle
        peli.kirjoita("SamusYPosition", 0x48B)
        peli.aja(120)
        jalki.append(tila(peli, self.SEURATTAVAT))
        for suunta in ("vasen", "oikea"):
            self.assertTrue(kulje(peli, suunta), peli.tilanne())
            peli.aja(30)
            jalki.append(tila(peli, self.SEURATTAVAT))
        self.assertNotEqual(jalki[2]["RoomPointer"], lahto)
        self.assertEqual(jalki[3]["RoomPointer"], lahto)
        return jalki

    def test_ovet_ja_samus_toimivat_kuten_alkuperaisessa(self):
        self.assertEqual(self.kulku(None), self.kulku(rakenna.ALKUP_ROM))

    def test_tallennus_toimii(self):
        """Tavallisen pelin intro tallentaa pelin Ceresin alussa, ja tallennus löytyy valikosta."""
        peli = Peli()
        peli.asetusvalikkoon()
        ennen = peli.sram()
        valikosta_ceresiin(peli)
        peli.aja(30)                             # pelitila vaihtuu ruutua ennen kuin tallennus on valmis
        modin = peli.sram()
        self.assertNotEqual(modin, ennen)
        alkuperainen = Peli(rakenna.ALKUP_ROM)
        alkuperainen.alkuun(ceresiin)            # ei riipu modista, joten ajetaan vain kerran
        alkuperainen.aja(30)
        self.assertEqual(modin, alkuperainen.sram())
        uusi = Peli()
        uusi.kirjoita_tavut(0x700000, modin)
        uusi.aja_pelitilaan(4, hakkaa=("start",))
        uusi.aja_kunnes(lambda: uusi.lue("PauseMenu_MenuIndex") == 4)
        self.assertEqual(uusi.lue("NonEmptySaveSlots"), 1, "vain paikassa A on tallennus")


if __name__ == "__main__":
    unittest.main()
