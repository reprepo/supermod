"""Apufunktiot boss rushin testeihin: kierroksen aloitus, ovet ja pomojen kaataminen."""
import struct

from ajuri import Peli

# Pomot järjestyksessä ja kyvyt, joilla niitä vastaan mennään: (huone, CollectedItems, CollectedBeams)
POMOT = (("BombTorizo", 0x1004, 0x0000),        # Morph, Bombs
         ("SporeSpawn", 0x1004, 0x1000),        # + Charge
         ("Kraid", 0x1104, 0x1004),             # + Hi-Jump, Spazer
         ("Crocomire", 0x3105, 0x1007),         # + Varia, Speed, Ice, Wave
         ("Phantoon", 0x7105, 0x1007),          # + Grapple
         ("Botwoon", 0x7125, 0x1007),           # + Gravity
         ("Draygon", 0x7125, 0x1007),
         ("GoldenTorizo", 0x7327, 0x100B),      # + Space Jump, Spring Ball; Plasma Spazerin tilalle
         ("Ridley", 0x732F, 0x100B),            # + Screw Attack
         ("MotherBrain", 0xF32F, 0x100F))       # + X-Ray, Spazer takaisin
VOITTOLIPUT = ((0, 4), (1, 2), (1, 1), (2, 2), (3, 1), (4, 2), (4, 1), (2, 4), (2, 1), (5, 2))   # tavu ja bitti: SRAMMirror_Boss
BOMB_TORIZO, SPORE_SPAWN, KRAID, CROCOMIRE, DRAYGON, GOLDEN_TORIZO, MOTHER_BRAIN = 0, 1, 2, 3, 6, 7, 9
TILA = ("Energy", "MaxEnergy", "ReserveEnergy", "MaxReserveEnergy", "Missiles", "MaxMissiles",
        "SuperMissiles", "MaxSuperMissiles", "PowerBombs", "MaxPowerBombs")
ASEITA = 50                             # superohjusten ja power bombien täysi määrä
# Kykyjen numerot kuten src/muisti.asm:ssä: (nimi viestissä, CollectedItems-bitti, CollectedBeams-bitti)
KYKY = {4: ("HI-JUMP BOOTS", 0x0100, 0), 5: ("SPAZER", 0, 0x0004), 6: ("VARIA SUIT", 0x0001, 0),
        7: ("SPEED BOOSTER", 0x2000, 0), 8: ("ICE BEAM", 0, 0x0002), 9: ("WAVE BEAM", 0, 0x0001),
        10: ("GRAPPLING BEAM", 0x4000, 0), 12: ("SPACE JUMP", 0x0200, 0), 13: ("SPRING BALL", 0x0002, 0),
        14: ("PLASMA BEAM", 0, 0x0008), 15: ("SCREW ATTACK", 0x0008, 0)}
HI_JUMP, SPAZER, VARIA, SPEED, ICE, WAVE, GRAPPLE, SPACE_JUMP, SPRING_BALL, PLASMA, SCREW = KYKY
# Mistä kyvyistä arvotaan yksi puuttuva, kun pomo tulee vuoroon.
ARVONNAT = {KRAID: (HI_JUMP, SPAZER), CROCOMIRE: (VARIA, SPEED, ICE, WAVE, GRAPPLE),
            GOLDEN_TORIZO: (SPACE_JUMP, SPRING_BALL, PLASMA, SCREW)}
VALIHUONEET = tuple(f"Huone_Vali_{n}" for n in range(1, 10))
VALINNAT = (2, 4, 6, 8)                 # BR_Pomo välihuoneissa, joissa on valinta
VALINNAT_HARD = (1, 2, 4, 5, 6, 7, 8, 9)
ENERGIA, AMMUKSET, UUSI_KYKY = 1, 2, 3    # BR_Valittu
KYVYT = ("CollectedItems", "EquippedItems", "CollectedBeams", "EquippedBeams")


