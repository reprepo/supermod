"""Reitit välihuoneiden vihjepaikkoihin. Funktio huone_<n>_<paikka>(s) kerää vihjeen ja palaa huoneen lattialle, josta
Ohjain.ovelle vie ulos. Kokeilu ja kuvat: python testit/valireitit.py <n> [paikka] [kuvakansio]"""
import sys

import valiapu


def seinilla_ylos(s, rivi, alku, kohti):
    """Pyörähdyshyppy maasta suuntaan alku ja seinähyppyjä vuorotellen. Viimeinen vie suuntaan kohti, tasolle, jonka pinta on rivillä."""
    s.aja(3, alku)
    s.aja(1, alku, "a")
    for _ in range(14):
        s.seinahyppy(alku)
        alku = valiapu.VASTAKKAINEN[alku]
        if alku == kohti and s.y < rivi * 16 - 21 + 72:
            s.kunnes(lambda: s.maassa, kohti, "a")
            return
    raise TimeoutError(f"seinähypyt eivät riittäneet: {s.tilanne()}")


def pommi_viereen(s, suunta):
    """Pallona seinän viereen ja pommi siihen."""
    s.aja(40, suunta)
    s.aja(4)
    s.pommi()
    s.putoa()


def kiipea_1(s):
    """Huone 1: katto auki (sarakkeet 4-5), seinähyppy vasemmalta seinältä kuiluun ja ylös riville 12."""
    s.x_kohtaan(4 * 16 + 8)
    s.ammu("ylos")
    s.x_kohtaan(5 * 16 + 8)
    s.ammu("ylos")
    s.aja(3, "vasen")
    s.aja(1, "vasen", "a")
    s.seinahyppy("vasen")
    s.kunnes(lambda: s.x >= 4 * 16 + 8 and s.y < 19 * 16, "oikea", "a", enintaan=60)
    suunta = "oikea"
    for _ in range(10):
        s.seinahyppy(suunta)
        suunta = valiapu.VASTAKKAINEN[suunta]
        if suunta == "oikea" and s.y < 12 * 16 - 21 + 72:
            s.kunnes(lambda: s.maassa, "oikea", "a")
            return
    raise TimeoutError(f"ei noussut riville 12: {s.tilanne()}")


def hbj_yli(s, suunta, tavoite_x, askel=4, jakso=18):
    """Vaakapommihyppy piikkikuilun yli: kolmen pommin ketju pysyy vanhimman pommin kantamalla."""
    pommit = []
    for t in range(1800):
        valmis = (s.x <= tavoite_x) if suunta == "vasen" else (s.x >= tavoite_x)
        if valmis and s.y <= 44:
            return
        pommi = (t % jakso == 0)
        if pommi:
            pommit.append(s.x)
        liiku = (t >= 52) and len(pommit) >= 3 and abs(s.x - pommit[-3]) < askel
        s.aja(1, *(("x",) if pommi else ()), *((suunta,) if liiku else ()))
    raise TimeoutError(f"vaakapommihyppy ({suunta}) ei päässyt perille: {s.tilanne()}")


def huone_1_1(s):
    """Katon kautta kuiluun, pommi oikean seinän lohkoon (6, 15) ja kaksoispommihyppy pallokoloon."""
    kiipea_1(s)
    s.aja(280)
    s.x_kohtaan(5 * 16 + 4)
    s.putoa()
    s.asetu(5 * 16 + 6)
    s.kunnes(lambda: s.y <= 15 * 16 + 10, "a", enintaan=30)
    s.aja(1, "alas", "a")
    s.aja(1, "a")
    s.aja(1, "alas", "a")
    s.kunnes(lambda: s.liike == 8, "alas", "a", enintaan=15)
    s.kunnes(lambda: 15 * 16 + 4 <= s.y <= 15 * 16 + 14, enintaan=120)
    s.aja(2, "x", "oikea")
    s.putoa()
    s.aja(65)
    s.aja(1, "x")
    s.kunnes(lambda: s.lue("SamusYDirection") == 1, enintaan=90)
    s.aja(1, "x")
    s.aja(32)
    s.aja(1, "x")
    s.kunnes(lambda: s.x > 6 * 16 + 8, "oikea", enintaan=90)
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(5 * 16)
    s.putoa()
    if s.y < 350:
        s.aja(2, "x")
        s.kunnes(lambda: s.y > 350, enintaan=180)
        s.putoa()
    s.nouse()


