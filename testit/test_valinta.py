"""Hallin valinta ja puuttuvien kykyjen arvonta."""
import unittest

from ajuri import Peli
from huoneapu import hyppaa_jalustalle, jalustat, oikealla_ovella, viestin_eteen, viestin_paikka
from kierros import (AMMUKSET, ARVONNAT, CROCOMIRE, ENERGIA, GOLDEN_TORIZO, GRAPPLE, HI_JUMP, KRAID, KYKY, KYVYT, MOTHER_BRAIN,
                     PLASMA, POMOT, SCREW, SPACE_JUMP, SPAZER, SPRING_BALL, UUSI_KYKY, VALINNAT, VALINNAT_HARD, VARIA,
                     aloita_kierros, aseta_kyvyt, huone, kaada, kulje, merkitse_puuttuviksi, poistu, pomon_aseet, pomon_huone, pomon_kyvyt,
                     siirra, tila, valitse)

PHANTOON = 4
ETUAJASSA = ARVONNAT[GOLDEN_TORIZO]
KAIKKI = tuple(KYKY)


def puuttuvat(peli):
    esineet, sateet = peli.lue("BR_PuuttuuEsineet"), peli.lue("BR_PuuttuuSateet")
    return {numero for numero, (_, esine, sade) in KYKY.items() if esineet & esine or sateet & sade}


def viesti(peli):
    """Viestiruudun nimet, kun ruutu on auki."""
    merkit = "".join("-" if x == 0xCF else chr(x - 0xE0 + 65) if 0xE0 <= x < 0xFA else " "
                     for x in peli.lue_tavut("MessageBoxTilemap", 0x180)[::2])
    return [rivi for rivi in (merkit[i:i + 32].strip() for i in range(0, len(merkit), 32)) if rivi]


def sateen_kuva(peli):
    """Säteen laatat videomuistissa ja sen väri."""
    return peli.vram()[0xC600:0xC700], peli.lue_tavut(peli.osoite("Palettes") + 0x1C0, 32)


def ylita_happoaltaat(peli):
    """Crocomiren huoneen lopusta vasemmalle ovelle: volttihyppy kapealta pylväältä seuraavalle, ei siirtoja."""
    def kavele(x):
        for _ in range(400):
            ero = peli.lue("SamusXPosition") - x
            if abs(ero) <= 2 and peli.lue("SamusYDirection") == 0:
                peli.aja(8)
                return
            peli.aja(1, *(("vasen",) if ero > 2 else ("oikea",) if ero < -2 else ()))
        raise AssertionError("pylvääseen ei osuttu: " + peli.tilanne())

    for pylvas, seuraava in ((0x12F, 0xFC), (0xFB, 0xCC), (0xCB, 0x7C), (0x7B, 0)):
        kavele(pylvas)
        peli.aja(4, "vasen")
        for ruutu in range(40):
            if ruutu > 10 and peli.lue("SamusYDirection") == 0:
                break
            peli.aja(1, "a", *(("vasen",) if peli.lue("SamusXPosition") > seuraava else ()))
    assert kulje(peli, "vasen"), peli.tilanne()


def phantoonin_oviaukossa(peli):
    """Alku testeille: Phantoon on voitettu, ja Samus seisoo avatun oven aukossa muutaman ruudun päässä siirtymästä."""
    aloita_kierros(PHANTOON, peli)
    kulje(peli, "oikea")
    kaada(peli, PHANTOON)
    peli.aja(200)
    siirra(peli, 0x38, 0x8B)
    luukku = peli.osoite("LevelData") + 2 * (6 * peli.lue("RoomWidthBlocks") + 1)
    peli.aja(3, "vasen")
    for ruutu in range(400):
        if peli.lue(luukku) >> 12 == 0:
            break
        peli.aja(1, *(("x",) if ruutu % 8 < 4 else ()), *(("a",) if ruutu % 60 < 30 else ()))
    else:
        raise AssertionError("ovi ei auennut: " + peli.tilanne())
    siirra(peli, 0x18, 0x8B)
    peli.aja(20)