def huone(peli, nimi):
    return peli.osoite(nimi) & 0xFFFF


def odota_ohjaus(peli):
    """Odottaa, että Samusta voi ohjata (aloituksen musiikki on ohi)."""
    x = peli.lue("SamusXPosition")
    peli.aja_kunnes(lambda: (peli.aja(1, "oikea"), peli.lue("SamusXPosition") != x)[1], 900)


def samus_ohjattavissa(peli):
    """Tavallinen peli laskeutumispaikalla, kun Samus on noussut aluksesta."""
    peli.aloita_peli()
    peli.aja(420)


def kierros_valikosta(peli):
    """Valitsee asetusvalikosta BOSS RUSHin. Samus on aloituskammiossa ja häntä voi ohjata."""
    peli.asetusvalikkoon()
    peli.aja(8)
    peli.paina("alas")
    peli.paina("a")
    peli.aja_pelitilaan(8)
    odota_ohjaus(peli)


def valikosta_ceresiin(peli):
    """Tavallinen peli valikosta intron läpi Ceresiin. Peli tallentaa itsensä matkalla."""
    peli.aja_pelitilaan(0x1E, hakkaa=("start",))
    peli.aja_pelitilaan(0x1F, 6, 7, 8, enintaan=20000, hakkaa=("start",))


def ceresiin(peli):
    peli.asetusvalikkoon()
    valikosta_ceresiin(peli)


def aloita_kierros(voitettuja=0, peli=None):
    """Uusi boss rush -kierros. Samus on aloituskammiossa ja häntä voi ohjata.

    voitettuja > 0: kierros on edennyt niin monen pomon yli, ja kammion ovi vie seuraavaan.
    Aseiden kuvakkeet tulevat HUDiin vain oikeasta ovesta. peli = juuri käynnistetty peli, oletuksena uusi."""
    peli = peli or Peli()
    peli.alkuun(kierros_valikosta)
    if voitettuja:
        _, esineet, sateet = POMOT[voitettuja]
        peli.kirjoita("BR_Pomo", voitettuja)
        aseta_kyvyt(peli, esineet, sateet)
        for nimi, arvo in pomon_aseet(voitettuja).items():
            peli.kirjoita(nimi, arvo)
    return peli


def pomon_aseet(numero):
    """Superohjukset ja power bombit täysinä, jos ne on saatu pomoon mennessä, muuten nollina."""
    superit, bombit = ASEITA * (numero >= KRAID), ASEITA * (numero >= CROCOMIRE)
    return {"SuperMissiles": superit, "MaxSuperMissiles": superit, "PowerBombs": bombit, "MaxPowerBombs": bombit}


def paalla(sateet):
    """Kerätyistä säteistä ne, jotka modi kytkee: Spazer jää pois, kun Plasma on."""
    return sateet & ~KYKY[SPAZER][2] if sateet & KYKY[PLASMA][2] else sateet


def aseta_kyvyt(peli, esineet, sateet):
    for nimi, arvo in zip(KYVYT, (esineet, esineet, sateet, paalla(sateet))):
        peli.kirjoita(nimi, arvo)


def pomon_kyvyt(numero, puuttuu=()):
    """Kyvyt pomon luona, kun osa puuttuu. Spazer jää, jos sen korvaava Plasma puuttuu, ja Mother Brainissa se on aina."""
    _, esineet, sateet = POMOT[numero]
    if PLASMA in puuttuu and numero >= GOLDEN_TORIZO:
        sateet |= KYKY[SPAZER][2]
    for kyky in puuttuu:
        esineet, sateet = esineet & ~KYKY[kyky][1], sateet & ~KYKY[kyky][2]
    if numero == MOTHER_BRAIN:
        sateet |= KYKY[SPAZER][2]
    return dict(zip(KYVYT, (esineet, esineet, sateet, paalla(sateet))))