def huone_1_2(s):
    """Seinähypyillä yläkuiluun, ilmassa palloksi ylätunneliin ja vaakapommihypyillä piikkien yli."""
    kiipea_1(s)
    s.x_kohtaan(22 * 16 + 8)
    s.aja(3, "oikea")
    s.aja(1, "oikea", "a")
    s.seinahyppy("oikea")
    s.aja(8, "vasen", "a")
    s.seinahyppy("vasen")
    s.aja(6, "oikea")
    s.seinahyppy("oikea")
    s.aja(1, "alas", "a")
    s.aja(1, "vasen", "a")
    s.aja(1, "alas", "a")
    s.kunnes(lambda: s.x < 21 * 16 + 4 and s.y < 52, "vasen", "a", enintaan=35)
    s.x_kohtaan(12 * 16 + 6)
    s.asetu(12 * 16 + 4)
    hbj_yli(s, "vasen", 3 * 16 + 8)
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(3 * 16 + 10)
    s.asetu(3 * 16 + 10)
    hbj_yli(s, "oikea", 12 * 16 + 8)
    s.x_kohtaan(22 * 16 + 8)
    s.putoa(enintaan=200)
    s.x_kohtaan(25 * 16)
    s.putoa(enintaan=300)
    s.nouse()


def huone_1_3(s):
    """Mockball murenevan lattian yli, kuilun pohjalta seinähypyillä ylös ja ilmassa palloksi vihjeelle."""
    kiipea_1(s)
    s.x_kohtaan(7 * 16)
    s.aja(6)
    s.x_kohtaan(17 * 16, "b")
    s.mockball()
    s.kunnes(lambda: s.x >= 32 * 16, "oikea", "b", enintaan=60)
    s.x_kohtaan(34 * 16)
    s.aja(2, "ylos")
    s.aja(4)
    s.aja(2, "ylos")
    s.kunnes(lambda: s.maassa, enintaan=120)
    s.aja(2, "vasen")
    s.aja(1, "vasen", "a")
    s.seinahyppy("vasen")
    s.seinahyppy("oikea")
    s.aja(2, "alas", "a")
    s.aja(2, "a")
    s.aja(2, "alas", "a")
    s.kunnes(lambda: s.x > 37 * 16 + 8, "oikea", "a", enintaan=50)
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(35 * 16)
    s.putoa(enintaan=300)
    s.nouse()


def ylos_3(s):
    """Romahtaneen sillan alta tasoja pitkin takaisin oikealle puolelle."""
    s.asetu(12 * 16 + 8)
    s.hyppaa("oikea", 22, 14 * 16)
    s.asetu(14 * 16 - 2)
    s.hyppaa("vasen", 18, 12 * 16)
    s.asetu(12 * 16 + 1)
    s.hyppaa("oikea", 14, 14 * 16)
    s.asetu(18 * 16 + 1)
    s.hyppaa("oikea", 10, 20 * 16)


def alas_3(s):
    s.x_kohtaan(12 * 16 + 8)
    s.putoa(enintaan=300)


def huone_3_1(s):
    """Ammuttava lohko vasemmassa seinässä sillan alla."""
    alas_3(s)
    s.x_kohtaan(4 * 16 + 8)
    s.aja(4)
    s.aja(8, "alas")
    s.ammu()
    s.aja(3, "alas")
    s.aja(12)
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(5 * 16)
    s.nouse()
    ylos_3(s)


def huone_3_2(s):
    """Power bomb oikean seinän lohkoon sillan alla."""
    alas_3(s)
    s.x_kohtaan(27 * 16)
    s.valitse_ase(3)
    s.palloksi()
    s.aja(2, "x")
    s.aja(200)
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(27 * 16)
    s.nouse()
    ylos_3(s)


def huone_3_3(s):
    """Tasolta hyppy ja ilmassa palloksi rakoon."""
    alas_3(s)
    s.asetu(12 * 16 + 8)
    s.hyppaa("oikea", 22, 14 * 16)
    s.asetu(17 * 16 - 6)
    s.ilmassa_palloksi("oikea", 10)
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(19 * 16)
    s.putoa()
    s.nouse()
    ylos_3(s)


def huone_4_1(s):
    """Matala aukko oikean oven kynnyksen alla."""
    laatikolle(s)
    s.x_kohtaan(25 * 16, enintaan=500)
    s.palloksi()
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(25 * 16)
    s.nouse()


def laatikolle(s):
    s.asetu(6 * 16 + 4)
    s.hyppaa("oikea", 25, 7 * 16)