class Ovella:
    """Samus seisoo voitetun Phantoonin huoneen oviaukossa. Huone esittää vuorotellen jokaista pomoa: modi tunnistaa sen
    RoomPointerista, joten halliin pääsee minkä tahansa pomon jälkeen ilman uutta taistelua."""

    def __init__(self):
        self.peli = Peli()
        self.peli.alkuun(phantoonin_oviaukossa)
        self.alku = self.peli.tallenna()

    def halliin(self, pomo, puuttuu=(), lukko=0, viive=0, perille=True, **muisti):
        """Halli ennen annettua pomoa (BR_Pomo). puuttuu = jo aiemmin puuttuneet kyvyt. viive = ruutuja ennen lähtöä: jokainen
        antaa arvontaan eri satunnaisluvun."""
        peli = self.peli
        peli.lataa(self.alku)
        peli.aja(viive)
        aseta_kyvyt(peli, *POMOT[pomo - 1][1:])
        merkitse_puuttuviksi(peli, *puuttuu)
        for nimi, arvo in {**pomon_aseet(pomo - 1), "BR_Pomo": pomo, "BR_ArvontaLukko": lukko, **muisti}.items():
            peli.kirjoita(nimi, arvo)
        for _ in range(20):
            if peli.lue("GameState") != 8:
                break
            peli.kirjoita("RoomPointer", pomon_huone(peli, pomo - 1))
            peli.aja(1, "vasen")
        else:
            raise AssertionError("ovi ei vienyt halliin: " + peli.tilanne())
        if perille:
            peli.aja_pelitilaan(8)
            assert peli.lue("RoomPointer") == huone(peli, f"Huone_Vali_{pomo}")
        return peli


def jalustat_toimivat(testi, peli, pomo, energia, ammukset):
    """Hi-Jump puuttuu ja on tarjolla: Samus hyppää jokaiselle jalustalle ilman sitä, ja ovi aukeaa vasta valinnasta."""
    odotettu, alku = tila(peli), peli.tallenna()
    siirra(peli, *oikealla_ovella(peli.lue("BR_Valihuone")), askel=8)
    testi.assertFalse(kulje(peli, "oikea", 300))
    for mita, muutos in ((ENERGIA, energia), (AMMUKSET, ammukset), (UUSI_KYKY, {})):
        peli.lataa(alku)
        hyppaa_jalustalle(peli, mita)
        peli.aja(13)
        if mita == UUSI_KYKY:
            peli.aja(60)
            peli.paina("a")
            peli.aja(60)
        testi.assertEqual(tila(peli), odotettu | muutos)
        testi.assertEqual(HI_JUMP in puuttuvat(peli), mita != UUSI_KYKY)
    testi.assertTrue(kulje(peli, "oikea", 1500), peli.tilanne())
    testi.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, pomo))


