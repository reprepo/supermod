# Super Metroid -boss rush -modi: suunnitelma

Päivitetty 28.12.2026. Tila: V1, V2 (HARD) ja V3:n ensimmäiset 20 tekniikkaa (Training Grounds) ovat valmiit ja julkaistu
versiona 3.1.0 GitHub Releases -sivulla. Seuraavaksi tulevat laajennuksen loput tekniikat ja lopputasot.
Esittely ja käyttöohje pelaajalle: `README.md`.

## Päätetyt asiat

- **V1:** perus boss rush. **V2:** vaikeutetut pomot, valinnaisina. **V3:** Training Grounds,
  harjoittelutila tekniikoille.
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
- **Tila:** huonepankissa $8F on vapaana 5 733 tavua, mikä riittää neljän huoneen otsikoille. Kenttädata menee pankkiin $CE.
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
  puuttuvat. Tavallisen pelin taukovalikko on ennallaan.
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

Valikkoon tulee kytkin "vaikeutetut pomot". Linjaukset:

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

Käyttäjän päätökset 27.12.2026. Nykyiset 12 tekniikkaa julkaistaan ensin. Uudet kootaan haaraan `feat/v3-lisaa`.

| Erä | Tekniikat |
|---|---|
| A | Crouch jump ja down-grab, mid-air morph, damage boost, gravity jump, double bomb jump, speedball |
| B | Jatkuva wall jump, jatkuva vino bomb jump, ceiling bomb jump, moonfall, grapple jump, Kraid quick kill |
| C | Temporary blue, spike suit, crystal spark, murder beam ja X-Ray climbin jatkoksi ice clip |

- Listalla on 28 riviä. Ice clip ei saa omaa riviä, vaan se on X-Ray climbin tasot 6 ja siitä eteenpäin. Kago jää pois.
- Tasoja on viisi, paitsi murder beamissa ja crystal sparkissa kolme ja spike suitissa neljä.
- **Lista** on jaettu aiheittain neljälle sivulle: JUMPS, BALL, SPEED ja TRICKS. L ja R vaihtavat sivua. X-Ray climbin rivillä lukee, että
  tasoja on lisää. Kun kohdistin on tasolla 6 tai yli, numerorivi alkaa kuudesta ja muiden rivien tankit ovat piilossa.
- **Ennätykset:** vanhat 12 tekniikkaa pysyvät samassa lohkossa ja muodossa ($70:1400), ja uudet ovat omassaan ($70:1480). Tilaa on
  yhteensä 36 tekniikalle.
- **Huoneen tila** tehdään latauksessa RAMiin ($7E:1ADD), ja otsikko on yhteinen samankokoisille huoneille: pankissa $8F ei ole tilaa
  yli sadan huoneen omille tiloille.
- **Vesi:** pelin omaa vettä ei voi piirtää, koska harjoitusten tekstit ovat samalla kerroksella. Vedestä on fysiikka ja sininen sävy.
- **Crouch jump:** jokainen reuna on 8 laattaa korkea, joten tavallinen hyppy tai pelkkä kyykkyhyppy ei riitä. Tasoilla 2–5 maalin edessä
  on pylväs, joka aukeaa vasta, kun kaikille reunoille on noustu crouch jumpilla: muuten yksi seinähyppy riittäisi.
- **Double bomb jump** on sama liike kuin bomb jump, mutta tiukemmalla rytmillä. Käyttäjä päätti pitää sen omana rivinään: maalin portti
  aukeaa, kun kaksi peräkkäistä nousua nostaa kaksi laattaa (ikkuna 14 ruutua).
- **Mid-air morph:** raon suu on kahden laatan ja itse rako laatan korkuinen, joten siihen mahtuu vain pallona. Raot ovat 4–7 laatan
  korkeudella. Tason 4 rakojen edessä on laavakuoppa, ja tasolla 5 ensimmäiseen rakoon noustaan wall jump -kuilua.
- **Murder beam** tarvitsee Spazerin ja Plasman yhtä aikaa. Muualla harjoittelussa se on yhä estetty. Säde on pelissä näkymätön, joten osuman näkee
  maalitauluista. Taso 1: kaikki säteet valmiina ja kohteet ympärillä. Taso 2: Plasma kytketään itse tauolla (kohdistin saappaisiin,
  sitten vasen ja A samalla ruudulla). Taso 3: kolme kohdeparia, joihin osuu vain niiden puolivälistä.
