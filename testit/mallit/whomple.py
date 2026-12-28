"""Whomple jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""


def nopeus(n):
    return (n.lue("SamusYSpeed") << 8) + (n.lue("SamusYSubSpeed") >> 8) if n.lue("SamusYDirection") == 2 else 0


def lahto(n, pito):
    """Koko radan vauhti ja voltti reunalta."""
    n.kunnes(lambda: n.x >= 478, "oikea", "b", enintaan=400)
    n.aja(pito, "oikea", "b", "a")


def lento(n, maali, korkeus, pito=8):
    """Space Jump aina, kun Samus on pudonnut alle korkeuden (x -> y). Kelpaava nopeus on 2,5-5 pikseliä ruudussa."""
    for _ in range(400):
        if n.x >= maali:
            break
        v = nopeus(n)
        if 0x290 <= v < 0x500 and (n.y >= korkeus(n.x) or v >= 0x4C0):
            n.aja(pito, "oikea", "b", "a")
        else:
            n.aja(1, "oikea", "b")
    n.kunnes(lambda: n.lue("SamusYDirection") == 0 and n.liike != 3, "oikea", "b", enintaan=100)


def taso_1(n):
    lahto(n, 14)
    lento(n, 1424, lambda x: 170)
    n.aja(20)


def taso_2(n):
    lahto(n, 14)
    lento(n, 1424, lambda x: 170)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def taso_3(n):
    lahto(n, 9)
    portille(n, 1430, 0x290, 9)
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=300)


def portille(n, x, raja, pito):
    """Lentää x:ään samalla rytmillä: hyppy, kun putoamisnopeus on raja. Tosi, jos vauhti säilyi."""
    loppu = len(n.ruudut) + 200                                 # pilarin kylkeä vasten voi hyppiä loputtomiin
    while n.x < x and n.liike == 3 and len(n.ruudut) < loppu:
        if raja <= nopeus(n) < 0x500:
            n.aja(pito, "oikea", "b", "a")
        else:
            n.aja(1, "oikea", "b")
    return n.x >= x and n.lue("SamusXExtraRunSpeed") >= 3


def taso_4(n):
    """Joka portilta jatketaan vain tilanteista, joissa korkeus tai nopeus on eri."""
    lahto(n, 4)
    tilat = [(n.tallenna(), list(n.ruudut))]
    for portti in (53, 83, 113, 130):
        uudet = {}
        for tila, nauha in tilat:
            for raja in (0x290, 0x330, 0x3C0, 0x440, 0x4A0):
                for pito in (4, 9, 14, 20):
                    n.lataa(tila)
                    n.ruudut[:] = nauha                         # tilat ovat eri haaroista
                    if portille(n, portti * 16, raja, pito):
                        uudet.setdefault((n.y // 24, n.lue("SamusYDirection"), nopeus(n) // 0x180), (n.tallenna(), list(n.ruudut)))
        tilat = list(uudet.values())[:6]
    n.lataa(tilat[0][0])
    n.ruudut[:] = tilat[0][1]
    n.kunnes(lambda: n.maalissa, "oikea", "b", enintaan=400)
