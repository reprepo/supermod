# Vaikeutetut pomot: ohje tekijälle

Kaikkien kymmenen pomon HARD-versiot ovat päähaarassa kansiossa `src/v2/`.

## Mitä kukin tiedosto sisältää

Jokaisella pomolla on kaksikirjaiminen tunnus: BT, SS, KR, CR, PH, BO, DR, GT, RI, MB.

| Paikka | Sisältö |
|---|---|
| `src/v2/<pomo>.asm` | Pomon koodi ja data (`spore_spawn.asm` sisällyttää lisäksi tiedoston `myrkky.asm`). Mukana `v2.asm`:ssä |
| `src/v2/asetukset.asm` | Oma lohko: kunto, kerroin `!V2_xx_Vahinko` (neljäsosina, 4 = tavallinen), nopeudet, valo |
| `testit/test_v2_<pomo>.py` | Omat testit. Apufunktiot: `testit/v2apu.py` |

Yhteisiä tiedostoja ovat `src/muisti.asm`, `src/v2.asm`, `src/v2/pohja.asm`, `src/v2/valo.asm`, `src/v2/ruutu.asm`, `src/v2/tallennus.asm` sekä `testit/v2apu.py` ja `testit/v2ruutu.py`.

Raivoraja on aina nimellä `!V2_xx_RaivoRaja` = kunto, jossa raivovaihe alkaa. `V2_RaivoRajat` kokoaa ne taulukoksi.

## Tila

- ROM: `!ROM_V2_xx_85_Alku/Loppu` (2304 tavua, JSL-koodi ja data), `_84_` (152, PLM:t), `_86_` (288, ammukset) ja `_Oma_` (pomon pankin
  loppu). Käytä muotoa `org` ... `warnpc !..._Loppu+1`. Jos tila loppuu, katso jakamattomat lohkot tiedoston `src/muisti.asm` lopusta
  (`$89:EC00-FFFF` on varattu Training Groundsin tekniikoille).
- Pankissa `$A7` vapaata on vain 62 tavua pomoa kohti. Laita sinne vain `JSL rutiini : RTS` -hypyt ja koodi pankkiin `$85`.
  Pankissa on myös käyttämätöntä alkuperäistä koodia (`UNUSED_`). Varmista ennen käyttöä, ettei siihen viitata.
- RAM: `!V2_PomonMuisti`, 96 tavua, yhteinen kaikille pomoille, koska vain yksi on kerrallaan vuorossa. Anna nimet omassa
  tiedostossa: `V2_PH_Ajastin = !V2_PomonMuisti+$00`. Käynnissä olevan pomon tila on muuttujassa `V2_Vaihe`:
  0 = ei vielä herännyt, 1 = taistelu, 2 = raivo, 3 = kuollut.

## Kytkeminen

1. Vaihda pomon otsikosta (`EnemyHeaders_...`) alustus `+$12`, tekoäly `+$18` tai osuma `+$1C` omaan rutiiniin. Se kutsuu ensin
   alkuperäistä. Muuta alkuperäistä koodia keskeltä vain, jos on pakko.
2. Jokainen uusi haara koodissa alkaa näin: `LDA.L BR_Vaikea : BEQ .tavallinen`. Kun se on 0, kaikki on kuten V1:ssä.
   Tavallisessa HARD-pelissä se on 1 vain elossa olevan pomon huoneessa. Älä lue pomon koodissa muuttujaa `BR_Pomo` tai `BR_Tila`:
   ne kuuluvat boss rushiin.
3. Alustuksessa: `JSL V2_NollaaPomo`, sitten kunto, `V2_Kirkkaat` ja `LDA.W #valo : LDY.W #raivovalo : JSL V2_ValoAlusta`.
   Alustus ajetaan oven aikana, joten siinä ei saa käyttää kerto- eikä jakolaskurekistereitä ($4202-$4206, $4214-$4217): oven
   keskeytys käyttää niitä taustan vieritykseen, ja tulos olisi satunnaisesti väärä.
4. Joka ruudulla: `JSL V2_ValoRuutu`.
5. Kuolemassa: `JSL V2_PomoKuoli`. Se palauttaa valon ja musiikin.

A, X ja Y ovat kaikissa rutiineissa 16-bittisiä.

