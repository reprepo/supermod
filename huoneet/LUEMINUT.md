# Huoneiden tekstikartat

`tyokalut/huoneet.py` kääntää jokaisen tämän kansion `.txt`-kartan pelin muotoon rakennuksen yhteydessä.
Alaviivalla alkavat tiedostot ovat merkistöjä, joita kartat käyttävät.

Esikatselu ilman peliä (kuvat väliaikaiskansioon, ei repoon):
`python tyokalut/huoneet.py --rom <ROM> --kuvat <kansio>`.
Laatastot numeroineen: `python tyokalut/huoneet_kuva.py <ROM> laatasto <numero> <kuva.png>`.
Kuvat pelistä: `python testit/huoneapu.py <kansio>`.

## Tiedoston osat

Alussa ovat asetukset, sitten osiot missä tahansa järjestyksessä. `#` rivin alussa on kommentti, ei kuitenkaan kartoissa.

| Asetus | Merkitys |
|---|---|
| `merkisto _alus.txt` | Lukee merkit ja leimat toisesta tiedostosta |
| `pohja halli_1.txt` | Perii toisen kartan kokonaan. Omat rivit korvaavat sen rivit, ja omat leimaukset tulevat sen päälle |
| `koko 2 1` | Leveys ja korkeus ruutuina. Ruutu on 16×16 laattaa |
| `laatasto 4` | Pelin tileset-numero heksana |
| `ovi vasen 6 0` | Ovi reunaan: puoli, ylin rivi, oven numero huoneen ovilistassa |

- `[merkit]`: `merkki laatta tyyppi BTS`, esim. `b 13C|13Ch kiintea`. Laatta on heksaluku, jonka perässä `h` ja `v` peilaavat.
  Tyyppi on oletuksena `ilma` (muut: `kiintea`, `rinne`, `piikki`, `ammuttava`...; lista `huoneet.py`:ssä). `|` erottaa
  laatat, jotka vuorottelevat kartalla.
- `[leimat]`: monen laatan kuviot. `nimi:` ja sen alla rivit muodossa `laatta/tyyppi/BTS`; `.` jättää alla olevan näkyviin.
- `[kartta]` ja `[tausta]`: ruudukko, yksi merkki laattaa kohti. Tausta on valinnainen.
  Taustassa ei saa olla etummaisia laattoja, koska ne peittävät Samuksen: tyhjä musta on 80, ei 81.
- `[leimaukset]`: `[tausta] x y nimi [h]`.

Jätä jokaisen tason yläpuolelle vähintään kolme tyhjää laattaa. Kahden laatan korkuiseen koloon Samus mahtuu vain kyykyssä,
eikä hän pääse sieltä kävellen pois. Yhden laatan kolo on vain pallolle.

HUD peittää rivit 0-1, eivätkä rivit 14-15 näy yhden ruudun korkuisessa huoneessa: näkyvissä ovat rivit 2-13.

## Uuden kartan käyttöönotto

Kartasta `nimi.txt` syntyvät nimet `Kentta_nimi`, `!Laatasto_nimi`, `!Leveys_nimi` ja `!Korkeus_nimi`. Huoneen otsikko, tila,
ovet ja valo kirjoitetaan tiedostoon `src/huoneet.asm`.
