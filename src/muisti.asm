; Modin muisti: RAM-muuttujat ja vapaan ROM-tilan jako.
; Jokainen osa muokkaa vain omaa lohkoaan, niin haarat eivät mene ristiin.

; --- RAM -------------------------------------------------------------------
; Tavallinen peli ei käytä aluetta $7F:FA02-FFFF pelin eikä valikoiden aikana (vain lopputekstit kirjoittavat siihen).
; perusta.asm nollaa alueen $7F:FB00-FFFF käynnistyksessä ja soft resetissä. Osoitteet ovat pitkiä: LDA.L BR_Tila.

!BR_RAM_Alku = $7FFB00
!BR_RAM_Koko = $0500

; Yhteiset: osien välinen rajapinta. Kaikki 16-bittisiä.
BR_Tila      = $7FFB00  ; 0 = tavallinen peli, 1 = boss rush, 2 = Training Groundsin huone. Kirjoittaa valikko, lukevat kaikki.
BR_Pomo      = $7FFB02  ; monesko pomo on vuorossa, 0-9. Kirjoittaa kulku.
BR_KelloKay  = $7FFB04  ; 1 = kello käy, 0 = pysähdyksissä. Kirjoittaa kulku.
BR_Valmis    = $7FFB06  ; 1 = kierros voitettu (kulku), 2 = valo on palannut ja tulokset näkyvät (tuloshuone).

; Kulku: $7FFB10-FB5F
BR_PaikkaX   = $7FFB10  ; Samuksen paikka oven siirtymän jälkeen, 0 = peli laskee sen itse
BR_PaikkaY   = $7FFB12
BR_OviSuunta = $7FFB14  ; suunta, johon huoneesta poistuttiin
BR_ViestiNahty = $7FFB16 ; monennenko pomon kyvyt on jo kerrottu, 1-10. 0 = ei minkään
; Välihuoneen valinta. Kulku kirjoittaa ennen kuin huone latautuu, huoneet lukee ja kutsuu kosketuksesta BR_Valitse, A = 1-3.
BR_Valinta     = $7FFB18 ; 0 = tässä huoneessa ei ole valintaa, 1 = jalustat odottavat, 2 = valinta on tehty
BR_ValintaKyky = $7FFB1A ; jalustalla oleva kyky, 0 = ei mitään tarjottavaa. 1 Morph, 2 Bombs, 3 Charge, 4 Hi-Jump, 5 Spazer,
                         ; 6 Varia, 7 Speed, 8 Ice, 9 Wave, 10 Grapple, 11 Gravity, 12 Space Jump, 13 Spring Ball, 14 Plasma,
                         ; 15 Screw Attack, 16 X-Ray
BR_Valittu     = $7FFB1C ; 0 = ei mitään, 1 = energia, 2 = ammukset, 3 = kyky
; Vain kulku:
BR_Annettu        = $7FFB1E ; monennenko pomon kyvyt on jo annettu, 1-10. 0 = ei minkään
BR_PuuttuuEsineet = $7FFB20 ; puuttuviksi arvotut kyvyt: bitit kuin CollectedItems
BR_PuuttuuSateet  = $7FFB22 ; ja CollectedBeams
BR_ValitutEsineet = $7FFB24 ; jalustalta otetut kyvyt
BR_ValitutSateet  = $7FFB26
BR_ViestiKyky     = $7FFB28 ; juuri otettu kyky, josta viesti on vielä näyttämättä
BR_Ehdokkaita     = $7FFB2A ; arvonnan ehdokkaiden määrä
BR_SpazerUusi     = $7FFB2C ; 1 = Spazer tuli Samukselle vasta Mother Brainiin: viesti kertoo sen
BR_ValintaMuistiLoppu = $7FFB2E ; uusi kierros nollaa tähän asti
BR_ArvontaLukko   = $7FFB2E ; testejä varten: kyvyn numero, joka voittaa arvonnan aina, kun se on ehdolla. 0 = satunnainen
BR_Ehdokkaat      = $7FFB30 ; 16 sanaa
BR_ViestiLista    = $7FFB50 ; viestiin tulevien nimien osoitteet pankissa $85, enintään 5 ja lopuksi 0

; V4: vihjeet ja reitti Varjo-Samukseen, $7FFB60-FB7F. Kirjoittaa vali/vihjeet.asm. BR_AlustaKierros nollaa alueen, joten kuolema ja
; uusi kierros arpovat vihjeet uudestaan. Välihuoneet on numeroitu voitettujen pomojen mukaan: huone 1 on ennen Spore Spawnia,
; huone 9 on viimeinen käytävä ennen Mother Brainia.
!BR_Vihjeita_Kaikki = 3
BR_Valihuone      = $7FFB60 ; välihuone, jossa Samus on: 1-9. 0 = muu huone
BR_Vihjeita       = $7FFB62 ; löydettyjä vihjeitä 0-3
BR_Reitti         = $7FFB64 ; 1 = kaikki kolme on löydetty: käytävän salainen ovi on auki. Tämän lukee Varjo-Samus
BR_VihjeHuoneet   = $7FFB66 ; kolme sanaa: välihuoneet (1, 4 ja 8), joissa vihjeet ovat tällä kierroksella
BR_VihjeLoydetyt  = $7FFB6C ; bitit 0-2: mitkä edellisistä on löydetty
BR_VihjePaikka    = $7FFB6E ; tämän huoneen vihjeen paikka 0-2, $FFFF = huoneessa ei ole vihjettä tai se on löydetty
BR_VarjoVilahti   = $7FFB70 ; huoneen varjo: 0 = seisoo paikallaan, 1 = pakenee, 2 = on kadonnut
BR_VihjePaikat    = $7FFB72 ; kolme sanaa: monennessako paikassa (0-2) kunkin huoneen vihje on
BR_VihjeLukko     = $7FFB78 ; testejä varten: paikka 1-3, johon jokaisen huoneen vihje tulee aina. 0 = arvottu. Ei nollaudu itsestään
!BR_V4Muisti_Alku = $7FFB60
!BR_V4MuistiKoko  = $18     ; BR_VihjeLukko jää yli

