"""Quick dropin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def lohkoon(n, ennen=2):
    """Ruutu, josta on ennen ruutua murenevaan lohkoon osumiseen: 3, 2 ja 1 kelpaavat."""
    def osuu():
        alkaa = n.tallenna()
        n.aja(ennen + 1)
        perilla = n.liike in (0, 1)
        n.lataa(alkaa)
        return perilla
    n.kunnes(osuu, enintaan=200)


def kuiluun(n):
    n.kunnes(lambda: n.x >= 230 or n.y > 12 * 16 - 10, "oikea", enintaan=300)


def kaanny(n, suunta="vasen"):
    lohkoon(n)
    n.aja(3, suunta)


def pohjalle(n, rivi):
    n.kunnes(lambda: n.y >= rivi * 16 - 22 and n.liike in (0, 1), enintaan=200)


def taso_1(n):
    kuiluun(n)
    kaanny(n)
    pohjalle(n, 28)
    n.aja(20)


def taso_2(n):
    kuiluun(n)
    kaanny(n)
    pohjalle(n, 28)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)


def taso_3(n):
    kuiluun(n)
    kaanny(n)
    kaanny(n, "oikea")
    pohjalle(n, 36)
    n.kunnes(lambda: n.maalissa, "oikea", enintaan=400)
