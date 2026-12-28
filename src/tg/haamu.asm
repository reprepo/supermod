; Haamu: aiempi suoritus juoksee vieressä. Kytkin GHOST: pois, oma paras tai mallisuoritus.
;
; Samuksen paikka ja asento luetaan lähtöviivalta alkaen joka !Haamu_Vali. pelin ruudulla, ja toisto tasoittaa paikat niiden välillä.
; Laskuri kulkee samaan tahtiin kuin kello, joten haamu on joka ruudulla siinä, missä Samus silloin oli. Nauhoitus on käynnissä aina,
; myös mallissa: testit/haamutekija.py lukee mallien haamut siitä. Tallennusmuistiin se kirjoitetaan vain uudesta ennätyksestä.
;
; Haamun muoto: x ja y (sana), asento (tavu) ja sitten näytteet. Näyte kertoo, miten vauhti muuttui (ax, ay) edellisestä:
;   %0Pxxxyyy   muutokset -4..3 (lisättynä 4)
;   %10nnnnnn   n+1 näytettä samalla vauhdilla ja asennolla
;   %1100000P   vauhti kokonaan: dx ja dy (etumerkilliset tavut)
;   $FF         loppu
; P = 1: perässä on uusi asento (tavu).
;
; Tallennuslohko: "GH", versio, summa ja käytetyt tavut. Sitten haamut vanhimmasta uusimpaan: huone (sana), pituus (sana, parillinen)
; ja tavut. Kun tila loppuu, vanhimmat poistuvat. Sama huone on lohkossa vain kerran.
;
; Koodi on pankissa $EA. Muuttujat luetaan DB:n kautta tai pitkällä osoitteella, joten DB:n on oltava $80-BF.

!Haamu_Vali     = 4             ; ruutuja näytteiden välissä. Toiston jakolasku olettaa neljä
!Haamu_Tunniste = $4847
!Haamu_Versio   = 1
!Haamu_Data     = !Haamu_SRAM_Alku+8
!Haamu_Tilaa    = !Haamu_SRAM_Loppu+1-!Haamu_SRAM_Alku-8      ; määrite korvataan tekstinä, joten tässä ei voi vähentää !Haamu_Dataa
!Haamu_Enintaan = !Haamu_Tilaa-4        ; yhden haamun tavut
!Haamu_Pankki   = !Haamu_SRAM_Alku>>16
!Haamu_VihLaatta = $01C0        ; vihollishuoneessa laattapaikka 3 (VRAM $7C00-$7DFF), jottei vihollisen $7000 ylikirjoitu

TG_Haamu      = !Haamu_RAM_Alku+$00     ; kytkin: 0 = pois, 1 = oma paras, 2 = malli
Haamu_Ehja    = !Haamu_RAM_Alku+$02     ; 1 = tallennuslohko on kunnossa. Muuten se on tyhjä, ja ensimmäinen tallennus tekee uuden
Haamu_Koko    = !Haamu_RAM_Alku+$04     ; nauhoitettuja tavuja ilman loppumerkkiä, 0 = ei nauhoitusta, $FFFF = ei mahtunut
Haamu_Ruudut  = !Haamu_RAM_Alku+$06     ; ruutuja lähtöviivasta
Haamu_NX      = !Haamu_RAM_Alku+$08     ; edellinen nauhoitettu näyte: paikka, vauhti ja asento
Haamu_NY      = !Haamu_RAM_Alku+$0A
Haamu_NVX     = !Haamu_RAM_Alku+$0C
Haamu_NVY     = !Haamu_RAM_Alku+$0E
Haamu_NAsento = !Haamu_RAM_Alku+$10
Haamu_NSama   = !Haamu_RAM_Alku+$12     ; 1 = viimeinen tavu on toisto, jota voi vielä kasvattaa
Haamu_Kay     = !Haamu_RAM_Alku+$14     ; 1 = toisto on käynnissä
Haamu_Osoite  = !Haamu_RAM_Alku+$16     ; seuraava luettava tavu, 3 tavua
Haamu_X       = !Haamu_RAM_Alku+$1A     ; toisto: edellinen näyte ja vauhti seuraavaan
Haamu_Y       = !Haamu_RAM_Alku+$1C
Haamu_VX      = !Haamu_RAM_Alku+$1E
Haamu_VY      = !Haamu_RAM_Alku+$20
Haamu_Asento  = !Haamu_RAM_Alku+$22     ; asento seuraavasta näytteestä alkaen
Haamu_Toistoja = !Haamu_RAM_Alku+$24    ; näytteitä jäljellä samalla vauhdilla
Haamu_Piirtyy = !Haamu_RAM_Alku+$26     ; 1 = huoneessa voi piirtää haamun
Haamu_Tarve   = !Haamu_RAM_Alku+$28     ; tallennus: uuden haamun tavut otsikon kanssa
Haamu_Poista  = !Haamu_RAM_Alku+$2A     ; ja poistettavan haamun paikka
!Haamu_RAMKoko = $2C