def huone_4_2(s):
    """Laatikolta katon aukosta ylös, ja pommi vasempaan seinään."""
    laatikolle(s)
    s.hyppaa("vasen", 21, 6 * 16)
    s.asetu(4 * 16)
    s.palloksi()
    pommi_viereen(s, "vasen")
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(6 * 16 + 8)
    s.putoa()
    s.nouse()


def huone_4_3(s):
    """Yhden seinän seinähypyt: jokaisen jälkeen ohjataan pois ja takaisin samaan seinään."""
    laatikolle(s)
    s.asetu(8 * 16 + 4)
    s.hyppaa("oikea", 21, 10 * 16)
    s.kunnes(lambda: s.x >= 190, "oikea")
    s.aja(1, "oikea", "a")
    s.seinahyppy("oikea")
    for _ in range(12):
        s.aja(14, "vasen", "a")
        s.kunnes(lambda: s.x >= 245, "oikea", "a")
        if s.y < 118:                                       # seinän yläreunan yläpuolella
            break
        s.seinahyppy("oikea")
    s.kunnes(lambda: s.maassa, "oikea", "a")
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(8 * 16)
    s.putoa()
    s.x_kohtaan(10 * 16)                                    # laatikolta lattialle
    s.putoa()


def huone_5_1(s):
    """Ammuttava lohko oikean oven edessä katossa."""
    s.x_kohtaan(24 * 16, enintaan=500)
    s.asetu(25 * 16)
    s.hyppaa("oikea", 26, 26 * 16)
    s.x_kohtaan(28 * 16 + 8)
    s.ammu("ylos")
    s.kunnes(lambda: s.loytyi, "a", enintaan=60)
    s.kiitos()
    s.putoa()


def huone_5_2(s):
    """Pommi seinään lasiputken vasemmassa päässä."""
    s.x_kohtaan(8 * 16)
    s.palloksi()
    pommi_viereen(s, "vasen")
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(8 * 16)
    s.nouse()


def vino_pommihyppy(s, pommi_x, vieri=2):
    """Pommi reunalle, pieni vierähdys oikealle ja oikea pohjassa, kunnes pallo on taas maassa."""
    s.x_kohtaan(pommi_x - 14)
    s.aja(6)
    while s.x < pommi_x:
        s.aja(1, "oikea")
        s.aja(3)
    s.aja(1, "x")
    s.aja(vieri, "oikea")
    s.kunnes(lambda: s.lue("BombJumpDirection") & 0xFF == 3)
    s.kunnes(lambda: s.lue("SamusYDirection") == 2, "oikea")
    s.kunnes(lambda: s.maassa, "oikea")


def huone_5_3(s):
    """Lasiputken päälle ja vino bomb jump matalassa käytävässä aukon yli."""
    s.asetu(4 * 16 + 8)
    s.hyppaa("oikea", 22, 5 * 16)
    s.asetu(5 * 16 + 8)
    s.hyppaa("vasen", 19, 4 * 16)
    s.asetu(3 * 16 + 8)
    s.hyppaa("oikea", 16, 7 * 16)
    s.x_kohtaan(12 * 16)
    s.palloksi()
    vino_pommihyppy(s, 21 * 16 - 5)
    if s.y > 16 * 16:
        raise TimeoutError(f"aukon yli ei päästy: {s.tilanne()}")
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(23 * 16)
    s.putoa()
    s.nouse()


def huone_6_1(s):
    """Pommi hiekkaan hautautuneeseen laattaan."""
    s.asetu(10 * 16 + 8)
    s.palloksi()
    s.pommi()
    s.putoa()
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(10 * 16 + 8)
    s.nouse()


def huone_6_2(s):
    """Hyllylle rikkinäisen tykin viereen, ja pommi oven yläpuoliseen seinään."""
    s.x_kohtaan(17 * 16, enintaan=500)
    for reuna, rivi in ((19, 27), (24, 26)):                # hiekan askelmat
        s.x_kohtaan(reuna * 16 - 20)
        s.hyppaa("oikea", rivi, reuna * 16)
    s.asetu(26 * 16 + 8)
    s.hyppaa("oikea", 22, 27 * 16)
    s.asetu(27 * 16 + 8)
    s.palloksi()
    pommi_viereen(s, "oikea")
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(26 * 16 + 8)
    s.putoa()
    s.nouse()
    s.x_kohtaan(28 * 16)                # hyllyn alle


