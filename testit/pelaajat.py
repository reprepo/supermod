"""Automaattiset pelaajat, jotka voittavat HARD-pomon ladatulla säteellä ilman ammuksia.

Pelaaja lukee pelin muistia mutta ei kirjoita sinne taistelun aikana mitään: se vain painaa nappeja. Taistelu on jaettu kahtia
raivon alusta, jotta yksikään testi ei kestä kauan. Jälkimmäinen osa jatkaa siitä, mihin edellinen päättyi (peli.alkuun).

Mittaukset siemenittäin: SUUNNITELMA.md, osio Avoimet kysymykset."""
from ajuri import rakenna
from kierros import DRAYGON, MOTHER_BRAIN, aloita_kierros, kulje, mother_brainin_toiseen_vaiheeseen
from v2apu import ammukset, etumerkilla, osoite

LADATTU = 61                            # latauksen laskuri, kun laukaus on varmasti ladattu
KUOLEMA = range(0x13, 0x1B)             # GameState
LATTIALLA = 0xC3                        # Samuksen korkeus Mother Brainin huoneen lattialla


def energia(peli):
    return peli.lue("Energy") + peli.lue("ReserveEnergy")


def pelaa(peli, pelaaja, ehto, enintaan):
    """Pelaa, kunnes ehto täyttyy. Samus ei saa kuolla eikä käyttää ammuksia."""
    for _ in range(enintaan):
        peli.aja(1, *pelaaja.napit())
        assert peli.lue("GameState") not in KUOLEMA, "Samus kuoli: " + peli.tilanne()
        assert peli.lue("SelectedHUDItem") == 0, "pelaaja käyttää vain sädettä"
        if ehto():
            return
    raise AssertionError(f"taistelu ei edennyt {enintaan} ruudussa: " + peli.tilanne())


def tyhjenna_ammukset(peli):
    for nimi in ("Missiles", "SuperMissiles", "PowerBombs"):
        peli.kirjoita(nimi, 0)


