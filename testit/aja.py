"""Ajaa testit rinnakkain: rakentaa modin kerran ja ajaa sitten jokaisen testin omassa prosessissaan.

    python testit/aja.py                      koko sarja
    python testit/aja.py test_kulku Tulokset  vain testit, joiden nimessä (tiedosto.Luokka.testi) on jokin sanoista
    python testit/aja.py --rinnan 4           enintään neljä testiä kerralla

Paluuarvo on 0 vain, jos jokainen löydetty testi ajettiin ja meni läpi. Kestot jäävät rakennuskansioon, ja seuraava ajo
aloittaa hitaimmista.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time
import unittest
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

import ajuri
from ajuri import rakenna

TESTIT = Path(__file__).resolve().parent
KESTOT = rakenna.RAKENNUS / "testien_kestot.json"
AIKARAJA = 300  # sekuntia yhtä testiä kohti


def etsi():
    """Kaikkien testien nimet muodossa tiedosto.Luokka.testi."""
    lataaja = unittest.TestLoader()
    jono, nimet = [lataaja.discover(str(TESTIT))], []
    while jono:
        osa = jono.pop()
        if isinstance(osa, unittest.TestSuite):
            jono.extend(osa)
        else:
            nimet.append(osa.id())
    if lataaja.errors:
        sys.exit("Testejä ei voi ladata:\n" + "\n".join(lataaja.errors))
    return sorted(nimet)


def aja_testi(nimi):
    """Palauttaa (läpi, kesto, tuloste)."""
    alku = time.monotonic()
    try:
        ajo = subprocess.run([sys.executable, "-m", "unittest", nimi], cwd=TESTIT, text=True, timeout=AIKARAJA,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             env=os.environ | {ajuri.VALMIIKSI_RAKENNETTU: "1"})
    except subprocess.TimeoutExpired as virhe:
        tuloste = virhe.stdout or b""
        if isinstance(tuloste, bytes):
            tuloste = tuloste.decode(errors="replace")
        return False, time.monotonic() - alku, f"{tuloste}\nEi valmistunut {AIKARAJA} sekunnissa."
    # Kaatunut ydin ei tulosta yhteenvetoa, joten pelkkä paluuarvo ei riitä.
    lapi = ajo.returncode == 0 and re.search(r"^Ran 1 test ", ajo.stdout, re.M) is not None
    return lapi, time.monotonic() - alku, f"{ajo.stdout.strip()}\n(paluuarvo {ajo.returncode})"


def aja_rinnan(nimet, rinnan):
    """Antaa jokaisesta testistä (nimi, läpi, kesto, tuloste) valmistumisjärjestyksessä. Keskeytys peruu jonossa olevat."""
    with ThreadPoolExecutor(rinnan) as ajajat:
        ajot = {ajajat.submit(aja_testi, nimi): nimi for nimi in nimet}
        try:
            for ajo in as_completed(ajot):
                yield ajot[ajo], *ajo.result()
        except BaseException:
            ajajat.shutdown(wait=False, cancel_futures=True)
            raise


def main():
    parseri = argparse.ArgumentParser(description="Ajaa testit rinnakkain.")
    parseri.add_argument("rajaus", nargs="*", help="sana, joka esiintyy testin nimessä (oletus: kaikki testit)")
    parseri.add_argument("--rinnan", type=int, default=min(8, os.cpu_count() or 1), help="testejä kerralla")
    valinnat = parseri.parse_args()

    alku = time.monotonic()
    nimet = [n for n in etsi() if not valinnat.rajaus or any(sana in n for sana in valinnat.rajaus)]
    if not nimet:
        sys.exit("Yhtään testiä ei löytynyt.")
    try:
        rakenna.rakenna()
    except rakenna.RakennusVirhe as virhe:
        sys.exit(str(virhe))
    for kesken in ajuri.ALUT.glob("kesken.*"):      # keskeytetyn ajon jäljiltä
        kesken.unlink(missing_ok=True)

    try:
        kestot = json.loads(KESTOT.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        kestot = {}
    nimet.sort(key=lambda nimi: -kestot.get(nimi, float("inf")))

    hylatyt = []
    for nimi, lapi, kestot[nimi], tuloste in aja_rinnan(nimet, max(1, valinnat.rinnan)):
        print(f"{'ok  ' if lapi else 'VIKA'} {kestot[nimi]:5.1f} s  {nimi}", flush=True)
        if not lapi:
            hylatyt.append((nimi, tuloste))
    KESTOT.write_text(json.dumps(kestot, indent=1, sort_keys=True), encoding="utf-8")

    for nimi, tuloste in sorted(hylatyt):
        print(f"\n=== {nimi}\n{tuloste}")
    print(f"\n{len(nimet)} testiä, {len(nimet) - len(hylatyt)} läpi, {len(hylatyt)} vikaa, "
          f"{time.monotonic() - alku:.0f} s")
    return 1 if hylatyt else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit("Keskeytetty.")
