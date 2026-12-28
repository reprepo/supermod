"""Training Groundsin huoneet ja mallisuoritukset asm-muotoon.

  tg.py --ulos <kansio>       kirjoittaa tg_huoneet.asm:n ja pakatut kentät ja nauhat

Tekniikka on mukana, kun tiedosto src/tg/tekniikat/<nimi>.asm on olemassa, ja taso, kun huoneet/tg/<nimi>_<taso>.txt on olemassa.
Muodot on kuvattu tiedostossa src/tg/LUEMINUT.md.
"""
import argparse
import re
import sys
import zlib
from pathlib import Path

import huoneet
from huoneet import Karttavirhe, RUUTU, TYYPIT
from huoneet_pakkaus import pakkaa

REPO = Path(__file__).resolve().parent.parent
KARTAT = REPO / "huoneet/tg"
MALLIT = REPO / "mallit"
HAAMUT = MALLIT / "haamut"             # mallien paikat ja asennot: testit/haamutekija.py
KOODI = REPO / "src/tg/tekniikat"
# Tekniikan nimi koodissa ja listassa (enintään 18 merkkiä). Järjestys on sama kuin tallennuksessa: sitä ei saa muuttaa julkaisun jälkeen.
# Paikat 34- ovat luettelosta "Kaikki speedrunien tekniikat" (SUUNNITELMA.md). Tekniikka näkyy listassa vasta, kun sen koodi on olemassa.
NIMET = {
    "walljump": "WALL JUMP", "bombjump": "BOMB JUMP", "mockball": "MOCKBALL", "shinespark": "SHINESPARK",
    "shortcharge": "SHORT CHARGE", "yksiseina": "ONE-WALL JUMP", "vinobomb": "DIAGONAL BOMB JUMP", "springball": "SPRING BALL JUMP",
    "gateglitch": "GATE GLITCH", "xrayclimb": "X-RAY CLIMB", "crystalflash": "CRYSTAL FLASH", "charge": "CHARGE COMBOS",
    # erä A
    "crouchjump": "CROUCH JUMP", "midairmorph": "MID-AIR MORPH", "damageboost": "DAMAGE BOOST", "gravityjump": "GRAVITY JUMP",
    "doublebomb": "DOUBLE BOMB JUMP", "speedball": "SPEEDBALL",
    # erä B
    "cwj": "CONT. WALL JUMP", "cwbj": "CHAINED BOMB JUMP", "ceilingbomb": "CEILING BOMB JUMP", "moonfall": "MOONFALL",
    "grapplejump": "GRAPPLE JUMP", "kraidquick": "KRAID QUICK KILL",
    # erä C. Ice clip on X-Ray climbin jatko
    "tempblue": "TEMPORARY BLUE", "spikesuit": "SPIKE SUIT", "crystalspark": "CRYSTAL SPARK", "iceclip": "X-RAY CLIMB",
    "murderbeam": "MURDER BEAM",
    "loppujumps": "JUMPS FINAL", "loppuball": "BALL FINAL", "loppuspeed": "SPEED FINAL", "lopputricks": "TRICKS FINAL",
    "finaali": "GRAND FINAL",
    # MOVES
    "armpump": "ARM PUMPING", "stopdime": "STOP ON A DIME", "quickdrop": "QUICK DROP", "gapskip": "GAP SKIP",
    "cornerjump": "CORNER JUMP", "hypojump": "HYPO JUMP", "whomple": "WHOMPLE JUMP", "rjump": "R-JUMP",
    # ROUTES
    "bounceball": "BOUNCE BALL", "sidebomb": "HORIZ. BOMB JUMP", "lavadive": "LAVA DIVE", "hellrun": "HELL RUN",
    "suitless": "SUITLESS MARIDIA", "waterwall": "WATER WALL JUMP", "frozenclimb": "FROZEN ENEMY CLIMB",
    # SHOTS
    "pseudoscrew": "PSEUDO SCREW", "heroshot": "HERO SHOT", "bombspread": "BOMB SPREAD", "wraparound": "WRAP-AROUND SHOT",
    "hitboxing": "HITBOXING", "kago": "KAGO", "xplasma": "X-PLASMA",
    # CLIPS
    "mochtroidclip": "MOCHTROID CLIP", "ceilingclip": "CEILING CLIP", "grappleclip": "GRAPPLE CLIP", "moondance": "MOONDANCE",
    "frogspeedway": "FROG SPEEDWAY",
    # SPARKS
    "midairspark": "MID-AIR SPARK", "sparkcarry": "SHINECHARGE CARRY", "speedkeep": "SPEEDKEEP", "chainblue": "CHAIN TEMP. BLUE",
    "bluesuit": "BLUE SUIT", "flashsuit": "FLASH SUIT", "slopespark": "SLOPE SPARK", "grapplehang": "GRAPPLE-BOMB HANG",
    # BOSSES
    "phantoon": "PHANTOON DOPPLER", "crocomire": "CROCOMIRE KILL", "ridley": "RIDLEY X-FACTOR", "botwoon": "BOTWOON X-FACTOR",
    "draygongrapple": "DRAYGON GRAPPLE", "draygonspark": "DRAYGON SPARK", "goldentorizo": "GOLDEN TORIZO", "pauseabuse": "PAUSE ABUSE",
    # TOURIAN
    "zebetiteskip": "ZEBETITE SKIP", "zebetitekill": "ZEBETITE 10 SHOTS", "babyskip": "BABY SKIP", "standup": "STANDUP GLITCH",
    # GLITCHES
    "xmode": "X-MODE", "superjump": "SUPERJUMP", "rmode": "R-MODE", "gmode": "G-MODE", "grappleteleport": "GRAPPLE TELEPORT",
    "gtcode": "GT CODE", "doorskip": "DOORSKIP", "spacetime": "SPACETIME BEAM", "chainsaw": "CHAINSAW BEAM",
}
TEKNIIKAT = tuple(NIMET)
# Lopputasot ovat listassa tekniikoita, joiden tasot ovat osia: kello käy osasta toiseen, ja ovia taaksepäin ei ole.
# Sivun lopputaso aukeaa, kun sivun muut tekniikat on läpäisty tasolla VAADITTU_TASO, ja finaali, kun muut lopputasot on läpäisty.
LOPUT = TEKNIIKAT[29:34]        # !TG_LoppuEka ja !TG_Loppuja
FINAALI = LOPUT[-1]
OSIA = {"loppujumps": 4, "loppuball": 4, "loppuspeed": 3, "lopputricks": 5, "finaali": 4}     # keskeneräinen ei näy listassa, 0 = määrä on auki
VAADITTU_TASO = 4
# Huoneet ovat valmiina, mutta tekniikka ei ole listassa eikä lopputason vaatimuksissa. Ennätyspaikka säilyy.
PIILOSSA = ()
# Listassa, mutta ei lopputason vaatimuksissa: selvästi muita vaikeampi, tai tullut sen jälkeen, kun lopputaso julkaistiin. Muuten uusi
# tekniikka lukitsisi lopputason niiltä, jotka ovat jo avanneet sen mutta eivät ole läpäisseet siitä yhtään osaa.
EI_VAADITA = ()
# Tekniikan tasot jatkuvat toisessa tekniikassa: sama rivi listassa, tasot 6- ja ovi tasolta 5. Ennätyspaikka ja koodi ovat omat.
# Listan tekstit (TG_Jatkonimet, src/tg/lista.asm) riittävät yhdelle jatkolle.
JATKOT = {"xrayclimb": "iceclip"}
# Listan sivut. Tekniikka näkyy, kun sen koodi on olemassa, ja tyhjä sivu jää pois.
SIVUT = {
    "JUMPS": ("walljump", "crouchjump", "yksiseina", "springball", "gravityjump", "damageboost", "grapplejump", "cwj",
              "loppujumps"),
    "BALL": ("mockball", "midairmorph", "bombjump", "doublebomb", "vinobomb", "cwbj", "ceilingbomb", "speedball",
             "loppuball"),
    "SPEED": ("shinespark", "shortcharge", "tempblue", "spikesuit", "crystalspark", "loppuspeed"),
    "TRICKS": ("gateglitch", "xrayclimb", "crystalflash", "charge", "moonfall", "kraidquick", "murderbeam",
               "lopputricks", "finaali"),
    "MOVES": ("armpump", "stopdime", "quickdrop", "gapskip", "cornerjump", "hypojump", "whomple", "rjump"),
    "ROUTES": ("bounceball", "sidebomb", "lavadive", "hellrun", "suitless", "waterwall", "frozenclimb"),
    "SHOTS": ("pseudoscrew", "heroshot", "bombspread", "wraparound", "hitboxing", "kago", "xplasma"),
    "CLIPS": ("mochtroidclip", "ceilingclip", "grappleclip", "moondance", "frogspeedway"),
    "SPARKS": ("midairspark", "sparkcarry", "speedkeep", "chainblue", "bluesuit", "flashsuit", "slopespark", "grapplehang"),
    "BOSSES": ("phantoon", "crocomire", "ridley", "botwoon", "draygongrapple", "draygonspark", "goldentorizo", "pauseabuse"),
    "TOURIAN": ("zebetiteskip", "zebetitekill", "babyskip", "standup"),
    "GLITCHES": ("xmode", "superjump", "rmode", "gmode", "grappleteleport", "gtcode", "doorskip", "spacetime", "chainsaw"),
}
SEKOITUS = 2, 4, 5              # sekoituksen vaikeudet: vaikein mukana oleva taso
# Glitchiä vaativat tekniikat: nämä eivät tule helpoimpaan (1-2 EASY) sekoitukseen.
GLITCHIT = (
    "gateglitch", "xrayclimb", "iceclip", "murderbeam",
    "spikesuit", "crystalspark", "moonfall",
    "wraparound", "xplasma", "kago", "hitboxing",
    "speedkeep", "tempblue", "chainblue",
    "bluesuit", "flashsuit", "slopespark", "grapplehang", "standup",
    *SIVUT["CLIPS"], *SIVUT["GLITCHES"],
)
# Sekoituksen koodin etukirjain (A1234) valitsee erän, joten vanhat koodit antavat aina samat kymmenen huonetta, vaikka myöhemmin
# lisättäisiin uusia tekniikoita tai tasoja. Kukin julkaistu erä jäädytetään tähän tupleksi: (tekniikka, tasoja). Kun uusia
# huoneita tulee, sekoituksen_erat lisää niille automaattisesti seuraavan kirjaimen (B, C, ...).
SEKOITUS_ERAT = (
    (
        ("walljump", 5), ("bombjump", 5), ("mockball", 5), ("shinespark", 5), ("shortcharge", 5),
        ("yksiseina", 5), ("vinobomb", 5), ("springball", 5), ("gateglitch", 5), ("xrayclimb", 5),
        ("crystalflash", 5), ("charge", 5), ("crouchjump", 5), ("midairmorph", 5), ("damageboost", 5),
        ("gravityjump", 5), ("doublebomb", 5), ("speedball", 5), ("cwj", 5), ("cwbj", 5),
        ("moonfall", 5), ("grapplejump", 5), ("kraidquick", 5), ("tempblue", 5), ("spikesuit", 4),
        ("crystalspark", 3), ("iceclip", 2), ("murderbeam", 4), ("armpump", 3), ("stopdime", 3),
        ("quickdrop", 3), ("gapskip", 4), ("cornerjump", 4), ("whomple", 4), ("bounceball", 4),
        ("sidebomb", 5), ("lavadive", 5), ("pseudoscrew", 4), ("heroshot", 4), ("bombspread", 4),
        ("wraparound", 3), ("hitboxing", 4), ("kago", 3), ("xplasma", 3), ("midairspark", 4),
        ("sparkcarry", 5), ("speedkeep", 3), ("chainblue", 4), ("phantoon", 4),
    ),
    (
        ("walljump", 5), ("bombjump", 5), ("mockball", 5), ("shinespark", 5), ("shortcharge", 5),
        ("yksiseina", 5), ("vinobomb", 5), ("springball", 5), ("gateglitch", 5), ("xrayclimb", 5),
        ("crystalflash", 5), ("charge", 5), ("crouchjump", 5), ("midairmorph", 5), ("damageboost", 5),
        ("gravityjump", 5), ("doublebomb", 5), ("speedball", 5), ("cwj", 5), ("cwbj", 5),
        ("ceilingbomb", 3), ("moonfall", 5), ("grapplejump", 5), ("kraidquick", 5), ("tempblue", 5),
        ("spikesuit", 4), ("crystalspark", 3), ("iceclip", 2), ("murderbeam", 4), ("armpump", 3),
        ("stopdime", 3), ("quickdrop", 3), ("gapskip", 4), ("cornerjump", 4), ("whomple", 4),
        ("bounceball", 4), ("sidebomb", 5), ("lavadive", 5), ("hellrun", 4), ("waterwall", 5),
        ("pseudoscrew", 4), ("heroshot", 4), ("bombspread", 4), ("wraparound", 3), ("hitboxing", 4),
        ("kago", 3), ("xplasma", 3), ("mochtroidclip", 3), ("ceilingclip", 3), ("midairspark", 4),
        ("sparkcarry", 5), ("speedkeep", 3), ("chainblue", 4), ("bluesuit", 4), ("flashsuit", 4),
        ("slopespark", 3), ("phantoon", 4), ("crocomire", 4),
    ),
)
SIVURIVI = 24                   # merkkejä sivujen nimille: loput näkyvät, kun siirtyy niihin
TASOJA = 5                      # enintään: tekniikalla voi olla vähemmänkin
SIVULLA = 9                     # rivejä listan sivulla (!TG_Sivulla)
# Asetus pomo: pelin oma vihollisluettelo ja kuvat. Rungon poikkeukset näille huoneille: TG_OnkoPomo ja TG_OmaPomo (src/tg/pohja.asm).
POMOT = {"kraid": ("EnemyPopulations_Kraid", "EnemySets_Kraid"), "motherbrain": ("TG_Viholliset_motherbrain", "EnemySets_MotherBrain_0_1"),
         "phantoon": ("EnemyPopulations_Phantoon_0", "EnemySets_Phantoon_0"),
         "crocomire": ("EnemyPopulations_Crocomire", "EnemySets_Crocomire"),
         "ridley": ("EnemyPopulations_Ridley", "EnemySets_Ridley")}
