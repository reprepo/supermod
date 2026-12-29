# Super Metroid -boss rush -modi: suunnitelma

Päivitetty 28.12.2026. Tila: V1, V2 (HARD), V3:n ensimmäiset 57 tekniikkaa, neljä lopputasoa ja suuri finaali (Training Grounds) sekä
V4 (yhdeksän välihuonetta, HARD-pomot tavalliseen peliin, haamu, sekoitus ja Varjo-Samus) ovat valmiit ja julkaistu
versiona 4.1.0 GitHub Releases -sivulla. Seuraavaksi tulevat loput speedrunien tekniikat.
Esittely ja käyttöohje pelaajalle: `README.md`.

## Päätetyt asiat

- **V1:** perus boss rush. **V2:** vaikeutetut pomot, valinnaisina. **V3:** Training Grounds,
  harjoittelutila tekniikoille. **V4:** yhdeksän välihuonetta, HARD-pomot tavalliseen peliin, haamu, sekoitus ja Varjo-Samus.
- Kyvyt ja aseet annetaan pomoittain: vain ne, jotka normaalisti olisi siinä vaiheessa. Superohjukset tulevat Kraidiin ja power
  bombit Crocomireen. Alkuperäisessä pelissä superohjukset ovat heti Spore Spawnin jälkeen ja power bombit Red Brinstarissa
  Kraidin jälkeen.
- Energia ja ohjukset ovat alusta asti maksimissa, ja uusi ase tulee kerran täytenä. Sen jälkeen lisää saa vain taistelun
  aikaisista pudotuksista (ammutut liekit, itiöt ja muut) ja välihuoneiden valinnasta. Kuollut pomo ei pudota mitään (`BR_OnkoPomoKuollut`).
- Pomojen 2, 4, 6 ja 8 jälkeen välihuoneessa on kolme jalustaa, joista saa valita yhden: 1500 energiaa, 100 ohjusta ja 50
  superohjusta tai yhden puuttuvan kyvyn. Energia ja superohjukset tulevat siis aina täyteen, mutta varatankit eivät täyty.
  Ensimmäisellä kerralla ammuksista saa vain ohjukset, koska superohjukset tulevat Kraidiin joka tapauksessa täytenä.
  Osa kyvyistä arvotaan puuttuviksi (alla, "Hallin valinta").
- Mukana kymmenen pomoa alla olevassa järjestyksessä.
- Tavallinen peli säilyy samassa ROMissa, ja tila valitaan valikosta.
- Kuolemasta koko kierros alkaa alusta.
- Alkuperäisen kaltainen teema, vähän kauhua. Mukana uusia huoneita.
- Claude tekee koodin ja huoneet, käyttäjä testaa pelaamalla.
- BPS-patch jaetaan GitHub Releases -sivulla. Esiversioita ei tehdä.
- Repoon ei tule lisenssiä.

## V1: kierroksen kulku

1. Pelaaja valitsee valikosta boss rushin.
2. Kierros alkaa uudesta aloituskammiosta. Kello käynnistyy ensimmäisestä ovesta.
3. Pomo voitetaan, ja ovi vie välihuoneeseen.
4. Välihuone antaa seuraavan pomon kyvyt ja aseet, paitsi puuttuviksi arvottuja kykyjä. Joka toisessa välihuoneessa on valinta. Uusi ase tulee täytenä, mutta energia ja muut ammukset eivät täyty. Kello on pysähdyksissä.
5. Mother Brainin jälkeen kierros päättyy tuloshuoneeseen. Pakokohtausta ei ole.
6. Kuolema: Game Over, ja kierros alkaa alusta. Kierrosta ei voi tallentaa eikä jatkaa.

### Pomot ja varusteet

**Alussa:** 14 energiatankkia (1499), 4 varatankkia (400), 230 ohjusta, kaikki täynnä. Superohjuksia ja power bombeja ei ole, eivätkä ne näy HUDissa. Niitä tulee 50 kumpaakin alla olevan taulukon mukaan. Määrät siirtyvät sellaisinaan pomolta toiselle.

Kyvyt ja aseet kertyvät, eli jokainen rivi lisätään edellisiin:

| # | Pomo | Uudet kyvyt ja aseet |
|---|---|---|
| 1 | Bomb Torizo | Morph Ball, Bombs |
| 2 | Spore Spawn | Charge Beam |
| 3 | Kraid | Hi-Jump, Spazer, 50 superohjusta |
| 4 | Crocomire | Varia, Speed Booster, Ice, Wave, 50 power bombia |
| 5 | Phantoon | Grapple |
| 6 | Botwoon | Gravity |
| 7 | Draygon | Ei uutta |
| 8 | Golden Torizo | Space Jump, Plasma (Spazerin tilalle), Spring Ball |
| 9 | Ridley | Screw Attack |
| 10 | Mother Brain | X-Ray, Spazer (Plasman lisäksi) |

### Hallin valinta

| Valinta | Ennen pomoa | Puuttuva kyky on arvottu näistä |
|---|---|---|
| 1 | 3 Kraid | Hi-Jump, Spazer |
| 2 | 5 Phantoon | Varia, Speed Booster, Ice, Wave, Grapple (arvotaan jo ennen pomoa 4) |
| 3 | 7 Draygon | Ei uutta arvontaa |
| 4 | 9 Ridley | Space Jump, Spring Ball, Plasma, Screw Attack (arvotaan jo ennen pomoa 8) |

- Täydennyksen ottajalta kyky puuttuu yhä, ja se voi tulla tarjolle seuraavassa valinnassa. Jos puuttuvia on useita, tarjottava
  kyky arvotaan niistä. Ovi eteenpäin aukeaa vasta valinnan jälkeen.
- Jos mitään ei puutu ennen Draygonia, tarjolla on yksi valinnan 4 kyvyistä etuajassa. Etuajassa otettu ei enää puutu eikä tule
  uudestaan, ja ottamatta jätetty tulee normaalisti vuorollaan.
- Energia menee vain tavallisiin tankkeihin, ja kaikki rajoittuu maksimiin.
- Nämä eivät puutu koskaan: Morph, Bombs, Charge, Gravity, X-Ray, superohjukset ja power bombit. Gravity suojaa kuumuudelta Golden
  Torizon ja Ridleyn huoneissa, joten Varia saa puuttua. Vaikka kaikki muut puuttuisivat, jokaisesta huoneesta pääsee ulos
  ja jokaisen pomon voi voittaa. Kraid vaatii silloin seinähypyn tai nousun vatsapiikin päältä, eikä sinne lisätä askelmaa.
- Plasma korvaa Spazerin, eikä puuttuvaa Spazeria sen jälkeen tarjota. Jos Plasma puuttuu, Spazer jää.
- Mother Brainissa Samuksella on aina myös Spazer, vaikka se olisi puuttunut kierrokselta (käyttäjän pyyntö 28.12.2026). Plasma on
  valmiiksi päällä, ja SAMUS-sivulla niistä saa valita jommankumman. Molemmat saa päälle vain alkuperäisen pelin valikkoglitchillä
  (Spazer päälle, sitten saappaiden kohdalla vasen ja A yhtä aikaa). Silloin peli saa jumittua tai kaatua, eikä sitä estetä.
  Tallennukset eivät saa muuttua: `testit/test_mother_brain_spazer.py`.
- Jokainen kierros arpoo kyvyt uudestaan.

Ceres-aseman Ridley jää pois, koska taistelua ei tarvitse voittaa. Välipomoista mukana ovat vain yllä luetellut.

### Uudet huoneet

| Huone | Tarkoitus | Tunnelma |
|---|---|---|
| Aloituskammio | Kierroksen alku | Hiljainen Chozo-huone, yksi valo |
| Yhdeksän välihuonetta | Lepo pomojen välissä, joka toisella kerralla valinta | Jokainen seuraavan pomon alueelta: osio "Välihuoneet" (V4). Viimeinen on pitkä, lähes pimeä käytävä |
| Tuloshuone | Aika ja lopetus | Valo palaa |

Kauhu tehdään valolla, hiljaisuudella ja odotuksella, ei verellä. Huoneissa käytetään pelin omia laattoja, joten tyyli pysyy alkuperäisenä.

## Tekninen toteutus

- **Rakenne:** asar-patch puhtaan ROMin päälle. Disassembly on lähteenä ja osoitteiden hakemistona, eikä sitä muuteta. Jaettava tiedosto on BPS-patch, ei koskaan ROM.
- **asar 1.81:** disassembly rakentuu sillä tavulleen alkuperäiseksi. Versio 1.91 ei kokoa sitä.
- **Kierroksen tila:** oma muuttujalohko RAMissa: tila päällä/pois, pomon numero ja kello.
- **Pomon kuolema:** Kraid, Phantoon, Draygon, Crocomire ja Spore Spawn kirjoittavat voittolippunsa suoraan, muut yhteisen rutiinin kautta. Siksi modi lukee lippua (`SRAMMirror_Boss`) joka ruudulla, eikä jokaista pomoa tarvitse muuttaa.
- **Draygonin kuolema:** alkuperäisessä pelissä Draygon ajelehtii loputtomasti pois, jos se kuolee vasemman reunan ulkopuolella, eikä
  voittoa kirjata. Boss rushissa reunan ulkopuoli lasketaan reunaksi, joten kuolinkohtaus menee aina loppuun.
- **Ovet:** ovien kohde vaihdetaan ajon aikana vain boss rush -tilassa. Tavallinen peli pysyy ennallaan samassa ROMissa.
- **Aloitus:** uuden pelin latausrutiini (`GameState_6…`, pankki $82) ohjataan aloituskammioon.
- **Tila:** aloituskammion, tuloshuoneen ja Varjo-Samuksen huoneen otsikot ovat pankissa $8F ja kenttädata pankissa $CE.
  Välihuoneiden 1–9 otsikot kootaan RAMiin (`src/vali/pohja.asm`).
- **Huoneet:** kuvataan tekstikarttoina, jotka Python-skripti pakkaa pelin muotoon.

### Valikko, kello ja tulokset

- Valikko: OPTION MODE -ruudun rivi BOSS RUSH kirjoittaa `BR_Tila`n. Ruudun avaaminen nollaa sen aina. Boss rushin voi aloittaa
  myös tallennuspaikasta, jossa on jo peli, eikä tallennus muutu.
- Kello laskee ruutuja pelin pääsilmukassa, kun `BR_KelloKay` = 1. Se seisoo tauolla ja huoneen vaihtuessa, kuten pelin oma aika.
- HUDissa pomon numero ja kello ovat pikkukartan paikalla. Pysähtynyt kello on himmeä, myös tauolla.
  Kellon alle jäävää pikkukarttaa ei piirretä, mikä vähentää hidastelua. Käydyt ruudut merkitään silti kuten pelissä.
- `BR_Valmis`: kulku kirjoittaa 1, kun viimeinen pomo on voitettu. Tuloshuone kirjoittaa 2, kun valo on palannut, ja vasta silloin
  tulokset tulevat näkyviin. Vain Start vie alkuruutuun, koska A on hyppynappi.
- Boss rushissa Start avaa suoraan taukovalikon SAMUS-sivun. Karttaa ei ole, joten L ja R eivät tee mitään ja niiden painikkeet
  puuttuvat. Alareunassa näytetään ohje (`SELECT / MAIN MENU`, `START / RESUME`), ja Select palaa tauolta asetusvalikkoon
  (OPTION MODE). Tavallisen pelin taukovalikko on ennallaan.
- Game Over kertoo, monesko pomo oli vuorossa ja paljonko kello näytti. YES aloittaa kierroksen alusta, NO vie alkuruutuun.
- HARD-kierroksella tulosten otsikko on HARD CLEAR eikä CLEAR TIME, ja Game Overin tilannerivi alkaa sanalla HARD.
- Pomon aika on kellon kulku siitä, kun ovi hänen huoneeseensa aukeaa, siihen, kun kello pysähtyy hänen jälkeensä: yleensä
  poistumisovella, viimeisellä pomolla voittoon. Pomojen ajat laskevat ruudulleen yhteen kokonaisajan.
- Tulokset piirretään BG3-kerrokselle laattariveille 6–19, sarakkeille 4–26: kokonaisaika, kymmenen pomon ajat ja PRESS START.
  Tyhjät laatat ovat läpinäkyviä. Huoneessa kuuluu olla tekstin takana tumma tausta. Parasta aikaa ei tallenneta V1:ssä.

### Kulku ja pomot

- Pomot, niiden järjestys, ovet ja kyvyt ovat taulukoissa tiedostossa `src/kulku/pomot.asm`, yksittäisten pomojen muutokset
  tiedostossa `src/kulku/pomokorjaukset.asm`.
- Ovet: `Huone_Aloitus` → 1. pomo → `Huone_Vali_1` → … → Ridley → `Huone_Vali_9` → Mother Brain → `Huone_Tulos`.
  Pomon huoneesta pääsee pois vasta voittolipun jälkeen, mistä tahansa huoneen ovesta. Kello käy vain pomohuoneissa.
- Kun ovesta lähdetään eri suuntaan kuin seuraavaan huoneeseen tullaan, modi asettaa Samuksen paikan itse, kääntää hänet pois
  tulo-ovesta ja lopettaa kesken jääneen liikkeen, esimerkiksi shinesparkin (`BR_KorjaaPaikka`). Muuten peli laskee paikan ovesta.
- Arvonta ja valinta ovat tiedostossa `src/kulku/valinta.asm`, ja puuttuvien kykyjen luettelot sen taulukossa `BR_Arvonnat`. Kyvyt
  annetaan ja puuttuva arvotaan, kun Samus lähtee pomon huoneesta. Satunnaisuus tulee pelin satunnaisluvusta sillä hetkellä. Testit
  lukitsevat arvonnan muuttujalla `BR_ArvontaLukko`.
- Jalusta valitsee, kun Samus on seissyt sen päällä 12 ruutua ilman vasemmalle tai oikealle ohjaamista. Pelkkä kosketus valitsi
  kokeissa usein vahingossa, kun huoneen läpi hypittiin. Jalusta kutsuu rutiinia `BR_Valitse`, joka vain merkitsee valinnan.
  Vaikutus tulee saman ruudun lopussa.
- Aseen saamisen ratkaisee sen maksimi: kun se on 0, `BR_AnnaAseet` antaa aseen täytenä ja lisää sen HUDiin. Pomojen pudotusten
  arvonta ohittaa itsestään aseen, jonka määrä ja maksimi ovat 0.
- Uudet kyvyt ja aseet kerrotaan yhdessä viestiruudussa (`src/kulku/viesti.asm`) kerran pomoa kohti: aloituskammiossa ja
  välihuoneessa kartan määräämässä kohdassa, aina ennen jalustoja. Puuttuvaa kykyä ei mainita, ja jalustalta otetusta kerrotaan heti.
  Ruutu ja nimet ovat pelin omat. Uusi napin painallus sulkee sen, eikä fanfaaria soiteta. Ennen Draygonia ei tule
  uutta, joten ei viestiäkään.
- Pomohuoneiden esineet on merkitty kerätyiksi, jottei niistä saa lisää energiaa tai ammuksia. Spore Spawnin huoneen vihreä ovi on
  sininen, koska superohjuksia ei siellä vielä ole. Pomohuoneiden siniset ovet aukeavat vasta voiton jälkeen.
  Bomb Torizon ovi sulkeutuu heti: alkuperäisen viiveen aikana Samus ehtisi palata oviaukkoon ja jäisi oven sisään.
- Crocomiren happoaltaissa on askelmat (`BR_CrocomirenAskelmat`), jotta niistä pääsee tavallisella hypyllä ilman Hi-Jumpia.
  Vasemmalle ovelle pääsee samoin, mutta kattoluukkuun tarvitaan Hi-Jump tai seinähyppy. Happo vahingoittaa tarkoituksella myös
  voiton jälkeen ja voi tappaa.
- Boss rushissa kamera tasataan ennen oven siirtymää myös sivusuunnassa (`BR_TasaaKamera`). Peli tasaa sen vain oven suuntaan nähden
  poikittain, ja modin ovet ovat sivuovia, mutta Crocomiren kattoluukusta poistutaan ylös kamera kesken ruudun. Ilman tasausta
  taustan siirtymä jäi vinoon ja kaikki seuraavat huoneet piirtyivät väärin, erityisesti kun ovea tai lohkoa ammuttiin.
- Golden Torizon A+B+X+Y-huijaus ei toimi boss rushissa.
- Mother Brain: kuoleman jälkeen ovi räjähtää auki ilman itsetuhoa, kelloa ja pakotapahtumaa.
- Mother Brainin toisen vaiheen lopun sateenkaarisäde jättää Samukselle yhden energian. Se vie noin 300 energiaa, eikä sitä voi
  väistää. Automaattiset varatankit laukeavat silti kuten alkuperäisessä. Muut iskut tappavat, ja tavallisessa pelissä myös säde.
  Säde toistuu niin kauan kuin energiaa on sen jälkeen vähintään 400: täysillä tankeilla neljä kertaa. Tämä on tarkoituksellista.
- Jos automaattisten varatankkien pitäisi laueta, kun kuva himmenee taukoon tai kirkastuu siitä, boss rushissa tankeista siirtyy
  yksi energia ja ne laukeavat vasta tauon jälkeen seuraavasta osumasta. Alkuperäisessä pelissä kuva jää silloin himmeäksi tai
  mustaksi, tai peli jumittuu.
- Mother Brainin huoneen Rinkat pudottavat ohjuksia, kun niitä on alle 20 eikä lasi ole vielä rikki. Lasi ja zebetiitit hajoavat vain
  ohjuksilla, ja alkuperäisessä huoneessa mikään ei pudota niitä. Joskus Rinka pudottaa energiaa. Sekin on tarkoituksellista, myös
  HARD-tilassa.
- Testit ampuvat pomon kuoliaaksi, kun sen kunto on pudotettu yhteen (`testit/kierros.py`). Oikeat taistelut testaa pelaaja.

### Devmode

Piilotettu lista, josta voi kokeilla yhtä pomoa kerrallaan (`src/devmode.asm`). Siitä ei kerrota README:ssä.

- **Avaaminen:** asetusvalikossa (OPTION MODE) L ja R pohjassa, sitten X.
- **Lista:** A tai Start aloittaa taistelun tai vaihtaa kytkimen. Vasen ja oikea vaihtavat palstaa tai kytkintä. B poistuu.
- **SHADOW SAMUS** on Varjo-Samus Mother Brainin varusteilla. Myös listalta saatu voitto avaa mustan puvun.
- **Varusteet** ovat kuten kierroksella siinä kohdassa, energia ja ammukset täynnä. Mikään kyky ei puutu.
- **Paluu listaan:** voitosta noin 2,5 sekunnin päästä, kuolemasta Game Overin sijaan ja tauolta painamalla Select. Kohdistin on
  samassa pomossa, ja kytkimet säilyvät, joten uusi yritys on yksi painallus. Kuolemasta uuteen taisteluun menee noin viisi
  sekuntia: kuoleman animaatio ohitetaan, lista on taistelun jälkeen hiljaa eikä saman pomon musiikkia ladata uudestaan. Mother
  Brainin taistelu alkaa kuitenkin aina samalla musiikilla kuin kierroksella, koska peli jumittuisi muuten lasin hajotessa.
- **INVINCIBLE:** osumat vievät energiaa, mutta loppunut energia täyttyy. **INFINITE AMMO:** ammukset pysyvät täynnä.
- **SHOW BOSS HEALTH:** pomon kunto on HUDissa kellon yläpuolella. Crocomirella ei ole kuntoa: luku on matka sillalle pikseleinä.
  Vaikeutettuna luurangolla ja päällä on kunto, ja se näkyy.
- **START IN RAGE:** pomon kunto on alusta asti noin neljännes. Crocomire aloittaa läheltä siltaa, ja vaikeutettuna
  suoraan luurangosta, joka tulee seinän läpi, kun Samus menee vasemmalle. Mother Brainin lasi on rikki,
  zebetiitit ovat poissa ja jokainen vaihe alkaa vähällä kunnolla. HARDissa kunto putoaa pomon oman
  raivorajan alle, kun taistelu alkaa.
