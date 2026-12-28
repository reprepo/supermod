; Grapple jump: heilautuksesta irrotettu Samus hyppää ilmassa yhä uudestaan, kun hän käy hyppyjen välissä pallona.
;
; Irrotuksen jälkeen peli liikuttaa Samusta omalla rutiinillaan ($90:946E), kunnes nousu loppuu tai hän osuu johonkin. Se ei välitä
; asennosta. Pallosta avautuva Samus on kyykyssä, ja kyykystä voi hypätä myös ilmassa. Hyppy antaa täyden vauhdin, joten nousu jatkuu
; ja saman voi toistaa. Pallo ja avautuminen kestävät kumpikin kuusi ruutua, ja hyppyä on painettava ennen kuin nousu loppuu.
; Ikkuna on siis pelaajan omasta nopeudesta kiinni: mitä nopeammin hän on kyykyssä, sitä enemmän aikaa jää.
; Ilman irrotuksen antamaa tilaa (tavallinen hyppy, seinähyppy) pallosta avautuva Samus putoaa.

!GP_Odotus   = 20               ; ruutuja nousun lopusta, joiden aikana myöhästynyt hyppy kerrotaan
!GP_Enintaan = 28               ; palkin suurin leveys (TG_AsetaPalkki)

GP_EdTila    = !TG_TekniikanMuisti+0    ; 1 = Samus oli edellisellä ruudulla irrotettuna
GP_EdLiike   = !TG_TekniikanMuisti+2
GP_EdNopeus  = !TG_TekniikanMuisti+4    ; nousuvauhti, 1/256 pikseliä
GP_Ketju     = !TG_TekniikanMuisti+6    ; hyppyjä ilmassa heiton jälkeen. Tasolla 5 myös edellisen heilautuksen hypyt
GP_Kyykyssa  = !TG_TekniikanMuisti+8    ; TG_Ruudut, kun Samus avautui pallosta. 0 = ei ole kyykyssä
GP_Aikaisin  = !TG_TekniikanMuisti+10   ; TG_Ruudut, kun hyppyä painettiin ennen kyykkyä. 0 = ei painettu
GP_Odottaa   = !TG_TekniikanMuisti+12   ; ruutuja nousun lopusta + 1. 0 = ei odoteta
GP_Leveys    = !TG_TekniikanMuisti+14   ; loppuneen ikkunan leveys, 0 = Samus ei ehtinyt kyykkyyn
GP_Kerrottu  = !TG_TekniikanMuisti+16   ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_grapplejump:
    %TG_Tekniikka(!Morph|!Grapple, 0, 0, 0, 0, GP_Ruutu, GP_Yritys)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "SWING. LET GO GOING UP",!N_Rivi,!N_Alas,!N_Alas," INTO A BALL, ",!N_Ylos," OUT",!N_Rivi,"THEN ",!N_Hyppy," AND REPEAT",0
  .o3: db "THREE JUMPS IN A ROW",!N_Rivi,"BEFORE YOU START TO FALL",0
  .o4: db "NO HI-JUMP. BE QUICK",!N_Rivi,"LET GO CLOSE TO THE MIDDLE",0
  .o5: db "JUMP UP. GRAPPLE AGAIN",!N_Rivi,"UP AND RIGHT WITH ",!N_TahtaaYlos,!N_Rivi,"THEN KEEP JUMPING",0
GP_Hidas:   db "BALL AND BACK FASTER",0
GP_Myohaan: db "JUMP BEFORE YOU STOP RISING",0
GP_Pylvas:  dw 0, .p2, .p3, .p4, .p5, .p4
  .p2: db "JUMP ONCE AFTER THE SWING",0
  .p3: db "THREE JUMPS OPEN THIS",0
  .p4: db "FOUR JUMPS OPEN THIS",0
  .p5: db "FIVE JUMPS OPEN THIS",0
; Ilmassa tehtävät hypyt, joilla maalin pylväs aukeaa, ja sen edessä oleva lattia. testit/test_tg_grapplejump.py vertaa karttoihin.
; Kuudes on lopputason osa 4 (loppujumps).
GP_Tarve:   dw $7FFF, 1, 3, 4, 5, 4
GP_Lattiat: dw 0, 30*16, 31*16, 32*16, 36*16, 32*16

GP_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L GP_Ketju
    STA.L GP_Kerrottu
    RTL

GP_Ruutu:
    LDA.W #$0004                                ; Grapple on aina valittuna
    STA.W SelectedHUDItem
    LDA.W SamusYSpeed
    XBA
    AND.W #$FF00
    STA.B DP_Temp18
    LDA.W SamusYSubSpeed
    XBA
    AND.W #$00FF
    ORA.B DP_Temp18
    STA.B DP_Temp18                             ; nousuvauhti nyt
    LDA.W MovementType
    AND.W #$00FF
    STA.B DP_Temp1A
    LDX.W #$0000
    LDA.W MovementHandler
    CMP.W #SamusMovementHandler_ReleasedFromGrappleSwing
    BNE +
    INX
+   STX.B DP_Temp1C                             ; 1 = irrotettuna
    TXA
    BEQ .eiIrti
    JSR .nousee
    BRA .lopuksi
  .eiIrti:
    LDA.L GP_EdTila
    BEQ +
    JSR .loppui
+   JSR .odota
    JSR .heiluu
    JSR .maassa
  .lopuksi:
    LDA.B DP_Temp18
    STA.L GP_EdNopeus
    LDA.B DP_Temp1A
    STA.L GP_EdLiike
    LDA.B DP_Temp1C
    STA.L GP_EdTila
    RTL

  .nousee:
    LDA.W #$0000
    STA.L GP_Odottaa
    LDA.L GP_EdTila
    BNE +
    LDA.W #$0000                                ; irrotettiin juuri nyt
    STA.L GP_Kyykyssa
    STA.L GP_Aikaisin
    RTS