; Peruspelin HARD-lisät (hardpeli.asm): $7FFB80-FB9F
HP_AsemaHinta     = $7FFB80 ; täyttöaseman hinta (ohjuksia tai energiaa)
HP_AsemaMaara     = $7FFB82 ; täyttöaseman täyttämä määrä
HP_AsemaTyyppi    = $7FFB84 ; 0 = energia-asema, 1 = ohjusasema
HP_LoppuKuolemat  = $7FFB86 ; 3 sanaa: sadat, kymmenet, ykköset loppuruudulle
HP_Kuolemat       = $7FFB8C ; käynnissä olevan HARD-pelin kuolemat, 0-999
HP_ValoRuutu      = $7FFB8E ; vaarallisten alueiden valopulssin ruutulaskuri
HP_ValkeaSade     = $7FFB90 ; bittimaski: Samuksen ammukset 0-4, jotka ammuttiin 100 % energialla
!HP_KuolematSRAM  = $701340 ; 3 paikkaa, 4 tavua kukin: kuolemat EOR avain ja käänteinen
!HP_KuolemaAvain  = $4B4C
!HP_LoppuSRAM     = $70134C ; 4 tavua: loppuvideon alussa talteen otettu HARD-lippu ja kuolemat (loppuvideo ylikirjoittaa $7F:n)
; $7FFA02-FA7F on Varjo-Samuksen (lisays-5) ja säilyy huoneesta toiseen. perusta.asm nollaa siitä vain vahinkolaskurit.

; V4: huoneen aikainen muisti. Sama alue on harjoitushuoneissa Training Groundsin (alla), mutta ne eivät ole koskaan yhtä aikaa päällä.
; Ennätykset ($7FF800-) ja paluun tunniste ($7FF7C0-) eivät saa muuttua.
!Vali_RAM_Alku    = $7FF000 ; välihuoneet, 1 kt. Nollautuu, kun välihuone latautuu
!Vali_RAM_Koko    = $0400
!Varjo_RAM_Alku   = $7FF400 ; Varjo-Samus, 960 tavua
!Varjo_RAM_Koko   = $03C0

; Devmode: $7FFBA0-FBFF
Dev_Tila       = $7FFBA0 ; 1 = listalta aloitettu taistelu on kesken. BR_Tila on silloin myös 1
Dev_Kohta      = $7FFBA2 ; listan kohdistin, 0-16. Säilyy taistelun yli
Dev_Pomo       = $7FFBA4 ; kokeiltava pomo, 0-9. Varjo-Samuksella 9
Dev_Pelattu    = $7FFBA6 ; 1 = listalta on aloitettu jokin taistelu käynnistyksen jälkeen
Dev_Loppu      = $7FFBA8 ; ruutuja voitosta, 0 = taistelu on kesken
Dev_RaivoTehty = $7FFBAA ; 1 = Dev_RaivoAlku on jo kutsuttu tässä taistelussa
Dev_PalstanAlku = $7FFBAC ; 0 tai 5: palsta, johon kohdistin palaa kytkimistä
Dev_Musiikki   = $7FFBAE ; MusicDataIndex ennen taistelun lataamista: äänipiirissä jo oleva musiikki
Dev_Kytkimet   = $7FFBB0 ; listan kytkimet samassa järjestyksessä kuin rivit, 0 tai 1:
Dev_Vaikea     = $7FFBB0 ; 1 = HARD. Käytössä vasta V2:ssa
Dev_Kuolematon = $7FFBB2
Dev_Ammukset   = $7FFBB4
Dev_Raivo      = $7FFBB6
Dev_Kunto      = $7FFBB8
Dev_TGLoput    = $7FFBBA ; 1 = devmodesta avattu Training Grounds: kaikki lopputasot auki, ei ennätyksiä

; Valikko, kello ja tulokset: $7FFC00-FCFF
BR_KelloRuudut   = $7FFC00  ; 0-59
BR_KelloSekunnit = $7FFC02  ; 0-59
BR_KelloMinuutit = $7FFC04  ; 0-99
BR_TulosAika     = $7FFC06  ; ruutuja tulosten näyttämisen alusta
BR_TulosLoppu    = $7FFC08  ; 1 = tuloksista poistutaan, kuva pimenee
BR_KelloPomo     = $7FFC0A  ; pomo, jonka aikaan kello lisää: BR_Pomo hetkellä, jolloin kello käynnistyi
BR_PomoAjat      = $7FFC10  ; 10 pomoa: minuutit (0-99) ja ruudut (0-3599), yhteensä 40 tavua
BR_TulosAjat     = $7FFC40  ; tulosten aikojen laatat: kokonaisaika ja 10 pomoa, 8 laattaa kukin, 176 tavua

; Huoneet: $7FFD00-FDFF
Huone_ValoNyt    = $7FFD00  ; paletissa oleva kirkkaus, 0-16
Huone_Laskuri    = $7FFD02  ; valon ajastin
Huone_ValoTaulu  = $7FFD20  ; 32 sanaa: värikomponentti -> himmennetty
Huone_Varit      = $7FFD60  ; laataston paletit 4-6 täydellä kirkkaudella, 48 väriä
Huone_NimiRivi   = $7FFDC0  ; valintajalustojen nimet, 32 laattaa

