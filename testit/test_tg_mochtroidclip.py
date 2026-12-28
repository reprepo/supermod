"""Mochtroid clip: Mochtroidin jäädytys kyykyssä (rako 20), R-hyppy + alas-ikkuna (1-3 ruutua), seisomaan nousu ja kattojen läpäisy."""
import functools
import unittest

import tgapu
import tg
from mallitekija import Nauhoitin
import mochtroidclip as mc

VAPAA, KAYTAVA, KAKSI = (tg.huoneen_numero(f"mochtroidclip_{t}") for t in (1, 2, 3))
LAPI = "THROUGH THE CEILING"
NOUSE = "STAND UP FIRST"
POHJAAN = "HOLD JUMP LONGER"
KORKEA = "FREEZE WHILE CROUCHED"
TAPOIT = "TOO MANY SHOTS"


@functools.cache
def tilanne(huone, valmistelu):
    n = Nauhoitin(tgapu.lista(), huone)
    valmistelu(n)
    return n, n.tallenna()


def tilanteesta(huone, valmistelu):
    n, tila = tilanne(huone, valmistelu)
    n.lataa(tila)
    return n


def alussa(n):
    n.aja(5)


def jaassa(n):
    n.kunnes(lambda: n.x >= 268, "oikea")
    mc.jaadyta(n)


def paalla(n):
    jaassa(n)
    n.aja(2, "r")
    n.aja(2, "a")
    n.aja(8, "a", "alas")
    n.aja(20, "alas")


class Jaadytys(unittest.TestCase):
    def test_nelja_laukausta_jaadyttaa_ja_viides_tappaa(self):
        n = tilanteesta(VAPAA, alussa)
        n.kunnes(lambda: n.x >= 268, "oikea")
        n.aja(4, "alas")
        n.aja(6)
        n.kunnes(lambda: abs(n.lue("Enemy_XPosition") - n.x) <= 1 and abs(n.lue("Enemy_YPosition") - n.y) <= 1)
        for i in range(3):
            n.aja(2, "r", "x")
            n.aja(14, "r")
            self.assertEqual(n.lue("Enemy_freezeTimer"), 0, f"ei vielä jäädy laukauksella {i + 1}")
        n.aja(2, "r", "x")
        n.aja(14, "r")
        self.assertGreater(n.lue("Enemy_freezeTimer"), 0)
        self.assertEqual(n.lue("Enemy_YPosition"), 10 * 16 + 32)
        # Viides laukaus tappaa ja kertoo syyn
        n.aja(2, "r", "x")
        n.aja(14, "r")
        self.assertEqual(n.lue("Enemy_health"), 0)
        self.assertEqual(tgapu.palaute(n.peli), TAPOIT)

    def test_seisten_jaadytys_on_liian_korkealla_ja_sulaa_pian(self):
        n = tilanteesta(VAPAA, alussa)
        n.kunnes(lambda: n.x >= 268, "oikea")
        n.kunnes(lambda: abs(n.lue("Enemy_XPosition") - n.x) <= 1 and abs(n.lue("Enemy_YPosition") - n.y) <= 1)
        for _ in range(5):
            n.aja(2, "x")
            n.aja(14)
            if n.lue("Enemy_freezeTimer"):
                break
        self.assertGreater(n.lue("Enemy_freezeTimer"), 0)
        self.assertEqual(tgapu.palaute(n.peli), KORKEA)
        n.aja(60)
        self.assertEqual(n.lue("Enemy_freezeTimer"), 0)


