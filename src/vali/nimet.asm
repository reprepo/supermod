; Valintajalustojen esineiden nimet BG3-kerroksella niiden yläpuolella. Kerros kulkee huoneen mukana, mutta toistuu 32 laatan
; välein, joten riville kirjoitetaan joka ruudulla vain ne merkit, jotka ovat kokonaan ruudulla: reunan yli jäävä merkki näkyisi
; myös vastakkaisessa reunassa. Valinnan jälkeen rivi on tyhjä.
; BG3 on siis varattu: huoneessa, jossa on jalustat, ei voi olla pelin omaa huone-efektiä (laava, sade, sumu).

!Nimi_Rivi = 20
!Nimi_VRAM = $5800+(!Nimi_Rivi*$20)
!Nimi_Etaisyys = 10             ; pikseliä nimen yläreunasta esineen yläreunaan
!Nimi_Leveys = 7
!Nimi_Tyhja = $184E             ; tyhjän BG3-kerroksen oma laatta

Vali_ValintaNimet:              ; DB = $9B
    LDA.L BR_Valinta
    BNE .on
    RTS
  .on:
    LDX.W #$003E
    LDA.W #!Nimi_Tyhja
  .tyhjenna:
    STA.L Huone_NimiRivi,X
    DEX
    DEX
    BPL .tyhjenna
    LDA.L Vali_Tieto
    TAX
    LDA.W !VT_JalustaY,X        ; BG3:n pystysiirto, jolla rivi on esineiden yllä
    ASL #4
    EOR.W #$FFFF
    SEC
    ADC.W #(!Nimi_Rivi*8)+!Nimi_Etaisyys
    CLC
    ADC.W Layer1YPosition
    CMP.W #256                  ; jalustat ovat kuvan ala- tai yläpuolella: nimiä ei näy, eikä HUDin rivejä saa kiertää kuvaan
    BCC +
    LDA.W #$0000
    STA.L BG3YPosition
    BRA .laheta
+   STA.L BG3YPosition
    LDA.L BR_Valittu
    BNE .laheta
    LDA.W !VT_JalustaX,X
    ASL
    DEC
    DEC
    LDY.W #Valinta_Nimet_energia
    JSR .nimi
    LDA.W !VT_JalustaX+2,X
    ASL
    DEC
    LDY.W #Valinta_Nimet_ammukset
    JSR .nimi
    LDA.L BR_ValintaKyky
    BEQ .laheta
    ASL
    TAY
    LDA.W Valinta_KykyNimet-2,Y
    TAY
    LDA.W !VT_JalustaX+4,X
    ASL
    DEC
    DEC
    JSR .nimi
  .laheta:
    SEP #$20                    ; sama BG3:n asetus kuin tulosnäytöllä (valikko.asm)
    LDA.B #$5A
    STA.B DP_GameplayBG1TilemapAddrSize
    LDA.B #$04
    TSB.B DP_MainScreenLayers
    REP #$20
    LDA.W Layer1XPosition
    STA.L BG3XPosition
    LDA.W #$7FFF
    STA.L Palettes_BG3P6FXPrimary
    LDX.W VRAMWriteStack
    LDA.W #$0040
    STA.B VRAMWrite_size,X
    LDA.W #Huone_NimiRivi
    STA.B VRAMWrite_src,X
    LDA.W #Huone_NimiRivi>>16
    STA.B VRAMWrite_src+2,X
    LDA.W #!Nimi_VRAM
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    RTS

; A = nimen ensimmäinen sarake huoneessa (8 pikselin laattoina), Y = teksti. X säilyy.
  .nimi:
    STA.B DP_Temp12
    PHX
    LDA.W Layer1XPosition       ; ensimmäinen kokonaan näkyvä sarake
    CLC
    ADC.W #$0007
    LSR #3
    STA.B DP_Temp14
    LDA.W Layer1XPosition       ; ja niiden määrä: 32, tai 31, kun kamera on laattojen välissä
    LSR #3
    CLC
    ADC.W #$0020
    SEC
    SBC.B DP_Temp14
    STA.B DP_Temp18
    LDA.W #!Nimi_Leveys
    STA.B DP_Temp16
  .merkki:
    LDA.B DP_Temp12
    SEC
    SBC.B DP_Temp14
    CMP.B DP_Temp18
    BCS .ohi                    ; ei ruudulla
    LDA.B DP_Temp12
    AND.W #$001F
    ASL
    TAX
    LDA.W $0000,Y
    STA.L Huone_NimiRivi,X
  .ohi:
    INY
    INY
    INC.B DP_Temp12
    DEC.B DP_Temp16
    BNE .merkki
    PLX
    RTS

; Viestien fontti, paletti 6: huone-efektien paletti, joka on jalustojen huoneissa vapaa, joten väri asetetaan itse valkoiseksi
' ' = !Nimi_Tyhja
'A' = $38E0
'B' = $38E1
'C' = $38E2
'D' = $38E3
'E' = $38E4
'F' = $38E5
'G' = $38E6
'H' = $38E7
'I' = $38E8
'J' = $38E9
'K' = $38EA
'L' = $38EB
'M' = $38EC
'N' = $38ED
'O' = $38EE
'P' = $38EF
'Q' = $38F0
'R' = $38F1
'S' = $38F2
'T' = $38F3
'U' = $38F4
'V' = $38F5
'W' = $38F6
'X' = $38F7
'Y' = $38F8
'Z' = $38F9
'-' = $38CF
Valinta_Nimet:                  ; seitsemän merkkiä, kapeat nimet keskitettyinä
  .energia:  dw "ENERGY "
  .ammukset: dw "AMMO   "
  .morph:    dw " MORPH "
  .bomb:     dw " BOMB  "
  .charge:   dw "CHARGE "
  .hijump:   dw "HI-JUMP"
  .spazer:   dw "SPAZER "
  .varia:    dw " VARIA "
  .speed:    dw " SPEED "
  .ice:      dw "  ICE  "
  .wave:     dw " WAVE  "
  .grapple:  dw "GRAPPLE"
  .gravity:  dw "GRAVITY"
  .space:    dw " SPACE "
  .spring:   dw "SPRING "
  .plasma:   dw "PLASMA "
  .screw:    dw " SCREW "
  .xray:     dw " X-RAY "
cleartable

Valinta_KykyNimet:              ; BR_ValintaKyky 1-16
    dw Valinta_Nimet_morph, Valinta_Nimet_bomb, Valinta_Nimet_charge, Valinta_Nimet_hijump
    dw Valinta_Nimet_spazer, Valinta_Nimet_varia, Valinta_Nimet_speed, Valinta_Nimet_ice
    dw Valinta_Nimet_wave, Valinta_Nimet_grapple, Valinta_Nimet_gravity, Valinta_Nimet_space
    dw Valinta_Nimet_spring, Valinta_Nimet_plasma, Valinta_Nimet_screw, Valinta_Nimet_xray
