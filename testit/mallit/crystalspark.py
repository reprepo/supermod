"""Crystal sparkin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from charge import paikalle
from crystalflash import KAIKKI, POMMIT, valitse
from shinespark import lataa

KORKEUS = 22                            # sama kuin !KS_Korkeus (src/tg/tekniikat/crystalspark.asm)
SEISOO = 21                             # Samuksen keskikohta lattiasta seistessä
ENNEN_LOPPUA = (20, 16, 24, 12, 28)     # ruutuja lähtöasennon hypystä räjähdyksen loppuun


def pommin_y(n):
    """Lasketun power bombin korkeus, None ennen laskua."""
    alku = n.peli.osoite("SamusProjectile_Types")
    for k in range(10, 20, 2):
        if n.lue(alku + k) & 0xF00 == 0x300:
            return n.lue(n.peli.osoite("SamusProjectile_YPositions") + k)
    return None


def laske_pommi(n, lattia, *suunta, hypyt=(2, 3, 4, 6, 8), odotukset=(4, 8, 12, 16)):
    """Hyppää, muuttuu ilmassa palloksi ja laskee pommin tarkalleen oikealle korkeudelle. Etsii painallusten ruudut."""
    tavoite = lattia - KORKEUS

    def yritys(hyppy, odotus, lasku):
        n.aja(hyppy, "a", *suunta)
        n.aja(odotus)
        n.aja(1, "alas")
        n.aja(1)
        n.aja(1, "alas")
        n.aja(lasku)
        n.aja(1, "x")
        n.aja(2)
    n.kokeile([lambda h=h, o=o, k=k: yritys(h, o, k) for h in hypyt for o in odotukset for k in range(3, 26)],
              lambda: pommin_y(n) == tavoite)


def flash(n, onnistui=lambda n: n.lue("KS_Puku")):
    """Pystyyn, hyppy räjähdyksen lopussa ja neljä nappia pohjaan."""
    n.kunnes(lambda: n.liike == 4, enintaan=60)
    n.aja(2, "ylos")
    n.aja(6)
    n.aja(2, "ylos")
    n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)
    alku = n.tallenna()
    kesto = n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), enintaan=300)
    n.lataa(alku)

    def yritys(ennen):
        n.aja(kesto - ennen)
        n.aja(2, "a")
        n.kunnes(lambda: onnistui(n), *KAIKKI, enintaan=50)
    n.kokeile([lambda e=e: yritys(e) for e in ENNEN_LOPPUA], lambda: onnistui(n))
    n.kunnes(lambda: n.liike != 0x1B, enintaan=400)
    n.aja(10)


def lataus_ja_temppu(n, lattia):
    valitse(n, POMMIT)
    lataa(n)
    n.aja(10)
    n.aja(2, "ylos")
    n.aja(4, "vasen")
    laske_pommi(n, lattia, "vasen")
    flash(n)


def taso_1(n):
    valitse(n, POMMIT)
    paikalle(n, 250)
    laske_pommi(n, 192)
    flash(n)
    n.aja(30)


def taso_2(n):
    lataus_ja_temppu(n, 192)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=500)


def tasanteelle(n, x, lattia, enintaan=200):
    """Hyppää ja ohjaa ilmassa kohti saraketta x, kunnes seisoo lattian korkeudella. Ei juokse, koska juoksu vie puvun."""
    for _ in range(enintaan):
        if abs(n.y - (lattia - SEISOO)) <= 2 and n.liike in (0, 1):
            return
        n.aja(1, "a", *(("oikea",) if n.x < x - 4 else ("vasen",) if n.x > x + 4 else ()))
    raise TimeoutError(f"tasanteelle ei päästy: x {n.x}, y {n.y}")


def taso_3(n):
    lataus_ja_temppu(n, 432)
    n.kunnes(lambda: n.x >= 44 * 16, "oikea", enintaan=300)
    for x, lattia in ((49 * 16, 368), (46 * 16, 304), (52 * 16, 240)):
        tasanteelle(n, x, lattia)
        n.aja(10)
    n.kunnes(lambda: n.x >= 55 * 16 + 4, "oikea", enintaan=200)
    n.aja(6)
    n.kunnes(lambda: n.y < 12 * 16 and n.liike in (0, 1), "oikea", "a", enintaan=200)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=200)