- **Ice clip** (X-Ray climbin tasot 6 ja 7): jäätynyt Ripper on seinän kolossa 1–3 pikseliä pinnan takana ja päästää Samuksen seinän
  sisään, ja siitä alkaa X-Ray climb. Tasolla 6 se on valmiiksi jäässä, tasolla 7 pelaaja jäädyttää sen liikkeestä.
- **Damage boost** (mitattu pelissä): osuman tönäisy kestää viisi ruutua, ja lento alkaa, kun hyppynappi ja suunta selän taakse ovat silloin
  pohjassa. Osuma tulee paikallaan leijuvasta Ripperistä pään yläpuolella, joten ajoitus on aina sama: hyppy ylös, ja osuessa suunta.
  Lento kulkee 5 pikseliä ruudussa. Lava on kolme laattaa ja katto kuusi laattaa sen yläpuolella, jotta juosten hypätty hyppy ei riitä.
- **Gravity jump** (mitattu pelissä): peli kulkee Startin jälkeen 31 ruutua kuvan himmetessä, ja hyppy painetaan silloin. Tauolla puku
  pois, ja hyppynappi on pohjassa, kun kuva palaa. Mitä myöhemmin hyppy alkaa, sitä korkeammalle Samus nousee: 1. ruudulla 148 ja
  30. ruudulla 382 pikseliä. Tavallinen hyppy nousee puvun kanssa 111 ja ilman 49. Palkin ikkuna on ne viimeiset ruudut, jotka riittävät
  tason kielekkeelle. Puku palaa, kun Samus seisoo. Aukot ovat kaukana seinistä tai piikkien välissä, jotta seinähypyillä ei pääse ylös.

### Lopputasot

Käyttäjän pyyntö 28.12.2026: "Lisää jokaiseen tekniikkaharjoittelukohtaan (esim. Jump) oma lopputaso, jossa hyödynnetään kaikkia opittuja
tekniikoita."

Käyttäjän päätökset:

- Neljä lopputasoa: JUMPS, BALL, SPEED ja TRICKS. Kussakin tarvitaan sivun jokaista tekniikkaa. TRICKSin viimeinen osa on Kraid quick kill.
- Suuri finaali tehdään viimeisenä: noin kahdeksan tärkeintä tekniikkaa, kaksi joka sivulta, ketjutettuna. Osaavalla pari minuuttia.
- Taso koostuu osista, joiden välissä on ovi. Kuolema aloittaa osan alusta, mutta kello käy koko ajan. Ennätys on koko tason aika.
- Lopputaso aukeaa, kun sivun jokaisesta tekniikasta on läpäisty vähintään taso 4. Suuri finaali aukeaa, kun neljä lopputasoa on läpäisty.

- Osat järjestyksessä. Nuoli tarkoittaa, että tekniikasta jatketaan suoraan seuraavaan. Jos ketju ei toimi pelissä, se jaetaan kahteen osaan:

| Lopputaso | Osat |
|---|---|
| JUMPS | 1. Wall jump → jatkuva wall jump → crouch jump. 2. Yhden seinän wall jump → damage boost. 3. Gravity jump → Spring Ball -hyppy. 4. Grapple jump |
| BALL | 1. Mockball → mid-air morph. 2. Speedball → bomb jump. 3. Vino bomb jump → double bomb jump. 4. Ceiling bomb jump → jatkuva vino bomb jump |
| SPEED | 1. Short charge → shinespark. 2. Temporary blue. 3. Spike suit → crystal spark |
| TRICKS | 1. Gate glitch → moonfall. 2. X-Ray climb (ei ice clipiä). 3. Charge-hyökkäykset → Crystal Flash. 4. Murder beam. 5. Kraid quick kill |

Johtajan tulkinnat, jotka käyttäjä voi vielä muuttaa:

- Jos tekniikassa on vain kolme tasoa, vaaditaan niistä vaikein. Taso 5 tai ylempi kelpaa tason 4 sijaan.
- Läpäisy on tallennettu ennätys: versiossa 3.0.0 tehdyt kelpaavat, mutta hidastuksella tai omilla varusteilla tehdyt eivät.
- Lukittu rivi näkyy listalla, ja siitä selviää, mitä puuttuu (esimerkiksi 3/8). Mallisuoritus ja ohjeet ovat osakohtaisia.

