# Super Metroid -boss rush -modi

asar-patch, joka lisää Super Metroidiin boss rush -tilan ja uusia huoneita. Tavallinen peli säilyy samassa ROMissa.
Sisältö, vaiheet ja tekniset ratkaisut: `SUUNNITELMA.md`. Lue se ennen kuin teet mitään. Modin koodia ei ole vielä kirjoitettu.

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

Rakennusskriptiä ei vielä ole: se on suunnitelman vaihe 1. Kun se valmistuu, kirjaa komento tähän ja osioon Testit.

- ROMin tarkistus: `sha1sum "/home/reino/dev/supermod/ROM/Super Metroid (Japan, USA) (En,Ja).sfc"`
  → `da957f0d63d14cb441d215462904c4fa8519c613`
- Pelaaminen: `"/home/reino/dev/supermod/Emulator core/snes9x" <rakennettu.sfc>`

## Tiimityö

Tässä projektissa työskentelee usein monta Claude Code -istuntoa rinnakkain (`/tiimi`): lisäykset,
bugijahti, katselmus, testaaja, siistijä, dokumentoija, suorituskykyvahti ja designer. Yleiset säännöt:
`~/.claude/tiimi/SAANNOT.md`. Tämä osio täsmentää ne tälle projektille.

### Haarat ja työpuut

- Päähaara: `main`. Pääkopio (`/home/reino/dev/supermod`) pysyy puhtaana, siinä ei tehdä muutoksia.
- Työpuu: `git worktree add ../supermod-<nimi> -b feat/<nimi> origin/main`
- Riippuvuudet työpuuhun: ei mitään linkitettävää. Työkalut käytetään yllä olevista poluista.

### Testit

- Testejä ei vielä ole. Automaattitesti snes9x-ytimellä kuuluu suunnitelman vaiheeseen 1. Sen tekijä kirjaa tähän yhden testin
  ja koko sarjan komennot.
- Koko sarja ajetaan vain merge-vuorolla: `tiimi vuoro ota "<istunnon nimi>" --odota 9`
- Tyyppitarkistus: ei ole.
- Suorituskyvyn mittaus: ei mittaria.

### Sovellus

- Käynnistys: `"/home/reino/dev/supermod/Emulator core/snes9x" <rakennettu.sfc>` avaa ikkunan (WSLg, `DISPLAY=:0`).
- Kuvakaappaukset: valmista komentoa ei ole. Ne on tarkoitus ottaa ilman ikkunaa libretro-ytimestä testiajurilla (vaihe 1) ja
  tallentaa Pillow'lla. Kuvat tallennetaan istunnon väliaikaiskansioon, ei repoon.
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

- Energia ja ammukset eivät täyty pomojen välissä, eivät välihallissakaan. Lisää saa vain pomojen tavallisista pudotuksista.
- Kuolemasta koko kierros alkaa alusta, eikä kierrosta voi tallentaa.
- Kyvyt annetaan pomoittain, ja Plasma tulee Spazerin tilalle.
- Ceres-aseman Ridley ja pakokohtaus puuttuvat.
- V2:n (vaikeutetut pomot) ja V3:n asioita ei tuoda V1:een.

### Sudenkuopat

- `tools/bin/asar` on versio 1.91, eikä disassembly kokoa sillä. Käytä versiota 1.81 yllä olevasta polusta.
- asar muokkaa annettua ROMia suoraan. Kopioi ROM ensin rakennuskansioon, älä koskaan patchaa alkuperäistä.
- Disassemblyn `build_rom.sh` kirjoittaa omaan kansioonsa. Jos rakennat sen, kopioi `src`, `data`, `tools` ja `build_rom.sh`
  väliaikaiskansioon ja aja siellä. Rakennus kestää noin 2 sekuntia, ja tuloksen sha1 on sama kuin ROMin.
- Poluissa on välilyöntejä ja sulkuja (`Emulator core`, ROMin nimi): laita ne aina lainausmerkkeihin.
- `.gitignore` ohittaa kansiot vain pääkopion juuresta. Se ei estä committaamasta muualle rakennettua `.sfc`-tiedostoa.
