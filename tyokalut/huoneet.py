"""Kääntää tekstikartat (huoneet/*.txt) pelin huonemuotoon.

  huoneet.py --rom <ROM> --ulos <kansio>       kirjoittaa <nimi>.bin-tiedostot ja huoneet_kentat.asm:n
  huoneet.py --rom <ROM> --kuvat <kansio>      piirtää kartat PNG:ksi ilman emulaattoria (ei repoon!)

Kansion omista kartoista tehdään huoneet_kentat.asm. Alikansion (huoneet/tg) kentät kääntää sen oma työkalu, ja täällä syntyy
vain <alikansio>_tyyli.asm: merkistön omat värit ja laattakopiot.

Kartan muoto on kuvattu tiedostossa huoneet/LUEMINUT.md.
"""

import argparse
import re
import sys
from pathlib import Path

from huoneet_pakkaus import pakkaa

KARTAT = Path(__file__).resolve().parent.parent / "huoneet"
RUUTU = 16                  # ruudun sivu laattoina
ENIMMAISLAATAT = 0x6400 // 2  # pelin varaama tila kenttädatalle ($7F:0002-6401), 50 ruutua
LAATASTOJA = 0x1D           # pelin laatastot 00-1C
OVIA = 0x80                 # peli lukee oven numerosta seitsemän bittiä
VALI_ASETUKSET = ("jalustat", "pylvas", "vihje", "viesti", "valo", "musiikki", "tehoste", "fx", "varjo")     # välihuoneiden asetukset: vali_asm
VIHJEPAIKKOJA = 3           # helppo, perustekniikka ja vaikea
LISAT = VALI_ASETUKSET + ("alku", "lahto", "maali", "plm", "energia", "esineet", "paluu", "vesi", "laava", "kuuma", "vihollinen", "pomo")   # Training Groundsin asetukset, jotka tulkitsee tg.py
OSIOT = ("merkit", "leimat", "kartta", "tausta", "leimaukset", "paletti", "kopiot")
TYYPIT = {
    "ilma": 0x0, "rinne": 0x1, "ovi": 0x9, "piikki": 0xA, "kiintea": 0x8, "ammuttava": 0xC,
    "ilmapiikki": 0x2, "erikoisilma": 0x3, "jatkeV": 0x5, "jatkeP": 0xD, "pommitettava": 0xF, "murtuva": 0xB, "tartunta": 0xE,
}
PEILI_X, PEILI_Y = 0x400, 0x800


class Karttavirhe(Exception):
    pass


def _luku(teksti, missa):
    if not re.fullmatch(r"[0-9A-Fa-f]+", teksti):
        raise Karttavirhe(f"{missa}: '{teksti}' ei ole heksaluku")
    return int(teksti, 16)


def _kymmenluku(teksti, missa):
    if not re.fullmatch(r"-?[0-9]+", teksti):
        raise Karttavirhe(f"{missa}: '{teksti}' ei ole kokonaisluku")
    return int(teksti)


def lue_laatta(teksti, missa):
    """'1A6hv' -> laatan numero ja peilaukset samassa sanassa."""
    ydin = teksti.rstrip("hv")
    peilit = teksti[len(ydin):]
    numero = _luku(ydin, missa)
    if numero > 0x3FF:
        raise Karttavirhe(f"{missa}: laatta {teksti} on yli 3FF")
    return numero | (PEILI_X if "h" in peilit else 0) | (PEILI_Y if "v" in peilit else 0)


def lue_ruutu(sanat, missa):
    """['13C', 'kiintea', '02'] -> (kentän sana, BTS)."""
    if not sanat or len(sanat) > 3:
        raise Karttavirhe(f"{missa}: odotettiin 'laatta [tyyppi [BTS]]'")
    tyyppi = sanat[1] if len(sanat) > 1 else "ilma"
    if tyyppi not in TYYPIT:
        raise Karttavirhe(f"{missa}: tuntematon tyyppi '{tyyppi}'")
    bts = _luku(sanat[2], missa) if len(sanat) > 2 else 0
    if bts > 0xFF:
        raise Karttavirhe(f"{missa}: BTS on yli FF")
    return lue_laatta(sanat[0], missa) | TYYPIT[tyyppi] << 12, bts


