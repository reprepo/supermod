; Mid-air morph: Samus menee palloksi ilmassa ja vierii seinässä olevaan rakoon.
;
; Rako on laatan korkuinen, ja sen suu on kaksi laattaa: seisova tai tähtäävä Samus ei mahdu siihen. Palkki kertoo, montako
; ruutua aikaa jäi. Painalluksen hetkellä lasketaan nopeudesta ja painovoimasta, milloin pallo putoaisi raon alareunan alle:
; pallon pitää olla valmis sitä ennen. Vasen reuna = aikaa oli reilusti, oikea reuna = viimeinen ruutu.

!MM_Leveys    = 16
!MM_Kesto     = 7               ; ruutuja painalluksesta siihen, että pallo on valmis ja ehtii rakoon (mitattu)
!MM_Painovoima = $001C          ; pikseliä ruudussa * 256 (SamusYAcceleration ilmassa)
!MM_Etaisyys  = 112             ; näin läheltä rakoon yritetään

MM_EdLiike   = !TG_TekniikanMuisti+0
MM_X         = !TG_TekniikanMuisti+2    ; yritettävä rako: suun reuna, 0 = ei yritystä
MM_Y         = !TG_TekniikanMuisti+4    ; ja sen lattia
MM_Suunta    = !TG_TekniikanMuisti+6    ; 0 = rakoon mennään oikealle, 1 = vasemmalle
MM_Kohta     = !TG_TekniikanMuisti+8
MM_Ylsi      = !TG_TekniikanMuisti+10   ; 1 = pallo kävi raon korkeudella
MM_Ylin      = !TG_TekniikanMuisti+12   ; hypyn ylin kohta

TG_midairmorph:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, MM_Ruutu, 0)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "HOLD JUMP ",!N_Hyppy,!N_Rivi,"PRESS ",!N_Alas,!N_Alas," IN THE AIR",!N_Rivi,"THEN HOLD ",!N_Oikea,0
  .o3: db "EVERY GAP IS HIGHER",!N_Rivi,"PRESS ",!N_Alas,!N_Alas," EARLIER",0
  .o4: db "THREE GAPS OVER THE LAVA",!N_Rivi,"HOLD ",!N_Oikea," AGAIN AFTER ",!N_Alas,!N_Alas,0
  .o5: db "WALL JUMP UP THE SHAFT",!N_Rivi,"THEN ",!N_Alas,!N_Alas," INTO THE GAP",0
MM_Kahdesti: db "PRESS ",!N_Alas," TWICE IN THE AIR",0
MM_Matala:   db "HOLD ",!N_Hyppy," UNTIL THE TOP",0
MM_Eteen:    db "HOLD FORWARD INTO THE GAP",0

; Raot tasoittain: suun reuna, lattia ja suunta. Sama kuin kartoissa: testit/test_tg_midairmorph.py tarkistaa.
MM_Raot:
    dw .t1, .t2, .t3, .t4, .t5
  .t1: dw 10*16, 24*16, 0, 15*16, 24*16, 1, 20*16, 23*16, 0, 25*16, 23*16, 1, 0
  .t2: dw 12*16, 24*16, 0, 0
  .t3: dw 11*16, 38*16, 0, 23*16, 32*16, 0, 35*16, 25*16, 0, 0
  .t4: dw 13*16, 39*16, 0, 25*16, 34*16, 0, 37*16, 28*16, 0, 0
  .t5: dw 8*16, 27*16, 0, 26*16, 21*16, 0, 0

MM_Ruutu:
    LDA.W MovementType
    AND.W #$00FF
    STA.B DP_Temp1A
    JSR .ilmassa
    BCS .lento
    CMP.W #$000F                                ; muuttuminen palloksi
    BEQ .muuttuu
    CMP.W #$0004
    BEQ .pallo
    CMP.W #$0008
    BEQ .pallo
    LDA.L MM_EdLiike                            ; Samus on maassa
    JSR .ilmassa
    BCC .lopuksi
    JSR .etsiRako                               ; hyppäsi raon alle, mutta ei mennyt palloksi
    BCC .lopuksi
    CMP.W #12
    BCS .lopuksi
    LDA.W #MM_Kahdesti
    JSL TG_VirheTeksti
  .lopuksi:
    LDA.B DP_Temp1A
    STA.L MM_EdLiike
    RTL
  .lento:
    LDA.W #$0000
    STA.L MM_X
    LDA.L MM_EdLiike
    JSR .ilmassa
    BCC +                                       ; hyppy alkoi
    LDA.W SamusYPosition
    CMP.L MM_Ylin
    BCS .lopuksi
+   LDA.W SamusYPosition
    STA.L MM_Ylin
    BRA .lopuksi

  .muuttuu:
    LDA.W Pose
    CMP.W #$0037
    BEQ +
    CMP.W #$0038
    BNE .lopuksi
+   LDA.L MM_EdLiike
    JSR .ilmassa
    BCC .pallo
    LDA.W #$0000
    STA.L MM_X
    JSR .etsiRako
    BCC .lopuksi
    JSR .laske
    BRA .lopuksi

  .pallo:
    LDA.L MM_X
    BEQ .lopuksi
    LDA.W SamusYPosition
    CLC
    ADC.W #7
    SEC
    SBC.L MM_Y                                  ; positiivinen = pallo on raon lattian alapuolella
    BEQ +
    BPL .alla
