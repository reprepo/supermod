"""Tekee mallien haamut: haamutekija.py [huone ...], esim. haamutekija.py walljump_2. Ilman nimiä kaikki.

Peli nauhoittaa haamun samalla koodilla myös mallisuorituksesta (src/tg/haamu.asm), ja se luetaan muistista. Tulos on tiedosto
mallit/haamut/<huone>.txt. Tee haamu uudestaan aina, kun malli tai huone muuttuu: test_tg_mallit vertaa niitä.
"""
import argparse
import os
from multiprocessing import Pool

import tgapu
import tg


def pomohuone(nimi):
    """Pomo tai Zebetite käyttää haamun laattoja ja paletteja, joten sen huoneessa haamua ei voi piirtää."""
    taso = tg.Taso(tg.KARTAT / f"{nimi}.txt")
    return taso.pomo is not None or any(v[0] == "Zebetite" for v in taso.viholliset)


def tee(nimi):
    peli = tgapu.harjoitus(tg.huoneen_numero(nimi))
    tgapu.aja_malli(peli)
    haamu = tgapu.nauhoitettu_haamu(peli)
    if not haamu:
        raise SystemExit(f"{nimi}: haamua ei tullut tai se on liian pitkä")
    rivit = [haamu[k:k + 32].hex(" ") for k in range(0, len(haamu), 32)]
    (tg.HAAMUT / f"{nimi}.txt").write_text("# Tehty: testit/haamutekija.py\n" + "\n".join(rivit) + "\n", encoding="utf-8")
    return nimi, len(haamu), peli.lue("Haamu_Ruudut")


def main():
    parseri = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parseri.add_argument("huoneet", nargs="*")
    parseri.add_argument("--rinnan", type=int, default=min(6, os.cpu_count() or 1))
    argumentit = parseri.parse_args()
    nimet = argumentit.huoneet or [p.stem for p in sorted(tg.MALLIT.glob("*.txt")) if not pomohuone(p.stem)]
    tg.HAAMUT.mkdir(exist_ok=True)
    tgapu.lista()                               # rakentaa modin ja alkutilan ennen rinnakkaisia ajoja
    os.environ["SUPERMOD_RAKENNETTU"] = "1"
    with Pool(argumentit.rinnan) as allas:
        tulokset = allas.map(tee, nimet, chunksize=1)
    for nimi, tavuja, ruutuja in tulokset:
        print(f"{nimi}: {tavuja} tavua, {ruutuja} ruutua")
    print(f"Yhteensä {sum(t for _, t, _ in tulokset)} tavua, {sum(r for *_, r in tulokset) / 60:.0f} sekuntia")


if __name__ == "__main__":
    main()