; Vaikeutetut pomot (v2.asm): $7FFE00-FFFF
BR_Vaikea        = $7FFE00  ; 1 = vaikeutetut pomot. Boss rushissa kirjoittaa valikko, tavallisessa pelissä V2_HuoneVaihtuu.
V2_Valinta       = $7FFE02  ; valikossa rivillä BOSS RUSH valittu: 0 = NORMAL, 1 = HARD
V2_Pimea         = $7FFE04  ; ruutuja, jotka huone on vielä musta
V2_ValoTaso      = $7FFE06  ; 0 = taistelun valo, 1 = raivovaiheen valo
V2_Hiljaisuus    = $7FFE08  ; ruutuja, kunnes V2_Kappale alkaa
V2_Kappale       = $7FFE0A
V2_Vaihe         = $7FFE0C  ; pomon vaihe: 0 = ei vielä herännyt, 1 = taistelu, 2 = raivo, 3 = kuollut
V2_Askeleet      = $7FFE0E  ; askelia edellisestä hyökkäyksestä. Ennen pomon heräämistä ruutuja huoneeseen tulosta (V2_Alkupimeys)
V2_Hyokkays      = $7FFE10  ; viimeksi valittu hyökkäys
V2_OsumaRuutu    = $7FFE12  ; ruutu, jolla Samukseen viimeksi osui
V2_Kirkkaat      = $7FFE14  ; bitit 2-7: taustan paletit, jotka eivät himmene eivätkä sammu
V2_PeliValinta   = $7FFE16  ; ja rivillä START GAME. Tallennetulla pelillä se on tallennuksen vaikeus eikä vaihdu
!V2_PomonMuisti  = $7FFE20  ; 96 tavua vuorossa olevan pomon omia muuttujia. V2_NollaaPomo nollaa. Nimet ovat pomon tiedostossa
!V2_PomonMuistiKoko = $60
V2_Varit         = $7FFE80  ; paletit 2-7 taistelun ja raivovaiheen kirkkaudella, 2 x 192 tavua

