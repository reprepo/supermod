"""Horizontal bomb jumpin mallisuoritukset. Käyttö: testit/mallitekija.py"""
from vinobomb import palloksi, suunta_annettu

REUNA = 12 * 16                 # lähtötasanteen oikea reuna
LAHTO = REUNA - 4


def raon_yli(n, alku=LAHTO, vieri=3, toinen=53, takaisin=13, kolmas=28, eteen=10):
    """Ensimmäinen pommi kohdassa alku ja vieri ruutua oikealle.

    Toisen pommin ruutu lasketaan ensimmäisestä, muut edellisestä työnnöstä: ohjaus takaisin, kolmas pommi ja ohjaus eteen.
    Oletukset kestävät eniten heittoa."""
    n.kunnes(lambda: n.x >= alku - 40, "oikea")
    palloksi(n)
    while n.x < alku:
        n.aja(1, "oikea")
        n.aja(4)
    tyontoja, tyonto, ennen = 0, 0, 0
    for ruutu in range(400):
        suunta = suunta_annettu(n)
        if suunta and not ennen:
            tyontoja, tyonto = tyontoja + 1, ruutu
        ennen, kulunut = suunta, ruutu - tyonto
        if tyontoja and kulunut > 8 and n.lue("SamusYDirection") == 0:
            return
        pommi = ruutu in (0, 1, toinen, toinen + 1) or tyontoja == 1 and kulunut in (kolmas, kolmas + 1)
        if tyontoja == 0:
            oikea, vasen = 2 <= ruutu < 2 + vieri, False
        else:
            oikea, vasen = tyontoja > 2 or tyontoja == 2 and kulunut >= eteen, tyontoja == 1 and kulunut >= takaisin
        n.aja(1, *(("x",) if pommi else ()), *(("oikea",) if oikea else ("vasen",) if vasen else ()))
    raise TimeoutError(f"lento ei päättynyt: x {n.x}, y {n.y}")


def taso_1(n):
    raon_yli(n)
    n.aja(30)


def taso_2(n):
    raon_yli(n)
    n.kunnes(lambda: n.maalissa, "oikea")


taso_3 = taso_4 = taso_5 = taso_2