def lue_varit(sanat, missa):
    """['5', '1', 'C89848', ...] -> {värin numero 0-127: SNES-väri}. Sanat ovat paletti, ensimmäinen väri ja värit RRGGBB."""
    if len(sanat) < 3:
        raise Karttavirhe(f"{missa}: odotettiin 'paletti väri RRGGBB...'")
    paletti, eka = (_kymmenluku(s, missa) for s in sanat[:2])
    if not (0 <= paletti <= 7 and 0 <= eka and eka + len(sanat) - 2 <= 16):
        raise Karttavirhe(f"{missa}: paletit ovat 0-7 ja värit 0-15")
    varit = {}
    for n, teksti in enumerate(sanat[2:]):
        if len(teksti) != 6:
            raise Karttavirhe(f"{missa}: väri '{teksti}' ei ole muotoa RRGGBB")
        rgb = _luku(teksti, missa)
        varit[paletti * 16 + eka + n] = sum((rgb >> 16 - 8 * k & 0xFF) >> 3 << 5 * k for k in range(3))
    return varit


def lue_kopio(sanat, missa):
    """['3F0', '340', '2', 'takana'] -> (uusi laatta, (lähde, pois jäävät bitit, lisättävät bitit)). '-' jättää paletin ennalleen."""
    if len(sanat) not in (3, 4) or (len(sanat) == 4 and sanat[3] not in ("takana", "edessa")):
        raise Karttavirhe(f"{missa}: odotettiin 'laatta lähde paletti [takana|edessa]'")
    uusi, lahde = (_luku(s, missa) for s in sanat[:2])
    if max(uusi, lahde) > 0x3FF:
        raise Karttavirhe(f"{missa}: laatta on yli 3FF")
    pois = lisaa = 0
    if sanat[2] != "-":
        paletti = _kymmenluku(sanat[2], missa)
        if not 0 <= paletti <= 7:
            raise Karttavirhe(f"{missa}: paletit ovat 0-7")
        pois, lisaa = 0x1C00, paletti << 10
    if len(sanat) == 4:
        pois |= 0x2000
        lisaa |= 0x2000 if sanat[3] == "edessa" else 0
    return uusi, (lahde, pois, lisaa)


def lue_merkki(sanat, missa):
    """Kuten lue_ruutu, mutta laattoja voi olla monta: '13C|13Ch|13B|13Bh'. Ne vuorottelevat kartalla."""
    if not sanat:
        raise Karttavirhe(f"{missa}: merkiltä puuttuu laatta")
    return [lue_ruutu([laatta] + sanat[1:], missa) for laatta in sanat[0].split("|")]


def _vuoro(vaihdot, x, y):
    # Rivi siirtää vuoroa kahdella, joten parillinen määrä pitää vasemman ja oikean puolikkaan vierekkäin.
    return vaihdot[(x + 2 * y) % len(vaihdot)]


def _peilaa(ruutu):
    sana, bts = ruutu
    if sana >> 12 == TYYPIT["rinne"]:
        bts ^= 0x40
    return sana ^ PEILI_X, bts


class Kartta:
    def __init__(self, nimi):
        self.nimi = nimi
        self.leveys = self.korkeus = None    # ruutuina
        self.laatasto = None
        self.merkit = {}
        self.leimat = {}
        self.paletti = {}                    # omat värit: numero 0-127 -> SNES-väri
        self.kopiot = {}                     # omat laatat: numero -> (lähde, pois jäävät bitit, lisättävät bitit)
        self.tyyli = None                    # merkistö, jossa edelliset ovat
        self.lisat = []                      # (missa, sanat): asetukset, joita tämä työkalu ei tulkitse
        self.etuala = []
        self.tausta = None
        self.ovia = 0                        # näin monta ovea huoneen ovilistassa pitää olla
        self.ovien_paikat = []               # (puoli, ylin rivi, numero)

    @property
    def laattoja(self):
        return self.leveys * RUUTU, self.korkeus * RUUTU

    def data(self):
        """Purettu huonedata: koko, laatat, BTS ja tausta."""
        ruudut = [r for rivi in self.etuala for r in rivi]
        ulos = bytearray((len(ruudut) * 2).to_bytes(2, "little"))
        ulos += b"".join(s.to_bytes(2, "little") for s, _ in ruudut)
        ulos += bytes(b for _, b in ruudut)
        if self.tausta:
            ulos += b"".join((s & 0xFFF).to_bytes(2, "little") for rivi in self.tausta for s, _ in rivi)
        return bytes(ulos)