class DraygoninPelaaja:
    """Juoksee syöksyn alta sen menosuuntaan ja menee limahyökkäyksessä vatsan alle. Vain vatsaan voi osua, eikä se satuta."""
    VATSA = (-18, -13, 18, 30)                                  # vasen, ylä, oikea, ala, kun Draygon katsoo vasemmalle
    KILVET = ((-59, -66, 3, -30), (16, 1, 60, 53), (-28, -37, 61, -10))
    # Laukauksen suunta: lähtöpaikka Samuksesta ja nappi suunnan lisäksi
    LAUKAUKSET = {(0, -1): (2, -19, ()), (1, -1): (15, -22, ("r",)), (1, 0): (15, -5, ()), (1, 1): (15, 0, ("l",))}
    SADE = 9                                                    # laukauksen säde
    VIIVE = 2                                                   # ruutuja tähtäyksestä laukaukseen
    PAKO = 90                                                   # näin kauas syöksyn alimmasta kohdasta
    OTE = ("MovingToTargetPosition", "RisingSpiralMovement", "TailWhip", "FinalSpanking_Start", "FinalSpanking_Ongoing",
           "FlailTail_FlyStraightUp", "FlyStraightUp")

    def __init__(self, peli):
        self.peli, self.ruutu, self.edellinen, self.laukaus, self.pohja, self.puoli = peli, 0, None, None, None, 1
        nimi = lambda loppu: osoite(peli, "Function_DraygonBody_" + loppu)
        suunnat = (("Right", 1), ("Left", -1))
        self.ote = {nimi("GrabbedSamus_" + vaihe) for vaihe in self.OTE}
        self.syoksy = {nimi(f"Swoop{puoli}_{vaihe}"): suunta for puoli, suunta in suunnat
                       for vaihe in ("Setup", "Descending", "Apex", "Ascending")}
        self.syoksyn_alku = {nimi(f"Swoop{puoli}_Setup") for puoli, _ in suunnat}
        self.lasku = {nimi(f"Swoop{puoli}_Descending") for puoli, _ in suunnat}
        self.lima = {nimi(f"Goop{puoli}_{vaihe}"): suunta for puoli, suunta in suunnat
                     for vaihe in ("Setup", "MoveUntilSamusInRange", "FiringGoops", "MoveUntilOffScreen")}
        self.tanssi = {nimi("FightIntro_InitialDelay"), nimi("FightIntro_Dance")}
        self.jahti = nimi("ChaseSamus")                         # ammukset menevät silloin Draygonin läpi

    def rata(self, funktio, x, y, nopeus):
        """Draygonin paikat seuraavilla ruuduilla. Syöksyn korkeudet ovat pelin omassa taulukossa."""
        lue, suunta = self.peli.lue, self.syoksy.get(funktio)
        if not suunta or funktio in self.syoksyn_alku:
            return [(x + nopeus[0] * n, y + nopeus[1] * n) for n in range(60)]
        korkeudet, kohta = self.peli.osoite("DraygonSwoopYPositions"), lue("DraygonBody_swoopYPositionIndex")
        kesto, laskee = lue("DraygonBody_swoopDuration"), funktio in self.lasku
        vauhti = lue("DraygonBody_XSpeed") + lue("DraygonBody_XSubSpeed") / 65536
        x += lue("Enemy_XSubPosition") / 65536
        rata = [(x, y)]
        for _ in range(60):
            rata.append((x, etumerkilla(lue(korkeudet + max(0, min(kohta, kesto - 4))))))
            x += suunta * vauhti
            kohta += -4 if laskee else 4
            if laskee and kohta <= 0:                           # pohjalla peli laskee nousulle uuden vauhdin
                laskee, kohta, vauhti = False, 0, (0x2A0 - x if suunta > 0 else x + 0x50) / (kesto / 4)
        return rata

    def tahtaa(self, sx, sy, rata, oikealle):
        """Napit laukaukseen, joka osuu vatsaan ensimmäisenä, tai None."""
        osuu = lambda alue, x, y, sade: alue[0] - sade < x < alue[2] + sade and alue[1] - sade < y < alue[3] + sade
        paras = None
        for (mx, my), (ax, ay, lisa) in self.LAUKAUKSET.items():
            for puoli in (1, -1) if mx else (1,):
                for n in range(1, 42):
                    matka = 3.4 * n + .006 * n * n if mx and my else 4.2 * n + .03 * n * n
                    x, y = sx + puoli * (ax + mx * matka), sy + ay + my * matka
                    if not (0x10 < x < 0x1F0 and 0 <= y <= 0x1C8):
                        break
                    dx, dy = x - rata[n + self.VIIVE][0], y - rata[n + self.VIIVE][1]
                    if oikealle:
                        dx = -dx
                    if osuu(self.VATSA, dx, dy, self.SADE):
                        if paras is None or n < paras[0]:
                            paras = n, (("oikea" if puoli > 0 else "vasen",) if mx else ("ylos",)) + lisa
                        break
                    if any(osuu(kilpi, dx, dy, self.SADE + 4) for kilpi in self.KILVET):
                        break
        return paras and paras[1]

    def napit(self):
        lue = self.peli.lue
        self.ruutu += 1
        funktio, lataus = lue("DraygonBody_function"), lue("SamusProjectile_FlareCounter")
        sx, sy = lue("SamusXPosition"), lue("SamusYPosition")
        x, y = (etumerkilla(lue(f"Enemy_{k}Position")) for k in "XY")
        nopeus = (x - self.edellinen[0], y - self.edellinen[1]) if self.edellinen else (0, 0)
        if abs(nopeus[0]) > 12 or abs(nopeus[1]) > 16:          # siirtyi kerralla uuteen paikkaan
            nopeus = 0, 0
        self.edellinen = x, y
        if funktio in self.ote:                                 # rimpuilee irti
            self.laukaus = None
            return ["vasen" if self.ruutu % 2 else "oikea"] + ["x"] * (lataus <= LADATTU)
        if self.laukaus:                                        # tähtäys on jo alkanut: vielä ruutu, ja sitten nappi ylös
            vaihe, suunta = self.laukaus
            self.laukaus = (vaihe - 1, suunta) if vaihe else None
            return [*suunta] + ["x"] * vaihe
        nakyy = (-30 < x - lue("Layer1XPosition") < 286) and (-30 < y - lue("Layer1YPosition") < 250)
        if funktio != self.jahti and lataus >= LADATTU and nakyy:
            suunta = self.tahtaa(sx, sy, self.rata(funktio, x, y, nopeus), lue("DraygonBody_facingDirection"))
            if suunta:
                self.laukaus = 1, suunta
                return [*suunta, "x"]
        return ["x"] + self.kulje(max(0x40, min(0x1C0, self.kohde(funktio, sx, x))) - sx)

    def kohde(self, funktio, sx, x):
        syoksy, lima = self.syoksy.get(funktio), self.lima.get(funktio)
        if syoksy:                                              # syöksy tähtää siihen, missä Samus oli sen alkaessa
            if funktio in self.syoksyn_alku or self.pohja is None:
                self.pohja = sx
            return self.pohja + syoksy * self.PAKO
        self.pohja = None
        if funktio in self.tanssi or abs(x - sx) > 0xE0:        # tykit osuvat paikallaan seisovaan
            if abs(sx - 0x100) > 40:
                self.puoli = -1 if sx > 0x100 else 1
            return sx + 40 * self.puoli
        return x + lima * 14 if lima else 0x100

    @staticmethod
    def kulje(matka):
        return ["oikea" if matka > 0 else "vasen", "b"] if abs(matka) > 8 else []


