; Välihuoneiden omat tehosteet. Kartan rivi "tehoste <nimi>" valitsee taulukon Tehoste_<nimi>: alustus ja joka ruutu, 0 = ei ole.
; Rutiinit: 16-bittinen tila, DB = $9B, loppuun RTS. Omat muuttujat: !Vali_TehosteMuisti, nollautuu latauksessa.

Tehoste_ei:
    dw 0, 0

; Huone 9: valo sammuu käytävän loppua kohti.
Tehoste_kaytava:
    dw 0, .ruutu
  .ruutu:
    JSL Huone_Valo_Kaytava
    RTS

; Huone 2: luola tärähtää joka askelella ja kovemmin, kun Samus laskeutuu.
!Tarina_Askel = 5               ; ruutuja
!Tarina_Lasku = 10
Tarina_EdRuutu  = !Vali_TehosteMuisti+0     ; juoksun animaation ruutu edellisellä kerralla
Tarina_Ilmassa  = !Vali_TehosteMuisti+2     ; ruutuja ilmassa
Tehoste_tarina:
    dw 0, .ruutu
  .ruutu:
    LDA.W SamusYDirection
    BEQ .maassa
    LDA.L Tarina_Ilmassa
    INC
    STA.L Tarina_Ilmassa
    RTS
  .maassa:
    LDA.L Tarina_Ilmassa
    CMP.W #8                    ; portaan reunalta astuminen ei vielä tärise
    LDA.W #$0000
    STA.L Tarina_Ilmassa
    BCC .askel
    LDA.W #!Tarina_Lasku
    LDY.W #$000D                ; BG1 ja BG2 kaksi pikseliä pystyyn
    BRA .tarise
  .askel:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0001                ; juoksee
    BNE .ei
    LDA.W SamusAnimationFrame
    CMP.L Tarina_EdRuutu
    BEQ .ei
    STA.L Tarina_EdRuutu
    CMP.W #2                    ; jalka osuu maahan: samat ruudut kuin pelin omassa askelpölyssä
    BEQ .tomahdus
    CMP.W #7
    BNE .ei
  .tomahdus:
    LDA.W #!Tarina_Askel
    LDY.W #$000A                ; yksi pikseli
  .tarise:
    STA.W EarthquakeTimer
    STY.W EarthquakeType
  .ei:
    RTS

; Huone 4: valot sammuvat yksi kerrallaan, kun Samus etenee. Sammunut valo ei syty uudestaan.
Valot_Sammuneita = !Vali_TehosteMuisti+0
Valot_Kohde      = !Vali_TehosteMuisti+2    ; kirkkaus, johon himmennys on matkalla
Tehoste_valot:
    dw .alusta, .ruutu
  .alusta:
    LDA.L Huone_ValoNyt
    STA.L Valot_Kohde
    RTS
  .ruutu:
    LDA.L Valot_Sammuneita
    ASL #2
    TAX
    LDA.W .rajat,X
    CMP.W SamusXPosition
    BCS .himmenna
    LDA.W .rajat+2,X
    STA.L Valot_Kohde
    LDA.L Valot_Sammuneita
    INC
    STA.L Valot_Sammuneita
    LDA.W #$0010                ; sähkö katkeaa: sama ääni kuin oven sulkeutuessa
    JSL QueueSound_Lib3_Max6
  .himmenna:
    LDA.L Vali_Ruudut           ; porras joka viides ruutu: valo hiipuu eikä välky
    AND.W #$0003
    BNE .valmis
    LDA.L Huone_ValoNyt
    CMP.L Valot_Kohde
    BEQ .valmis
    DEC
    JSL Huone_AsetaKirkkausL
  .valmis:
    RTS

  .rajat:                       ; Samuksen x ja sen jälkeinen kirkkaus
    dw $0090, 12, $00F0, 10, $0150, 7, $01A8, 5, $FFFF, 5

; --- Hiukkaset ------------------------------------------------------------------
; Itiöt, hiekka ja kipinät: pieniä spritejä, joiden paikka riippuu vain ajasta ja järjestysnumerosta. Ne toistuvat ruudun
; levyisinä ja liikkuvat silti huoneen mukana. Seinien kohdalla niitä ei piirretä.
!Hiukkaset_Paletti = $0600              ; spritejen paletti 3
Hiukkaset_Nopea = !Vali_TehosteMuisti+$20   ; kuljettu matka, 1/256 pikseliä
Hiukkaset_Hidas = !Vali_TehosteMuisti+$22