class HyppyPaalle(unittest.TestCase):
    def test_alas_ikkuna_on_kolme_ruutua(self):
        tulokset = []
        for d in range(0, 6):
            n = tilanteesta(VAPAA, jaassa)
            n.aja(2, "r")
            for t in range(30):
                napit = (["a"] if t < 10 else []) + (["alas"] if t >= d else [])
                n.aja(1, *napit)
            paasi = n.y == 164 and n.lue("SamusYRadius") == 16
            tulokset.append((d, paasi, tgapu.palaute(n.peli)))
        self.assertEqual([p for _, p, _ in tulokset], [False, True, True, True, False, False])
        self.assertEqual(tulokset[0][2], "EARLY")
        self.assertEqual(tulokset[1][2], "GOOD")
        self.assertEqual(tulokset[3][2], "GOOD")
        self.assertEqual(tulokset[4][2], "LATE")

    def test_ilman_kulmanappia_ei_paase_paalle_mutta_seisten_paasee(self):
        # Neutraali kyykky (ei R/L) nostaa +10 px eikä pääse päälle
        n = tilanteesta(VAPAA, jaassa)
        n.aja(4)  # irrottaa R:n -> palaa neutraaliin kyykkyyn $27
        self.assertEqual(n.lue("Pose"), 0x27)
        n.aja(2, "a")
        n.aja(8, "a", "alas")
        n.aja(20, "alas")
        self.assertNotEqual(n.y, 164)
        self.assertIn("IN CROUCH", tgapu.palaute(n.peli))

        # Seisten (ei +10 px nostoa) pääsee päälle, kunhan Mochtroid on jäätynyt oikeaan rakoon (20)
        n = tilanteesta(VAPAA, jaassa)
        n.aja(4, "ylos")
        n.aja(4)
        n.aja(2, "a")
        n.aja(8, "a", "alas")
        n.aja(20, "alas")
        self.assertEqual((n.y, n.lue("SamusYRadius")), (164, 16))

    def test_hyppynappia_on_pidettava_paalle_hypyssa(self):
        n = tilanteesta(VAPAA, jaassa)
        n.aja(2, "r")
        n.aja(2, "a")
        n.aja(2, "a", "alas")  # yhteensä vain 4 ruutua a:ta
        n.aja(25, "alas")
        self.assertNotEqual(n.y, 164)
        self.assertEqual(tgapu.palaute(n.peli), POHJAAN)

    def test_vain_rako_20_toimii_koko_ketjussa(self):
        toimi = []
        for rako in range(18, 23):
            n = tilanteesta(VAPAA, jaassa)
            ey = 10 * 16 + 12 + rako
            n.peli.kirjoita("Enemy_YPosition", ey)
            n.peli.kirjoita("Enemy_freezeTimer", 400)
            n.aja(2, "r")
            n.aja(2, "a")
            n.aja(8, "a", "alas")
            n.aja(20, "alas")
            if n.y == ey - 12 - 16 and n.lue("SamusYRadius") == 16:
                n.aja(4, "ylos")
                n.aja(4)
                n.aja(25, "a")
                if n.y + n.lue("SamusYRadius") <= 10 * 16 - 16:
                    toimi.append(rako)
        self.assertEqual(toimi, [20])


class KlippiKatosta(unittest.TestCase):
    def test_kyykysta_ei_paase_vaan_pitaa_nousta(self):
        n = tilanteesta(VAPAA, paalla)
        self.assertEqual((n.y, n.lue("SamusYRadius")), (164, 16))
        n.aja(4, "a")
        self.assertEqual(tgapu.palaute(n.peli), NOUSE)
        self.assertEqual(n.y, 164)

    def test_ylos_ja_hyppy_vie_lapi_lyhyt_ei(self):
        n = tilanteesta(VAPAA, paalla)
        n.aja(4, "ylos")
        n.aja(4)
        n.aja(4, "a")
        n.aja(25)
        self.assertEqual(tgapu.palaute(n.peli), POHJAAN)
        self.assertEqual(n.lue("TG_Putki"), 0)

        n = tilanteesta(VAPAA, paalla)
        n.aja(4, "ylos")
        n.aja(4)
        n.aja(25, "a")
        self.assertEqual(tgapu.palaute(n.peli), LAPI)
        self.assertEqual(n.lue("TG_Putki"), 1)

    def test_eteen_kavely_nostaa_myos(self):
        n = tilanteesta(VAPAA, paalla)
        n.aja(2, "oikea")
        n.aja(25, "a")
        self.assertEqual(tgapu.palaute(n.peli), LAPI)
        self.assertEqual(n.lue("TG_Putki"), 1)