class MotherBraininPelaaja:
    """Hyppii ja ampuu vinosti päähän. Väistää säteen, renkaat ja happoaukot kävelemällä."""
    KOTI = 0xB0
    HYPPY = 24                                                  # ruutuja nappi pohjassa
    PAAN_SADE = 16
    ASENNOT = 0x11 * 0x8000 + 0x3629 + 3                        # PoseDefinitions ROMissa: mihin suuntaan asennosta ammutaan
    VASEN, YLAVASEN = 7, 8
    RENKAAT = "V2_MB_Ammus_Rengas", "EnemyProjectile_MotherBrainOnionRings"

    def __init__(self, peli):
        self.peli, self.hyppy, self.puoli, self.korkeus = peli, 0, 1, None
        self.asennot = rakenna.ROM.read_bytes()[self.ASENNOT:self.ASENNOT + 8 * 0xFD:8]

    def aukot(self):
        """Lattian sarakkeet, jotka hehkuvat tai ovat hapolla."""
        alku = self.peli.osoite("LevelData") + 2 * 13 * 64
        return {x for x in range(5, 15) if self.peli.lue(alku + 2 * x) & 0x3FF in (0x320, 0x321)}

    def kohde(self, sx):
        lue = self.peli.lue
        kohde = self.KOTI
        if lue("V2_MB_SadePaalla"):
            kohde = 0x88 if lue("V2_MB_SadePuoli") else 0xC4
        elif any(ammukset(self.peli, rengas) for rengas in self.RENKAAT):
            if abs(sx - self.KOTI) > 20:
                self.puoli = -1 if sx > self.KOTI else 1
            kohde = sx + 30 * self.puoli
        aukot = self.aukot()
        turvassa = [16 * x + 8 for x in range(7, 14) if not {x - 1, x, x + 1} & aukot] if aukot else []
        if turvassa and min(abs(kohde - x) for x in turvassa) > 10:
            kohde = min(turvassa, key=lambda x: abs(x - kohde))
        return kohde

    def osuu(self, sx, sy, suunta):
        """Osuuko nyt lähtevä laukaus päähän."""
        x, y = (self.peli.lue(self.peli.osoite(f"Enemy_{k}Position") + 0x40) for k in "XY")
        if suunta == self.VASEN:
            return sx > x and abs(sy - 7 - y) < self.PAAN_SADE
        return suunta == self.YLAVASEN and any(
            abs(sx - 15 - matka - x) < self.PAAN_SADE and abs(sy - 22 - matka - y) < self.PAAN_SADE
            for matka in (3.5 * n for n in range(39)))

    def napit(self):
        lue = self.peli.lue
        sx, sy, lataus = lue("SamusXPosition"), lue("SamusYPosition"), lue("SamusProjectile_FlareCounter")
        nousu = max(-8, min(8, sy - (sy if self.korkeus is None else self.korkeus)))
        self.korkeus = sy
        matka = self.kohde(sx) - sx
        napit = (["oikea" if matka > 0 else "vasen"] if abs(matka) > 6 else []) + ["b"] * bool(lue("V2_MB_SadePaalla"))
        if lataus >= LADATTU:                                   # tähtää koko ajan ja laukaisee vasta, kun asento on oikea
            napit.append("r")
            if "oikea" not in napit and lue("PoseXDirection", 1) != 4:
                napit.append("vasen")
        if not (lataus >= LADATTU and self.osuu(sx, sy + nousu, self.asennot[lue("Pose")])):
            napit.append("x")
        if lataus >= 50 and sy >= LATTIALLA - 1 and not self.hyppy:
            self.hyppy = self.HYPPY
        if self.hyppy:
            self.hyppy -= 1
            napit.append("a")
        return napit


def raivossa(peli):
    return lambda: peli.lue("V2_Vaihe") == 2


def draygon_raivoon(peli):
    aloita_kierros(DRAYGON, peli)
    peli.kirjoita("BR_Vaikea", 1)
    assert kulje(peli, "oikea")
    tyhjenna_ammukset(peli)
    pelaa(peli, DraygoninPelaaja(peli), raivossa(peli), 60 * 240)


def mother_brain_raivoon(peli):
    """Ensimmäinen vaihe ohitetaan: lasi hajoaa vain ohjuksilla."""
    aloita_kierros(MOTHER_BRAIN, peli)
    peli.kirjoita("BR_Vaikea", 1)
    assert kulje(peli, "oikea")
    mother_brainin_toiseen_vaiheeseen(peli)
    tyhjenna_ammukset(peli)
    pelaa(peli, MotherBraininPelaaja(peli), raivossa(peli), 60 * 180)