def _osiot(polku):
    """Tuottaa (osio, rivinumero, rivi). '#' rivin alussa on kommentti, paitsi kartoissa."""
    osio = "asetukset"
    try:
        teksti = polku.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        raise Karttavirhe(f"{polku.name}: tiedosto ei ole UTF-8-muodossa") from None
    for n, rivi in enumerate(teksti.splitlines(), 1):
        # Merkistöissä on merkit [ ja ], joten kartan rivi voi näyttää osiolta.
        nimi = rivi.rstrip()[1:-1] if rivi.startswith("[") and rivi.rstrip().endswith("]") else None
        if nimi in OSIOT or (nimi is not None and osio not in ("kartta", "tausta")):
            osio = nimi
        elif osio in ("kartta", "tausta"):
            if rivi:
                yield osio, n, rivi
        elif rivi.strip() and not rivi.lstrip().startswith("#"):
            yield osio, n, rivi


def lue_kartta(polku):
    polku = Path(polku)
    if not re.fullmatch(r"[A-Za-z0-9_]+", polku.stem):
        raise Karttavirhe(f"{polku.name}: nimessä saa olla vain kirjaimia a-z, numeroita ja alaviivoja")
    kartta = Kartta(polku.stem)
    rivit = {}
    leimaukset, ovet = [], []

    def lue(tiedosto, luettu=()):
        """Myöhemmin luettu voittaa: tiedoston omat rivit korvaavat pohjan ja merkistön rivit."""
        if tiedosto in luettu:
            raise Karttavirhe(f"{tiedosto.name}: tiedosto viittaa itseensä")
        if not tiedosto.is_file():
            raise Karttavirhe(f"{luettu[-1].name if luettu else ''}: tiedostoa {tiedosto.name} ei ole")
        leima, omat = None, {}
        for osio, n, rivi in _osiot(tiedosto):
            missa = f"{tiedosto.name}:{n}"
            sanat = rivi.split()
            if osio == "asetukset":
                if sanat[0] in ("merkisto", "pohja") and len(sanat) == 2:
                    lue(tiedosto.parent / sanat[1], (*luettu, tiedosto))
                elif sanat[0] == "koko" and len(sanat) == 3:
                    kartta.leveys, kartta.korkeus = (_kymmenluku(s, missa) for s in sanat[1:])
                    if min(kartta.leveys, kartta.korkeus) < 1:
                        raise Karttavirhe(f"{missa}: koon pitää olla vähintään 1 1")
                elif sanat[0] == "laatasto" and len(sanat) == 2:
                    kartta.laatasto = _luku(sanat[1], missa)
                    if kartta.laatasto >= LAATASTOJA:
                        raise Karttavirhe(f"{missa}: laatastoa {sanat[1]} ei ole, suurin on {LAATASTOJA - 1:X}")
                elif sanat[0] == "ovi" and len(sanat) == 4 and sanat[1] in ("vasen", "oikea"):
                    ylin, numero = (_kymmenluku(s, missa) for s in sanat[2:])
                    if not 0 <= numero < OVIA:
                        raise Karttavirhe(f"{missa}: oven numeron pitää olla 0-{OVIA - 1}")
                    ovet.append((missa, sanat[1], ylin, numero))
                elif sanat[0] in LISAT:
                    kartta.lisat.append((missa, sanat))
                else:
                    raise Karttavirhe(f"{missa}: tuntematon asetus '{rivi.strip()}'")
            elif osio == "merkit":
                if len(sanat[0]) != 1:
                    raise Karttavirhe(f"{missa}: merkin pitää olla yksi merkki")
                kartta.merkit[sanat[0]] = lue_merkki(sanat[1:], missa)
            elif osio in ("paletti", "kopiot"):
                if not tiedosto.stem.startswith("_") or kartta.tyyli not in (None, tiedosto.stem[1:]):
                    raise Karttavirhe(f"{missa}: osio [{osio}] saa olla vain yhdessä merkistössä")
                kartta.tyyli = tiedosto.stem[1:]
                if osio == "paletti":
                    kartta.paletti.update(lue_varit(sanat, missa))
                else:
                    uusi, kopio = lue_kopio(sanat, missa)
                    kartta.kopiot[uusi] = kopio
            elif osio == "leimat":
                # "nimi:" aloittaa leiman, seuraavat rivit ovat sen rivejä: laatta[/tyyppi[/BTS]], '.' ohittaa.
                if len(sanat) == 1 and sanat[0].endswith(":"):
                    leima = kartta.leimat[sanat[0][:-1]] = []
                elif leima is None:
                    raise Karttavirhe(f"{missa}: leimalta puuttuu nimi")
                else:
                    leima.append([None if s == "." else lue_ruutu(s.split("/"), missa) for s in sanat])
            elif osio == "leimaukset":
                kerros = "kartta"
                if sanat[0] == "tausta":
                    kerros, sanat = "tausta", sanat[1:]
                if len(sanat) not in (3, 4) or (len(sanat) == 4 and sanat[3] != "h"):
                    raise Karttavirhe(f"{missa}: odotettiin '[tausta] x y nimi [h]'")
                x, y = (_kymmenluku(s, missa) for s in sanat[:2])
                leimaukset.append((missa, kerros, x, y, sanat[2], len(sanat) == 4))
            elif osio in ("kartta", "tausta"):
                omat.setdefault(osio, []).append((missa, rivi))
            else:
                raise Karttavirhe(f"{missa}: tuntematon osio [{osio}]")
        rivit.update(omat)

    lue(polku)
    if not kartta.leveys or not kartta.korkeus or kartta.laatasto is None:
        raise Karttavirhe(f"{polku.name}: koko tai laatasto puuttuu")
    leveys, korkeus = kartta.laattoja
    if leveys * korkeus > ENIMMAISLAATAT:
        raise Karttavirhe(f"{polku.name}: huone on liian suuri pelille")

    def ruudukko(osio):
        maara = len(rivit.get(osio, ()))
        if maara != korkeus:
            raise Karttavirhe(f"{polku.name}: osiossa [{osio}] on {maara} riviä, pitäisi olla {korkeus}")
        tulos = []
        for y, (missa, rivi) in enumerate(rivit[osio]):
            if len(rivi) != leveys:
                raise Karttavirhe(f"{missa}: rivillä on {len(rivi)} merkkiä, pitäisi olla {leveys}")
            puuttuu = sorted(set(rivi) - set(kartta.merkit))
            if puuttuu:
                raise Karttavirhe(f"{missa}: merkkiä '{puuttuu[0]}' ei ole määritelty")
            tulos.append([_vuoro(kartta.merkit[m], x, y) for x, m in enumerate(rivi)])
        return tulos

    kartta.etuala = ruudukko("kartta")
    if "tausta" in rivit:
        kartta.tausta = ruudukko("tausta")

    # Koulussa tyhjä tausta (merkki ,) seinään leimattujen laattojen taakse: niiden läpinäkyvistä kohdista näkyisi muuten pylväitä.
    umpinainen = kartta.merkit.get(",") if kartta.kopiot and kartta.tausta else None
    for missa, kerros, x, y, nimi, peilattu in leimaukset:
        kohde = kartta.etuala if kerros == "kartta" else kartta.tausta
        if kohde is None or nimi not in kartta.leimat:
            raise Karttavirhe(f"{missa}: leimaa '{nimi}' tai taustaa ei ole")
        for dy, lr in enumerate(kartta.leimat[nimi]):
            for dx, ruutu in enumerate([r and _peilaa(r) for r in reversed(lr)] if peilattu else lr):
                if ruutu is None:
                    continue
                if not (0 <= x + dx < leveys and 0 <= y + dy < korkeus):
                    raise Karttavirhe(f"{missa}: leima '{nimi}' menee kartan yli")
                kohde[y + dy][x + dx] = ruutu
                if umpinainen and kerros == "kartta" and ruutu[0] >> 12 == TYYPIT["kiintea"]:
                    kartta.tausta[y + dy][x + dx] = umpinainen[0]

    kartta.ovien_paikat = [(puoli, rivi, numero) for _, puoli, rivi, numero in ovet]
    kartta.ovia = max((numero + 1 for *_, numero in ovet), default=0)
    for missa, puoli, rivi, numero in ovet:
        if not 0 <= rivi <= korkeus - 4:
            raise Karttavirhe(f"{missa}: ovi ei mahdu huoneeseen")
        _piirra_ovi(kartta.etuala, puoli, rivi, numero)
    return kartta


