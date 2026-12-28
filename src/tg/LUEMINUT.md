# Training Grounds: uusi tekniikka tai huone

Kaikki tekniikkaan kuuluva on sen omissa tiedostoissa, joten eri tekniikoita voi tehdä yhtä aikaa. Runkoon ei tarvitse koskea:
tekniikka ja taso tulevat listaan itsestään, kun tiedostot ovat olemassa.

| Tiedosto | Sisältö |
|---|---|
| `src/tg/tekniikat/<nimi>.asm` | Varusteet, ohjeet ja rutiini, joka tunnistaa yritykset. Enintään 1024 tavua. Uusi tekniikka voi pyytää muuta rivillä `; tila 1536` |
| `huoneet/tg/<nimi>_<taso>.txt` | Huone, tasot 1–5. Tasoja saa olla vähemmän, mutta ei aukkoja välissä |
| `testit/mallit/<nimi>.py` | Funktiot `taso_<N>(n)`, jotka pelaavat mallisuorituksen |
| `mallit/<nimi>_<taso>.txt` | Mallin nauha. Tehdään työkalulla, ei käsin |
| `mallit/haamut/<nimi>_<taso>.txt` | Mallin haamu (`testit/haamutekija.py`), ei pomohuoneisiin |

Nimet ovat tiedoston `tyokalut/tg.py` luettelossa `NIMET`: nimi koodissa ja nimi listassa, enintään 18 merkkiä. Paikka luettelossa on
ennätysten paikka, joten järjestystä ei muuteta. Ennen jokaista julkaisua lisää sen uudet tekniikat paikkoineen testiin
`test_tg_tyokalu.Ketjut.test_vanhojen_tekniikoiden_paikat_eivat_muutu`: sen jälkeen paikan siirtyminen kaataa testin.
Glitchiä vaativat tekniikat merkitään luetteloon `GLITCHIT` (jäävät pois helpoimmasta sekoituksesta), ja julkaistu sekoituserä
jäädytetään taulukkoon `SEKOITUS_ERAT`, jotta vanhat koodit (`A1234`) antavat aina samat huoneet.
Listan sivut ja niiden järjestys: `SIVUT` samassa tiedostossa. Speedrunien tekniikoiden nimet ja sivut ovat luetteloissa valmiina, ja tekniikka tulee näkyviin, kun sen koodi ja huoneet ovat olemassa. Uusien
tekniikoiden koodille on yhteensä noin 50 kt eli 640 tavua tekniikkaa kohti: pyydä vain sen verran kuin tarvitset, mieluiten 512 tai 768.
Isot taulukot ja data eivät kuulu tänne vaan huoneisiin. Esimerkki kaikesta:
`walljump`.

Ice Clip on X-Ray Climbin jatko (`JATKOT`): sillä on omat tiedostot, mutta pelaajalle `iceclip_1` on X-Ray Climbin taso 6. Se tulee
ovesta `xrayclimb_5`, joten senkin huoneessa on maali ja molemmat ovet. Jatkotasoilla voi kuolla jo ensimmäisestä alkaen.

## Huone

Muoto on `huoneet/LUEMINUT.md`:ssä. Harjoitushuoneen omat asetukset:

- `alku X Y`: Samuksen sarake ja lattian rivi. `lahto X`: lähtöviivan sarake, alun oikealla puolella.
- `ovi vasen|oikea RIVI NUMERO`: ovi 0 vie seuraavalle tasolle (viimeiseltä listaan) ja ovi 1 edelliselle. Tasolla 1 on vain ovi 0, ja sille
  pääsee ilman tekniikkaa. Muilla tasoilla ovi 0 on maalissa ja ovi 1 alun puolella. Oven edessä on oltava lattia.
- `paluu X0 Y0 X1 Y1 MERKKI`: nämä laatat ovat toisin, kun Samus tuli maaliovesta tai pääsi maaliin. Merkin sijaan `kivi` = sama kuva
  mutta kiinteä, esimerkiksi laavan päällä mureneva lattia. Lähtöviiva palauttaa kartan laatat, myös
  särkyneet. PLM-esteet ovat silloin auki itsestään. Vauhtilohkot (`s`) eivät palaudu itsestään, joten ne tarvitsevat tämän rivin.
- `maali X0 Y0 X1 Y1`: suorakulmio laattoina. Samuksen keskikohta sen sisällä = maalissa. Tasolla 1 ei ole maalia.
- `esineet morph speed`: tämän huoneen varusteet tekniikan varusteiden sijaan. Nimet: `ESINEET` tiedostossa `tyokalut/tg.py`.
- `vesi RIVI`: vedenpinta tämän laattarivin yläreunassa. Vesi hidastaa ilman Gravity-pukua ja näkyy sinisenä sävynä.
- `laava RIVI`: sama pelin omalle laavalle. Se hidastaa kuten vesi, vie energiaa (15 sekunnissa Varian kanssa, 30 ilman) ja näkyy punaisena.
- `kuuma`: Norfairin kuumuus. Ilman Variaa ja Gravitya energiaa kuluu 15 sekunnissa, mutta vain kellon käydessä: lähtöviivan takana ja
  maalin jälkeen energia pysyy. Samus hehkuu, ja koko huoneessa on oranssi sävy. Ei samassa huoneessa veden tai laavan kanssa.
