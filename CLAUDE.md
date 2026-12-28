# Super Metroid -boss rush -modi

asar-patch, joka lisää Super Metroidiin boss rush -tilan ja uusia huoneita. Tavallinen peli säilyy samassa ROMissa.
Sisältö, vaiheet ja tekniset ratkaisut: `SUUNNITELMA.md`. Lue se ennen kuin teet mitään.

Claude tekee koodin ja huoneet, käyttäjä testaa pelaamalla. Keskustelu, dokumentit ja commit-viestit ovat suomeksi.

## Mitä repossa ei ole

GitHub-repo `reprepo/supermod` on julkinen. Sinne ei koskaan viedä ROMia, rakennettua ROMia, ROMista purettua dataa
(esim. disassemblyn `data/`), pelin kuvakaappauksia eikä työkaluja. Jaettava tulos on BPS-patch.

ROM ja työkalut ovat vain pääkopiossa `/home/reino/dev/supermod`, ja ne on ohitettu `.gitignore`ssa. Niitä ei ole työpuissa eikä
niitä kopioida tai linkitetä sinne: viittaa niihin aina näillä poluilla.

| Mikä | Polku |
|---|---|
| Alkuperäinen ROM (NTSC, ei headeria) | `/home/reino/dev/supermod/ROM/Super Metroid (Japan, USA) (En,Ja).sfc` |
| asar 1.81 | `/home/reino/dev/supermod/tools/src/sm_disassembly/tools/asar-standalone` |
| Disassembly (vain luettavaksi) | `/home/reino/dev/supermod/tools/src/sm_disassembly/src/bank_XX.asm` |
| flips (BPS-patchit) | `/home/reino/dev/supermod/tools/bin/flips` |
| Python 3.15 ja Pillow | `/home/reino/dev/supermod/tools/venv/bin/python` |
| Emulaattoriydin testeihin (libretro) | `/home/reino/dev/supermod/Emulator core/snes9x_libretro.so` |
| Snes9x-ikkuna pelaamiseen | `/home/reino/dev/supermod/Emulator core/snes9x` |
| Mesen (debuggeri) | `/home/reino/dev/supermod/tools/bin/mesen` |

## Komennot

Aja nämä oman työpuusi juuressa. Tulokset menevät työpuun kansioon `rakennus/`, joka ei kuulu repoon.

- Rakennus: `/home/reino/dev/supermod/tools/venv/bin/python tyokalut/rakenna.py`
  → `rakennus/supermod.sfc`, `supermod.bps` (tarkistettu: tuottaa saman ROMin) ja `supermod.sym`
- Kaikki testit rinnakkain: `/home/reino/dev/supermod/tools/venv/bin/python testit/aja.py`
- Kuvakaappaus: `/home/reino/dev/supermod/tools/venv/bin/python testit/ajuri.py <kuva.png> --missa peli --ruutuja 300`
  (`--missa`: `alku`, `valikko`, `asetukset` tai `peli`). Muut tilanteet: oma skripti luokalla `Peli`, ohje `testit/ajuri.py`:n alussa.
- Kuvat kaikista uusista huoneista: `/home/reino/dev/supermod/tools/venv/bin/python testit/huoneapu.py <kansio>`
- ROMin tarkistus: `sha1sum "/home/reino/dev/supermod/ROM/Super Metroid (Japan, USA) (En,Ja).sfc"`
  → `da957f0d63d14cb441d215462904c4fa8519c613`
- Pelaaminen: `"/home/reino/dev/supermod/Emulator core/snes9x" <rakennettu.sfc>`

## Rakenne