org !ROM_Haamu_Alku

; Lista avataan asetusvalikosta: kytkin pois ja lohkon tarkistus. Tallennusmuistiin ei kirjoiteta. A, X ja Y muuttuvat.
Haamu_Alusta:
    LDX.W #!Haamu_RAMKoko-2
    LDA.W #$0000
-   STA.L TG_Haamu,X
    DEX
    DEX
    BPL -
    LDA.L !Haamu_SRAM_Alku
    CMP.W #!Haamu_Tunniste
    BNE .paluu
    LDA.L !Haamu_SRAM_Alku+2
    CMP.W #!Haamu_Versio
    BNE .paluu
    LDA.L !Haamu_SRAM_Alku+6
    CMP.W #!Haamu_Tilaa+1
    BCS .paluu
    BIT.W #$0001
    BNE .paluu
    JSR Haamu_Summa
    CMP.L !Haamu_SRAM_Alku+4
    BNE .paluu
    LDA.W #$0001
    STA.L Haamu_Ehja
  .paluu:
    RTL

; Palauttaa A = lohkon summa. X muuttuu.
Haamu_Summa:
    LDA.L !Haamu_SRAM_Alku+6
    TAX
    EOR.W #$5A17
    BRA +
-   ASL
    ADC.W #$0000
    EOR.L !Haamu_Data,X
+   DEX
    DEX
    BPL -
    RTS

; A = huone. Palauttaa C = 1 ja X = sen haamun paikka lohkossa. A muuttuu.
Haamu_Etsi:
    STA.B DP_Temp12
    LDA.L Haamu_Ehja
    BEQ .ei
    LDX.W #$0000
  .seuraava:
    TXA
    CMP.L !Haamu_SRAM_Alku+6
    BCS .ei
    LDA.L !Haamu_Data,X
    CMP.B DP_Temp12
    BEQ .loytyi                                 ; C = 1
    TXA
    CLC
    ADC.L !Haamu_Data+2,X
    ADC.W #$0004
    TAX
    BRA .seuraava
  .ei:
    CLC
  .loytyi:
    RTS

; Huone alkaa: TG_AlustaHuone. Kuva on vielä pimeä. Pomohuoneessa pomo vie haamun laatat ja paletit.
Haamu_AlustaHuone:
    LDA.W #$0000
    STA.L Haamu_Koko
    STA.L Haamu_Kay
    STA.L Haamu_Piirtyy
    STA.L Varjo_Nakyy
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Viholliset,X
    CMP.W #EnemyPopulations_Kraid
    BEQ .paluu
    CMP.W #TG_Viholliset_motherbrain
    BEQ .paluu
    CMP.W #EnemyPopulations_Phantoon_0
    BEQ .paluu
    LDY.W #!Varjo_Laatta|$0200                  ; paletti 1
    LDX.W #Palettes_SpriteP1
    CMP.W #!EiVihollisia
    BEQ +
    TAX
    LDA.L $A10000,X                             ; ensimmäisen vihollisen EnemyHeader (pankissa $A1)
    CMP.W #EnemyHeaders_Zebetite                ; Zebetite/Rinka kovakoodaavat paletin 2 ja vievät Mother Brainin laattoja
    BEQ .paluu
    CMP.W #EnemyHeaders_BabyMetroid
    BEQ .baby
    LDY.W #!Haamu_VihLaatta|$0400               ; huoneen vihollisella on laatat $7000 ja paletti 1, haamulla $7C00 ja paletti 2
    LDX.W #Palettes_SpriteP1+$20
    BRA +
  .baby:
    LDY.W #!Haamu_VihLaatta|$0600               ; Baby Metroid päivittää palettia 2: haamu palettiin 3
    LDX.W #Palettes_SpriteP1+$40