# Seisova Mother Brain ilman lasia, putkia ja Rinkoja: vartalo ja pää kuten pelin omassa luettelossa. Tekniikan rutiini nostaa hänet.
MOTHER_BRAIN = (["TG_Viholliset_motherbrain:", *(f"    dw EnemyHeaders_MotherBrain{osa}, $0081, $006F, 0, $2800, 4, 0, 0" for osa in ("Body", "Head")),
                 "    dw $FFFF : db 0"], 35)
PAIKKOJA = 112                  # tekniikoita enintään (!TG_Tekniikoita)
TEKNIIKAN_TILA = 0x400          # tavua koodille. Paikoista 36- alkaen tiedosto voi pyytää muuta rivillä "; tila 1536"
KIINTEITA = 36                  # näiden tekniikoiden koodilla on oma vakiopaikka
KOODIPANKIT = range(0x80, 0xC0) # muissa pankeissa työmuisti ei näy osoitteissa $0000-$1FFF
ENITEN_RUUTUJA = 40
LATTIASTA = 21                  # seisovan Samuksen keskikohta on näin paljon lattian yläpuolella
OLETUSENERGIA = 99
LAAVA = 0x8000                  # !TGT_Laava: pinta on laavan eikä veden
KUUMA = 0x4001                  # !TGT_Kuuma: koko huone on kuuma, joten sävy alkaa huoneen yläreunasta
SEURAAVA, EDELLINEN = 0, 1      # ovien numerot kartassa
KUVASSA = 99, 187              # seisovan Samuksen korkeus kuvassa: ovi on kellon alla, ja lattian ylin rivi näkyy
TIETOJEN_KOKO = 53              # huoneen tiedot tavuina: !TGT_-siirrot tiedostossa src/tg/pohja.asm
LISTAAN, MAALIOVELLE = 0xFFFF, 0x4000   # TG_Kohde: !TG_Listaan ja !TG_Maaliovelle
PALUUJAKSO = 4                  # paluureitin laattoja yhdessä PLM:ssä: lyhyet listat ovat huoneille yhteisiä
# Huoneen omat varusteet tekniikan varusteiden sijaan: asetus "esineet"
ESINEET = {"varia": 0x0001, "springball": 0x0002, "morph": 0x0004, "screw": 0x0008, "gravity": 0x0020, "hijump": 0x0100,
           "space": 0x0200, "bombs": 0x1000, "speed": 0x2000, "grapple": 0x4000, "xray": 0x8000}