class Arvonta(unittest.TestCase):
    def test_jokainen_sallittu_kyky_voi_puuttua_eika_mikaan_muu(self):
        ovella = Ovella()
        for pomo in range(1, 10):
            with self.subTest(pomo=pomo):
                tulokset = set()
                for viive in range(30 if pomo in ARVONNAT else 3):
                    peli = ovella.halliin(pomo, viive=viive, perille=False)
                    self.assertEqual(len(puuttuvat(peli)), int(pomo in ARVONNAT))
                    self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(pomo, puuttuvat(peli)))
                    tulokset |= puuttuvat(peli)
                self.assertEqual(tulokset, set(ARVONNAT.get(pomo, ())))

    def test_tarjolla_on_puuttuva_tai_yksi_etuajassa(self):
        ovella = Ovella()
        tapaukset = ((2, (), set(ARVONNAT[KRAID])), (4, (VARIA,), {VARIA}), (4, (HI_JUMP, SPAZER, GRAPPLE), {HI_JUMP, SPAZER, GRAPPLE}),
                     (6, (), set(ETUAJASSA)), (6, (HI_JUMP,), {HI_JUMP}), (8, (SCREW,), {SCREW}),
                     (8, (SPAZER, SCREW), {SCREW}),            # Plasma on jo Spazerin tilalla
                     (8, (SPAZER, PLASMA), {SPAZER, PLASMA}))
        for pomo, puuttuu, odotetut in tapaukset:
            with self.subTest(pomo=pomo, puuttuu=puuttuu):
                tarjotut = set()
                for viive in range(25):
                    peli = ovella.halliin(pomo, puuttuu, viive=viive, perille=False)
                    self.assertEqual(peli.lue("BR_Valinta"), 1)
                    self.assertEqual(peli.lue("BR_Valittu"), 0)
                    tarjotut.add(peli.lue("BR_ValintaKyky"))
                self.assertEqual(tarjotut, odotetut)

    def test_valintahallit_molemmissa_tiloissa(self):
        ovella = Ovella()
        for vaikea, odotetut in ((0, VALINNAT), (1, VALINNAT_HARD)):
            hallit = tuple(pomo for pomo in range(1, 10)
                           if ovella.halliin(pomo, perille=False, BR_Vaikea=vaikea).lue("BR_Valinta"))
            self.assertEqual(hallit, odotetut)

    def test_etuajassa_saatu_ei_puutu_eika_tule_uudestaan(self):
        ovella = Ovella()
        peli = ovella.halliin(6, lukko=PLASMA)
        self.assertEqual(peli.lue("BR_ValintaKyky"), PLASMA)
        valitse(peli, UUSI_KYKY)
        odotettu = pomon_kyvyt(6)
        for nimi in ("CollectedBeams", "EquippedBeams"):
            odotettu[nimi] = 0x100B                            # Plasma Spazerin tilalle
        self.assertEqual(tila(peli, KYVYT), odotettu)
        muisti = {nimi: peli.lue(nimi) for nimi in ("BR_ValitutEsineet", "BR_ValitutSateet")}
        self.assertEqual(muisti, {"BR_ValitutEsineet": 0, "BR_ValitutSateet": 0x0008})

        tulokset = set()
        for viive in range(25):
            peli = ovella.halliin(7, viive=viive, perille=False, CollectedBeams=0x100B, EquippedBeams=0x100B, **muisti)
            tulokset |= puuttuvat(peli)
        self.assertEqual(tulokset, set(ETUAJASSA) - {PLASMA})
        peli = ovella.halliin(7, lukko=SCREW, CollectedBeams=0x100B, EquippedBeams=0x100B, **muisti)
        self.assertEqual(peli.lue("CollectedBeams"), 0x100B)
        self.kulje_viestiin(peli)
        self.assertEqual(viesti(peli), ["SPACE JUMP", "SPRING BALL"])

    def test_etuajassa_saatu_esine_sailyy_eika_sita_arvota(self):
        ovella = Ovella()
        for kyky in (SPACE_JUMP, SPRING_BALL, SCREW):
            nimi, esine, _ = KYKY[kyky]
            with self.subTest(kyky=nimi):
                peli = ovella.halliin(6, lukko=kyky)
                valitse(peli, UUSI_KYKY)
                esineet = POMOT[6][1] | esine
                self.assertEqual((peli.lue("CollectedItems"), peli.lue("EquippedItems")), (esineet, esineet))
                muisti = {nimi: peli.lue(nimi) for nimi in ("BR_ValitutEsineet", "CollectedItems", "EquippedItems")}
                for viive in range(25):
                    peli = ovella.halliin(7, viive=viive, lukko=kyky if viive == 0 else 0, perille=False, **muisti)
                    self.assertNotIn(kyky, puuttuvat(peli))
                    self.assertEqual(peli.lue("CollectedItems") & esine, esine)

    def kulje_viestiin(self, peli):
        nahty = peli.lue("BR_ViestiNahty")
        viestin_eteen(peli)
        peli.kirjoita_tavut("MessageBoxTilemap", bytes(0x180))
        for _ in range(200):
            if peli.lue("BR_ViestiNahty") != nahty:
                break
            peli.aja(1, "oikea")
        self.assertNotEqual(peli.lue("BR_ViestiNahty"), nahty)
        if peli.lue("BR_Valinta") == 1:
            self.assertLess(peli.lue("SamusXPosition"), jalustat(peli.lue("BR_Valihuone"))[0][0] * 16 - 16, "viesti ei pysäytä hyppyä jalustalle")
        peli.aja(40)

    def test_viesti_ja_tauko_eivat_nayta_puuttuvaa(self):
        ovella = Ovella()
        peli = ovella.halliin(3, lukko=VARIA)
        self.kulje_viestiin(peli)
        self.assertEqual(viesti(peli), ["SPEED BOOSTER", "ICE BEAM", "WAVE BEAM", "POWER BOMB"])

        peli = ovella.halliin(4, BR_ViestiNahty=4)             # valintahallissa viesti tulee ennen jalustoja
        self.kulje_viestiin(peli)
        self.assertEqual(viesti(peli), ["GRAPPLING BEAM"])

        peli = ovella.halliin(4, (GRAPPLE,), BR_ViestiNahty=4) # ainoa uusi kyky puuttuu: viestiä ei tule
        viestin_eteen(peli)
        peli.kirjoita_tavut("MessageBoxTilemap", bytes(0x180))
        for _ in range(30):
            peli.aja(1, "oikea")
        self.assertEqual(peli.lue("BR_ViestiNahty"), 5)
        self.assertEqual(viesti(peli), [])
        self.assertGreater(peli.lue("SamusXPosition"), viestin_paikka(4) + 4, "mikään ei pysäytä Samusta")

        sivut = []
        for puuttuu in ((), (HI_JUMP,)):
            peli = ovella.halliin(5, puuttuu)
            peli.aja(30)
            peli.paina("start")
            peli.aja_pelitilaan(0x0F)
            peli.aja(10)
            sivut.append(peli.lue_tavut("EquipmentScreenBG1Tilemap", 0x800))
        rivi = slice(0x275 * 2, 0x27E * 2)                     # Hi-Jumpin nimi
        self.assertNotIn(0, sivut[0][rivi][::2], "nimi näkyy, kun kyky on")
        self.assertEqual(sivut[1][rivi], bytes(18), "puuttuvan kyvyn rivi on tyhjä")