+   TYA
    STA.L Varjo_Maareet
    LDA.W #$0001
    STA.L Haamu_Piirtyy
    LDA.W #$FFFF
    STA.L Varjo_KuvaAsento
    STX.B DP_Temp12
    LDA.W #Palettes_SpriteP1>>16
    STA.B DP_Temp14
    LDY.W #$001E
-   TYX
    LDA.L .varit,X
    STA.B [DP_Temp12],Y
    DEY
    DEY
    BPL -
    LDA.B DP_Temp12
    CLC
    ADC.W #TargetPalettes_SpriteP1-Palettes_SpriteP1
    STA.B DP_Temp12
    LDY.W #$001E
-   TYX
    LDA.L .varit,X
    STA.B [DP_Temp12],Y
    DEY
    DEY
    BPL -
  .paluu:
    RTL
  .varit:                                       ; Samuksen värit himmeänä sinisenä, samassa järjestyksessä kuin puvun paletti
    dw $0000,$3D46,$668D,$30E4,$5A2B,$4588,$6EAF,$5E2B
    dw $51EA,$4588,$560A,$4167,$51C9,$3D26,$3D46,$3505

; Lähtöviiva ylittyi: nauhoitus ja toisto alusta. TG_Ruutu kutsuu samalla ruudulla vielä rutiinia Haamu_Ruutu.
Haamu_Alku:
    LDA.W #$0000
    STA.L Haamu_Ruudut
    STA.L Haamu_Koko
    STA.L Haamu_Kay
    LDA.L TG_Malli
    BNE .ei
    LDA.L Haamu_Piirtyy
    BEQ .ei
    LDA.L TG_Haamu
    BNE +
  .ei:
    RTL
+   DEC
    BNE .malli
    LDA.L TG_Huone
    JSR Haamu_Etsi
    BCC .paluu
    TXA
    CLC
    ADC.W #!Haamu_Data+4
    TAX
    LDA.W #!Haamu_Pankki
    BRA .alkaa
  .malli:
    LDA.L TG_Huone
    ASL
    CLC
    ADC.L TG_Huone
    TAX
    LDA.L Haamu_Mallit+2,X
    AND.W #$00FF
    BEQ .paluu
    PHA
    LDA.L Haamu_Mallit,X
    TAX
    PLA
; A = pankki, X = osoite
  .alkaa:
    STX.B DP_Temp12
    STA.B DP_Temp14
    STA.L Haamu_Osoite+2
    TXA
    CLC
    ADC.W #$0005
    STA.L Haamu_Osoite
    LDA.B [DP_Temp12]
    STA.L Haamu_X
    LDY.W #$0002
    LDA.B [DP_Temp12],Y
    STA.L Haamu_Y
    LDY.W #$0004
    LDA.B [DP_Temp12],Y
    AND.W #$00FF
    STA.L Haamu_Asento
    LDA.W #$0000
    STA.L Haamu_VX
    STA.L Haamu_VY
    STA.L Haamu_Toistoja
    INC
    STA.L Haamu_Kay
    LDA.W #$FFFF                                ; ensimmäinen kuva alkaa asennon alusta
    STA.L Varjo_Asento
  .paluu:
    RTL

; Joka pelin ruudulla kellon jälkeen, ennen maalia. DB on pelin.
Haamu_Ruutu:
    LDA.L TG_Kesken
    BNE .kay
    STA.L Haamu_Kay                             ; maalissa toisto loppuu: ennätys voi siirtää haamuja lohkossa
    RTL
  .kay:
    LDA.L Haamu_Ruudut
    AND.W #!Haamu_Vali-1
    BNE +
    JSR Haamu_Nauhoita
+   LDA.L Haamu_Kay
    BEQ +
    JSR Haamu_Toista
+   LDA.L Haamu_Ruudut
    INC
    STA.L Haamu_Ruudut
    RTL

; --- Nauhoitus ----------------------------------------------------------------

