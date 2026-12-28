; tila 896
; Gap skip: Samus juoksee reunan yli ja painaa ilmassa alas. Alas tähdätessä osuma-alue lyhenee puoleen ja jalat nousevat, joten hän
; ylittää raon hyppäämättä. Mitattu juosten: 2 laatan rako ylittyy vain näin, 4 laatan rako taas joka askeleelta, kun
; toinen puoli on laatan alempana. 3 laatan rako onnistuisi vain osalla askelista.
;
; Käytävä on kolmen laatan korkuinen. Kuopista pääsee pois hyppäämällä, joten pylväs aukeaa vasta, kun kaikki raot on ylitetty oikein.

!GS_Lyhyt  = 10                 ; SamusYRadius alas tähdätessä
!GS_Myoha  = 5                  ; näin monennesta ruudusta alkaen alas on myöhässä 2 laatan raolla
!GS_Myoha4 = 14                 ; ja 4 laatan raolla

GS_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
GS_Lennossa  = !TG_TekniikanMuisti+2     ; 1 = reunan yli juostu, 2 = palaute on annettu
GS_EdLiike   = !TG_TekniikanMuisti+4
GS_Rako      = !TG_TekniikanMuisti+6     ; ylitettävän raon paikka luettelossa
GS_Vauhti    = !TG_TekniikanMuisti+8     ; juoksunapin lisävauhti reunalla
GS_Alas      = !TG_TekniikanMuisti+10    ; 0 = alasta ei ole painettu, 1 = pohjassa, 2 = irti
GS_Yhdessa   = !TG_TekniikanMuisti+14    ; 1 = alas ja eteen olivat pohjassa yhtä aikaa
GS_Ruudut    = !TG_TekniikanMuisti+16    ; ruutuja reunalta
GS_Painettu  = !TG_TekniikanMuisti+18    ; GS_Ruudut, kun Samus lyheni
GS_Tehty     = !TG_TekniikanMuisti+12    ; seuraava rako, joka pitää ylittää