def _piirra_ovi(etuala, puoli, rivi, numero):
    """Sininen ovi: reunassa siirtymälaatat (tyyppi 9), sen vieressä ammuttava ovi neljänä laattana."""
    vasen = puoli == "vasen"
    peili = PEILI_X if vasen else 0
    reuna, luukku = (0, 1) if vasen else (-1, -2)
    karmit = (0x040, 0x060, 0x060 | PEILI_Y, 0x040 | PEILI_Y)
    luukut = (0x00C, 0x02C, 0x02C | PEILI_Y, 0x00C | PEILI_Y)
    for k in range(4):
        etuala[rivi + k][reuna] = (karmit[k] | peili | TYYPIT["ovi"] << 12, numero)
        # Ylin laatta ottaa osuman (BTS 40 = ovi vasemmalle, 41 = oikealle), muut viittaavat siihen.
        tyyppi, bts = (TYYPIT["ammuttava"], 0x41 if vasen else 0x40) if k == 0 else (TYYPIT["jatkeP"], 0x100 - k)
        etuala[rivi + k][luukku] = (luukut[k] | peili | tyyppi << 12, bts)


def kartat(kansio):
    """Kansion kartat. Merkistöt (_*.txt) ohitetaan."""
    return [lue_kartta(p) for p in sorted(Path(kansio).glob("*.txt")) if not p.name.startswith("_")]


