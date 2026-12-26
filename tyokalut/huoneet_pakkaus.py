"""Pelin pakkausmuoto ($80:B119): purku ja pakkaus.

Komento on tavu CCCLLLLL (pituus-1 viidessä bitissä) tai pitkänä 111CCCLL LLLLLLLL. $FF lopettaa.
0 suora kopio, 1 tavun täyttö, 2 sanan täyttö, 3 kasvava täyttö, 4 kopio puretusta datasta (osoite alusta),
5 sama käännettynä, 6 kopio 1-255 tavun takaa, 7 sama käännettynä.
"""

PISIN = 1024


def pura(data, alku=0):
    """Palauttaa (purettu data, luettujen tavujen määrä)."""
    i, ulos = alku, bytearray()
    while data[i] != 0xFF:
        b = data[i]
        i += 1
        komento = b >> 5
        if komento == 7:
            komento = (b >> 2) & 7
            pituus = ((b & 3) << 8 | data[i]) + 1
            i += 1
        else:
            pituus = (b & 31) + 1
        if komento == 0:
            ulos += data[i:i + pituus]
            i += pituus
        elif komento == 1:
            ulos += data[i:i + 1] * pituus
            i += 1
        elif komento == 2:
            ulos += (data[i:i + 2] * (pituus // 2 + 1))[:pituus]
            i += 2
        elif komento == 3:
            ulos += bytes((data[i] + k) & 0xFF for k in range(pituus))
            i += 1
        else:
            if komento < 6:
                lahde = data[i] | data[i + 1] << 8
                i += 2
            else:
                lahde = len(ulos) - data[i]
                i += 1
            kaanto = 0xFF if komento & 1 else 0
            for k in range(pituus):
                ulos.append(ulos[lahde + k] ^ kaanto)
    return bytes(ulos), i + 1 - alku


def _otsake(komento, pituus):
    if pituus <= 32 and komento != 7:
        return bytes([komento << 5 | pituus - 1])
    return bytes([0xE0 | komento << 2 | (pituus - 1) >> 8, (pituus - 1) & 0xFF])


def pakkaa(data):
    """Pakkaa ahneesti: joka kohdassa se komento, joka säästää eniten tavuja."""
    data = bytes(data)
    n = len(data)
    ulos, suora = bytearray(), bytearray()
    paikat = {}     # kolmen tavun jono -> aiemmat alkukohdat
    lisatty = 0

    def tyhjenna():
        for k in range(0, len(suora), PISIN):
            pala = suora[k:k + PISIN]
            ulos.extend(_otsake(0, len(pala)) + pala)
        suora.clear()

    i = 0
    while i < n:
        while lisatty < i:
            paikat.setdefault(data[lisatty:lisatty + 3], []).append(lisatty)
            lisatty += 1
        raja = min(PISIN, n - i)
        ehdokkaat = []

        k = 1
        while k < raja and data[i + k] == data[i]:
            k += 1
        ehdokkaat.append((k, 1, data[i:i + 1]))
        if raja >= 2:
            k = 2
            while k < raja and data[i + k] == data[i + k - 2]:
                k += 1
            ehdokkaat.append((k, 2, data[i:i + 2]))
        k = 1
        while k < raja and data[i + k] == (data[i] + k) & 0xFF:
            k += 1
        ehdokkaat.append((k, 3, data[i:i + 1]))

        paras, mista = 0, 0
        for j in reversed(paikat.get(data[i:i + 3], ())):
            k = 3
            while k < raja and data[j + k] == data[i + k]:
                k += 1
            if k > paras:
                paras, mista = k, j
                if k == raja:
                    break
        if paras:
            if i - mista <= 0xFF:
                ehdokkaat.append((paras, 6, bytes([i - mista])))
            else:
                ehdokkaat.append((paras, 4, mista.to_bytes(2, "little")))

        pituus, komento, loput = max(ehdokkaat, key=lambda e: e[0] - len(_otsake(e[1], e[0])) - len(e[2]))
        hinta = len(_otsake(komento, pituus)) + len(loput)
        # Suoran kopion katkaisu maksaa yhden otsaketavun lisää.
        if pituus > hinta + (1 if suora else 0):
            tyhjenna()
            ulos += _otsake(komento, pituus) + loput
            i += pituus
        else:
            suora.append(data[i])
            i += 1
    tyhjenna()
    ulos.append(0xFF)
    return bytes(ulos)