Järjestys: ensin erä A, sitten runko (rivi sivun loppuun, lukitus, osien ketju, kello ja ennätys) ja kokeilu BALLin kahdella ensimmäisellä
osalla. Muut osat tehdään, kun käyttäjä on hyväksynyt sivun tekniikat. Vanhojen ennätysten on säilyttävä.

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
- **Tallennus:** tallennuspaikkojen jälkeen on vapaana 3 260 tavua ($70:1324–1FDF). Ennätykset vievät noin 150 tavua, ja niillä on oma
  tunniste ja tarkistussumma. Tavallisen pelin tallennuksiin ei kosketa. Rikkinäinen lohko nollataan.
- **ROM-tila:** kartat vievät arviolta 24 kt. Vapaana on 17 kt pankissa $CE ja 22 kt pankeissa $DE ja $DF. Huoneiden otsikot
  (pankki $8F) ovat tiukalla: tarve noin 3,3 kt, vapaana 3,3 kt ja kulun lohkossa 1,9 kt.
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

## V4: suunnitelma uusille ominaisuuksille

Käyttäjän valinnat 28.12.2026: Varjo-Samus, erilaiset välihuoneet, haamu, sekoitus ja HARD-pomot tavalliseen peliin. Toteutus alkoi
28.12.2026 haarassa `feat/v4`. Haara pysyy paikallisena: sitä tai sen suunnitelmaa ei pushata eikä yhdistetä päähaaraan, ennen kuin
käyttäjä on kokeillut V4:ää ja antanut luvan. README ei kerro Varjo-Samuksesta senkään jälkeen.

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
- **Sekoituksen vaikeus:** pelaaja valitsee helpot (tasot 1–2), keskitason (1–4) tai kaikki tasot. Sama koodi ja vaikeus antavat
  kaikille samat huoneet.

Muut yksityiskohdat alla ovat ehdotuksia, kunnes käyttäjä on hyväksynyt ne.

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
- **Vihjeet:** kierroksen alussa arvotaan kolme eri huonetta huoneista 1–8 ja se, missä niistä vihje on helpossa, missä
  perustekniikan ja missä vaikeassa paikassa. Joka kierroksella on siis yksi kutakin. Testit lukitsevat paikan muuttujalla
  `BR_VihjeLukko`.
- Jokaiseen paikkaan pääsee ja sieltä pääsee pois ilman mitään arvottavaa kykyä. Hi-Jumpia ei tarvita missään.
- **Salainen reitti:** kun kolmas vihje on löydetty, huoneen 9 lattia murenee Samuksen edestä, ja alempana on toinen ovi (`Ovi_Varjo`).
  Sieltä pääsee tasoja pitkin takaisin, joten reitti ei pakota taisteluun.
- **Varjon vilahdukset** (`vilahdus.asm`): varjo seisoo joka huoneessa ja pakenee, kun Samus tulee lähelle. Huoneessa 1 se lähtee
  120 pikselin päästä ja huoneessa 9 vasta 36:n. Se ei koske Samukseen, eikä siihen voi osua.
- Hylyn valot vain himmenevät, porras kerrallaan. Nopeaa välkyntää ei ole missään huoneessa, koska se on vaarallista valoherkille.

### HARD-pomot tavallisessa pelissä

- Uuden pelin vaikeus valitaan asetusvalikossa rivillä START GAME vasemmalla ja oikealla. Tallennetun pelin vaikeutta ei voi vaihtaa:
  rivillä lukee HARD, jos peli on aloitettu sillä, ja muuten ei mitään.
- `V2_PeliValinta` on koko pelin vaikeus. `BR_Vaikea` on 1 vain elossa olevan pomon huoneessa. Muualla, Ceresissä ja voitetun pomon
  huoneessa peli on alkuperäinen.
- Merkintä on osoitteessa `$701330`, 4 tavua tallennuspaikkaa kohti, paikkojen ulkopuolella. Se on sidottu paikan tarkistussummaan,
  joten se lakkaa olemasta voimassa, jos muu ROM tallentaa samaan paikkaan. NORMAL-peli ei kirjoita tallennusmuistiin mitään uutta.
- Vahingon kerroin ja yhden osuman raja päätellään huoneesta (`V2_HuoneenPomo`). Muissa huoneissa vahinko on tavallinen.
- Power bomb hajottaa HARD-Spore Spawnin myrkkypilven. Räjähdys ja pilvi tarvitsevat samat HDMA-kanavat, ja ilman tätä räjähdys ei
  näkynyt ja energialukema katosi. Boss rushissa power bombeja ei vielä ole Spore Spawnin aikaan.