Tehoste_itiot:
    dw .alusta, .ruutu
  .alusta:
    LDX.W #.varit
    JMP.W Vali_SpritePaletti
  .ruutu:
    LDX.W #.hiukkaset
    JMP.W Vali_Hiukkaset
  .hiukkaset:                           ; määrä, laatta, nopeudet (alas), heilunta
    dw 12, $2052|!Hiukkaset_Paletti, $0050, $0038, $FFFF
  .varit:
    dw $0000,$0140,$0180,$01C2,$0224,$0266,$02A9,$02EC,$0730,$0B74,$1398,$1BDA,$23DC,$2BDE,$33FF,$3BFF

Tehoste_hiekka:
    dw .alusta, .ruutu
  .alusta:
    LDX.W #.varit
    JMP.W Vali_SpritePaletti
  .ruutu:
    LDX.W #.hiukkaset
    JMP.W Vali_Hiukkaset
  .hiukkaset:
    dw 14, $205B|!Hiukkaset_Paletti, $0200, $0160, $0000
  .varit:
    dw $0000,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7,$2AF7

; Kynnenjäljet: oma kuva laatan 13E paikalle, koska pelin laatassa on tumma pohja. Muu laatasto ei käytä samoja pikkulaattoja.
; Tauko lataa pelin laatat takaisin. Silloin ruutulaskuri etenee ilman huoneen koodia, ja kuva ladataan uudestaan.
!Kynnet_Laatta = $013E
Kynnet_Ero = !Vali_TehosteMuisti+0      ; NMI_FrameCounter - Vali_Ruudut
Tehoste_kipinat:
    dw .alusta, .ruutu
  .alusta:
    LDX.W #$0006                        ; jälkien laatat Samuksen taakse: pelin omassa laatassa ne ovat hänen edessään
-   LDA.W .kynnenLaatta,X
    STA.L TileTable+(!Kynnet_Laatta*8),X
    DEX
    DEX
    BPL -
    LDA.W NMI_FrameCounter              ; jokin muu kuin oikea ero: kuva ladataan ensimmäisellä ruudulla
    EOR.W #$8000
    STA.L Kynnet_Ero
    LDX.W #.varit
    JMP.W Vali_SpritePaletti
  .kynnenLaatta:
    dw $1190,$1191,$11A0,$11A1

  .ruutu:
    JSR Kynnet_Lataa
    LDX.W #.hiukkaset
    JMP.W Vali_Hiukkaset
  .hiukkaset:                           ; nousevat
    dw 10, $205B|!Hiukkaset_Paletti, $FF40, $FF90, $FFFF
  .varit:
    dw $0000,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F,$021F

; Ks. Tehoste_kipinat.
Kynnet_Lataa:
    LDA.W NMI_FrameCounter
    SEC
    SBC.L Vali_Ruudut
    CMP.L Kynnet_Ero
    BEQ .paluu
    STA.L Kynnet_Ero
    LDX.W VRAMWriteStack
    LDA.W #$0040                        ; 16x16-laatan ylä- ja alapuolisko ovat videomuistissa eri riveillä
    STA.B VRAMWrite_size,X
    STA.B VRAMWrite_size+7,X
    LDA.W #Kynnet_Kuva
    STA.B VRAMWrite_src,X
    LDA.W #Kynnet_Kuva+$40
    STA.B VRAMWrite_src+7,X
    LDA.W #Kynnet_Kuva>>16
    STA.B VRAMWrite_src+2,X
    STA.B VRAMWrite_src+9,X
    LDA.W #$1900
    STA.B VRAMWrite_dest,X
    LDA.W #$1A00
    STA.B VRAMWrite_dest+7,X
    TXA
    CLC
    ADC.W #$000E
    STA.W VRAMWriteStack
  .paluu:
    RTS

; X = 16 väriä spritejen palettiin 3. Asetetaan sekä palettiin että häivytyksen kohteeseen.
Vali_SpritePaletti:
    LDY.W #$0000
  .vari:
    LDA.W $0000,X
    PHX
    TYX
    STA.L Palettes_SpriteP3,X
    STA.L TargetPalettes_SpriteP3,X
    PLX
    INX
    INX
    INY
    INY
    CPY.W #$0020
    BNE .vari
    RTS