- `Dev_Tila` on 1 vain taistelun ajan, ja asetusvalikon avaaminen nollaa sen. Taistelun jälkeen listalta pääsee vain alkuruutuun
  pelin uudelleenkäynnistyksen kautta. Siksi mitään ei jää päälle tavalliseen peliin tai kierrokseen. Kytkimet nollautuvat silloin.
- V2 liittyy devmodeen tiedoston lohkosta "Liitoskohta vaikeutetuille pomoille": rivi DIFFICULTY ja raivovaiheen rajat. Lisäksi
  `Dev_PomonKunto` tuntee Golden Torizon kaksi pomoa.

## Vaiheet

| Vaihe | Sisältö | Valmis, kun |
|---|---|---|
| 1. Pohja (tehty) | Rakennusskripti, BPS ja automaattitesti snes9x-ytimellä | Tyhjä modi rakentuu ja peli käynnistyy testissä |
| 2. Pienin versio (tehty) | Uusi peli → Kraid → väliaikainen halli → Phantoon | **Pelaat kaksi pomoa peräkkäin** |
| 3. Kaikki pomot (tehty) | Kymmenen pomoa, kyvyt, kuolema | **Kierros on pelattavissa alusta loppuun** |
| 4. Huoneet (pelissä) | Neljä uutta huonetta ja muuttuva halli | **Arvioit tunnelman** |
| 5. Viimeistely (tehty) | Valikko, kello, tulokset, hallin valinta, tasapaino | V1 on valmis ja patch julkaistu |

Lihavoidut kohdat ovat käyttäjän testejä. Jokaisessa vaiheessa testataan automaattisesti, että peli käynnistyy, ovet vievät oikeaan paikkaan, kyvyt ovat oikein, energia ja ammukset säilyvät pomojen välillä ja tavallinen peli toimii yhä.

## Riskit

- **Tasapaino:** energiaa ja ammuksia saa vain taistelun aikaisista pudotuksista ja hallin valinnasta, ja osa kyvyistä puuttuu satunnaisesti. Kymmenen
  pomon kierros voi siis olla liian vaikea tai liian helppo. Selviää vain pelaamalla.

## V2: vaikeutetut pomot

Valikossa on kytkin NORMAL / HARD (rivi BOSS RUSH). Linjaukset:

- Vaikeus on "hyvin vaikea", eli se on tehty Super Metroidin osaajille.
- Pomolla on yksi selvä uusi idea ja yksi uusi asia raivovaiheessa. Muuten taistelu on kuten NORMALissa (käyttäjän päätös
  27.12.2026). Crocomirella, Ridleyllä ja Mother Brainilla uutta on enemmän. Ei pelkkää lisäkestoa.
- Jokaisella hyökkäyksellä on ennakkomerkki.
- Kauhu lisääntyy vaikeammissa pomoissa. Keinot ovat yhä valo, hiljaisuus, ääni ja odotus, ei veri.
- Vaikeutettu versio on jokaisesta pomosta. Pimeys säilyy kaikilla. Useimmilla on enemmän kuntoa ja kovempi vahinko.
- Crocomiren taistelu jatkuu sulamisen jälkeen luurankoa vastaan.
- HARD-tilassa valintahalli on jokaisen pomon jälkeen, paitsi Kraidin. Täydennykset ovat pienemmät kuin tavallisella kierroksella:
  750 energiaa, 50 ohjusta ja 25 superohjusta.
- Pomoja ei lievennetä ilman käyttäjän päätöstä. Spore Spawnin osuman vahinko laskettiin 72:sta 48:aan, samaksi kuin Bomb
  Torizolla, ja kunto 1800:sta 1200:aan (käyttäjän päätökset 27.12.2026).
- Käyttäjä hyväksyi HARDin 27.12.2026, ja se on päähaarassa.

Grafiikkamuisti rajoittaa uusien spritejen kokoa.

| # | Pomo | Uudet hyökkäykset | Raivovaihe | Areena |
|---|---|---|---|---|
| 1 | Bomb Torizo | Hyppää kattoon, kiipeää siellä ja tiputtaa pommeja. Muuten kuten NORMALissa | Pudottautuu päälle ja juoksee päin | Ei muutosta |
| 2 | Spore Spawn | Myrkkypilvi leviää kuoren sisältä, kun kuori on auki | Itiöt hakeutuvat Samukseen | Pilvi täyttää lopulta koko huoneen |
| 3 | Kraid | Ei uusia: liikkeet ja kynnet kuten NORMALissa | Karjunta pudottaa kiviä | Tasanteet hajoavat Samuksen painosta ja palaavat 2,5 sekunnissa |
| 4 | Crocomire | Rynnäkkö vie takaisin työnnettyä matkaa, pomppivat tulipallot | Kaksi sylkyä peräkkäin | Ei muutosta (käyttäjän päätös 27.12.2026: mureneva lattia poistettiin) |
| 5 | Phantoon | Kolme samannäköistä haamua, joista yksi on oikea | Liekkiaallot ilman taukoa | Huone on musta, kun pomo on piilossa |
| 6 | Botwoon | Ei uusia: ui rei'issä ja sylkee kuten NORMALissa | Ei palaa reikiin, vaan pyörii renkaana ja sylkee energiapalloja joka suuntaan | Pimeys, kun pomo on piilossa |
| 7 | Draygon | Ei uusia: liikkeet, kunto ja vahinko kuten NORMALissa | Neljä pientä Draygonia | Sähköjohto estää Grapple-voiton tykeillä, pimeys |
| 8 | Golden Torizo | Bomb Torizo taistelee samassa huoneessa. Muuten kuten NORMALissa | Kun toinen kuolee, toinen nopeutuu | Ei muutosta |
| 9 | Ridley | Tulisade ylhäältä, häntähyppely koko huoneen yli | Tuli jää palamaan lattialle | Laava nousee ajoittain |
| 10 | Mother Brain | Renkaat kiertävät päätä ja lähtevät yksi kerrallaan, pyyhkäisevä säde, jonka voi väistää | Pommit ja renkaat yhtä aikaa | Lattia avautuu paikoin happoon |

### Crocomiren luuranko (käyttäjän idea 27.12.2026)

Tämä on vaikeutetun Crocomiren tärkein osa, taulukon ideoiden lisäksi.

- Kun pomo on sulanut ja Samus on poistumassa vasemmalta, luuranko tulee seinän läpi ja taistelu jatkuu. Se tulee myös silloin, kun
  pelaaja yrittää kattoluukusta.
- Ensin koko luuranko lyö ja ryntää. Kun se hajoaa, pää irtoaa, lentää ja pyörii.
- Pää ampuu tähdättyjä lasereita: se pysähtyy, silmä välähtää ja suora laser lähtee Samusta kohti. Pyörivää sädettä ei ole.
- Koko luuranko on heikko kohta, joten kuntoa on enemmän. Siihen tehoavat ohjukset, superohjukset ja ladattu säde.
- Luuranko näyttää sitä hajonneemmalta, mitä vähemmän kuntoa on jäljellä. Vaiheita on neljä, ja uusi alkaa aina, kun neljäsosa
  kunnosta on mennyt: ehjä, halkeamia, paloja puuttuu, vain rippeet. Vaiheen vaihtuessa luusta lentää siruja, jotka eivät satuta.
  Pää nousee valmiiksi haljenneena ja halkeilee lisää kahdesti. Osumakohdat ja iskujen ulottuvuus eivät muutu.
- Vasen ovi ja kattoluukku ovat lukossa, kunnes pää on tuhottu. Voitto ja kello siirtyvät samaan hetkeen.

### Toteutus

Kaikki pomot ovat tehty ja käyttäjän hyväksymiä. Bomb Torizon vahinko, kunto ja raivoraja ovat ensimmäisestä versiosta.

- **Bomb Torizo (käyttäjän idea 27.12.2026):** pomo kyyristyy ja huutaa, katosta varisee pölyä, ja pomo hyppää kattoon. Se kulkee siellä
  pää alaspäin seinältä seinälle, ja jokainen pommi näkyy hetken sen pään alla ennen putoamista. Neljä ohjusta tai sama
  vahinko säteellä pudottaa sen tainnoksiin, muuten se laskeutuu itse viiden sekunnin päästä. Pöly näyttää aina, mihin se
  pudottautuu. Raivo alkaa katosta, ja juoksun ali pääsee pallona. Kuva käännetään pelin omista spriteistä piirtovaiheessa.
- **Spore Spawn (käyttäjän idea 27.12.2026, vanhat vaikeutukset poistettiin):** kuori pysyy auki, kunnes ytimeen osuu ohjus tai ladattu
  laukaus. Sen ajan kuoren sisältä leviää pyöreä myrkkypilvi, joka täyttää huoneen noin 5,5 sekunnissa. Osuma sulkee kuoren, ja
  pilvi haihtuu alle kolmessa sekunnissa. Kun Samuksen keskikohta on pilvessä, energia laskee 15 sekunnissa. Huone himmenee
  varoitukseksi, kun kuori alkaa aueta. Muuten pomo liikkuu ja pudottaa itiöitä kuten NORMALissa. Kunto on 1200 ja raivon raja 500
  (käyttäjän päätökset 27.12.2026: ensin pilvi laskeutui katosta, vahinko oli 7 ja kunto 1800).
  Pilvi on HDMA:lla ohjattu ikkuna, jonka sisällä huoneen itiökerros vaihtuu myrkyn väriin, ja reunan möykyt ovat omaa piirrosta.
  Huoneessa on aikaa vain noin 40 juovaa ruutua kohti, joten ympyrä lasketaan viidessä osassa. Vahinko lasketaan näkyvästä
  ympyrästä.
- **Kytkin:** asetusvalikon rivillä BOSS RUSH vasen ja oikea vaihtavat NORMAL / HARD. Oletus on aina NORMAL. Valinta säilyy kuolemassa.
- **Tiedostot:** `src/v2.asm` ja kansio `src/v2/`. Kaikki säädöt ovat tiedostossa `src/v2/asetukset.asm`, ja
  ohje uuden pomon tekemiseen on `src/v2/LUEMINUT.md`. Koodi on käytössä vain, kun
  `BR_Vaikea` on 1, ja testit `test_v2_*` tarkistavat myös, ettei tavallinen taistelu muutu.
- **Vahinko:** pomon vahinko kerrotaan pomoittain. Yhdellä ruudulla lasketaan vain yksi osuma, koska alkuperäinen peli vähentäisi
  päällekkäisistä palloista jokaisen.
- **Valo:** paletit 2-7 lasketaan huoneen alussa taistelun ja raivon kirkkauteen. Pomo, Samus, ammukset ja HUD eivät himmene.
  Taustakerroksella piirretyn pomon ja vaarallisten lohkojen paletit merkitään muuttujaan `V2_Kirkkaat`, jotta nekään eivät himmene.
- **Kraid (käyttäjän uusi idea 27.12.2026, vanhat vaikeutukset poistettiin):** tasanne alkaa täristä heti, kun Samus seisoo sillä,
  hajoaa sekunnissa ja palaa 2,5 sekunnissa (käyttäjän pyyntö 27.12.2026, aiemmin kahdeksan). Tasanteet toimivat erikseen, joten molemmat voivat olla poissa. Ennen kuin
  Kraid kasvaa täyteen kokoonsa, ne ovat osa kattoa eivätkä hajoa. Tasanne ei palaa Samuksen eikä lentävän kynnen päälle. Tärinän
  kuva lasketaan pelin laatoista VRAMissa. Raivossa karjunta pudottaa neljä kiveä, ja pöly näyttää paikat 45 ruutua ennen. Kivet voi
  ampua. Kraid myös karjuu ja kävelee silloin tiheämmin. Ilman Hi-Jumpia tasanteelle pääsee seinähypyllä, ja suuhun osuu
  kummaltakin tasanteelta lyhyellä hypyllä. Täysikokoinen Kraid karjuu HARDissa myös itse kolmen sekunnin välein. NORMALissa suu
  aukeaa vasta sekunnin päästä osumasta päähän, ja siinä ajassa tasanne ehtisi hajota. Alkuperäisen pelin pikavoitto
  ensimmäisessä vaiheessa ei toimi.
- **Phantoon:** käyttäjä uusi vaikeutuksen 27.12.2026. Vanha versio (kiristyvä liekkikehä, ilmestyminen viereen, nopeammat liikkeet) on
  vain git-historiassa. Muuten taistelu on kuten NORMALissa, paitsi kunto, vahinko, pimeys ja raivon liekkiaallot.
  - **Haamut** tulevat syöksyn jälkeen ennen seuraavaa kierrosta, myös raivossa. Ne kirkastuvat pimeässä, kulkevat Samusta kohti ja
    ovat perillä 2-3 sekunnissa. Kaikki kolme satuttavat koskettaessa, ja ammukset menevät väärien läpi.
  - Haamut tulevat kolmiona Samuksen ympäriltä (käyttäjän pyyntö 28.12.2026): kaksi yläviistosta ja yksi suoraan alta lattian läpi.
    Kaikki kolme näkyvät alusta asti. Alhaalta tulevan päälaki kurkistaa lattiasta, noin 13 pikseliä: enempää ei voi näkyä, koska haamu
    koskettaisi jo seisovaa Samusta. Seinän puoleinen alkaa 12 pikselin päästä kuvan reunasta ja vastaavasti ylempää.
  - Vauhti lasketaan jäljellä olevasta matkasta ja ajasta, joten kaikki koskettavat 2,7-3,2 sekunnin kuluttua, vaikka toinen
    aloittaa lähempää. Jos Samus lähtee pois, haamu kiihtyy enintään samaan huippunopeuteen kuin muut.
  - Alhaalta tulevaan osuu täydellä hypyllä ja alas ampumalla vähintään puoli sekuntia ennen kosketusta, myös ilman Wavea, jos hyppy
    alkaa 2,4 sekunnin kuluessa haamujen lähdöstä. Matalalla hypyllä aikaa jää vain noin 0,2 sekuntia. Seisten siihen osuu
    heti Wave-säteellä tai superohjuksella, mutta ei tavallisella ohjuksella. Seinän puoleiseen osuu ampumalla
    suoraan ylös.
  - Haamut ovat 85 % Phantoonin koosta, samoin niiden osuma- ja kosketusalueet (käyttäjän pyyntö 28.12.2026). Pienennetty kuva
    lasketaan pelin aikana pimeässä ja menee videomuistin tyhjiin laattoihin, joten pomon omat laatat pysyvät ennallaan. Koko vaihtuu
    vain, kun pomo on musta, myös silloin kun se kuolee haamuna.
  - Osuma oikeaan tekee tavallisen vahingon, välähtää ja siirtää kaikki takaisin kauas. Myös tavallinen säde siirtää, vaikka se ei
    vahingoita: muuten haamuja ei voisi torjua ilman ohjuksia. Kosketus siirtää samoin. Kolmannen kerran jälkeen kierros jatkuu.
  - Yksi haamu on taustakerros ja kaksi on tehty spriteistä, koska taustakerroksia on vain yksi. Ne ovat pikselilleen samat. Oikea
    arvotaan erikseen, joten piirtotapa ei paljasta sitä. Taustakerros on aina yläviistosta tuleva, koska lattia peittäisi sen. Laatat luetaan videomuistista pelin aikana, joten patchissa ei ole pelin kuvia.
  - Pomon paletti 7 ei himmene huoneen mukana. Huone sammuu varoitukseksi ennen jokaista raivon liekkiaaltoa. Pomon häivytys
    lasketaan kahdessa osassa, koska alkuperäinen laskenta hidastaa peliä, kun liekkejä on paljon.
- **Draygon:** käyttäjä uusi vaikeutuksen kokonaan 27.12.2026. Vanha versio (syöksy alas, lima esteenä, limasade, korjautuvat tykit)
  on vain git-historiassa. Liikkeet, tykit, kunto ja vahinko ovat kuten NORMALissa.
  - **Sähköjohto** roikkuu pomon takapuolesta ja ylettyy aina lattiaan, jota pitkin laahaa neljä palaa ja pistoke. Loput johdosta on
    pomon sisällä ja tulee ulos, kun pomo nousee. Johto ei itse satuta.
  - **Grapple rikottuun tykkiin:** pomo ei ota vahinkoa, mutta se päästää Samuksen irti puolen sekunnin sähköiskun jälkeen. Isku vie
    Samukselta noin 45 energiaa (käyttäjän päätös 27.12.2026). NORMALissa pomo ottaa vahinkoa eikä päästä irti. Johto on tumma ja
    syttyy vilkkumaan iskun ajaksi.
  - **Pimeys:** alkutanssin alussa huone on musta neljä sekuntia ja sitten yhtä himmeä kuin raivossa. Tykit eivät ammu, kun huone on
    täysin musta.
  - **Raivo** alkaa puolesta kunnosta (3000). Silloin tulevat kerran neljä pientä Draygonia: kaksi syöksyy Samusta kohti
    välähdyksen jälkeen, ja kaksi ampuu yksittäisiä ammuksia. Ne voi tuhota millä aseella tahansa, eikä mikään jäädytä niitä. Ne
    katoavat, kun pomo kuolee.
  - **Juovan 34 laattaa:** kun ne loppuvat, SNES jättää pois Draygonin ja Samuksen osia eikä johtoa. Siksi lattialla makaava osa on
    lyhyt, ja pienen Draygonin alaosa kootaan ROMin laatoista yhdeksi kuvaksi, joka vie juovalta neljä laattaa eikä yhdeksää.
    Laatat palautetaan pomon kuollessa, koska hautaavat Evirit käyttävät niitä.
  - **Rajat:** johdon laatat ovat suun vaahdon neljän viimeisen kuvan paikalla, joten vaahto katoaa HARDissa hieman aiemmin.
  - **Hidastelu:** ruutu kulkee samaa kevyttä reittiä kuin Golden Torizon huoneessa (`V2_GT_Kehys`), ja hännän ja käsien spritet
    piirretään nopeammin tai jätetään laskematta, kun ne ovat kuvan ulkopuolella. Lopputulos on sama kuin pelin rutiineilla. Kun
    Samus ampuu ja kaikki pienet ovat elossa, hitaita ruutuja on raivossa säteellä 14 % (ennen kevennystä 31 %, NORMAL 10 %) ja
    superohjuksilla 8 % (24 %, NORMAL 3 %). Ennen raivoa niitä on enintään suunnilleen yhtä paljon kuin NORMALissa.
- **Ridley:** huone on musta ja hiljainen, kunnes silmät syttyvät ja pomo karjaisee. Noin joka toinen hyökkäys on uusi. Tulisateen
  ajaksi pomo katoaa ylös, jottei se ole helppo maali. Sade alkaa vain Samuksen ollessa
  alhaalla, ja jos Samus nousee pomon luo, sade keskeytyy ja pomo hyökkää. Sateessa
  katonrajaan syttyy kuusi liekkiä yhdeksään sarakkeeseen, ja kolmen sarakkeen aukko vaihtuu joka aallossa. Häntäloikka vie huoneen päästä
  päähän, ja sen lakipisteessä hännän ali mahtuu juoksemaan. Laava nousee 22 pikseliä, tasanteen yli, kun maa on ensin tärissyt 80 ruutua.
  Se ei nouse sateen eikä loikan aikana. Raivo alkaa vajaassa puolessa kunnosta sateella pimeässä. Kun kunto on
  nollassa, pomo käyttää vain pelin omia hyökkäyksiä, koska niiden laskuri aloittaa kuolinkohtauksen.