- `vihollinen NIMI X Y [alku ominaisuudet lisa p1 p2]`: nimi kuten disassemblyn `EnemyHeaders_<nimi>`, paikka laattana tai pikselinä
  (`197px`) ja viisi heksalukua pelin omassa muodossa. Enintään neljä eri vihollista. Lähtöviiva palauttaa viholliset: paikka, kunto ja
  jäätyminen, ja kuollut tulee takaisin. Jäätyneenä pysyvä vihollinen: tekniikan rutiini asettaa muuttujan `Enemy_freezeTimer` joka ruudulla.
- `pomo kraid`: pelin oma pomo ja tausta. Huoneen on oltava pelin pomohuoneen muotoinen (merkistö `_kraid.txt`), eikä siinä ole
  `maali`-riviä: tekniikka kutsuu rutiinia `TG_MaaliSaavutettu`, kun pomo kuolee. Pomoa ei voi palauttaa alkuun, joten lähtöviiva
  toimii kerran latausta kohti ja uusi yritys lataa huoneen (`TG_UusiYritys`: vapaan tason putki jatkuu). Kun pomo on kuollut,
  viiva tekee sen itse. Maaliovesta tultaessa pomo on kuollut.
- `pomo motherbrain`: seisova Mother Brain ilman lasia ja putkia (merkistö `_motherbrain.txt`, yksi ruutu, ei ovia). `alku` on lähtöviivan
  oikealla puolella, ja viiva ylitetään vasemmalle. Tekniikan rutiini nostaa hänet (`MU_Taistelu`). Voitosta palataan
  listaan, joten viiva ei silloin aloita uutta yritystä.
- `pomo phantoon`: pelin oma Phantoon (merkistö `_phantoon.txt`, yksi ruutu, ei `maali`-riviä). Tekniikka aloittaa jokaisen yrityksen itse, joten
  huonetta ei ladata uudestaan ja viivan voi ylittää takaisin kesken taistelun. Tällaiset pomot luettelee `TG_OmaPomo` (`src/tg/pohja.asm`).
  Tekniikka pitää pomon piilossa, kunnes yritys alkaa, tyhjentää taustakerroksen rutiinilla `TG_PomonTausta` eikä anna pomon kuolla: silloin
  voittolippu ei tule eikä alueen tila muutu.
- `pomo crocomire`: pelin oma Crocomire (merkistö `_crocomire.txt`, lattia rivillä 11, ei `maali`-riviä). Tekniikka valitsee hänen paikkansa,
  avaa kameran rajat eikä päästä häntä pelin sillalle (x 1600), joten kuolinnäytös ja voittolippu eivät tule.
- `energia N`: aloitusenergia, oletus 99. `plm NIMI X Y ARVO`: PLM-olio, esimerkiksi portti.
- Viivan ylitys oikealle nollaa kellon, varusteet, energian, täyden vauhdin ja shinespark-latauksen. Myös ovi nollaa kaiken: se lataa huoneen
  kuten pelin alussa, joten mikään Samuksen tila ei siirry huoneesta toiseen. Huoneen saa kokonaan alkutilaan vain lataus (kuolema, malli, lista).
- Tappava este on laavalohkoja (`~`). Pelin oma laavakuva piirtyisi tekstien tilalle, joten `laava RIVI` on vain sävy.
- Jokaisesta kohdasta, myös maaliovelta, pääsee takaisin alkuun ilman opetettavaa tekniikkaa. Tasoilla 1–3 ei voi kuolla.

## Tekniikan tiedosto

```
TG_walljump:
    %TG_Tekniikka(esineet, säteet, ohjukset, superit, power bombit, WJ_Ruutu, WJ_Yritys)
    dw .o1, .o2, .o3, .o4, .o5          ; ohje tasoittain, 0 = ei ohjetta
  .o1: db "SPIN JUMP INTO THE WALL",!N_Rivi,"AND PRESS ",!N_Hyppy,0
```

- Ohje: enintään 3 riviä ja 26 merkkiä rivillä. Napit pelaajan omien asetusten mukaan: `!N_Ammu`, `!N_Hyppy`, `!N_Juoksu`, `!N_Peru`,
  `!N_Valitse`, `!N_TahtaaAlas`, `!N_TahtaaYlos`. Suunnat: `!N_Vasen`, `!N_Oikea`, `!N_Ylos`, `!N_Alas`.