| Polku | Sisältö |
|---|---|
| `README.md` | Julkinen esittely ja käyttöohje pelaajalle |
| `src/paa.asm` | Juuritiedosto: vain `incsrc`-rivit |
| `src/muisti.asm` | Modin RAM-muuttujat, osien välinen rajapinta ja vapaan ROM-tilan jako. Kukin osa muokkaa vain omaa lohkoaan |
| `src/perusta.asm` | Modin RAMin nollaus käynnistyksessä |
| `src/kulku.asm` | Kierroksen kulku. Vain `incsrc`-rivit, koodi on kansiossa `src/kulku/` |
| `src/kulku/` | `pomot.asm` (järjestys, kyvyt, aseet, ovet), `aloitus.asm` (alkutila, kuolema, tallennuksen esto), `ovet.asm`, `pomokorjaukset.asm`, `valinta.asm` (kykyjen ja aseiden anto, puuttuvien arvonta, välihuoneen valinta), `viesti.asm` (uudet kyvyt ja aseet) |
| `src/varjo.asm`, `src/varjo/` | Varjo-Samus: piirto, taistelu, säädöt ja musta puku |
| `src/valikko.asm` | Valikko, tauko, kello, tulosten näyttö, Game Over -tekstit |
| `src/devmode.asm` | Piilotettu lista, josta voi kokeilla yhtä pomoa kerrallaan. Käyttö: `SUUNNITELMA.md`, osio "Devmode" |
| `src/huoneet.asm` | Uudet huoneet: otsikot, ovet, valintajalustat ja valo |
| `src/vali.asm`, `src/vali/` | Välihuoneet 1-9: pohja, tehosteet, vihjeet ja varjon vilahdukset. Kartat `huoneet/vali_<n>.txt` |
| `src/v2.asm`, `src/v2/` | Vaikeutetut pomot (HARD): säädöt `src/v2/asetukset.asm`, tavallisen pelin tallennus `src/v2/tallennus.asm`, kevyt ruudun kulku `src/v2/ruutu.asm`, ohje `src/v2/LUEMINUT.md` |
| `src/tg.asm`, `src/tg/` | Training Grounds: runko, lista, varustesivu, näyttö, mallisuoritus, `haamu.asm`, `sekoitus.asm` ja `tekniikat/<nimi>.asm`. Uusi tekniikka tai huone: `src/tg/LUEMINUT.md` |
| `huoneet/` | Huoneiden tekstikartat, muoto: `huoneet/LUEMINUT.md`. Training Groundsin huoneet: `huoneet/tg/<tekniikka>_<taso>.txt` |
| `mallit/` | Mallisuoritusten nauhat (`testit/mallitekija.py`) ja haamut `mallit/haamut/` (`testit/haamutekija.py`), ei käsin |
| `tyokalut/tg.py` | Kääntää Training Groundsin huoneet, nauhat, haamut ja sekoitustaulukot ja tarkistaa ne |
| `tyokalut/huoneet*.py` | Karttojen kääntäjä, pelin pakkausmuoto ja piirto ilman peliä |
| `tyokalut/luuranko.py` | Tekee HARD-Crocomiren luurangon halkeamamaskit ja käännetyt pään laatat |
| `tyokalut/rakenna.py` | Rakennus. Ajaa ensin `huoneet.py`, `tg.py` ja `luuranko.py` kansioon `rakennus/generoitu` |
| `testit/aja.py` | Testien rinnakkainen ajo |
| `testit/ajuri.py` | Pelin ajo snes9x-ytimellä: napit, RAM, tilatallennukset, kuvat |
| `testit/kierros.py`, `testit/huoneapu.py`, `testit/pudotukset.py`, `testit/valiapu.py`, `testit/valireitit.py`, `testit/hardpeliapu.py`, `testit/varjoapu.py` | Testien apufunktiot: kierroksen aloitus ja pomojen kaataminen, meno suoraan uusiin huoneisiin, pudotukset, välihuoneiden reitit, tavallinen peli HARD-pomoilla, Varjo-Samuksen taistelu |
| `testit/v2apu.py`, `testit/v2ruutu.py` | HARD-pomojen testien apufunktiot ja kevyen ruudun kulun vertailu pelin omiin rutiineihin |
| `testit/pelaajat.py` | Automaattiset pelaajat, jotka voittavat HARD-Draygonin ja HARD-Mother Brainin toisen vaiheen pelkillä napeilla ilman ammuksia |
| `testit/tgapu.py`, `testit/mallitekija.py`, `testit/haamutekija.py`, `testit/paluureitti.py`, `testit/mallit/` | Training Groundsin testien apufunktiot, paluureittien haku, haamujen teko ja mallisuoritusten pelaajat |

- `src/muisti.asm` jakaa vapaan ROM-tilan, ja rakennus pysähtyy, jos kaksi lohkoa menee päällekkäin.
- Assemblyssä disassemblyn nimet toimivat sellaisinaan (`JSL WaitForNMI`, `LDA.W Energy`), structien piste on alaviiva
  (`Enemy_health`). Testeissä käyvät molemmat muodot: `peli.lue("Enemy.health")` tai `peli.lue("Enemy_health")`.
- `rakennus/generoitu` on asarin include-polku: `incbin "nimi.bin"` löytää sinne tehdyn tiedoston.