Haamu_Nauhoita:
    LDA.L Haamu_Koko
    BNE +
    LDA.W SamusXPosition
    STA.L Haamu_NX
    STA.L !Haamu_Puskuri
    LDA.W SamusYPosition
    STA.L Haamu_NY
    STA.L !Haamu_Puskuri+2
    LDA.W Pose
    AND.W #$00FF
    STA.L Haamu_NAsento
    ORA.W #$FF00
    STA.L !Haamu_Puskuri+4
    LDA.W #$0000
    STA.L Haamu_NVX
    STA.L Haamu_NVY
    STA.L Haamu_NSama
    LDA.W #$0005
    STA.L Haamu_Koko
    RTS
+   CMP.W #!Haamu_Enintaan-6                    ; suurin näyte on 4 tavua, ja loppumerkki ja pariksi täydentävä tavu mahtuvat myös
    BCC +
    LDA.W #$FFFF
    STA.L Haamu_Koko
    RTS
+   TAX
    LDA.W SamusXPosition
    SEC
    SBC.L Haamu_NX
    JSR Haamu_Rajaa
    STA.B DP_Temp12                             ; dx
    LDA.W SamusYPosition
    SEC
    SBC.L Haamu_NY
    JSR Haamu_Rajaa
    STA.B DP_Temp14                             ; dy
    LDA.B DP_Temp12
    SEC
    SBC.L Haamu_NVX
    STA.B DP_Temp16                             ; ax
    LDA.B DP_Temp14
    SEC
    SBC.L Haamu_NVY
    STA.B DP_Temp18                             ; ay
    LDA.B DP_Temp12
    STA.L Haamu_NVX
    CLC
    ADC.L Haamu_NX
    STA.L Haamu_NX
    LDA.B DP_Temp14
    STA.L Haamu_NVY
    CLC
    ADC.L Haamu_NY
    STA.L Haamu_NY
    LDY.W #$0000                                ; Y = 1: asento vaihtui
    LDA.W Pose
    AND.W #$00FF
    CMP.L Haamu_NAsento
    BEQ +
    STA.L Haamu_NAsento
    INY
+   TYA
    ORA.B DP_Temp16
    ORA.B DP_Temp18
    BEQ .sama
    LDA.W #$0000
    STA.L Haamu_NSama
    LDA.B DP_Temp16
    CLC
    ADC.W #$0004
    CMP.W #$0008
    BCS .kokonaan
    ASL #3
    STA.B DP_Temp16
    LDA.B DP_Temp18
    CLC
    ADC.W #$0004
    CMP.W #$0008
    BCS .kokonaan
    ORA.B DP_Temp16
    CPY.W #$0000
    BEQ .tavu
    ORA.W #$0040
    BRA .tavu
  .kokonaan:
    TYA
    ORA.W #$00C0
    JSR Haamu_Kirjoita
    LDA.B DP_Temp12
    JSR Haamu_Kirjoita
    LDA.B DP_Temp14
  .tavu:
    JSR Haamu_Kirjoita
    CPY.W #$0000
    BEQ .valmis
    LDA.L Haamu_NAsento
    JSR Haamu_Kirjoita
  .valmis:
    TXA
    STA.L Haamu_Koko
    RTS
  .sama:
    LDA.L Haamu_NSama
    BEQ .uusi
    LDA.L !Haamu_Puskuri-1,X
    AND.W #$00FF
    CMP.W #$00BF
    BEQ .uusi
    INC
    DEX
    JSR Haamu_Kirjoita
    RTS
  .uusi:
    LDA.W #$0001
    STA.L Haamu_NSama
    LDA.W #$0080
    BRA .tavu

; A = tavu, X = kohta puskurissa: kasvaa yhdellä. Perään tulee loppumerkki. Y säilyy.
Haamu_Kirjoita:
    AND.W #$00FF
    ORA.W #$FF00
    STA.L !Haamu_Puskuri,X
    INX
    RTS

; A = matka näytteiden välissä -> enintään 127 pikseliä suuntaansa. Loput tulevat seuraavassa näytteessä.
Haamu_Rajaa:
    BMI .miinus
    CMP.W #$0080
    BCC .paluu
    LDA.W #$007F
    RTS
  .miinus:
    CMP.W #$FF81
    BCS .paluu
    LDA.W #$FF81
  .paluu:
    RTS

