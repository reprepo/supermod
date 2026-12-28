"""Training Groundsin testien apufunktiot: listalle, huoneeseen ja mallin ohjaus RAMista."""
from ajuri import Peli
from tg import KARTAT, LOPUT, PAIKKOJA, TASOJA, TEKNIIKAT, huoneen_numero, vaatimukset

LISTA, ASETUKSET, RIVI_TG = 0x10, 3, 6                  # GameOptionsMenuIndex ja valikkorivin numero
HIDASTUS, NAPIT = PAIKKOJA, PAIKKOJA + 1                                # TG_Kohta
SEKOITUS = PAIKKOJA + 4                                 # listan alin rivi
HAAMUN_PUSKURI = 0x7F5002                               # !Haamu_Puskuri
PALAUTERIVI = 20                                        # !TGR_Palkki


def rom_kohta(osoite):
    """LoROM-osoite kohdaksi ROM-tiedostossa."""
    return (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)


def listalle(peli):
    peli.asetusvalikkoon()
    peli.aja(8)
    for _ in range(10):
        if peli.lue("MenuOptionIndex") == RIVI_TG:
            break
        peli.paina("alas")
    peli.paina("a")
    odota_lista(peli)


def odota_lista(peli, enintaan=900):
    ruutuja = peli.aja_kunnes(lambda: (peli.lue("GameState"), peli.lue("GameOptionsMenuIndex")) == (2, LISTA), enintaan)
    peli.aja(4)
    return ruutuja


def lista():
    peli = Peli()
    peli.alkuun(listalle)
    return peli


def avaa_loppu(peli, loppu, aika=600, ryhmia=None):
    """Täyttää lopputason vaatimukset: yksi ennätys jokaisesta ryhmästä tai vain ensimmäisistä. Palauttaa huoneet."""
    huoneet = [huoneen_numero(ryhma[0]) for ryhma in vaatimukset(loppu, {p.stem for p in KARTAT.glob("[a-z]*.txt")})][:ryhmia]
    for huone in huoneet:
        peli.kirjoita(peli.osoite("TG_Ennatykset") + 2 * huone, aika)
    return huoneet


def huoneeseen(peli, huone):
    """Listalta huoneeseen valitsematta sitä napeilla. Myös lopputason osaan, vaikka se olisi lukossa."""
    loppu = TEKNIIKAT[huone // TASOJA]
    avatut = [h for h in avaa_loppu(peli, loppu) if h != huone] if loppu in LOPUT else []
    peli.kirjoita("TG_Kohta", huone // TASOJA)
    osa = huone % TASOJA
    peli.kirjoita("TG_Taso", osa + 1 if loppu in LOPUT and osa else osa)       # lopputasolla 0 = koko taso, 1- = yksi osa
    peli.paina("a")
    peli.aja_kunnes(lambda: peli.lue("GameState") != 2, 300)
    for avattu in avatut:
        peli.kirjoita(peli.osoite("TG_Ennatykset") + 2 * avattu, 0)
    odota_huone(peli)


def odota_huone(peli, enintaan=900):
    """Huone on alustettu ja Samus tottelee."""
    return peli.aja_kunnes(lambda: peli.lue("GameState") == 8 and not peli.lue("TG_Uusi") and not peli.lue("TG_Siirto"), enintaan)


def vaihda_huone(peli, huone):
    """Huoneesta toisen alkuun ilman listaa: sama siirtymä kuin ovesta."""
    peli.kirjoita("TG_Kohde", huone)
    peli.kirjoita("TG_Siirto", 1)
    odota_huone(peli)


def harjoitus(huone):
    peli = lista()
    huoneeseen(peli, huone)
    return peli


def aja_malli(peli, enintaan=6000):
    """Käynnistää huoneen mallin kuten tauolta ja ajaa, kunnes se loppuu. Palauttaa (maaliin pääsy, aika, putki)."""
    peli.kirjoita("TG_MalliPyynto", 1)
    peli.aja_kunnes(lambda: peli.lue("TG_Malli") == 2 and peli.lue("GameState") == 8, 600)
    tulos = [0, 0, 0]

    def loppui():
        tulos[0] = max(tulos[0], peli.lue("TG_Maalissa"))
        tulos[1:] = peli.lue("TG_Aika"), max(tulos[2], peli.lue("TG_Putki"))
        return peli.lue("TG_Malli") == 3
    peli.aja_kunnes(loppui, enintaan)
    return tuple(tulos)


def nauhoitettu_haamu(peli):
    """Viimeisimmän yrityksen haamu nauhoituspuskurista loppumerkin kanssa, tai None, jos sitä ei ole (src/tg/haamu.asm)."""
    koko = peli.lue("Haamu_Koko")
    return None if koko in (0, 0xFFFF) else bytes(peli.lue_tavut(HAAMUN_PUSKURI, koko + 1))


def nouse_askelmat(n, ylarivi, raja=48):
    """Paluureitti alkuun: hyppii huoneen vasemman reunan askelmia vuorotellen vasemmalle ja oikealle, kunnes Samus on ylhäällä."""
    for _ in range(8):
        suunta = "vasen" if n.x > raja else "oikea"
        n.aja(10)
        n.aja(24, "a", suunta)
        n.aja(36, suunta)
        if n.y < ylarivi * 16:
            return
    raise TimeoutError(f"askelmia ei päässyt ylös: x {n.x}, y {n.y}")


def palaute(peli):
    """Ohjeen paikalla näkyvä palauteteksti."""
    return teksti(peli, PALAUTERIVI)


def teksti(peli, rivi):
    """TG_Rivien rivin (ruudun rivi - 5) isot kirjaimet ja numerot. Pelin fontin merkit luetaan ROMista."""
    osoite = peli.osoite("TG_Merkit")
    kohta = (osoite >> 16 & 0x7F) * 0x8000 + (osoite & 0x7FFF)
    merkit = {peli._rom[kohta + ord(m) - 0x20]: m for m in "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ "}
    laatat = peli.lue_tavut(peli.osoite("TG_Rivit") + rivi * 64, 64)[::2]
    return "".join(merkit.get(m, " ") for m in laatat).strip()
