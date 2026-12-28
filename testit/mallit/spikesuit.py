"""Spike suitin mallisuoritukset. Käyttö: testit/mallitekija.py"""
import shortcharge
from shinespark import lataa

PALLONA = (4, 8)                        # MovementType: pallona maassa tai putoamassa
ASENNOSSA = (0xC7, 0xC8)                # Pose: shinesparkin lähtöasento


def osumaan(n):
    """Pallona oikealle, kunnes piikki osuu."""
    for _ in range(4):
        if n.liike in PALLONA:
            break
        n.aja(2, "alas")
        n.aja(4)
    n.kunnes(lambda: n.lue("SamusKnockbackTimer"), "oikea", enintaan=200)


def avaa(n, viive):
    n.aja(viive)
    n.aja(1, "ylos")


def talteen(n, tallessa=lambda n: n.lue("TGP_Auki")):
    """Osumasta koko temppu: ensimmäinen avauksen ja hypyn yhdistelmä, joka jättää sparkin talteen."""
    def yritys(avaus, hyppy):
        avaa(n, avaus)
        n.aja(hyppy - avaus - 1)
        n.aja(2, "a")
        n.kunnes(lambda: n.lue("Pose") in ASENNOSSA, enintaan=12)
        n.kunnes(lambda: n.lue("SpecialSamusPaletteType") == 0, enintaan=90)
        n.aja(6)
        n.aja(6, "a", "ylos")
        n.kunnes(lambda: n.liike != 0x1B, enintaan=200)
        n.aja(2)
    n.kokeile([lambda a=a, h=h: yritys(a, h) for a in (1, 0) for h in (8, 9, 7)], lambda: tallessa(n))
    n.kunnes(lambda: n.liike in (0, 1, 2) and n.lue("SamusYSpeed") == 0, enintaan=200)


def taso_1(n):
    n.kunnes(lambda: n.x >= 180, "oikea")
    for _ in range(2):
        osumaan(n)
        avaa(n, 1)
        n.aja(6)                                            # hyppy ruudulla, jolla tönäisy loppuu
        n.aja(2, "a")
        n.aja(40)
        n.kunnes(lambda: n.x <= 180, "vasen", "a")
        n.aja(20)


def taso_2(n):
    lataa(n)
    osumaan(n)
    talteen(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=500)


def taso_3(n):
    """Lyhyt rata: vauhti napauttamalla, sitten sama temppu."""
    shortcharge.lataa(n, 6)
    n.aja(1, "alas")
    osumaan(n)
    talteen(n)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=500)


def taso_4(n):
    lataa(n)
    osumaan(n)
    talteen(n)
    n.kunnes(lambda: n.x >= 53 * 16 + 24, "oikea", enintaan=400)
    n.aja(20)
    n.aja(6, "a")
    n.aja(30, "a", "ylos")
    n.kunnes(lambda: n.liike != 0x1B, enintaan=200)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=300)