; --- Toisto -------------------------------------------------------------------

Haamu_Toista:
    LDA.L Haamu_Ruudut
    AND.W #!Haamu_Vali-1
    BNE .piirra
    LDA.L Haamu_X
    CLC
    ADC.L Haamu_VX
    STA.L Haamu_X
    LDA.L Haamu_Y
    CLC
    ADC.L Haamu_VY
    STA.L Haamu_Y
    LDA.L Haamu_Asento
    PHA
    JSL Varjo_AsetaAsento
    LDA.L Haamu_Toistoja
    BEQ +
    PLX
    DEC
    STA.L Haamu_Toistoja
    BRA .piirra
+   PLA
    JSR Haamu_LueNayte
    BCC .piirra
    LDA.W #$0000                                ; loppui
    STA.L Haamu_Kay
    RTS
  .piirra:
    LDA.L Haamu_VX
    JSR Haamu_Osuus
    CLC
    ADC.L Haamu_X
    STA.L Varjo_X
    LDA.L Haamu_VY
    JSR Haamu_Osuus
    CLC
    ADC.L Haamu_Y
    STA.L Varjo_Y
    LDA.W #$0000
    STA.L Varjo_Peili
    STA.L Varjo_Vilkku
    INC
    STA.L Varjo_Nakyy
    JSL Varjo_Animoi
    JSL Varjo_Piirra
    LDA.W #$0000
    STA.L Varjo_Nakyy
    RTS

; A = vauhti näytteiden välissä -> A = siitä tähän ruutuun mennessä kuljettu osa.
Haamu_Osuus:
    STA.B DP_Temp12
    LDA.L Haamu_Ruudut
    AND.W #!Haamu_Vali-1
    TAX
    LDA.W #$0000
    CPX.W #$0000
    BEQ +
-   CLC
    ADC.B DP_Temp12
    DEX
    BNE -
+   CMP.W #$8000
    ROR
    CMP.W #$8000
    ROR
    RTS

; Seuraava näyte: vauhti ja asento. Palauttaa C = 1, kun haamu loppui.
Haamu_LueNayte:
    LDA.L Haamu_Osoite
    STA.B DP_Temp12
    LDA.L Haamu_Osoite+2
    STA.B DP_Temp14
    LDY.W #$0000
    JSR .tavu
    CMP.W #$00FF
    BEQ .paluu                                  ; C = 1
    STA.B DP_Temp16
    BIT.W #$0080
    BNE .muu
    LSR #3
    AND.W #$0007
    CLC
    ADC.L Haamu_VX
    SEC
    SBC.W #$0004
    STA.L Haamu_VX
    LDA.B DP_Temp16
    AND.W #$0007
    CLC
    ADC.L Haamu_VY
    SEC
    SBC.W #$0004
    STA.L Haamu_VY
    LDA.B DP_Temp16
    AND.W #$0040
    BRA .asento
  .muu:
    BIT.W #$0040
    BNE .kokonaan
    AND.W #$003F
    STA.L Haamu_Toistoja
    BRA .valmis
  .kokonaan:
    JSR .etumerkki
    STA.L Haamu_VX
    JSR .etumerkki
    STA.L Haamu_VY
    LDA.B DP_Temp16
    AND.W #$0001
  .asento:
    BEQ .valmis
    JSR .tavu
    STA.L Haamu_Asento
  .valmis:
    TYA
    CLC
    ADC.B DP_Temp12
    STA.L Haamu_Osoite
    CLC
  .paluu:
    RTS
  .tavu:
    LDA.B [DP_Temp12],Y
    INY
    AND.W #$00FF
    RTS
  .etumerkki:
    JSR .tavu
    CMP.W #$0080
    BCC +
    ORA.W #$FF00
+   RTS

; --- Tallennus ----------------------------------------------------------------

; Huoneeseen TG_Huone tuli uusi ennätys. Lopputasoista haamua ei tallenneta: suoritus kulkee monen huoneen läpi. Ei myöskään
; pomohuoneista, koska siellä sitä ei voi piirtää, ja se veisi tilaa muilta. Jos nauhoitus ei mahtunut, vanhakin haamu poistuu, koska
; se ei ole enää paras. A, X ja Y muuttuvat.
Haamu_Tallenna:
    LDA.L TG_LoppuKello
    BNE .ei
    LDA.L Haamu_Piirtyy
    BNE +
  .ei:
    RTL
