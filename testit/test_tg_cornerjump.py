"""Corner jump: käännöksen ja hypyn ikkunat, neuvot ja hyppyjen järjestys."""
import functools
import unittest

import tgapu
from mallitekija import Nauhoitin
import cornerjump               # mallitekija lisää kansion testit/mallit polkuun
import tg

VAPAA, YKSI, KAKSI, KOLME = (tg.TEKNIIKAT.index("cornerjump") * tg.TASOJA + k for k in range(4))


@functools.cache
def viivalla(huone):
    n = Nauhoitin(tgapu.lista(), huone)
    n.kunnes(lambda: n.lue("TG_Kesken"), "oikea")
    return n, n.tallenna()


class CornerJump(unittest.TestCase):
    def aloita(self, huone):
        """Yksi huone testiä kohti: prosessissa voi olla vain yksi peli."""
        self.n, tila = viivalla(huone)
        self.n.lataa(tila)
        return self.n

    def tulos(self):
        return self.n.lue("TGP_Auki"), " ".join(tgapu.palaute(self.n.peli).split())

    def hyppy(self, aiemmin, kaannos, kavely=0, juoksu=("b",)):
        n = self.aloita(YKSI)
        n.kunnes(lambda: n.x >= kavely, "oikea", enintaan=400)
        cornerjump.hyppy(n, 496, aiemmin, kaannos, juoksu)
        n.aja(2)
        return self.tulos()

    def test_ikkuna(self):
        for kavely, juoksu in ((0, ("b",)), (300, ("b",)), (400, ("b",)), (0, ())):
            for aiemmin in (2, 3):
                for kaannos in (4, 5):
                    with self.subTest(kavely=kavely, juoksu=juoksu, aiemmin=aiemmin, kaannos=kaannos):
                        self.assertEqual(self.hyppy(aiemmin, kaannos, kavely, juoksu), (1, ""))

    def test_neuvot(self):
        for aiemmin, kaannos, neuvo in ((1, 4, "TURN BEFORE YOU FALL"), (2, 8, "JUMP SOONER AFTER TURNING"), (6, 9, "TURN CLOSER TO THE EDGE"),
                                        (6, 3, "JUMP A LITTLE LATER")):
            with self.subTest(neuvo=neuvo):
                n = self.aloita(YKSI)
                cornerjump.reunalle(n, 496, aiemmin)
                n.aja(kaannos, "vasen")
                n.aja(8, "a")
                self.assertEqual(self.tulos(), (0, neuvo))

    def test_ilman_kaannosta(self):
        for napit in (("oikea",), ("oikea", "b")):
            with self.subTest(napit=napit):
                self.aloita(YKSI)
                self.n.kunnes(lambda: self.n.y > 200, *napit, enintaan=400)
                self.n.aja(40, "oikea")
                self.assertEqual(self.tulos(), (0, "TURN AT THE EDGE"))

    def test_tavallinen_hyppy_ei_kelpaa(self):
        n = self.aloita(YKSI)
        cornerjump.reunalle(n, 496)
        n.aja(90, "oikea", "a")
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_jarjestys(self):
        """Toinen hyppy ei yksin avaa pylvästä, ja syy kerrotaan."""
        n = self.aloita(KAKSI)
        cornerjump.hyppy(n, 496)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("KJ_Tehty")), (0, 8))
        cornerjump.hyppy(n, 784)
        n.aja(2)
        self.assertEqual((n.lue("TGP_Auki"), n.lue("KJ_Tehty")), (1, 16))
        self.aloita(KAKSI)
        cornerjump.hyppy(n, 496)
        n.peli.kirjoita("KJ_Tehty", 0)
        cornerjump.hyppy(n, 784)
        n.aja(2)
        self.assertEqual(self.tulos(), (0, "START AGAIN AT EDGE 1"))

    def test_maalin_puolella_tehty_hyppy_ei_kelpaa(self):
        """Tasanteelle voi päästä seinähypyillä. Sen reunalta tehty corner jump ei avaa pylvästä, lähtöpuolelta tehty avaa."""
        n = self.aloita(YKSI)
        n.peli.kirjoita("SamusXPosition", 620)
        n.peli.kirjoita("SamusYPosition", 107)
        n.aja(10)
        tasanteella, hyppyja = n.tallenna(), 0
        for juoksu in ((), ("b",)):
            for kaannos in range(556, 568):
                n.lataa(tasanteella)
                n.kunnes(lambda: n.x <= kaannos, "vasen", *juoksu, enintaan=100)
                n.aja(4, "oikea")
                kaantyy = n.liike == 0x0E
                n.aja(40, "oikea", "a")
                hyppyja += kaantyy and n.y < 100
                n.aja(40, "oikea")
                self.assertEqual(n.lue("TGP_Auki"), 0)
        self.assertGreater(hyppyja, 3)
        n.kunnes(lambda: n.x <= 300 or n.lue("SamusYDirection") == 0, "vasen", enintaan=200)
        n.peli.kirjoita("SamusXPosition", 300)
        n.peli.kirjoita("SamusYPosition", 171)
        n.aja(20)
        cornerjump.hyppy(n, 496)
        n.aja(2)
        self.assertEqual(n.lue("TGP_Auki"), 1)

    def test_seinahyppy_kuopasta_ei_kelpaa(self):
        """Kuoppaan putoaminen ja seinähypyllä tasanteelle kiipeäminen ei avaa estettä."""
        n = self.aloita(YKSI)
        cornerjump.reunalle(n, 496, 2)
        n.aja(4, "vasen")
        n.aja(4, "vasen", "a")
        n.kunnes(lambda: n.x >= 550 or n.lue("SamusYDirection") == 0, "oikea", enintaan=60)
        n.aja(2, "vasen")
        n.aja(10, "vasen", "a")
        n.kunnes(lambda: n.x <= 506 or n.lue("SamusYDirection") == 0, "vasen", "a", enintaan=30)
        n.aja(2, "oikea")
        n.aja(35, "oikea", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.liike != 3, "oikea", enintaan=80)
        n.aja(3)
        self.assertEqual(n.lue("TGP_Auki"), 0)

    def test_virheneuvo_nollautuu_radalle_palattaessa(self):
        """Radalle palaaminen nollaa KJ_Kerrottu-lipun, jotta seuraava virhe näyttää uuden neuvon."""
        n = self.aloita(YKSI)
        cornerjump.reunalle(n, 496, 6)
        n.aja(9, "vasen")
        n.aja(2)
        self.assertEqual(self.tulos(), (0, "TURN CLOSER TO THE EDGE"))
        n.kunnes(lambda: n.x < 300, "vasen", enintaan=200)
        n.aja(130)
        cornerjump.reunalle(n, 496, 6)
        n.aja(3, "vasen")
        n.aja(8, "a")
        self.assertEqual(self.tulos(), (0, "JUMP A LITTLE LATER"))

    def test_paluu_ja_oikealle_kaantyminen_eivat_katkaise_putkea(self):
        """Vapaalla tasolla kuopan kautta palaaminen ja radalla oikealle kääntyminen eivät anna virhettä eivätkä nollaa putkea."""
        n = self.aloita(VAPAA)
        cornerjump.hyppy(n, 496)
        self.assertEqual(n.lue("TG_Putki"), 1)
        n.kunnes(lambda: n.y > 220 and n.lue("SamusYDirection") == 0, "vasen", enintaan=200)
        n.aja(5)
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(self.tulos()[1], "")

        n = self.aloita(VAPAA)
        cornerjump.hyppy(n, 496)
        n.kunnes(lambda: n.x <= 565, "vasen", "b", enintaan=60)
        n.aja(12, "vasen", "b", "a")
        n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.x < 496, "vasen", "b", enintaan=100)
        n.aja(12, "oikea")
        self.assertEqual(n.lue("TG_Putki"), 1)
        self.assertEqual(self.tulos()[1], "")


if __name__ == "__main__":
    unittest.main()