TEKNIIKAN_ESINEET = 0xFFFF
VIHOLLISPALETIT = 1, 2, 3, 7    # huoneessa voi olla neljää eri vihollista
VIHOLLISEN_OLETUKSET = "0", "2000", "0", "0", "0"
# Pelin oletusnapit: sama järjestys kuin ohjaimen biteissä.
NAPIT = {"b": 0x8000, "y": 0x4000, "select": 0x2000, "start": 0x1000, "ylos": 0x0800, "alas": 0x0400, "vasen": 0x0200,
         "oikea": 0x0100, "a": 0x0080, "x": 0x0040, "l": 0x0020, "r": 0x0010}


def napit_biteiksi(napit):
    return sum(NAPIT[n] for n in set(napit))


def lue_nauha(polku):
    """Rivi on '<ruutuja> [napit]', esim. '12 oikea b'. Palauttaa [(ruutuja, bitit)]."""
    rivit = []
    for n, rivi in enumerate(Path(polku).read_text(encoding="utf-8").splitlines(), 1):
        sanat = rivi.split("#")[0].split()
        if not sanat:
            continue
        if not sanat[0].isdigit() or not int(sanat[0]) or not set(sanat[1:]) <= set(NAPIT):
            raise Karttavirhe(f"{Path(polku).name}:{n}: odotettiin '<ruutuja> [napit]'")
        rivit.append((int(sanat[0]), napit_biteiksi(sanat[1:])))
    return rivit


def kirjoita_nauha(polku, ruudut, otsikko=""):
    """ruudut = napit joka ruudulla (joukko nimiä). Peräkkäiset samanlaiset yhdistetään."""
    rivit, alku = [], 0
    for k in range(1, len(ruudut) + 1):
        if k == len(ruudut) or ruudut[k] != ruudut[alku]:
            napit = " ".join(n for n in NAPIT if n in ruudut[alku])
            rivit.append(f"{k - alku} {napit}".rstrip())
            alku = k
    Path(polku).write_text("".join(f"# {r}\n" for r in otsikko.splitlines()) + "\n".join(rivit) + "\n", encoding="utf-8")


def nauha_tavuiksi(rivit):
    """Rivi on napit (sana) ja ruudut (tavu, 1-255). Nolla ruutua lopettaa."""
    ulos = b""
    for ruutuja, bitit in rivit:
        while ruutuja:
            osa = min(ruutuja, 255)
            ulos += bitit.to_bytes(2, "little") + bytes([osa])
            ruutuja -= osa
    return ulos + b"\0\0\0"