; Training Grounds (tg.asm). Tämä lohko nollautuu käynnistyksessä: $7FFBC0-FBDF
TG_Tila          = $7FFBC0  ; 1 = Training Groundsin huone on kesken. BR_Tila on silloin 2
TG_Valikossa     = $7FFBC2  ; 1 = listaruutu on Training Groundsin eikä devmoden
TG_Kohta         = $7FFBC4  ; listan kohdistin: tekniikka 0-111, sen jälkeen kytkimet
TG_Taso          = $7FFBC6  ; listan kohdistin: taso 0-4
; Listan avaaminen alustaa nämä. Alueella on suurten huoneiden tausta, mutta Training Groundsin huoneet ovat niin pieniä
; (enintään 40 ruutua, tarkistaa tyokalut/tg.py), etteivät ne yllä tähän: $7FF000-F9FF
; ja TG_Ennatykset $7FE800-EC5F: 40 ruudun tausta loppuu $7FE601
!TG_RAM_Alku     = $7FF000
!TG_RAM_Loppu    = $7FF9FF
TG_Huone         = $7FF000  ; huoneen numero: tekniikka * 5 + taso, 0-559
TG_Siirto        = $7FF002  ; 0 = ei siirtymää, 1 = kuva pimenee ja sitten huoneeseen TG_Kohde
TG_Kohde         = $7FF004  ; huone 0-559 ja $4000, kun tullaan maaliovesta. $FFFF = listaan
TG_Uusi          = $7FF006  ; 1 = huone on juuri ladattu eikä Samusta ole vielä alustettu
TG_Kesken        = $7FF008  ; 1 = lähtöviiva on ylitetty ja kello käy
TG_Aika          = $7FF00A  ; yrityksen ruudut
TG_Maalissa      = $7FF00C  ; 1 = maali saavutettu, 2 = ja se on uusi ennätys
TG_Putki         = $7FF00E  ; onnistumisia peräkkäin
TG_EdellinenX    = $7FF010
TG_EiEnnatysta   = $7FF012  ; 1 = hidastus, mallisuoritus tai omat varusteet ovat olleet käytössä yrityksen aikana
TG_Ruudut        = $7FF014  ; pelin laskemat ruudut huoneen alusta. Ei kasva hidastuneella ruudulla
TG_Hidastus      = $7FF016  ; kytkin: 1 = puolinopeus
TG_NaytaNapit    = $7FF018  ; kytkin
TG_OmatVarusteet = $7FF01A  ; kytkin
TG_OmatEsineet   = $7FF01C  ; bitit kuin CollectedItems
TG_OmatSateet    = $7FF01E  ; ja CollectedBeams
TG_Napit         = $7FF020  ; napit, jotka peli tällä ruudulla sai: pelaajan tai mallin
; Mallisuoritus
TG_Malli         = $7FF022  ; 0 = ei, 1 = alkaa, kun huone on ladattu, 2 = käynnissä, 3 = loppunut
TG_MalliOsoite   = $7FF024  ; seuraava nauhan rivi, 3 tavua
TG_MalliKesto    = $7FF028  ; ruutuja jäljellä tällä rivillä
TG_MalliNapit    = $7FF02A  ; pohjassa olevat napit pelin oletusasetuksin
TG_MalliViive    = $7FF02C  ; ruutuja mallin alkuun tai lopusta poistumiseen
TG_MalliOhjaus   = $7FF02E  ; nauhoitus ja testit: 1 = napit tulevat muuttujasta TG_MalliNapit eivätkä ROMista
TG_MalliPyynto   = $7FF030  ; 1 = tauolla pyydettiin mallisuoritusta
; Tekstit ja palaute
TG_PalkkiArvo    = $7FF032  ; ruutuja ikkunan alusta, negatiivinen = liian aikaisin
TG_PalkkiLeveys  = $7FF034  ; ikkunan leveys ruutuina, 0 = palkkia ei näytetä
TG_PalkkiTulos   = $7FF036  ; 0 = EARLY, 1 = GOOD, 2 = LATE
TG_Kierto        = $7FF038  ; rivi, joka lähetetään seuraavaksi varmuuden vuoksi
TG_OhjeNakyy     = $7FF03A  ; 1 = näkyy, 2 = tultiin maaliovelta: ohje tulee vasta lähtöalueella
TG_Vari          = $7FF03C  ; tekstin paletti ja prioriteetti
TG_PalkkiAika    = $7FF03E  ; ruutuja, jotka palkki tai palaute vielä näkyy
TG_Sivu          = $7FF040  ; 1 = listaruudussa on varustesivu
TG_Tekniikka     = $7FF042  ; tekniikan taulukon osoite, 3 tavua
TG_HuoneTiedot   = $7FF046  ; huoneen taulukon osoite pankissa $B8
TG_VarusteKohta  = $7FF048  ; varustesivun kohdistin
TG_Paluulla      = $7FF04A  ; 1 = Samus tuli maaliovesta tai pääsi maaliin: reitti alkuun on auki, kunnes lähtöviiva ylitetään
TG_ListaSivu     = $7FF04C  ; listan sivu, 9 riviä sivulla (SIVUT tiedostossa tyokalut/tg.py)
TG_Vesi          = $7FF04E  ; veden tai laavan pinta pikseleinä huoneen yläreunasta, 0 = huoneessa ei ole kumpaakaan
!TG_TekniikanMuisti = $7FF050 ; 64 tavua nykyisen tekniikan omia muuttujia. Nollautuu, kun huone latautuu
!TG_TekniikanMuistiKoko = $40
TG_VesiTaulut    = $7FF090  ; veden värin kaksi HDMA-taulukkoa, 16 tavua kumpikin
TG_VesiOlio      = $7FF0B0  ; ja niitä näyttävä HDMA-olio
TG_VesiVuoro     = $7FF0B2  ; 0 tai 16: taulukko, joka kirjoitetaan seuraavaksi
TG_LoppuKello    = $7FF0B6  ; lopputaso: 0 = suoritus ei ole käynnissä, 1 = kello käy osasta toiseen, 2 = viimeinen osa läpäisty
TG_LoppuTehty    = $7FF0B8  ; TG_LaskeLoppu: läpäistyt vaatimukset
TG_LoppuTarve    = $7FF0BA  ; ja kaikki vaatimukset
TG_LoppuAuki     = $7FF0BC  ; listan piirto: 0 = rivin lopputaso on lukossa
TG_VesiEdTila    = $7FF0B4  ; GameState edellisellä ruudulla
TG_PidaPutki     = $7FF0BE  ; 1 = sama pomohuone latautuu uutta yritystä varten, ja putki jatkuu (TG_UusiYritys)
TG_Saannot       = $7FF0C0  ; tason numero 0-4, jonka säännöillä tekniikan rutiinit toimivat (TG_TasoX). Lopputason osa valitsee sen itse, 5 = oma rivi
TG_LoppuOsa      = $7FF0C2  ; 1 = listalta valittiin lopputason yksi osa: harjoittelua ilman ennätystä, ja osan ovi vie listaan
TG_MalliArpa     = $7FF0C4  ; satunnaisluku ennen mallia, 0 = ei tallessa: malli lukitsee satunnaisluvun, pelaaja saa sen takaisin
TG_KuumaEnergia  = $7FF0C6  ; kuuma huone: energia, joka pysyy, kun kello ei käy. 0 = huone alkoi juuri
; Seuraava vapaa sana on $7FF0C8
TG_PaluuKierros  = $7FF10C  ; kasvaa kahdella lähtöviivalla: särkyneet lohkot palaavat silloin (TG_PLM_Paluu)
TG_Likaiset      = $7FF110  ; 22 sanaa: 1 = rivi on lähettämättä
TG_Rivit         = $7FF200  ; BG3-rivit 5-26, 22 x 64 tavua
; Paluu harjoittelusta OPTION MODE -ruutuun (paluu.asm). Säilyy uudelleenkäynnistyksen yli, koska se nollaa vain pankin $7E ja
; alueen $7FFB00-FFFF. Muulloin sisältö on satunnainen, ja siksi tunnisteessa on kaksi sanaa.
TG_Ennatykset    = $7FE800  ; 560 sanaa: aika ruutuina tai tasolla 1 putki, 0 = ei ennätystä
TG_PaluuTunniste = $7FF7C0
TG_PaluuVaihe    = $7FF7C4
TG_PaluuAsetukset = $7FF7C6 ; UpBinding-AimUpBinding, 11 sanaa
TG_PaluuTekstit  = $7FF7DC  ; AltText ja Moonwalk
TG_PaluuPeruutus = $7FF7E0  ; IconCancel

; Haamu ja sekoitus: Training Groundsin huoneessa vapaata, koska huoneen kenttä, lohkojen lisätiedot ja tausta loppuvat ennen näitä
; (enintään 40 ruutua). $7FE800-EC5F on ennätysten.
!Haamu_Puskuri       = $7F5002  ; nauhoitus, $7F5002-63FF. Huoneen lataus kirjoittaa päälle
!Haamu_Puskuri_Loppu = $7F63FF
!Haamu_RAM_Alku      = $7FEC60
!Haamu_RAM_Loppu     = $7FECFF
!Seka_RAM_Alku       = $7FED00
!Seka_RAM_Loppu      = $7FEDFF
; Tallennusmuisti: TG:n ennätykset loppuvat osoitteeseen $70187F, ja $701FE0-1FFF on pelin oma
!Seka_SRAM_Alku      = $701880
!Seka_SRAM_Loppu     = $7018FF
!Haamu_SRAM_Alku     = $701900
!Haamu_SRAM_Loppu    = $701FDF

