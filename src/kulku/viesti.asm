; Välihuoneiden ja aloituskammion viesti uusista kyvyistä: yksi viestiruutu, jossa on kaikki seuraavan pomon uudet kyvyt ja aseet.
; Ruutu on pelin oma viestiruutu (pankki $85). Nimet luetaan pelin omista viesteistä. Tavarafanfaaria ei soiteta.

!Viesti_KammioX = $00A0     ; viesti tulee, kun Samus on kulkenut tähän asti
!Viesti_ViidenPaikka = $0180  ; viiden nimen ruutu alkaa BG3-kartan riviltä 12
!Viesti_SpazerTaas = 19     ; Mother Brainin Spazer. Kerrotaan vain, jos Samuksella ei ollut sitä juuri ennen
!Viesti_Viive   = 30        ; ruutuja ennen kuin nappi kelpaa, ettei juokseva pelaaja sulje viestiä vahingossa

org BR_ValintaLoppu

; Joka ruudulla boss rushissa. Viesti näytetään kerran jokaista pomoa kohti.
BR_KykyViesti:
    LDA.W GameState
    CMP.W #$0008            ; pelirutiini pyörii myös tauon häivytyksissä, ja viesti pysäyttäisi pelin pimeään kuvaan
    BEQ +
    RTL
+   LDA.L BR_ViestiKyky
    BNE .valittu
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS +
    INC
    CMP.L BR_ViestiNahty
    BNE .uusi
+   RTL
  .uusi:
    LDY.W #!Viesti_KammioX
    LDA.W RoomPointer
    CMP.W #Huone_Aloitus
    BEQ .huone
    JSL Vali_ViestinPaikka  ; ennen jalustoja, asetus viesti huoneen kartassa
    BCC .paluu
    TAY
  .huone:
    CPY.W SamusXPosition
    BCS .paluu
    LDA.L BR_Pomo
    INC
    STA.L BR_ViestiNahty
    DEC
    ASL
    TAX
    LDA.L BR_ViestiListat,X
    TAX
    LDY.W #$0000
  .kyvyt:
    LDA.L BR_ViestiListat&$FF0000,X
    BEQ .lopeta
    PHX
    PHA
    CMP.W #!Kykyja+1
    BCS .varma              ; aseet eivät koskaan puutu
    JSR BR_OnkoPuuttuva
    BCS .ohi
    LDA.B $01,S
    JSR BR_OnkoValittu      ; saatiin jo etuajassa
    BCS .ohi
    BRA .kerrotaan
  .varma:
    CMP.W #!Viesti_SpazerTaas
    BNE .kerrotaan
    LDA.L BR_SpazerUusi
    BEQ .ohi
  .kerrotaan:
    LDA.B $01,S
    JSR .lisaa
  .ohi:
    PLA
    PLX
    INX
    INX
    BRA .kyvyt
  .valittu:                 ; jalustalta otettu kyky
    LDY.W #$0000
    JSR .lisaa
    LDA.W #$0000
    STA.L BR_ViestiKyky
  .lopeta:
    TYX
    BEQ .paluu              ; ei mitään kerrottavaa
    LDA.W #$0000
    STA.L BR_ViestiLista,X
    JSL BR_NaytaViesti
  .paluu:
    RTL

  .lisaa:                   ; A = numero, Y = paikka viestin listalla
    ASL
    TAX
    LDA.L BR_KykyNimet,X
    TYX
    STA.L BR_ViestiLista,X
    INY
    INY
    RTS

; Pelin omien viestien nimirivit pankissa $85. 1-16 ovat kyvyt, 17 superohjukset, 18 power bombit ja 19 Mother Brainin Spazer.
BR_KykyNimet:
    dw 0, MessageTilemaps_morphingBall, MessageTilemaps_bomb, MessageTilemaps_chargeBeam, MessageTilemaps_hiJumpBoots
    dw MessageTilemaps_spazer, MessageTilemaps_variaSuit, MessageTilemaps_speedBooster, MessageTilemaps_iceBeam
    dw MessageTilemaps_waveBeam, MessageTilemaps_grapplingBeam, MessageTilemaps_gravitySuit, MessageTilemaps_spaceJump
    dw MessageTilemaps_springBall, MessageTilemaps_plasmaBeam, MessageTilemaps_screwAttack, MessageTilemaps_xrayScope
    dw MessageTilemaps_superMissile, MessageTilemaps_powerBomb, MessageTilemaps_spazer