class MotherBraininSpazer(unittest.TestCase):
    """Mother Brainissa Samuksella on Plasman lisäksi aina Spazer, mutta uutena vain Plasma on päällä."""

    def test_spazer_tulee_aina_ja_viesti_kertoo_vain_uudesta(self):
        ovella = Ovella()
        for puuttuu, paalla, uusi in (((), 0x100B, True), ((SPAZER,), 0x100B, True), ((PLASMA,), 0x1007, False), ((PLASMA, SPAZER), 0x1007, True)):
            with self.subTest(puuttuu=puuttuu):
                ennen = 0x1003 | 8 * (PLASMA not in puuttuu) | 4 * (puuttuu == (PLASMA,))
                peli = ovella.halliin(MOTHER_BRAIN, puuttuu, CollectedBeams=ennen, EquippedBeams=ennen)
                self.assertEqual((peli.lue("CollectedBeams"), peli.lue("EquippedBeams")), (0x1007 if PLASMA in puuttuu else 0x100F, paalla))
                Arvonta.kulje_viestiin(self, peli)
                self.assertEqual(viesti(peli), ["X-RAY SCOPE", "SPAZER"] if uusi else ["X-RAY SCOPE"])

    def test_jalustalta_otettu_plasma_ei_tule_paalle_spazerin_kanssa(self):
        peli = Ovella().halliin(MOTHER_BRAIN, (PLASMA,), BR_Vaikea=1)
        self.assertEqual(peli.lue("BR_ValintaKyky"), PLASMA)
        valitse(peli, UUSI_KYKY)
        self.assertEqual((peli.lue("CollectedBeams"), peli.lue("EquippedBeams")), (0x100F, 0x100B))

    def test_puuttunutta_spazeria_ei_enaa_tarjota(self):
        ovella = Ovella()
        for viive in range(12):
            peli = ovella.halliin(MOTHER_BRAIN, (SPAZER, PLASMA, SCREW), viive=viive, perille=False, BR_Vaikea=1)
            self.assertIn(peli.lue("BR_ValintaKyky"), (PLASMA, SCREW))

    def test_pelaajan_valitsema_sade_ei_vaihdu(self):
        peli = Ovella().halliin(MOTHER_BRAIN, EquippedBeams=0x1003)
        self.assertEqual(peli.lue("EquippedBeams"), 0x1003, "pois kytketty Plasma pysyy pois, eikä Spazer tule tilalle")

    def test_ridleyssa_spazeria_ei_ole(self):
        self.assertEqual(Ovella().halliin(MOTHER_BRAIN - 1).lue("CollectedBeams"), 0x100B)


