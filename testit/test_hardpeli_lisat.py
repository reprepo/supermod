"""Peruspelin HARD-lisäsäännöt: vihollisten HP/vahinko/nopeus, poikkeukset, 100 % HP -sädebonus, valopulssi, pakoajat, täyttöasemat ja kuolemalaskuri."""
import struct
import unittest

from ajuri import Peli
from hardpeliapu import pelissa, pomon_luokse, siirry_ovesta
from kierros import BOMB_TORIZO, MOTHER_BRAIN
from test_hardpeli import kerroin, tallenna
from test_hardpeli_kulku import alukselle

KUOLEMA_SRAM = 0x701340
KUOLEMA_AVAIN = 0x4B4C


def lue_kuolemat_sram(peli, paikka=0):
    osoite = KUOLEMA_SRAM + paikka * 4
    sana = peli.lue(osoite)
    kaant = peli.lue(osoite + 2)
    if (sana ^ 0xFFFF) != kaant:
        return None
    arvo = sana ^ KUOLEMA_AVAIN
    return arvo if arvo < 1000 else None


def kirjoita_kuolemat_sram(peli, maara, paikka=0):
    osoite = KUOLEMA_SRAM + paikka * 4
    sana = maara ^ KUOLEMA_AVAIN
    peli.kirjoita(osoite, sana)
    peli.kirjoita(osoite + 2, sana ^ 0xFFFF)


def mittaa_nopeus(peli, paikka=0, ruutuja=8):
    """Enemy.frameCounterin kasvu ruutuja peliruudussa (kohdistettu 8 ruudun jaksoon)."""
    peli.aja_kunnes(lambda: (peli.lue("NumberOfTimesMainEnemyRoutineExecuted") & 7) == 0, 20)
    osoite = peli.osoite("Enemy_frameCounter") + paikka * 0x40
    alku = peli.lue(osoite)
    peli.aja(ruutuja)
    return (peli.lue(osoite) - alku) & 0xFFFF


def ammus_osuma(peli, ammus_id, vahinko, puku=0, pre_inst=None):
    """Energia, jonka yksi vihollisammus vie Samukselta."""
    peli.kirjoita("EquippedItems", puku)
    peli.kirjoita("Energy", 1499)
    peli.kirjoita("MaxEnergy", 1499)
    paikka = 0x22
    pre = (pre_inst if pre_inst is not None else peli.osoite("RTS_8684FB")) & 0xFFFF
    for kentta, arvo in (
        ("ID", ammus_id & 0xFFFF),
        ("Radii", 0x0808),
        ("Properties", vahinko),
        ("XPositions", peli.lue("SamusXPosition")),
        ("YPositions", peli.lue("SamusYPosition")),
        ("XVelocity", 0),
        ("YVelocity", 0),
        ("PreInstructions", pre),
        ("InstructionTimers", 100),
    ):
        peli.kirjoita(peli.osoite("EnemyProjectile_" + kentta) + paikka, arvo)
    peli.kirjoita("SamusInvincibilityTimer", 0)
    peli.aja(1)
    return 1499 - peli.lue("Energy")


def kosketusvahinko(peli, paikka=0):
    """Energia, jonka vihollisen kosketus vie Samukselta ilman pukua."""
    peli.kirjoita("EquippedItems", 0)
    peli.kirjoita("Energy", 1499)
    peli.kirjoita("MaxEnergy", 1499)
    peli.kirjoita("SamusInvincibilityTimer", 0)
    ex = peli.lue(peli.osoite("Enemy_XPosition") + paikka * 0x40)
    ey = peli.lue(peli.osoite("Enemy_YPosition") + paikka * 0x40)
    peli.kirjoita("SamusXPosition", ex)
    peli.kirjoita("SamusYPosition", ey)
    for _ in range(10):
        peli.aja(1)
        if peli.lue("Energy") < 1499:
            return 1499 - peli.lue("Energy")
    return 0


def avaa_asema(peli, ovi, energy, max_energy, missiles, max_missiles):
    """Siirtyy täyttöasemahuoneeseen ja kävelee oikealta asemalle asti, kunnes viestiruutu aukeaa."""
    siirry_ovesta(peli, ovi, 0xC8, 0x8B)
    peli.kirjoita("Energy", energy)
    peli.kirjoita("MaxEnergy", max_energy)
    peli.kirjoita("Missiles", missiles)
    peli.kirjoita("MaxMissiles", max_missiles)
    peli.aja(20)
    peli.aja(180, "vasen")
    peli.aja(30)