class PalautusJaTaso3(unittest.TestCase):
    def test_viiva_palauttaa_mochtroidit_kaatumatta(self):
        """Testaa pelin Mochtroid-palautusbugin korjauksen myös tason 3 kahdella Mochtroidilla ja tapon jälkeen."""
        for huone, slotit in ((VAPAA, (0,)), (KAKSI, (0, 0x40))):
            with self.subTest(huone=huone):
                n = tilanteesta(huone, alussa)
                for _ in range(3):
                    n.kunnes(lambda: n.x > 80, "oikea")
                    n.aja(15)
                    # Tapa Mochtroidit kesken kierroksen, jos ollaan toisella kierroksella
                    for s in slotit:
                        n.peli.kirjoita(n.peli.osoite("Enemy_health") + s, 0)
                    n.kunnes(lambda: n.x < 56, "vasen")
                    n.kunnes(lambda: n.x > 80, "oikea")
                    n.aja(20)
                    for s in slotit:
                        self.assertEqual(n.peli.lue(n.peli.osoite("Enemy_health") + s), 100)
                        self.assertNotEqual(n.peli.lue(n.peli.osoite("Enemy_instList") + s), 0)

    def test_taso3_keskikaytavasta_paasee_takaisin_alkuun(self):
        """Keskikäytävästä voi pudota murenevien laattojen läpi takaisin alkuun, muttei hypätä alhaalta ylös."""
        n = tilanteesta(KAKSI, alussa)
        # Alhaalta murenevien kohdalla ei pääse läpi
        n.kunnes(lambda: n.x >= 184, "oikea")
        n.aja(25, "a")
        self.assertGreater(n.y, 25 * 16)
        # Klippaa keskikäytävään, kävele vasemmalle mureneville -> putoaa alakäytävään -> alkuun
        n.kunnes(lambda: n.x >= 280, "oikea")
        mc.klippaa(n, 26 * 16, slotti=0)
        self.assertLess(n.y, 25 * 16)
        n.kunnes(lambda: n.x <= 184, "vasen")
        n.kunnes(lambda: n.y > 26 * 16, enintaan=120)
        n.kunnes(lambda: n.x <= 48, "vasen", enintaan=300)
        self.assertLessEqual(n.x, 48)

    def test_molemmilla_sloteilla_on_oma_bitti(self):
        """Slotti 0 käyttää bittiä 0 (1) ja slotti $40 bittiä 1 (2): tason 3 ylemmän tapon jälkeen alempikin neuvoo."""
        n = tilanteesta(KAKSI, alussa)
        n.kunnes(lambda: n.x >= 280, "oikea")
        mc.klippaa(n, 26 * 16, slotti=0)
        self.assertEqual(n.lue("MC_Jaassa") & 1, 1)
        n.peli.kirjoita(n.peli.osoite("Enemy_health") + 0x40, 0)
        n.aja(5)
        self.assertEqual(n.lue("MC_Kuollut"), 2)
        self.assertEqual(tgapu.palaute(n.peli), "TOO MANY SHOTS")
        n.peli.kirjoita("TG_PalkkiAika", 1)
        n.kunnes(lambda: n.x <= 184, "vasen")
        n.kunnes(lambda: n.y > 26 * 16, enintaan=120)
        n.peli.kirjoita(n.peli.osoite("Enemy_health"), 0)
        n.aja(5)
        self.assertEqual(n.lue("MC_Kuollut"), 3)
        self.assertEqual(tgapu.palaute(n.peli), "TOO MANY SHOTS")


if __name__ == "__main__":
    unittest.main()
