"""Suuren finaalin mallisuoritukset osittain. Käyttö: testit/mallitekija.py"""
import damageboost
import murderbeam
import shortcharge
from bombjump import palloksi, pommita
from gateglitch import SUPERIT, valitse, vihrea
from mockball import juokse, mockball, nouse
from shinespark import lenna


def taso_1(n):
    juokse(n, 200)
    mockball(n)
    n.kunnes(lambda: n.x >= 408, "oikea", "b")
    nouse(n)
    juokse(n, 450)
    n.aja(20, "oikea", "b", "a")
    juokse(n, 630)
    mockball(n)
    n.kunnes(lambda: n.x >= 900, "oikea", "b")
    nouse(n)
    n.kunnes(lambda: n.x >= 64 * 16 + 150, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: n.maalissa, "oikea", "a")


def taso_2(n):
    shortcharge.lataa(n, 3)
    n.kunnes(lambda: n.lue("SamusBoostTimer") >> 8 == 4, "oikea", "b")
    n.aja(1, "alas")
    n.aja(8)
    lenna(n, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    n.kunnes(lambda: n.x >= 58 * 16 + 8, "oikea")
    valitse(n, SUPERIT)
    vihrea(n, 52)
    damageboost.hyppaa(n, "vasen", 39 * 16 + 14, 38 * 16)
    damageboost.alle(n, 37 * 16 + 8, "oikea")
    damageboost.lento(n, "vasen")
    n.kunnes(lambda: n.x <= 11 * 16, "vasen")
    palloksi(n)
    pommita(n, 26 * 16 - 9)
    n.kunnes(lambda: n.maalissa, "vasen")


def taso_4(n):
    murderbeam.taso_4(n)
