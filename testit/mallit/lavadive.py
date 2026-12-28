"""Lava diven mallisuoritukset. Käyttö: testit/mallitekija.py"""

VASTAAN = {"oikea": "vasen", "vasen": "oikea"}
KUILU = 15 * 16                 # kuilun vasen reuna
TASANNE = 11 * 16
POHJALLA = 23 * 16 + 200         # tätä alempana Samus on kuilun pohjalla, ei ulkonemalla


def sukella(n, x=None):
    """Tasanteelta altaan pohjalle, ja väliseinän ali kohtaan x."""
    n.kunnes(lambda: n.x >= 8 * 16 + 40, "oikea")
    n.kunnes(lambda: n.y > 200 and n.lue("SamusYDirection") == 0, enintaan=600)
    if x:
        n.kunnes(lambda: n.x >= x, "oikea")


def nouse(n, suunta, viive=lambda: 4, samaan=0):
    """Volttihyppy pohjalta suuntaan ja seinähyppyjä, kunnes Samus seisoo maalitasanteella.

    Hän vaihtaa seinää joka hypyllä, mutta palaa maalin puoleiseen seinään, jos on sen vieressä korkeammalla kuin samaan.
    Ulkonemalta hän jatkaa uudella hypyllä oikealle."""
    def hyppaa(askelia):
        n.aja(askelia, suunta)                      # paikaltaan tai käännöksestä hypätty hyppy ei ole voltti
        n.aja(1, suunta, "a")

    hyppaa(8)
    for _ in range(15):
        n.aja(8, suunta, "a")
        ed, paikallaan = n.x, 0
        while paikallaan < 2 and n.lue("SamusYDirection"):
            n.aja(1, suunta, "a")
            paikallaan, ed = paikallaan + 1 if n.x == ed else 0, n.x
        if n.lue("SamusYDirection") == 0:
            if n.y < TASANNE:
                return
            if n.y > POHJALLA:
                raise TimeoutError(f"Samus putosi: x {n.x}, y {n.y}")
            suunta = "oikea"
            hyppaa(5)
            continue
        pois = VASTAAN[suunta]
        n.aja(viive(), pois)
        n.aja(2, pois, "a")
        if suunta == "oikea" and n.y < samaan:
            n.aja(9, pois, "a")
        else:
            suunta = pois
    raise TimeoutError(f"nousu ei onnistunut: x {n.x}, y {n.y}")


def taso_1(n):
    sukella(n)
    nouse(n, "oikea", samaan=999)
    n.aja(30)


def taso_2(n):
    sukella(n, KUILU + 24)
    nouse(n, "oikea")
    n.kunnes(lambda: n.maalissa, "oikea")


taso_3 = taso_2


def taso_4(n):
    sukella(n, KUILU + 24)
    nouse(n, "oikea", samaan=300)
    n.kunnes(lambda: n.maalissa, "oikea")


def taso_5(n):
    sukella(n, KUILU + 60)
    nouse(n, "vasen", samaan=999)
    n.kunnes(lambda: n.maalissa, "oikea")