class VaikeaKierros(unittest.TestCase):
    """Vaikeutetuilla pomoilla valinta on jokaisessa hallissa paitsi kolmannen pomon jälkeen."""

    def halliin(self, ovella, pomo, otetut=(), **muut):
        """otetut = jalustalta etuajassa valitut kyvyt."""
        _, esineet, sateet = POMOT[pomo - 1]
        lisa_e, lisa_s = sum(KYKY[k][1] for k in otetut), sum(KYKY[k][2] for k in otetut)
        muisti = {"BR_ValitutEsineet": lisa_e, "BR_ValitutSateet": lisa_s}
        if lisa_e:
            muisti |= dict.fromkeys(("CollectedItems", "EquippedItems"), esineet | lisa_e)
        if lisa_s:
            korvattu = KYKY[SPAZER][2] if PLASMA in otetut else 0
            muisti |= dict.fromkeys(("CollectedBeams", "EquippedBeams"), (sateet | lisa_s) & ~korvattu)
        return ovella.halliin(pomo, BR_Vaikea=1, **(muisti | muut))

    def tarjotut(self, ovella, pomo, otetut=(), puuttuu=()):
        return {self.halliin(ovella, pomo, otetut, puuttuu=puuttuu, viive=viive, perille=False).lue("BR_ValintaKyky")
                for viive in range(25)}

    def test_tarjolla_on_puuttuva_tai_etuajassa_tai_ei_mitaan(self):
        ovella = Ovella()
        for pomo, otetut, puuttuu, odotetut in (
                (5, (), (VARIA,), {VARIA}), (5, (), (), set(ETUAJASSA)),
                (6, (PLASMA,), (), set(ETUAJASSA) - {PLASMA}),      # toinen etuajassa
                (7, (), (HI_JUMP,), {HI_JUMP} | set(ETUAJASSA)),    # juuri arvottu on heti tarjolla
                (7, (PLASMA, SCREW), (), {SPACE_JUMP, SPRING_BALL}),
                (8, (), (), {0}), (9, (), (), {0}), (9, (), (SPAZER,), {0}), (9, (), (SCREW,), {SCREW})):
            with self.subTest(pomo=pomo, otetut=otetut, puuttuu=puuttuu):
                self.assertEqual(self.tarjotut(ovella, pomo, otetut, puuttuu), odotetut)

    def test_uudet_hallit_antavat_saman_kuin_muut_ja_ovi_odottaa_valintaa(self):
        ovella = Ovella()
        for pomo in (5, 7, 9):
            with self.subTest(pomo=pomo):
                peli = self.halliin(ovella, pomo, puuttuu=(HI_JUMP,), lukko=HI_JUMP)
                self.assertEqual(peli.lue("BR_ValintaKyky"), HI_JUMP)
                peli.kirjoita("BR_ViestiNahty", pomo + 1)
                for nimi, arvo in (("Energy", 100), ("Missiles", 100), ("SuperMissiles", 10)):
                    peli.kirjoita(nimi, arvo)
                jalustat_toimivat(self, peli, pomo, {"Energy": 850}, {"Missiles": 150, "SuperMissiles": 35})

    def test_ensimmaisen_pomon_jalkeen_saa_taydennyksen_tai_kyvyn_etuajassa(self):
        ovella = Ovella()
        self.assertEqual(self.tarjotut(ovella, 1), {HI_JUMP, SPAZER})
        for kyky, mita, muutos in ((HI_JUMP, ENERGIA, {"Energy": 850}), (HI_JUMP, AMMUKSET, {"Missiles": 120}),
                                   (HI_JUMP, UUSI_KYKY, {}), (SPAZER, UUSI_KYKY, {})):
            nimi, esine, sade = KYKY[kyky]
            with self.subTest(mita=mita, kyky=nimi):
                peli = self.halliin(ovella, 1, lukko=kyky)
                self.assertEqual((puuttuvat(peli), peli.lue("BR_Valinta"), peli.lue("BR_ValintaKyky")), (set(), 1, kyky))
                self.assertEqual((peli.lue("SuperMissiles"), peli.lue("MaxSuperMissiles")), (0, 0))
                peli.kirjoita("BR_ViestiNahty", 2)
                peli.kirjoita("Energy", 100)
                peli.kirjoita("Missiles", 20)
                odotettu, kyvyt, alku = tila(peli) | muutos, pomon_kyvyt(1), peli.tallenna()
                siirra(peli, *oikealla_ovella(peli.lue("BR_Valihuone")), askel=8)
                self.assertFalse(kulje(peli, "oikea", 300), "ovi odottaa valintaa")
                peli.lataa(alku)
                peli.kirjoita_tavut("MessageBoxTilemap", bytes(0x180))
                hyppaa_jalustalle(peli, mita)
                peli.aja(13)
                if mita == UUSI_KYKY:
                    peli.aja(60)
                    self.assertEqual(viesti(peli), [nimi])
                    peli.paina("a")
                    peli.aja(60)
                    for muuttuja in KYVYT:
                        kyvyt[muuttuja] |= esine if muuttuja.endswith("Items") else sade
                self.assertEqual(tila(peli), odotettu)
                self.assertEqual(tila(peli, KYVYT), kyvyt)
                self.assertTrue(kulje(peli, "oikea"), peli.tilanne())
                self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, 1))
                self.assertEqual(tila(peli, KYVYT), kyvyt)

    def test_etuajassa_otettu_ei_puutu_ja_toinen_on_tarjolla_seuraavassa_hallissa(self):
        ovella = Ovella()
        for otetut, odotetut in (((), {HI_JUMP, SPAZER}), ((HI_JUMP,), {SPAZER}), ((SPAZER,), {HI_JUMP})):
            with self.subTest(otetut=otetut):
                arvotut = set()
                for viive in range(30):
                    peli = self.halliin(ovella, 2, otetut, viive=viive, perille=False)
                    puuttuu, = puuttuvat(peli)
                    self.assertEqual(peli.lue("BR_ValintaKyky"), puuttuu)
                    self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(2, (puuttuu,)), "ottamatta jätetty tulee vuorollaan")
                    arvotut.add(puuttuu)
                self.assertEqual(arvotut, odotetut)

    def test_viesti_ei_toista_etuajassa_otettua(self):
        ovella = Ovella()
        for otetut, nimet in (((), ["SPAZER", "SUPER MISSILE"]), ((SPAZER,), ["SUPER MISSILE"])):
            peli = self.halliin(ovella, 2, otetut, lukko=HI_JUMP, BR_ViestiNahty=2)
            Arvonta.kulje_viestiin(self, peli)
            self.assertEqual(viesti(peli), nimet)

    def test_taydennysten_maara_jokaisessa_hallissa(self):
        ovella = Ovella()
        for pomo in VALINNAT_HARD:
            alussa = {"Energy": 100, "Missiles": 20}
            ammukset = {"Missiles": 120}                       # superohjuksia ei vielä ole, tai ne ovat jo täynnä
            if pomo > 2:
                alussa["SuperMissiles"] = 0
                ammukset = {"Missiles": 70, "SuperMissiles": 25}
            for mita, muutos in ((ENERGIA, {"Energy": 850}), (AMMUKSET, ammukset)):
                with self.subTest(pomo=pomo, mita=mita):
                    peli = self.halliin(ovella, pomo)
                    for nimi, arvo in alussa.items():
                        peli.kirjoita(nimi, arvo)
                    odotettu = tila(peli) | muutos
                    valitse(peli, mita)
                    self.assertEqual(tila(peli), odotettu)

    def test_kahden_jalustan_hallista_paasee_eteenpain(self):
        peli = self.halliin(Ovella(), 9)
        self.assertEqual(peli.lue("BR_ValintaKyky"), 0)
        peli.kirjoita("BR_ViestiNahty", 10)
        peli.kirjoita("Energy", 100)
        hyppaa_jalustalle(peli, ENERGIA)
        peli.aja(13)
        self.assertEqual(peli.lue("Energy"), 850)
        self.assertTrue(kulje(peli, "oikea", 1500), peli.tilanne())
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, MOTHER_BRAIN))


