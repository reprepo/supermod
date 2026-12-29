# Super Metroid: boss rush

Modi, joka lisää Super Metroidiin (SNES) boss rush -tilan: kymmenen pomoa peräkkäin, ilman tallennuksia ja kelloa vastaan.
Tavallinen peli säilyy samassa ROMissa, ja tila valitaan pelin omasta valikosta. Tavallisen pelin voi halutessaan pelata myös
[vaikeutetuilla pomoilla](#hard-tavallisessa-pelissä).

**[Lataa uusin patch](https://github.com/reprepo/supermod/releases/latest)** ja ota se käyttöön [ohjeen](#patchin-käyttöönotto) mukaan.
Modin voi myös [rakentaa itse](#rakentaminen-itse).

Repossa ei ole peliä eikä mitään siitä purettua. Tarvitset oman ROMin, eikä sitä voi pyytää täältä.

## Mitä boss rushissa on

- **Kymmenen pomoa** tässä järjestyksessä: Bomb Torizo, Spore Spawn, Kraid, Crocomire, Phantoon, Botwoon, Draygon, Golden Torizo,
  Ridley ja Mother Brain.
- **Kyvyt ja aseet kertyvät matkalla.** Ennen jokaista pomoa Samuksella on ne kyvyt ja aseet, jotka hänellä siinä vaiheessa peliä
  yleensä olisi: superohjukset tulevat ennen Kraidia ja power bombit ennen Crocomirea. Uudet kerrotaan ennen taistelua.
- **Kaikkia kykyjä ei saa ilmaiseksi.** Osa arvotaan joka kierroksella puuttumaan. Pomojen 2, 4, 6 ja 8 jälkeen saat valita yhden
  kolmesta: energian täyteen (varatankkeja lukuun ottamatta), ammuksia (100 ohjusta ja superohjukset täyteen, ennen Kraidia
  vain ohjukset) tai puuttuvan kyvyn. Jokaisen pomon voi voittaa ilman puuttuvia kykyjä.
- **Energia ja ammukset eivät täyty itsestään pomojen välissä.** Alussa energia ja ohjukset ovat täynnä, ja uusi ase tulee
  kerran täytenä. Sen jälkeen lisää saa vain siitä, mitä taistelun aikana putoaa esimerkiksi ammutuista
  liekeistä, ja välihuoneen valinnasta. Kuollut pomo ei pudota mitään.
- **Kuolemasta kierros alkaa alusta.** Kierrosta ei voi tallentaa.
- **Uusia huoneita:** aloituskammio, tuloshuone ja yhdeksän välihuonetta. Jokainen välihuone on seuraavan pomon alueelta,
  esimerkiksi umpeen kasvanut kasvihuone ennen Spore Spawnia. Niissä voi levätä: mikään ei satuta, eikä kello käy.
- **Kello** käy vain pomojen luona. Lopussa näkyvät kokonaisaika ja jokaisen pomon oma aika. Aikoja ei tallenneta, joten ota
  hyvästä tuloksesta kuva.

## Patchin käyttöönotto

Modi jaetaan BPS-patchina. Se sisältää vain muutokset, ja ohjelma tekee niistä ja omasta ROMistasi uuden, modatun ROMin.

1. Varmista, että ROMisi on oikea versio: Super Metroid (Japan, USA) eli NTSC, ilman 512 tavun lisäotsikkoa.

   | Tieto | Arvo |
   |---|---|
   | Koko | 3 145 728 tavua |
   | CRC32 | `D63ED5F8` |
   | SHA-1 | `da957f0d63d14cb441d215462904c4fa8519c613` |

2. Lataa `supermod.bps` [Releases-sivulta](https://github.com/reprepo/supermod/releases/latest).
3. Hanki BPS-patcheja tukeva ohjelma, esimerkiksi [Flips](https://github.com/Alcaro/Flips).
4. Valitse Flipsissä *Apply Patch*, sitten `supermod.bps` ja lopuksi oma ROMisi. Komentoriviltä sama on
   `flips --apply supermod.bps oma.sfc supermod.sfc`.
5. Tallenna tulos uudella nimellä, jotta alkuperäinen ROM säilyy, ja avaa se emulaattorissa. Modia on testattu Snes9x:llä.

Modattu ROM on 4 megatavua (4 194 304 tavua) eli megatavun suurempi kuin alkuperäinen. Kaikki vanhat flash-kortit eivät ehkä tue
näin suurta ROMia.

Jos Flips ilmoittaa, ettei patch ole tarkoitettu tälle ROMille, versio on väärä tai tiedostossa on lisäotsikko. Näin käy myös, jos
ROM on jo patchattu: aja uusikin versio aina alkuperäiseen ROMiin.

## Boss rushin aloitus

1. Valitse alkuruudun jälkeen mikä tahansa tallennuspaikka. Siinä voi olla jo peli: boss rush ei muuta tallennusta.
2. Valitse OPTION MODE -ruudussa **BOSS RUSH**. START GAME aloittaa tavallisen pelin. Vaikeutettuun kierrokseen vaihdetaan
   samalla rivillä: katso [HARD](#vaikeutetut-pomot-hard).
3. Kävele aloituskammiosta oikealle. Kello käynnistyy ovesta.

Hyvä tietää:

- Pomon huoneesta pääsee pois vasta, kun pomo on voitettu.
- Kun välihuoneessa on kolme jalustaa, valitse hyppäämällä yhden päälle ja seisomalla siinä hetki paikallasi. Muut katoavat, ja ovi
  eteenpäin aukeaa vasta sitten.
- Pikkukartan paikalla näkyy, monesko pomo on menossa ja paljonko aikaa on kulunut. Himmeä kello on pysähdyksissä.
- Start avaa suoraan SAMUS-sivun, jolla kykyjä voi kytkeä päälle ja pois. Karttaa ei ole. Tauolta pääsee takaisin valikkoon
  Selectillä.
- Kuoleman jälkeen YES aloittaa kierroksen alusta ja NO vie alkuruutuun.
- Tuloksista pääsee alkuruutuun Startilla.

## Vaikeutetut pomot: HARD

HARD on tehty niille, joille tavallinen boss rush on jo tuttu. Vie OPTION MODE -ruudussa kohdistin riville BOSS RUSH ja vaihda
vasemmalla tai oikealla NORMAL tilaan **HARD**. Aloita sitten kierros kuten tavallisesti.

- **Jokaisella pomolla on jotain uutta,** ja lopussa se raivostuu. Useimmat myös kestävät enemmän ja lyövät kovempaa. Huoneet ovat
  pimeämpiä. Muuta emme paljasta.
- **Välihuoneessa on valinta joka kerta,** paitsi Kraidin jälkeen.
- **Täydennykset ovat pienemmät:** 750 energiaa tai 50 ohjusta ja 25 superohjusta. Ennen Kraidia ammuksista saa 100 ohjusta.
- **Kuolemasta kierros alkaa alusta** samalla vaikeudella. Tulosten otsikko on HARD CLEAR, joten ajat erottaa tavallisista.

### HARD tavallisessa pelissä

HARD-tilan saa myös tavalliseen peliin. Kun aloitat uuden pelin, vaihda rivillä START GAME vasemmalla tai oikealla NORMAL tilaan
**HARD**.

- **Vaikeutetut pomot:** modin kymmenen pomoa toimivat samoin kuin boss rushin HARD-tilassa.
- **Tavalliset viholliset:** tekevät 1,75× vahinkoa (osumat ja ammukset, ei ympäristövahinko) ja niillä on 0,9× HP. Tämä ei koske
  kymmentä pomoa, pomohuoneiden apuvihollisia, Ceresin Ridleytä, Mini-Kraidia eikä Tourianin Metroideja. Lisäksi tavallisten
  vihollisten liike ja tekoäly ovat 1,125× nopeampia (koskee myös Mini-Kraidia ja Tourianin Metroideja liikkeessä; ei pomohuoneita,
  Ceresin Ridleytä, hissejä, alusta, eläimiä eikä välivideoita).
- **Täyden energian sädebonus:** kun pääenergia on 100 % (varatankkeja ei vaadita), lataamattomat ja ladatut säteet välkkyvät
  valkoisina ja tekevät 1,25× vahinkoa laukaisuhetken mukaan (ei HARD-pomotaisteluissa).
- **Vaaralliset alueet:** Norfairissa, Wrecked Shipissä, Maridiassa ja Tourianissa kaikkien värien valoisuus sykkii hitaasti
  1,0× ja 0,85× välillä (ei HARD-pomotaisteluissa).
- **Täyttöasemat:** kysyvät vahvistuksen (YES/NO) ja kertovat hinnan. Energy Recharge maksaa yhden ohjuksen per 3 HP, ja Missile
  Reload maksaa 1 HP per tavallinen ohjus ja pysähtyy 1 HP:hen. Alus täyttää yhä ilmaiseksi.
- **Tiukemmat pakoajat:** Ceres 0:45 (1:00 sijaan) ja Zebes 2:00 (3:00 sijaan).
- **Kuolemalaskuri (0–999):** tallentuu heti kuolemassa, nollautuu uudessa pelissä ja poistossa, kopioituu tallennusta kopioitaessa
  ja näkyy SAMUS DATA -ruudussa, taukovalikossa ja loppuruudussa.
- **Tallennus ja muut tilat:** tallentaminen toimii kuten ennenkin, eikä vaikeutta voi vaihtaa kesken pelin. Tallennetun HARD-pelin
  tunnistaa siitä, että rivillä START GAME lukee HARD. NORMAL-peli, Boss Rush, Training Grounds ja HARD-pomotaistelut pysyvät
  muuttumattomina.

## Harjoittelutila: Training Grounds

Training Groundsissa opetellaan tekniikoita, kuten wall jump, mockball, ceiling bomb jump ja shinespark. Valitse OPTION MODE -ruudussa
**TRAINING GROUNDS**, sitten listasta tekniikka ja taso. Tekniikoiden kaikki tasot ovat auki heti.

- **Useimmissa viisi tasoa, osassa 3–4:** 1 on vapaata harjoittelua ilman maalia, ja seuraavat vaikeutuvat. Tasoilla 1–3 ei voi
  kuolla. Tasoilla 4 ja 5 on piikkejä ja laavaa, ja kuolemasta sama huone alkaa heti alusta.
- **Speedrunien temput omilla sivuillaan:** arm pumping, stop on a dime, quick drop, gap skip, whomple jump ja corner jump (MOVES),
  bounce ball, horizontal bomb jump, lava dive, hell run ja underwater wall jump (ROUTES), pseudo screw attack, hero shot, bomb
  spread, wrap-around shot, hitboxing, Kago ja X-Plasma (SHOTS), mochtroid clip ja ceiling clip (CLIPS), mid-air spark,
  shinechargen kuljetus, speedkeep, chain temporary blue, blue suit, flash suit ja slope spark (SPARKS) sekä pomoista Phantoon
  Doppler ja Crocomire quick kill (BOSSES).
- **Ovista pääsee tasolta toiselle.** Maalin ovi vie seuraavalle tasolle ja alun puolella oleva ovi edelliselle. Tasolta 1 pääsee
  eteenpäin milloin vain, ja viimeisen tason maaliovi vie listaan.
- **Lopputasot:** sivuilla JUMPS, BALL, SPEED ja TRICKS on lopputaso (FINAL), jossa sivun tekniikoita käytetään peräkkäin yhdellä
  kellolla. Se aukeaa, kun sivun tekniikoista on läpäisty taso 4 tai viimeinen taso, jos tasoja on vähemmän. Kun kaikki neljä on läpäisty,
  aukeaa GRAND FINAL. Osia voi harjoitella yksitellen, mutta ennätys tallentuu vain koko suorituksesta.
- **Vihreä pylväs on lähtöviiva ja maali.** Viivan ylitys aloittaa ajan alusta. Jos epäonnistut, kävele takaisin.
- **Palkki näyttää ajoituksen:** olitko ajoissa (GOOD), liian aikaisin (EARLY) vai myöhässä (LATE). Jos tekniikka ei ole
  ajoituksesta kiinni, peli kertoo, mikä puuttui.
- **Mallisuoritus:** paina tauolla X, niin peli näyttää huoneen itse ja napit näkyvät ruudulla. Selectillä pääsee tauolta listaan.
- **Haamu (GHOST):** listan kytkimellä vierelläsi juoksee läpikuultava haamu joko omasta parhaasta suorituksestasi tai
  mallisuorituksesta. Viimeisimmät ennätyshaamut tallentuvat, mutta pomohuoneissa haamua ei ole.
- **Sekoitus (ROOM MIX):** listan alimmalta riviltä avautuu kymmenen arvotun huoneen sarja yhdellä kellolla. Vaikeustaso valitsee
  huoneet (1-2 EASY, 1-4 MEDIUM tai ALL; helpoimmassa ei ole glitchiä vaativia tekniikoita), ja koodi (esimerkiksi `A1234`) antaa
  kaikille saman sarjan.
- **Listan alaosassa** ovat hidastus (SLOW MOTION), nappien näyttö (SHOW BUTTONS), omat varusteet (EQUIPMENT), haamu (GHOST) ja
  sekoitus (ROOM MIX). Hidastettuna tai omilla varusteilla ennätys ei tallennu.
- **Ennätykset tallentuvat** pelin tallennustiedostoon, mutta tallennuspaikkoihin ei kosketa.

## Rakentaminen itse

Rakennus toimii Linuxissa ja vaatii Python 3:n. Tee työkaluille kansio, jossa on nämä:

| Polku kansiossa | Mikä |
|---|---|
| `ROM/Super Metroid (Japan, USA) (En,Ja).sfc` | Oma ROMisi, täsmälleen tällä nimellä |
| `tools/src/sm_disassembly/` | [sm_disassembly](https://github.com/InsaneFirebat/sm_disassembly). Aja siellä `sh create_data.sh "<ROMin koko polku>"`. Mukana tulee oikea asar-versio (1.81) |
| `tools/bin/flips` | [Flips](https://github.com/Alcaro/Flips) |

Aja sitten tämän repon juuressa:

```bash
SUPERMOD_PAAKOPIO=/polku/kansioon python3 tyokalut/rakenna.py
```

Tulokset ovat kansiossa `rakennus/`: `supermod.bps` on patch ja `supermod.sfc` valmis ROM. Alkuperäistä ROMia ei muuteta.
Jaa vain patchia, älä koskaan ROMia.

## Lisää tietoa

- [SUUNNITELMA.md](SUUNNITELMA.md): säännöt, pomojen kyvyt, tekniset ratkaisut ja se, mitä on tulossa
- [huoneet/LUEMINUT.md](huoneet/LUEMINUT.md): miten huoneet piirretään tekstikarttoina

Tämä on fanien tekemä modi. Super Metroid ja sen hahmot kuuluvat Nintendolle, eikä Nintendo liity tähän projektiin.
