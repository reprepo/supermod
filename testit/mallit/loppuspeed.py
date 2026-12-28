"""SPEED-sivun lopputason mallisuoritukset osittain. Käyttö: testit/mallitekija.py"""
import crystalspark
import shinespark
import spikesuit
import tempblue
from crystalflash import POMMIT, valitse
from shinespark import lenna
from shortcharge import lataa

TASANNE = 23 * 16               # osan 3 ylätasanteen lattia
KUILU = 56 * 16                # kahden laatan kuilun vasen reuna: Samus liukuu vielä keskelle


def taso_1(n):
    """Laskeutuminen katkaisee vauhdin, joten lataus otetaan talteen jo ennen laavaa."""
    lataa(n, 3)
    n.kunnes(lambda: n.x >= 390, "oikea", "b")
    n.aja(8, "alas")
    n.aja(4, "ylos")
    n.kunnes(lambda: n.x >= 590, "oikea", "b")
    n.aja(20, "oikea", "b", "a")
    n.kunnes(lambda: n.x >= KUILU, "oikea")
    lenna(n, "ylos")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_2(n):
    """Kaksi ketjuhyppyä portaita ylös ja kolmas speed blockien läpi."""
    n.kunnes(lambda: tempblue.sininen(n), "oikea", "b")
    n.kunnes(lambda: n.x >= 620, "oikea", "b")
    tempblue.kyykky(n)
    for lattia in (26, 25):
        tempblue.linkki(n, lattia)
    tempblue.hyppy_lapi(n, 299)
    n.kunnes(lambda: n.maalissa, "oikea")


def spark_talteen(n):
    shinespark.lataa(n)
    spikesuit.osumaan(n)
    spikesuit.talteen(n, lambda n: n.lue("LS_Vaihe") == 1)


def tasanteelle(n):
    """Piikkien yli ja tasanteelle. Hypyt lähtevät vauhdista: paikaltaan hypätty hyppy käyttäisi talteen jääneen sparkin."""
    n.kunnes(lambda: n.x <= 520, "vasen")
    n.kunnes(lambda: n.x >= 592, "oikea")
    n.kunnes(lambda: n.y >= 410 and n.x >= 676, "oikea", "a", enintaan=120)
    n.aja(10)
    n.kunnes(lambda: n.x <= 704, "vasen")
    n.kunnes(lambda: n.x >= 716, "oikea")
    n.kunnes(lambda: n.y < TASANNE and n.liike in (0, 1), "oikea", "a", enintaan=120)
    n.kunnes(lambda: n.x >= 51 * 16, "oikea")


def taso_3(n):
    spark_talteen(n)
    tasanteelle(n)
    valitse(n, POMMIT)
    n.aja(4, "vasen")
    crystalspark.laske_pommi(n, TASANNE, "vasen")
    crystalspark.flash(n)
    n.kunnes(lambda: n.maalissa, "oikea")