+   LDX.W #$0001
    TXA
    STA.L MM_Ylsi
    LDA.L MM_X                                  ; onko pallo jo raossa
    SEC
    SBC.W SamusXPosition
    JSR .suuntaan
    CMP.W #-12
    BPL .lopuksi2
    LDA.L MM_Kohta
    LDX.W #!MM_Leveys
    JSL TG_Onnistui
    BRA .unohda
  .alla:
    CMP.W #16
    BCC .lopuksi2
    LDA.W SamusYDirection
    CMP.W #$0001
    BEQ .lopuksi2
    LDA.W #MM_Matala
    TAX
    LDA.L MM_Ylsi
    BEQ +
    LDX.W #MM_Eteen
+   TXA
    JSL TG_VirheTeksti
  .unohda:
    LDA.W #$0000
    STA.L MM_X
  .lopuksi2:
    JMP .lopuksi

; C = 1, jos liike A on hyppy, pyörähdys, putoaminen tai seinähyppy. A säilyy
  .ilmassa:
    CMP.W #$0002
    BEQ .on
    CMP.W #$0003
    BEQ .on
    CMP.W #$0006
    BEQ .on
    CMP.W #$0014
    BEQ .on
    CLC
    RTS
  .on:
    SEC
    RTS

; A = etäisyys raon suuhun kulkusuuntaan, negatiivinen = suun reuna on ohitettu
  .suuntaan:
    STA.B DP_Temp1C
    LDA.L MM_Suunta
    BEQ +
    LDA.W #$0000
    SEC
    SBC.B DP_Temp1C
    RTS
+   LDA.B DP_Temp1C
    RTS

; Lähin rako edessä. C = 1, jos löytyi: silloin A = etäisyys, ja MM_X, MM_Y ja MM_Suunta on asetettu
  .etsiRako:
    LDA.W #!MM_Etaisyys
    STA.B DP_Temp1E                             ; paras etäisyys tähän mennessä
    LDA.W #$0000
    STA.L MM_X
    JSL TG_TasoX
    LDY.W MM_Raot,X
  .seuraava:
    LDA.W $0000,Y
    BEQ .loppu
    SEC
    SBC.W SamusXPosition
    STA.B DP_Temp1C
    LDA.W $0004,Y
    BEQ +
    LDA.W #$0000
    SEC
    SBC.B DP_Temp1C
    STA.B DP_Temp1C
+   LDA.B DP_Temp1C
    BMI .ohi
    CMP.B DP_Temp1E
    BCS .ohi
    LDA.W SamusYPosition                        ; rako on enintään hypyn verran ylempänä tai vähän alempana
    SEC
    SBC.W $0002,Y
    CMP.W #112
    BPL .ohi
    CMP.W #-96
    BMI .ohi
    LDA.B DP_Temp1C
    STA.B DP_Temp1E
    LDA.W $0000,Y
    STA.L MM_X
    LDA.W $0002,Y
    STA.L MM_Y
    LDA.W $0004,Y
    STA.L MM_Suunta
  .ohi:
    TYA
    CLC
    ADC.W #$0006
    TAY
    BRA .seuraava
  .loppu:
    LDA.L MM_X
    CMP.W #$0001                                ; C = 1, jos rako löytyi
    LDA.B DP_Temp1E
    RTS

; Montako ruutua pallo vielä pysyy raon lattian yläpuolella. Myöhässä: palkki heti, muuten kohta talteen
  .laske:
    LDA.W #$0000
    STA.L MM_Ylsi
    LDA.W SamusYSpeedCombined
    LDX.W SamusYDirection
    CPX.W #$0001
    BEQ +
    EOR.W #$FFFF
    INC
+   STA.B DP_Temp1C                             ; nopeus ylöspäin * 256
    LDA.W SamusYPosition
    CLC
    ADC.W #7
    SEC
    SBC.L MM_Y
    XBA
    AND.W #$FF00
    STA.B DP_Temp1E                             ; pallon alareuna raon lattiasta alaspäin * 256
    LDX.W #$0000
    LDY.W #$0000                                ; 1 = pallo on käynyt raon korkeudella
  .ruutu:
    LDA.B DP_Temp1E
    BEQ .ylapuolella
    BMI .ylapuolella
    LDA.B DP_Temp1C                             ; alapuolella ja putoamassa: loppu
    BMI .valmis
    BRA +
  .ylapuolella:
    LDY.W #$0001
+   LDA.B DP_Temp1E
    SEC
    SBC.B DP_Temp1C
    STA.B DP_Temp1E
    LDA.B DP_Temp1C
    SEC
    SBC.W #!MM_Painovoima
    STA.B DP_Temp1C
    INX
    CPX.W #100
    BCC .ruutu
  .valmis:
    TYA
    BEQ .eiYlla                                 ; hyppy on liian matala: neuvo tulee, kun pallo putoaa
    TXA
    SEC
    SBC.W #!MM_Kesto                            ; ruutuja aikaa, negatiivinen = liian myöhään
    EOR.W #$FFFF
    CLC
    ADC.W #!MM_Leveys                           ; viimeinen ruutu = leveys - 1
    BPL +
    LDA.W #$0000
+   CMP.W #!MM_Leveys
    BCS .myohassa
    STA.L MM_Kohta
    RTS
  .eiYlla:
    LDA.L MM_Ylin
    CLC
    ADC.W #7
    CMP.L MM_Y
    BCC .ohitettu
    LDA.W #$0000
    STA.L MM_Kohta
    RTS
  .ohitettu:                                    ; hyppy ylsi raolle, mutta Samus on jo pudonnut sen ohi
    LDA.W SamusYPosition
    SEC
    SBC.L MM_Y
    CLC
    ADC.W #7                                    ; pallon alareuna
    LSR
    LSR
    CLC
    ADC.W #!MM_Leveys+4
  .myohassa:
    LDX.W #!MM_Leveys
    JSL TG_Ohi
    LDA.W #$0000
    STA.L MM_X
    RTS