class Taso:
    def __init__(self, polku):
        self.nimi = polku.stem
        self.kartta = kartta = huoneet.lue_kartta(polku)
        self.alku = self.lahto = self.maali = None
        self.energia, self.plmt, self.esineet = OLETUSENERGIA, [], TEKNIIKAN_ESINEET
        self.vesi, self.laava, self.viholliset, self.pomo, self.kuuma = None, None, [], None, False
        self.paluut = []                    # (x, y, laatat maaliovesta tultaessa, kartan laatat)
        leveys, korkeus = kartta.laattoja
        for missa, sanat in kartta.lisat:
            if sanat[0] == "esineet":
                if not set(sanat[1:]) <= set(ESINEET):
                    raise Karttavirhe(f"{missa}: esineet ovat {', '.join(ESINEET)}")
                self.esineet = sum(ESINEET[s] for s in set(sanat[1:]))
                continue
            if sanat[0] == "pomo":
                if sanat[1:] not in [[p] for p in POMOT]:
                    raise Karttavirhe(f"{missa}: pomot ovat {', '.join(POMOT)}")
                self.pomo = sanat[1]
                continue
            if sanat[0] == "kuuma":
                if len(sanat) > 1:
                    raise Karttavirhe(f"{missa}: asetuksella kuuma ei ole arvoja")
                self.kuuma = True
                continue
            if sanat[0] == "vihollinen":
                self._lue_vihollinen(missa, sanat[1:])
                continue
            if sanat[0] == "paluu":
                self._lue_paluu(missa, sanat[1:])
                continue
            try:
                luvut = [int(s) for s in sanat[1:]] if sanat[0] != "plm" else [int(s, 0) for s in sanat[2:]]
            except ValueError:
                raise Karttavirhe(f"{missa}: odotettiin lukuja") from None
            maara = {"alku": 2, "lahto": 1, "maali": 4, "energia": 1, "vesi": 1, "laava": 1, "plm": 3}[sanat[0]]
            if len(luvut) != maara:
                raise Karttavirhe(f"{missa}: '{sanat[0]}' tarvitsee {maara} lukua")
            if sanat[0] == "plm":
                self.plmt.append((sanat[1], *luvut))
            else:
                setattr(self, sanat[0], luvut[0] if maara == 1 else luvut)
        if leveys * korkeus > ENITEN_RUUTUJA * RUUTU * RUUTU:
            raise Karttavirhe(f"{polku.name}: huoneessa on yli {ENITEN_RUUTUJA} ruutua. Tausta yltäisi modin muuttujiin")
        if self.alku is None or self.lahto is None:
            raise Karttavirhe(f"{polku.name}: alku tai lahto puuttuu")
        lopputaso = self.nimi[:-2] in LOPUT
        ensimmainen = self.nimi.endswith("_1") and self.nimi[:-2] not in JATKOT.values() and not lopputaso
        if self.pomo and self.viholliset:
            raise Karttavirhe(f"{polku.name}: pomohuoneessa ei voi olla muita vihollisia")
        if self.maali is None and not ensimmainen and not self.pomo:
            raise Karttavirhe(f"{polku.name}: maali puuttuu")
        for nimi, x, y, _ in self.plmt:                     # paluureitti poistaa laattojensa muut PLM:t (TGP_Esi_Paluu)
            if any(rivi == y and x0 <= x < x0 + len(omat) for x0, rivi, _, omat in self.paluut):
                raise Karttavirhe(f"{polku.name}: {nimi} on paluureitin laatalla {x}, {y}")
        areena = self.pomo == "motherbrain"             # suljettu huone: Samus tulee oikealta, ja voitosta palataan listaan
        ovet = [] if areena else [SEURAAVA] if ensimmainen or lopputaso else [SEURAAVA, EDELLINEN]
        if sorted(numero for *_, numero in kartta.ovien_paikat) != ovet:
            raise Karttavirhe(f"{polku.name}: ovien numeroiden pitää olla {ovet}: 0 = seuraava taso, 1 = edellinen")
        for puoli, ylin, _ in kartta.ovien_paikat:
            luukku = leveys - 2 if puoli == "oikea" else 1
            for nimi, x, y, _ in self.plmt:
                if nimi == "TG_PLM_Este" and x == luukku and abs(y - ylin) < 4:
                    raise Karttavirhe(f"{polku.name}: este on oven luukun päällä. Kun se aukeaa, ovi jäisi auki ampumatta")
        for puoli, ylin, numero in kartta.ovien_paikat:
            vieressa = leveys - 3 if puoli == "oikea" else 2     # luukku on reunan vieressä
            if ylin + 4 >= korkeus or kartta.etuala[ylin + 4][vieressa][0] >> 12 != TYYPIT["kiintea"]:
                raise Karttavirhe(f"{polku.name}: rivin {ylin} oven edessä ei ole lattiaa")
            if numero == SEURAAVA:
                self.ovi = vieressa, ylin + 4, 2 if puoli == "oikea" else 1
                if self.maali and (self.maali[0] > vieressa if puoli == "oikea" else self.maali[2] < vieressa):
                    raise Karttavirhe(f"{polku.name}: maali on vasta oven luukun kohdalla, joten kello kävisi, kunnes ovi aukeaa")
            if any(kartta.etuala[rivi][vieressa][0] >> 12 for rivi in range(ylin, ylin + 4)):
                raise Karttavirhe(f"{polku.name}: rivin {ylin} oven edessä on kiveä, joten ovelle ei pääse")
        if (self.vesi is not None) + (self.laava is not None) + self.kuuma > 1:
            raise Karttavirhe(f"{polku.name}: huoneessa voi olla vain yksi näistä: vesi, laava, kuuma")
        self.pinta = self.vesi if self.vesi is not None else self.laava
        if self.pinta is not None and not 1 <= self.pinta < korkeus:
            raise Karttavirhe(f"{polku.name}: veden tai laavan pinta on huoneen ulkopuolella")
        x, y = self.alku
        if areena:
            self.ovi = x, y, 2
        if not (0 <= x < leveys and 3 <= y < korkeus) or (x <= self.lahto if areena else x >= self.lahto):
            raise Karttavirhe(f"{polku.name}: alku on huoneen ulkopuolella tai lähtöviivan väärällä puolella")
        for rivi in range(y - 3, y + 1):
            kiintea = kartta.etuala[rivi][x][0] >> 12 != 0
            if kiintea != (rivi == y):
                raise Karttavirhe(f"{polku.name}: alkupaikassa ei ole lattiaa tai Samus ei mahdu siihen")

    def _lue_vihollinen(self, missa, sanat):
        """vihollinen NIMI X Y [alku ominaisuudet lisa p1 p2]: laatan keskelle tai pikselille (197px), loput heksoina."""
        if len(sanat) not in (3, 8) or not all(re.fullmatch(r"\d+(px)?", s) for s in sanat[1:3]) \
                or not all(re.fullmatch("[0-9A-Fa-f]{1,4}", s) for s in sanat[3:]):
            raise Karttavirhe(f"{missa}: odotettiin 'vihollinen NIMI X Y' ja halutessa viisi heksalukua: alku ominaisuudet lisa p1 p2")
        x, y = (int(s[:-2]) if s.endswith("px") else RUUTU * int(s) + 8 for s in sanat[1:3])
        leveys, korkeus = self.kartta.laattoja
        if not (x < RUUTU * leveys and y < RUUTU * korkeus):
            raise Karttavirhe(f"{missa}: vihollinen on huoneen ulkopuolella")
        self.viholliset.append((sanat[0], x, y, tuple(sanat[3:]) or VIHOLLISEN_OLETUKSET))
        if len({v[0] for v in self.viholliset}) > len(VIHOLLISPALETIT):
            raise Karttavirhe(f"{missa}: huoneessa voi olla enintään {len(VIHOLLISPALETIT)} eri vihollista")

    def viholliskappaleet(self):
        """Vihollisten luettelo pankkiin $A1 ja niiden kuvat pankkiin $B4: kaksi (rivit, koko) -paria tai None."""
        if not self.viholliset:
            return None
        # hissin kuva on aina muistissa, eikä sitä ole pelinkään joukoissa: lataus osoitteesta 0 sotkisi tekstit
        lajit = list(dict.fromkeys(v[0] for v in self.viholliset if v[0] != "Elevator"))
        rivit = [f"    dw EnemyHeaders_{nimi}, {x}, {y}, " + ", ".join(f"${int(a, 16):04X}" for a in arvot)
                 for nimi, x, y, arvot in self.viholliset]
        joukko = [f"    dw EnemyHeaders_{nimi}, {paletti}" for nimi, paletti in zip(lajit, VIHOLLISPALETIT)]
        return (([f"TG_Viholliset_{self.nimi}:", *rivit, "    dw $FFFF : db 0"], 16 * len(rivit) + 3),
                ([f"TG_Joukko_{self.nimi}:", *joukko, "    dw $FFFF"], 4 * len(joukko) + 2))

    def _lue_paluu(self, missa, sanat):
        """paluu X0 Y0 X1 Y1 merkki: nämä laatat ovat toisin, kun Samus tuli maaliovesta. kivi = sama kuva, mutta kiinteä."""
        kartta = self.kartta
        leveys, korkeus = kartta.laattoja
        if len(sanat) != 5 or not all(s.isdigit() for s in sanat[:4]) or not (sanat[4] == "kivi" or sanat[4] in kartta.merkit):
            raise Karttavirhe(f"{missa}: odotettiin 'paluu X0 Y0 X1 Y1 merkki' tai merkin sijaan 'kivi'")
        x0, y0, x1, y1 = map(int, sanat[:4])
        if not (x0 <= x1 < leveys and y0 <= y1 < korkeus):
            raise Karttavirhe(f"{missa}: alue on huoneen ulkopuolella")

        def uusi(x, y):
            if sanat[4] == "kivi":
                return kartta.etuala[y][x][0] & 0x0FFF | TYYPIT["kiintea"] << 12
            return huoneet._vuoro(kartta.merkit[sanat[4]], x, y)[0]
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1, PALUUJAKSO):
                sarakkeet = range(x, min(x + PALUUJAKSO, x1 + 1))
                self.paluut.append((x, y, tuple(uusi(s, y) for s in sarakkeet), tuple(kartta.etuala[y][s][0] for s in sarakkeet)))

    def plm_luettelo(self, paluulistat):
        """paluulistat: (uudet, omat laatat) -> luettelon nimi. Täydentyy."""
        paluut = [("TG_PLM_Paluu", x, y, paluulistat.setdefault((uudet, omat), f"TGP_Paluu_{len(paluulistat)}"))
                  for x, y, uudet, omat in self.paluut]
        plmt = [f"    dw {nimi} : db {x}, {y} : dw {arvo}" for nimi, x, y, arvo in self.plmt + paluut]
        return [f"TG_PLM_{self.nimi}:", *plmt, "    dw $0000"], 6 * len(plmt) + 2

    def otsikko(self):
        return f"TG_Huone_{self.kartta.leveys}x{self.kartta.korkeus}" + ("_a2" if self.pomo == "ridley" else "")

    def tiedot(self, malli, seuraava, edellinen):
        x, y = self.alku
        maali = [RUUTU * self.maali[0], RUUTU * self.maali[1], RUUTU * self.maali[2] + 15, RUUTU * self.maali[3] + 15] \
            if self.maali else [0, 0, 0, 0] if self.pomo and (self.nimi[:-2] in LOPUT or not self.nimi.endswith("_1")) else [0xFFFF, 0xFFFF, 0, 0]
        luvut = [RUUTU * x + 8, RUUTU * y - LATTIASTA, x // RUUTU * 256, (y - 1) // RUUTU * 256, RUUTU * self.lahto, *maali,
                 self.energia, self.esineet]
        ovi_x, ovi_y, asento = self.ovi
        samus_y = RUUTU * ovi_y - LATTIASTA
        kamera_y = (ovi_y - 1) // RUUTU * 256
        if not KUVASSA[0] <= samus_y - kamera_y <= KUVASSA[1]:      # ovi on kahden ruudun rajalla
            kamera_y = min(max((samus_y - 128) // RUUTU * RUUTU, 0), (self.kartta.korkeus - 1) * 256)
        ovi = [RUUTU * ovi_x + 8, samus_y, ovi_x // RUUTU * 256, kamera_y, asento]
        viholliset = (f"TG_Viholliset_{self.nimi}", f"TG_Joukko_{self.nimi}") if self.viholliset else POMOT.get(self.pomo, ("!EiVihollisia", "!EiVihollisjoukkoa"))
        return [f"TG_Tiedot_{self.nimi}:", f"    dw {self.otsikko()}, " + ", ".join(map(str, luvut)),
                f"    dl {'TG_Nauha_' + self.nimi if malli else '0'}", "    dw " + ", ".join(map(str, ovi)),
                f"    dl Kentta_{self.nimi} : db ${self.kartta.laatasto:02X}",
                f"    dw {', '.join(viholliset)}, TG_PLM_{self.nimi}, {KUUMA if self.kuuma else RUUTU * (self.pinta or 0) + LAAVA * (self.laava is not None)}, ${seuraava:04X}, ${edellinen:04X}"], TIETOJEN_KOKO


def lue_lohkot(etuliite="ROM_TG_"):
    """Vapaan tilan jako tiedostosta src/muisti.asm: nimi -> (alku, loppu)."""
    luvut = {nimi: int(arvo, 16) for nimi, arvo in
             re.findall(rf"^!({etuliite}\w+)\s*=\s*\$([0-9A-F]{{6}})", (REPO / "src/muisti.asm").read_text(encoding="utf-8"), re.M)}
    return {nimi[:-5]: (arvo, luvut[nimi[:-5] + "_Loppu"]) for nimi, arvo in luvut.items() if nimi.endswith("_Alku")}


def huoneen_numero(nimi):
    tekniikka, taso = nimi.split("_")
    return TEKNIIKAT.index(tekniikka) * TASOJA + int(taso) - 1


def ketjut(tasot):
    """Tekniikan tasot järjestyksessä, jatko mukana: [[nimi, ...], ...]. tasot = olemassa olevien nimet."""
    omat = {t: [n for k in range(1, TASOJA + 1) if (n := f"{t}_{k}") in tasot] for t in TEKNIIKAT}
    return [omat[t] + omat.get(JATKOT.get(t), []) for t in TEKNIIKAT if t not in JATKOT.values()]


def listalla(tekniikka, tasot):
    """Lopputaso näkyy listassa vasta, kun sen kaikki osat on tehty, ja finaali vasta, kun muut lopputasot näkyvät."""
    if tekniikka in PIILOSSA or tekniikka not in LOPUT:
        return tekniikka not in PIILOSSA
    valmis = bool(OSIA[tekniikka]) and f"{tekniikka}_{OSIA[tekniikka]}" in tasot
    return valmis and (tekniikka != FINAALI or all(listalla(muu, tasot) for muu in LOPUT[:-1]))


def vaatimukset(loppu, tasot):
    """Mitä lopputason avaaminen vaatii: [[nimi, ...], ...]. Jokaisesta ryhmästä riittää yhden huoneen ennätys."""
    if loppu == FINAALI:
        return [ketju[-1:] for ketju in ketjut(tasot) if ketju and ketju[0][:-2] in LOPUT[:-1]]
    sivu = next(sivu for sivu in SIVUT.values() if loppu in sivu)
    # Jos tasoa 4 ei ole, vaaditaan tekniikan vaikein taso.
    return [ketju[VAADITTU_TASO - 1:] or ketju[-1:] for ketju in ketjut(tasot)
            if ketju and ketju[0][:-2] in sivu and ketju[0][:-2] not in (*LOPUT, *PIILOSSA, *EI_VAADITA)]


def sijoita(kappaleet, lohkot, mita):
    """Ensimmäinen lohko, johon kappale mahtuu. kappaleet = [(rivit, koko)]. Palauttaa asm-rivit."""
    vapaat = [[nimi, loppu - alku + 1, []] for nimi, (alku, loppu) in lohkot]
    for rivit, koko in sorted(kappaleet, key=lambda k: -k[1]):
        lohko = next((v for v in vapaat if v[1] >= koko), None)
        if lohko is None:
            raise Karttavirhe(f"Training Grounds: {mita} eivät mahdu varattuihin lohkoihin (muisti.asm)")
        lohko[1] -= koko
        lohko[2] += rivit
    ulos = []
    for nimi, vapaata, rivit in vapaat:
        ulos += [f"; {nimi}: vapaata {vapaata} tavua", f"org !{nimi}_Alku", *rivit, f"warnpc !{nimi}_Loppu+1"]
    return ulos


def tila(polku):
    """Montako tavua tekniikan koodi pyytää."""
    pyynto = re.search(r"^; tila (\d+)$", polku.read_text(encoding="utf-8"), re.M)
    return int(pyynto[1]) if pyynto else TEKNIIKAN_TILA


def koodin_paikat(tilat, lohkot):
    """{tekniikka: (osoite, tavuja)}. tilat = {tekniikka: tavuja} järjestyksessä TEKNIIKAT."""
    def alueet(etu):
        valitut = [alue for nimi, alue in lohkot.items() if nimi.startswith(etu)]
        if any(alku >> 16 not in KOODIPANKIT for alku, _ in valitut):
            raise Karttavirhe(f"{etu}: koodi toimii vain pankeissa $80-$BF (muisti.asm)")
        return valitut
    vakiot = [alku + k for alku, loppu in alueet("ROM_TG_Tekniikat") for k in range(0, loppu + 1 - alku, TEKNIIKAN_TILA)]
    paikat = {t: (vakiot[TEKNIIKAT.index(t)], TEKNIIKAN_TILA) for t in tilat if t in TEKNIIKAT[:KIINTEITA]}
    vapaat = [[alku, loppu + 1] for alku, loppu in alueet("ROM_TG_UudetTekniikat")]
    for tekniikka in sorted(set(tilat) - set(paikat), key=lambda t: (-tilat[t], TEKNIIKAT.index(t))):
        lohko = next((v for v in vapaat if v[1] - v[0] >= tilat[tekniikka]), None)
        if lohko is None:
            raise Karttavirhe(f"{tekniikka}: koodi ei mahdu varattuihin lohkoihin (muisti.asm)")
        paikat[tekniikka] = (lohko[0], tilat[tekniikka])
        lohko[0] += tilat[tekniikka]
    return paikat


def sivujen_ryhmat(nimet):
    """Kaikki sivujen nimet eivät mahdu riville. Palauttaa jokaiselle sivulle (alku, loppu) sanataulukon tavuina."""
    ryhmat = [[]]
    for nimi in nimet:
        if ryhmat[-1] and len(" ".join([*ryhmat[-1], nimi])) > SIVURIVI:
            ryhmat.append([])
        ryhmat[-1].append(nimi)
    ulos = []
    for ryhma in ryhmat:
        ulos += [(2 * len(ulos), 2 * (len(ulos) + len(ryhma)))] * len(ryhma)
    return ulos


def listan_taulukot(olemassa, tasot):
    """Sivujen nimet ja rivit sekä tekniikoiden jatkot (src/tg/lista.asm). $FFFF = ei mitään."""
    puuttuu = set(TEKNIIKAT) - set(JATKOT.values()) ^ {t for sivu in SIVUT.values() for t in sivu}
    if puuttuu or max(map(len, SIVUT.values())) > SIVULLA:
        raise Karttavirhe(f"listan sivut (SIVUT) eivät vastaa tekniikoita: {', '.join(sorted(puuttuu)) or 'liian pitkä sivu'}")
    sivut = {nimi: rivit for nimi, sivu in SIVUT.items() if (rivit := [TEKNIIKAT.index(t) for t in sivu if t in olemassa and listalla(t, tasot)])}
    jatkot = {TEKNIIKAT.index(a): TEKNIIKAT.index(j) for a, j in JATKOT.items() if f"{j}_1" in tasot}
    edeltajat = {j: a for a, j in jatkot.items()}
    viimeinen = TASOJA + max((sum(f"{j}_{k}" in tasot for k in range(1, TASOJA + 1)) for j in JATKOT.values()), default=0)

    def rivi(luvut):
        return "    dw " + ", ".join(f"${n:04X}" for n in luvut)
    numerot = " ".join(str(n) for n in range(TASOJA + 1, viimeinen + 1))
    return [f"TG_Sivuja = {len(sivut)}", "TG_ListanRivit:    ; tekniikat sivuittain",
            *(rivi((rivit + [0xFFFF] * SIVULLA)[:SIVULLA]) for rivit in sivut.values()),
            "TG_SivunRyhma:     ; sivun kanssa samalla rivillä näkyvät: ensimmäinen ja viimeistä seuraava, tavuina taulukossa TG_SivunNimet",
            *(rivi(ryhma) for ryhma in sivujen_ryhmat(list(sivut))),
            "TG_Nimet:", "    dw " + ", ".join(f".n{k}" for k in range(len(TEKNIIKAT))),
            *(f'  .n{k}: db "{nimi}",0' for k, nimi in enumerate(NIMET.values())),
            "TG_Jatko:          ; tekniikka, jossa tasot jatkuvat", rivi(jatkot.get(k, 0xFFFF) for k in range(PAIKKOJA)),
            "TG_Edeltaja:       ; ja toisinpäin", rivi(edeltajat.get(k, 0xFFFF) for k in range(PAIKKOJA)),
            "TG_SivunNimet:", "    dw " + ", ".join(f"TG_SivunTekstit_{nimi}" for nimi in sivut),
            "TG_SivunTekstit:", *(f'  .{nimi}: db "{nimi}",0' for nimi in ("L", *sivut, "R")),
            "TG_SivunNumerot:", "    dw " + ", ".join(f".s{k}" for k in range(len(sivut))),
            *(f'  .s{k}: db "PAGE {k + 1} OF {len(sivut)}",0' for k in range(len(sivut))),
            "TG_Jatkotekstit:", f'    db "1-{TASOJA} +",0', f"""  .loput: db "{f'{TASOJA + 1}-{viimeinen}':5}",0""",
            f'  .numerot: db "{numerot:10}",0']


def _nykyiset_sekoitukseen(tasot):
    return tuple((t, m) for t in TEKNIIKAT
                 if (m := sum(f"{t}_{k}" in tasot for k in range(1, TASOJA + 1))) and t not in (*LOPUT, *PIILOSSA))


def _luettelot_erasta(era):
    luettelot = []
    for vaikeus, katto in enumerate(SEKOITUS):
        luettelo = []
        for tekniikka, tasoja in era:
            maara = min(tasoja, katto)
            jatko = tekniikka in JATKOT.values()            # tasot 6- ovat mukana vain, kun kaikki ovat
            if maara and not (jatko and katto < TASOJA) and not (vaikeus == 0 and tekniikka in GLITCHIT):
                luettelo.append((huoneen_numero(f"{tekniikka}_1"), maara))
        luettelot.append(luettelo)
    return luettelot


def sekoituksen_erat(tasot):
    """Kaikki sekoituksen erät kirjaimittain: [(kirjain, luettelot), ...]. Viimeinen vastaa aina nykyisiä huoneita."""
    erat = list(SEKOITUS_ERAT)
    nykyiset = _nykyiset_sekoitukseen(tasot)
    if not erat or erat[-1] != nykyiset:
        erat.append(nykyiset)
    return [(chr(ord("A") + k), _luettelot_erasta(era)) for k, era in enumerate(erat)]


def sekoituksen_luettelot(tasot):
    """Uusimman erän huoneet vaikeuksittain: [[(ensimmäinen huone, tasoja), ...], ...] tekniikoittain. Lopputasot eivät ole mukana."""
    return sekoituksen_erat(tasot)[-1][1]


def sekoituksen_taulukot(tasot):
    """SK_Listat (src/tg/sekoitus.asm): (kirjain * 3 + vaikeus) -> taulukko. Rivin koko on 4 tavua, ja ensimmäistä edeltää määrä."""
    erat = sekoituksen_erat(tasot)
    if len(erat) > 26:
        raise Karttavirhe("sekoituksessa voi olla enintään 26 kirjainta (A-Z)")
    for kirjain, luettelot in erat:
        if min(map(len, luettelot)) < 10 or max(map(len, luettelot)) > 255:
            raise Karttavirhe(f"sekoituksen erään {kirjain} tarvitaan 10-255 tekniikkaa")
    asm = ["; Tehty työkalulla tyokalut/tg.py. Älä muokkaa.",
           f"!SK_Kirjaimia = {len(erat)}",
           "!SK_TaulukkoTunniste = $0002",
           "SK_Listat: dw " + ", ".join(f".{kirjain}{k}" for kirjain, _ in erat for k in range(len(SEKOITUS)))]
    for kirjain, luettelot in erat:
        for k, luettelo in enumerate(luettelot):
            asm += [f"  .{kirjain}{k}: dw {len(luettelo)}", *(f"    dw {huone}, {maara}" for huone, maara in luettelo)]
    return asm


def arvo_sekoitus(luettelot, koodi, vaikeus):
    """Sama arvonta kuin pelissä (SK_ArvoHuoneet): kymmenen huoneen numerot."""
    luku = vaikeus * 10000 + koodi + 1

    def arvo():
        nonlocal luku
        luku ^= luku << 7 & 0xFFFF
        luku ^= luku >> 9
        luku ^= luku << 8 & 0xFFFF
        return luku
    for _ in range(4):
        arvo()
    luettelo, arvotut, huoneet_ = luettelot[vaikeus], [], []
    while len(huoneet_) < 10:
        if (rivi := arvo() % len(luettelo)) not in arvotut:
            arvotut.append(rivi)
            eka, maara = luettelo[rivi]
            huoneet_.append(eka + arvo() % maara)
    return huoneet_


def kaanna(tulos):
    tulos = Path(tulos)
    tulos.mkdir(parents=True, exist_ok=True)
    lohkot = lue_lohkot()
    asm = ["; Tehty työkalulla tyokalut/tg.py. Älä muokkaa."]
    tasot = {}
    for polku in sorted(KARTAT.glob("*.txt")):
        if polku.name.startswith("_"):
            continue
        osuma = re.fullmatch(r"([a-z]+)_([1-5])", polku.stem)
        if not osuma or osuma[1] not in TEKNIIKAT:
            raise Karttavirhe(f"{polku.name}: nimen pitää olla <tekniikka>_<taso 1-5>")
        if not (KOODI / f"{osuma[1]}.asm").is_file():
            raise Karttavirhe(f"{polku.name}: tiedostoa src/tg/tekniikat/{osuma[1]}.asm ei ole")
        tasot[polku.stem] = Taso(polku)

    for tekniikka in TEKNIIKAT:                 # listassa ja ovissa tasot ovat peräkkäin
        valmiit = [f"{tekniikka}_{t}" in tasot for t in range(1, TASOJA + 1)]
        if valmiit != sorted(valmiit, reverse=True):
            raise Karttavirhe(f"{tekniikka}: tasojen välistä puuttuu huone")
    for alku, jatko in JATKOT.items():
        if f"{jatko}_1" in tasot and f"{alku}_{TASOJA}" not in tasot:
            raise Karttavirhe(f"{jatko}: tekniikalla {alku} ei ole kaikkia {TASOJA} tasoa, joten sitä ei voi jatkaa")
    seuraavat, edelliset = {}, {}
    for ketju in ketjut(tasot):
        for nimi, seuraava in zip(ketju, ketju[1:]):
            seuraavat[nimi] = huoneen_numero(seuraava)
            if nimi[:-2] not in LOPUT:
                edelliset[seuraava] = huoneen_numero(nimi) | MAALIOVELLE

    data, otsikot, tiedot, paluulistat, viholliset, joukot = [], [], [], {}, [MOTHER_BRAIN], []
    for nimi, taso in tasot.items():
        nauha = MALLIT / f"{nimi}.txt"
        malli = nauha.is_file()
        pakattu = pakkaa(taso.kartta.data())
        (tulos / f"tg_{nimi}.bin").write_bytes(pakattu)
        data.append(([f"Kentta_{nimi}:", f'incbin "tg_{nimi}.bin" ; {len(pakattu)} tavua'], len(pakattu)))
        if malli:
            tavut = nauha_tavuiksi(lue_nauha(nauha))
            (tulos / f"tg_nauha_{nimi}.bin").write_bytes(tavut)
            data.append(([f"TG_Nauha_{nimi}:", f'incbin "tg_nauha_{nimi}.bin" ; {len(tavut)} tavua'], len(tavut)))
        tiedot.append(taso.plm_luettelo(paluulistat))
        tiedot.append(taso.tiedot(malli, seuraavat.get(nimi, LISTAAN), edelliset.get(nimi, LISTAAN)))
        if kappaleet := taso.viholliskappaleet():
            viholliset.append(kappaleet[0])
            joukot.append(kappaleet[1])
    for nimi, leveys, korkeus, alue in sorted({(t.otsikko(), t.kartta.leveys, t.kartta.korkeus, 2 if t.pomo == "ridley" else 0) for t in tasot.values()}):
        otsikot.append(([f"{nimi}:", f"    %TG_HuoneenOtsikko({leveys}, {korkeus}, {alue})"], 13))
    asm += sijoita(data, [(n, a) for n, a in lohkot.items() if n.startswith("ROM_TG_Data")], "kentät ja nauhat")
    asm += sijoita(otsikot, [(n, a) for n, a in lohkot.items() if n.startswith("ROM_TG_8F")], "huoneiden otsikot")
    asm += sijoita(viholliset, [("ROM_TG_A1", lohkot["ROM_TG_A1"])], "viholliset")
    asm += sijoita(joukot, [("ROM_TG_B4", lohkot["ROM_TG_B4"])], "vihollisten kuvat")
    vaaditut = {loppu: vaatimukset(loppu, tasot) for loppu in LOPUT if f"{loppu}_1" in tasot}
    for loppu, ryhmat in vaaditut.items():
        sanat = [n for ryhma in ryhmat for n in (*map(huoneen_numero, ryhma), 0xFFFF)] + [0xFFFE]
        tiedot.append(([f"TG_Vaaditut_{loppu}:", "    dw " + ", ".join(map(str, sanat))], 2 * len(sanat)))
    # Paluureittien laatat: ensin maaliovesta tultaessa, sitten kartan omat laatat (TGP_Esi_Paluu)
    tiedot += [([f"{nimi}:", *(f"    dw {len(laatat)}, " + ", ".join(f"${s:04X}" for s in laatat) for laatat in pari)],
                sum(2 * len(laatat) + 2 for laatat in pari)) for pari, nimi in paluulistat.items()]
    asm += sijoita(tiedot, [(n, a) for n, a in lohkot.items() if n == "ROM_TG_Tiedot"], "huoneiden tiedot")

    asm += ["org !ROM_TG_B8_2_Alku", "TG_Tasot:          ; huoneen tiedot, 0 = tasoa ei vielä ole"]
    for tekniikka in TEKNIIKAT:
        nimet = [f"{tekniikka}_{t}" for t in range(1, TASOJA + 1)]
        asm.append("    dw " + ", ".join(f"TG_Tiedot_{n}" if n in tasot else "0" for n in nimet))
    asm += [f"    dw {', '.join('0' * TASOJA)}"] * (PAIKKOJA - len(TEKNIIKAT))
    asm += ["TG_Vaatimukset:    ; lopputason vaatimukset, 0 = lopputasoa ei vielä ole",
            "    dw " + ", ".join(f"TG_Vaaditut_{loppu}" if loppu in vaaditut else "0" for loppu in LOPUT)]
    asm += ["TG_Tekniikat:      ; tekniikan taulukko, 0 = tekniikkaa ei vielä ole"]
    olemassa = [t for t in TEKNIIKAT if (KOODI / f"{t}.asm").is_file()]
    asm += [f"    dl {'TG_' + t if t in olemassa else '0'}" for t in TEKNIIKAT] + ["    dl 0"] * (PAIKKOJA - len(TEKNIIKAT))
    asm += listan_taulukot(olemassa, tasot) + ["warnpc !ROM_TG_B8_2_Loppu+1"]
    for tekniikka, (paikka, koko) in koodin_paikat({t: tila(KOODI / f"{t}.asm") for t in olemassa}, lohkot).items():
        asm += [f"!TG_Alku = ${paikka:06X}", "org !TG_Alku", f'incsrc "tg/tekniikat/{tekniikka}.asm"', f"warnpc ${paikka + koko:06X} ; {koko} tavua"]
    (tulos / "tg_sekoitus.asm").write_text("\n".join(sekoituksen_taulukot(tasot)) + "\n", encoding="utf-8")
    (tulos / "tg_huoneet.asm").write_text("\n".join(asm) + "\n", encoding="utf-8")


def lue_haamu(polku):
    """Mallin haamu heksoina (testit/haamutekija.py), muoto: src/tg/haamu.asm."""
    return bytes.fromhex("".join(r.split("#")[0] for r in polku.read_text(encoding="utf-8").splitlines()))


def kaanna_haamut(tulos):
    """Mallien haamut lohkoihin ROM_Haamu_Data ja taulukko, jossa on jokaisen huoneen haamun osoite tai 0."""
    kappaleet, huoneet_ = [], {}
    for polku in sorted(HAAMUT.glob("*.txt")):
        if (KARTAT / polku.name).is_file():
            tavut = lue_haamu(polku)
            (tulos / f"tg_haamu_{polku.stem}.bin").write_bytes(tavut)
            kappaleet.append(([f"Haamu_{polku.stem}:", f'incbin "tg_haamu_{polku.stem}.bin" ; {len(tavut)} tavua'], len(tavut)))
            huoneet_[huoneen_numero(polku.stem)] = f"Haamu_{polku.stem}"
    asm = ["; Tehty työkalulla tyokalut/tg.py. Älä muokkaa.", f"!Haamu_Taulukko = !ROM_Haamu_Loppu+1-{3 * PAIKKOJA * TASOJA}",
           "warnpc !Haamu_Taulukko", "org !Haamu_Taulukko", "Haamu_Mallit:"]
    asm += [f"    dl {huoneet_.get(k, 0)}" for k in range(PAIKKOJA * TASOJA)] + ["warnpc !ROM_Haamu_Loppu+1"]
    asm += sijoita(kappaleet, sorted(lue_lohkot("ROM_Haamu_Data").items()), "mallien haamut")
    (tulos / "tg_haamut.asm").write_text("\n".join(asm) + "\n", encoding="utf-8")


def main():
    parseri = argparse.ArgumentParser(description="Tekee Training Groundsin huoneet ja mallisuoritukset asm-muotoon.")
    parseri.add_argument("--ulos", required=True)
    try:
        ulos = Path(parseri.parse_args().ulos)
        kaanna(ulos)
        kaanna_haamut(ulos)
    except Karttavirhe as virhe:
        sys.exit(f"Virhe kartassa: {virhe}")


if __name__ == "__main__":
    main()