- `WJ_Ruutu` (tai 0) ajetaan joka ruudulla Samuksen liikkeen jälkeen, myös kun aika on pysäytetty. `WJ_Yritys` (tai 0) ajetaan
  lähtöviivalla. Molemmat: 16-bittinen tila, DB on oma pankki, loppuun `RTL`. Rekisterit saa muuttaa.
- Omat muuttujat: `!TG_TekniikanMuisti`, 64 tavua, nollataan huoneen latauksessa. `TG_Ruudut` on juokseva ruutunumero.
- Omien nimien alkuun tekniikan lyhenne (`WJ_`): nimet ovat yhteisiä koko modille.

Palaute, kaikki `JSL`:

| Rutiini | Käyttö |
|---|---|
| `TG_Onnistui` | A = monesko ruutu ikkunassa (0 = ensimmäinen), X = ikkunan leveys (rajataan ikkunan reunoihin). GOOD, putki kasvaa |
| `TG_Ohi` | Samat. Negatiivinen A = EARLY, A ≥ leveys = LATE. Putki nollautuu |
| `TG_Ajoitus` | Kuten `TG_Onnistui`, mutta putki ei kasva: oikea ajoitus, joka ei vielä ole suoritus |
| `TG_Suoritus`, `TG_Virhe` | Putki kasvaa tai nollautuu ilman palkkia |
| `TG_Palaute` | A = teksti omassa pankissa, enintään 28 merkkiä, palkin paikalle. Esimerkiksi mikä meni vikaan |
| `TG_VirheTeksti` | `TG_Virhe` ja `TG_Palaute` samalla kutsulla: putki nollautuu, ja teksti A kertoo syyn |

Muut apurutiinit, kaikki `JSL`:

| Rutiini | Käyttö |
|---|---|
| `TG_TasoX` | Palauttaa X = tason numero kertaa kaksi: taso 1 = 0 ja taso 5 = 8. A muuttuu |
| `TG_MaaliSaavutettu` | Harjoitus onnistui ilman maalin suorakulmiota: kello pysähtyy, ennätys ja CLEAR kuten maalissa |
| `TG_UusiYritys` | Pomohuone alusta. Kuten `TG_Uudestaan`, mutta putki jatkuu |
| `TG_Uudestaan` | Sama huone alusta. X = 0, tai 1, kun huoneen malli käynnistyy |
| `TG_PoistaAmmukset` | X = viimeisen poistettavan ammuksen indeksi: $08 = laukaukset, $12 = myös pommit |
| `TG_OsututTaulut`, `TG_OsututTaulutXY` | X = ammus, A = suurin etäisyys pikseleinä (`XY`: A = x- ja Y = y-etäisyys). Palauttaa A = osuttujen maalitaulujen bitit ja C = 1, jos jokin osui. X, Y ja DP_Temp14–1E muuttuvat |

Valmiit PLM:t huoneisiin (`src/tg/plmt.asm`), kartan rivillä `plm NIMI X Y ARVO`. Tekniikan rutiini ohjaa niitä muuttujilla:

| PLM | Toiminta |
|---|---|
| `TG_PLM_Este` | Neljän laatan pylväs. Poissa, kun `TGP_Auki` ei ole 0 (`1` = esteet ja X-Ray-ovi auki, `2` = vain esteet), ja takaisin, kun se nollataan |
| `TG_PLM_Taulu` | Maalitaulu, arvo = oma bitti. Näkyy, kun bitti on muuttujassa `TGP_Esilla`. Osumat merkitään muuttujaan `TGP_Taulut`: charge-hyökkäyksissä automaattisesti (`TGP_Hyokkays`), muuten rutiinilla `TG_OsututTaulut` |
| `TG_PLM_Paluu` | Paluureitin laatat. `tyokalut/tg.py` tekee nämä asetuksesta `paluu`, joten niitä ei kirjoiteta karttaan |
| `TG_PLM_XrayOvi` | Ovi, joka sulkeutuu Samuksen päälle. `TGP_Kiinni` = 1, kun hän on sisällä |

Mittaa ikkunan leveys pelistä, älä arvaa: aja sama tilanne eri viiveillä ja katso, mitkä onnistuvat.