## Tiimityö

Tässä projektissa työskentelee usein monta Claude Code -istuntoa rinnakkain (`/tiimi`): lisäykset,
bugijahti, katselmus, testaaja, siistijä, dokumentoija, suorituskykyvahti ja designer. Yleiset säännöt:
`~/.claude/tiimi/SAANNOT.md`. Tämä osio täsmentää ne tälle projektille.

### Haarat ja työpuut

- Päähaara: `main`. Pääkopio (`/home/reino/dev/supermod`) pysyy puhtaana, siinä ei tehdä muutoksia.
- Työpuu: `git worktree add ../supermod-<nimi> -b feat/<nimi> origin/main`
- Riippuvuudet työpuuhun: ei mitään linkitettävää. Työkalut käytetään yllä olevista poluista.

### Testit

- Yksi testitiedosto: `/home/reino/dev/supermod/tools/venv/bin/python testit/aja.py test_pohja`
- Yksi luokka tai testi: anna tiedoston sijaan osa nimestä, joka on muotoa `test_valikko.Kello.test_minuutti_vaihtuu_ja_katto_pitaa`.
- Koko sarja: `/home/reino/dev/supermod/tools/venv/bin/python testit/aja.py`
- Modi rakennetaan kerran, ja jokainen testi ajetaan omassa prosessissaan, enintään 8 kerralla (`--rinnan <N>`). Sarja ei voi olla
  nopeampi kuin sen hitain testi, joten jaa yli 15 sekunnin testi osiin.
- Aloita uusi testi valmiista tilanteesta: `aloita_kierros()` (`testit/kierros.py`), `HuonePeli()` (`testit/huoneapu.py`) tai
  `peli.alkuun(<alkufunktio>)`. Alku ajetaan kerran ja ladataan sitten kansiosta `rakennus/alkutilat`, joka uusiutuu itse, kun ROM
  tai ajuri muuttuu. Vain käynnistystä ja valikkoa tutkiva testi ajaa alun itse.
- Puuttuvat kyvyt arvotaan, kun Samus lähtee pomon huoneesta. Jos testi riippuu kyvyistä, lukitse arvonta: kirjoita kyvyn numero
  (`src/muisti.asm`) muuttujaan `BR_ArvontaLukko`.
- Testit rakentavat modin itse, joten erillistä rakennusta ei tarvita. Älä aja kahta testiajoa yhtä aikaa samassa työpuussa.
- Koko sarja ajetaan vain merge-vuorolla: `tiimi vuoro ota "<istunnon nimi>" --odota 9`
- Tyyppitarkistus: ei ole.
- Suorituskyvyn mittaus: ei mittaria.

### Sovellus

- Käynnistys: `"/home/reino/dev/supermod/Emulator core/snes9x" <rakennettu.sfc>` avaa ikkunan (WSLg, `DISPLAY=:0`).
- Kuvakaappaukset: ilman ikkunaa testiajurilla, komento osiossa Komennot. Selainlukkoa ei tarvita.
  Kuvat tallennetaan istunnon väliaikaiskansioon, ei repoon.
- Käyttöliittymän vaatimukset: SNESin kuva 256×224, tyyli alkuperäisen pelin kaltainen.

### Kuorma

- Rinnakkaisia toteuttavia tai metsästäviä aliagentteja enintään 3.
- Vapaata muistia pidetään vähintään 2000 Mt (`free -m`). Jos se alittuu, vähennä agentteja.

### Push

- Johtaja (istunto, jossa ajettiin `/tiimi`) yhdistää muiden valmiit haarat ja pushaa ne yhdellä pushilla, kun yhdistetyn version
  koko testisarja on vihreä. Lupaa ei kysytä erikseen. Muut roolit luovuttavat haaransa johtajalle eivätkä pushaa. Ilman johtajaa
  rooli kysyy luvan ennen pushia.
- Niin kauan kuin testejä ei ole, käyttäjä hyväksyy jokaisen erän ennen pushia.
- Push ei laukaise mitään: CI:tä tai julkaisua ei ole. Repo on kuitenkin julkinen, joten tarkista ennen pushia
  (`git diff --stat origin/main`), ettei mukana ole ROMia tai siitä purettua dataa.

### Avoimet asiat

- Lista: `SUUNNITELMA.md`, osio "Avoimet kysymykset". Seuraava työ otetaan saman tiedoston osiosta "Vaiheet" järjestyksessä.

