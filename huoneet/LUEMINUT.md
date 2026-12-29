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
| `pohja vali_1.txt` | Perii toisen kartan kokonaan. Omat rivit korvaavat sen rivit, ja omat leimaukset tulevat sen päälle |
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

## Chozojen koulu (`tg/`)

Training Groundsin huoneet ovat kansiossa `tg/` ja käyttävät merkistöä `tg/_koulu.txt`. Tiedoston nimi on `<tekniikka>_<taso>.txt`.
Kivi kertoo pelaajalle, mistä on kyse, joten sääntö on sama joka huoneessa:

| Merkit | Näyttää | Merkitys |
|---|---|---|
| `B` `F` `C` `T` `P` `Q` | Ruskea hiekkakivi | Tavallinen seinä (`B`), lattia (`F`), katon alareuna (`C`), kulmakivi (`T`), pylväs (`PQ`) |
| `V` `W` `K` `=` | Vaalea kivi | Tekniikan paikka: hyppyseinä (`VW`), kulmakivi (`K`), raon tai laukaisupaikan reuna (`=`) |
| `L` `l`, leima `viiva` | Jade | Lähtöviiva ja maali: pylväs taustalla ja lattia sen alla. Maalin pylväs on alueen `maali` alkureunassa, jossa kello pysähtyy, ja jade jatkuu siitä ovelle. Ei mihinkään muuhun |
| `^` `v` `<` `>` `~` | Valkoiset piikit ja laava | Vaara, pääosin tasoilla 4 ja 5 (osassa tekniikoista myös aiemmilla tasoilla osana tehtävää, mutta tasoilla 1–3 Samus ei voi kuolla). Tappava este on laavalohkoja (`~`), ja asetuksella `laava` tehdään pelin oman laavan fysiikka punaisena sävynä |
| `n` | Musta | Seinän kolo vihollista varten. Kiinteä: Samus ei mahdu siihen |
| `s` `m` | Pelin omat lohkot | Speed block ja mureneva lohko, molemmat palautuvat |
| leimat `taso1`–`taso5` | Viisi spiraalia vasemmassa seinässä päällekkäin | Huoneen taso: palavien määrä. Paikka on aina `0 <alun rivi - 9>`, jolloin ne näkyvät ohjeen vieressä, kun huone alkaa |

- Tausta on tumma ja sininen: pylväs `pq` kahdeksan laatan välein, koristenauha `d` ja sen alla tiiltä `b`, muuten tyhjää `,`.
- `[paletti]` ja `[kopiot]` saavat olla vain merkistössä. Edellinen vaihtaa laataston värejä (`paletti väri RRGGBB...`), jälkimmäinen tekee
  uuden laatan pelin laatasta (`uusi lähde paletti [takana|edessa]`, `-` = paletti ennallaan, `takana` = Samuksen takana). Rakennus tekee
  niistä taulukot tiedostoon `tg_tyyli.asm`, ja `src/tg/tyyli.asm` kirjoittaa ne RAMiin, kun huone latautuu.
- Pomohuoneet käyttävät omia merkistöjään (`pomo kraid` → `tg/_kraid.txt`, `pomo motherbrain` → `tg/_motherbrain.txt`, `pomo phantoon` → `tg/_phantoon.txt`, `pomo crocomire` → `tg/_crocomire.txt`): koulun merkkejä, jadea ja tasomerkkejä ei ole.
- Asetukset `alku`, `lahto`, `maali`, `paluu`, `pomo`, `plm`, `esineet`, `energia`, `vesi`, `laava`, `kuuma` ja `vihollinen` tulkitsee `tyokalut/tg.py`.

## Uuden kartan käyttöönotto

Kartasta `nimi.txt` syntyvät nimet `Kentta_nimi`, `!Laatasto_nimi`, `!Leveys_nimi` ja `!Korkeus_nimi`. Huoneen otsikko, tila,
ovet ja valo kirjoitetaan tiedostoon `src/huoneet.asm`.

## Välihuoneet `vali_<n>.txt`

Huone n on n:nnen voitetun pomon jälkeen. Nämä rivit tulevat ennen osiota `[kartta]`. Kääntäjä tekee niistä taulukon
`Vali_Tiedot_<n>`, jonka lukee `src/vali/pohja.asm`. Tiedostot `_vihje.txt` ja `_kynnet.txt` ovat 16×16-kuvia, eivät karttoja.

| Rivi | Merkitys |
|---|---|
| `jalustat <rivi> <x1> <x2> <x3>` | Valinnan esineiden rivi ja sarakkeet: energia, ammukset ja kyky. Lattian on oltava viisi riviä alempana. Pakollinen muissa paitsi huoneissa 1 ja 3 |
| `pylvas <laatta> <laatta> <laatta>` | Jalustan pylväs ylhäältä alas |
| `vihje <1-3> <x> <y>` | Vihjeen paikka: 1 = helppo, 2 = perustekniikka, 3 = vaikea. Kaikki kolme tarvitaan huoneissa 1, 4 ja 8, ja paikan on oltava ilmaa |
| `varjo <x> <rivi>` | Lattian kohta, jolla varjo seisoo, kunnes Samus tulee lähelle (`src/vali/vilahdus.asm`). Yläpuolella on oltava kolme laattaa tilaa |
| `viesti <x>` | Sarake, jonka jälkeen uudet kyvyt kerrotaan |
| `valo <0-16>` | Kirkkaus, kun huone latautuu |
| `musiikki <hex> <kappale>` | Äänidata ja kappale. Ilman riviä huone on hiljainen |
| `tehoste <nimi>` | Rutiinit `Tehoste_<nimi>` tiedostossa `src/vali/tehosteet.asm` |
| `fx <nimi>` | Pelin oma FX, `FX_<nimi>` tiedostossa `src/huoneet.asm`. Jalustojen nimet käyttävät samaa taustaa, joten vain huone 3 voi käyttää tätä |

- Vihjeen paikkaan on päästävä ja sieltä pois niillä kyvyillä, joita arvonta ei vie: Morph Ball, pommit ja Charge, huoneesta 5
  alkaen myös Gravity. Huoneessa 2 on lisäksi superohjuksia ja huoneessa 3 power bombeja. Hi-Jumpia ei ole, joten hyppy nousee
  neljä laattaa.
- Tee jokaiselle paikalle reitti tiedostoon `testit/valireitit.py`. `testit/test_valihuoneet.py` ajaa ne pelkillä napeilla.
- Kahden ruudun korkuisen huoneen alareunassa kamera näyttää rivit 18–29: lattia on rivillä 28 ja ovet riveillä 22–25.