def kaanna(kansio, tulos):
    tulos = Path(tulos)
    tulos.mkdir(parents=True, exist_ok=True)
    kaikki = kartat(kansio)
    valit = [k for k in kaikki if k.nimi.startswith("vali_")]
    kentat_asm([k for k in kaikki if k not in valit], tulos, "huoneet_kentat.asm")
    kentat_asm(valit, tulos, "vali_kentat.asm")
    (tulos / "vali_tiedot.asm").write_text(vali_asm(valit), encoding="utf-8")
    for kuva in ("vihje", "kynnet"):
        (tulos / f"{kuva}.bin").write_bytes(lue_kuva(Path(kansio) / f"_{kuva}.txt"))
    for alikansio in alikansiot(kansio):
        (tulos / f"{alikansio.name}_tyyli.asm").write_text(tyyli_asm(kartat(alikansio)), encoding="utf-8")


def kentat_asm(kartat_, tulos, nimi):
    asm = ["; Tehty työkalulla tyokalut/huoneet.py. Älä muokkaa."]
    for kartta in kartat_:
        pakattu = pakkaa(kartta.data())
        (tulos / f"{kartta.nimi}.bin").write_bytes(pakattu)
        asm += [f"!Laatasto_{kartta.nimi} = ${kartta.laatasto:02X}",
                f"!Leveys_{kartta.nimi} = {kartta.leveys}", f"!Korkeus_{kartta.nimi} = {kartta.korkeus}",
                f"!Ovia_{kartta.nimi} = {kartta.ovia}",
                f"Kentta_{kartta.nimi}:", f'incbin "{kartta.nimi}.bin" ; {len(pakattu)} tavua']
    (tulos / nimi).write_text("\n".join(asm) + "\n", encoding="utf-8")


