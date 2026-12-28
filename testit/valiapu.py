"""Välihuoneiden vihjepaikat pelkillä napeilla: Samuksen ohjain ja kyvyt, jotka hänellä on huoneessa joka arvonnalla."""
from huoneapu import HuonePeli, vali_ovi_y
from kierros import CROCOMIRE, KRAID

VASTAKKAINEN = {"vasen": "oikea", "oikea": "vasen"}
MORPH, BOMBS, GRAVITY, CHARGE = 0x0004, 0x1000, 0x0020, 0x1000
PAIKKOJA = (1, 2, 3)                        # helppo, perustekniikka, vaikea
VIHJEHUONEET = range(1, 9)


def pahimmat_kyvyt(n):
    """(esineet, säteet): vain ne, joita mikään arvonta ei vie huoneesta n. Puuttuvat ovat poissa kaikki yhtä aikaa."""
    return MORPH | BOMBS | (GRAVITY if n >= 5 else 0), CHARGE


class Ohjain:
    """Samus välihuoneessa n, jonka vihje on paikassa 1-3. Muistia vain luetaan: kaikki liikkeet ovat nappeja."""

    def __init__(self, n, paikka, peli=None, kuvat=None):
        self.n, self.paikka, self.kuvat = n, paikka, kuvat
        self.peli = peli = peli or HuonePeli()
        peli.lataa(peli._lahto)
        peli.kirjoita("BR_VihjeLukko", paikka)
        esineet, sateet = pahimmat_kyvyt(n)
        for nimi, arvo in (("CollectedItems", esineet), ("EquippedItems", esineet), ("CollectedBeams", sateet), ("EquippedBeams", sateet),
                           ("Missiles", 0), ("MaxMissiles", 230),
                           ("SuperMissiles", 5 * (n == KRAID)), ("MaxSuperMissiles", 50 * (n >= KRAID)),
                           ("PowerBombs", 5 * (n == CROCOMIRE)), ("MaxPowerBombs", 50 * (n >= CROCOMIRE))):
            peli.kirjoita(nimi, arvo)
        lahto, peli._lahto = peli._lahto, peli.tallenna()
        try:
            peli.mene(f"Ovi_Vali_{n}", n, y=vali_ovi_y(n))
        finally:
            peli._lahto = lahto
        self.alku = peli.ruutu

    def lue(self, nimi):
        return self.peli.lue(nimi)

    @property
    def x(self):
        return self.lue("SamusXPosition")

    @property
    def y(self):
        return self.lue("SamusYPosition")

    @property
    def liike(self):
        """MovementType: 0 seisoo, 1 juoksee, 2 hyppää, 3 pyörii, 4 on pallona maassa, 6 putoaa, $14 wall jump."""
        return self.lue("MovementType") & 0xFF

    @property
    def maassa(self):
        return self.lue("SamusYDirection") == 0

    @property
    def loytyi(self):
        return self.lue("BR_Vihjeita") > 0

    def tilanne(self):
        return f"huone {self.n} paikka {self.paikka}: x {self.x} ({self.x / 16:.1f}), y {self.y} ({self.y / 16:.1f}), liike {self.liike:02X}"

    def aja(self, ruutuja, *napit):
        for _ in range(ruutuja):
            self.peli.aja(1, *napit)
            if self.kuvat and (self.peli.ruutu - self.alku) % 30 == 0:
                self.peli.kuva(f"{self.kuvat}/{self.n}_{self.paikka}_{self.peli.ruutu - self.alku:04d}.png")

    def kunnes(self, ehto, *napit, enintaan=300):
        """Pitää napit pohjassa, kunnes ehto() on tosi."""
        for _ in range(enintaan):
            if ehto():
                return
            self.aja(1, *napit)
        raise TimeoutError(f"ehto ei täyttynyt {enintaan} ruudussa: {self.tilanne()}")

    def x_kohtaan(self, x, *napit, enintaan=300):
        """Kävelee (tai vierii), kunnes Samuksen x on ohittanut kohdan."""
        suunta = "oikea" if x > self.x else "vasen"
        self.kunnes(lambda: self.x >= x if suunta == "oikea" else self.x <= x, suunta, *napit, enintaan=enintaan)

    def putoa(self, *napit, enintaan=200):
        """Odottaa, että Samus on maassa."""
        self.aja(4, *napit)
        self.kunnes(lambda: self.maassa, *napit, enintaan=enintaan)
        self.aja(4)

    def palloksi(self):
        self.aja(8)                         # vauhdista Samus ei kyykisty
        for _ in range(4):                  # kyykky ja pallo; liian aikainen painallus ei tee mitään
            self.aja(3, "alas")
            self.aja(12)
            if self.liike in (4, 8):
                break
        else:
            raise TimeoutError(f"ei ole pallona: {self.tilanne()}")

    def nouse(self):
        for _ in range(2):
            self.aja(3, "ylos")
            self.aja(12)

    def pommi(self):
        """Pommi, ja odottaa räjähdyksen yli. Samus pompahtaa."""
        self.aja(2, "x")
        self.aja(75)

    def ammu(self, *napit):
        self.aja(6, *napit)
        self.aja(3, *napit, "x")
        self.aja(25, *napit)

    def kunnes_pysahtyy(self, suunta, enintaan=90):
        ennen = None
        for _ in range(enintaan):
            if self.x == ennen:
                return
            ennen = self.x
            self.aja(1, suunta, "a")
        raise TimeoutError(f"seinää ei tullut: {self.tilanne()}")

    def asetu(self, x):
        """Seisoo tarkasti kohdassa x: kävelee lähelle ja korjaa pienin askelin."""
        if abs(self.x - x) > 24:
            self.x_kohtaan(x - 20 if x > self.x else x + 20)
        self.aja(12)
        for _ in range(60):
            if abs(self.x - x) <= 1:
                self.aja(4)
                return
            self.aja(1, "oikea" if self.x < x else "vasen")
            self.aja(3)
        raise TimeoutError(f"kohtaan {x} ei saa asetuttua: {self.tilanne()}")

    def hyppaa(self, suunta, rivi, reuna):
        """Hyppy tasolle, jonka pinta on rivin yläreunassa ja lähin reuna kohdassa reuna: nousee tason viereen ja vasta sitten sen päälle."""
        jalat, merkki = rivi * 16 - 21, 1 if suunta == "oikea" else -1
        self.aja(6)
        for _ in range(60):
            if self.y < jalat:
                break
            self.aja(1, "a", *((suunta,) if (reuna - self.x) * merkki > 12 else ()))
        self.x_kohtaan(reuna + 4 * merkki, "a", enintaan=120)
        self.putoa()
        if abs(self.y - jalat) > 2:
            raise TimeoutError(f"hyppy riville {rivi} ei onnistunut: {self.tilanne()}")

    def ilmassa_palloksi(self, suunta, lento):
        """Hyppy vauhdista ja ilmassa palloksi. Hyppynappi pysyy pohjassa, kunnes pallo on maassa."""
        self.aja(lento, suunta, "a")
        self.aja(2, "alas", "a")
        self.aja(2, "a")
        self.aja(2, "alas", "a")
        self.kunnes(lambda: self.maassa and self.liike == 4, suunta, "a", enintaan=150)

    def valitse_ase(self, numero):
        """HUDista ase: 1 ohjukset, 2 superohjukset, 3 power bombit."""
        for _ in range(6):
            if self.lue("SelectedHUDItem") == numero:
                return
            self.aja(3, "select")
            self.aja(5)
        raise TimeoutError(f"asetta {numero} ei saa valittua: {self.tilanne()}")

    def seinahyppy(self, suunta, viive=4):
        """Samus pyörii ilmassa suuntaan. Seinän vieressä ohjaa poispäin ja hyppää. Hyppynappi jää pohjaan."""
        pois = VASTAKKAINEN[suunta]
        self.aja(8, suunta, "a")
        self.kunnes_pysahtyy(suunta)
        self.aja(viive, pois)
        self.kunnes(lambda: self.liike == 0x14, pois, "a", enintaan=3)

    def mockball(self, suunta="oikea", hyppy=3, lento=11):
        """Juoksusta lyhyt hyppy ja pallo juuri ennen laskeutumista."""
        self.aja(hyppy, suunta, "b", "a")
        self.aja(lento, suunta, "b")
        self.aja(1, "alas", "b")
        self.aja(1, "a", "b")
        self.aja(1, "alas", "b")
        self.kunnes(lambda: self.liike == 4, suunta, "b", enintaan=8)

    def pommihypyt(self, korkeus, huippu=32):
        """Nousee pommeilla suoraan ylös, kunnes y on korkeudella: uusi pommi jokaisen nousun jälkeen."""
        self.aja(1, "x")
        self.kunnes(lambda: self.lue("SamusYDirection") == 1)
        pommit, ennen = {0, huippu}, 1
        for ruutu in range(1500):
            if self.y <= korkeus:
                return
            self.aja(1, *(("x",) if ruutu in pommit else ()))
            suunta = self.lue("SamusYDirection")
            if suunta == 1 and ennen != 1:
                pommit.add(ruutu + huippu)
            ennen = suunta
        raise TimeoutError(f"ei noussut: {self.tilanne()}")

    def kiitos(self):
        """Vihje on kerätty, ja sen viesti suljetaan."""
        if not self.loytyi:
            raise TimeoutError(f"vihjettä ei saatu: {self.tilanne()}")
        self.aja(60)
        self.peli.paina("a")
        self.aja(40)

    def ovelle(self, enintaan=900):
        """Kävellen, hyppien ja ampuen oikeasta ovesta seuraavaan huoneeseen."""
        for ruutu in range(enintaan):
            if self.lue("GameState") != 8:
                return
            self.aja(1, "oikea", *(("a",) if ruutu % 50 < 25 else ()), *(("x",) if ruutu % 10 < 3 else ()))
        raise TimeoutError(f"ovelle ei päästy: {self.tilanne()}")