TG_gapskip:
    %TG_Tekniikka(0, 0, 0, 0, 0, GS_Ruutu, GS_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "RUN ",!N_Juoksu," OFF THE EDGE",!N_Rivi,"HOLD ",!N_Alas," IN THE AIR",!N_Rivi,"THEN HOLD ",!N_Oikea," AGAIN",0
  .o2: db "SKIP THE GAP WITH ",!N_Alas,!N_Rivi,"YOU CANNOT JUMP HERE",0
  .o3: db "TWO GAPS CLOSE TOGETHER",!N_Rivi,"LET GO OF ",!N_Alas," IN BETWEEN",0
  .o4: db "THREE GAPS IN A ROW",!N_Rivi,"DO NOT FALL INTO ANY",0

; Rakojen reunat pikseleinä: vasen, oikea ja oikean puolen lattia
GS_Raot: dw .t1, .t2, .t3, .t4
  .t1: dw 416, 448, 192, 592, 624, 192, 0
  .t2: dw 416, 448, 192, 0
  .t3: dw 416, 448, 192, 560, 592, 192, 0
  .t4: dw 416, 448, 192, 624, 688, 208, 864, 896, 208, 0

GS_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L GS_Lennossa
    STA.L GS_Tehty
    INC
    STA.L GS_Kaynnissa
    RTL

GS_Ruutu:
    LDA.L GS_Kaynnissa
    BEQ .paluu
    LDA.L GS_Lennossa
    BNE .ilmassa
    LDA.W MovementType                          ; $06 = putoaa. Hypystä ylitetty rako ei kelpaa
    AND.W #$00FF
    CMP.W #$0006
    BNE .muista
    CMP.L GS_EdLiike
    BEQ .muista
    LDA.L GS_EdLiike
    CMP.W #$0002                                ; putoaminen alkoi maasta
    BCS .muista
    JSR GS_EtsiRako
    BCC .muista
    LDA.W #$0001
    STA.L GS_Lennossa
    LDA.W SamusXExtraRunSpeed
    STA.L GS_Vauhti
    LDA.W #$0000
    STA.L GS_Alas
    STA.L GS_Yhdessa
    STA.L GS_Ruudut
  .muista:
    LDA.W MovementType
    AND.W #$00FF
    STA.L GS_EdLiike
  .paluu:
    RTL

  .ilmassa:
    CMP.W #$0002
    BEQ .kuopassa
    JSR GS_Napit
    LDA.L GS_Alas
    TAX
    LDA.W SamusYRadius
    CMP.W #!GS_Lyhyt
    BNE +
    LDX.W #$0001
    BRA ++
+   CPX.W #$0000
    BEQ ++
    LDX.W #$0002
++  TXA
    STA.L GS_Alas
    LDA.L GS_Rako
    TAX
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    SEC
    SBC.W #8
    CMP.W $0004,X
    BCS .putosi
    LDA.W SamusYDirection
    BNE .muista
    LDA.W #$0000                                ; laskeutui reunan tasolle: raon yli vai takaisin?
    STA.L GS_Lennossa
    LDA.W SamusXPosition
    CLC
    ADC.W #8                                    ; varpaat riittävät: keskipiste voi olla vielä raon päällä
    CMP.W $0002,X
    BCC .muista
    LDA.L GS_Alas
    BEQ .ilman
    JSR GS_Ylitti
    BRA .muista
  .ilman:                                       ; pelkkä juoksu voi kantaa leveän raon yli, kun askel osuu aivan reunalle
    LDA.W #$0000
    STA.L GS_Tehty
    LDA.W #GS_T_Paina
    JSL TG_VirheTeksti
    JMP .muista

  .kuopassa:                                    ; uusi yritys, kun Samus on noussut kuopasta
    LDA.W SamusYDirection
    BNE .ulos
    LDA.L GS_Rako
    TAX
    LDA.W SamusXPosition
    CMP.W $0000,X
    BCC +
    CMP.W $0002,X
    BCC .ulos
+
    LDA.W #$0000
    STA.L GS_Lennossa
    BRA .ulos

  .putosi:
    LDA.W #$0002
    STA.L GS_Lennossa
    LDA.W #$0000
    STA.L GS_Tehty
    LDX.W #GS_T_Paina
    LDA.L GS_Alas
    BNE .painoi
    LDA.L GS_Yhdessa
    BEQ +
    LDX.W #GS_T_Irti                            ; alas ja eteen yhdessä tähtää vinoon, eikä Samus lyhene
    BRA +
  .painoi:
    LDA.L GS_Rako                               ; ensin myöhästyminen: ajoissa painettu alas vie kapean raon yli hitaastikin
    TAX
    LDA.W $0002,X
    SEC
    SBC.W $0000,X
    CMP.W #33
    LDA.W #!GS_Myoha
    BCC ++
    LDA.W #!GS_Myoha4
++  LDX.W #GS_T_Aiemmin
    DEC
    CMP.L GS_Painettu
    BCC +
    LDX.W #GS_T_Juokse
    LDA.L GS_Vauhti
    CMP.W #$0002
    BCC +
    LDX.W #GS_T_Pida
+   TXA
    JSL TG_VirheTeksti
  .ulos:
    JMP .muista

; Laskee ruudut reunalta ja muistaa, miten alas painettiin
GS_Napit:
    LDA.L GS_Alas
    BNE +
    LDA.L GS_Ruudut
    STA.L GS_Painettu
+   LDA.L GS_Ruudut
    INC
    STA.L GS_Ruudut
    LDA.B DP_Controller1Input
    AND.W #$0500                                ; alas ja oikea
    CMP.W #$0500
    BNE +
    LDA.W #$0001
    STA.L GS_Yhdessa
+   RTS

; C = 1 ja GS_Rako, kun Samus on juuri jonkin raon vasemman reunan yllä
GS_EtsiRako:
    JSL TG_TasoX
    LDA.W GS_Raot,X
    TAX
-   LDA.W $0000,X
    BEQ .ei
    SEC
    SBC.W SamusXPosition
    CLC
    ADC.W #16
    CMP.W #32
    BCC .on
    INX #6
    BRA -
  .on:
    TXA
    STA.L GS_Rako
    SEC
    RTS
  .ei:
    CLC
    RTS

; X = ylitetty rako. Vapaalla tasolla jokainen kelpaa, muilla ne ylitetään järjestyksessä
GS_Ylitti:
    PHX
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .kelpaa
    LDA.W GS_Raot,X
    CLC
    ADC.L GS_Tehty
    CMP.B $01,S
    BNE .vaara
    LDA.L GS_Tehty
    CLC
    ADC.W #$0006
    STA.L GS_Tehty
    PLX
    PHX
    LDA.W $0006,X
    BNE .kelpaa
    LDA.W #$0001
    STA.L TGP_Auki
  .kelpaa:
    JSL TG_Suoritus
    PLX
    RTS
  .vaara:                                       ; A = seuraava rako, joka pitää ylittää
    CMP.B $01,S
    PLX
    BCS +                                       ; jo ylitetty rako uudestaan
    LDA.W #GS_T_Alusta
    JSL TG_VirheTeksti
+   RTS

GS_T_Juokse: db "RUN LONGER BEFORE THE EDGE",0
GS_T_Paina:  db "HOLD ",!N_Alas," AFTER THE EDGE",0
GS_T_Aiemmin: db "PRESS ",!N_Alas," EARLIER",0
GS_T_Irti:   db "LET GO OF ",!N_Oikea," AS YOU PRESS ",!N_Alas,0
GS_T_Pida:   db "HOLD ",!N_Alas," LONGER",0
GS_T_Alusta: db "START AGAIN AT THE FIRST GAP",0
