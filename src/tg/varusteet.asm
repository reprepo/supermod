; Omat varusteet: listan toinen sivu. TG_OmatVarusteet kertoo, käytetäänkö niitä, ja harjoitushuone ottaa ne pohja.asm:ssä.
; Ammukset ja energia tulevat aina huoneesta.

!TGV_Rivi         = 4           ; kytkin
!TGV_RiviEka      = 6
!TGV_RiviOletus   = 16
!TGV_RiviSelite   = 18
!TGV_Tankki       = 3           ; vasen palsta
!TGV_Tankki2      = 19
!TGV_Vasen        = 9           ; varusteita palstoissa. Kohdat: 0 = kytkin, 1-9, 10-16, 17 = huoneiden varusteet
!TGV_Kaikki       = 16
!TGV_Oletus       = !TGV_Kaikki+1
!TGV_Spazer       = $0004
!TGV_Plasma       = $0008

org TG_ListanLoppu

; Listasta varusteisiin. Hyppy rutiinista TG_Lista: DB on pinossa.
TG_AvaaVarusteet:
    LDA.W #$0001
    STA.L TG_Sivu
    DEC
    STA.L TG_VarusteKohta
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    JSR TG_PiirraVarusteet
    PLB
    RTL

; Joka ruudulla. Hyppy rutiinista TG_Lista: DB on pinossa.
TG_Varusteet:
    LDA.L TG_VarusteKohta
    TAY
    LDA.B DP_Controller1New
    BIT.W #$8000
    BNE .takaisin
    BIT.W #$1080
    BEQ +
    JMP .valitse
+
    BIT.W #$0800
    BNE .ylos
    BIT.W #$0400
    BNE .alas
    BIT.W #$0300
    BEQ .paluu
    CPY.W #$0000                                ; kytkin vaihtuu myös sivulle painamalla
    BNE +
    JMP .valitse
+   CPY.W #!TGV_Oletus
    BCS .paluu
    TYA                                         ; palstasta toiseen samalle riville
    CMP.W #!TGV_Vasen+1
    BCC .oikealle
    SBC.W #!TGV_Vasen
    BRA .siirtyi
  .oikealle:
    ADC.W #!TGV_Vasen
    CMP.W #!TGV_Kaikki
    BCC .siirtyi
    LDA.W #!TGV_Kaikki
    BRA .siirtyi
  .ylos:
    DEY
    BPL +
    LDY.W #!TGV_Oletus
+   CPY.W #!TGV_Vasen
    BNE +
    LDA.L TG_VarusteKohta                       ; oikean palstan yläpuolella on kytkin
    CMP.W #!TGV_Vasen+1
    BNE +
    LDY.W #$0000
+   CPY.W #!TGV_Kaikki
    BNE .kohta
    LDY.W #!TGV_Vasen                           ; viimeiseltä riviltä vasempaan palstaan
    BRA .kohta
  .alas:
    INY
    CPY.W #!TGV_Vasen+1
    BEQ .oletukseen
    CPY.W #!TGV_Oletus+1
    BCC .kohta
    LDY.W #$0000
    BRA .kohta
  .oletukseen:
    LDY.W #!TGV_Oletus
  .kohta:
    TYA
  .siirtyi:
    STA.L TG_VarusteKohta
    LDA.W #$0037
    BRA .aani
  .takaisin:
    LDA.W #$0000
    STA.L TG_Sivu
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    JSL TG_PiirraLista
  .paluu:
    PLB
    RTL
  .valitse:
    TYA
    BEQ .kytkin
    CMP.W #!TGV_Oletus
    BEQ .oletus
    DEC
    JSR TG_VarusteenRivi
    LDA.W TGV_Taulukko+2,X
    STA.B DP_Temp12
    LDA.W TGV_Taulukko+4,X
    TAX
    LDA.B DP_Temp12
    EOR.L TG_OmatEsineet,X
    STA.L TG_OmatEsineet,X
    TXA
    BEQ .omat
    LDA.B DP_Temp12                             ; Spazer ja Plasma eivät toimi yhdessä: toinen jää pois
    CMP.W #!TGV_Spazer
    BNE +
    LDA.W #$FFFF-!TGV_Plasma
    BRA ++
+   CMP.W #!TGV_Plasma
    BNE .omat
    LDA.W #$FFFF-!TGV_Spazer
++  AND.L TG_OmatSateet
    STA.L TG_OmatSateet
  .omat:
    LDA.W #$0001
    BRA .tila
  .kytkin:
    LDA.L TG_OmatVarusteet
    EOR.W #$0001
    BRA .tila
  .oletus:
    LDA.W #$0000
  .tila:
    STA.L TG_OmatVarusteet
    LDA.W #$0038
  .aani:
    JSL QueueSound_Lib1_Max6
    JSR TG_PiirraVarusteet
    BRA .paluu

; A = varuste 0-15. Palauttaa X = sen rivi taulukossa.
TG_VarusteenRivi:
    ASL #3
    TAX
    RTS

TG_PiirraVarusteet:
    JSR TG_PiirraOtsikko
    STZ.B DP_Temp16
    LDA.W #TG_Kytkinnimet_varusteet
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TGV_Rivi,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDX.W #TG_ListanPaikka(!TGV_Rivi,!TG_ReunaX-7)
    JSR TG_PiirraVarustekytkin
    LDA.W #!TGV_Kaikki-1
  .varuste:
    PHA
    JSR TG_VarusteenRivi
    TXY
    LDA.W TGV_Taulukko+4,Y
    TAX
    LDA.L TG_OmatEsineet,X
    AND.W TGV_Taulukko+2,Y
    BEQ +
    LDA.W #!TG_Suoritettu
    BRA ++
