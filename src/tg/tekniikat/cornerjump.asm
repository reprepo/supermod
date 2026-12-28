; tila 960
; Corner jump: Samus juoksee matalasta käytävästä reunan yli ja kääntyy juuri ennen putoamista. Kääntyminen ($0E) on maassa tehtävä liike,
; joka jatkuu tyhjän päällä, joten siitä voi hypätä vielä ilmassa. Tavallinen hyppy osuisi käytävän kattoon.
;
; Mitattu: käännös on aloitettava 2-3 ruutua ennen putoamista (juosten joskus 4). Sen jälkeen hypylle jää 3-5 ruutua.

KJ_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
KJ_EdLiike   = !TG_TekniikanMuisti+2
KJ_Hyppy     = !TG_TekniikanMuisti+4     ; 1 = corner jump on ilmassa
KJ_Reuna     = !TG_TekniikanMuisti+6     ; käsiteltävän reunan paikka luettelossa, 0 = ei reunaa
KJ_Tehty     = !TG_TekniikanMuisti+8     ; montako tavua luettelosta on suoritettu
KJ_Kerrottu  = !TG_TekniikanMuisti+10    ; 1 = tästä reunasta on jo annettu neuvo

TG_cornerjump:
    %TG_Tekniikka(0, 0, 0, 0, 0, KJ_Ruutu, KJ_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "RUN ",!N_Juoksu," OFF THE EDGE",!N_Rivi,"TURN ",!N_Vasen," JUST BEFORE YOU FALL",!N_Rivi,"THEN JUMP ",!N_Hyppy," AND GO ",!N_Oikea,0
  .o2: db "THE CEILING IS TOO LOW",!N_Rivi,"JUMP PAST THE EDGE",!N_Rivi,"AND LAND ON THE LEDGE",0
  .o3: db "TWO JUMPS IN A ROW",!N_Rivi,"DO NOT FALL",0
  .o4: db "THREE JUMPS IN A ROW",!N_Rivi,"THE RUNWAYS ARE SHORT",0

; Reunan x, reunan lattia, seuraavan tasanteen vasen reuna ja lattia pikseleinä
KJ_Reunat: dw .t1, .t2, .t3, .t4
  .t1: dw 496, 192, 560, 160, 0
  .t2: dw 496, 192, 560, 128, 0
  .t3: dw 496, 192, 560, 160, 784, 160, 848, 128, 0
  .t4: dw 496, 192, 560, 176, 704, 176, 768, 160, 912, 160, 976, 128, 0

KJ_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L KJ_Hyppy
    STA.L KJ_Reuna
    STA.L KJ_Tehty
    STA.L KJ_Kerrottu
    INC
    STA.L KJ_Kaynnissa
  .paluu:
    RTL

KJ_Ruutu:
    LDA.L KJ_Kaynnissa
    BEQ KJ_Yritys_paluu
    LDA.W MovementType
    AND.W #$00FF
    TAY                                         ; Y = liike
    JSR .liike
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$000E                                ; vain oikealta vasemmalle kääntyminen on corner jump -käännös
    BNE +
    LDA.W PoseXDirection
    AND.W #$00FF
    CMP.W #$0004
    BEQ ++
    LDA.W #$0000
    BRA +
++  LDA.W #$000E
+   STA.L KJ_EdLiike
    RTL

  .liike:
    LDA.L KJ_Hyppy
    BEQ +
    JMP .ilmassa
+   JSR KJ_EtsiReuna
    BCC .kaukana
    LDA.L KJ_EdLiike
    CMP.W #$000E
    BEQ .kaantyi
    CPY.W #$0018                                ; kääntyi vasta pudotessaan
    BNE .paluu
    LDA.W #KJ_T_Ennen
    BRA .neuvo
  .kaukana:                                     ; kuopan pohjalla: mitä jäi tekemättä?
    LDA.W SamusYDirection
    BNE .paluu
    LDA.L KJ_Reuna
    BEQ .paluu
    TAX
    JSR KJ_Jalat
    SEC
    SBC.W #9
    CMP.W $0002,X
    BCC .poistui
    LDA.W #KJ_T_Kaanny
    JSR .neuvo
    LDA.W #$0000
    STA.L KJ_Tehty
  .poistui:
    LDA.W #$0000
    STA.L KJ_Reuna
    STA.L KJ_Kerrottu
  .paluu:
    RTS

  .kaantyi:
    CPY.W #$000E
    BEQ .paluu
    LDA.W SamusYDirection
    CMP.W #$0001
    BEQ .hyppasi
    JSR KJ_Ulkona                               ; käännös loppui ilman hyppyä
    BCS .putosi
    LDA.W #KJ_T_Lahempana
    BRA .neuvo
  .putosi:
    LDA.W #KJ_T_Nopeammin
    BRA .neuvo
  .hyppasi:
    JSR KJ_Ulkona
    BCS .kelpaa
    LDA.W #KJ_T_Myohemmin
  .neuvo:                                       ; A = teksti. Yksi neuvo reunaa kohti
    PHA
    LDA.L KJ_Kerrottu
    BNE +
    INC
    STA.L KJ_Kerrottu
    PLA
    JSL TG_VirheTeksti
    RTS
+   PLA
    RTS
  .kelpaa:
    LDA.W #$0001
    STA.L KJ_Hyppy
    RTS

  .ilmassa:                                     ; laskeutuiko seuraavalle tasanteelle?
    CPY.W #$0014                                ; seinähyppy kuopasta ei ole corner jump
    BEQ .hyppyOhi
    LDA.W SamusYDirection
    BNE .paluu
    CPY.W #$0003
    BEQ .paluu
    LDA.W #$0000
    STA.L KJ_Hyppy
    LDA.L KJ_Reuna
    TAX
    LDA.W SamusXPosition
    CLC
    ADC.W #8
    CMP.W $0004,X
    BCC .ohi
    JSR KJ_Jalat
    SEC
    SBC.W #8
    CMP.W $0006,X
    BCS .ohi
    JMP KJ_Onnistui
  .hyppyOhi:
    LDA.W #$0000
    STA.L KJ_Hyppy
  .ohi:
    LDA.W #KJ_T_Takaisin
    BRA .neuvo

; X = reuna. C = 1, kun jalkojen alla ei enää ole lattiaa
KJ_Ulkona:
    LDA.W SamusXPosition
    SEC
    SBC.W #5
    CMP.W $0000,X
    RTS

KJ_Jalat:
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    RTS

; C = 1 ja X = KJ_Reuna, kun Samus on jonkin reunan lähellä (32 pikseliä ennen, 31 jälkeen, enintään 40 alempana)
KJ_EtsiReuna:
    JSL TG_TasoX
    LDA.W KJ_Reunat,X
    TAX
-   LDA.W $0000,X
    BEQ .ei
    SEC
    SBC.W SamusXPosition
    CLC
    ADC.W #31
    CMP.W #64
    BCS +
    JSR KJ_Jalat
    CLC
    ADC.W #8
    SEC
    SBC.W $0002,X
    CMP.W #48
    BCC .on
+   TXA
    CLC
    ADC.W #8
    TAX
    BRA -
  .on:
    TXA
    CMP.L KJ_Reuna
    BEQ +
    LDA.W SamusYDirection                       ; uusi reuna otetaan vain radalta maasta oikealle katsottaessa
    BNE .ei
    LDA.W PoseXDirection
    AND.W #$00FF
    CMP.W #$0008
    BNE .ei
    JSR KJ_Ulkona
    BCS .ei
    TXA
    STA.L KJ_Reuna
    LDA.W #$0000
    STA.L KJ_Kerrottu
+   SEC
    RTS
  .ei:
    CLC
    RTS

; X = reuna, jolta hypättiin. Vapaalla tasolla jokainen kelpaa, muilla ne tehdään järjestyksessä
KJ_Onnistui:
    PHX
    LDA.W #$0000
    STA.L KJ_Reuna
    STA.L KJ_Kerrottu
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .kelpaa
    LDA.W KJ_Reunat,X
    CLC
    ADC.L KJ_Tehty
    CMP.B $01,S
    BNE .vaara
    TAX
    LDA.L KJ_Tehty
    CLC
    ADC.W #8
    STA.L KJ_Tehty
    LDA.W $0008,X
    BNE .kelpaa
    LDA.W #$0001
    STA.L TGP_Auki
  .kelpaa:
    JSL TG_Suoritus
    PLX
    RTS
  .vaara:                                       ; A = seuraava reuna, jolta pitää hypätä
    CMP.B $01,S
    PLX
    BCS +
    LDA.W #KJ_T_Alusta
    JSL TG_VirheTeksti
+   RTS

KJ_T_Kaanny:    db "TURN ",!N_Vasen," AT THE EDGE",0
KJ_T_Ennen:     db "TURN BEFORE YOU FALL",0
KJ_T_Lahempana: db "TURN CLOSER TO THE EDGE",0
KJ_T_Nopeammin: db "JUMP SOONER AFTER TURNING",0
KJ_T_Myohemmin: db "JUMP A LITTLE LATER",0
KJ_T_Takaisin:  db "HOLD ",!N_Oikea," AFTER THE JUMP",0
KJ_T_Alusta:    db "START AGAIN AT EDGE 1",0