def huone_6_3(s):
    """Seinähypyillä kuilun hyllylle, ja siltä hypystä ilmassa palloksi kapeaan rakoon."""
    s.asetu(5 * 16)
    seinilla_ylos(s, 15, "vasen", "vasen")
    s.asetu(3 * 16 + 10)
    s.aja(27, "oikea", "a")
    s.aja(8, "oikea")
    s.aja(2, "alas")
    s.aja(2)
    s.aja(2, "alas")
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(5 * 16)
    s.putoa()
    s.nouse()


def huone_7_1(s):
    """Ammuttava lohko tyhjässä jalustassa."""
    s.asetu(9 * 16)
    s.ammu("l")                                             # viistosti alas
    s.palloksi()
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(9 * 16)
    s.nouse()


def huone_7_2(s):
    """Pommi seinään patsaan takana."""
    s.x_kohtaan(9 * 16)
    s.palloksi()
    pommi_viereen(s, "vasen")
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(9 * 16)
    s.nouse()


def huone_7_3(s):
    """Mockball murenevan lattian yli suoraan kuiluun, ja sieltä seinähypyillä ylös."""
    s.asetu(5 * 16 + 8)
    s.hyppaa("vasen", 22, 5 * 16)
    s.asetu(4 * 16 + 8)
    s.hyppaa("oikea", 18, 7 * 16)
    s.asetu(7 * 16 + 4)
    s.x_kohtaan(231, "b")
    s.mockball()
    s.x_kohtaan(27 * 16, "b")
    s.aja(20)
    s.nouse()
    s.asetu(27 * 16 + 8)
    seinilla_ylos(s, 7, "vasen", "vasen")
    s.kunnes(lambda: s.loytyi, "vasen")
    s.kiitos()
    s.x_kohtaan(27 * 16)
    s.putoa()
    s.asetu(27 * 16)
    s.palloksi()
    s.x_kohtaan(24 * 16)
    s.putoa()
    s.nouse()


def huone_8_1(s):
    """Tasoja pitkin kuilun oikean seinän syvennykseen."""
    s.x_kohtaan(5 * 16 + 8)
    s.putoa(enintaan=400)
    s.asetu(5 * 16 + 8)
    s.hyppaa("vasen", 24, 5 * 16)
    s.asetu(4 * 16 + 14)
    s.hyppaa("oikea", 20, 8 * 16)
    s.asetu(9 * 16 + 6)
    s.hyppaa("oikea", 16, 11 * 16)
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(6 * 16)
    s.putoa()


def huone_8_2(s):
    """Seinähypyillä kuilua ylös oikean oven vieressä."""
    s.x_kohtaan(5 * 16 + 8)
    s.putoa(enintaan=400)
    s.x_kohtaan(23 * 16 + 4, enintaan=500)
    s.aja(4)
    seinilla_ylos(s, 10, "vasen", "oikea")
    s.kunnes(lambda: s.loytyi, "oikea")
    s.kiitos()
    s.x_kohtaan(23 * 16)
    s.putoa()


def huone_8_3(s):
    """Leveä kuilu huoneen keskellä: seinähypyt seinältä toiselle."""
    s.x_kohtaan(5 * 16 + 8)
    s.putoa(enintaan=400)
    s.asetu(17 * 16)
    suunta = "vasen"
    s.aja(3, suunta)
    s.aja(1, suunta, "a")
    for _ in range(14):
        s.seinahyppy(suunta)
        suunta = valiapu.VASTAKKAINEN[suunta]
        if s.y < 6 * 16 + 60:
            break
    s.kunnes(lambda: s.loytyi, suunta, "a", enintaan=60)
    s.kiitos()
    s.putoa()


REITIT = {(int(n), int(p)): f for nimi, f in list(globals().items()) if nimi.startswith("huone_")
          for _, n, p in [nimi.split("_")] if int(n) in valiapu.VIHJEHUONEET}


if __name__ == "__main__":
    n = int(sys.argv[1])
    paikat = [int(sys.argv[2])] if len(sys.argv) > 2 else valiapu.PAIKKOJA
    for paikka in paikat:
        s = valiapu.Ohjain(n, paikka, kuvat=sys.argv[3] if len(sys.argv) > 3 else None)
        try:
            REITIT[n, paikka](s)
            if not s.loytyi:
                raise TimeoutError(f"vihjettä ei saatu: {s.tilanne()}")
            s.ovelle()
            print(n, paikka, "kunnossa", s.peli.ruutu - s.alku)
        except TimeoutError as virhe:
            s.peli.kuva(f"{sys.argv[3] if len(sys.argv) > 3 else '/tmp'}/virhe_{n}_{paikka}.png")
            print(n, paikka, "VIRHE", virhe)
