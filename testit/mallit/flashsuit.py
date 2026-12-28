"""Flash suitin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from crystalflash import KAIKKI, POMMIT, valitse
from crystalspark import laske_pommi

VAALEA = 9 * 16 + 8                     # lattia, jolta puvun saa
HISSI = 15 * 16
YLA, ALA = 13 * 16, 20 * 16             # hissin päiden lattiat
VALMIINA = tuple(k for k in KAIKKI if k != "alas")
ALKUUN = 8                              # näin monta ruutua ennen räjähdyksen loppua muut kolme nappia ovat pohjassa


def kavele(n, x, enintaan=600):
    n.kunnes(lambda: n.x >= x, "oikea", enintaan=enintaan)


def laukaise(n, *suunta):
    """Pysähdys ja hyppy suoraan ylös. Lento kääntyy lopuksi hyllylle."""
    n.aja(12)
    n.aja(4, "a")
    n.aja(40, "a", "ylos")
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)


def hissille(n):
    """Power bomb hissin yllä seisovan Samuksen korkeudelle ja pystyyn. Räjähdys on alkanut."""
    valitse(n, POMMIT)
    n.kunnes(lambda: n.x >= HISSI - 6, "oikea")
    n.aja(12)
    laske_pommi(n, YLA + 1, hypyt=(11, 10, 9), odotukset=range(3, 10))      # yhtä pikseliä alempana kuin crystal sparkissa
    n.kunnes(lambda: n.liike == 4, enintaan=60)
    n.aja(2, "ylos")
    n.aja(6)
    n.aja(2, "ylos")
    n.kunnes(lambda: n.lue("PowerBombExplosionStatus"), enintaan=200)


def rajahdyksen_kesto(n):
    alku = n.tallenna()
    kesto = n.kunnes(lambda: not n.lue("PowerBombExplosionStatus"), enintaan=300)
    n.lataa(alku)
    return kesto


def hissin_lahto(n, ero=0):
    """Kolme nappia pohjaan ja alas ruudulla, jolla räjähdys loppuu. ero = ruutuja myöhässä."""
    kesto = rajahdyksen_kesto(n)
    n.aja(kesto - 1 + min(ero, 0) - ALKUUN)
    n.aja(ALKUUN + max(ero, 0), *VALMIINA)
    n.aja(2 - min(ero, 0), *KAIKKI)


def alas(n):
    n.kunnes(lambda: not n.lue("ElevatorStatus"), enintaan=200)
    n.aja(10)


def taso_1(n):
    kavele(n, VAALEA)
    laukaise(n)
    n.kunnes(lambda: n.liike in (0, 1), enintaan=200)
    n.aja(20)


def taso_2(n):
    kavele(n, 13 * 16)
    for este, taakse in ((17, 21), (26, 31)):
        kavele(n, (este - 3) * 16)
        n.kunnes(lambda: n.x >= taakse * 16, "oikea", "a", enintaan=200)
        n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=100)
    kavele(n, 42 * 16)
    laukaise(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_3(n):
    hissille(n)
    hissin_lahto(n)
    alas(n)
    kavele(n, 44 * 16)
    laukaise(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_4(n):
    hissille(n)
    hissin_lahto(n)
    alas(n)
    # 1. laava (sar. 24-27), 2. seinä (sar. 34-35), 3. laava (sar. 43-47)
    n.kunnes(lambda: n.x >= 23 * 16 - 8, "oikea", "b", enintaan=200)
    n.aja(16, "oikea", "b", "a")
    n.kunnes(lambda: n.liike in (0, 1), enintaan=100)
    n.kunnes(lambda: n.x <= 504, "vasen", enintaan=100)
    n.kunnes(lambda: n.x >= 32 * 16, "oikea", enintaan=200)
    n.aja(22, "oikea", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=100)
    n.kunnes(lambda: n.x >= 42 * 16 - 4, "oikea", "b", enintaan=200)
    n.aja(20, "oikea", "b", "a")
    n.kunnes(lambda: n.liike in (0, 1), "oikea", enintaan=100)
    kavele(n, 62 * 16)
    laukaise(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