class Valinta(unittest.TestCase):
    def test_edellinen_valinta_ei_valitse_seuraavassa_hallissa(self):
        peli = Ovella().halliin(4, (VARIA,), BR_Valinta=2, BR_Valittu=ENERGIA)
        energia = peli.lue("Energy")
        peli.aja(10)
        self.assertEqual((peli.lue("BR_Valinta"), peli.lue("BR_Valittu")), (1, 0))
        self.assertEqual(peli.lue("Energy"), energia)

    def test_xrayn_kuvake_tulee_hudiin(self):
        ovella = Ovella()
        kuvake = lambda peli: peli.lue(peli.osoite("HUDTilemap") + 0x2E) & 0x3FF
        self.assertEqual(kuvake(ovella.halliin(8)), 0x0F, "tyhjä")
        self.assertNotEqual(kuvake(ovella.halliin(9)), 0x0F)

    def test_taydennykset(self):
        ovella = Ovella()
        for mita, ennen, jalkeen in (
                (ENERGIA, {"Energy": 1}, {"Energy": 1499}), (ENERGIA, {"Energy": 1499}, {"Energy": 1499}),
                (ENERGIA, {"Energy": 1400}, {"Energy": 1499}),
                (AMMUKSET, {"Missiles": 101, "SuperMissiles": 22}, {"Missiles": 201, "SuperMissiles": 50}),
                (AMMUKSET, {"Missiles": 0, "SuperMissiles": 0}, {"Missiles": 100, "SuperMissiles": 50}),
                (AMMUKSET, {"Missiles": 230, "SuperMissiles": 50}, {"Missiles": 230, "SuperMissiles": 50}),
                (AMMUKSET, {"Missiles": 200, "SuperMissiles": 40}, {"Missiles": 230, "SuperMissiles": 50})):
            with self.subTest(mita=mita, ennen=ennen):
                peli = ovella.halliin(4, (VARIA,))
                for nimi, arvo in {"ReserveEnergy": 60, "PowerBombs": 13, **ennen}.items():
                    peli.kirjoita(nimi, arvo)
                odotettu = tila(peli) | jalkeen
                valitse(peli, mita)
                self.assertEqual(tila(peli), odotettu, "mikään muu ei täyty")
                self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(4, (VARIA,)), "kyky puuttuu yhä")
                self.assertEqual(puuttuvat(peli), {VARIA})
                peli.kirjoita("BR_Valittu", ENERGIA)           # toinen valinta ei tee mitään
                peli.aja(3)
                self.assertEqual(tila(peli), odotettu)

    def test_vajaita_maksimeja_ei_yliteta(self):
        ovella = Ovella()
        for mita, muutos in ((ENERGIA, {"Energy": 299}), (AMMUKSET, {"Missiles": 60, "SuperMissiles": 20})):
            with self.subTest(mita=mita):
                peli = ovella.halliin(4)
                for nimi, arvo in {"MaxEnergy": 299, "Energy": 50, "ReserveEnergy": 0, "MaxMissiles": 60, "Missiles": 10,
                                   "MaxSuperMissiles": 20, "SuperMissiles": 5}.items():
                    peli.kirjoita(nimi, arvo)
                odotettu = tila(peli) | muutos
                valitse(peli, mita)
                self.assertEqual(tila(peli), odotettu, "tyhjä varatankki jää tyhjäksi")

    def test_ammusten_maara_jokaisessa_hallissa(self):
        ovella = Ovella()
        for pomo, ohjuksia, superohjuksia in ((2, 100, 0), (4, 100, 40), (6, 100, 40), (8, 100, 40)):
            for ennen in (20, 200):
                with self.subTest(pomo=pomo, ennen=ennen):
                    peli = ovella.halliin(pomo)
                    peli.kirjoita("Missiles", ennen)
                    if superohjuksia:
                        peli.kirjoita("SuperMissiles", 10)
                    odotettu = tila(peli)
                    odotettu["Missiles"] = min(ennen + ohjuksia, 230)
                    odotettu["SuperMissiles"] += superohjuksia
                    valitse(peli, AMMUKSET)
                    self.assertEqual(tila(peli), odotettu)

    def test_jokaisen_kyvyn_voi_ottaa(self):
        ovella = Ovella()
        for kyky, (nimi, esine, sade) in KYKY.items():
            with self.subTest(kyky=nimi):
                pomo = 8 if kyky in ETUAJASSA else 4
                kaikilla = sateen_kuva(ovella.halliin(pomo))
                peli = ovella.halliin(pomo, (kyky,))
                self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(pomo, (kyky,)))
                puku = peli.lue_tavut(peli.osoite("Palettes") + 0x180, 32)
                peli.kirjoita_tavut("MessageBoxTilemap", bytes(0x180))
                peli.kirjoita("BR_Valittu", UUSI_KYKY)
                peli.aja(70)                                   # aiemmin painettu nappi ei sulje viestiä
                self.assertEqual(viesti(peli), [nimi])
                peli.paina("a")
                peli.aja(60)
                self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(pomo))
                self.assertEqual(puuttuvat(peli), set())
                self.assertEqual(sateen_kuva(peli), kaikilla, "säteen kuva ja väri vaihtuvat heti")
                if kyky == VARIA:
                    self.assertNotEqual(peli.lue_tavut(peli.osoite("Palettes") + 0x180, 32), puku, "puvun väri vaihtuu heti")
                if kyky == GRAPPLE:
                    self.assertNotEqual(peli.lue(peli.osoite("HUDTilemap") + 0x28) & 0x3FF, 0x0F, "Grapple tulee HUDiin")

    def test_ovi_eteenpain_aukeaa_vasta_valinnan_jalkeen(self):
        peli = Ovella().halliin(4, (VARIA,))
        alku = peli.tallenna()
        for tehty in (False, True):
            peli.lataa(alku)
            if tehty:
                valitse(peli, ENERGIA)
            peli.kirjoita("BR_ViestiNahty", 5)
            siirra(peli, *oikealla_ovella(peli.lue("BR_Valihuone")), askel=8)
            self.assertEqual(kulje(peli, "oikea", 400), tehty)
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, 4))

    def test_oikea_ovi_on_harmaa_kunnes_jalustalta_on_valittu(self):
        ovella = Ovella()
        for pomo, vaikea, rivit in ((2, 0, (22,)), (8, 0, (22,)), (9, 1, (6, 22))):
            with self.subTest(pomo=pomo, vaikea=vaikea):
                peli = ovella.halliin(pomo, BR_Vaikea=vaikea)
                self.assertEqual(peli.lue("BR_Valinta"), 1)
                leveys = peli.lue("RoomWidthBlocks")
                for rivi in rivit:
                    indeksi = rivi * leveys + leveys - 2
                    self.assertEqual(peli.lue(peli.osoite("LevelData") + 2 * indeksi) & 0x0FFF, 0x0AE)
                    self.assertEqual(peli.lue_tavut(peli.osoite("BTS") + indeksi, 1)[0], 0x44)
                valitse(peli, ENERGIA)
                peli.aja(4)
                for rivi in rivit:
                    indeksi = rivi * leveys + leveys - 2
                    self.assertEqual(peli.lue(peli.osoite("LevelData") + 2 * indeksi) & 0x0FFF, 0x00C)
                    self.assertEqual(peli.lue_tavut(peli.osoite("BTS") + indeksi, 1)[0], 0x40)
        peli = ovella.halliin(3, BR_Vaikea=0)
        leveys = peli.lue("RoomWidthBlocks")
        indeksi = 6 * leveys + leveys - 2
        self.assertEqual(peli.lue(peli.osoite("LevelData") + 2 * indeksi) & 0x0FFF, 0x00C)
        self.assertEqual(peli.lue_tavut(peli.osoite("BTS") + indeksi, 1)[0], 0x40)

    def test_taydennyksen_jalkeen_kyky_on_tarjolla_uudestaan(self):
        ovella = Ovella()
        peli = ovella.halliin(4, (VARIA,), lukko=VARIA)
        valitse(peli, ENERGIA)
        self.assertEqual(puuttuvat(peli), {VARIA})
        peli = ovella.halliin(6, tuple(puuttuvat(peli)))
        self.assertEqual(peli.lue("BR_ValintaKyky"), VARIA)

    def test_jalustalta_valittu_vaikuttaa_ja_ovi_aukeaa(self):
        """Samus hyppää itse jalustalle, saa vaikutuksen ja kävelee seuraavan pomon luo."""
        ovella = Ovella()
        for mita in (ENERGIA, AMMUKSET, UUSI_KYKY):
            with self.subTest(mita=mita):
                peli = ovella.halliin(4, (VARIA,))
                for nimi, arvo in (("Energy", 500), ("Missiles", 101), ("SuperMissiles", 22), ("BR_ViestiNahty", 5)):
                    peli.kirjoita(nimi, arvo)
                odotettu = tila(peli)
                hyppaa_jalustalle(peli, mita)
                self.assertEqual(peli.lue("BR_Valinta"), 1, "pelkkä osuma ei vielä valitse")
                peli.aja(13)
                self.assertEqual((peli.lue("BR_Valinta"), peli.lue("BR_Valittu")), (2, mita))
                if mita == ENERGIA:
                    odotettu["Energy"] = 1499
                elif mita == AMMUKSET:
                    odotettu |= {"Missiles": 201, "SuperMissiles": 50}
                else:
                    peli.aja(60)
                    peli.paina("a")
                    peli.aja(60)
                self.assertEqual(tila(peli), odotettu)
                self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(4, () if mita == UUSI_KYKY else (VARIA,)))
                self.assertTrue(kulje(peli, "oikea"), peli.tilanne())
                self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, 4))

    def test_jokaisen_valintahuoneen_jokainen_jalusta_ilman_hi_jumpia(self):
        ovella = Ovella()
        for pomo in VALINNAT:
            with self.subTest(pomo=pomo):
                peli = ovella.halliin(pomo, puuttuu=(HI_JUMP,), lukko=HI_JUMP)
                self.assertEqual(peli.lue("BR_ValintaKyky"), HI_JUMP)
                superit = peli.lue("MaxSuperMissiles")
                peli.kirjoita("BR_ViestiNahty", pomo + 1)
                for nimi, arvo in (("Energy", 100), ("Missiles", 50), ("SuperMissiles", min(superit, 5))):
                    peli.kirjoita(nimi, arvo)
                jalustat_toimivat(self, peli, pomo, {"Energy": 1499}, {"Missiles": 150, "SuperMissiles": min(superit, 55)})

    def test_uusi_kierros_unohtaa_valinnat(self):
        peli = Ovella().halliin(6, (HI_JUMP,), lukko=HI_JUMP)
        valitse(peli, UUSI_KYKY)
        merkitse_puuttuviksi(peli, SPRING_BALL, SPACE_JUMP)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x1A)
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja_pelitilaan(8, hakkaa=("a",))
        self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(0))
        self.assertEqual(puuttuvat(peli), set())
        for nimi in ("BR_Valinta", "BR_Valittu", "BR_ValintaKyky", "BR_ValitutEsineet", "BR_ValitutSateet", "BR_ViestiKyky"):
            self.assertEqual(peli.lue(nimi), 0, nimi)