; X = hiukkasten taulukko.
; DP_Temp12 = jäljellä, 14 = laatta, 16 = x ja 18 = y ilman kameraa, 1A = heilunta, 1C ja 1E = paikka ruudulla
Vali_Hiukkaset:
    LDA.L Hiukkaset_Nopea
    CLC
    ADC.W $0004,X
    STA.L Hiukkaset_Nopea
    LDA.L Hiukkaset_Hidas
    CLC
    ADC.W $0006,X
    STA.L Hiukkaset_Hidas
    LDA.W $0000,X
    STA.B DP_Temp12
    LDA.W $0002,X
    STA.B DP_Temp14
    LDA.W $0008,X
    STA.B DP_Temp1A
    STZ.B DP_Temp16
    STZ.B DP_Temp18
  .hiukkanen:
    LDA.B DP_Temp16                     ; joka hiukkasella oma kohtansa
    CLC
    ADC.W #97
    STA.B DP_Temp16
    LDA.B DP_Temp18
    CLC
    ADC.W #61
    STA.B DP_Temp18
    LDA.B DP_Temp12
    LSR
    LDA.L Hiukkaset_Nopea
    BCC +
    LDA.L Hiukkaset_Hidas
+   XBA
    CLC
    ADC.B DP_Temp18
    SEC
    SBC.W Layer1YPosition
    AND.W #$00FF
    CMP.W #$0020                        ; ei HUDin päälle
    BCC .seuraava
    CMP.W #$00E0
    BCS .seuraava
    STA.B DP_Temp1E
    LDA.B DP_Temp12                     ; heilunta sivulle
    ASL #3
    ADC.L Vali_Ruudut
    LSR #3
    AND.W #$001E
    TAX
    LDA.W .heilunta,X
    AND.B DP_Temp1A
    CLC
    ADC.B DP_Temp16
    SEC
    SBC.W Layer1XPosition
    AND.W #$00FF
    STA.B DP_Temp1C
    JSR .onkoIlmaa
    BCC .seuraava
    LDX.W OAMStack
    CPX.W #$0200
    BCS .taynna
    LDA.B DP_Temp1C
    STA.W OAMLow,X
    LDA.B DP_Temp1E
    STA.W OAMLow+1,X
    LDA.B DP_Temp14
    STA.W OAMLow+2,X
    INX #4
    STX.W OAMStack
  .seuraava:
    DEC.B DP_Temp12
    BNE .hiukkanen
  .taynna:
    RTS

  .heilunta:
    dw 0,1,2,4,6,7,8,8,8,7,6,4,2,1,0,0

; C = 1, kun ruudun kohta DP_Temp1C, DP_Temp1E on huoneessa ilmaa.
  .onkoIlmaa:
    LDA.B DP_Temp1E
    CLC
    ADC.W Layer1YPosition
    LSR #4
    SEP #$20
    STA.W $4202
    LDA.W RoomWidthBlocks
    STA.W $4203
    REP #$20
    LDA.B DP_Temp1C
    CLC
    ADC.W Layer1XPosition
    LSR #4
    CLC
    ADC.W $4216
    ASL
    TAX
    LDA.L LevelData,X
    AND.W #$F000
    BNE +
    SEC
    RTS
+   CLC
    RTS