; Pomon uudet kyvyt ja aseet, enintään viisi, samat kuin pomot.asm:n taulukoissa.
BR_ViestiListat:
    dw .1, .2, .3, .4, .5, .6, .7, .8, .9, .10
  .1:  dw 1, 2, 0
  .2:  dw 3, 0
  .3:  dw 4, 5, 17, 0
  .4:  dw 6, 7, 8, 9, 18, 0
  .5:  dw 10, 0
  .6:  dw 11, 0
  .7:  dw 0
  .8:  dw 12, 13, 14, 0
  .9:  dw 15, 0
  .10: dw 16, !Viesti_SpazerTaas, 0

warnpc !ROM_Kulku_B8_Loppu+1


org !ROM_Kulku_85_Alku

; Näyttää nimet listalta BR_ViestiLista. Palaa vasta, kun viesti on suljettu. Vaiheet ovat samat kuin rutiinissa MessageBox_Routine.
BR_NaytaViesti:
    PHP
    PHB
    PHX
    PHY
    PHK
    PLB
    JSL Cancel_Sound_Effects
    JSR.W Initialise_PPU_for_MessageBoxes
    JSR.W Clear_MessageBox_BG3Tilemap
    REP #$30
    JSR.W BR_KirjoitaViesti
    LDA.B DP_Temp34
    PHA
    JSR.W Setup_PPU_for_Active_MessageBox
    REP #$30
    PLA
    CMP.W #!Viesti_ViidenPaikka
    BNE +
    JSR.W BR_ViidenAlareuna
+
    JSR.W Play_2_Lag_Frames_of_Music_and_Sound_Effects
    JSR.W Open_MessageBox
    JSR.W BR_OdotaNappia
    JSR.W Close_MessageBox
    JSR.W Clear_MessageBox_BG3Tilemap
    JSR.W Restore_PPU
    JSL Queue_Samus_Movement_SoundEffects
    JSR.W Play_2_Lag_Frames_of_Music_and_Sound_Effects
    REP #$30                ; edellinen rutiini jättää rekisterit 8-bittisiksi
    PLY
    PLX
    PLB
    PLP
    RTL

; Vihje on kerätty: kertoo, monesko kolmesta se on. Kolmannen jälkeen toinen rivi kertoo, että reitti on auki.
Vihje_NaytaViesti:
    LDA.L BR_Vihjeita
    ASL
    TAX
    LDA.L .rivit-2,X
    STA.L BR_ViestiLista
    LDA.W #$0000
    STA.L BR_ViestiLista+2
    STA.L BR_ViestiLista+4
    LDA.L BR_Reitti
    BEQ +
    LDA.W #Viesti_ReittiAuki
    STA.L BR_ViestiLista+2
+   JMP.W BR_NaytaViesti

  .rivit:
    dw Viesti_Kaiku1, Viesti_Kaiku2, Viesti_Kaiku3

; Kirjoittaa ruudun laatat ja palauttaa koon $09:ssä ja paikan BG3-kartalla $34:ssä.
BR_KirjoitaViesti:
    LDA.W #$0070
    STA.W MessageBoxAnim_BottomHalf
    LDA.W #$007C
    STA.W MessageBoxAnim_BottomHalfPlusRadius
    STZ.W MessageBoxAnim_YRadius
    LDX.W #$00DE
    LDA.W #$0000
  .nollaa:
    STA.L MessageBoxBG3YScrollHDMADataTable,X
    DEX
    DEX
    BPL .nollaa
    LDX.W #$0000
    JSR.W .reuna
    LDY.W #$0000
  .nimet:
    PHX
    TYX
    LDA.L BR_ViestiLista,X
    PLX
    CMP.W #$0000
    BEQ .loppu
    INY
    INY
    PHY
    STA.B DP_Temp12         ; nimen rivi pelin omassa viestissä
    STX.B DP_Temp14
    LDY.W #$0000
  .tyhjaa:                  ; ensin tyhjä rivi: ruudun sarakkeet 6-24 ja sen reunat
    LDA.W #$000E
    CPY.W #$000C
    BCC +
    CPY.W #$0032
    BCS +
    LDA.W #$284E