class VihollistenHP(unittest.TestCase):
    def huoneen_hpt(self, ovi, vaikea, br_tila=0, br_vaikea=0):
        peli = pelissa(vaikea)
        peli.kirjoita("BR_Tila", br_tila)
        peli.kirjoita("BR_Vaikea", br_vaikea)
        siirry_ovesta(peli, ovi, 0x40, 0x8B)
        peli.aja(5)
        tulokset = []
        for i in range(6):
            eid = peli.lue(peli.osoite("Enemy_ID") + i * 0x40)
            if eid:
                tulokset.append((i, eid, peli.lue(peli.osoite("Enemy_health") + i * 0x40)))
        return tulokset

    def test_perusvihollisten_hp_09x_hardissa(self):
        """Tavalliset viholliset Crateriassa ja Brinstarissa: HARDissa floor(hp - hp/10), NORMALissa ja Boss Rushissa alkuperäinen."""
        for nimi, ovi, paikat in (
            ("CrateriaKihunter", "Door_CrateriaTube_1", (0, 2, 4)),
            ("GreenBrinstarMainShaft", "Door_GreenBrinstarElev_1", (1, 2, 3)),
            ("MiniKraid_piraatit", "Door_WarehouseKihunter_1", (0, 1, 2)),
        ):
            with self.subTest(nimi):
                norm = dict((i, hp) for i, _, hp in self.huoneen_hpt(ovi, vaikea=0))
                hard = dict((i, hp) for i, _, hp in self.huoneen_hpt(ovi, vaikea=1))
                br = dict((i, hp) for i, _, hp in self.huoneen_hpt(ovi, vaikea=1, br_tila=1))
                for paikka in paikat:
                    alkup = norm[paikka]
                    self.assertGreater(alkup, 0)
                    self.assertEqual(hard[paikka], max(1, alkup - alkup // 10))
                    self.assertEqual(br[paikka], alkup)

    def test_erikoisoliot_ja_poikkeukset_hp_ennallaan(self):
        """Alus, Mini-Kraid, Tourianin Metroid ja Ceresin Ridley säilyttävät alkuperäisen HP:nsa."""
        # Alus Landing Sitella
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            self.assertEqual(peli.lue("Enemy_health"), 20)
        # Mini-Kraid (paikka 3)
        norm_mk = dict((i, hp) for i, _, hp in self.huoneen_hpt("Door_WarehouseKihunter_1", 0))[3]
        hard_mk = dict((i, hp) for i, _, hp in self.huoneen_hpt("Door_WarehouseKihunter_1", 1))[3]
        self.assertEqual((norm_mk, hard_mk), (400, 400))
        # Tourianin Metroid (paikka 0)
        norm_me = dict((i, hp) for i, _, hp in self.huoneen_hpt("Door_TourianFirst_0", 0))[0]
        hard_me = dict((i, hp) for i, _, hp in self.huoneen_hpt("Door_TourianFirst_0", 1))[0]
        self.assertEqual((norm_me, hard_me), (500, 500))
        # Ceresin Ridley (paikka 0)
        norm_cr = dict((i, hp) for i, _, hp in self.huoneen_hpt("Door_58Escape_1", 0))[0]
        hard_cr = dict((i, hp) for i, _, hp in self.huoneen_hpt("Door_58Escape_1", 1))[0]
        self.assertEqual((norm_cr, hard_cr), (32767, 32767))


class VihollistenVahinko(unittest.TestCase):
    def test_kosketus_ja_ammusvahinko_175x_hardissa(self):
        """Vihollisen kosketus ja ammus tekevät 1,75x vahinkoa peruspelin HARDissa ja 1x NORMALissa (pukujako toimii normaalisti)."""
        # Kosketusvahinko (Kihunter Crateriassa: 20 -> 35)
        for vaikea, odotus in ((0, 20), (1, 35)):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_CrateriaTube_1", 0x40, 0x8B)
            peli.aja(10)
            self.assertEqual(kosketusvahinko(peli, 0), odotus)
        # Ammusvahinko Power/Varia/Gravity-puvuilla (40 -> 70 / 35 / 17 HARDissa, 40 / 20 / 10 NORMALissa)
        for vaikea, odotukset in ((0, ((0, 40), (1, 20), (0x20, 10))), (1, ((0, 70), (1, 35), (0x20, 17)))):
            peli = pelissa(vaikea)
            ammus = peli.osoite("EnemyProjectile_MiscDust")
            for puku, odotus in odotukset:
                with self.subTest(vaikea=vaikea, puku=puku):
                    self.assertEqual(ammus_osuma(peli, ammus, 40, puku=puku), odotus)

    def test_ymparistovahinko_on_1x(self):
        """PeriodicDamage / piikit ja laava eivät saa 1,75x kerrointa."""
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            peli.kirjoita("EquippedItems", 0)
            peli.kirjoita("Energy", 500)
            peli.kirjoita("MaxEnergy", 500)
            peli.kirjoita("PeriodicDamage", 20)
            peli.aja(2)
            self.assertEqual(500 - peli.lue("Energy"), 20)

    def test_hard_pomohuoneessa_pomon_oma_kerroin(self):
        """HARD-pomohuoneessa käytetään pomon omaa kerrointa eikä kentän 1,75x kerrointa."""
        peli = pomon_luokse(BOMB_TORIZO, vaikea=1)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)
        ammus = peli.osoite("EnemyProjectile_MiscDust")
        self.assertEqual(ammus_osuma(peli, ammus, 40), 40 * kerroin(BOMB_TORIZO) // 4)

    def test_poikkeukset_vahinko_1x(self):
        """Mini-Kraid (kosketus ja ammukset), Tourianin Metroid ja Ceresin Ridley eivät saa 1,75x vahinkoa."""
        # Mini-Kraid kosketus: 100 sekä NORMALissa että HARDissa
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_WarehouseKihunter_1", 0x4C0, 0xA0)
            peli.aja(10)
            self.assertEqual(kosketusvahinko(peli, 3), 100, f"Mini-Kraid kosketus vaikea={vaikea}")

        # Mini-Kraid ammukset (spit 20, spikes 6): eivät saa 1,75x vahinkoa
        for ammus_nimi, pre_nimi, vahinko in (
            ("EnemyProjectile_MiniKraidSpit", "PreInstruction_EnemyProjectile_MiniKraidSpit", 0x0014),
            ("EnemyProjectile_MiniKraidSpikes_Left", "PreInstruction_EnemyProjectile_MiniKraidSpikes", 0x0006),
            ("EnemyProjectile_MiniKraidSpikes_Right", "PreInstruction_EnemyProjectile_MiniKraidSpikes", 0x0006),
        ):
            with self.subTest(ammus=ammus_nimi):
                peli_h = pelissa(1)
                siirry_ovesta(peli_h, "Door_WarehouseKihunter_1", 0x4C0, 0xA0)
                peli_h.aja(10)
                ammus_id = peli_h.osoite(ammus_nimi)
                pre_id = peli_h.osoite(pre_nimi)
                self.assertEqual(ammus_osuma(peli_h, ammus_id, vahinko, pre_inst=pre_id), vahinko)

        # Tourianin Metroid (kiinnittyneenä imuvahinko 1x)
        imut = []
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_TourianFirst_0", 0x80, 0x8B)
            peli.aja(10)
            peli.kirjoita("EquippedItems", 0)
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("MaxEnergy", 1499)
            peli.kirjoita("Enemy_XPosition", peli.lue("SamusXPosition"))
            peli.kirjoita("Enemy_YPosition", peli.lue("SamusYPosition"))
            peli.aja_kunnes(lambda: peli.lue("Metroid_functionIndex") == 2, 60)
            e0 = peli.lue("Energy")
            peli.aja(30)
            imut.append(e0 - peli.lue("Energy"))
        self.assertGreater(imut[0], 0)
        self.assertEqual(imut[0], imut[1])

        # Ceresin Ridley kosketus: 5 sekä NORMALissa että HARDissa
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_58Escape_1", 0x60, 0xA8)
            peli.aja(10)
            peli.kirjoita("Enemy_properties", peli.lue("Enemy_properties") & ~0x0400)
            self.assertEqual(kosketusvahinko(peli, 0), 5, f"Ceres Ridley vaikea={vaikea}")


class VihollistenNopeus(unittest.TestCase):
    def test_tavallinen_vihollinen_9_vs_8(self):
        """Tavallisen vihollisen Enemy.frameCounter kasvaa 8 peliruudussa 9 kertaa HARDissa ja 8 kertaa NORMALissa."""
        for vaikea, odotus in ((0, 8), (1, 9)):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_CrateriaTube_1", 0x40, 0x8B)
            peli.aja(10)
            self.assertEqual(mittaa_nopeus(peli, 0), odotus)

    def test_minikraid_metroid_ja_ceres_ridley_nopeus(self):
        """Mini-Kraid ja vapaa Metroid saavat 1,125x nopeuden; kiinnittynyt Metroid ja Ceresin Ridley eivät."""
        # Mini-Kraid
        for vaikea, odotus in ((0, 8), (1, 9)):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_WarehouseKihunter_1", 0x4C0, 0xA0)
            peli.aja(10)
            self.assertEqual(mittaa_nopeus(peli, 3), odotus)

        # Tourianin Metroid vapaana (9) ja kiinnittyneenä (8)
        for vaikea, odotus_vapaa in ((0, 8), (1, 9)):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_TourianFirst_0", 0x80, 0x8B)
            peli.aja(10)
            self.assertEqual(mittaa_nopeus(peli, 0), odotus_vapaa)
            peli.kirjoita("Energy", 1499)
            peli.kirjoita("MaxEnergy", 1499)
            peli.kirjoita("Enemy_XPosition", peli.lue("SamusXPosition"))
            peli.kirjoita("Enemy_YPosition", peli.lue("SamusYPosition"))
            peli.aja_kunnes(lambda: peli.lue("Metroid_functionIndex") == 2, 60)
            self.assertEqual(mittaa_nopeus(peli, 0), 8, "kiinnittynyt Metroid ei nopeudu")

        # Ceresin Ridley ei nopeudu
        for vaikea in (0, 1):
            peli = pelissa(vaikea)
            siirry_ovesta(peli, "Door_58Escape_1", 0x60, 0xA8)
            peli.aja(10)
            self.assertEqual(mittaa_nopeus(peli, 0), 8)


class SadeBonus(unittest.TestCase):
    def ammu(self, vaikea=1, energy=99, max_energy=99, reserve=0, max_reserve=100, br_vaikea=0, hud=0, hyper=0, ladattu=False):
        peli = pelissa(vaikea)
        if ladattu:
            peli.kirjoita("CollectedBeams", 0x1000)
            peli.kirjoita("EquippedBeams", 0x1000)
        peli.aja(20, "oikea")
        peli.aja(4)
        peli.kirjoita("Energy", energy)
        peli.kirjoita("MaxEnergy", max_energy)
        peli.kirjoita("ReserveEnergy", reserve)
        peli.kirjoita("MaxReserveEnergy", max_reserve)
        peli.kirjoita("BR_Vaikea", br_vaikea)
        peli.kirjoita("Missiles", 10)
        peli.kirjoita("MaxMissiles", 10)
        peli.kirjoita("SelectedHUDItem", hud)
        peli.kirjoita("HyperBeam", hyper)
        if ladattu:
            peli.aja(70, "x")
            peli.aja(2)
        else:
            peli.aja(2, "x")
        return peli, peli.lue("SamusProjectile_Damages"), peli.lue("HP_ValkeaSade")

    def test_100_prosenttia_hp_antaa_125x_ja_valkea_bitti(self):
        """Energy == MaxEnergy (ilman varatankkeja) antaa 1,25x vahingon ja HP_ValkeaSade-bitin säteille."""
        peli, vahinko, valkea = self.ammu(vaikea=1, energy=99, max_energy=99, reserve=0, max_reserve=100)
        self.assertEqual(vahinko, 25)
        self.assertEqual(valkea, 1)
        # Ammuksen hävitessä lippu tyhjenee
        peli.aja(90)
        self.assertEqual(peli.lue("HP_ValkeaSade"), 0)

        # Ladattu säde: 60 -> 75
        _, vahinko_l, valkea_l = self.ammu(vaikea=1, energy=99, max_energy=99, ladattu=True)
        self.assertEqual(vahinko_l, 75)
        self.assertEqual(valkea_l, 1)

    def test_ehdot_jolloin_bonus_ei_ole_paalla(self):
        """Vajaa energia, HARD-pomohuone, ohjus, Hyper Beam ja NORMAL eivät saa bonusta."""
        for nimi, asetukset, odotus_vahinko in (
            ("vajaa_energia", dict(energy=98, max_energy=99, reserve=100, max_reserve=100), 20),
            ("hard_pomohuone", dict(br_vaikea=1), 20),
            ("ohjus", dict(hud=1), 100),
            ("hyper_beam", dict(hyper=1), 1000),
            ("normal", dict(vaikea=0), 20),
        ):
            with self.subTest(nimi):
                _, vahinko, valkea = self.ammu(**asetukset)
                self.assertEqual(vahinko, odotus_vahinko)
                self.assertEqual(valkea, 0)


class ValoPulssi(unittest.TestCase):
    def mittaa_valoruutu(self, ovi, vaikea=1, br_vaikea=0):
        peli = pelissa(vaikea)
        if ovi:
            siirry_ovesta(peli, ovi, 0x80, 0x8B)
        peli.kirjoita("BR_Vaikea", br_vaikea)
        peli.aja(5)
        alku = peli.lue("HP_ValoRuutu")
        peli.aja(20)
        return peli.lue("AreaIndex"), peli.lue("HP_ValoRuutu") - alku

    def test_vaaralliset_alueet_pulssaavat_hardissa(self):
        """HP_ValoRuutu kasvaa Norfairissa, Wrecked Shipissä, Maridiassa ja Tourianissa peruspelin HARDissa."""
        for nimi, ovi, alue in (
            ("Norfair", "Door_WarehouseEntrance_2", 2),
            ("WreckedShip", "Door_WreckedShipEntrance_1", 3),
            ("Maridia", "Door_CrabHole_3", 4),
            ("Tourian", "Door_Statues_1", 5),
        ):
            with self.subTest(nimi):
                saatu_alue, kasvu = self.mittaa_valoruutu(ovi, vaikea=1)
                self.assertEqual(saatu_alue, alue)
                self.assertGreater(kasvu, 0, f"HP_ValoRuutu ei kasvanut alueella {nimi}")

    def test_turvalliset_alueet_pomotaistelu_ja_normal_eivat_pulssaa(self):
        """Crateria, Brinstar, Ceres, HARD-pomotaistelu ja NORMAL eivät kasvata HP_ValoRuutu-laskuria."""
        for nimi, ovi, vaikea, br_vaikea in (
            ("Crateria", None, 1, 0),
            ("Brinstar", "Door_GreenBrinstarElev_1", 1, 0),
            ("Ceres", "Door_58Escape_1", 1, 0),
            ("Norfair_pomotaistelu", "Door_WarehouseEntrance_2", 1, 1),
            ("Norfair_NORMAL", "Door_WarehouseEntrance_2", 0, 0),
        ):
            with self.subTest(nimi):
                _, kasvu = self.mittaa_valoruutu(ovi, vaikea=vaikea, br_vaikea=br_vaikea)
                self.assertEqual(kasvu, 0)


class Pakoajat(unittest.TestCase):
    def pakoaika_bcd(self, tstatus, vaikea, br_vaikea=0):
        peli = pelissa(vaikea)
        peli.kirjoita("BR_Vaikea", br_vaikea)
        peli.kirjoita("HackHandler", peli.osoite("SamusTimerHackHandler_HandleTimer") & 0xFFFF)
        peli.kirjoita("TimerStatus", tstatus)
        peli.aja(2)
        return (peli.lue("TimerMinutes", 1) << 8) | peli.lue("TimerSeconds", 1)

    def test_ceres_pakoaika(self):
        self.assertEqual(self.pakoaika_bcd(1, vaikea=1), 0x0045)
        self.assertEqual(self.pakoaika_bcd(1, vaikea=0), 0x0100)

    def test_zebes_pakoaika(self):
        # Myös kun BR_Vaikea == 1 Mother Brainin huoneessa
        peli = pomon_luokse(MOTHER_BRAIN, vaikea=1)
        self.assertEqual(peli.lue("BR_Vaikea"), 1)
        peli.kirjoita("HackHandler", peli.osoite("SamusTimerHackHandler_HandleTimer") & 0xFFFF)
        peli.kirjoita("TimerStatus", 2)
        peli.aja(2)
        bcd = (peli.lue("TimerMinutes", 1) << 8) | peli.lue("TimerSeconds", 1)
        self.assertEqual(bcd, 0x0200)
        self.assertEqual(self.pakoaika_bcd(2, vaikea=0), 0x0300)


class Tayttoasemat(unittest.TestCase):
    def test_energia_asema_hardissa(self):
        """1 missile per 3 HP (ylöspäin pyöristys), YES maksaa ja täyttää, NO ei muuta mitään, 0 ohjuksella ei täytä."""
        # 50/99 HP (puuttuu 49 HP -> ceil(49/3) = 17 ohjusta), YES + kuvakaappaus
        peli = pelissa(1)
        avaa_asema(peli, "Door_Dachora_2", energy=50, max_energy=99, missiles=20, max_missiles=20)
        self.assertEqual((peli.lue("HP_AsemaHinta"), peli.lue("HP_AsemaMaara")), (17, 49))
        peli.kuva("/tmp/hard_energia_asema.png")
        peli.paina("a", jalkeen=60)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (99, 3))

        # Ohjukset eivät riitä täyteen: 5 ohjusta -> +15 HP
        peli = pelissa(1)
        avaa_asema(peli, "Door_Dachora_2", energy=50, max_energy=99, missiles=5, max_missiles=20)
        self.assertEqual((peli.lue("HP_AsemaHinta"), peli.lue("HP_AsemaMaara")), (5, 15))
        peli.paina("a", jalkeen=60)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (65, 0))

        # NO ei muuta mitään
        peli = pelissa(1)
        avaa_asema(peli, "Door_Dachora_2", energy=50, max_energy=99, missiles=20, max_missiles=20)
        peli.paina("oikea", jalkeen=8)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (50, 20))

        # 0 ohjusta -> ei täytä
        peli = pelissa(1)
        avaa_asema(peli, "Door_Dachora_2", energy=50, max_energy=99, missiles=0, max_missiles=20)
        self.assertEqual((peli.lue("HP_AsemaHinta"), peli.lue("HP_AsemaMaara")), (0, 0))
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (50, 0))

    def test_ohjus_asema_hardissa(self):
        """1 HP per 1 missile, pysähtyy 1 HP:hen, ei täytä Super Missilejä, NO ja 1 HP eivät muuta mitään."""
        # 10 HP ja 50 puuttuvaa ohjusta -> kuluttaa 9 HP -> 1 HP jäljellä, +9 ohjusta + kuvakaappaus
        peli = pelissa(1)
        siirry_ovesta(peli, "Door_GreenBrinstarFirefleas_0", 0xC8, 0x8B)
        peli.kirjoita("Energy", 10)
        peli.kirjoita("MaxEnergy", 99)
        peli.kirjoita("Missiles", 0)
        peli.kirjoita("MaxMissiles", 50)
        peli.kirjoita("SuperMissiles", 0)
        peli.kirjoita("MaxSuperMissiles", 10)
        peli.aja(20)
        peli.aja(180, "vasen")
        peli.aja(30)
        self.assertEqual((peli.lue("HP_AsemaHinta"), peli.lue("HP_AsemaMaara")), (9, 9))
        peli.kuva("/tmp/hard_ohjus_asema.png")
        peli.paina("a", jalkeen=60)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles"), peli.lue("SuperMissiles")), (1, 9, 0))

        # NO ei muuta mitään
        peli = pelissa(1)
        avaa_asema(peli, "Door_GreenBrinstarFirefleas_0", energy=50, max_energy=99, missiles=10, max_missiles=50)
        peli.paina("oikea", jalkeen=8)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (50, 10))

        # 1 HP -> ei täytä
        peli = pelissa(1)
        avaa_asema(peli, "Door_GreenBrinstarFirefleas_0", energy=1, max_energy=99, missiles=10, max_missiles=50)
        self.assertEqual((peli.lue("HP_AsemaHinta"), peli.lue("HP_AsemaMaara")), (0, 0))
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (1, 10))

    def test_alus_ja_normal_ovat_ilmaisia(self):
        """Samuksen alus HARDissa sekä molemmat asemat NORMALissa täyttävät ilmaiseksi."""
        # Alus HARDissa
        peli = pelissa(1)
        peli.kirjoita("Energy", 40)
        peli.kirjoita("MaxEnergy", 199)
        peli.kirjoita("Missiles", 5)
        peli.kirjoita("MaxMissiles", 20)
        peli.kirjoita("SuperMissiles", 1)
        peli.kirjoita("MaxSuperMissiles", 10)
        alukselle(peli)
        peli.aja_kunnes(lambda: peli.lue("Energy") == 199 and peli.lue("Missiles") == 20, 600, "b")
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles"), peli.lue("SuperMissiles")), (199, 20, 10))

        # Energy Station NORMALissa: ei vie ohjuksia
        peli = pelissa(0)
        avaa_asema(peli, "Door_Dachora_2", energy=50, max_energy=99, missiles=10, max_missiles=20)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (99, 10))

        # Missile Station NORMALissa: ei vie energiaa
        peli = pelissa(0)
        avaa_asema(peli, "Door_GreenBrinstarFirefleas_0", energy=50, max_energy=99, missiles=10, max_missiles=50)
        peli.paina("a", jalkeen=60)
        self.assertEqual((peli.lue("Energy"), peli.lue("Missiles")), (50, 50))