; Samuksen paikka huoneen sisällä, kun hän on tullut vasemmasta ovesta (seisoo ovilaatikon korkeudella).
!Huone_OviX = $0030
!Huone_OviY = $008B
; Kierroksen aloituspaikka aloituskammiossa.
!Huone_AlkuSamusY = $00BB
!Huone_AlkuSamusX = $0010       ; ruudun keskeltä

; Samuksen paikka Varjo-Samuksen huoneen vasemmalla ovella.
!Varjo_SamusX = $0030
!Varjo_SamusY = $00AB

; --- Vapaa ROM-tila --------------------------------------------------------
; Käyttö: org !ROM_x_Alku ... koodi ... warnpc !ROM_x_Loppu+1
; Pankissa $B8 (kokonaan tyhjä) on JSL:llä kutsuttava koodi. Muut lohkot ovat dataa tai JSR-koodia, jonka on oltava pelin pankissa.

; Perusta
!ROM_Perusta_B8_Alku  = $B88000
!ROM_Perusta_B8_Loppu = $B880FF

; Devmode
!ROM_Dev_B8_Alku      = $B89000
!ROM_Dev_B8_Loppu     = $B899FF
!ROM_Dev_82_Alku      = $82FE00
!ROM_Dev_82_Loppu     = $82FFFF

; Valikko, kello ja tulokset
!ROM_Valikko_B8_Alku  = $B88100
!ROM_Valikko_B8_Loppu = $B88FFF
!ROM_Valikko_82_Alku  = $82F70F
!ROM_Valikko_82_Loppu = $82FA7F

; Kulku
!ROM_Kulku_B8_Alku    = $B8A000
!ROM_Kulku_B8_Loppu   = $B8AAFF
!ROM_Kulku_82_Alku    = $82FC00
!ROM_Kulku_82_Loppu   = $82FC7F
!ROM_Kulku_83_Alku    = $83D000  ; ovien otsikot
!ROM_Kulku_83_Loppu   = $83DFFF
!ROM_Kulku_84_Alku    = $84F800  ; PLM:t
!ROM_Kulku_84_Loppu   = $84F87F
!ROM_Kulku_85_Alku    = $859643  ; viestiruutu
!ROM_Kulku_85_Loppu   = $8599FF
!ROM_HardPeli_85_Alku = $859A00  ; peruspelin HARD: täyttöasemien vahvistusviestit
!ROM_HardPeli_85_Loppu = $859FFF
!ROM_Kulku_8F_Alku    = $8FF800  ; huoneiden ja ovien rutiinit
!ROM_Kulku_8F_Loppu   = $8FF8FF
!ROM_Kulku_94_Alku    = $94B19F  ; ovien törmäykset
!ROM_Kulku_94_Loppu   = $94C7FF
!ROM_Kulku_A5_Alku    = $A5FFC0  ; Draygonin kuolema. $A5F95A-FFBF on vaikeutettujen pomojen
!ROM_Kulku_A5_Loppu   = $A5FFFF
!ROM_Kulku_80_Alku    = $80FF00  ; alkuintron ohitus
!ROM_Kulku_80_Loppu   = $80FFBF

; Huoneet
!ROM_Huoneet_B8_Alku  = $B8E000
!ROM_Huoneet_B8_Loppu = $B8E7FF
!ROM_Huoneet_83_Alku  = $83AD66  ; ovien otsikot ja FX
!ROM_Huoneet_83_Loppu = $83CFFF
!ROM_Huoneet_84_Alku  = $84EFD3  ; PLM:t
!ROM_Huoneet_84_Loppu = $84F1FF
!ROM_Reitti_84_Alku   = $84F980  ; käytävän salaisen reitin PLM
!ROM_Reitti_84_Loppu  = $84F9FF
!ROM_Huoneet_8F_Alku  = $8FE99B  ; huoneiden otsikot
!ROM_Huoneet_8F_Loppu = $8FEBFF
!ROM_Huoneet_CE_Alku  = $CEB22E  ; pakattu kenttädata
!ROM_Huoneet_CE_Loppu = $CEBBFF

; V4. Lohkot ovat eri pankeissa kuin Training Groundsin, jotta V3:n uudet erät eivät osu niihin
!ROM_Vali_9B_Alku     = $9BCBFB  ; välihuoneet: JSL:llä kutsuttava koodi ja taulukot
!ROM_Vali_9B_Loppu    = $9BDFFF
!ROM_Vali_8C_Alku     = $8CF3E9  ; ja data
!ROM_Vali_8C_Loppu    = $8CF4FF
!ROM_HardPeli_8C_Alku = $8CF500  ; loppuruudun DEATHS-spritemap
!ROM_HardPeli_8C_Loppu = $8CF6FF
!ROM_Varjo_81_Alku    = $81EF1A  ; Varjo-Samus (lisays-5)
!ROM_Varjo_81_Loppu   = $81FEFF
!ROM_Varjo_A3_Alku    = $A3F311  ; vihollispankki
!ROM_Varjo_A3_Loppu   = $A3FFFF
!ROM_Varjo_A2_Alku    = $A2F498
!ROM_Varjo_A2_Loppu   = $A2FFFF
!ROM_Varjo_85_Alku    = $85FE00  ; HARD-merkintä tallennuspaikoille (v2/tallennus.asm)
!ROM_Varjo_85_Loppu   = $85FFFF
!ROM_Varjo_A0_Alku    = $A0FF00  ; vihollisotsikko
!ROM_Varjo_A0_Loppu   = $A0FFFF
!ROM_Varjo_B4_Alku    = $B4FFE8  ; haavoittuvuudet
!ROM_Varjo_B4_Loppu   = $B4FFFF