+   PHB
    LDA.L Haamu_Ehja
    BNE +
    LDA.W #$0000
    STA.L !Haamu_SRAM_Alku+6
+   LDA.W #$0000                                ; lohko on rikki, kunnes summa on taas oikein
    STA.L !Haamu_SRAM_Alku
    INC
    STA.L Haamu_Ehja
    LDA.L TG_Huone
    JSR Haamu_Etsi
    BCC +
    JSR Haamu_PoistaYksi
+   LDA.L Haamu_Koko
    BEQ .valmis
    CMP.W #$FFFF
    BEQ .valmis
    INC                                         ; loppumerkki, ja pituus parilliseksi
    INC
    AND.W #$FFFE
    CLC
    ADC.W #$0004
    STA.L Haamu_Tarve
  .tilaa:
    LDA.L !Haamu_SRAM_Alku+6
    CLC
    ADC.L Haamu_Tarve
    CMP.W #!Haamu_Tilaa+1
    BCC .mahtuu
    LDX.W #$0000                                ; vanhin
    JSR Haamu_PoistaYksi
    BRA .tilaa
  .mahtuu:
    LDA.L !Haamu_SRAM_Alku+6
    TAX
    LDA.L TG_Huone
    STA.L !Haamu_Data,X
    LDA.L Haamu_Tarve
    SEC
    SBC.W #$0004
    STA.L !Haamu_Data+2,X
    PHA
    TXA
    CLC
    ADC.W #!Haamu_Data+4
    TAY
    LDX.W #!Haamu_Puskuri
    PLA
    DEC
    MVN !Haamu_Pankki,!Haamu_Puskuri>>16
    LDA.L !Haamu_SRAM_Alku+6
    CLC
    ADC.L Haamu_Tarve
    STA.L !Haamu_SRAM_Alku+6
  .valmis:
    JSR Haamu_Summa
    STA.L !Haamu_SRAM_Alku+4
    LDA.W #!Haamu_Versio
    STA.L !Haamu_SRAM_Alku+2
    LDA.W #!Haamu_Tunniste
    STA.L !Haamu_SRAM_Alku
    PLB
    RTL

; X = haamun paikka lohkossa. Seuraavat siirtyvät sen tilalle. DB muuttuu.
Haamu_PoistaYksi:
    TXA
    STA.L Haamu_Poista
    CLC
    ADC.L !Haamu_Data+2,X
    ADC.W #$0004
    TAX                                         ; seuraavan paikka
    LDA.L !Haamu_SRAM_Alku+6
    STX.B DP_Temp12
    SEC
    SBC.B DP_Temp12                             ; siirrettäviä tavuja
    BEQ .viimeinen
    PHA
    CLC
    ADC.L Haamu_Poista
    STA.L !Haamu_SRAM_Alku+6
    LDA.L Haamu_Poista
    CLC
    ADC.W #!Haamu_Data
    TAY
    TXA
    CLC
    ADC.W #!Haamu_Data
    TAX
    PLA
    DEC
    MVN !Haamu_Pankki,!Haamu_Pankki
    RTS
  .viimeinen:
    LDA.L Haamu_Poista
    STA.L !Haamu_SRAM_Alku+6
    RTS

; Palauttaa C = 1, kun kytkimen valitsema haamu on olemassa huoneessa TG_Huone ja huoneessa voi piirtää sen. A ja X muuttuvat.
Haamu_Onko:
    LDA.L Haamu_Piirtyy
    BEQ .ei
    LDA.L TG_Haamu
    DEC
    BMI .ei
    BNE .malli
    LDA.L TG_Huone
    JSR Haamu_Etsi
    RTL
  .malli:
    LDA.L TG_Huone
    ASL
    CLC
    ADC.L TG_Huone
    TAX
    LDA.L Haamu_Mallit+2,X
    AND.W #$00FF
    BEQ .ei
    SEC
    RTL
  .ei:
    CLC
    RTL
Haamu_KoodiLoppu:

incsrc "tg_haamut.asm"          ; tyokalut/tg.py: mallien haamut ja taulukko Haamu_Mallit lohkon lopussa