Huoneen läpi ei saa päästä ilman tekniikkaa. `test_tg_ohitus` kokeilee jokaisesta huoneesta pohjassa pidetyt napit ja pomppimisen. Kokeile
itse pelissä ainakin tavallinen hyppy ja yhden seinän hyppy (`testit/mallit/yksiseina.py`).
Jos huoneen muoto ei estä ohitusta, laita maalin eteen `TG_PLM_Este` ja sen yläpuolelle kiveä kattoon asti. Tekniikka avaa pylvään,
kun kaikki kohdat on tehty oikein, nollaa `TGP_Auki`:n Yritys-rutiinissa ja kertoo syyn, jos pelaaja tulee kiinni olevan pylvään eteen.
Jos maalin puolelle pääsee ilman tekniikkaa (esim. hyppäämällä raon yli), tee tekniikan testiin koe: mene sinne ilman tekniikkaa,
tee tekniikka siellä monesta kohdasta ja tarkista, että pylväs pysyy kiinni ja että lähtöpuolelta tehty yritys kelpaa sen jälkeen.
`test_tg_ohitus` ei löydä tätä. Malli: `test_tg_cwbj.Portti.test_tasanteelta_alkanut_ketju_ei_kelpaa`.
Runko pitää pylvään auki, kun Samus tulee maaliovelta. Malli: `CJ_Reunalla` (`src/tg/tekniikat/crouchjump.asm`).

## Lopputaso

Sivun lopputaso ja suuri finaali (`LOPUT` tiedostossa `tyokalut/tg.py`) ovat listassa tekniikoita, joiden tasot ovat osia. Esimerkki:
`loppuball`. Uusi osa on huone `huoneet/tg/loppuball_<osa>.txt`, malli ja rivi `%TG_Osa` tiedostossa `src/tg/tekniikat/loppuball.asm`.

- Jokaisella osalla on omat varusteet ja yksi ohje:
  `%TG_Osa(esineet, säteet, ohjukset, superit, power bombit, Ruutu, Yritys, taso, ohje)`. Rivit ovat peräkkäin osien järjestyksessä.
  Rutiinit ovat samanlaiset kuin tekniikalla, ja 0 = ei rutiinia.
- Osa voi käyttää tekniikan omia rutiineja: `%TG_Kutsu(CH_Ruutu)` (esimerkki: `lopputricks.asm`). `taso` kertoo, minkä tason säännöt
  `TG_TasoX` antaa niille: 1-5, tai 6 = tekniikan taulukoiden kuudes rivi, joka on lopputasoa varten. Jos samassa osassa on kaksi
  tekniikkaa, niiden muuttujat eivät saa olla samoissa paikoissa.
- Listalta voi valita koko tason (oletus) tai harjoitella yhtä osaa (`TG_LoppuOsa`). Harjoittelusta ei tule ennätystä eikä läpäisyä, ja
  osan ovi vie listaan.
- Osassa on aina maali ja vain ovi 0: taaksepäin ei pääse, eikä paluureittiä tarvita. Kuolema aloittaa osan alusta.
- Kello käynnistyy osan 1 lähtöviivasta ja käy seuraavien osien läpi, myös kuoleman ja mallin aikana. Latauksia ei lasketa. Osan ennätys on
  paras aika tason alusta sen maaliin, joten viimeisen osan ennätys on koko tason aika. Osien määrää ei muuteta julkaisun jälkeen.
- Lukitus tulee itsestään: sivun jokaisesta tekniikasta vaaditaan taso 4 tai vaikeampi ja finaaliin muut lopputasot. Testeissä
  `tgapu.harjoitus` pääsee osaan lukituksesta huolimatta, ja `tgapu.avaa_loppu` täyttää vaatimukset.

## Mallisuoritus ja testit

`testit/mallit/<nimi>.py`:n funktio saa Nauhoitin-olion: `n.aja(ruutuja, "oikea", "a")`, `n.kunnes(ehto, napit)`, `n.x`, `n.y`,
`n.liike`, `n.lue(nimi)`, ja kokeiluun `n.tallenna()`, `n.lataa()` ja `n.kokeile()`. Napit ovat pelin oletusasetuksen napit: `a` hyppy,
`b` juoksu, `x` ampuminen, `y` peruutus, `l` ja `r` tähtäys.

```
PY=/home/reino/dev/supermod/tools/venv/bin/python
$PY testit/mallitekija.py walljump 2 --kuvat <väliaikaiskansio>     # tekee nauhan ja kuvan 30 ruudun välein
$PY testit/haamutekija.py walljump_2                                # tekee mallista haamun (mallit/haamut/), ei pomohuoneisiin
$PY testit/aja.py test_tg_mallit.Mallit.test_walljump               # nauha pääsee pelissä maaliin, ja haamu on sama kuin malli
```

Kun huone, varusteet tai nauha muuttuu, tee nauha ja haamu uudestaan. Jos huone muuttuu, hae myös kävelyreitti maaliovelta alkuun:
`$PY testit/paluureitti.py walljump_2`. Jos reittiä ei löydy, avaa sitä asetuksella `paluu`. Tekniikan oma testitiedosto on `testit/test_tg_<nimi>.py`: ikkunan alku ja
loppu, liian aikainen ja myöhäinen yritys sekä paluu alkuun ilman tekniikkaa. Apufunktiot: `testit/tgapu.py` ja `mallitekija.viivalla(huone)`.