; Training Grounds
!ROM_TG_B8_Alku       = $B8B000  ; runko
!ROM_TG_B8_Loppu      = $B8DFFF
!ROM_TG_B8_2_Alku     = $B8E800  ; listan taulukot (tyokalut/tg.py). Pankin lohkot 11 ja 12 ovat tekniikoille
!ROM_TG_B8_2_Loppu    = $B8FFFF
!ROM_TG_UudetTekniikat11_Alku   = $B89A00
!ROM_TG_UudetTekniikat11_Loppu  = $B89FFF
!ROM_TG_UudetTekniikat12_Alku   = $B8AB00
!ROM_TG_UudetTekniikat12_Loppu  = $B8AFFF
!ROM_TG_82_Alku       = $82FC80  ; valikon tilat
!ROM_TG_82_Loppu      = $82FDFF
!ROM_TG_84_Alku       = $84F400  ; erän 3 omat PLM:t
!ROM_TG_84_Loppu      = $84F7FF
!ROM_TG_84_2_Alku     = $84F200  ; vapaa: paluureittien laatat ovat lohkossa ROM_TG_Tiedot
!ROM_TG_84_2_Loppu    = $84F3FF
!ROM_TG_84_3_Alku     = $84F880  ; peruspelin HARD: täyttöasemien PLM-koukut
!ROM_TG_84_3_Loppu    = $84F97F
!ROM_HardPeli_84_Alku = !ROM_TG_84_3_Alku
!ROM_HardPeli_84_Loppu = !ROM_TG_84_3_Loppu
!ROM_TG_83_Alku       = $83E000  ; yhteinen ovi
!ROM_TG_83_Loppu      = $83E0FF
!ROM_TG_8F_Alku       = $8FEC00  ; huoneiden otsikot, yksi kutakin kokoa kohti (tyokalut/tg.py)
!ROM_TG_8F_Loppu      = $8FF7FF
!ROM_TG_8F_2_Alku     = $8FF900
!ROM_TG_8F_2_Loppu    = $8FFFFF
; Tekniikoilla 0-35 on 1 kt kullakin samassa järjestyksessä kuin TEKNIIKAT tiedostossa tyokalut/tg.py
!ROM_TG_Tekniikat_Alku  = $80CE00
!ROM_TG_Tekniikat_Loppu = $80FDFF
!ROM_TG_Tekniikat2_Alku  = $83E400
!ROM_TG_Tekniikat2_Loppu = $83FFFF
!ROM_TG_Tekniikat3_Alku  = $87CC00
!ROM_TG_Tekniikat3_Loppu = $87FFFF
!ROM_TG_Tekniikat4_Alku  = $88F000
!ROM_TG_Tekniikat4_Loppu = $88FFFF
!ROM_TG_A0_Alku       = $A0FB00  ; omat vihollisotsikot, 64 tavua kukin: pseudoscrew +0, hitboxing +$40, kago +$80, xplasma +$C0. Täynnä
!ROM_TG_A0_Loppu      = $A0FBFF
!ROM_TG_A1_Alku       = $A1EBD1  ; huoneiden viholliset
!ROM_TG_A1_Loppu      = $A1FFFF
!ROM_TG_B4_Alku       = $B4FE00  ; ja niiden kuvat ja paletit
!ROM_TG_B4_Loppu      = $B4FFE7
; Pakatut kentät ja mallisuoritukset, myös lohkot 14-: tyokalut/tg.py täyttää lohkot järjestyksessä
!ROM_TG_Data1_Alku    = $CEBC00
!ROM_TG_Data1_Loppu   = $CEFFFF
!ROM_TG_Data2_Alku    = $DED1C0
!ROM_TG_Data2_Loppu   = $DEFFFF
!ROM_TG_Data3_Alku    = $DFD4DF
!ROM_TG_Data3_Loppu   = $DFFFFF
; Tekniikat 36-111 (tyokalut/tg.py). Vain pankit $80-$BF kelpaavat, koska koodi lukee työmuistia osoitteista $0000-$1FFF
!ROM_TG_UudetTekniikat1_Alku    = $89EC00
!ROM_TG_UudetTekniikat1_Loppu   = $89FFFF
!ROM_TG_UudetTekniikat2_Alku    = $8EE600
!ROM_TG_UudetTekniikat2_Loppu   = $8EFFFF
!ROM_TG_UudetTekniikat3_Alku    = $8AE980
!ROM_TG_UudetTekniikat3_Loppu   = $8AFFFF
!ROM_TG_UudetTekniikat4_Alku    = $AFEC00
!ROM_TG_UudetTekniikat4_Loppu   = $AFFFFF
!ROM_TG_UudetTekniikat5_Alku    = $ACEE00
!ROM_TG_UudetTekniikat5_Loppu   = $ACFFFF
!ROM_TG_UudetTekniikat6_Alku    = $B0EE00
!ROM_TG_UudetTekniikat6_Loppu   = $B0FFFF
!ROM_TG_UudetTekniikat7_Alku    = $92EE00
!ROM_TG_UudetTekniikat7_Loppu   = $92FFFF
!ROM_TG_UudetTekniikat8_Alku    = $99EE80
!ROM_TG_UudetTekniikat8_Loppu   = $99FFFF
!ROM_TG_UudetTekniikat9_Alku    = $B5F000
!ROM_TG_UudetTekniikat9_Loppu   = $B5FFFF
!ROM_TG_UudetTekniikat10_Alku   = $B6F200
!ROM_TG_UudetTekniikat10_Loppu  = $B6FFFF
; ROMin laajennettu osa $E0-$FF (tyokalut/rakenna.py: ROM_KOKO). Alkuperäisessä ROMissa sitä ei ole.
!ROM_TG_Data14_Alku   = $E08000
!ROM_TG_Data14_Loppu  = $E0FFFF
!ROM_TG_Data15_Alku   = $E18000
!ROM_TG_Data15_Loppu  = $E1FFFF
!ROM_TG_Data16_Alku   = $E28000
!ROM_TG_Data16_Loppu  = $E2FFFF
!ROM_TG_Data17_Alku   = $E38000
!ROM_TG_Data17_Loppu  = $E3FFFF
!ROM_TG_Data18_Alku   = $E58000
!ROM_TG_Data18_Loppu  = $E5FFFF
!ROM_TG_Data19_Alku   = $E68000
!ROM_TG_Data19_Loppu  = $E6FFFF
!ROM_TG_Data20_Alku   = $E78000
!ROM_TG_Data20_Loppu  = $E7FFFF
!ROM_TG_Data21_Alku   = $E88000
!ROM_TG_Data21_Loppu  = $E8FFFF
!ROM_TG_Data22_Alku   = $E98000
!ROM_TG_Data22_Loppu  = $E9FFFF
; Koodi pankeissa $C0-FF toimii, kun DB on pankki $80-BF: osoitteet $0000-1FFF luetaan DB:n kautta. Omat taulukot luetaan pitkällä
; osoitteella.
!ROM_Haamu_Alku       = $EA8000  ; haamun koodi
!ROM_Haamu_Loppu      = $EAFFFF
!ROM_Haamu_Data1_Alku  = $EB8000 ; mallisuoritusten haamut
!ROM_Haamu_Data1_Loppu = $EBFFFF
!ROM_Haamu_Data2_Alku  = $EC8000
!ROM_Haamu_Data2_Loppu = $ECFFFF
!ROM_Haamu_Data3_Alku  = $ED8000
!ROM_Haamu_Data3_Loppu = $EDFFFF
!ROM_Seka_Alku        = $EE8000  ; sekoitus
!ROM_Seka_Loppu       = $EEFFFF
!ROM_TG_EF_Alku       = $EF8000  ; Training Groundsin lisäkoodi (tyyli, sateet, motherbrain)
!ROM_TG_EF_Loppu      = $EFFFFF
!ROM_TG_Tiedot_Alku   = $E48000  ; huoneiden tiedot, PLM:t ja paluureittien laatat sekä lopputasojen vaatimukset: osoitteet ovat sanoja
!ROM_TG_Tiedot_Loppu  = $E4FFFF
!TG_TiedotPankki      = $E40000

; Vaikeutetut pomot. Yhteinen pohja (v2/pohja.asm, v2/valo.asm):
!ROM_V2_82_Alku       = $82FA80  ; valikon kytkin
!ROM_V2_82_Loppu      = $82FBFF
!ROM_V2_85_Alku       = $85A000
!ROM_V2_85_Loppu      = $85A3FF
; Jokaisella pomolla on omat lohkot. $85: JSL:llä kutsuttava koodi ja data. $84: PLM:t. $86: ammukset.
!ROM_V2_BT_85_Alku  = $85A400  ; Bomb Torizo
!ROM_V2_BT_85_Loppu = $85ACFF
!ROM_V2_BT_84_Alku  = $84FA00
!ROM_V2_BT_84_Loppu = $84FA97
!ROM_V2_BT_86_Alku  = $86F4A6
!ROM_V2_BT_86_Loppu = $86F5D1
!ROM_V2_SS_85_Alku  = $85AD00  ; Spore Spawn
!ROM_V2_SS_85_Loppu = $85B5FF
!ROM_V2_SS_84_Alku  = $84FA98
!ROM_V2_SS_84_Loppu = $84FB2F
!ROM_V2_SS_86_Alku  = $86F5D2
!ROM_V2_SS_86_Loppu = $86F6FF
!ROM_V2_SS_89_Alku  = $89DC00  ; myrkyn kuvat ja ympyrän taulukot
!ROM_V2_SS_89_Loppu = $89DEFF
!ROM_V2_KR_85_Alku  = $85B600  ; Kraid
!ROM_V2_KR_85_Loppu = $85BEFF
!ROM_V2_KR_84_Alku  = $84FB30
!ROM_V2_KR_84_Loppu = $84FBC7
!ROM_V2_KR_86_Alku  = $86F700
!ROM_V2_KR_86_Loppu = $86F81F
!ROM_V2_CR_85_Alku  = $85BF00  ; Crocomire
!ROM_V2_CR_85_Loppu = $85C7FF
!ROM_V2_CR_84_Alku  = $84FBC8
!ROM_V2_CR_84_Loppu = $84FC5F
!ROM_V2_CR_86_Alku  = $86F820
!ROM_V2_CR_86_Loppu = $86F93F
!ROM_V2_PH_85_Alku  = $85C800  ; Phantoon
!ROM_V2_PH_85_Loppu = $85D0FF
!ROM_V2_PH_84_Alku  = $84FC60
!ROM_V2_PH_84_Loppu = $84FCF7
!ROM_V2_PH_86_Alku  = $86F940
!ROM_V2_PH_86_Loppu = $86FA5F
!ROM_V2_BO_85_Alku  = $85D100  ; Botwoon
!ROM_V2_BO_85_Loppu = $85D9FF
!ROM_V2_BO_84_Alku  = $84FCF8
!ROM_V2_BO_84_Loppu = $84FD8F
!ROM_V2_BO_86_Alku  = $86FA60
!ROM_V2_BO_86_Loppu = $86FB7F
!ROM_V2_DR_85_Alku  = $85DA00  ; Draygon
!ROM_V2_DR_85_Loppu = $85E2FF
!ROM_V2_DR_84_Alku  = $84FD90
!ROM_V2_DR_84_Loppu = $84FE27
!ROM_V2_DR_86_Alku  = $86FB80
!ROM_V2_DR_86_Loppu = $86FC9F
!ROM_V2_DR_8D_Alku  = $8DFFF1  ; pienen Draygonin ammuksen kuva. Pankki on tämän jälkeen täynnä
!ROM_V2_DR_8D_Loppu = $8DFFFF
!ROM_V2_DR_A0_Alku  = $A0FC00  ; pienen Draygonin otsikko ja johdon kuvataulukko
!ROM_V2_DR_A0_Loppu = $A0FDFF
!ROM_V2_DR_A8_Alku  = $A8FA00  ; ja tekoäly
!ROM_V2_DR_A8_Loppu = $A8FFFF
!ROM_V2_GT_85_Alku  = $85E300  ; Golden Torizo
!ROM_V2_GT_85_Loppu = $85EBFF
!ROM_V2_GT_84_Alku  = $84FE28
!ROM_V2_GT_84_Loppu = $84FEBF
!ROM_V2_GT_86_Alku  = $86FCA0
!ROM_V2_GT_86_Loppu = $86FDBF
!ROM_V2_GT_89_Alku  = $89DF00  ; ruudun kulku ja piirto
!ROM_V2_GT_89_Loppu = $89EBFF
!ROM_V2_GT_A0_Alku  = $A0FE00  ; vihollislista
!ROM_V2_GT_A0_Loppu = $A0FEFF
!ROM_V2_GT_B4_Alku  = $B4F4B8  ; spriteoliot ja Draygonin osien piirto
!ROM_V2_GT_B4_Loppu = $B4FDFF
!ROM_V2_RI_85_Alku  = $85EC00  ; Ridley
!ROM_V2_RI_85_Loppu = $85F4FF
!ROM_V2_RI_84_Alku  = $84FEC0
!ROM_V2_RI_84_Loppu = $84FF57
!ROM_V2_RI_86_Alku  = $86FDC0
!ROM_V2_RI_86_Loppu = $86FEDF
!ROM_V2_MB_85_Alku  = $85F500  ; Mother Brain
!ROM_V2_MB_85_Loppu = $85FDFF
!ROM_V2_MB_84_Alku  = $84FF58
!ROM_V2_MB_84_Loppu = $84FFEF
!ROM_V2_MB_86_Alku  = $86FEE0
!ROM_V2_MB_86_Loppu = $86FFFF
; Pomon oma pankki: käskylistat ja JSR:llä kutsuttavat toiminnot
!ROM_V2_BT_Oma_Alku  = $AAF7D3
!ROM_V2_BT_Oma_Loppu = $AAFB7F
!ROM_V2_GT_Oma_Alku  = $AAFB80
!ROM_V2_GT_Oma_Loppu = $AAFFFF
!ROM_V2_SS_Oma_Alku  = $A5F95A
!ROM_V2_SS_Oma_Loppu = $A5FBFF
!ROM_V2_DR_Oma_Alku  = $A5FC00
!ROM_V2_DR_Oma_Loppu = $A5FFBF
!ROM_V2_CR_89_Alku  = $89AF00  ; Crocomiren luuranko ja lentävä pää
!ROM_V2_CR_89_Loppu = $89B7FF
!ROM_V2_PH_89_Alku = $89B800  ; Phantoonin haamujen pienennys
!ROM_V2_PH_89_Loppu = $89BAFF
!ROM_V2_CR_Luu_Alku = $89BB00  ; Crocomiren luurangon halkeamat
!ROM_V2_CR_Luu_Loppu = $89DAFF
!ROM_Vali_89_Alku   = $89DB00  ; välihuoneiden vihjekypärän kuva (item-PLM lataa pankista $89 myös tauolta palatessa)
!ROM_Vali_89_Loppu  = $89DBFF
!ROM_V2_KR_Oma_Alku  = $A7FF82
!ROM_V2_KR_Oma_Loppu = $A7FFBF
!ROM_V2_PH_Oma_Alku  = $A7FFC0
!ROM_V2_PH_Oma_Loppu = $A7FFFF
!ROM_V2_PH_Oma2_Alku = $A78B2E  ; Kraidin kuvataulukoita, joita peli ei käytä
!ROM_V2_PH_Oma2_Loppu = $A78C6B
!ROM_V2_PH_AD_Alku  = $ADF444  ; Phantoonin haamujen piirto
!ROM_V2_PH_AD_Loppu = $ADFBFF
!ROM_V2_CR_Oma_Alku  = $A4F6C0
!ROM_V2_CR_Oma_Loppu = $A4FFFF
!ROM_V2_BO_Oma_Alku  = $B3ED77
!ROM_V2_BO_Oma_Loppu = $B3FFFF
!ROM_V2_RI_Oma_Alku  = $A6FEBC
!ROM_V2_RI_Oma_Loppu = $A6FFFF
!ROM_V2_MB_Oma_Alku  = $A9FB70
!ROM_V2_MB_Oma_Loppu = $A9FFFF

; Peruspelin HARD-lisät (src/hardpeli/)
!ROM_HardPeli_80_Alku  = $80FE00  ; NMI-valopulssi ja pakoajat
!ROM_HardPeli_80_Loppu = $80FEFF
!ROM_HardPeli_8B_Alku  = $8BF760  ; loppuruudun kuolemalaskuri
!ROM_HardPeli_8B_Loppu = $8BFFFF
!ROM_HardPeli_93_Alku  = $93F61D  ; valkean säteen piirron nopea tarkistus pankissa $93
!ROM_HardPeli_93_Loppu = $93F6FF
!ROM_HardPeli_A0_Alku  = $A0F7D3  ; vihollisten 1,125x nopeuden apukutsu pankissa $A0
!ROM_HardPeli_A0_Loppu = $A0FAFF
!ROM_HardPeli_F0_Alku  = $F08000  ; pääkoodi ja taulukot laajennetussa ROMissa
!ROM_HardPeli_F0_Loppu = $F0FFFF

; Jakamatta: $80:CD8E-CDFF ja muiden pankkien loput (disassemblyn Freespace_*).
; Rakennus pysähtyy, jos kaksi lohkoa menee päällekkäin.
