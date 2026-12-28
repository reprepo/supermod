"""TRICKS-sivun lopputason mallisuoritukset osittain. Käyttö: testit/mallitekija.py"""
import charge
import crystalflash
import murderbeam
from gateglitch import SUPERIT, piikkien_yli, valitse, vihrea
from kraidquick import nelja_superia
from moonfall import moonfall, ovelle
from xrayclimb import ovelle as oviaukkoon
from xrayclimb import ylos

PORTTI = 17


def taso_1(n):
    n.kunnes(lambda: n.x >= 374, "oikea")
    valitse(n, SUPERIT)
    piikkien_yli(n, 21 * 16, PORTTI)
    vihrea(n, PORTTI)
    n.kunnes(lambda: n.x <= 14 * 16 + 4, "vasen")
    n.aja(26, "vasen", "a")
    n.kunnes(lambda: n.liike in (0, 1), "vasen")
    n.kunnes(lambda: n.x <= 110, "vasen")
    n.aja(20)
    moonfall(n)
    ovelle(n)


def taso_2(n):
    oviaukkoon(n, 9 * 16, 78)
    ylos(n, 9 * 16, 26 * 16)
    n.kunnes(lambda: n.x >= 156, "oikea")
    n.aja(6, "oikea", "a")
    for suunta in ("oikea", "vasen", "oikea"):
        n.seinahyppy(suunta)
    n.kunnes(lambda: n.maalissa, "oikea", "a")


def taso_3(n):
    """Säde vaihtuu itse, kun edellinen hyökkäys on osunut."""
    n.kunnes(lambda: n.x >= 66, "oikea")
    crystalflash.valitse(n, crystalflash.POMMIT)
    charge.hyppaa(n, 88, 136)
    charge.hyokkaa(n)
    charge.hyppaa(n, 148, 232)
    charge.hyokkaa(n)
    charge.hyppaa(n, 244, 20 * 16 + 16)
    n.kunnes(lambda: n.lue("Energy") < 50, "oikea")
    n.kunnes(lambda: n.x >= 29 * 16, "oikea")
    crystalflash.crystal_flash(n)
    crystalflash.maaliin(n)


def taso_4(n):
    n.kunnes(lambda: n.x >= 100, "oikea")
    murderbeam.kytke_sateet(n)
    for lahto, x in ((8 * 16 - 10, 188), (18 * 16 - 10, 348), (28 * 16 - 10, 508)):
        n.kunnes(lambda: n.x >= lahto - 20, "oikea")
        charge.hyppaa(n, lahto, x)
        murderbeam.ammu(n, x)
        charge.hyppaa(n, x + 2, x + 70)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    nelja_superia(n)
    n.kunnes(lambda: n.maalissa)