| Rutiini | Mitä tekee |
|---|---|
| `V2_ValoPois` | Huone mustaksi A ruuduksi. `$7FFF` = kunnes kutsut `V2_ValoPaalle` |
| `V2_ValoPaalle` | Valo tasolle `V2_ValoTaso`: 0 = taistelu, 1 = raivo |
| `V2_Hiljenna` | Musiikki vaiti A ruutua, sitten kappale Y |
| `V2_Alkupimeys` | Joka ruudulla ennen heräämistä: ruudulla A huone sammuu ja musiikki vaikenee. Sytytä valo itse, kun taistelu alkaa. Y = kappale |
| `V2_SatutaSamusta` | Osuma, jonka oma koodi on todennut: vahinko A, suoja-aika ja heitto suuntaan Y (0 = vasemmalle, 1 = oikealle) |
| `V2_AloitaRaivo` | Raivovaihe: pimeys ja hiljaisuus A ruutua, sitten himmeämpi valo ja kappale Y |

Esimerkit: `bomb_torizo.asm` (vaiheittainen liike, pomon kuva ylösalaisin) ja `spore_spawn.asm` + `myrkky.asm` (omat grafiikat, väripilvi HDMA:lla).

## Sudenkuopat

- **Valo koskee taustan paletteja 2-7.** Merkitse `V2_Kirkkaat`-bitteihin (`1<<paletti`) taustakerroksella piirretyn pomon paletti ja
  vaarallisten lohkojen paletti. Merkittyihin paletteihin ei kosketa sen jälkeen lainkaan, joten peli voi vilkuttaa niitä. Jos peli
  kirjoittaa muita taustan paletteja kesken taistelun, se kumoaa himmennyksen.
- **Vahinko:** kerroin koskee vain osumia, jotka kulkevat rutiinin `Suit_Damage_Division` kautta. Happo, piikkilohkot ja otteet eivät
  kulje. Yhdellä ruudulla lasketaan vain yksi osuma.
- **Ammuspaikkoja on 18**, ja pudotetut tavarat vievät samoja. Rajoita omien ammusten määrä ja siedä se, ettei ammus synny.
- **Pankissa `$8D` ei ole tilaa** uusille ammusten kuvioille. Käytä pelin kuviota ja siirrä laatta ja paletti kentällä
  `EnemyProjectile_GraphicsIndices`.
- **Jatkuva vahinko** (`PeriodicSubDamage`): $10000 = yksi energia ruudussa. Peli jakaa sen puvun mukaan ja hoitaa kuoleman.
- **Kevyt ruudun kulku** (`V2_GT_Kehys`, `ruutu.asm`): käytössä, kun `GlobalOffScreenEnemyProcessingFlag` on 1 (kaksi
  Torizoa) tai 2 (Draygon). Kolmas huone tarvitsee vihollisten määrän rutiiniin `V2_GT_Vihollislista` ja vertailutestin pohjasta
  `Ruutuvertailu` (`testit/v2ruutu.py`).
  Jokainen piirtäjä tarkistaa ensin, että kaikki sen spritet mahtuvat (`OAMStack` + määrä × 4 < $0200). Muuten taulukko alkaa
  alusta ja melkein koko kuva katoaa ruuduksi.
- **asar** pyöristää laskun välitulokset kokonaisluvuiksi, joten `cos` ja `sin` eivät toimi. Labelia ei voi määritellä toisen labelin
  avulla: käytä `!`-nimiä.
- Kutsuttavissa käskylistoissa on asetettava paluuosoite (`Torizo_linkInstruction`), tai peli jää jumiin.
- `BR_Vaikea` kirjoitetaan testeissä suoraan ennen oven avaamista: `pomohuoneeseen(numero, 1)`.
  Tavallisessa pelissä kirjoitetaan `V2_PeliValinta`: `pomon_luokse(numero, 1)` (`testit/hardpeliapu.py`).

## Valmis, kun

- jokaisella hyökkäyksellä on ennakkomerkki ja sen voi väistää, ja raivovaihe, areena ja kauhu ovat mukana
- testi osoittaa, että kytkin pois päältä mikään ei muutu, pomon voi voittaa ja huoneesta pääsee ulos
- voitto on mahdollinen myös ammusten loputtua
- hidastuneita ruutuja (`NMI_FrameCounter` ei kasva) ei ole enempää kuin alkuperäisessä taistelussa