+   STA.L MessageBoxTilemap,X
    INX
    INX
    INY
    INY
    CPY.W #$0040
    BNE .tyhjaa
    PHX
    LDY.W #$000A            ; pelin suuret viestit ovat leveämpiä: niistä otetaan vain pienen ruudun sarakkeet 6-24
  .alku:                    ; nimet ovat pelissä eri kohdissa, joten ne keskitetään ensimmäisen ja viimeisen kirjaimen mukaan
    INY
    INY
    JSR.W .onkoTyhja
    BEQ .alku
    STY.B DP_Temp16
    LDY.W #$0032
  .viimeinen:
    DEY
    DEY
    JSR.W .onkoTyhja
    BEQ .viimeinen
    STY.B DP_Temp18
    TYA                     ; sarake 6 + (18 - viimeisen etäisyys ensimmäisestä) / 2, kaikki kertaa kaksi
    SEC
    SBC.B DP_Temp16
    LSR
    EOR.W #$FFFF
    SEC
    ADC.W #$0012
    AND.W #$FFFE
    CLC
    ADC.W #$000C
    ADC.B DP_Temp14
    TAX
    LDY.B DP_Temp16
  .kirjain:
    LDA.B (DP_Temp12),Y
    STA.L MessageBoxTilemap,X
    INX
    INX
    INY
    INY
    CPY.B DP_Temp18
    BCC .kirjain
    BEQ .kirjain
    PLX
    PLY
    BRA .nimet
  .loppu:
    CPX.W #$0180            ; viisi nimeä: pelin laattapuskuri on täynnä, joten alareuna siirretään erikseen
    BNE .mahtuu
    STX.B DP_Temp09
    LDA.W #!Viesti_ViidenPaikka
    STA.B DP_Temp34
    RTS

  .mahtuu:
    JSR.W .reuna
    STX.B DP_Temp09
    LDA.W #$01C0            ; 1-2 nimeä: riviltä 14
    CPX.W #$0140
    BCC +
    LDA.W #$01A0            ; 3-4 nimeä: riviltä 13
+   STA.B DP_Temp34
    RTS

  .onkoTyhja:               ; Y = sarake kertaa kaksi, Z = 1, jos siinä ei ole kirjainta
    LDA.B (DP_Temp12),Y
    AND.W #$03BF            ; tyhjiä laattoja on kaksi, $0E ja $4E
    CMP.W #$000E
    RTS

  .reuna:
    PHY
    LDY.W #$0000
  .reunalaatta:
    LDA.W Small_MessageBox_TopBottomBorder_Tilemap,Y
    STA.L MessageBoxTilemap,X
    INX
    INX
    INY
    INY
    CPY.W #$0040
    BNE .reunalaatta
    PLY
    RTS

; Viiden nimen ruudun alareuna suoraan ROMista seitsemännelle riville.
BR_ViidenAlareuna:
    JSR.W Wait_for_Lag_Frame
    REP #$20
    LDA.W #$5800+!Viesti_ViidenPaikka+$00C0
    STA.W $2116
    LDA.W #$1801
    STA.W $4310
    LDA.W #Small_MessageBox_TopBottomBorder_Tilemap
    STA.W $4312
    LDA.W #Small_MessageBox_TopBottomBorder_Tilemap>>16
    STA.W $4314
    LDA.W #$0040
    STA.W $4315
    SEP #$20
    LDA.B #$80
    STA.W $2115
    LDA.B #$02
    STA.W $420B
    REP #$30
    RTS

; Mikä tahansa uusi painallus sulkee viestin.
BR_OdotaNappia:
    REP #$30
    LDX.W #!Viesti_Viive
  .viive:
    JSR.W .ruutu
    DEX
    BNE .viive
  .nappi:
    JSR.W .ruutu
    LDA.B DP_Controller1New
    BEQ .nappi
    RTS

  .ruutu:
    JSR.W Wait_for_Lag_Frame
    PHX
    JSL HandleMusicQueue
    JSL HandleSounds
    JSL ReadControllerInput
    REP #$30
    PLX
    RTS

; Rivit ovat samaa muotoa kuin pelin omat nimet: 32 laattaa, teksti sarakkeissa 6-24.
' ' = $284E
'A' = $28E0
'C' = $28E2
'D' = $28E3
'E' = $28E4
'F' = $28E5
'H' = $28E7
'I' = $28E8
'N' = $28ED
'O' = $28EE
'P' = $28EF
'R' = $28F1
'S' = $28F2
'T' = $28F3
'W' = $28F6
Viesti_Kaiku1:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw " ECHO ONE OF THREE "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
Viesti_Kaiku2:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw " ECHO TWO OF THREE "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
Viesti_Kaiku3:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "ECHO THREE OF THREE"
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
Viesti_ReittiAuki:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "A HIDDEN DOOR OPENS"
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
cleartable
warnpc !ROM_Kulku_85_Loppu+1