+   LDA.B DP_Temp1A
    CMP.W #$0002                                ; hyppy tai volttihyppy
    BEQ .hyppyasento
    CMP.W #$0003
    BEQ .hyppyasento
    CMP.W #$0005
    BNE +
    LDA.L GP_Kyykyssa
    BNE .rts
    LDA.L TG_Ruudut
    STA.L GP_Kyykyssa
  .rts:
    RTS
+   LDA.L GP_Kyykyssa
    BNE .rts                                    ; seisomaan nousu
    LDA.B DP_Controller1New
    AND.W JumpBinding
    BEQ .rts
    LDA.L TG_Ruudut
    STA.L GP_Aikaisin
    RTS
  .hyppyasento:
    LDA.L GP_Kyykyssa
    BEQ .rts
    LDA.L GP_EdNopeus                           ; ruutuja, jotka Samus olisi vielä noussut
    LDY.W #$0000
-   SEC
    SBC.W #$001C
    BMI +
    INY
    BRA -
+   LDA.L TG_Ruudut
    SEC
    SBC.L GP_Kyykyssa
    DEC
    STA.B DP_Temp12
    TYA
    SEC
    ADC.B DP_Temp12
    SEC
    SBC.W #!GP_Enintaan
    BCC .mahtuu
    STA.B DP_Temp14                             ; Hi-Jumpin ikkunasta näkyvät viimeiset ruudut: palkin loppu on nousun loppu
    LDA.B DP_Temp12
    SEC
    SBC.B DP_Temp14
    BCS +
    LDA.W #$0000
+   STA.B DP_Temp12
    LDA.W #$0000
  .mahtuu:
    CLC
    ADC.W #!GP_Enintaan
    TAX
    LDA.W #$0000
    STA.L GP_Kyykyssa
    STA.L GP_Aikaisin
    LDA.L GP_Ketju
    INC
    STA.L GP_Ketju
    PHX
    PHA
    JSL TG_TasoX
    PLA
    CMP.W GP_Tarve,X
    BCC +
    LDA.W #$0001
    STA.L TGP_Auki
+   PLX
    LDA.B DP_Temp12
    JSL TG_Onnistui
    RTS

; Nousu loppui. Pallosta tai kyykystä yritys jäi kesken.
  .loppui:
    LDA.L GP_EdNopeus
    BMI +                                       ; viimeisellä ruudulla nopeus on jo hiukan alle nollan
    CMP.W #$0100
    BCS .eiMitaan                               ; osui kattoon tai lattiaan, tai Grapple ammuttiin
+   LDA.L GP_Kyykyssa
    BNE +
    LDA.L GP_EdLiike
    CMP.W #$0004
    BEQ ++
    CMP.W #$0008
    BEQ ++
    CMP.W #$000F
    BNE .eiMitaan
++  LDA.W #$0000
    BRA ++
+   LDA.L TG_Ruudut
    SEC
    SBC.L GP_Kyykyssa
    DEC                                         ; nousun loppu näkyy ruutua myöhemmin kuin viimeinen onnistuva hyppy
    CMP.W #!GP_Enintaan+1
    BCC ++
    LDA.W #!GP_Enintaan
++  STA.L GP_Leveys
    LDA.W #$0001
    STA.L GP_Odottaa
  .eiMitaan:
    RTS

  .odota:
    LDA.L GP_Odottaa
    BEQ .eiMitaan
    LDA.L GP_Leveys
    BEQ .hidas
    TAX
    LDA.L GP_Aikaisin
    BNE .aikaisin
    LDA.B DP_Controller1New
    AND.W JumpBinding
    BNE .myohassa
    LDA.L GP_Odottaa
    INC
    STA.L GP_Odottaa
    CMP.W #!GP_Odotus
    BCC .eiMitaan
    LDA.W #GP_Myohaan
    BRA +
  .hidas:
    LDA.W #GP_Hidas
+   JSL TG_VirheTeksti
    BRA .kerrottu
  .myohassa:
    TXA
    CLC
    ADC.L GP_Odottaa
    DEC
    BRA +
  .aikaisin:
    SEC
    SBC.L GP_Kyykyssa
    DEC
+   JSL TG_Ohi
  .kerrottu:
    LDA.W #$0000
    STA.L GP_Odottaa
    STA.L GP_Kyykyssa
    STA.L GP_Aikaisin
    RTS

; Uusi heilautus aloittaa ketjun alusta, paitsi tasolla 5, jossa kesken nousun on tartuttava toiseen lohkoon.
  .heiluu:
    LDA.B DP_Temp1A
    CMP.W #$0016
    BNE +
    JSL TG_TasoX
    CPX.W #$0008
    BEQ +
    LDA.W #$0000
    STA.L GP_Ketju
+   RTS

; Seisoo tai juoksee: ketju alkaa alusta. Kiinni olevan pylvään edessä kerrotaan, mitä puuttui.
  .maassa:
    LDA.B DP_Temp1A
    CMP.W #$0002
    BCS .valmis
    LDA.W SamusYDirection
    BNE .valmis
    STA.L GP_Ketju
    LDA.L TGP_Auki
    ORA.L GP_Kerrottu
    BNE .valmis
    JSL TG_TasoX
    LDA.W GP_Lattiat,X
    BEQ .valmis
    SEC
    SBC.W SamusYPosition
    CMP.W #21
    BNE .valmis
    LDA.W #$0001
    STA.L GP_Kerrottu
    LDA.W GP_Pylvas,X
    JSL TG_VirheTeksti
  .valmis:
    RTS
