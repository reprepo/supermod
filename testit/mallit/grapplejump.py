"""Grapple jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from damageboost import katso, kohtaan, maassa

HEILUU, PALLO, KYYKKY = 0x16, (0x04, 0x08), 0x05


def vauhti(n):
    """Nousuvauhti pikseleinä ruudussa, negatiivinen alaspäin."""
    v = n.lue("SamusYSpeed") + n.lue("SamusYSubSpeed") / 0x10000
    if v > 0x7FFF:
        v = 0
    return v if n.lue("SamusYDirection") == 1 else -v


def tartu(n, x, suunta="oikea"):
    """Ampuu Grapplen vinosti ylös kohdasta x ja jää heilumaan. Ampumisnappi jää pohjaan."""
    kohtaan(n, x)
    katso(n, suunta)
    n.aja(8, "r")
    n.kunnes(lambda: n.liike == HEILUU, "r", "x", enintaan=40)


def heiluta(n, ruutuja=1):
    """Lisää vauhtia heilunnan suuntaan."""
    for _ in range(ruutuja):
        myota = n.lue("GrappleBeam_SwingAngularVelocity")
        n.aja(1, "x", "vasen" if 0 < myota < 0x8000 else "oikea")


def irrota(n, nopeus, vasen=0, oikea=0xFFFF, enintaan=400):
    """Heiluu, kunnes irrotus heittää vähintään annetulla nousuvauhdilla ja Samus on x-rajojen välissä."""
    for _ in range(enintaan):
        if n.y < n.lue("GrappleBeam_EndYPosition") + 60 and vasen <= n.x <= oikea:
            tila = n.tallenna()
            for _ in range(6):
                n.aja(1)
                if n.liike != HEILUU:
                    break
            if n.liike != HEILUU and vauhti(n) >= nopeus and vasen <= n.x <= oikea:
                return
            n.lataa(tila)
        heiluta(n)
    raise TimeoutError(f"heilautus ei riittänyt: x {n.x}, y {n.y}")


def kyykkyyn(n):
    """Palloksi ja takaisin. Samus on lopuksi kyykyssä ilmassa."""
    n.aja(1, "alas")
    n.aja(1)
    n.kunnes(lambda: n.liike in PALLO, "alas", enintaan=12)
    n.kunnes(lambda: n.liike not in PALLO, "ylos", enintaan=12)
    n.kunnes(lambda: n.liike == KYYKKY, "ylos", enintaan=12)


def ilmahyppy(n, viive=0):
    kyykkyyn(n)
    n.aja(viive)
    n.aja(3, "a")


def kielekkeelle(n, suunta, x):
    """Nousun lopusta kielekkeen päälle."""
    n.kunnes(lambda: vauhti(n) <= 0, enintaan=80)
    n.kunnes(lambda: maassa(n) and (n.x >= x) == (suunta == "oikea"), suunta, enintaan=200)


def taso_1(n):
    tartu(n, 170)
    irrota(n, 4)
    for _ in range(5):
        ilmahyppy(n, 14)
    n.kunnes(lambda: maassa(n), enintaan=600)
    n.aja(30)


def nouse(n, x, hyppyja, reuna, viive=12, oikealle=0xFFFF):
    """Heilautus, hyppyjä ja kielekkeen yli maaliin. Kieleke on vasemmalla."""
    tartu(n, x)
    irrota(n, 4, oikea=oikealle)
    for _ in range(hyppyja):
        ilmahyppy(n, viive)
    kielekkeelle(n, "vasen", reuna)
    n.kunnes(lambda: n.maalissa, "vasen")


def taso_2(n):
    nouse(n, 202, 1, 11 * 16 + 8)


def taso_3(n):
    nouse(n, 202, 3, 11 * 16 + 8)


def taso_4(n):
    nouse(n, 202, 4, 11 * 16 + 8, oikealle=250)


def taso_5(n):
    tartu(n, 138)
    irrota(n, 4, oikea=190)
    for _ in range(3):
        ilmahyppy(n, 14)
    tahtaa(n)
    irrota(n, 4, oikea=n.lue("GrappleBeam_EndXPosition") - 16, enintaan=600)
    for _ in range(2):
        ilmahyppy(n, 14)
    kielekkeelle(n, "vasen", 10 * 16 + 8)
    n.kunnes(lambda: n.maalissa, "vasen")


def tahtaa(n):
    """Kesken nousun: Grapple vinosti ylös oikealle heti, kun se yltää seuraavaan lohkoon."""
    katso_ilmassa = n.tallenna()
    for viive in range(1, 40):
        n.lataa(katso_ilmassa)
        n.aja(viive, "oikea")
        n.aja(3, "oikea", "r")
        for _ in range(14):
            n.aja(1, "r", "x")
            if n.liike == HEILUU:
                return
    raise TimeoutError(f"Grapple ei yltänyt: x {n.x}, y {n.y}")