def merkitse_puuttuviksi(peli, *kyvyt):
    """Kuin kyvyt olisi arvottu puuttuviksi jo aiemmin ja täydennys valittu niiden sijaan."""
    esineet, sateet = sum(KYKY[k][1] for k in kyvyt), sum(KYKY[k][2] for k in kyvyt)
    peli.kirjoita("BR_PuuttuuEsineet", esineet)
    peli.kirjoita("BR_PuuttuuSateet", sateet)
    for nimi in KYVYT:
        arvo = peli.lue(nimi) & ~(esineet if nimi.endswith("Items") else sateet)
        if PLASMA in kyvyt and SPAZER not in kyvyt and nimi.endswith("Beams") and peli.lue("BR_Pomo") >= GOLDEN_TORIZO:
            arvo |= KYKY[SPAZER][2]                                 # Plasma ei ole korvannut Spazeria
        if peli.lue("BR_Pomo") == MOTHER_BRAIN and (nimi == "CollectedBeams" or nimi == "EquippedBeams" and PLASMA in kyvyt):
            arvo |= KYKY[SPAZER][2]                                 # Mother Brainissa se on aina
        peli.kirjoita(nimi, arvo)


def valitse(peli, mita):
    """Tekee välihuoneen valinnan ilman jalustaa ja sulkee kykyviestin."""
    assert peli.lue("BR_Valinta") == 1
    peli.kirjoita("BR_Valittu", mita)
    peli.aja(1)
    assert peli.lue("BR_Valinta") == 2
    if mita == UUSI_KYKY:
        peli.aja(60)
        peli.paina("a")
        peli.aja(60)


def voitettu(peli, numero):
    """Onko pomo voitettu. Tavallisessa pelissä sen kertoo pelin oma voittolippu, boss rushissa kierroksen eteneminen."""
    if peli.lue("BR_Tila") == 1:
        return peli.lue("BR_Pomo") > numero
    alue, bitti = VOITTOLIPUT[numero]
    return bool(peli.lue(peli.osoite("SRAMMirror_Boss") + alue, 1) & bitti)


def pomon_huone(peli, numero):
    return huone(peli, "RoomHeader_" + POMOT[numero][0])


def tila(peli, nimet=TILA):
    return {nimi: peli.lue(nimi) for nimi in nimet}


def kello(peli):
    """Kokonaisaika: minuutit, sekunnit ja ruudut."""
    return tuple(peli.lue(f"BR_Kello{osa}") for osa in ("Minuutit", "Sekunnit", "Ruudut"))


def pomoajat(peli):
    """Pomojen ajat ruutuina."""
    alku = peli.osoite("BR_PomoAjat")
    return [peli.lue(alku + 4 * numero) * 3600 + peli.lue(alku + 4 * numero + 2) for numero in range(len(POMOT))]


def kokonaisaika(peli):
    minuutit, sekunnit, ruudut = kello(peli)
    return (minuutit * 60 + sekunnit) * 60 + ruudut


def mene_ovesta(peli, ovi):
    """Siirtyy suoraan ovesta (nimi tai osoite), olipa Samus missä tahansa. Samus voi jäädä uuden huoneen ulkopuolelle."""
    peli.kirjoita("DoorPointer", peli.osoite(ovi) & 0xFFFF)
    aseta_funktio(peli, "DoorTransitionFunction", "DoorTransitionFunction_HandleElevator")
    peli.kirjoita("GameState", 9)
    peli.aja(5)
    peli.aja_pelitilaan(8, enintaan=900)


def taustan_vinous(peli):
    """Taustan siirtymien jäännökset ruudun leveydestä ja korkeudesta. Muu kuin nolla piirtää laatat väärään kohtaan."""
    return [peli.lue(nimi) & 0xFF for nimi in ("BG1XOffset", "BG1YOffset")]


def sanat(peli, paikka, maara):
    return struct.unpack(f"<{maara}H", peli.lue_tavut(paikka, 2 * maara))