def vali_tiedot(kartta):
    """Välihuoneen asetukset: nimi -> sanat. Vihjeet ovat listana {paikka 1-3: (x, y)}."""
    tiedot, vihjeet = {}, {}
    for missa, (nimi, *sanat) in kartta.lisat:
        if nimi == "vihje":
            paikka, x, y = (_kymmenluku(s, missa) for s in sanat[:3])
            if not 1 <= paikka <= VIHJEPAIKKOJA or not (0 <= x < kartta.laattoja[0] and 0 <= y < kartta.laattoja[1]):
                raise Karttavirhe(f"{missa}: vihjeen paikka on 1-{VIHJEPAIKKOJA} ja sen on oltava kartalla")
            if kartta.etuala[y][x][0] >> 12 != TYYPIT["ilma"]:
                raise Karttavirhe(f"{missa}: vihje on seinän sisällä")
            vihjeet[paikka] = (x, y)
        elif nimi in VALI_ASETUKSET:
            tiedot[nimi] = sanat
    return tiedot, vihjeet


def varjon_paikka(kartta, paikka):
    """Varjon seisomapaikka pikseleinä. paikka = sarake ja rivi, jonka päällä se seisoo."""
    x, y = paikka
    if (x, y) == (0, 0):
        return "0, 0"
    leveys, korkeus = kartta.laattoja
    if not (0 < x < leveys - 1 and 3 <= y < korkeus):
        raise Karttavirhe(f"{kartta.nimi}.txt: varjo ei ole kartalla")
    if kartta.etuala[y][x][0] >> 12 != TYYPIT["kiintea"] or any(kartta.etuala[y - k][x][0] >> 12 for k in (1, 2, 3)):
        raise Karttavirhe(f"{kartta.nimi}.txt: varjon alla pitää olla lattia ja yllä kolme laattaa tilaa")
    return f"{x * 16 + 8}, {y * 16 - 21}"


def vali_asm(kartat_):
    """Taulukko Vali_Tiedot_<n> jokaisesta välihuoneesta vali_<n>.txt. Kentät: src/vali/pohja.asm, !VT_*."""
    asm = ["; Tehty työkalulla tyokalut/huoneet.py. Älä muokkaa."]
    for kartta in kartat_:
        tiedot, vihjeet = vali_tiedot(kartta)
        missa, n = f"{kartta.nimi}.txt", kartta.nimi.split("_")[1]

        def luvut(nimi, maara, oletus, muunnin=_kymmenluku):
            sanat = tiedot.get(nimi, oletus)
            if len(sanat) != maara:
                raise Karttavirhe(f"{missa}: asetuksessa {nimi} pitää olla {maara} lukua")
            return [muunnin(str(s), missa) for s in sanat]
        ovi = next(rivi for puoli, rivi, _ in kartta.ovien_paikat if puoli == "vasen")
        oikeat = [rivi for puoli, rivi, _ in kartta.ovien_paikat if puoli == "oikea"]
        oikea1, oikea2 = oikeat[0], oikeat[1] if len(oikeat) > 1 else 0xFFFF
        y, *xt = luvut("jalustat", 4, (0, 0, 0, 0))
        sanat = [*luvut("valo", 1, (16,)), *luvut("viesti", 1, (10,)), ovi, y, *xt, *luvut("pylvas", 3, (0, 0, 0), _luku)]
        for paikka in range(1, VIHJEPAIKKOJA + 1):
            sanat += vihjeet.get(paikka, (0, 0))
        musiikki, kappale = luvut("musiikki", 2, (0, 0), _luku)
        asm += [f"!Musiikki_{kartta.nimi} = ${musiikki:02X}", f"!Kappale_{kartta.nimi} = {kappale}",
                f"!Ovirivi_{kartta.nimi} = {ovi}", f"!Fx_{kartta.nimi} = FX_{tiedot.get('fx', ['EiMitaan'])[0]}", f"Vali_Tiedot_{n}:", "    dw " + ", ".join(map(str, sanat)),
                f"    dw Tehoste_{tiedot.get('tehoste', ['ei'])[0]}, {varjon_paikka(kartta, luvut('varjo', 2, (0, 0)))}, {oikea1}, ${oikea2:04X}"]
    return "\n".join(asm) + "\n"


