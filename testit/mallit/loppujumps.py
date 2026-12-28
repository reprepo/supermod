"""JUMPS-sivun lopputason mallisuoritukset osittain. Käyttö: testit/mallitekija.py"""
import crouchjump
import cwj
import damageboost
import grapplejump
import gravityjump
import springball
import yksiseina

KYYKYT = 44 * 16, 49 * 16 + 4           # osa 1: mistä crouch jumpit lähtevät


def seinaan(n):
    """Kiinni vasemmalla olevaan seinään tai askelmaan ja kasvot oikealle."""
    n.aja(24, "vasen")
    n.aja(10)
    n.kunnes(lambda: n.lue("PoseXDirection") & 0xFF == 8, "oikea")
    n.aja(10)


def pilarihyppy(n, askelma, pilari):
    """Osa 1: askelman vierestä vauhtia muutama pikseli, hyppy ja potku pilarin takareunasta."""
    n.kunnes(lambda: n.x >= askelma + 10, "oikea")
    n.aja(4, "oikea", "a")
    cwj.potku(n, pilari, myohassa=2)
    n.kunnes(lambda: n.lue("SamusYDirection") == 0, "oikea", "a")


def taso_1(n):
    n.kunnes(lambda: n.x >= 150, "oikea")
    n.aja(1, "oikea", "a")
    n.seinahyppy("oikea")
    n.seinahyppy("vasen")
    n.kunnes(lambda: damageboost.maassa(n), "oikea", "a")
    n.kunnes(lambda: n.x >= 19 * 16, "oikea")
    n.aja(24, "oikea", "a")                                 # askelman yli
    n.kunnes(lambda: n.x >= 25 * 16 + 8, "oikea")
    n.kunnes(lambda: damageboost.maassa(n))
    seinaan(n)
    pilarihyppy(n, 25 * 16, 30 * 16)
    for x in KYYKYT:
        n.kunnes(lambda: n.x >= x, "oikea", enintaan=500)
        crouchjump.nousu(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_2(n):
    n.kunnes(lambda: n.x >= 180, "oikea", "b")
    yksiseina.kiipea(n, 4)
    yksiseina.reunalle(n)
    damageboost.alle(n, 24 * 16 + 8, "vasen")
    damageboost.lento(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_3(n):
    damageboost.kohtaan(n, 14 * 16)
    gravityjump.painovoima(n, 25)
    gravityjump.lenna(n, "oikea", 18 * 16 + 8, 25 * 16)
    n.aja(12, "oikea", "a")
    n.kunnes(lambda: damageboost.maassa(n) and n.x > 21 * 16, "oikea", "a")
    damageboost.kohtaan(n, 22 * 16 + 8)
    n.aja(20)
    n.kunnes(lambda: n.x >= 20 * 16 + 225, "oikea", "b")
    n.aja(1, "oikea", "a")
    springball.ilmahyppy(n, ("oikea",), viive=4, pito=30)
    springball.laskeudu(n, "oikea")
    n.kunnes(lambda: n.x >= 51 * 16 + 8, "oikea")
    springball.nouse_seisomaan(n)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_4(n):
    grapplejump.tartu(n, 202)
    grapplejump.irrota(n, 4, vasen=224, oikea=250)
    for _ in range(4):
        grapplejump.ilmahyppy(n, 12)
    n.kunnes(lambda: n.y + 26 < 32 * 16)                    # heti, kun jalat ovat kielekkeen yläpuolella
    n.kunnes(lambda: damageboost.maassa(n) and n.x > 17 * 16, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")