### Tarkoitukselliset valinnat

Näitä ei raportoida bugeina eikä muuteta ilman käyttäjän pyyntöä (perustelut: `SUUNNITELMA.md`):

- Energia ja ammukset eivät täyty pomojen välissä itsestään. Lisää saa taistelun aikaisista pudotuksista ja välihuoneen valinnasta.
  Kuolleet pomot eivät pudota mitään.
- Osa kyvyistä puuttuu satunnaisesti: joka kierroksella arvotaan yksi ennen pomoja 3, 4 ja 8. Pomojen 2, 4, 6 ja 8 jälkeen välihuoneessa
  saa valita yhden: 1500 energiaa, 100 ohjusta ja 50 superohjusta (ensimmäisellä kerralla vain ohjukset) tai puuttuvan kyvyn. Ennen
  Draygonia kyky voi tulla etuajassa.
  Ovi aukeaa vasta valinnan jälkeen, ja jalustalla on seistävä 0,2 sekuntia, jotta läpi hyppivä ei valitse vahingossa.
- Kraid vaatii ilman Hi-Jumpia seinähypyn tai nousun vatsapiikin päältä. Askelmaa ei lisätä (käyttäjän päätös 27.12.2026).
- Crocomiren kattoluukkuun tarvitaan Hi-Jump tai seinähyppy. Vasemmalle ovelle ja pois happoaltaista pääsee ilman kumpaakin.
- Kuolemasta koko kierros alkaa alusta, eikä kierrosta voi tallentaa.
- Mother Brainia ja Varjo-Samusta vastaan Samuksella on sekä Plasma että Spazer. Niiden yhtäaikainen käyttö valikkoglitchillä saa kaataa pelin, kunhan
  tallennukset ja ennätykset säilyvät. Glitchiä ei korjata eikä estetä (käyttäjän päätös 28.12.2026).
- Kyvyt ja aseet annetaan pomoittain, ja Plasma tulee Spazerin tilalle. Superohjukset saa vasta Kraidiin ja power bombit vasta
  Crocomireen: ennen sitä niitä ei ole HUDissa eikä pudotuksissa. Uusi ase tulee kerran täytenä.
- Ceres-aseman Ridley ja pakokohtaus puuttuvat.
- Boss rushissa Mother Brainin sateenkaarisäde jättää yhden energian, hänen huoneensa Rinkat pudottavat ohjuksia, kun ne ovat
  vähissä, Golden Torizon A+B+X+Y-huijaus ei toimi ja tauko avaa vain SAMUS-sivun.
- Devmodesta ja Varjo-Samuksesta (sekä mustasta puvusta) ei kerrota README:ssä eikä julkaisuteksteissä. Devmoden kytkimet nollautuvat, kun listalta poistutaan taistelun jälkeen, ja `SHADOW SAMUS` kuuluu piilotettuun listaan. Kello ei käy Varjo-Samuksen huoneessa, ja musta puku tulee voiton jälkeen heti päälle.
- V2:n (vaikeutetut pomot) ja V3:n asioita ei tuoda V1:een.

### Sudenkuopat

- `tools/bin/asar` on versio 1.91, eikä disassembly kokoa sillä. Käytä versiota 1.81 yllä olevasta polusta.
- asar muokkaa annettua ROMia suoraan. Kopioi ROM ensin rakennuskansioon, älä koskaan patchaa alkuperäistä.
- Disassemblyn `build_rom.sh` kirjoittaa omaan kansioonsa. Jos rakennat sen, kopioi `src`, `data`, `tools` ja `build_rom.sh`
  väliaikaiskansioon ja aja siellä. Rakennus kestää noin 2 sekuntia, ja tuloksen sha1 on sama kuin ROMin.
- Poluissa on välilyöntejä ja sulkuja (`Emulator core`, ROMin nimi): laita ne aina lainausmerkkeihin.
- `.gitignore` ohittaa `.sfc`-tiedostot kaikkialta, mutta ei muuta ROMista purettua dataa eikä kuvakaappauksia: ne kuuluvat
  kansioon `rakennus/` tai istunnon väliaikaiskansioon.
- Taukovalikosta poistuminen vaatii Startin pitämistä pohjassa noin 12 ruutua, myös alkuperäisessä pelissä.
- Uuden pelin alussa Samus ei tottele noin 350 ruutuun, vaikka `GameState` on jo 8.