def lue_kuva(polku):
    """16x16-kuvat merkkeinä (heksaluku = väri, '.' = läpinäkyvä) pelin nelivärilaatoiksi: joka kuvasta neljä 8x8-laattaa."""
    rivit = [r for r in Path(polku).read_text(encoding="utf-8").splitlines() if r and not r.startswith("#")]
    if len(rivit) % RUUTU or any(len(r) != RUUTU for r in rivit):
        raise Karttavirhe(f"{Path(polku).name}: kuvassa pitää olla 16 riviä ja 16 merkkiä rivillä")
    ulos = bytearray()
    for kuva in range(0, len(rivit), RUUTU):
        for y0, x0 in ((0, 0), (0, 8), (8, 0), (8, 8)):
            tasot = [[0] * 8 for _ in range(4)]
            for y in range(8):
                for x, merkki in enumerate(rivit[kuva + y0 + y][x0:x0 + 8]):
                    vari = 0 if merkki == "." else int(merkki, 16)
                    for t in range(4):
                        tasot[t][y] |= (vari >> t & 1) << 7 - x
            for a, b in ((0, 1), (2, 3)):
                for y in range(8):
                    ulos += bytes((tasot[a][y], tasot[b][y]))
    return bytes(ulos)


def tyyli_asm(kartat_):
    """Merkistöjen omat värit ja laattakopiot: Tyyli_<merkistö>_Varit ja _Kopiot, lopussa $FFFF."""
    asm = ["; Tehty työkalulla tyokalut/huoneet.py. Älä muokkaa."]
    for nimi, kartta in {k.tyyli: k for k in kartat_ if k.tyyli}.items():
        asm += [f"Tyyli_{nimi}_Varit:       ; kohta paletissa tavuina, väri"]
        asm += [f"    dw ${2 * n:04X},${vari:04X}" for n, vari in sorted(kartta.paletti.items())]
        asm += ["    dw $FFFF", f"Tyyli_{nimi}_Kopiot:      ; kohde ja lähde laattataulussa tavuina, säilyvät bitit, lisättävät bitit"]
        asm += [f"    dw ${8 * uusi:04X},${8 * lahde:04X},${0xFFFF ^ pois:04X},${lisaa:04X}"
                for uusi, (lahde, pois, lisaa) in sorted(kartta.kopiot.items())]
        asm += ["    dw $FFFF"]
    return "\n".join(asm) + "\n"


def alikansiot(kansio):
    return sorted(p for p in Path(kansio).iterdir() if p.is_dir())


def piirra(rom, kansio, tulos):
    from huoneet_kuva import Laatasto, piirra_kentta
    rom = Path(rom).read_bytes()
    Path(tulos).mkdir(parents=True, exist_ok=True)
    for kartta in [k for p in (Path(kansio), *alikansiot(kansio)) for k in kartat(p)]:
        laatasto = Laatasto(rom, kartta.laatasto)
        laatasto.muuta(kartta.paletti, kartta.kopiot)
        kuva = piirra_kentta(laatasto, kartta.data(), kartta.leveys * RUUTU)
        kuva.save(Path(tulos) / f"{kartta.nimi}.png")


def main():
    parseri = argparse.ArgumentParser(description="Kääntää tekstikartat pelin huonemuotoon.")
    parseri.add_argument("--rom", required=True, help="alkuperäinen ROM (vain kuvien laatat luetaan siitä)")
    parseri.add_argument("--ulos", help="kansio käännetyille kentille")
    parseri.add_argument("--kuvat", help="kansio esikatselukuville")
    parseri.add_argument("--kartat", default=KARTAT, help="karttakansio (oletus huoneet/)")
    valinnat = parseri.parse_args()
    try:
        if valinnat.ulos:
            kaanna(valinnat.kartat, valinnat.ulos)
        if valinnat.kuvat:
            piirra(valinnat.rom, valinnat.kartat, valinnat.kuvat)
    except Karttavirhe as virhe:
        sys.exit(f"Virhe kartassa: {virhe}")


if __name__ == "__main__":
    main()