+   LDA.W #!TG_Tekematta
++  STA.B DP_Temp16
    LDA.L TG_OmatVarusteet                      ; himmeä laatikko: valinta ei ole käytössä
    BNE +
    LDA.B DP_Temp16
    AND.W #$E3FF
    ORA.W #!TG_VPois
    STA.B DP_Temp16
+   LDA.B DP_Temp16
    PHA
    LDA.W TGV_Taulukko,Y
    TAX
    PLA
    STA.L !TG_Kartta,X
    LDA.W TGV_Taulukko+6,Y
    STA.B DP_Temp12
    STZ.B DP_Temp16
    INX #4
    JSR TG_ValikkoTeksti
    PLA
    DEC
    BPL .varuste
    STZ.B DP_Temp16
    LDA.W #TGV_Oletukset
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TGV_RiviOletus,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.L TG_OmatVarusteet
    BNE +
    LDA.W #TG_Selitteet_vakio
    BRA ++
+   LDA.W #TG_Selitteet_omat
++  STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TGV_RiviSelite,!TG_NimiX)
    JMP TG_ValikkoTeksti

; X = kohta kartassa.
TG_PiirraVarustekytkin:
    STZ.B DP_Temp16
    LDA.L TG_OmatVarusteet
    BNE +
    LDA.W #TGV_Vakio
    BRA ++
+   LDA.W #TGV_Omat
++  STA.B DP_Temp12
    JMP TG_ValikkoTeksti

; Osoittimen paikka. X = objekti. DB on pelin.
TG_VarusteenPaikka:
    PHX
    LDA.L TG_VarusteKohta
    BEQ .kytkin
    CMP.W #!TGV_Oletus
    BEQ .oletus
    DEC
    JSR TG_VarusteenRivi
    LDA.L TGV_Taulukko,X                        ; rivi * $40 + sarake * 2
    PHA
    AND.W #$003E
    ASL
    ASL
    SEC
    SBC.W #$0008
    TAY
    PLA
    AND.W #$FFC0
    LSR #3
    BRA +
  .kytkin:
    LDA.W #!TGV_Rivi*8
    BRA ++
  .oletus:
    LDA.W #!TGV_RiviOletus*8
++  LDY.W #$0010
+   PLX
    CLC
    ADC.W #$0004
    STA.W GameOptionsMenuObject_YPositions,X
    TYA
    STA.W GameOptionsMenuObject_XPositions,X
    RTL

; Paikka, bitti, muuttuja (0 = TG_OmatEsineet, 2 = TG_OmatSateet) ja nimi.
macro TGV_Varuste(rivi, sarake, bitti, muuttuja, nimi)
    dw TG_ListanPaikka(!TGV_RiviEka+<rivi>,<sarake>), <bitti>, <muuttuja>, <nimi>
endmacro
TGV_Taulukko:
    %TGV_Varuste(0, !TGV_Tankki,  $0004, 0, .morph)
    %TGV_Varuste(1, !TGV_Tankki,  $1000, 0, .bombs)
    %TGV_Varuste(2, !TGV_Tankki,  $0002, 0, .spring)
    %TGV_Varuste(3, !TGV_Tankki,  $0100, 0, .hijump)
    %TGV_Varuste(4, !TGV_Tankki,  $0200, 0, .space)
    %TGV_Varuste(5, !TGV_Tankki,  $2000, 0, .speed)
    %TGV_Varuste(6, !TGV_Tankki,  $0008, 0, .screw)
    %TGV_Varuste(7, !TGV_Tankki,  $0001, 0, .varia)
    %TGV_Varuste(8, !TGV_Tankki,  $0020, 0, .gravity)
    %TGV_Varuste(0, !TGV_Tankki2, $1000, 2, .charge)
    %TGV_Varuste(1, !TGV_Tankki2, $0002, 2, .ice)
    %TGV_Varuste(2, !TGV_Tankki2, $0001, 2, .wave)
    %TGV_Varuste(3, !TGV_Tankki2, !TGV_Spazer, 2, .spazer)
    %TGV_Varuste(4, !TGV_Tankki2, !TGV_Plasma, 2, .plasma)
    %TGV_Varuste(5, !TGV_Tankki2, $4000, 0, .grapple)
    %TGV_Varuste(6, !TGV_Tankki2, $8000, 0, .xray)
  .morph:   db "MORPH BALL",0
  .bombs:   db "BOMBS",0
  .spring:  db "SPRING BALL",0
  .hijump:  db "HI-JUMP BOOTS",0
  .space:   db "SPACE JUMP",0
  .speed:   db "SPEED BOOSTER",0
  .screw:   db "SCREW ATTACK",0
  .varia:   db "VARIA SUIT",0
  .gravity: db "GRAVITY SUIT",0
  .charge:  db "CHARGE",0
  .ice:     db "ICE",0
  .wave:    db "WAVE",0
  .spazer:  db "SPAZER",0
  .plasma:  db "PLASMA",0
  .grapple: db "GRAPPLE",0
  .xray:    db "X-RAY",0
TGV_Oletukset: db "USE ROOM DEFAULT",0
TGV_Vakio:     db "DEFAULT",0
TGV_Omat:      db "CUSTOM ",0

TG_VarusteetLoppu:
