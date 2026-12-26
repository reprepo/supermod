; Modin muisti: RAM-muuttujat ja vapaan ROM-tilan jako.
; Jokainen osa muokkaa vain omaa lohkoaan, niin haarat eivät mene ristiin.

; --- RAM -------------------------------------------------------------------
; Tavallinen peli ei käytä aluetta $7F:FA02-FFFF pelin eikä valikoiden aikana (vain lopputekstit kirjoittavat siihen).
; perusta.asm nollaa alueen $7F:FB00-FFFF käynnistyksessä ja soft resetissä. Osoitteet ovat pitkiä: LDA.L BR_Tila.

!BR_RAM_Alku = $7FFB00
!BR_RAM_Koko = $0500

; Yhteiset: osien välinen rajapinta. Kaikki 16-bittisiä.
BR_Tila      = $7FFB00  ; 0 = tavallinen peli, 1 = boss rush. Kirjoittaa valikko, lukevat kaikki.
BR_Pomo      = $7FFB02  ; monesko pomo on vuorossa, 0-9. Kirjoittaa kulku.
BR_KelloKay  = $7FFB04  ; 1 = kello käy, 0 = pysähdyksissä. Kirjoittaa kulku.
BR_Valmis    = $7FFB06  ; 1 = kierros voitettu (kulku), 2 = valo on palannut ja tulokset näkyvät (tuloshuone).

; Kulku: $7FFB10-FBFF
BR_PaikkaX   = $7FFB10  ; Samuksen paikka oven siirtymän jälkeen, 0 = peli laskee sen itse
BR_PaikkaY   = $7FFB12
BR_OviSuunta = $7FFB14  ; suunta, johon huoneesta poistuttiin
BR_ViestiNahty = $7FFB16 ; monennenko pomon kyvyt on jo kerrottu, 1-10. 0 = ei minkään
; Hallin valinta. Kulku kirjoittaa ennen kuin halli latautuu, huoneet lukee ja kutsuu kosketuksesta BR_Valitse, A = 1-3.
BR_Valinta     = $7FFB18 ; 0 = tässä hallissa ei ole valintaa, 1 = jalustat odottavat, 2 = valinta on tehty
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
BR_ValintaMuistiLoppu = $7FFB2C ; uusi kierros nollaa tähän asti
BR_ArvontaLukko   = $7FFB2E ; testejä varten: kyvyn numero, joka voittaa arvonnan aina, kun se on ehdolla. 0 = satunnainen
BR_Ehdokkaat      = $7FFB30 ; 16 sanaa
BR_ViestiLista    = $7FFB50 ; viestiin tulevien nimien osoitteet pankissa $85, enintään 5 ja lopuksi 0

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
BR_Vaikea        = $7FFE00  ; 1 = boss rush vaikeutetuilla pomoilla. Kirjoittaa valikko.
V2_Valinta       = $7FFE02  ; valikossa valittu: 0 = NORMAL, 1 = HARD
V2_Pimea         = $7FFE04  ; ruutuja, jotka huone on vielä musta
V2_ValoTaso      = $7FFE06  ; 0 = taistelun valo, 1 = raivovaiheen valo
V2_Hiljaisuus    = $7FFE08  ; ruutuja, kunnes V2_Kappale alkaa
V2_Kappale       = $7FFE0A
V2_Vaihe         = $7FFE0C  ; pomon vaihe: 0 = ei vielä herännyt, 1 = taistelu, 2 = raivo, 3 = kuollut
V2_Askeleet      = $7FFE0E  ; askelia edellisestä hyökkäyksestä
V2_Hyokkays      = $7FFE10  ; viimeksi valittu hyökkäys
V2_OsumaRuutu    = $7FFE12  ; ruutu, jolla Samukseen viimeksi osui
V2_Kirkas        = $7FFE14  ; paletti, joka ei himmene, tavuina paletista 2 laskien. $FFFF = kaikki himmenevät
V2_Suunta        = $7FFE16  ; Spore Spawn: ruutuja seuraavaan suunnanvaihtoon
V2_Tauko         = $7FFE18  ; Spore Spawn: ruutuja, jotka pomo vielä tärisee paikallaan ennen suunnanvaihtoa
V2_ToinenViuhka  = $7FFE1A  ; Spore Spawn: ruutuja raivovaiheen toiseen piikkiviuhkaan
V2_Varit         = $7FFE80  ; paletit 2-7 taistelun ja raivovaiheen kirkkaudella, 2 x 192 tavua

; Samuksen paikka huoneen sisällä, kun hän on tullut vasemmasta ovesta (seisoo ovilaatikon korkeudella).
!Huone_OviX = $0030
!Huone_OviY = $008B
; Kierroksen aloituspaikka aloituskammiossa.
!Huone_AlkuSamusY = $00BB
!Huone_AlkuSamusX = $0010       ; ruudun keskeltä

; --- Vapaa ROM-tila --------------------------------------------------------
; Käyttö: org !ROM_x_Alku ... koodi ... warnpc !ROM_x_Loppu+1
; Pankissa $B8 (kokonaan tyhjä) on JSL:llä kutsuttava koodi. Muut lohkot ovat dataa tai JSR-koodia, jonka on oltava pelin pankissa.

; Perusta
!ROM_Perusta_B8_Alku  = $B88000
!ROM_Perusta_B8_Loppu = $B880FF

; Valikko, kello ja tulokset
!ROM_Valikko_B8_Alku  = $B88100
!ROM_Valikko_B8_Loppu = $B89FFF
!ROM_Valikko_82_Alku  = $82F70F
!ROM_Valikko_82_Loppu = $82FA7F

; Kulku
!ROM_Kulku_B8_Alku    = $B8A000
!ROM_Kulku_B8_Loppu   = $B8DFFF
!ROM_Kulku_82_Alku    = $82FC00
!ROM_Kulku_82_Loppu   = $82FFFF
!ROM_Kulku_83_Alku    = $83D000  ; ovien otsikot
!ROM_Kulku_83_Loppu   = $83FFFF
!ROM_Kulku_84_Alku    = $84F800  ; PLM:t
!ROM_Kulku_84_Loppu   = $84FDFF
!ROM_Kulku_85_Alku    = $859643  ; viestiruutu
!ROM_Kulku_85_Loppu   = $859FFF
!ROM_Kulku_8F_Alku    = $8FF800  ; huoneiden ja ovien rutiinit
!ROM_Kulku_8F_Loppu   = $8FFFFF
!ROM_Kulku_94_Alku    = $94B19F  ; ovien törmäykset
!ROM_Kulku_94_Loppu   = $94C7FF

; Huoneet
!ROM_Huoneet_B8_Alku  = $B8E000
!ROM_Huoneet_B8_Loppu = $B8FFFF
!ROM_Huoneet_83_Alku  = $83AD66  ; ovien otsikot ja FX
!ROM_Huoneet_83_Loppu = $83CFFF
!ROM_Huoneet_84_Alku  = $84EFD3  ; PLM:t
!ROM_Huoneet_84_Loppu = $84F7FF
!ROM_Huoneet_8F_Alku  = $8FE99B  ; huoneiden otsikot
!ROM_Huoneet_8F_Loppu = $8FF7FF
!ROM_Huoneet_CE_Alku  = $CEB22E  ; pakattu kenttädata
!ROM_Huoneet_CE_Loppu = $CEFFFF

; Vaikeutetut pomot
!ROM_V2_82_Alku       = $82FA80  ; valikon kytkin
!ROM_V2_82_Loppu      = $82FBFF
!ROM_V2_84_Alku       = $84FE00  ; lattian lohkot
!ROM_V2_84_Loppu      = $84FFFF
!ROM_V2_85_Alku       = $85A000  ; JSL:llä kutsuttava koodi
!ROM_V2_85_Loppu      = $85BFFF
!ROM_V2_86_Alku       = $86F4A6  ; ammukset
!ROM_V2_86_Loppu      = $86FFFF
!ROM_V2_A5_Alku       = $A5F95A  ; Spore Spawn
!ROM_V2_A5_Loppu      = $A5FFFF
!ROM_V2_AA_Alku       = $AAF7D3  ; Bomb Torizon käskylistat
!ROM_V2_AA_Loppu      = $AAFFFF

; Jakamatta: $80:CD8E-FFBF, $85:C000-FFFF, $89:AEFD-FFFF ja muiden pankkien loput (disassemblyn Freespace_*).