def taustan_kartta(peli):
    """BG1:n koko kartta: 64 x 32 laattaa kahtena 32 laatan levyisenä puolikkaana."""
    return struct.unpack("<2048H", peli.vram()[0xA000:0xB000])


def kentan_laatta(peli):
    """Funktio, joka palauttaa kenttädatan mukaisen laatan huoneen pikselistä (x, y)."""
    leveys = peli.lue("RoomWidthBlocks")
    kentta, taulu = sanat(peli, "LevelData", leveys * peli.lue("RoomHeightBlocks")), sanat(peli, "TileTable", 0x1000)

    def laatta(x, y):
        lohko = kentta[y // 16 * leveys + x // 16]
        peili_x, peili_y = lohko >> 10 & 1, lohko >> 11 & 1
        neljannes = (y // 8 % 2 ^ peili_y) * 2 + (x // 8 % 2 ^ peili_x)
        return taulu[(lohko & 0x3FF) * 4 + neljannes] ^ peili_x << 14 ^ peili_y << 15
    return laatta


def vaarat_laatat(peli):
    """Montako ruudulla näkyvää BG1:n laattaa eroaa huoneen kenttädatasta."""
    laatta, kartta = kentan_laatta(peli), taustan_kartta(peli)
    vasen, yla = peli.lue("Layer1XPosition"), peli.lue("Layer1YPosition")
    siirto_x, siirto_y = peli.lue("BG1XOffset"), peli.lue("BG1YOffset")
    vaaria = 0
    for y in range(yla + 40, yla + 216, 8):                         # HUDin alta ruudun alareunaan
        for x in range(vasen + 8, vasen + 248, 8):
            sarake, rivi = (x + siirto_x) // 8 % 64, (y + siirto_y) // 8 % 32
            vaaria += kartta[sarake // 32 * 1024 + rivi * 32 + sarake % 32] != laatta(x, y)
    return vaaria


def muuttuneet_laatat(peli, ennen):
    """Mitkä koko BG1-kartan laatat ovat vaihtuneet kartasta ennen, myös ruudun ulkopuolella: {(x, y): vastaako kenttädataa}.

    Paikat ovat huoneen pikseleitä. Toimii huoneissa, jotka ovat enintään kahden ruudun levyisiä: kartassa on tilaa vain niille."""
    leveys = 16 * peli.lue("RoomWidthBlocks")
    assert leveys <= 512
    laatta, yla = kentan_laatta(peli), peli.lue("Layer1YPosition")
    siirto_x, siirto_y = peli.lue("BG1XOffset"), peli.lue("BG1YOffset")
    muutokset = {}
    for kohta, (vanha, uusi) in enumerate(zip(ennen, taustan_kartta(peli))):
        if vanha != uusi:
            x = (kohta % 32 + kohta // 1024 * 32) * 8 - siirto_x & 511
            y = yla + (kohta % 1024 // 32 * 8 - siirto_y - yla & 255)
            muutokset[x // 8 * 8, y // 8 * 8] = x < leveys and uusi == laatta(x, y)
    return muutokset


def aukon_yli(peli):
    """Välihuoneen 3 romahtanut silta: aukon keskellä olevalle tasolle ja siltä toiselle puolelle. Onnistuu ilman Hi-Jumpia."""
    def maahan(*napit):
        peli.aja(4, *napit)
        for _ in range(90):
            if peli.lue("SamusYDirection") == 0:
                break
            peli.aja(1, *(napit if peli.lue("SamusXPosition") < 264 else ()))
        peli.aja(10)

    peli.aja(5, "oikea", "a")
    maahan("oikea")
    for _ in range(60):
        if peli.lue("SamusXPosition") >= 272:
            break
        peli.aja(1, "oikea")
    peli.aja(10)
    for _ in range(60):                                             # ylös reunan viereen ja vasta sitten sen päälle
        if peli.lue("SamusYPosition") < 138:
            break
        peli.aja(1, "a", *(("oikea",) if peli.lue("SamusXPosition") < 308 else ()))
    peli.aja(20, "oikea", "a")


def kulje(peli, suunta, enintaan=900, hyppien=False):
    """Kävelee ja ampuu, kunnes ovi vie seuraavaan huoneeseen. Palauttaa False, jos ovi ei aukea."""
    lahto = peli.lue("RoomPointer")
    # Uusissa huoneissa ja usean pomon luona ovelle noustaan portaita.
    valit = [peli.symbolit.get(nimi, 0) & 0xFFFF for nimi in ("Huone_Aloitus", *VALIHUONEET)]
    hyppien = hyppien or lahto in valit
    silta = peli.symbolit.get("Huone_Vali_3", 0) & 0xFFFF
    ennen, paikallaan = None, 0
    for ruutu in range(enintaan):
        if peli.lue("GameState") != 8:
            break
        nyt = peli.lue("SamusXPosition")
        ennen, paikallaan = nyt, paikallaan + 1 if nyt == ennen else 0
        if lahto in valit and paikallaan == 100:            # syvennys tai hylly: takaisin ja alas
            peli.aja(40, "vasen" if suunta == "oikea" else "oikea")
        sillalla = lahto == silta and peli.lue("SamusYPosition") < 150
        if sillalla and suunta == "oikea" and 176 <= nyt < 192:
            aukon_yli(peli)
        peli.aja(1, suunta, *(("x",) if ruutu % 8 < 4 else ()), *(("a",) if hyppien and not sillalla and ruutu % 80 < 40 else ()))
    else:
        return False
    peli.aja_pelitilaan(8)
    assert peli.lue("RoomPointer") != lahto
    return True


def poistu(peli, numero):
    """Kulkee voitetun pomon huoneesta ulos. Vie Samuksen ensin oven lähelle, jos matkalla on happoa tai kuoppa."""
    if numero == SPORE_SPAWN:                                       # ovi on lattiassa
        siirra(peli, 0x80, 0x2C0)
        return kulje(peli, "alas", 1500, hyppien=True)          # hypystä voi ampua alas
    if numero == CROCOMIRE:
        siirra(peli, 0x40, 0x80)
    if numero == GOLDEN_TORIZO:                                     # alakerran ovi on oikealla
        return kulje(peli, "oikea", 1500, hyppien=True)
    return kulje(peli, "vasen", 1500, hyppien=True)


def kaada(peli, numero):
    """Kaataa huoneen pomon. Pomon kunto pudotetaan yhteen, ja viimeinen osuma tulee Samuksen ammuksesta."""
    if numero == KRAID:
        kaada_kraid(peli)
    elif numero == CROCOMIRE:
        kaada_crocomire(peli)
    elif numero == MOTHER_BRAIN:
        kaada_mother_brain(peli)
    else:
        if numero == GOLDEN_TORIZO:                                 # herää vasta huoneen alakerrassa
            for x, y in ((0x68, 0x8B), (0x68, 0x130), (0x178, 0x190)):
                siirra(peli, x, y)
            peli.aja_kunnes(lambda: peli.lue("Enemy_YPosition") > 0x160)
        if numero == DRAYGON:                                       # hyökkää vain huoneen pohjalla olevan kimppuun
            siirra(peli, 0x80, 0x1B0)
        ohjuksilla = numero != GOLDEN_TORIZO                        # se väistää ohjukset
        if numero == GOLDEN_TORIZO and peli.lue("BR_Vaikea"):       # samassa huoneessa on myös Bomb Torizo, vihollinen 1
            bombin_kunto = peli.osoite("Enemy_health") + 0x40
            ammu_kunnes(peli, lambda: peli.lue(bombin_kunto) == 0, vihollinen=1)
        ammu_kunnes(peli, lambda: voitettu(peli, numero), ohjuksilla=ohjuksilla)


def kaada_kraid(peli):
    # Kraid nousee ensin täyteen kokoon. Kuolema alkaa samasta tilasta kuin viimeisestä osumasta.
    peli.kirjoita("Enemy_health", 1)
    peli.aja_kunnes(lambda: peli.lue("Enemy_YPosition") < 300)
    odota_funktiota(peli, "Kraid_function", "Function_Kraid_MainLoop_Thinking")
    peli.kirjoita("Enemy_health", 0)
    aseta_funktio(peli, "Kraid_function", "KraidDeath_Initialize")
    peli.aja_kunnes(lambda: voitettu(peli, KRAID))


def kaada_crocomire(peli):
    """Työntää Crocomiren sillalle. Se sulaa ja tulee luurankona seinän läpi, kun Samus palaa vasemmalle."""
    siirra(peli, 0x4C0, 0x9B, enintaan=200)
    vaihe = lambda: peli.lue("Crocomire_deathSequenceIndex")
    while vaihe() == 0:
        peli.kirjoita("Enemy_XPosition", peli.lue("Enemy_XPosition") + 2)
        peli.aja(1)
    peli.aja_kunnes(lambda: vaihe() == 0x3E)
    siirra(peli, 0x260, 0x9B)
    peli.aja_kunnes(lambda: voitettu(peli, CROCOMIRE))


def mother_brainin_toiseen_vaiheeseen(peli):
    """Lasi rikki ja ensimmäinen vaihe loppuun."""
    siirra(peli, 0xD0, 0x8B, askel=8)
    peli.kirjoita("SRAMMirror_Event", peli.lue("SRAMMirror_Event") | 4)     # lasi on rikki
    peli.kirjoita(peli.osoite("Enemy_health") + 0x40, 0)
    odota_funktiota(peli, "MotherBrainBody_function", "Function_MotherBrainBody_Phase2_Thinking")


def pakon_merkit(peli):
    """Mitkä merkit Zebesin itsetuhosta näkyvät juuri nyt."""
    vilkut = {peli.osoite("PaletteFXObjects_Tourian" + nimi) & 0xFFFF for nimi in (
        "8_ShutterRedFlashing", "10_BackgroundRedFlashing", "20_GeneralLevelRedFlashing", "40_RedFlashingArkanoidBlocksRedOrbs")}
    tekstit = {peli.osoite("Function_MBBody_Phase3_DeathSequence_" + nimi) & 0xFFFF for nimi in (
        "SpawnTimeBombSetSubtitle", "TypeOutZebesEscapeText")}
    varit = peli.osoite("PaletteFXObject_IDs")
    merkit = {"teksti": peli.lue("MotherBrainBody_function") in tekstit,
              "järistys": peli.lue("EarthquakeTimer") >= 0x8000,                    # ei lopu itsestään
              "punainen vilkku": any(peli.lue(varit + k) in vilkut for k in range(0, 16, 2)),
              "musiikki": peli.lue("MusicTrackIndex") == 7,
              "kello": peli.lue("TimerStatus") != 0,
              "tapahtuma": bool(peli.lue("SRAMMirror_Event") & 1 << 0x0E)}
    return {nimi for nimi, nakyy in merkit.items() if nakyy}


def mother_brainin_sateeseen(peli):
    """Lasi rikki ja toinen vaihe loppuun, kunnes sateenkaarisäde laukeaa.

    Sitä ennen Mother Brain voi arvonnasta riippuen vielä osua muilla hyökkäyksillä."""
    paan_kunto = peli.osoite("Enemy_health") + 0x40
    mother_brainin_toiseen_vaiheeseen(peli)
    peli.kirjoita(paan_kunto, 1)
    ammu_kunnes(peli, lambda: peli.lue(paan_kunto) == 0, vihollinen=1)
    peli.kirjoita("Energy", 1499)
    odota_funktiota(peli, "MotherBrainBody_function", "Function_MBBody_Phase2_FiringRainbowBeam_StartFiringRainbowBeam")


def kaada_mother_brain(peli):
    """Säde, vauvametroidin välikohtaus ja kolmas vaihe Hyper Beamilla."""
    mother_brainin_sateeseen(peli)
    viimeistele_mother_brain(peli)


def viimeistele_mother_brain(peli):
    """Säteen alusta voittoon."""
    paan_kunto = peli.osoite("Enemy_health") + 0x40
    odota_funktiota(peli, "MotherBrainBody_function", "Function_MBBody_Phase3_Fighting_Main", 12000)
    assert peli.lue("HyperBeam")
    peli.kirjoita(paan_kunto, 1)
    ammu_kunnes(peli, lambda: peli.lue(paan_kunto) == 0, vihollinen=1, ohjuksilla=False)
    peli.aja_kunnes(lambda: voitettu(peli, MOTHER_BRAIN))


def siirra(peli, x, y, askel=4, enintaan=600):
    """Vie Samuksen paikkaan pienin askelin, jotta kamera ja kenttä pysyvät mukana."""
    for _ in range(enintaan):
        for nimi, kohde in (("SamusXPosition", x), ("SamusYPosition", y)):
            nyt = peli.lue(nimi)
            peli.kirjoita(nimi, nyt + max(-askel, min(askel, kohde - nyt)))
        if abs(peli.lue("SamusXPosition") - x) <= 1 and abs(peli.lue("SamusYPosition") - y) <= 1:
            return
        peli.aja(1)


OSUMAKOHDAT = ((0, 0), (0, -20), (0, 20), (-20, 0), (20, 0), (0, -40), (-32, -32), (32, 32), (-32, 0), (32, 0),
               (-24, -90), (24, -60))


def ammu_kunnes(peli, ehto, vihollinen=0, ohjuksilla=True, enintaan=8000):
    """Ampuu ja ohjaa ammukset viholliseen, jonka kunto on yksi. Samus ei kuole kesken."""
    def viholliset(nimi):
        return peli.osoite("Enemy_" + nimi) + 0x40 * vihollinen
    for ruutu in range(enintaan):
        if ehto():
            peli.kirjoita("SelectedHUDItem", 0)
            return
        if ruutu % 40 == 0 and peli.lue(viholliset("health")) > 1:
            peli.kirjoita(viholliset("health"), 1)
        peli.kirjoita("Energy", 1499)
        if ohjuksilla:
            peli.kirjoita("Missiles", 200)
        peli.kirjoita("SelectedHUDItem", int(ohjuksilla))
        peli.aja(1, *(("x",) if ruutu % 12 < 3 else ()))
        dx, dy = OSUMAKOHDAT[ruutu // 6 % len(OSUMAKOHDAT)]
        for ammus in range(0, 10, 2):
            if peli.lue(peli.osoite("SamusProjectile_Types") + ammus):
                if not ohjuksilla:                                  # ladattu laukaus: muu ei tehoa Golden Torizoon
                    tyyppi = peli.osoite("SamusProjectile_Types") + ammus
                    peli.kirjoita(tyyppi, peli.lue(tyyppi) | 0x10)
                for suunta, siirto in (("X", dx), ("Y", dy)):
                    paikka = peli.lue(viholliset(suunta + "Position")) + siirto
                    peli.kirjoita(peli.osoite(f"SamusProjectile_{suunta}Positions") + ammus, paikka & 0xFFFF)
    raise AssertionError("pomo ei kaatunut: " + peli.tilanne())


def odota_funktiota(peli, muuttuja, rutiini, enintaan=3600):
    kohde = peli.osoite(rutiini) & 0xFFFF
    peli.aja_kunnes(lambda: peli.lue(muuttuja) == kohde, enintaan)


def aseta_funktio(peli, muuttuja, rutiini):
    peli.kirjoita(muuttuja, peli.osoite(rutiini) & 0xFFFF)