- Testit: `testit/test_hardpeli.py`. Kokonaista peliä ei ole pelattu HARDina alusta loppuun.

### Varjo-Samuksen taistelu

- Koodi on kansiossa `src/varjo/`, ja kaikki säädettävät arvot ovat tiedostossa `asetukset.asm`. Reitti on ovi `Ovi_Varjo`, joka vie
  huoneeseen `Huone_Varjo` (`huoneet/varjo.txt`). Huone on symmetrinen, koska varjo on Samuksen peilikuva. Kello ei käy siellä.
- Varjo on pelin tavallinen vihollinen, joten kaikki ammukset osuvat siihen tavalliseen tapaan. Kuvan piirtää huoneen koodi.
- **Kulku:** peilikuva pimeässä, sitten valot ja musiikki. Varjo peilaa Samuksen liikkeet ja vastaa tämän laukauksiin. Valkoinen
  välähdys varoittaa, ja varjo irtoaa hyökkäykseen: juoksu, hypyt, sarjatuli tai pallo ja pommit. Sen jälkeen se palaa peilikuvaksi.
- **NORMAL:** kunto 10 000, ja peilikuva laahaa 15 ruutua Samuksen perässä. **HARD:** kunto 16 000, tarkka peilikuva, nopeammat
  hyökkäykset ja kaksinkertainen vahinko. Kunnosta 7 000 alkaa raivo: valot sammuvat, varjo ei enää peilaa ja sillä on uusi syöksy.
- **Ase:** säde, ohjus, superohjus tai pommit sen mukaan, millä pelaaja on tehnyt kierroksella eniten vahinkoa (`VS_AseVahinko`). Se
  valitsee laukaukset ja painottaa hyökkäyksiä. Säde näyttää samalta kuin pelaajan oma. Tasatilanteessa ase on säde.
- **Voitto:** energia, varatankit ja ammukset täyteen, ja ovi Mother Brainiin aukeaa. **Kuolema:** kierros alusta.
- **Musta puku** (`src/varjo/puku.asm`): ensimmäinen voitto pukee sen heti, ja asetusvalikkoon ilmestyy rivi BLACK SUIT. Valinta on
  osoitteessa `$70133C`, tallennuspaikkojen ulkopuolella. Pelin omaa palettia ei muuteta: NMI kirjoittaa sen päälle tumman kopion.
- Testit: `testit/test_varjotaistelu.py`, `testit/test_puku.py` ja `testit/test_varjo.py` (piirto).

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

### Järjestys ja työnjako

- **lisays-4:** välihuoneet, jalustat, vihjeet ja varjon vilahdukset. Omistaa haaran `feat/v4`.
- **lisays-5:** piirtokoe ja HARD-pomot tavalliseen peliin on tehty. Myös Varjo-Samus ja musta puku on tehty.
- **lisays-1:** haamu ja sekoitus V3:n lopputasojen ja suuren finaalin jälkeen, ennen uusia speedrun-temppuja.

## Avoimet kysymykset

V4:stä ei ole avoimia kysymyksiä. Vaikeus ja vihjeiden löydettävyys arvioidaan pelaamalla.

Ei avoimia kysymyksiä V1:stä. Varatankkien mukanaolo on oletus, jonka voi muuttaa.

Vaikeutetuista pomoista tutkimatta tai ilman testiä:

- **Ilman ohjuksia:** HARD-Draygonia ei voi enää voittaa Grapplella. Testi todistaa, että pelkkä ladattu säde ilman Spazeria tehoaa ja
  kirjaa voiton, mutta kokonaista taistelua ei ole pelattu niin.
  Mother Brainin toista vaihetta ei ole pelattu kokonaan ilman ammuksia pelkillä napeilla.
- **NORMAL samassa ROMissa:** testit eivät huomaa, jos Golden Torizo ei enää pysähdy osumasta ilmassa tai jättää pallon sylkemättä,
  kun ammuksia on paljon. Nyt molemmat toimivat oikein.
- **Testien kattavuus:** 296 tahallisesta rikkomisesta 197 jäi aluksi huomaamatta. Näkyville vaikutuksille on lisätty testit, mutta
  lopuista ei ole tutkittu kaikkia.