- **Golden Torizo (käyttäjän idea 27.12.2026):** Bomb Torizo istuu alakerrassa patsaana, ja pomot heräävät yhtä aikaa. Voitto kirjataan ja
  ovi aukeaa vasta, kun molemmat ovat kuolleet, kummassa järjestyksessä tahansa. Raivo alkaa ensimmäisen kuolemasta: valo sammuu
  hetkeksi, ja eloon jäänyt liikkuu ja hyökkää puolitoista kertaa niin nopeasti. Golden Torizo väistää ohjukset ja nappaa superohjuksen
  kuten NORMALissa. Bomb Torizo ei kiipeä kattoon, eikä sen vatsa tai pää hajoa, koska pomot jakavat samat laatat. Samasta syystä
  Golden Torizo munii vasta jäätyään yksin. Vain toinen hyökkää kerrallaan, ja vahingoittavia ammuksia on enintään neljä, jottei peli
  hidastu. Koko ruudun kulku on tässä huoneessa ja HARD-Draygonin huoneessa oma (`V2_GT_Kehys`): se tekee samat asiat kuin pelin rutiini, mutta ohittaa tyhjät
  paikat ja piirtää pomot nopeammin. Muiden huoneiden yhteisiin rutiineihin ei saa lisätä koukkuja, koska tavallinen pelikin on
  hidastumisen rajalla. Testi vertaa koko työmuistia ja spritejä pelin omiin rutiineihin. Hitaita ruutuja on ammuttaessa säteellä
  11 % (NORMAL 18 %), ladatulla säteellä 2 % (7 %), ohjuksilla 4 % (10 %) ja superohjuksilla 2 % (4 %). Jos 128 spritepaikkaa ei riitä,
  pomosta jää osa piirtämättä ruudun ajaksi.
  SHOW BOSS HEALTH näyttää sen pomon kunnon, johon viimeksi osui. START IN RAGE aloittaa niin, että Bomb Torizo on jo kuollut. Bomb Torizolla on 6000 kuntoa (käyttäjän päätös 27.12.2026). Botti, joka kokeilee siirtoja etukäteen, voitti sillä 12
  taistelua 12:sta. Täysillä varoilla energiaa kului Plasman kanssa 60-361 ja ilman sitä 310-645, superohjuksia 13-23 ja 20-30.
  Raskain oli taistelu ilman Plasmaa ja superohjuksia: 1033 energiaa ja kolme minuuttia. Ihmiseltä kuluu enemmän.
- **Crocomire:** luuranko on koottu pelin omista osista (käsi, pää, selkä, kylkiluut, häntä), joten asennot ovat omia mutta
  kuvat pelin. Pään laatat käännetään 90 astetta pelin aikana, ja pää piirretään suoraan spriteiksi, joten patchissa ei ole
  pelin grafiikkaa. Areena on X = $200-$400, ja oikea reuna on suljettu näkymättömällä seinällä. Yläiskun väistää kyykyssä ja
  alaiskun hyppäämällä kaikilta etäisyyksiltä ilman Hi-Jumpia. Tehoava osuma väläyttää koko luurangon valkoisena: osien paletit
  on kirjoitettu kiinteästi, joten ne vaihdetaan valmiista spriteistä (`V2_CR_Valahdys`). Laserin suunta lukittuu 22 ruutua
  ennen laukausta: juoksu pään ali tai hyppy riittää. Pään syöksyn kohde lukittuu 14 ruutua ennen lähtöä, ja sen väistää
  juoksemalla poispäin. Hajoava luuranko jättää tarvikkeita, mutta kuollut pää ei pudota mitään. Isku alkaa vasta, kun luuranko
  näkyy kuvassa: muuten se kävelee lähemmäs, koska Samuksen kääntyessä kamera jää paikalleen. Ryntäys ei yllä oikeaan nurkkaan,
  joten sinne asti ehtinyt ryntäys jatkuu varoitetulla iskulla. Alkutaistelu on jo alkuperäisenä nopeuden rajoilla, joten
  vaikeutettuna pomon palettia ei kopioida turhaan joka ruudulla.
  Halkeamat ovat omaa piirrosta (viivoja ja monikulmioita tiedostossa `tyokalut/luuranko.py`). Rakennus tekee niistä laattakohtaiset
  maskit, ja peli yhdistää maskin ROMin laattaan enintään kolme laattaa ruudussa. Vaihe vaihtuu 14-27 ruudussa ilman viivettä.
- **Botwoon** (käyttäjän uusi idea 27.12.2026, vanhat vaikeutukset poistettiin): ennen raivoa taistelu on kuten NORMALissa,
  mutta huone on musta, kun pomo on piilossa. Raivo alkaa piilosta, eikä pomo sen jälkeen palaa reikiin. Se kiertelee ylhäällä
  ja ui sitten renkaaksi, jonka paikka arvotaan joka kerralla: huoneen keskellä tai Samuksen ympärillä. Kuplat näyttävät renkaan
  50 ruutua ennen kuin pomo lähtee sitä kohti, eikä rengas enää seuraa Samusta. Vartalo on vajaa puolet renkaasta, joten ulos
  pääsee juoksemalla jommallekummalle puolelle. Molemmat puolet ovat kiinni kerralla enintään noin 10 ruutua, ilman Gravity
  Suitia noin 20. Lattialla seisovan Samuksen ympärillä renkaan alaosa kulkee lattian sisässä. Suu aukeaa ennen kahdeksan pallon
  sylkyä, ja suunnat kiertyvät joka kerralla. Vartalo vie 13 ammuspaikkaa 18:sta, joten pallot ovat omia eivätkä pelin ammuksia.
- **Hallin valinta:** vaikeutetuilla pomoilla valintahalli on pomojen 1, 2, 4, 5, 6, 7, 8 ja 9 jälkeen (`BR_Valintahallit`).
  Tavallisella kierroksella se on yhä pomojen 2, 4, 6 ja 8 jälkeen. Jalustat ja arvonta ovat samat. Täydennykset ovat pienemmät
  kuin NORMALissa: 750 energiaa tai 50 ohjusta ja 25 superohjusta (kahdessa ensimmäisessä hallissa 100 ohjusta). Jos mikään kyky
  ei puutu, tarjolla on yksi pomon 8 kyvyistä etuajassa. Jos Samuksella on jo nekin, jalustoja on vain kaksi: energia ja ammukset.
  Bomb Torizon jälkeen mitään ei vielä puutu, ja tarjolla on Hi-Jump tai Spazer etuajassa (käyttäjän päätös 27.12.2026). Jos sen
  ottaa, toinen niistä puuttuu Spore Spawnin jälkeen ja on silloin tarjolla. Ridleyn jälkeen valinta on hallissa, ja viimeinen
  käytävä pysyy tyhjänä ja pimenevänä.
- **Mother Brain:** lasissa huone on hämärä ja sammuu hetkeksi osumasta, ja pomo nousee lattiasta pimeässä. Toisessa vaiheessa kahden
  alkuperäisen hyökkäyksen jälkeen (raivossa yhden) tulevat vuorotellen kiertävät renkaat ja pyyhkäisevä säde. Kuusi rengasta kiertää
  päätä pimeässä ja lähtee sitten 0,4 sekunnin välein samasta kohdasta kohti Samusta. Suunta lukittuu lähtiessä. Kiertävät renkaat
  korvasivat rengasviuhkan (käyttäjän päätös 27.12.2026). Ne ovat kiertäessään pieniä ja kasvavat lennossa: kuusi isoa rengasta
  hidasti peliä, kun Samus ampui. Säde lähtee siltä puolelta, jolla Samus on, ja toinen puoli on turvassa. Lattian happo on vain kuva
  ja vahinko: lohkot pysyvät kiinteinä, eikä aukkoa tule säteen aikana. Kuva on sama liikkuva happo, joka nousee lattiasta
  lasivaiheessa, ja sen pinta on juuri lattian alapuolella (käyttäjän toive 27.12.2026). Kolmannessa vaiheessa uutta ovat vain renkaat. Kun toisen vaiheen
  kunto on kerran loppunut, sen uhat eivät palaa, vaikka peli käyttää samaa muotoa vielä vauvametroidin aikana.
- **Rajat:** ammuspaikkoja on 18, ja pomon pudottamat tavarat vievät samoja. Siksi osa pomoista jättää uuden ammuksen väliin, kun
  niitä on jo paljon. Spore Spawnin varsi ja itiöpesät vievät 8 paikkaa.

## V3: Training Grounds

Harjoittelutila, jossa opetellaan wall jumpia, bomb jumpia ja muita osaajien tekniikoita. Käyttäjän päätökset 27.12.2026.
Käyttäjä pyysi 27.12.2026 toteuttamaan koko suunnitelman: seuraava vaihe alkaa odottamatta käyttäjän kokeilua.

### Miten se toimii

- **Valikko:** OPTION MODE -ruudussa on näkyvä rivi TRAINING GROUNDS. Siitä avautuu lista, jossa on tekniikat ja niiden tasot.
  Kaikki ovat auki alusta asti. Listassa näkyvät suoritetut tasot ja ennätykset, ja kun kaikki on suoritettu, otsikko vaihtaa väriä.
- **Tasot:** jokainen on oma huoneensa.

| Taso | Sisältö | Vaarat | Ennätys |
|---|---|---|---|
| 1 Vapaa | Tekniikkaa toistetaan rauhassa, ei maalia | Ei | Eniten onnistumisia peräkkäin |
| 2 Helppo | Yksi onnistuminen riittää, väljä ajoitus | Ei | Aika |
| 3 Normaali | Monta peräkkäin | Ei | Aika |
| 4 Vaikea | Tarkka ajoitus tai ahdas paikka | On | Aika |
| 5 Hyvin vaikea | Oma tekniikka pääosassa ja 1–2 muuta taitoa | On | Aika |

- **Epäonnistuminen:** Samus kävelee takaisin alkuun. Jokaisesta kohdasta on päästävä takaisin ilman tekniikkaa, jota huone opettaa.
- **Vaarat:** tasoilla 4 ja 5 on piikkejä tai laavaa. Kuolema palauttaa heti saman huoneen alkuun, ilman Game Overia. Muilla tasoilla
  Samus ei voi kuolla.
- **Lähtöviiva:** sen ylittäminen aloittaa uuden yrityksen: kello nollautuu, energia ja ammukset palautuvat huoneen alkuarvoihin ja
  portit ja lohkot palaavat paikoilleen.
- **Maali:** tulos ja mahdollinen ennätys näkyvät ruudulla, ja ovi vie seuraavalle tasolle. Listaan pääsee tauolta Selectillä.
- **Tasojen väliset ovet** (käyttäjän päätökset 27.12.2026): saman tekniikan tasot 1–5 ovat peräkkäin, ja niiden välillä on ovet
  molempiin suuntiin. Eri tekniikoita ei yhdistetä.
  - Eteenpäin pääsee vain maalin kautta. Tasolla 1 ei ole maalia, joten sen ovi on vapaasti käytettävissä. Tason 5 maaliovi vie listaan.
  - Taaksepäin pääsee aina, ja Samus tulee edellisen tason maaliovelle. Kello ei käynnisty ennen lähtöviivaa.
  - Maaliovelta pääsee alkuun ilman tekniikkaa. Esteet ovat auki, ja laava ja piikit on tarvittaessa peitetty, kunnes lähtöviiva
    ylitetään. Sama reitti aukeaa, kun maali on saavutettu.
  - Yhden seinän wall jumpin, gate glitchin, X-Ray climbin ja charge-hyökkäysten tasolla 1 ovi on vasemmalla alun vieressä, koska
    oikealle ei pääsisi ilman tekniikkaa tai maalitaulu olisi oven paikalla.
- **Listalta pois:** B vie aina OPTION MODE -ruutuun, myös harjoituksen jälkeen, joten harjoittelusta pääsee suoraan boss rushiin
  (käyttäjän päätös 27.12.2026). Peli käynnistyy silloin pimeässä uudestaan ja valitsee saman tallennuspaikan (`src/tg/paluu.asm`).
  Testi `test_tg_paluu` vertaa työmuistia, tallennusta, musiikkia ja kuvaa samaan aloitukseen ilman harjoitusta. Devmoden lista
  käynnistää pelin yhä alusta.
- **Tunnelma:** rauhallinen Chozojen koulu, sama tyyli kaikissa huoneissa ja hiljainen musiikki. Seinät ja lattiat erottuvat selvästi.
- Pelin tekstit ovat englanniksi kuten muuallakin modissa.

### Opetus ja apuvälineet

- **Ohje:** lyhyt teksti ja napit, kun huone alkaa. Napit näytetään pelaajan omien näppäinasetusten mukaan.
- **Mallisuoritus:** peli pelaa huoneen itse, ja painallukset näkyvät ruudulla. Claude tekee painallukset ruudun tarkkuudella.
  Käynnistetään tauolta. Ei laske ennätykseen, ja sen jälkeen Samus on taas alussa.
- **Ajoituspalkki:** yrityksen jälkeen merkki näyttää, osuiko painallus ennen oikeaa hetkeä, siihen vai sen jälkeen.
- **Napit ruudulla:** omat painallukset näkyvät HUDissa koko ajan. Kytkin.
- **Hidastus:** peli kulkee puolella nopeudella. Kytkin. Ennätys ei tallennu.
- **Omat varusteet:** oletuksena huone antaa sopivat varusteet, ja ne voi vaihtaa listalta. Omilla varusteilla aika näkyy, mutta
  ennätys ei tallennu.

### Tekniikat ja huoneet

Julkaistaan kolmessa erässä. Huoneiden sisältö on ehdotus, joka tarkentuu pelaamalla.

| Erä | Tekniikka | 2 Helppo | 3 Normaali | 4 Vaikea | 5 Hyvin vaikea |
|---|---|---|---|---|---|
| 1 | Wall jump | Kapea kuilu, kaksi hyppyä | Korkea kuilu | Leveä kuilu, piikkejä seinissä | Mockball raosta, wall jump ylös, shinespark maaliin |
| 1 | Bomb jump | Matala nousu | Korkea nousu | Pitkä nousu piikkien välissä | Mockball sisään, bomb jump, wall jump ulos |
| 1 | Mockball | Pitkä vauhti, yksi rako | Lyhyt vauhti | Kaksi rakoa, laava välissä | Mockball rakoon ja suoraan wall jump -kuiluun |
| 1 | Shinespark | Suoraan ylös | Sivulle ja vinoon | Lataus ajoissa ahtaaseen aukkoon | Lataus, mockball raosta, shinespark ennen kuin lataus loppuu |
| 2 | Short charge | Vähän tavallista lyhyempi rata | Puolikas rata | Hyvin lyhyt rata | Short charge, wall jump ja shinespark |
| 2 | Yhden seinän wall jump | Kaksi samasta seinästä | Neljä | Pitkä seinä laavan yllä | Yhden seinän nousu laavan yltä ja mockball ylhäällä |
| 2 | Vino bomb jump | Kapean raon yli | Leveän raon yli | Laavan yli tasanteelle | Vino bomb jump, bomb jump ylös ja wall jump |
| 2 | Spring Ball -hyppy | Matala reuna | Korkea reuna | Laavan yli ahtaaseen aukkoon | Wall jump ja siitä Spring Ball -hyppy |
| 3 | Gate glitch | Sininen portti | Vihreä portti | Vihreä portti piikkien takana | Sininen portti ja heti perään vihreä piikkien takana |
| 3 | X-Ray climb | Muutama askel | Yksi ruutu ylös | Kaksi ruutua ylös | Nousu, ja ylhäältä wall jump ulos |
| 3 | Crystal Flash | Huone antaa oikean tilanteen | Lohkoihin kuluu ammuksia, ja loput on säästettävä | Piikeistä yksi osuma, ja täysi energia vie seuraavien yli | Lohkot, osuma piikeistä ja Crystal Flash kapealla pylväällä |
| 3 | Charge-hyökkäykset | Yksi ase, yksi kohde | Kaikki neljä asetta | Kohteet piikkien takana | Hyökkäys kesken wall jump -nousun |

### Laajennus: 16 uutta tekniikkaa

Käyttäjän päätökset 27.12.2026. Toteutettu ja julkaistu versioissa 3.1.0–3.4.0 (päähaarassa).

| Erä | Tekniikat |
|---|---|
| A | Crouch jump ja down-grab, mid-air morph, damage boost, gravity jump, double bomb jump, speedball |
| B | Jatkuva wall jump, jatkuva vino bomb jump, ceiling bomb jump, moonfall, grapple jump, Kraid quick kill |
| C | Temporary blue, spike suit, crystal spark, murder beam ja X-Ray climbin jatkoksi ice clip |

- Alkuperäisillä neljällä sivulla on 28 tekniikkariviä (ceiling bomb jump tuli listalle versiossa 4.1.0, ja lisäksi mukana ovat
  lopputasot ja speedrunien sivut). Ice clip ei saa omaa riviä, vaan se on X-Ray climbin tasot 6 ja 7. Kago jäi tästä pois ja tehtiin myöhemmin.
- Tasoja on viisi, paitsi crystal sparkissa ja ceiling bomb jumpissa kolme sekä murder beamissa ja spike suitissa neljä.
- **Lista** on jaettu aiheittain sivuille: perussivut ovat JUMPS, BALL, SPEED ja TRICKS, ja speedrunien temput ovat omilla sivuillaan
  (alla, "Tila ja tallennus"). L ja R vaihtavat sivua, ja lista näyttää sivun numeron. X-Ray climbin rivillä lukee, että
  tasoja on lisää. Kun kohdistin on tasolla 6 tai yli, numerorivi alkaa kuudesta ja muiden rivien tankit ovat piilossa.
- **Ennätykset:** vanhat 12 tekniikkaa pysyvät samassa lohkossa ja muodossa ($70:1400), ja seuraavat 24 ovat lohkossa 2 ($70:1480).
  Speedrun-laajennuksessa lisättiin lohko 3 ($70:1580-187F), jolloin tilaa on yhteensä 112 tekniikalle.
- **Huoneen tila** tehdään latauksessa RAMiin ($7E:1ADD), ja otsikko on yhteinen samankokoisille huoneille: pankissa $8F ei ole tilaa
  yli sadan huoneen omille tiloille. Huoneen PLM:t ja paluureitin laatat ovat laajennetussa osassa (`ROM_TG_Tiedot`): huoneen setup
  luo PLM:t rivi kerrallaan pelin oman piirtopuskurin kautta, ja paluureitin laatat ovat piirron ajan pinossa. Uusi huone vie pankista
  $8F tilaa vain, jos sen koko on uusi (13 tavua).
- **Vesi:** pelin omaa vettä ei voi piirtää, koska harjoitusten tekstit ovat samalla kerroksella. Vedestä on fysiikka ja sininen sävy.
- **Crouch jump:** jokainen reuna on 8 laattaa korkea, joten tavallinen hyppy tai pelkkä kyykkyhyppy ei riitä. Tasoilla 2–5 maalin edessä
  on pylväs, joka aukeaa vasta, kun kaikille reunoille on noustu crouch jumpilla: muuten yksi seinähyppy riittäisi.
- **Double bomb jump** on sama liike kuin bomb jump, mutta tiukemmalla rytmillä. Käyttäjä päätti pitää sen omana rivinään: maalin portti
  aukeaa, kun kaksi peräkkäistä nousua nostaa kaksi laattaa (ikkuna 14 ruutua).
- **Mid-air morph:** raon suu on kahden laatan ja itse rako laatan korkuinen, joten siihen mahtuu vain pallona. Raot ovat 4–7 laatan
  korkeudella. Tason 4 rakojen edessä on laavakuoppa, ja tasolla 5 ensimmäiseen rakoon noustaan wall jump -kuilua.
- **Temporary blue** (mitattu pelissä): alas täydessä vauhdissa tähtäysnappi pohjassa (viive enintään 4 ruutua), ja hyppy vasta, kun
  välähdys on loppunut (noin 180 ruutua). Ketjuhypyssä pallo avataan tähtäysnapin kanssa 1–8 ruutua ennen lattiaa tai pompun aikana.
  Pylväs aukeaa vain sinisistä kyykkyhypyistä, koska muuten tavallinen juoksuhyppy rikkoisi lohkot. Tasot: vapaa, yksi hyppy, yksi
  ketjuhyppy, kolme ketjuhyppyä piikkien yli, ja lyhyt rata, jolla tarvitaan myös short charge ja wall jump.
  Tasoilla 2 ja 3 vaalea lattia näyttää kyykyn paikan. Taso 2: 27 ruutua. Taso 3: 16 ruutua, joista viimeiset 9 yhdellä
  ketjuhypyllä ja aiemmat kahdella. Niillä kerran avattu pylväs pysyy auki, joten rikotuista lohkoista voi nousta tavallisella hypyllä.