; --- Huone 5 ----------------------------------------------------------------------
; Pitkä uija lasiputken takana: Botwoon, josta näkyy vain tumma hahmo. Se ui huoneen poikki ja palaa hetken päästä.
!Uija_VRAM = $7200                      ; vihollisten laattojen alue. $7000-$71FF on varjon
!Uija_Laatta = $6120+!Hiukkaset_Paletti ; peilattu: ui oikealle
!Uija_Paloja = 14
!Uija_Vali = 13                         ; pikseliä palojen välissä
!Uija_Vasen = 8*16+4                    ; lasin reunat
!Uija_Oikea = 23*16-4
!Uija_Korkeus = 20*16+6                 ; ylemmän lasikaistaleen takana: heijastukset piirtyvät uijan eteen
Uija_X = !Vali_TehosteMuisti+0          ; pään paikka huoneessa
Uija_Lataus = !Vali_TehosteMuisti+2
Tehoste_uija:
    dw .alusta, .ruutu
  .alusta:
    LDA.W #$0040
    STA.L Uija_X
    LDX.W #.varit
    JMP.W Vali_SpritePaletti
  .varit:                               ; syvän veden sinistä: silmä on vaalein
    dw $0000,$5AD6,$1C41,$1C41,$2462,$2462,$2862,$2C83,$2C83,$30A4,$30A4,$34C5,$34C5,$38E6,$3907,$1420

  .ruutu:
    LDA.L Uija_Lataus                   ; 6 kt laattoja kolmella ruudulla
    CMP.W #$1800
    BCS .ui
    TAY
    LDX.W VRAMWriteStack
    LDA.W #$0800
    STA.B VRAMWrite_size,X
    TYA
    CLC
    ADC.W #Tiles_Botwoon
    STA.B VRAMWrite_src,X
    LDA.W #Tiles_Botwoon>>16
    STA.B VRAMWrite_src+2,X
    TYA
    LSR
    CLC
    ADC.W #!Uija_VRAM
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    TYA
    CLC
    ADC.W #$0800
    STA.L Uija_Lataus
    RTS

  .ui:
    LDA.L Uija_X
    INC
    CMP.W #!Uija_Oikea+(!Uija_Paloja*!Uija_Vali)+240    ; tauko ennen seuraavaa kertaa
    BCC +
    LDA.W #$0040
+   STA.L Uija_X
    STA.B DP_Temp12                     ; palan x
    LDY.W #$0000                        ; palan numero kahdesti
  .pala:
    LDA.B DP_Temp12
    BMI .ulkona
    CMP.W #!Uija_Vasen
    BCS +
  .ulkona:                              ; loput palat ovat vielä kauempana vasemmalla
    RTS
+
    CMP.W #!Uija_Oikea-16
    BCS .ohi
    SEC
    SBC.W Layer1XPosition
    CMP.W #$0100
    BCC +
    CMP.W #$FFF1
    BCC .ohi
+   STA.B DP_Temp14
    TYA                                 ; aalto kulkee vartaloa pitkin
    ASL #2
    EOR.W #$FFFF
    SEC
    ADC.L Vali_Ruudut
    LSR
    AND.W #$003E
    TAX
    LDA.W .aalto,X
    CLC
    ADC.W #!Uija_Korkeus
    SEC
    SBC.W Layer1YPosition
    CMP.W #$00E0
    BCS .ohi
    STA.B DP_Temp16
    LDX.W OAMStack
    CPX.W #$0200
    BCS .loppu
    LDA.B DP_Temp14
    STA.W OAMLow,X
    LDA.B DP_Temp16
    STA.W OAMLow+1,X
    LDA.W .laatat,Y
    STA.W OAMLow+2,X
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp18
    LDA.B (DP_Temp18)
    ORA.L MapOfOAMIndex_sizeBit,X
    STA.B (DP_Temp18)
    LDA.B DP_Temp14
    BPL +
    LDA.B (DP_Temp18)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp18)
+   INX #4
    STX.W OAMStack
  .ohi:
    LDA.B DP_Temp12
    SEC
    SBC.W #!Uija_Vali
    CPY.W #0
    BNE +
    SEC
    SBC.W #3                            ; pään puolikkaat ovat vierekkäin
+   STA.B DP_Temp12
    INY
    INY
    CPY.W #!Uija_Paloja*2
    BEQ .loppu
    JMP.W .pala
  .loppu:
    RTS

  .laatat:                              ; pää kahtena palana, vartalo ja pyrstö
    dw !Uija_Laatta+$00, !Uija_Laatta+$02
    dw !Uija_Laatta+$40, !Uija_Laatta+$42, !Uija_Laatta+$44, !Uija_Laatta+$46
    dw !Uija_Laatta+$40, !Uija_Laatta+$42, !Uija_Laatta+$44, !Uija_Laatta+$46
    dw !Uija_Laatta+$40, !Uija_Laatta+$42, !Uija_Laatta+$44, !Uija_Laatta+$A0
  .aalto:
    dw 0,2,3,5,5,7,8,8, 9,9,9,8,8,7,5,5, 3,2,0,-2,-3,-4,-5,-5, -6,-6,-6,-5,-5,-3,-2,-1  ; -6...9: mahtuu kahden laatan lasiin