class PahinTapaus(unittest.TestCase):
    """Kaikki sallitut kyvyt puuttuvat yhtä aikaa: jokaisesta pomohuoneesta pääsee ulos kävellen ja hyppien."""

    def ulos(self, numero):
        peli = aloita_kierros(numero)
        merkitse_puuttuviksi(peli, *KAIKKI)
        self.assertTrue(kulje(peli, "oikea"))
        self.assertEqual(tila(peli, KYVYT), pomon_kyvyt(numero, KAIKKI))
        kaada(peli, numero)
        peli.aja(200)
        if numero == CROCOMIRE:
            energia = peli.lue("Energy")
            ylita_happoaltaat(peli)
            self.assertEqual(peli.lue("Energy"), energia, "Samus ei käy hapossa")
        else:
            self.assertTrue(poistu(peli, numero), peli.tilanne())
        self.assertEqual(peli.lue("RoomPointer"), huone(peli, "Huone_Tulos" if numero == MOTHER_BRAIN else f"Huone_Vali_{numero + 1}"))

    def test_kaytavasta_mother_brainin_luo(self):
        peli = Ovella().halliin(9, tuple(k for k in KAIKKI))
        self.assertEqual(peli.lue("BR_Valinta"), 0)
        self.assertTrue(kulje(peli, "oikea", 1500))
        self.assertEqual(peli.lue("RoomPointer"), pomon_huone(peli, MOTHER_BRAIN))


for _numero in range(KRAID, MOTHER_BRAIN + 1):
    setattr(PahinTapaus, f"test_{_numero + 1:02}_{POMOT[_numero][0]}", lambda self, numero=_numero: self.ulos(numero))


if __name__ == "__main__":
    unittest.main()