- **Murder beam** tarvitsee Spazerin ja Plasman yhtä aikaa. Muualla harjoittelussa se on yhä estetty. Säde on pelissä näkymätön, joten osuman näkee
  maalitauluista. Taso 1: kaikki säteet valmiina ja kohteet ympärillä. Taso 2: Plasma kytketään itse tauolla (kohdistin saappaisiin,
  sitten vasen ja A samalla ruudulla). Taso 3: kolme kohdeparia, joihin osuu vain niiden puolivälistä. Taso 4 (käyttäjän pyyntö
  28.12.2026): oikea taistelu seisovaa Mother Brainia vastaan, NORMAL-kunto ja -vahinko, energiaa 499. Kello alkaa, kun hän alkaa
  nousta, ja pysähtyy, kun hänet on lannistettu ennen sateenkaarisädettä. Voitosta palataan listaan. Vain murder beam vie kuntoa.
  Tässä huoneessa säde osuu vain kapeana pystysuorana kaistana, kuten boss rushissa: laukaus on ammuttava pään alta. Osuma vie 200
  noin 17 ruudun välein niin kauan kuin pää on kohdalla, joten 18000 vaatii 90 osumaa. Mallisuoritus kestää 38 sekuntia.
- **Spike suit** (mitattu oikealla piikillä): Samus osuu piikkiin pallona ja ladattuna. Pallo avataan osuman jälkeen ruudulla 2 tai 3,
  ja hyppynappi painetaan täsmälleen ruudulla 10, kun tönäisy loppuu. Samus jää sparkin lähtöasentoon. Kun latauksen väri on ehtinyt
  sammua, lento lähtee mutta spark jää talteen, ja seuraava lähtee ilman latausta. Tasolla 1 harjoitellaan ajoitus ilman latausta, tasoilla 2 ja 3 spark
  avaa maalin esteen, ja tasolla 4 talteen saatu spark on käytettävä kuilussa ylöspäin (piikit estävät seinähypyt).
- **Crystal spark** (mitattu pelissä): Crystal Flash alkaa sparkin lähtöasennosta, ja vauhti jää päälle (blue suit). Power bombin on oltava
  tarkalleen Samuksen kohdalla ja 22 pikseliä lattian yläpuolella, joten se lasketaan hypystä. Tasolla 1 lataus tulee itsestään,
  tasolla 2 se tehdään itse, ja tasolla 3 puku viedään tasanteita pitkin lohkoseinien läpi kävellen, koska juoksu vie sen. Tasoilla 1 ja 2 korkeus saa heittää kolme
  pikseliä: pommi siirtyy oikeaan kohtaan, ja peli kertoo sen. Huoneella tarkkaa korkeutta ei saa: lohkon päältä pommi jää 23 pikseliin.
- **Ice clip** (X-Ray climbin tasot 6 ja 7): jäätynyt Ripper on seinän kolossa 1–3 pikseliä pinnan takana ja päästää Samuksen seinän
  sisään, ja siitä alkaa X-Ray climb. Tasolla 6 se on valmiiksi jäässä, tasolla 7 pelaaja jäädyttää sen liikkeestä.
- **Bomb spread** (4 tasoa): ampumisnappi pohjassa ja alas pallona heittää viisi pommia. Pito valitsee korkeuden: tasolla 2 taulut ovat
  lattialla, tasolla 3 korkealla (täysi pito noin 3 sekuntia), ja tasolla 4 on kolmen heiton sarja.
- **Hero shot** (4 tasoa): ammus katoaa yli 64 pikselin päässä kuvasta, joten Samus juoksee sen perässä. Paikaltaan se kantaa noin 240
  pikseliä, juosten 430 ja Speed Boosterilla yli 560. Tasolla 4 ammutaan alas kuilussa. Viides taso olisi vain pidempi rata.
- **Pseudo screw attack** (4 tasoa): täyteen ladattu säde voltissa vie viholliselta 200 eikä satuta Samusta, ja osuma kuluttaa latauksen.
  Pelin Ripper ei välitä siitä, joten huoneissa on Ripperin oma versio (`EnemyHeaders_LatausRipper`), johon laukaukset eivät tehoa.
- **Blue suit** (4 tasoa, mitattu pelissä): peli nollaa sinisen tilan vain, kun juoksun lippu on päällä. Ilman lippua kävely, käännökset, hypyt,
  kyykky ja pallo säilyttävät puvun, ja yksikin ruutu juoksunappia ja suuntaa maassa vie sen. Voltissa juoksunappi ei vie, mutta sen on
  oltava irti ennen laskeutumista. Kyykky lataa aina täyden shinesparkin, ja lento käyttää puvun. Tasoilla 1–3 puvun saa vaalealta
  lattialta. Taso 2 vie lohkoseinien, askelman ja kuopan yli, tasolla 3 puku tappaa Zoomerit ja lopuksi kyykky ja lento vievät katon läpi,
  ja tasolla 4 puku tehdään itse crystal sparkilla ja viedään laavan yli. Pylvään avaa vain puku tai siitä lähtenyt lento.
- **Flash suit** (4 tasoa, mitattu pelissä): Crystal Flash keskeytetään hissillä painamalla alas räjähdyksen viimeisellä ruudulla
  (L, R ja ampuminen pohjassa, power bomb seisovan Samuksen korkeudella). `SpecialSamusPaletteType = 7` jää kierrättämään
  `SpecialPaletteTimer`-ajastinta, joten seuraava hyppy suoraan ylös laukaisee shinesparkin missä vain ilman latausta. Juoksu, voltti ja
  pallo säilyttävät puvun. Tasoilla 1–2 spark annetaan vaalealta lattialta, tasolla 3 hissin ajoitus ja pommin korkeus saavat heittää, ja
  tasolla 4 hissi on pelin oma yhden ruudun ikkunalla ja spark kannetaan laavakuoppien yli kuiluun.
- **Slope spark** (3 tasoa, mitattu pelissä): Samus kävelee ladattuna eteenpäin viholliseen 45 asteen mäen alla (`KnockbackDirection = 4`),
  vaihtaa 4 ruuduksi taakse + hyppyyn laskeutuen mäelle ja irrottaa. Kun hypyn siirtymäanimaatio (`$4C -> $4E`) loppuu samalla ruudulla kuin
  `SamusKnockbackTimer` nollautuu (`SuperSpecialProspectivePoseCmd_8`), Samus jää shinesparkin lähtöasentoon (`Pose = $C8`) normaalilla
  liikerutiinilla (`SamusMovementHandler_Normal`) pysyvästi vaikka latausajastin loppuu. Ylös + hyppy laukaisee sparkin myöhemmin. Tasoilla
  1–2 lataus annetaan mäellä, tasolla 3 juostaan itse; tasoilla 2–3 pylväs aukeaa vasta vilkkumisen loppuun asti pidetystä slope sparkista.
- **Mid-air spark** (4 tasoa): ladattu Samus hyppää juoksusta ja painaa ilmassa ylös. Paikaltaan hyppynappi laukaisee sparkin jo maassa.
  Tasolla 3 spark lähtee vaakaan korkealla olevan aukon tasalta, tasolla 4 ylös laavan yllä olevan kuilun alta.
- **Arm pumping** (3 tasoa, sillä taito on pelkkä rytmi): jokainen kulmanapin painallus ja irrotus juostessa siirtää Samusta pikselin.
  Kello käy kahden vaalean merkin väliä, joten lähtöpaikka ei vaikuta. Pelkkä juoksu vie 156 ja 213 ruutua, rajat ovat 152 ja 203.
- **Stop on a dime** (3 tasoa, sillä ajoituksia on yksi): kulmanappi suunnan irrotuksen aikana lyhentää liu'un 59 pikselistä 11:een.
  Liuku saa olla enintään 14 pikseliä. Tasolla 3 pysähdytään kolmelle merkille järjestyksessä.
- **Quick drop** (3 tasoa): käännös ilmassa 1–3 ruutua ennen murenevaa lohkoa säilyttää putoamisen vauhdin. Ikkuna on sama kaikilta
  korkeuksilta, mutta kahden lohkon rajalla se kapenee yhteen ruutuun. Siksi kuilu on laatan levyinen. Voltista ei voi kääntyä.
- **Bounce ball** (4 tasoa): pallo säilyttää juoksuvauhdin, kun hyppynappi pysyy pohjassa muodonmuutoksen yli, ja pomppaa vedessä noin 14
  laattaa. Jalat vedessä vievät vauhdin heti. Tasolla 3 pompataan piikkien yli, ja tasolla 4 altaita on kaksi.
- **Shinecharge carry** (5 tasoa): lataus viedään esteiden yli ja läpi paikkaan, josta spark lähtee. Lataus kestää 179 ruutua ja säilyy
  juostessa, volteissa ja pallona, mutta hyppynappi paikaltaan laukaisee sen. Kun pelaaja kyykistyy 14 ruutua sinisen jälkeen, latausta
  jää 73, 39, 32 ja 12 ruutua (tasot 2-5). Kyykky saa myöhästyä tasolla 2 vähintään 35 ruutua ja muilla 25: ensimmäinen laatikko on
  niin kaukana. Taso 4 on kuin Ocean Fly: laavan yli ilmasta laukaistulla sparkilla. Taso 5 on kuin
  Behemoth spark: vino spark kuopan pohjalta.
- **Horizontal bomb jump** (5 tasoa): ensimmäinen pommi työntää vinosti maasta, toinen lasketaan heti työnnössä ja kolmas nousun huipulla.
  Pallo ohjataan takaisin toisen viereen, ja sen heikko työntö vie kolmannen luo, joka nostaa uudestaan. Yksi vino työntö kantaa 100
  pikseliä ja kolme 194–209 samalle korkeudelle. Kolmas pommi osuu vain 1–8 pikselin päähän, ja pallo liikkuu sen kohdalla 4–5 pikseliä
  ruudussa, joten sen ikkuna on 26–29 ruutua työnnöstä ja yhdestä lähtöpaikasta usein vain 2. Raot ovat 8, 8, 9, 9 ja 10 laattaa, tasoilla
  4 ja 5 laavan yli. Simuloitu pelaaja, jonka lähtöpaikka, pommit ja ohjaus heittävät kaikki satunnaisesti ruudun, pääsi 8, 9 ja 10 laatan
  yli 21, 17 ja 15 kertaa 30:stä; kahden ruudun heitolla 11, 7 ja 5. Yhdentoista laatan rako ja kaksi kierrosta peräkkäin vaativat ruudun
  tarkkuutta, joten niitä ei ole. Portti vaatii kaksi työntöä ilmassa, ja ketjun on alettava lähtötasanteelta.
- **Hell run** (4 tasoa): kuuman huoneen läpi juostaan ilman Variaa, ennen kuin energia loppuu. Kuumuus on kartan asetus `kuuma` ja pelin
  omaa: energiaa kuluu 15 sekunnissa ja Samus hehkuu. Se kuluttaa vain kellon käydessä, joten ohjeen voi lukea rauhassa. Vaikeus tulee
  ajasta. Juoksu etenee 4,7 pikseliä ruudussa, puhdas hyppy ei hidasta, ja esteeseen törmääminen maksaa noin sekunnin. Tasoilla 3 ja 4 on
  laatan korkuisia tunneleita: mockball säästää verrattuna pysähtymiseen noin 8–12 energiaa tunnelia kohti. Malli käyttää 49, 92, 126 ja
  166 energiaa, ja sitä on 80, 130, 150 ja 185. Simuloitu pelaaja, jonka hyppyjen paikka ja pituus vaihtelevat paljon, käytti tasolla 2
  99–135 ja tasolla 4 172–229 energiaa, joten viimeisellä tasolla hyppyjen on osuttava. Tasoilla 2 ja 3 portti ei aukea, jos energia ehti
  loppua.
- **Lava dive** (5 tasoa): tasanteelta sukelletaan laavaan, mennään katosta riippuvan väliseinän ali ja noustaan kuilua ylös seinähypyillä
  ennen kuin energia loppuu. Laava on pelin omaa (kartan asetus `laava`), mutta kuva on vain punainen sävy, koska pelin laavakuva
  piirtyisi tekstien tilalle. Varusteina ovat Varia ja Hi-Jump, kuten GT Classicissa: energiaa kuluu 15 sekunnissa, ja hyppy nousee 175
  pikseliä. Seinähyppy vastakkaiseen seinään nostaa viiden laatan kuilussa noin 130 pikseliä ja kahdeksan laatan kuilussa 173. Se onnistuu
  laavassa samoin kuin ilmassa, joten vaikeus tulee syvyydestä, kuilun muodosta ja energiasta. Kuilu on 18 laattaa tasolla 2 ja 33 muilla,
  tasosta 4 alkaen kahdeksan laattaa leveä, ja tasolla 5 siinä on kaksi ulkonemaa. Suoritus vie 74, 121, 112–126 ja 121–158 energiaa
  (tasot 2–5), ja sitä on 149, 199, 170 ja 160. Simuloitu pelaaja, jonka seinähypyn viive on satunnainen, pääsi tasot 2–4 aina ja tason 5
  11–19 kertaa 20:stä etenemistavan mukaan. Tasoilla 1–3 energia täyttyy, kun se loppuu, eikä portti silloin aukea.
- **Gap skip** (4 tasoa): reunan yli juossut Samus painaa ilmassa alas, jolloin osuma-alue lyhenee ja jalat nousevat 11 pikseliä. Tasolla
  2 rako on 2 laattaa, tasolla 3 niitä on kaksi seitsemän laatan välein, tasolla 4 rakoja on kolme, ja keskimmäinen on 4 laattaa
  leveä ja toinen puoli laatan alempana. Kapealla raolla alas on painettava 0-4 ruudun päästä reunasta. Tasainen 3 laatan rako
  onnistuisi vain osalla askelista. Downback jäi pois: se ei pidennä ylitystä juostessa eikä vie läpi 2 laatan aukosta.
- **Hitboxing** (4 tasoa): Plasman osuma tekee vihollisesta 16 ruuduksi koskemattoman, eikä peli silloin tutki myöskään sen
  kosketusta Samukseen. Muilla säteillä sama ei toimi edes ladattuna. Laukaisun ikkuna on juosten 19–20 ruutua ja kävellen noin 8.
  Kahden peräkkäisen vihollisen läpi mennään yhdellä laukauksella, ja niiden väli määrää vaikeuden: 40, 52 ja 64 pikseliä ovat 10–12,
  8–9 ja 5–7 ruutua (taso 4). Hakkaaminen veisi läpi lähes aina, joten ohitus kelpaa vain, jos laukausta ennen on 40 ruudun tauko.
  Tasolla 4 osuma vie myös jo tehdyt ohitukset. Maaliovelta tultaessa viholliset ovat poissa, koska matalassa käytävässä niitä ei voi väistää.
- **Wrap-around shot** (3 tasoa): peli hakee säteen lohkot laskulla rivi × leveys + sarake ja tarkistaa vain säteen keskikohdan. Kun
  Wave-säteen reuna on oikean seinän ulkopuolella, se osuu seuraavan rivin alkuun eli vasempaan seinään laattaa alempana. Näin käy
  vain pystysuunnassa liikkuvalle säteelle, joten vaakaan ammuttu ei tule takaisin. Rivin valitsee etäisyys seinästä: laatan verran
  kauempaa säde osuu laattaa ylemmäs, ja käytettyihin riveihin osuu seisten 24-28 pikselin alueelta. Huone on ruudun levyinen, jotta
  osuma näkyy. Wave osuisi lohkoihin myös suoraan seinän läpi, joten peli hyväksyy vain reunan yli tulleen osuman. Tasolla 3 on
  kolme lohkoa ja 6 sekuntia, ja malli käyttää niihin 4.
- **Kago** (3 tasoa): osuma ei tönäise, jos käännös tai muodonmuutos on kesken koko viiden ruudun ajan, jolloin peli yrittää aloittaa
  tönäisyn. Liike kestää kuusi ruutua, joten painalluksen ikkuna on kaksi ruutua kaikista lähdöistä, maassa ja ilmassa. Pallo pudotessa
  antaa 3–5 ruutua, koska Samuksen osuma-alue kutistuu ja osuma viivästyy itsestään. Kyykistyminen kestää kolme ruutua eikä riitä.
  Vihollinen on pelin oma Kago-pesä, johon laukaukset eivät tehoa. Tasolla 2 ajoitus saa mennä kolme ruutua ohi, ja tasolla 3 on kaksi
  pesää tarkalla ajoituksella: toisen päälle pudotaan korokkeelta. Neljäs taso olisi vain lisää samoja pesiä.
- **Phantoon Doppler** (4 tasoa): ohjukset ammutaan 10 ruudun välein kävellen Phantoonia kohti, jotta viisi osuu samassa lennossa.
  Paikaltaan ampuen osuu enintään neljä. Lähdön ikkuna on 27 ruutua ja tasolla 4 22 ruutua. Taso 4 alkaa kuten oikea taistelu: ensin
  ohjus avautuvaan silmään, johon osuu vinosti alhaalta, kun Samuksen x on 57–79 tai 97–121. Lento alkaa siinä aina vasemmalta, koska
  oikealta alkavasta lennosta Doppler onnistui vain yhdestä lähtökohdasta. Phantoon ei kuole, vaan seuraava lento alkaa samassa huoneessa.
- **Crocomire quick kill** (4 tasoa, mitattu pelissä): ensimmäinen osuma sulkee suun 8 ruudun päästä, jolloin toinen ohjus (10 ruudun
  päästä) tai superohjus (12 ruudun päästä) ehtii samaan avautumiseen (askel 20 px; ohjus 1, lataus 2, super 3 askelta). Paras etäisyys
  on noin 105 px vinosti ylös. Tasoilla 1–2 tulipallot on kytketty pois; tasolla 2 matka on 13 askelta (raja 9 työntöä, 30 ohjusta;
  ohjusparit vievät 6–7, yksittäiset 12, hakkaaminen 66–85 ohjusta). Tasolla 3 matka on 22 askelta tulipallojen kanssa (raja 15 työntöä,
  45 ohjusta; parit 11–14, yksittäiset 21). Tasolla 4 matka on 24 askelta (alku x = 260, raja 7 työntöä, 15 ohjusta, 12 superia;
  ohjus+super-parit 6 työntöä, pelkät superit vähintään 8). Harjoittelussa `CR_Piikkiseina` ohittaa pelin oman piikkiseinäsyöksyn.
- **Whomple jump** (4 tasoa): koko radan vauhti (lisävauhti 5), hyppy voltissa reunalta ja Space Jump koko matkan. Vauhti säilyy
  voltissa, mutta laskeutuminen, seinä tai voltin katkeaminen vie yrityksen. Space Jump lähtee, kun putoamisnopeus on 2,5-5 pikseliä
  ruudussa. Tasolla 3 katto on matala, ja tasolla 4 portit ovat vuoroin ylhäällä ja alhaalla, joten korkeutta on säädeltävä hyppynapin
  pidolla. Sama rytmi koko matkan onnistuu tasolla 2 noin 70 prosentilla rytmeistä, tasolla 3 noin puolella ja tasolla 4 ei lainkaan.
- **X-Plasma** (3 tasoa): Plasma lävistää vihollisen, mutta osuma antaa sille 16 ruudun suojan, ja säde ehtii ohi. X-Ray pysäyttää säteen
  ja vihollisen, mutta suoja kuluu silti, joten sama säde osuu uudestaan heti, kun X-Ray loppuu. Osumia tulee painalluksista eikä
  X-Rayn kestosta. Ilman X-Rayta yksikään noin 2600 kokeillusta laukauksesta ei osunut samaan viholliseen kahdesti. Vihollinen
  paranee, kun laukaus on ohi tai toinen lähtee ennen sitä, joten se on kaadettava yhdellä laukauksella. Nopea naputus (4-7 ruutua
  pohjassa, 4-7 välissä) antaa yleensä 3-5 osumaa, hidas (10-16 ja 8-14) vain 2. Tasan 12 ruudun jaksossa X-Ray ei ehdi sammua, mutta
  peli jatkuu, kun nappi päästetään. Taso 2 vaatii kolme osumaa, taso 3 neljä ja sitten kolme liikkuvaan viholliseen suoraan ylös.