class Kuolemalaskuri(unittest.TestCase):
    def tallennusvalikko(self, peli, rivi_, *tilat):
        for _ in range(rivi_):
            peli.paina("alas", jalkeen=10)
        peli.paina("a", jalkeen=12)
        for tila in tilat:
            peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == tila)
            peli.paina("a", jalkeen=30 if tila == tilat[-1] else 12)

    def test_kuolema_kasvattaa_laskuria_sramiin_ja_katto_999(self):
        """Kuolema (GameState = $13) kasvattaa HP_Kuolemat ja kirjoittaa heti SRAMiin, katto 999; NORMAL ei kasvata."""
        for alku, odotus, vaikea in ((0, 1, 1), (41, 42, 1), (999, 999, 1), (5, 5, 0)):
            with self.subTest(alku=alku, vaikea=vaikea):
                peli = pelissa(vaikea)
                peli.kirjoita("SaveSlotSelected", 0)
                kirjoita_kuolemat_sram(peli, alku, 0)
                peli.kirjoita("HP_Kuolemat", alku)
                peli.kirjoita("ReserveEnergy", 0)
                peli.kirjoita("Energy", 0)
                peli.aja_pelitilaan(0x13, enintaan=120)
                peli.aja(2)
                self.assertEqual(peli.lue("HP_Kuolemat"), odotus)
                self.assertEqual(lue_kuolemat_sram(peli, 0), odotus)

    def test_kuolema_animaatio_etenee_game_overiin(self):
        """Kuolema-animaatio ei saa jäädä jumiin tilaan $13 vaan etenee Game Overiin ($1A)."""
        peli = pelissa(1)
        peli.kirjoita("SaveSlotSelected", 0)
        kirjoita_kuolemat_sram(peli, 0, 0)
        peli.kirjoita("ReserveEnergy", 0)
        peli.kirjoita("Energy", 0)
        peli.aja_pelitilaan(0x13, enintaan=120)
        peli.aja_pelitilaan(0x1A, enintaan=600)

    def test_samus_data_nayttaa_kuolemat_ja_kopioi_poistaa(self):
        """SAMUS DATA näyttää HARD D:42, ja File Copy / File Clear käsittelevät kuolemat."""
        peli = pelissa(1)
        tallenna(peli, 0)
        kirjoita_kuolemat_sram(peli, 42, 0)
        sram = peli.sram()

        peli = Peli()
        peli.kirjoita_tavut(0x700000, sram)
        peli.aja_pelitilaan(4, hakkaa=("start",))
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja(15)
        peli.kuva("/tmp/hard_samusdata.png")
        ruutu = struct.unpack("<1024H", peli.lue_tavut("MenuTilemap", 0x800))
        # Rivi 7: sarakkeet 3..6 "HARD", sarakkeet 21..30 "DEATHS  42"
        self.assertEqual(list(ruutu[7 * 32 + 3:7 * 32 + 7]), [0x2071, 0x206A, 0x207B, 0x206D])
        self.assertEqual(
            list(ruutu[7 * 32 + 21:7 * 32 + 31]),
            [0x206D, 0x206E, 0x206A, 0x207D, 0x2071, 0x207C, 0x000F, 0x000F, 0x2064, 0x2062],
        )

        # File Copy: paikka A -> paikka B kopioi kuolemat (42)
        self.tallennusvalikko(peli, 3, 8, 0xA, 0xC)
        self.assertEqual(lue_kuolemat_sram(peli, 1), 42)

        # File Clear: paikka A nollaa kuolemat (0)
        peli = Peli()
        peli.kirjoita_tavut(0x700000, sram)
        peli.aja_pelitilaan(4, hakkaa=("start",))
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 4)
        peli.aja(10)
        self.tallennusvalikko(peli, 4, 0x16, 0x18, 0x1A)
        self.assertEqual(lue_kuolemat_sram(peli, 0), 0)

    def test_taukovalikko_map_ja_samus(self):
        """Taukovalikon alakehyksessä lukee HARD ($3B02) ja DEATHS 42 ($3B12) MAP- ja SAMUS-sivuilla, ei NORMALissa."""
        peli = pelissa(1)
        peli.kirjoita("HP_Kuolemat", 42)
        peli.kirjoita("CollectedItems", 0x0004)
        peli.kirjoita("EquippedItems", 0x0004)
        peli.paina("start")
        peli.aja_pelitilaan(0x0F)
        peli.aja(8)
        peli.kuva("/tmp/hard_pause_map.png")
        odotettu_hard = (0x2801, 0x2437, 0x2430, 0x2441, 0x2433, 0x2801)
        odotettu_deaths = (0x2801, 0x2433, 0x2434, 0x2430, 0x2443, 0x2437, 0x2442, 0x2801, 0x2801, 0x2808, 0x2806, 0x2801)
        vram_map = peli.vram()
        self.assertEqual(struct.unpack("<6H", vram_map[0x3B02 * 2:0x3B02 * 2 + 12]), odotettu_hard)
        self.assertEqual(struct.unpack("<12H", vram_map[0x3B12 * 2:0x3B12 * 2 + 24]), odotettu_deaths)

        peli.paina("r", pohjassa=6)
        peli.aja_kunnes(lambda: peli.lue("PauseMenu_MenuIndex") == 1, 120)
        peli.aja(15)
        peli.kuva("/tmp/hard_pause_samus.png")
        vram_samus = peli.vram()
        self.assertEqual(struct.unpack("<6H", vram_samus[0x3B02 * 2:0x3B02 * 2 + 12]), odotettu_hard)
        self.assertEqual(struct.unpack("<12H", vram_samus[0x3B12 * 2:0x3B12 * 2 + 24]), odotettu_deaths)

        # NORMALissa ei piirretä HARDia eikä DEATHSia
        peli_n = pelissa(0)
        peli_n.kirjoita("HP_Kuolemat", 42)
        peli_n.paina("start")
        peli_n.aja_pelitilaan(0x0F)
        peli_n.aja(8)
        vram_n = peli_n.vram()
        self.assertNotEqual(struct.unpack("<6H", vram_n[0x3B02 * 2:0x3B02 * 2 + 12]), odotettu_hard)

    def test_loppuruutu_kuolemat(self):
        """Loppuruutu näyttää kuolemalaskurin (HP_LoppuKuolemat ja DEATHS-sprite-olio) eikä kaadu."""
        peli = pelissa(1)
        tallenna(peli, 0)
        peli.aja_pelitilaan(8)
        peli.kirjoita("SaveSlotSelected", 0)
        peli.kirjoita("HP_Kuolemat", 123)
        kirjoita_kuolemat_sram(peli, 123, 0)
        peli.kirjoita("GameState", 0x26)
        peli.aja_pelitilaan(0x27, enintaan=3600)
        peli.aja_kunnes(lambda: peli.lue("CinematicFunction") == (peli.osoite("RTS_8BDE63") & 0xFFFF), 3600)

        target_smap = peli.osoite("HP_Spritemap_DEATHS") & 0xFFFF
        text_pre = peli.osoite("PreInstruction_CinematicSpriteObject_Text") & 0xFFFF
        loytyi = False
        for _ in range(700):
            peli.aja(1)
            for i in range(16):
                smap = peli.lue(peli.osoite("CinematicSpriteObject_SpritemapPointers") + i * 2)
                if smap == target_smap:
                    pre = peli.lue(peli.osoite("CinematicSpriteObject_PreInstructions") + i * 2)
                    self.assertEqual(pre, text_pre, "DEATHS-sprite-oliolta puuttuu PreInstruction")
                    loytyi = True
                    break
            if loytyi:
                break
        self.assertTrue(loytyi, "Loppuruudun DEATHS-sprite-oliota ei luotu")
        self.assertEqual([peli.lue(peli.osoite("HP_LoppuKuolemat") + k * 2) for k in range(3)], [1, 2, 3])
        nmi0 = peli.lue("NMI_FrameCounter")
        peli.aja(20)
        peli.kuva("/tmp/hard_ending.png")
        self.assertNotEqual(peli.lue("NMI_FrameCounter"), nmi0, "Loppuruutu pysähtyi")


if __name__ == "__main__":
    unittest.main()