- **Corner jump** (4 tasoa): maassa aloitettu kääntyminen jatkuu tyhjän päällä 6 ruutua, ja siitä voi hypätä vielä 5-18 pikseliä reunan
  ulkopuolelta. Käännöksen on alettava 2-3 ruutua ennen putoamista (juosten joskus 4), ja sen jälkeen hypylle jää 3-5 ruutua. Hyppy ei
  kanna pidemmälle kuin tavallinen, joten huoneissa on matala käytävä reunalle asti: tavallinen hyppy osuisi kattoon. Tasolla 2 hyppyjä
  on yksi, tasolla 3 kaksi ja tasolla 4 kolme peräkkäin, ja putoaminen aloittaa sarjan alusta.
- **R-jump jäi pois** (mitattu pelissä 28.12.2026): 2 laatan tunnelissa vedessä temppu toimii. Samus pakotetaan seisomaan X-Raylla, hän
  uppoaa 3 pikseliä lattiaan, hyppää kulmanappi pohjassa ja menee palloksi ilmassa laatan askelmalle. Ilman kulmanappia se ei onnistunut
  kertaakaan. Ensimmäinen alas on painettava 1-3 ruutua hypyn jälkeen ja toinen enintään 4 ruutua ensimmäisen jälkeen, Hi-Jumpin kanssa
  2 ruutua. Wikin taukotapa ei toiminut 78 kokeillulla ajoituksella. Kahta mielekästä tasoa ei siis saa.
- **Ceiling clip** (3 tasoa, mitattu pelissä): peli tutkii ylöspäin liikkuessa vain pään uuden rivin. Kun jäätyneen vihollisen yläreunan
  ja yhden laatan katon alapinnan välinen rako on 35–36 px (ilman Hi-Jumpia), neutraalista kyykystä (`$27/$28`, ilman tähtäystä) tehty
  hyppy nostaa Samusta ensin 10 px tarkistamatta kattoa (`$91:FC8A`) ja vie katon läpi (pitämällä hyppyä vähintään 14 ruutua). Tasolla 2
  liikkuva Ripper jäädytetään tähän 2 pikselin ikkunaan. Tasolla 3 rako on 24 px (toimiva ikkuna 23–28 px): Samus rullaa pallona päälle,
  avautuu kyykkyyn, pakottaa itsensä seisomaan X-Raylla kääntyen ja hyppää läpi.
- **Mochtroid clip** (3 tasoa, mitattu pelissä): 3 laatan korkuisessa käytävässä (48 px) kyykyssä olevaan Samukseen tarttunut Mochtroid
  asettuu Samuksen keskikohtaan (yläreunasta kattoon tasan 20 px, ainoa toimiva rako koko ketjulle) ja jäätyy 4 tavallisella jääsäteellä
  (viides tappaa). Tähdätystä kyykystä (`R`, `L` tai `L+R`, tai seisten — neutraalin kyykyn +10 px nosto osuu kattoon) hypätään pitäen
  hyppyä vähintään 7 ruutua ja painetaan alas 1–3 ruudun kuluttua, jolloin Samus laskeutuu kyykyssä Mochtroidin päälle. Ylös (tai eteen)
  nostaa pään katon sisään ja vähintään 10 ruudun hyppy vie läpi. Tasolla 3 on kaksi kerrosta ja kaksi Mochtroidia; keskikäytävästä pääsee
  murenevien laattojen läpi takaisin alkuun. Lähtöviiva korjaa pelin oman `SetMochtroidInstList`-palautusbugin (`$A3:A93C`).
- **Underwater wall jump** (5 tasoa, mitattu pelissä): veden alla seinähyppyikkuna on sama 8 ruutua kuin kuivalla (`WJ_Ruutu`), mutta
  pystynopeus on pieni ja hyppynapin irrottaminen katkaisee nousun heti. Kun hyppyä pidetään pohjassa ja se irrotetaan vain 1–4 ruuduksi
  ennen uutta potkua, Samus pysyy seinän 8 pikselin säteellä ja nousee Hi-Jumpilla +3,5–4,0 px/hyppy (jopa ±1 ruudun satunnaisheitolla
  20/25 kiipeää yli 128 px) ja ilman Hi-Jumpia +1,0–1,1 px/hyppy. Tavallinen hyppy vedessä nousee 101 px Hi-Jumpilla ja 49 px ilman.
  Vedenpinnan 9 pikselin vyöhykkeellä (`y+19 >= pinta`, mutta keskipiste kuivalla) vaakaliike muuttuu jo kuivaksi ennen pystyhyppyä,
  joten tasot 1–4 käyttävät `vesi 12` -pintaa tasanteen (rivi 11) alla ja taso 5 (ilman Hi-Jumpia) on kokonaan veden alla (`vesi 4`)
  kattoon jatkuvaa kiipeilyseinää pitkin (kuten Fish Tank Climb). Tasolla 4 on tappava pohja ja ilmakoppa seinään.
- **Damage boost** (mitattu pelissä): osuman tönäisy kestää viisi ruutua, ja lento alkaa, kun hyppynappi ja suunta selän taakse ovat silloin
  pohjassa. Osuma tulee paikallaan leijuvasta Ripperistä pään yläpuolella, joten ajoitus on aina sama: hyppy ylös, ja osuessa suunta.
  Lento kulkee 5 pikseliä ruudussa. Lava on kolme laattaa ja katto kuusi laattaa sen yläpuolella, jotta juosten hypätty hyppy ei riitä.
- **Gravity jump** (mitattu pelissä): peli kulkee Startin jälkeen 31 ruutua kuvan himmetessä, ja hyppy painetaan silloin. Tauolla puku
  pois, ja hyppynappi on pohjassa, kun kuva palaa. Mitä myöhemmin hyppy alkaa, sitä korkeammalle Samus nousee: 1. ruudulla 148 ja
  30. ruudulla 382 pikseliä. Tavallinen hyppy nousee puvun kanssa 111 ja ilman 49. Palkin ikkuna on ne viimeiset ruudut, jotka riittävät
  tason kielekkeelle. Puku palaa, kun Samus seisoo. Aukot ovat kaukana seinistä tai piikkien välissä, jotta seinähypyillä ei pääse ylös.
- **Grapple jump** (mitattu pelissä): kun heilautuksesta irrotetaan nousun aikana, Samus nousee asennosta riippumatta, kunnes nousu loppuu.
  Pallosta avautuva Samus on kyykyssä ja voi hypätä ilmassa, ja saman voi toistaa. Pallo ja avautuminen kestävät 6 ruutua kumpikin.
  Hyppyä on painettava ennen nousun loppua: hypyn jälkeen aikaa on 27 ruutua, Hi-Jumpilla 37, ja heiton jälkeen 4–40 ruutua sen mukaan,
  lähteekö heitto 2 vai 6 pikselin vauhdilla. Yksi hyppy nostaa 72–112 pikseliä. Maalin pylväs aukeaa vasta, kun tason hypyt on tehty
  ilmassa, joten heilautuksella tai seinähypyillä kielekkeelle päässyt ei pääse maaliin. Uusi heilautus nollaa hypyt paitsi tasolla 5.
- **Jatkuva vino bomb jump** (mitattu pelissä): rytmi toistuu kahden työnnön välein. Työnnön hetkellä lasketaan pommi, pallo ohjataan
  takaisin sen viereen, ja nousun huipulla lasketaan toinen pommi. Ensimmäinen pommi antaa heikon työnnön, joka vie pallon toisen luo,
  ja se nostaa kunnolla. Kaksi työntöä vie noin 42 pikseliä ylös ja eteen; kahdeksan työntöä on kokeiltu. Toisen pommin ikkuna on 8 ruutua
  (23–30 työnnöstä), pitkässä ketjussa viimeiset 5. Tasot vaativat ilmassa 2, 4, 4 ja 6 työntöä, ja portti laskee ne.
- **Ceiling bomb jump** (mitattu pelissä): kun pommi lasketaan 17–18 ruudun välein eli noin kolme kertaa sekunnissa, ilmassa on kolme
  pommia ja pallo putoaa työntöjen välissä vain 8–9 pikseliä katosta, joten jokainen pommi osuu. Yksittäinen väli saa olla 16–20 ruutua.
  Alle 16 ruudun jälkeen painettua pommia peli ei laske lainkaan (jäähy), ja tasainen 19 putoaa usein, joten palkin ikkuna on 17–18. Pallo
  etenee noin 6 pikseliä sekunnissa, kun oikealle naputetaan silloin, kun se ei ole seuraavaksi räjähtävän pommin oikealla puolella. Rytmi
  etsitään laatan korkuisessa tunnelissa, jonka lattia loppuu. Simuloitu pelaaja, jonka jokainen pommi heittää satunnaisesti ruudun
  suuntaansa ja joka reagoi 6 ruudun viiveellä, pääsi viiden ja kymmenen laatan raon yli joka kerta (14/14), kun keskiväli oli 17 tai 18.
  Kahden ruudun heitolla onnistui 3/14. Naputuksen kesto saa olla 2–6 ruutua (28/28), mutta 10 ruudun naputuksella pallo putoaa (0/7).
  Hidas pelaaja, joka näkee pallon 12–15 ruutua myöhässä, on herkempi: viiden laatan rako kestää yli 25 sekuntia, joten pienikin heitto
  ehtii pudottaa pallon. Kolmen laatan rako onnistui, kun pommivälin keskihajonta oli 0,5 ruutua, noin 19 kertaa 20:stä, ruudun hajonnalla
  5–13 ja puolentoista enintään 2. Siksi tason 2 rako on kolme laattaa. Kolme tasoa: leijunta, kolme ja kymmenen laattaa. Tasolla 1 putki
  kasvaa jo tunnelissa, joten viisi pommia oikeassa tahdissa riittää onnistumiseen ja vie eteenpäin raolle. Portti vaatii 8 ja 16 työntöä
  raon kohdalla, ja kuopasta alkaa uusi yritys itsestään.
- **Continuous wall jump** (mitattu pelissä): pilarin yli hypännyt Samus potkaisee sen takareunasta eteenpäin, joten vauhti säilyy. Peli
  hyväksyy potkun vain, jos asento on vaihtunut pyörimisen aikana: Samus osuu kattoon, kuten The Moatissa, tai eteen-nuoli päästetään ja
  painetaan uudestaan. Vauhtia ei voi hidastaa ilmassa, ja potkuun kelpaa vain 8 pikselin alue, joten hypyn kohta ratkaisee. Tasoilla 1–4
  kävellään: vakiovauhti tulee heti, joten vauhdinoton pituudella ei ole väliä. Pilarin takareunan portaat antavat hyppyyn varaa: kolmella
  sarakkeella noin 7 ruutua, kahdella 3 ja pelkällä pilarilla 2. Potkuun jää 1–6 ruutua. Juosten onnistuu enintään 2 ruutua, ja raon voi
  silloin ylittää ilman potkua, joten maalin pylvään avaa vain potku jokaisesta pilarista.
- Taso 5 on **The Moat** oikeilla mitoilla. Vertailu alkuperäisessä pelissä: edellisestä huoneesta ovesta juosten ja Speed Boosterilla
  hyppy 21 pikseliä ennen reunaa ja potku 75 ruudun päästä vie yli. Samat napit tasolla 5 antavat saman lentoradan enintään 2 pikselin
  erolla. Portaat pilarin alla lisäävät toisen kelpaavan hypyn ruudun. Oikean huoneen vasemmalta tasanteelta ilman vauhtia raon yli ei pääse.

### Lopputasot

Käyttäjän pyyntö 28.12.2026: "Lisää jokaiseen tekniikkaharjoittelukohtaan (esim. Jump) oma lopputaso, jossa hyödynnetään kaikkia opittuja
tekniikoita."

Käyttäjän päätökset:

- Neljä lopputasoa: JUMPS, BALL, SPEED ja TRICKS. Kussakin tarvitaan sivun jokaista tekniikkaa. TRICKSin viimeinen osa on Kraid quick kill.
- Suuri finaali tehdään viimeisenä: noin kahdeksan tärkeintä tekniikkaa, kaksi joka sivulta, ketjutettuna. Osaavalla pari minuuttia.
- Taso koostuu osista, joiden välissä on ovi. Kuolema aloittaa osan alusta, mutta kello käy koko ajan. Ennätys on koko tason aika.
- Lopputaso aukeaa, kun sivun jokaisesta tekniikasta on läpäisty vähintään taso 4. Suuri finaali aukeaa, kun neljä lopputasoa on läpäisty.
  Ceiling bomb jump tuli listalle ja BALLin lopputason vaatimuksiin versiossa 4.1.0 (käyttäjän päätös 28.12.2026). Lopputaso pysyy auki
  niillä, joilla on siitä ennätys. Muiden on läpäistävä ceiling bomb jump 3, vaikka lopputaso olisi ollut heille jo auki.
- Osat järjestyksessä. Nuoli tarkoittaa, että tekniikasta jatketaan suoraan seuraavaan. Jos ketju ei toimi pelissä, se jaetaan kahteen osaan:

| Lopputaso | Osat |
|---|---|
| JUMPS | 1. Wall jump → jatkuva wall jump → crouch jump. 2. Yhden seinän wall jump → damage boost. 3. Gravity jump → Spring Ball -hyppy. 4. Grapple jump |
| BALL | 1. Mockball → mid-air morph. 2. Speedball → bomb jump. 3. Vino bomb jump → double bomb jump. 4. Jatkuva vino bomb jump kahdesti |
| SPEED | 1. Short charge → shinespark. 2. Temporary blue. 3. Spike suit → crystal spark |
| TRICKS | 1. Gate glitch → moonfall. 2. X-Ray climb (ei ice clipiä). 3. Charge-hyökkäykset → Crystal Flash. 4. Murder beam. 5. Kraid quick kill |
| Suuri finaali | 1. Mockball → wall jump. 2. Short charge → shinespark laavan yli. 3. Gate glitch → damage boost → bomb jump. 4. Murder beam: taistelu Mother Brainia vastaan |

Johtajan tulkinnat, jotka käyttäjä voi vielä muuttaa:

- Jos tekniikassa on vain kolme tasoa, vaaditaan niistä vaikein. Taso 5 tai ylempi kelpaa tason 4 sijaan.
- Läpäisy on tallennettu ennätys: versiossa 3.0.0 tehdyt kelpaavat, mutta hidastuksella tai omilla varusteilla tehdyt eivät.
- Kerran avattu lopputaso pysyy auki, kun siitä on ennätys, vaikka sivulle tulisi uusi tekniikka tai taso.
- Lukittu rivi näkyy listalla, ja siitä selviää, mitä puuttuu (esimerkiksi 3/8). Mallisuoritus ja ohjeet ovat osakohtaisia.

Kaikki neljä lopputasoa ja suuri finaali ovat valmiina ja päähaarassa. Keskeneräinen lopputaso ei näy listalla (`OSIA` tiedostossa `tyokalut/tg.py`), ja
finaali näkyy vasta, kun muut neljä näkyvät. BALLin osan 4 kumpikin tasanne on noustava ketjulla: kaksi työntöä ilmassa ja sitten neljä.

Osan ennätykseksi tallentuu kokonaisaika sen maaliin asti, joten viimeisen osan ennätys on koko tason aika eikä tallennusmuoto muuttunut.
Listalla täysi tankki osan kohdalla kertoo, että siihen asti on päästy. Kellon katto on 9:59.98: hitaampi suoritus kelpaa läpäisyksi,
mutta sen ajaksi jää katto.

JUMPSin kaikki neljä osaa ovat valmiina. Osissa 1-3 tekniikka vaihtuu sen mukaan, minkä tekniikan lattialla Samus seisoo, ja viimeisen
onnistuminen avaa maalin pylvään. Ensimmäisen tekniikan pakottaa huoneen muoto. Osan 1 raon voi ylittää juosten, joten pylväs vaatii myös
potkun pilarista (continuous wall jump), ja kuilun tai raon pohjalle putoaminen vie sen. Raon hyppy lähtee kävelystä tasanteen reunalta,
ja pilari on kolmen sarakkeen porras: mitä lähempää reunaa hyppää, sitä alemmasta portaasta potku tulee. Osassa 3 varusteet vaihtuvat samalla:
alhaalla vain Gravity, ylhäällä vain Morph ja Spring Ball.

SPEEDin osat 2 ja 3 (mitattu pelissä): Osassa 2 noustaan sinisenä kaksi laavarakojen välistä porrasta, ja kolmas hyppy vie speed blockien läpi
hyllylle. Kyykylle on kaksi kuuden ruudun ikkunaa. Osassa 3 spike suitin talteen jättämä spark kelpaa crystal sparkiin, kun kaikki
hypyt ennen räjähdyksen loppua lähtevät vauhdista: paikaltaan hypätty hyppy käyttää sparkin, ja osa alkaa alusta. Pylväs aukeaa vasta
blue suitista, ja tavallisella latauksella tehty crystal spark ei kelpaa.

Listalla on oletuksena valittuna koko taso, ja suoritus alkaa osasta 1. Oikealla ja vasemmalla voi valita yhden osan harjoiteltavaksi
(käyttäjän päätös 28.12.2026). Harjoittelusta ei tule ennätystä eikä läpäisyä, ja osan ovi vie takaisin listaan. Osat aukeavat samalla
kuin lopputaso.

### Kaikki speedrunien tekniikat

Käyttäjän pyyntö 28.12.2026: "Lisää glitchejä/techiä, kunnes on kaikki, mitä missään speedrunissa on käytetty". Lista on koottu speedrun-wikistä,
speedrun.comin säännöistä ja 11 747 ajon kommenteista. Videoita ei ole katsottu. Tasomäärät ovat arvioita, kunnes tekniikka on mitattu pelissä.

Käyttäjän päätökset 28.12.2026:

- Järjestys: ensin sovitut tekniikat, sitten neljä lopputasoa ja suuri finaali, ja sitten nämä erä kerrallaan helpoimmasta alkaen.
- Jos tekniikka ei anna viittä aidosti erilaista tasoa, johtaja päättää määrän. Tasoja on vähintään kaksi.
- Jumittavat ja rikkovat glitchit (erät 7 ja 8) saa tehdä viimeisenä. Peli saa jumittua, mutta tallennusten ja ennätysten on kokeissa
  säilyttävä. Muuten tekniikka jää pois.
- Kago yritetään uudestaan. Jos se ei toimi, se jää pois. (Toimii: tehty versioon 3.7.0.)
- Uusien sivujen lopputasoista päätetään myöhemmin. Suuri finaali vaatii vain nykyiset neljä.

Tehty tai työn alla ovat myös kaikki edellisten osioiden 29 tekniikkaa. Uusia on 56. Kun tekniikka valmistuu, päivitä sen tila ja tasomäärä:

| Erä | Tekniikka | Mitä pelaaja tekee | Lähde | Sivu | Tasoja | Tila |
|---|---|---|---|---|---|---|
| 1 | **Arm pumping** (shoulder pumping) | Juostessa painetaan L:ää ja R:ää vuorotellen; jokainen aseen asennon vaihto siirtää Samusta yhden pikselin eteenpäin. Pieni mutta jatkuva ajansäästö. | [wiki: Arm Pumping](https://wiki.supermetroid.run/Arm_Pumping); perustaito kaikissa kategorioissa, mm. Any% ja 100% | MOVES | 3 | tehty: 3 tasoa |
| 1 | **Stop on a dime** ja elevator grab | Juoksu pysäytetään heti kulmanapilla ilman liukumista. Samus jää tarkasti hissille, oven eteen tai reunalle. | [wiki: Stop on a Dime](https://wiki.supermetroid.run/Stop_on_a_Dime), [wiki: Elevator Grab](https://wiki.supermetroid.run/Elevator_Grab); Any%, 100% | MOVES | 3 | tehty: 3 tasoa |
| 1 | **Quick drop** (myös momentum conserving turnaround) | Käännytään juuri, kun Samus koskee murenevaan tai pommitettavaan lohkoon. Hän putoaa läpi heti tai säilyttää vauhtinsa katon reunan ohi. | [wiki: Quick Drop](https://wiki.supermetroid.run/Quick_Drop); Any% KPDR (Red Tower), 100% (Pink Brinstar) | MOVES | 3 | tehty: 3 tasoa |
| 1 | **Bounce ball** (morph ball bounce, waterball) | Morphataan ennen laskeutumista, ja pallo pomppaa. Pompulla ylitetään este tai mennään veteen tai laavaan menettämättä vauhtia. | [wiki: Morphball bounce](https://wiki.supermetroid.run/Morphball_bounce); Any% ja GT Code -kategoriat | ROUTES | 4 | tehty: 4 tasoa |
| 1 | **Pseudo screw attack** | Voltti säde ladattuna vahingoittaa vihollista 200 pistettä ja suojaa monilta ammuksilta. Lataus kuluu osumasta. | [wiki: Pseudo Screw Attack](https://wiki.supermetroid.run/Pseudo_Screw_Attack); Any% (Cathedral, lava dive), 14% (Draygon) | SHOTS | 4 | tehty: 4 tasoa |
| 1 | **Hero shot** | Samus kulkee laukauksensa mukana, jotta se pysyy ruudulla ja osuu kaukaiseen oveen tai viholliseen ennen häntä. | [wiki: Hero shot](https://wiki.supermetroid.run/Hero_shot); Any% (Climb, Red Tower, Ridleyn alku) | SHOTS | 4 | tehty: 4 tasoa |
| 1 | **Bomb spread** | Ladataan säde, morphataan ja pidetään alas pohjassa: viisi pommia lähtee kerralla. Avaa monta lohkoa yhdellä kertaa. | [wiki: Bomb Spread](https://wiki.supermetroid.run/Bomb_Spread); Any% PRKD ja Low% (Red Kihunter Shaft) | SHOTS | 4 | tehty: 4 tasoa |
| 1 | **Mid-air spark ja lava spark** | Ladattu shinespark laukaistaan ilmasta, myös vinosti. Lava sparkissa vihollisen osuma nostaa Samuksen laavasta, ja spark vie ylös. | [wiki: Lava Dive Room#Lava Spark](https://wiki.supermetroid.run/Lava_Dive_Room#Lava_Spark), [wiki: Shinespark](https://wiki.supermetroid.run/Shinespark); Any% PRKD ja PKRD | SPARKS | 4 | tehty: 4 tasoa |
| 2 | **Down-grab, downback ja gap skip** (ledge grab, hitbox manipulation) | Samuksen osuma-alue kutistetaan tai venytetään ilmassa alas- ja kulmanapeilla. Hän nousee reunalle, jolle hyppy ei riitä, tai kulkee matalasta aukosta ilman morphia. | [wiki: Hitbox Manipulation](https://wiki.supermetroid.run/Hitbox_Manipulation); Any%, 100% | MOVES | 5 | gap skip tehty: 4 tasoa. Downback jäi pois, down-grab tekemättä |
| 2 | **Whomple jump** | Hypätään heti huoneen alussa edellisestä huoneesta tuodulla juoksuvauhdilla ja jatketaan Space Jumpilla koko huoneen yli koskematta pylväisiin. | [wiki: Colosseum](https://wiki.supermetroid.run/Colosseum); Any% KPDR ja 100% | MOVES | 4 | tehty: 4 tasoa. Tasolla 4 säädellään korkeutta |
| 2 | **Horizontal bomb jump** (HBJ) | Pommit ajoitetaan niin, että pallo lentää sivulle eikä ylös. Ylitetään vesi tai kuilu ilman Speediä tai Gravitya. | [wiki: Bomb Jump](https://wiki.supermetroid.run/Bomb_Jump); Phantoon-ensin-reitit ja Low%: [Any%-ajajan maininta](https://www.speedrun.com/supermetroid/runs/zpqdokvy) | ROUTES | 5 | tehty: 5 tasoa |
| 2 | **Lava dive** | Noustaan laavan läpi seinähypyillä ilman Gravitya, ennen kuin energia loppuu. | [wiki: Lava Dive Room](https://wiki.supermetroid.run/Lava_Dive_Room); GT Classic, Any% GT, RBO: [ajajan maininta, GT Code](https://www.speedrun.com/supermetroid/runs/yve3lvom) | ROUTES | 5 | tehty: 5 tasoa |
| 2 | **Wrap-around shot** | Pitkä Wave-säde jatkuu huoneen muistin reunan yli ja ilmestyy toiselle puolelle. Sillä avataan ovi, johon ei muuten osu. | [wiki: Wrap-around Shot](https://wiki.supermetroid.run/Wrap-around_Shot); [100%, Crocomiren huone](https://www.youtube.com/watch?v=t6Tmu8w9yIQ) | SHOTS | 3 | tehty: 3 tasoa. Etäisyys reunasta valitsee rivin |
| 2 | **Hitboxing** (passing through enemies) | Vihollista ammutaan Plasmalla tai ladatulla säteellä juuri ennen kosketusta. Osuman jälkeen sen läpi voi juosta vahingoittumatta. | [wiki: Red Kihunter Shaft](https://wiki.supermetroid.run/Red_Kihunter_Shaft), [wiki: KPDR Room Strategies](https://wiki.supermetroid.run/KPDR_Room_Strategies); Any% KPDR | SHOTS | 4 | tehty: 4 tasoa. Vain Plasma toimii, ladattuna tai ilman |
| 2 | **Kago** (kagoing, kagoball) | Keskeytymätön liike, kuten morph tai kääntyminen, aloitetaan juuri osuman hetkellä. Samus kulkee vihollisen läpi ilman iskua taaksepäin. | [wiki: Kagoing](https://wiki.supermetroid.run/Kagoing); [Kago the Kagos RTA](https://www.youtube.com/watch?v=wwhAvjtkfKg), Any% KPDR (Attic) | SHOTS | 3 | tehty: 3 tasoa. Käännöksen ikkuna on kaksi ruutua |
| 2 | **Shinechargen kuljetus: halfie, Ocean Fly ja Behemoth spark** | Lataus kuljetetaan kohti seuraavaa huonetta tai estettä ennen kuin se sammuu, ja spark laukaistaan kesken hypyn. | [wiki: West Ocean](https://wiki.supermetroid.run/West_Ocean), [wiki: Climb](https://wiki.supermetroid.run/Climb); [Any%, full halfie](https://www.speedrun.com/supermetroid/runs/yojvev0m), [100%, Ocean Fly](https://www.speedrun.com/supermetroid/runs/zn59vj8z) | SPARKS | 5 | tehty: 5 tasoa. Latausta jää 73, 39, 32 ja 12 ruutua |
| 2 | **Speedkeep** | Pallo avataan juuri piikkiin osuessa, jolloin juoksunopeus säilyy osuman yli. | [wiki: Speedkeep](https://wiki.supermetroid.run/Speedkeep); [100%, Attic](https://www.speedrun.com/supermetroid/runs/yd5g97wm) | SPARKS | 3 | tehty: 3 tasoa. Ikkuna on yksi ruutu osuman jälkeen |
| 2 | **Chain temporary blue** | Temporary bluen tilaa jatketaan hypyillä, jotta samalla latauksella rikotaan monta speed-lohkojen riviä. | [wiki: Blue Suit Glitch#Temporary](https://wiki.supermetroid.run/Blue_Suit_Glitch#Temporary), [wiki: Aqueduct](https://wiki.supermetroid.run/Aqueduct); 100%, Any% KPDR (Attic) | SPARKS | 4 | tehty: 4 tasoa. Alkaa speedballista ja vie 2-3 lohkorivin läpi |
| 3 | **X-Plasma** (microwave) | X-Ray pysäyttää säteen vihollisen kohdalle, mutta vihollisen suoja-aika kuluu silti. Jokainen X-Rayn naputus antaa uuden osuman samalla Plasma-laukauksella. | [wiki: X-Plasma](https://wiki.supermetroid.run/X-Plasma); GT Classic: [Zoast](https://www.youtube.com/watch?v=qUVh6kkXl0w) | SHOTS | 3 | tehty: 3 tasoa. Osumien määrä tulee naputuksista |
| 3 | **Phantoon Doppler** | Ohjukset ammutaan 10 ruudun välein kävellen Phantoonia kohti, jolloin ne osuvat lähes yhtä aikaa. Kierroksia tarvitaan vähemmän. | [wiki: Phantoon](https://wiki.supermetroid.run/Phantoon); Any% PRKD: [8 ohjuksen doppler](https://www.speedrun.com/supermetroid/runs/m3od22wm) | BOSSES | 4 | tehty: 4 tasoa. Viisi osumaa yhteen lentoon |
| 3 | **Crocomire quick kill** (ohjusten ja supereiden tykitys) | Ohjukset ja superohjukset ajoitetaan niin, että jokainen osuma työntää Crocomirea enemmän. Plasma-lataus työntää yli 40 askelta. | [wiki: Crocomire](https://wiki.supermetroid.run/Crocomire); Any%, 100% | BOSSES | 4 | tehty: 4 tasoa. Ohjusparit (9 ja 15 työntöä) ja ohjus+super (7 työntöä) |
| 3 | **Ridley: alkuosumat ja X-factor** | Hero shot osuu Ridleyyn heti alussa, ja 3–4 ladattua Wave-erikoishyökkäystä vie suurimman osan energiasta. | [wiki: Ridley](https://wiki.supermetroid.run/Ridley); Any% PRKD, [RBO, 4 X-factoria](https://www.speedrun.com/supermetroid/runs/yl23ddnz) | BOSSES | 4 | tekemättä |
| 3 | **Botwoon X-factor ja D-factor** | Wave-erikoishyökkäys ajoitetaan Botwoonin ulostuloon. Säteet osuvat moneen kertaan, ja pomo kaatuu yhdellä tai kahdella kierroksella. | [wiki: Botwoon](https://wiki.supermetroid.run/Botwoon), [video](https://www.youtube.com/watch?v=uzzrPEEJrjo); Any%, 100% | BOSSES | 4 | tekemättä |
| 3 | **Draygon grapple kill** | Annetaan Draygonin tarttua ja kiinnitytään Grapplella rikottuun tykkiin. Sähkö tappaa Draygonin. | [wiki: Draygon](https://wiki.supermetroid.run/Draygon); RBO | BOSSES | 3 | tekemättä |
| 3 | **Draygon: blue suit -spark ja X-factor** | Draygon viimeistellään sparkilla ja Wave-erikoishyökkäyksellä. Jos hän kuolee kesken sparkin, Samus saa blue suitin. | [wiki: Draygon](https://wiki.supermetroid.run/Draygon); Any% KPDR ja PRKD | BOSSES | 4 | tekemättä |
| 3 | **Golden Torizo quick kill** | Torizo ajetaan seinää vasten, ja sen jalan päältä ylöspäin ammuttu lataus osuu kahdesti. Yksittäisen superohjuksen Torizo nappaa ja heittää takaisin. | [wiki: Golden Torizo](https://wiki.supermetroid.run/Golden_Torizo); 100%, RBO, GT Classic | BOSSES | 3 | tekemättä |
| 3 | **Pause abuse** (reserve abuse, varatankit) | Peli pysäytetään juuri ennen nollaa energiaa ja täytetään varatankeista käsin. Samus kestää osumat, jotka muuten tappaisivat. | [wiki: Pause Abuse](https://wiki.supermetroid.run/Pause_Abuse), [video](https://www.youtube.com/watch?v=gHaEljO16js); 14% xIce (Draygon), RBO (Ridley) | BOSSES | 3 | tekemättä |
| 4 | **Zebetite skip** (Zebetite glitch) | Rinka jäädytetään, ja osuman jälkeisen suojan aikana Samus työntyy Zebetiten läpi. Vaihtoehto on vino shinespark. | [wiki: Mother Brain Room#Zebetite Glitch](https://wiki.supermetroid.run/Mother_Brain_Room#Zebetite_Glitch); [100%, zeb skip](https://www.speedrun.com/supermetroid/runs/zn59vj8z), Any%, 14% Ice | TOURIAN | 4 | tekemättä |
| 4 | **10-missile Zebetite kill** | Ohjus ammutaan Zebetiten ollessa ruudun ulkopuolella, ja se tuodaan näkyviin alle viideksi ruuduksi. Se ei ehdi parantua, joten 10 ohjusta riittää. | [wiki: 10 Missile Zebetite Kill](https://wiki.supermetroid.run/10_Missile_Zebetite_Kill); 14% xGravity, 13% xCharge: [ajo](https://www.youtube.com/watch?v=4J0ZhaEMQ-w) | TOURIAN | 3 | tekemättä |
| 4 | **Baby skip** (Metroid skip, Stashio skip) | Jättimäinen Metroid harhautetaan hypyillä ja laukauksilla, ja sen ohi juostaan ennen kuin se tarttuu. Säästää noin 20 sekuntia. | [wiki: Big Boy Room#Metroid Skip](https://wiki.supermetroid.run/Big_Boy_Room#Metroid_Skip); [100%](https://www.speedrun.com/supermetroid/runs/y8lkxl1m), [Low%](https://www.youtube.com/watch?v=qvN6bo5RNrQ&t=2575s); noin 150 osumaa ajojen kommenteissa | TOURIAN | 3 | tekemättä |
| 4 | **Mother Brain standup glitch** | Sateenkaarisäteen jälkeen painetaan ylös, ja Samus nousee kesken kohtauksen. Hän vahingoittaa viimeistä vaihetta ennen sen alkua. | [wiki: Standup Glitch](https://wiki.supermetroid.run/Standup_Glitch); [100%](https://www.speedrun.com/supermetroid/runs/z14vgqgz), GT Classic; 48 osumaa ajojen kommenteissa | TOURIAN | 3 | tekemättä |
| 5 | **Corner jump** (flatley jump) | Käännytään tasanteen reunalla ja hypätään ikään kuin ilmasta. Hyppy alkaa kauempaa reunan yli kuin tavallisesti. | [wiki: Corner Jump](https://wiki.supermetroid.run/Corner_Jump); Fish Tank Climbin alku 14%- ja 13%-ajoissa | MOVES | 4 | tehty: 4 tasoa. Käännöksen ikkuna on 2-3 ruutua |
| 5 | **R-jump** (two-tile mid-air morph) | Hypätään kyykystä kulmanappi pohjassa, jolloin hyppy jää 10 pikseliä matalammaksi. X-Rayn pakottaman nousun jälkeen Samus ehtii morphata ilmassa vain kahden lohkon korkuisessa raossa. | [wiki: R-Jump](https://wiki.supermetroid.run/R-Jump); [14% xSpring](https://archive.org/details/super_metroid_14_xspring) | MOVES | – | jätetty pois: ikkuna 4 ruutua kahdelle painallukselle |
| 5 | **Hypo jump** (viivästetty wall jump The Worst Roomissa) | Seinähyppy viivästetään viimeiseen mahdolliseen ruutuun, jolloin päästään tolppien ohi ilman Hi-Jumpia. Yhden ruudun ja pikselin tarkka. | [wiki: Eponymous Techniques](https://wiki.supermetroid.run/Eponymous_Techniques), [HypoSatorin video](https://www.twitch.tv/videos/48987538); lähde ei nimeä ajoa eikä kategoriaa. Tavallista viivästettyä seinähyppyä käytetään Any%:ssa | MOVES | 3 | tekemättä, ajoa ei löytynyt |
| 5 | **Underwater wall jump** ja Fish Tank Climb | Seinähyppy veden alla ilman Gravitya, yhdellä seinällä. Hyppy on ajoitettava paljon tarkemmin kuin kuivalla. | [wiki: Fish Tank Climb](https://wiki.supermetroid.run/Fish_Tank_Climb); 14% GrappleChargeless ja 13%: [bobbob, 13% Chargeless](https://archive.org/details/super_metroid_13_chargeless_22658) | ROUTES | 5 | tehty: 5 tasoa. Hi-Jumpilla +3,5–4,0 px/hyppy (tasot 1–4), ilman +1,0 px/hyppy (taso 5) |
| 5 | **Hell run** | Kuljetaan Norfairin kuumissa huoneissa ilman Variaa niin nopeasti, ettei energia lopu. | [wiki: RBO](https://wiki.supermetroid.run/RBO), [wiki: 14% Grapplebooster](https://wiki.supermetroid.run/14%25_Grapplebooster); RBO ja Low% | ROUTES | 4 | tehty |
| 5 | **Suitless Maridia** (liike vedessä ja hiekassa ilman Gravitya) | Edetään vedessä ja noustaan juoksuhiekasta ilman Gravitya hyppyjen, jäädytettyjen vihollisten ja pommien avulla. | [wiki: 14%](https://wiki.supermetroid.run/14%25); Low% 14% ja [Max% Suitless](https://www.speedrun.com/super_metroid_category_extensions/runs/y46087dz) | ROUTES | 4 | tekemättä |
| 5 | **Climbing with frozen enemies** (enemy climbing) | Viholliset jäädytetään askelmiksi, ja niiden päältä hypätään ylöspäin. Super Missile pudottaa seinällä kulkevat viholliset alas. | [wiki: 14%#Enemy Climbing](https://wiki.supermetroid.run/14%25#Enemy_Climbing); [14% Ice, 47:35](https://www.youtube.com/watch?v=XVRbbqneczU), [14% Chargelice](https://archive.org/details/chargelice) | ROUTES | 5 | tekemättä |
| 5 | **Crouch jump clip, Puyo clip ja forced stand** (ceiling clip) | Samus nousee seisomaan tai hyppää jäädytetyn vihollisen päältä niin, että hän jää osittain katon lohkoon ja pääsee sen läpi. | [wiki: Clipping](https://wiki.supermetroid.run/Clipping), [wiki: Wrecked Ship Main Shaft](https://wiki.supermetroid.run/Wrecked_Ship_Main_Shaft); Any% PRKD, Low% Ice, 100% | CLIPS | 3 | tehty: 3 tasoa. Kyykkyhypyn rako 35–36 px, X-Rayn pakotettu nousu 23–28 px |
| 5 | **Mochtroid clip** | Mochtroid tarttuu Samukseen ja jäädytetään siihen. Sen avulla päästään katon läpi ilman Speediä. | [wiki: Botwoon Hallway](https://wiki.supermetroid.run/Botwoon_Hallway); [14% Ice](https://www.youtube.com/watch?v=XVRbbqneczU), [14% xIce](https://archive.org/details/super_metroid_14_xice) (reitin vaatimuksissa) | CLIPS | 3 | tehty: 3 tasoa. Rako 20 px, alas-ikkuna 1–3 ruutua, 4 jääsädettä |
| 5 | **Grapple-bomb hanging** | Pommi räjäytetään Grapplessa roikkuessa. Samus jää tilaan, jossa juoksunopeus säilyy, ja shinespark latautuu lyhyessä tilassa. | [wiki: Grapple-Bomb Hanging](https://wiki.supermetroid.run/Grapple-Bomb_Hanging); [14% Grapplebooster, bobbob](https://archive.org/details/super_metroid_grapplebooster) | SPARKS | 3 | tekemättä |
| 6 | **Blue suit** | Sininen tila jää päälle ilman juoksua, esim. kun Draygon kuolee kesken sparkin tai Crystal Spark päättyy. Samus rikkoo lohkoja ja vihollisia kävellen. | [wiki: Blue Suit Glitch](https://wiki.supermetroid.run/Blue_Suit_Glitch); Any% PRKD ja KPDR, [RBO, CF spark](https://www.speedrun.com/supermetroid/runs/yl23ddnz) | SPARKS | 4 | tehty |
| 6 | **Yellow suit, flash suit ja sen kuljetus** (shinespark suit, spark suit) | Sparkin tila jää varastoon ja laukaistaan myöhemmin missä vain. Saadaan Crystal Flashista hississä tai Draygonin otteessa sekä Draygonin ammusten alivuodosta. | [wiki: Shinespark Suit](https://wiki.supermetroid.run/Shinespark_Suit); RBO, 14%: [GrappleChargeless](https://www.twitch.tv/videos/444848419), [13% IcePb](https://www.youtube.com/watch?v=TEO3GUftnTY) | SPARKS | 4 | tehty (flash suit 4 tasoa; yellow suit erikseen) |
| 6 | **Slope spark** | Vihollinen osuu eteenpäin liikkuvaan Samukseen, joka tekee damage boostin takana olevaan mäkeen ja laukaisee sparkin heti laskeutuessaan. Sparkin tila jää varastoon (flash suit). | [wiki: Shinespark Suit#Slopes](https://wiki.supermetroid.run/Shinespark_Suit#Slopes); [14% Speedboots](https://archive.org/details/super_metroid_14_speedboots), [Low%-ajo 2026](https://www.speedrun.com/supermetroid/runs/y684wnjz) | SPARKS | 3 | tehty |
| 7 | **Moondance** ja ice moondance (floor clip) | Moonfall toistetaan jopa 176 kertaa, kunnes putoamisnopeus vie Samuksen lattian läpi. Jään avulla sama onnistuu lyhyemmin. | [wiki: Moondance](https://wiki.supermetroid.run/Moondance); RBO, 136% GT Code: [bobbob, Max% GT PAL](https://archive.org/details/super_metroid_max_gt_pal); [No Animal Tech](https://www.speedrun.com/super_metroid_category_extensions/runs/m7l22w5y) | CLIPS | 2 | tekemättä |
| 7 | **X-mode** (mm. Jesuswalk) | X-Ray avataan juoksunappi pohjassa sillä ruudulla, jolla osuman isku loppuu. Samus kävelee ilmassa ja voi ladata sparkin. | [wiki: X-Mode](https://wiki.supermetroid.run/X-Mode); Low% (14%): [14% xAmmo](https://www.twitch.tv/videos/457656761); Max% GT Code (reittikuvaus) | GLITCHES | 3 | tekemättä |
| 7 | **Superjump** | X-modessa laukaistu pystysuora spark vapautetaan juoksunapista. Samus lentää niin nopeasti, että menee lohkojen läpi, ja saa samalla blue suitin. | [wiki: X-Mode#Superjumps](https://wiki.supermetroid.run/X-Mode#Superjumps), [ShinyZenin RTA-menetelmä](https://www.twitch.tv/videos/658922496). [wiki: 14% xChargeless](https://wiki.supermetroid.run/14%25_xChargeless) kuvaa 11 superjumpin reitin, mutta sen pohjana on teoria-TAS. Valmista ajoa ei löytynyt | GLITCHES | 2 | tekemättä, ajoa ei löytynyt |
| 7 | **R-mode** | Vihollinen vie energian nollaan huoneenvaihdossa, ja varatankit täyttävät sen. Juoksunappi pidetään pohjassa loppuun asti, jolloin X-Rayn tila jää päälle ja Samus voidaan pakottaa seisomaan katon sisään. | [wiki: R-Mode](https://wiki.supermetroid.run/R-Mode); **vain Low%**: [14% xSpeed](https://www.youtube.com/watch?v=m3LO2zEYl-U), [14% xGravity](https://archive.org/details/super_metroid_xgravity), [14% xChargeless](https://archive.org/details/super_metroid_xchargeless) | GLITCHES | 3 | tekemättä |
| 7 | **G-mode** | Kuten R-mode, mutta juoksunappi vapautetaan muutaman ruudun ikkunassa täytön loppuessa. Huoneen lohkot lakkaavat toimimasta: portit eivät synny, kuumuus ei vahingoita ja hiekan läpi pääsee. | [wiki: G-Mode](https://wiki.supermetroid.run/G-Mode); Low%: [14% xGrapple](https://archive.org/details/super_metroid_14_xgrapple), [RBO low%](https://www.youtube.com/watch?v=ux9QEKGVPgY); muut: [All Gates RTA](https://youtu.be/4aZi6F1npC8), [Dashless](https://www.speedrun.com/super_metroid_category_extensions/runs/yd3w19jz) | GLITCHES | 3 | tekemättä |
| 8 | **Grapple clip** | Grapple-lohkon tai vihollisen avulla Samus työntyy lattian, seinän tai katon läpi; lähde ei kerro tarkkaa tapaa. Grapple supersinkissä heilahdus purkaa putoamisnopeuden katon. | [wiki: Grapple Clipping](https://wiki.supermetroid.run/Grapple_Clipping) (tynkä), [wiki: Grapple Supersink](https://wiki.supermetroid.run/Grapple_Supersink) ("unsure how easy RTA"). Ei osumia 11 747 ajon kommenteissa | CLIPS | mitataan | tekemättä, ei lähdettä ihmisen ajosta |
| 8 | **Frog Speedway with Wave and Spazer** | Wave ja Spazer (tai Plasma) täyttävät huoneen lohkojen käsittelyn, ja speed-lohkojen läpi pääsee ilman Speediä. | [wiki: Frog Speedway](https://wiki.supermetroid.run/Frog_Speedway): mainittu vain randomizer-osiossa | CLIPS | mitataan | tekemättä, ei lähdettä ihmisen ajosta |
| 8 | **Grapple teleport** | Huone vaihdetaan Grapplen ollessa kiinni. Uudessa huoneessa Samus siirtyy vanhan kiinnityskohdan koordinaatteihin. | [wiki: Grapple Teleportation](https://wiki.supermetroid.run/Grapple_Teleportation) (tynkä). Ei osumia ajojen kommenteissa | GLITCHES | mitataan | tekemättä, ei lähdettä ihmisen ajosta |
| 8 | **GT code** (Golden Torizo code) | A, B, X ja Y pohjassa Golden Torizon huoneeseen: Samus saa lähes kaikki esineet, 700 energiaa ja kaikki säteet. | [wiki: Golden Torizo Code](https://wiki.supermetroid.run/Golden_Torizo_Code); GT Classic, Any% GT Code: [14:49](https://youtu.be/d5HxD4SBAos), Max% GT Code | GLITCHES | 1 | tekemättä |
| 8 | **Out of bounds ja doorskip** | Tauko avataan oikealla ruudulla oven kohdalla, jolloin huone ei vaihdu ja Samus putoaa kartan ulkopuolelle. Sieltä päästään alueisiin ohi ovien. | [wiki: Doorskip](https://wiki.supermetroid.run/Doorskip); Any% Glitched: [8:37](https://www.youtube.com/watch?v=F_52xJfYLzs), [Low% Glitched](https://www.speedrun.com/supermetroid/runs/yog9dl5m). Kielletty tavallisissa kategorioissa | GLITCHES | 2 | tekemättä |
| 8 | **Spacetime beam** (wrong warp, spacetime reset) | Kaikki säteet paitsi Wave valitaan yhtä aikaa. Laukaus kirjoittaa muistin yli: huone vaihtuu lohkoista (wrong warp), tai esineet ja pomot palaavat. | [wiki: Spacetime Beam](https://wiki.supermetroid.run/Spacetime_Beam); [Any% GT Code, Zoast 14:10](https://www.youtube.com/watch?v=IFTRpBCeY7A), [Any% Spacetime](https://www.twitch.tv/videos/514884557), [NG+ Spacetime](https://youtu.be/Eyj4EquMfBs) | GLITCHES | 1 | tekemättä |
| 8 | **Chainsaw beam** | Wave, Spazer ja Plasma ilman Icea. Vahingoittaa vihollisia vain Power Bombin räjähdyksen aikana. | [wiki: Chainsaw Beam](https://wiki.supermetroid.run/Chainsaw_Beam): vain teknistä kuvausta. Ei osumia ajojen kommenteissa | GLITCHES | mitataan | tekemättä, ei lähdettä ihmisen ajosta |

Pois jäävät: täysi arbitrary code execution (vain TAS), god block ja gold block (vaativat tallennuksen ja kartan ulkopuolisen muistin), Bomb
Torizo skip ja extended knockback clip (vain PAL-versiossa), L+R wall jump (ei onnistu alkuperäisellä ohjaimella), corner boost ja muut vain
TASissa nähdyt, Samus Eater teleport ja muut vain randomizerissa käytetyt sekä pelkkä reittitieto (elevator pause, ovien kohdistus).

#### Tila ja tallennus

Laajennettu ROM ja uudet sivut tulivat päähaaraan versiossa 3.5.0.

- **ROM on 4 megatavua** (johtajan päätös 28.12.2026). Tarve on noin 130 kt: arviolta 181 tasoa, joiden kentät ja mallit vievät keskimäärin
  435 tavua, sekä koodi, noin 640 tavua tekniikkaa kohti. Alkuperäiseen 3 megatavun ROMiin mahtui noin 86 kt, siitä yli puolet pieninä palasina. Uusi osa on
  pankeissa $E0-$FF. BPS-patch ei juuri kasva. Kaikki vanhat flash-kortit eivät ehkä tue näin suurta LoROMia.
  Rakennus pysähtyy, jos ROMin koko, otsikon kokotavu tai tarkistussumma on väärin. Laajennettu ROM on kokeiltu snes9x-ytimellä ja
  Mesenillä. Mesenissä ajettiin valikosta Training Groundsiin ja kolme mallisuoritusta maaliin.
- **Paikat:** 112 tekniikkaa ja lopputasoa (oli 36), siis 560 huonetta. Vanhat numerot 0-179 eivät muutu.
- **Ennätykset:** lohkot 1 ($70:1400) ja 2 ($70:1480) säilyvät tavulleen samoina. Uudet ennätykset ovat lohkossa 3 ($70:1580-187F), jolla on oma
  tunniste ja summa. RAMissa taulukko on paikassa $7F:E800, koska se vie 1120 tavua.
- **Huonenumerot** eivät mahdu enää tavuun: maaliovelle tulo merkitään bitillä $4000, ja lopputasojen vaatimukset ovat sanoja.
- **Sivut:** JUMPS, BALL, SPEED ja TRICKS lukituksineen eivät muutu. Uudet ovat MOVES, ROUTES, SHOTS, CLIPS, SPARKS, BOSSES, TOURIAN ja
  GLITCHES. Kaikki nimet eivät mahdu riville, joten näkyvissä ovat ne, joiden joukossa avoin sivu on, ja lista näyttää sivun numeron. Tyhjä sivu ei näy.
- **Koodi:** vain pankeissa $80-$BF, koska muualla työmuisti ei näy osoitteissa $0000-$1FFF. Kentät ja nauhat siirtyivät laajennettuun osaan, ja
  pankeista vapautuneet noin 50 kt ovat paikkojen 36-111 koodille. Jokainen tekniikka saa pyytämänsä tilan (`; tila 768`). Vanhoilla on
  edelleen 1024 tavua kullakin.

### Tekninen toteutus

Tarkistettu disassemblystä ja uusimmasta V2-rakennuksesta 27.12.2026:

- **Lista ja huoneeseen siirtyminen** tehdään devmoden mallilla (`src/devmode.asm`): lista, suora lataus, Select tauolta ja nopea paluu
  kuolemasta. Yhteinen osa erotetaan, ei kopioida.
- **Mallisuoritus:** pelissä on valmiina alkuruudun esittelyjen toisto (`DemoInputObjectHandler`, pankki $91), joka syöttää napit ruutu
  ruudulta. Alkuperäisissä esittelyissä ovat jo bomb jump, shinespark, Crystal Flash ja charge-hyökkäykset, joten niistä saa mallin.
  Toisto käyttää oletusnappeja, joten pelaajan omat asetukset on ohitettava sen ajaksi.
- **Testit:** sama mallisuoritus ajetaan testissä. Näin jokainen taso todistetaan läpäistäväksi.
- **Wall jumpin palkki:** peli hyväksyy hypyn, kun Samus on ensin pyörinyt seinän vieressä poispäin ohjaten ja seinään on alle 8 pikseliä
  (`WallJump_Check`). Palkki lasketaan tästä ikkunasta.
- **Mockball** (mitattu pelissä): alas kahdesti ilmassa hyppynappi pohjassa painallusten välissä, ja sitten eteen. Ikkuna on 9 ruutua ennen
  laskeutumista: pallon on kosketettava lattiaa, kun muuttuminen on kesken. Mockball kulkee 5,25 pikseliä ruudussa ja tavallinen
  pallo 3,25, joten raon mureneva lattia erottaa ne.
- **Bomb jump** (mitattu pelissä): toinen pommi ensimmäisen räjähtäessä (ikkuna 6 ruutua) ja sitten yksi jokaisen nousun huipun jälkeen
  (noin 25 ruutua). Palkin ikkuna lasketaan jokaiselle pommille erikseen.
- **Shinespark:** lataus vaatii 30 laatan juoksun ja kestää 180 ruutua. Lento vie yhden energian ruudussa ja loppuu, kun energiaa on 29,
  joten kahden lennon huone antaa energiaa 199. Ajoitusta ei ole, joten palkin sijaan kerrotaan, mikä meni vikaan.
- **Lähtöviiva** toimii vain 8 laatan päässä alun korkeudesta, koska sama sarake voi olla kuilun yläpäässä.
- **Crystal Flash ja charge-hyökkäykset** eivät ole ajoituksesta kiinni. Palkin sijaan kerrotaan, mikä ehto puuttui. Crystal Flash: tasan L, R,
  alas ja ampumisnappi pohjassa sillä ruudulla, jolla räjähdys loppuu, energiaa enintään 50, varatankit tyhjät, 10 ohjusta, 10
  superohjusta ja 11 power bombia ennen laskemista. Samuksen on oltava täsmälleen räjähdyksen kohdalla. Charge-hyökkäys: power bombit
  valittuina, Chargen lisäksi vain yksi ase ja nappi pohjassa 120 ruutua. Hyökkäysten ammukset kulkevat lohkojen läpi, joten taulut
  vertaavat itse niiden paikkaan.
- **Gate glitch** (mitattu pelissä): sininen portti aukeaa säteellä noin 3–4 ruudun ajan juuri ennen kosketusta. Vihreä aukeaa vain
  yhdellä ruudulla, ja Samuksen on osuttava porttiin vauhdilla: pieni hyppy 2–5 pikselin päästä onnistuu aina, juosten vain noin joka
  kolmas. Vihreä vaatii, että nappi on portin vasemmalla puolella.
  Käyttäjän päätös 27.12.2026: vihreä portti pysyy tasolla 3, vaikka se on tarkempi kuin muiden tekniikoiden taso 3, koska se on
  oikea temppu.
- **X-Ray climb** (mitattu pelissä): käännöksen ikkuna on viisi ruutua, kaksi ennen X-Rayn irrotusta ja kaksi sen jälkeen. Neljä askelta
  nostaa yhden laatan. Huoneessa on oma ovi, joka sulkeutuu Samuksen päälle, ja seinästä pääsee aina pois kävelemällä.
- **Spring Ball -hyppy** tehdään kytkemällä Spring Ball päälle tauolla kesken hypyn. Tämä ei laske omiksi varusteiksi. Start painetaan heti
  hypyn alussa ja palloksi mennään kuvan himmetessä (31 ruutua), koska hyppy onnistuu vain, jos pallo nousee vielä kuvan palatessa.
  Ikkuna on enintään 13 ruutua, ja hyppy nousee noin kaksi kertaa niin korkealle kuin tavallinen.
- **Tallennus:** tallennuspaikkojen jälkeen on vapaana 3 260 tavua ($70:1324–1FDF). Ennätykset ovat kolmessa lohkossa
  ($70:1400, $70:1480 ja $70:1580–187F), ja jokaisella lohkolla on oma tunniste ja tarkistussumma. Tavallisen pelin tallennuksiin ei
  kosketa. Rikkinäinen lohko nollataan.
- **ROM-tila:** huoneiden tila luodaan latauksessa RAMiin ($7E:1ADD), ja otsikot pankissa $8F ovat yhteisiä samankokoisille huoneille.
  Huoneiden tiedot, PLM:t, paluureitit, kentät ja nauhat ovat pääosin laajennetun ROMin pankeissa $E0–$E9 (katso `src/muisti.asm` ja
  yllä "Tila ja tallennus").
- **RAM:** Training Grounds ja boss rush eivät ole koskaan yhtä aikaa päällä, joten pomojen muistia voi käyttää uudestaan.

### Vaiheet

Kaikki neljä vaihetta julkaistiin yhdessä versiossa 3.0.0 käyttäjän luvalla 27.12.2026. Vaikeus on yhä arvio, ja sitä säädetään
palautteen mukaan.

| Vaihe | Sisältö | Valmis, kun |
|---|---|---|
| 1. Kokeilu | Valikko, lista ja wall jumpin tasot 1 ja 2. Palkki, napit, hidastus ja mallisuoritus | **Tuntuuko harjoittelu hyvältä** |
| 2. Erä 1 | Neljä tekniikkaa, ennätysten tallennus ja omat varusteet | **Pelaat 20 huonetta**, sitten julkaisu |
| 3. Erä 2 | Short charge ja vaikeat hypyt | **Pelaat 20 huonetta**, sitten julkaisu |
| 4. Erä 3 | Seinien läpi ja taistelutemput | **Pelaat 20 huonetta**, sitten julkaisu |

### Riskit

- **Hidastus** ei saa hukata painalluksia, jotka osuvat ohitettuun ruutuun. Musiikki soi normaalilla nopeudella.
- **Takaisin käveleminen** voi olla hidasta korkeissa huoneissa. Tasot pidetään lyhyinä, ja asia arvioidaan jo vaiheessa 1.

## V4: uudet ominaisuudet (4.0.0)

Käyttäjän valinnat 28.12.2026: Varjo-Samus, erilaiset välihuoneet, haamu, sekoitus ja HARD-pomot tavalliseen peliin. Toteutettu ja
julkaistu versiona 4.0.0. README ja julkaisuteksti eivät kerro Varjo-Samuksesta.

Käyttäjän päätökset 28.12.2026:

- **Reitti Varjo-Samukseen:** välihuoneisiin on piilotettu kolme vihjettä. Kun ne on löytänyt, viimeisessä käytävässä ennen Mother
  Brainia aukeaa salainen reitti.
- **Varjo seuraa:** Varjo-Samus vilahtaa välihuoneissa kierroksen aikana, joka kerta lähempänä.
- **Varjo oppii:** se suosii asetta, jolla pelaaja on tehnyt kierroksella eniten vahinkoa.
- **Salaisuudet:** välihuoneiden piiloissa on vain vihjeitä, ei energiaa eikä ammuksia. Vihjeiden paikat arvotaan joka kierroksella.
  Osaan pääsee perustekniikoilla ja osaan vaikeilla, ja joskus vihje on helposti löydettävissä. Esimerkki vaikeasta: hajoavan
  kattopalan takaa pääsee ylöspäin, ja siellä pitää tehdä mockball. Jokainen arvottu vihje on saatavissa niillä kyvyillä, jotka
  pelaajalla sillä kierroksella on.
- **Vihjeet kierroksella:** kaikki kolme on löydettävä samalla kierroksella. Kuolema nollaa ne.
- **Välihuoneet:** kaikki yhdeksän tehdään, ja jokainen sopii pomon alkuperäisen alueen teemaan.
- **Varjo-Samuksen taistelu:** NORMALissa hitaampi ja vähemmän vahinkoa, HARDissa lisäksi raivovaihe, jossa varjo irtoaa peilikuvasta
  kokonaan. Kuolemasta kierros alkaa alusta. Voitosta energia ja ammukset täyttyvät ennen Mother Brainia.
- **Valintajalustat** tulevat uusiin välihuoneisiin, ja nykyinen halli jää pois. Kierros ei pitene.
- **HARD-pomot tavallisessa pelissä:** kaikki kuten boss rushin HARDissa, myös pimeys.
- **Sekoituksen koodi:** koodi määrää huoneet, joten kaverit voivat pelata saman sarjan.
- **Musta puku:** Varjo-Samuksen voittaja saa sen boss rushiin ja Training Groundsiin. Voiton jälkeen valikkoon ilmestyy kytkin, joka
  tallentuu.
- **Haamu:** listan kytkimessä on kolme asentoa: pois, oma paras suoritus ja mallisuoritus. Viimeisimpien ennätysten haamut
  tallentuvat niin kauan kuin tilaa riittää, ja vanhimmat poistuvat. Ennätykset ja tavalliset tallennukset eivät saa muuttua.
  - Tekniikka (`src/tg/haamu.asm`): paikka ja asento joka neljännellä ruudulla lähtöviivasta, toisto tasoittaa välit. Näyte on
    vauhdin muutos, yleensä yksi tavu. Neljä ruutua oli malleilla mitattuna tihein väli, jolla tilaa kuluu vähän: noin 20 tavua sekunnissa.
  - Tallennusmuistissa on 1752 tavua omalla summalla ($701900-): noin 90 sekuntia yhteensä. Sitä pidempi suoritus jää ilman haamua.
    Haamu tulee vain uudesta ennätyksestä, ei vapaalta tasolta, lopputasoista eikä pomohuoneista.
  - Kuva tulee Varjo-Samuksen piirrosta sinertävällä paletilla. Kraidin ja Mother Brainin huoneissa haamua ei ole: pomo tarvitsee
    samat laatat ja paletit. Ohjeruutu kertoo, mikä haamu huoneessa on.
  - Mallien haamut (`mallit/haamut/`) tekee `testit/haamutekija.py`, ja `test_tg_mallit` huomaa, jos malli muuttuu mutta haamu ei.
- **Sekoituksen vaikeus:** pelaaja valitsee helpot (tasot 1–2), keskitason (1–4) tai kaikki tasot. Sama koodi ja vaikeus antavat
  kaikille samat huoneet.

**Ehto (käyttäjä):** tavallinen peli pysyy alkuperäisenä. Ainoa poikkeus on erikseen valittava peli HARD-pomoilla.
`testit/test_peruspeli.py` ajaa samat napit alkuperäiseen ROMiin ja modiin ja vertaa työmuistia ruutu ruudulta jokaisen kymmenen
pomon huoneessa. Raja: modi voi hidastua raskaassa huoneessa muutaman ruudun enemmän (mitattu 28.12.2026: Kraid 4 ja Crocomire 2
ruutua 1 500 ruudussa, muut 0). Testi ei kata pomojen kuolemia, loppuvaiheita eikä muita huoneita.

| Ominaisuus | Ehdotus | Tekniikka |
|---|---|---|
| **Sekoitus** (Training Grounds) | Kymmenen arvottua huonetta peräkkäin yhdellä kellolla. Kuolema aloittaa huoneen alusta, kello käy | Lopputasojen osien ketju, kello ja ennätys käyvät pohjaksi |
| **Haamu** (Training Grounds) | Paras suoritus juoksee vieressä läpikuultavana. Kytkin listalla. Vaihtoehtona mallisuorituksen haamu | Nauhoitetaan paikka ja asento. Tallennustiedostossa on tilaa vain noin yhdelle minuutille, joten vain viimeisimmät haamut säilyvät |
| **Välihuoneet** | Yhdeksän väliä, jokaisella oma huone ja tunnelma, joka enteilee seuraavaa pomoa | Hallin ovi, valinta, jalustat ja valo siirtyvät uusiin huoneisiin ja toimivat huoneen numeron mukaan. Pankissa $8F on vähän tilaa: otsikko tehdään RAMiin kuten Training Groundsissa |
| **HARD-pomot tavalliseen peliin** | Valinta uuden pelin alussa. Se tallentuu tallennuspaikkaan kuuluvana eikä vaihdu kesken pelin | Tehty, ks. "HARD-pomot tavallisessa pelissä" alla |
| **Varjo-Samus** | Salainen 11. pomo viimeisessä käytävässä ennen Mother Brainia. Matkii ensin peilikuvana ja irtoaa ragessa. Käyttää pelaajan aseita ja suosii eniten käytettyä | Itsenäinen varjo onnistuu, ks. "Varjon piirtokoe" alla. Peilikuva jää taistelun alkuun ja NORMALiin |

### Välihuoneet

Huone noudattaa pomon alkuperäisen alueen ulkoasua. Jos kuvaus ja alueen teema ovat ristiriidassa, teema voittaa.

| Ennen pomoa | Alue | Huone |
|---|---|---|
| Spore Spawn | Brinstar | Umpeen kasvanut Chozo-kasvihuone, itiöitä ilmassa |
| Kraid | Brinstar, Kraidin luola | Luola, jonka lattia tärisee askelten tahdissa |
| Crocomire | Norfair | Romahtanut silta, alhaalla hehkuva happo |
| Phantoon | Wrecked Ship | Hylyn käytävä, jossa valot sammuvat yksi kerrallaan |
| Botwoon | Maridia | Putki veden alla. Jokin pitkä ui lasin takana |
| Draygon | Maridia | Hiekkaan hautautunut sali ja rikkinäisiä tykkejä |
| Golden Torizo | Lower Norfair | Patsassali. Yksi patsas puuttuu jalustaltaan |
| Ridley | Lower Norfair | Hissikuilu Norfairin syvyyksiin, kynnenjälkiä seinissä |
| Mother Brain | Tourian | Nykyinen pimeä käytävä. Jalustat (HARD) ennen sitä. Salainen reitti Varjo-Samukseen |

Huoneet eivät satuta, eikä kello käy niissä.

Tekniikka (koodi kansiossa `src/vali/`, kartat `huoneet/vali_<n>.txt`, asetukset `huoneet/LUEMINUT.md`):

- `BR_Pomo` on myös välihuoneen numero. Jalustat, viestin paikka, valo, musiikki, vihjeiden paikat ja tehoste tulevat kartasta.
  Valintahuoneen oikea ovi on harmaa, kunnes jalustalta on valittu; sitten siitä tulee tavallinen sininen ovi.
- **Vihjeet:** kierroksen alussa arvotaan kolme eri huonetta huoneista 1–8 ja se, missä niistä vihje on helpossa, missä
  perustekniikan ja missä vaikeassa paikassa. Joka kierroksella on siis yksi kutakin. Testit lukitsevat paikan muuttujalla
  `BR_VihjeLukko`.
- Jokaiseen paikkaan pääsee ja sieltä pääsee pois ilman mitään arvottavaa kykyä. Hi-Jumpia ei tarvita missään.
- **Salainen reitti:** kun kolmas vihje on löydetty, huoneen 9 lattia murenee Samuksen edestä, ja alempana on toinen ovi (`Ovi_Varjo`).
  Sieltä pääsee tasoja pitkin takaisin, joten reitti ei pakota taisteluun.
- **Varjon vilahdukset** (`vilahdus.asm`): varjo seisoo joka huoneessa ja pakenee, kun Samus tulee lähelle. Huoneessa 1 se lähtee
  120 pikselin päästä ja huoneessa 9 vasta 36:n. Huoneessa 9 varjo putoaa aukkoon, kun salainen reitti on auennut. Se ei koske
  Samukseen, eikä siihen voi osua.
- Hylyn valot vain himmenevät, porras kerrallaan. Nopeaa välkyntää ei ole missään huoneessa, koska se on vaarallista valoherkille.

### HARD-pomot tavallisessa pelissä

- Uuden pelin vaikeus valitaan asetusvalikossa rivillä START GAME vasemmalla ja oikealla. Tallennetun pelin vaikeutta ei voi vaihtaa:
  rivillä lukee HARD, jos peli on aloitettu sillä, ja muuten ei mitään. SAMUS DATA -ruudussa sana HARD on paikan nimen alla
  (`V2_NaytaHardTallennukset`). Kopiointi- ja poistonäkymissä sitä ei ole.
- `V2_PeliValinta` on koko pelin vaikeus. `BR_Vaikea` on 1 vain elossa olevan pomon huoneessa (HARD-pomotaisteluissa). Muualla
  peruspelissä ovat käytössä alla olevat peruspelin HARD-ominaisuudet.
- Merkintä on osoitteessa `$701330`, 4 tavua tallennuspaikkaa kohti, paikkojen ulkopuolella. Se on sidottu paikan tarkistussummaan,
  joten se lakkaa olemasta voimassa, jos muu ROM tallentaa samaan paikkaan. NORMAL-peli ei kirjoita tallennusmuistiin mitään uutta.
- Pomon vahingon kerroin ja yhden osuman raja päätellään huoneesta (`V2_HuoneenPomo`); tavallisten vihollisten vahinkokerroin toimii
  erikseen sen ulkopuolella.
- **Bomb Torizo peruspelin HARDissa (käyttäjän päätös 29.12.2026):** kevyempi kuin Boss Rushissa (`BR_Tila == 0`): vahinko 2×
  (kosketus, pallo ja pommi 16, ääniaalto 20), kunto 1200, raivo/vatsa 500 ja pää 150. Kattoliikkeet ja katosta pudotusraja (400)
  pysyvät samoina. Boss Rush HARD, Devmode ja Golden Torizon huoneen Bomb Torizo eivät muutu.
- **Tavalliset viholliset (vahinko ja HP):** 1,75× vahinko (osumat ja ammukset, ei ympäristövahinko) ja 0,9× HP. Poikkeukset:
  10 pomoa, pomohuoneiden apuviholliset, Ceresin Ridley, Mini-Kraid ja Tourianin Metroidit.
- **Tavallisten vihollisten nopeus:** liike ja tekoäly 1,125× nopeampia. Koskee myös Mini-Kraidia ja Tourianin Metroideja liikkeessä;
  ei pomohuoneita, ei Ceresin Ridleytä, ei hissejä, alusta, eläimiä eikä välivideoita.
- **Täyden energian sädebonus:** täydellä pääenergialla (100 %, ei vaadi varatankkeja) lataamattomat ja ladatut säteet välkkyvät
  valkoisina ja tekevät 1,25× vahinkoa laukaisuhetken mukaan. Ei käytössä HARD-pomotaisteluissa.
- **Vaaralliset alueet (Norfair, Wrecked Ship, Maridia, Tourian):** kaikkien värien hidas valoisuuspulssi 1,0× ja 0,85× välillä.
  Ei käytössä HARD-pomotaisteluissa.
- **Täyttöasemat:** kysyvät vahvistuksen (YES/NO) ja kertovat hinnan. Energy Recharge maksaa 1 ohjuksen per 3 HP, ja Missile Reload
  maksaa 1 HP per tavallinen ohjus ja pysähtyy 1 HP:hen. Alus täyttää yhä ilmaiseksi.
- **Pakoajat:** Ceres 0:45 (1:00 sijaan) ja Zebes 2:00 (3:00 sijaan).
- **Kuolemalaskuri (0–999):** tallentuu heti kuolemassa SRAMiin, nollautuu uudessa pelissä ja poistossa sekä kopioituu kopioinnissa.
  Näkyy SAMUS DATA -ruudussa, taukovalikossa ja loppuruudussa.
- **Muuttumattomat tilat:** NORMAL-peli, Boss Rush, Training Grounds ja HARD-pomotaistelut pysyvät muuttumattomina.
- Power bomb hajottaa HARD-Spore Spawnin myrkkypilven. Räjähdys ja pilvi tarvitsevat samat HDMA-kanavat, ja ilman tätä räjähdys ei
  näkynyt ja energialukema katosi. Boss rushissa power bombeja ei vielä ole Spore Spawnin aikaan.
- Testit: `testit/test_hardpeli.py` (pomot) ja `testit/test_hardpeli_kulku.py` (tallennus aluksella pomojen välissä, pomohuoneiden
  toiset ovet, pako ja lopputekstit). Kokonaista peliä ei ole pelattu HARDina alusta loppuun.

### Varjo-Samuksen taistelu

- Koodi on kansiossa `src/varjo/`, ja kaikki säädettävät arvot ovat tiedostossa `asetukset.asm`. Reitti on ovi `Ovi_Varjo`, joka vie
  huoneeseen `Huone_Varjo` (`huoneet/varjo.txt`). Huone on symmetrinen, koska varjo on Samuksen peilikuva. Kello ei käy siellä.
- Varjo on pelin tavallinen vihollinen, joten kaikki ammukset osuvat siihen tavalliseen tapaan. Kuvan piirtää huoneen koodi.
- **Kulku:** peilikuva pimeässä, sitten valot ja musiikki. Varjo peilaa Samuksen liikkeet ja vastaa tämän laukauksiin. Valkoinen
  välähdys varoittaa, ja varjo irtoaa hyökkäykseen: juoksu, hypyt, sarjatuli tai pallo ja pommit. Sen jälkeen se palaa näkyvästi
  liikkuen peilikuvaksi (ei katoa eikä teleporttaa). Jos Samus jää huoneen keskelle, peilikuva osuisi häneen, joten varjo siirtyy
  sivulle seinän viereen ja hyökkää sieltä.
- **NORMAL:** kunto 10 000, ja peilikuva laahaa 14 ruutua Samuksen perässä. Varjo hyppää lähestyvän laukauksen yli ja hyökkää heti sen
  jälkeen, joten paikallaan ampuminen ei riitä. **HARD:** ei väistöä, mutta kunto 16 000, tarkka peilikuva, nopeammat
  hyökkäykset ja kaksinkertainen vahinko. Kunnosta 7 000 alkaa raivo: valot sammuvat, varjo ei enää peilaa ja sillä on uusi syöksy.
- **Ase:** säde, ohjus, superohjus tai pommit sen mukaan, millä pelaaja on tehnyt kierroksella eniten vahinkoa (`VS_AseVahinko`). Se
  valitsee laukaukset ja painottaa hyökkäyksiä. Säde näyttää samalta kuin pelaajan oma. Tasatilanteessa ase on säde.
- **Voitto:** energia, varatankit ja ammukset täyteen, ja ovi Mother Brainiin aukeaa. **Kuolema:** kierros alusta.
- **Mitattu vaikeus** (28.12.2026): ohjain, joka näkee varjon 14 ruutua myöhässä. Keskiarvot, NORMAL 8 ja muut sarakkeet 5 taistelua:

  | Ohjain ja ase | NORMAL | NORMAL ennen väistöä | HARD |
  |---|---|---|---|
  | Seisoo, ladattu säde | 45 s, vahinko 452 | 34 s, 300 | 56 s, 1362 |
  | Seisoo, ohjukset | 67 s, 912 | 33 s, 467 | 73 s, 2346 |
  | Seisoo, superohjukset | 46 s, 926 | 19 s, 451 | 57 s, 2374 |
  | Väistää, ladattu säde | 72 s, 596 | 34 s, 251 | 109 s, 2626 |
  | Väistää, ohjukset | 88 s, 894 | 50 s, 447 | 110 s, 2759 |
  | Väistää, superohjukset | 67 s, 893 | 29 s, 459 | 93 s, 3348 |
- **Musta puku** (`src/varjo/puku.asm`): ensimmäinen voitto pukee sen heti, ja asetusvalikkoon ilmestyy rivi BLACK SUIT. Silloin
  valikon rivit ryhmittyvät tiiviimmin, jotta kaikki kahdeksan mahtuvat tasavälein. Valinta on osoitteessa `$70133C`, tallennuspaikkojen ulkopuolella. Pelin omaa palettia ei muuteta: NMI kirjoittaa sen päälle tumman kopion.
- Testit: `testit/test_varjotaistelu.py`, `testit/test_puku.py` ja `testit/test_varjo.py` (piirto).

### Sekoitus

- Listan alin rivi ROOM MIX avaa oman sivun: aloitus, vaikeus (`1-2 EASY`, `1-4 MEDIUM` tai `ALL`), koodi (eräkirjain ja neljä numeroa,
  esim. `A1234`), uusi koodi ja paras aika. Koodi `src/tg/sekoitus.asm`.
- Koodi ja vaikeus määräävät huoneet: kymmenen eri tekniikkaa ja kustakin yksi taso. Lopputasot ja piilotetut tekniikat eivät ole mukana,
  X-Ray Climbin jatkotasot vain vaikeudella `ALL`, ja glitchiä vaativat tekniikat (`GLITCHIT` tiedostossa `tyokalut/tg.py`) jäävät pois
  helpoimmasta vaikeudesta (`1-2 EASY`).
- Etukirjain (`A`–`Z`) valitsee jäädytetyn huone-erän (`SEKOITUS_ERAT` tiedostossa `tyokalut/tg.py`), joten vanhat koodit antavat aina
  samat kymmenen huonetta ja niiden ajat säilyvät, vaikka myöhemmissä versioissa lisätään uusia tekniikoita (uudet saavat seuraavan
  kirjaimen; versiossa 4.1.0 on käytössä erät `A` ja `B`).
- Kello käy huoneesta toiseen kuten lopputasossa. Ovi vie eteenpäin vasta läpäistystä huoneesta eikä koskaan taaksepäin. Vapaalla
  tasolla 1 riittää yksi onnistuminen (paitsi `kraidquick_1`, joka vaatii Kraidin kaadon), ja CLEAR häviää siellä kahdessa sekunnissa,
  jotta se ei peitä matkaa ovelle. Kuolema aloittaa huoneen alusta myös tasoilla 1-3, ja ensimmäisessä huoneessa myös kello alkaa alusta.
- Huoneiden omat ennätykset eivät muutu. Sekoituksen 20 viimeisintä parasta aikaa (6 tavua kukin: avain, kirjain ja aika) ovat
  osoitteessa `$701880`. Hidastus ja omat varusteet estävät ennätyksen.
- Testit: `testit/test_tg_sekoitus.py`. Arvonta on myös Pythonilla (`arvo_sekoitus` tiedostossa `tyokalut/tg.py`).

### Varjon piirtokoe

Toinen, itsenäisesti liikkuva Samus piirrettiin 600 ruudun ajan (28.12.2026, haara `feat/v4-varjokoe`, ei yhdistetä). Se vie 1 kt
videomuistia ja siirron joka ruudulla.

| Huone | Hidastuneita ruutuja ilman varjoa | Varjon kanssa |
|---|---|---|
| Viimeinen käytävä | 0 | 0 |
| Bomb Torizo | 1 | 5 |
| Ridley, HARD | 40 | 119 |

Käytävässä laskenta kasvoi keskimäärin 99 juovasta 112:een ja siirrot päättyivät juovalla 249, kun raja on 261. **Rajaus:** varjo ei
kuulu pomojen huoneisiin. Mother Brainin huoneesta ei ole kelvollista mittausta.

## Avoimet kysymykset

V4:stä ei ole avoimia kysymyksiä. Vaikeus ja vihjeiden löydettävyys arvioidaan pelaamalla.

Ei avoimia kysymyksiä V1:stä. Varatankkien mukanaolo on oletus, jonka voi muuttaa.

Vaikeutetuista pomoista tutkimatta tai ilman testiä:

- **Ilman ammuksia:** HARD-Draygonia ei voi enää voittaa Grapplella, mutta ladattu säde riittää. Automaattinen pelaaja
  (`testit/pelaajat.py`) voittaa HARD-Draygonin alusta loppuun ja HARD-Mother Brainin toisen vaiheen pelkillä napeilla, ja testit
  (`testit/test_ilman_ammuksia.py`) todistavat sen. Mitattu 28.12.2026 niin, että energia (1499) ja varatankit (400) ovat taistelun
  alussa täynnä:

  | Taistelu | Säteet | Vahinko laukauksesta | Voitot | Kesto | Energiaa jäljellä |
  |---|---|---|---|---|---|
  | Draygon | Kaikki | 300 | 16/16 | 107-159 s | 510-1135 |
  | Draygon | Spazer puuttuu | 180 | 6/6 | 165-233 s | 27-758 |
  | Draygon | Spazer ja Ice puuttuvat | 150 | 5/6 | 194-265 s | 112-330 |
  | Draygon | Spazer ja Wave puuttuvat | 90 | 0/6 | energia loppuu 252-300 s kohdalla, noin puolet kunnosta jäljellä | 0 |
  | Mother Brain, 2. vaihe | Plasma | 900 | 24/24 | 43-94 s | 107-1351 |
  | Mother Brain, 2. vaihe | Plasma puuttuu, Spazer | 300 | 0/4 | energia loppuu 98-122 s kohdalla, 4400-10100 kunnosta 20000:sta jäljellä | 0 |

  Häviöt koskevat tätä pelaajaa, joka ei väistä kaikkea, eivätkä todista taistelua mahdottomaksi. Niissä kyky puuttuu ja kaikki ammukset
  ovat loppu yhtä aikaa. Tasapainoa ei ole muutettu.
- **Testien kattavuus:** HARD-pomojen koodia rikottiin tahallaan poistamalla aliohjelmakutsuja yksi kerrallaan, ja huomaamatta
  jääneille näkyville ja kuuluville vaikutuksille on lisätty testit. Haarojen ja muistiin tallennusten rikkomisia ei ole käyty läpi
  järjestelmällisesti.
