; Temporary blue: täyden vauhdin sininen tila jää päälle, vaikka Samus ei juokse.
;
; Mitattu pelissä:
; - Kyykky täydestä vauhdista antaa shinespark-latauksen. Sininen jää silti päälle, jos tähtäysnappi (L tai R) on pohjassa viimeistään
;   4 ruutua alas-painalluksen jälkeen, ja kestää niin kauan kuin nappi pysyy pohjassa. Lataus sammuu 180 ruudussa, ja vasta sen
;   jälkeen hyppy on tavallinen eikä shinespark.
; - Hypyssä sininen kestää tähtäysnapilla ilmassa, mutta seisaalleen laskeutuminen lopettaa sen.
; - Hypyn voi ketjuttaa: tähtäys irti ja pallo ilmassa vauhdissa, eteen pohjassa viimeistään 4 ruutua pallon jälkeen, ja avaus
;   tähtäysnappi pohjassa juuri ennen lattiaa. Silloin Samus laskeutuu kyykkyyn sinisenä.
; - Avaukselle on kaksi ikkunaa: 8 ruutua ennen ensimmäistä kosketusta ja 20 ruutua pompun aikana. Välissä 1 ruutu ei kelpaa. Toisen
;   kosketuksen jälkeen kelpaa vielä 2 ruutua. Eteen on päästettävä irti 6 ruudun kuluessa avauksesta.
; Pylväs aukeaa, kun Samus hyppää kyykystä sinisenä ja ketjussa on tason vaatima määrä hyppyjä. Shinespark, juoksuhyppy ja speedball
; eivät avaa sitä.

!TB_EnnenLeveys = 8
!TB_PomppuLeveys = 20
!TB_Putoaminen = $1C            ; putoamisnopeuden kasvu ruudussa, 256 = 1 pikseli
!TB_SulkeutuuTaso = 6           ; TG_TasoX: tasosta 4 alkaen avattu pylväs sulkeutuu, kun Samus putoaa takaisin pohjalle
!TB_Hylly   = 64                ; näin paljon lähtöviivaa ylempänä seisova Samus on pylvään edessä

TB_EdSininen = !TG_TekniikanMuisti+0     ; 1 = täysi vauhti oli päällä edellisellä ruudulla
TB_EdLiike   = !TG_TekniikanMuisti+2     ; MovementType edellisellä ruudulla
TB_Linkit    = !TG_TekniikanMuisti+4     ; sinisenä kyykkyyn päättyneitä hyppyjä peräkkäin
TB_Hyppy     = !TG_TekniikanMuisti+6     ; 1 = sininen hyppy kyykystä on kesken
TB_Avaus     = !TG_TekniikanMuisti+8     ; 1 = pallo avattiin tämän hypyn aikana
TB_AvausY    = !TG_TekniikanMuisti+10    ; pallon alareuna viimeisellä ruudulla ennen avausta
TB_AvausV    = !TG_TekniikanMuisti+12    ; putoamisnopeus silloin, 256 = 1 pikseli ruudussa
TB_Pomppu    = !TG_TekniikanMuisti+14    ; ruutuja pompun alusta, 0 = pallo ei ole pompannut
TB_Pohja     = !TG_TekniikanMuisti+16    ; Samuksen korkeus lähtöviivalla
TB_Kerrottu  = !TG_TekniikanMuisti+18    ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_tempblue:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, TB_Ruutu, TB_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "RUN BLUE, HOLD ",!N_TahtaaYlos," AND CROUCH",!N_Rivi,"KEEP HOLDING IT. JUMP ONCE",!N_Rivi,"THE FLASHING ENDS",0
  .o2: db "RUN UNTIL YOU TURN BLUE",!N_Rivi,"HOLD ",!N_TahtaaYlos,", CROUCH ON THE MARK",!N_Rivi,"KEEP ",!N_TahtaaYlos,", JUMP AFTER FLASH",0
  .o3: db "JUMP, LET GO OF ",!N_TahtaaYlos,", MORPH",!N_Rivi,"HOLD ",!N_Oikea," THEN UNMORPH LOW",!N_Rivi,"WITH ",!N_TahtaaYlos," TO LAND BLUE",0
  .o4: db "STAY BLUE FOR THREE JUMPS",!N_Rivi,"OVER THE SPIKES",0
  .o5: db "SHORT RUN, TWO BLUE JUMPS",!N_Rivi,"THEN WALL JUMP OUT",0
TB_Valahdys: db "WAIT FOR THE FLASH TO END",0
TB_Tahtaa:   db "KEEP AIMING AND DO NOT TURN",0
TB_Eteen:    db "HOLD FORWARD AS A BALL",0
TB_Pallo:    db "MORPH TO LAND BLUE",0
TB_Portti:   db "BLUE CROUCH JUMPS OPEN THIS",0

TB_Tarve: dw 999, 0, 1, 3, 2, 2         ; hyppyjä ketjussa ennen hyppyä, joka avaa pylvään. Viimeinen: loppuspeed_2

TB_Yritys:
    LDA.W SamusYPosition
    STA.L TB_Pohja
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L TB_Kerrottu
    STA.L TB_EdSininen
TB_Alusta:
    LDA.W #$0000
    STA.L TB_Linkit
TB_HyppyAlusta:
    LDA.W #$0000
    STA.L TB_Hyppy
TB_PalloAlusta:
    LDA.W #$0000
    STA.L TB_Avaus
    STA.L TB_Pomppu
    RTL

TB_Ruutu:
    LDA.W MovementType
    AND.W #$00FF
    STA.B DP_Temp12
    LDA.W SamusBoostTimer
    AND.W #$FF00
    CMP.W #$0400
    BEQ .sininen
    LDA.L TB_EdSininen
    BEQ +
    JSR TB_Loppui
    LDA.W #$0000
    STA.L TB_EdSininen
    JSL TB_Alusta
+   JSR TB_Hyllylla
    BRA .loppu
  .sininen:
    JSR TB_Sinisena
    LDA.W #$0001
    STA.L TB_EdSininen
  .loppu:
    LDA.W MovementType
    AND.W #$00FF
    STA.L TB_EdLiike
    RTL

TB_Sinisena:                                    ; DP_Temp12 = MovementType
    LDA.B DP_Temp12
    CMP.L TB_EdLiike
    BEQ .sama
    CMP.W #$0002
    BEQ .hyppy
    CMP.W #$000F
    BEQ .muutos
    CMP.W #$0005
    BNE +
    JMP .kyykky
+   CMP.W #$001B
    BNE .rts
    LDA.W #TB_Valahdys
    JSL TG_VirheTeksti
  .rts:
    RTS

  .sama:
    CMP.W #$0008
    BNE .rts
    LDA.W SamusYPosition
    CLC
    ADC.W #$0007
    STA.L TB_AvausY
    LDA.W SamusYSubSpeed+1
    STA.L TB_AvausV
    LDA.L TB_Pomppu
    ORA.W MorphBallBounceState
    BEQ .rts
    LDA.L TB_Pomppu
    INC
    STA.L TB_Pomppu
    RTS

  .muutos:
    LDA.W Pose
    CMP.W #$003D
    BEQ .avaus
    CMP.W #$003E
    BEQ .avaus
    JSL TB_PalloAlusta
    RTS
  .avaus:
    LDA.W #$0001
    STA.L TB_Avaus
    RTS

  .hyppy:
    LDA.L TB_EdLiike
    CMP.W #$0005
    BNE .valmis
    LDA.W SpecialPaletteTimer
    BNE .valmis                                    ; tästä tulee shinespark
    INC
    STA.L TB_Hyppy
    LDA.L TB_Linkit
    BNE +
    JSL TG_Suoritus
+   JSL TG_TasoX
    LDA.L TB_Linkit
    CMP.W TB_Tarve,X
    BCC .valmis
    LDA.W #$0001
    STA.L TGP_Auki
  .valmis:
    RTS

  .kyykky:
    LDA.L TB_Avaus
    BEQ .valmis
    LDA.W SamusYDirection
    BNE .valmis                                    ; avautui ilmassa: liian aikaisin
    LDA.L TB_Linkit
    INC
    STA.L TB_Linkit
    JSR TB_Kohta
    BPL +
    LDA.W #$0000
+   STX.B DP_Temp12
    CMP.B DP_Temp12
    BCC +
    TXA
    DEC
+   JSL TG_Onnistui
    JSL TB_HyppyAlusta
    RTS

; Avauksen paikka ikkunassa. A = ruutuja ikkunan alusta, X = leveys. N kertoo A:n etumerkin
TB_Kohta:
    LDX.W #!TB_PomppuLeveys
    LDA.L TB_Pomppu
    BEQ +
    DEC
    RTS
+   LDA.W SamusYPosition                        ; ruutuja, jotka pallolla olisi vielä ollut lattiaan
    CLC
    ADC.W SamusYRadius
    SEC
    SBC.L TB_AvausY
    BPL +
    LDA.W #$0000
+   XBA
    STA.B DP_Temp12
    LDA.L TB_AvausV
    STA.B DP_Temp14
    LSR
    CLC
    ADC.B DP_Temp12
    LDX.W #!TB_EnnenLeveys
    SEC
-   SBC.B DP_Temp14
    BCC +
    DEX
    PHA
    LDA.B DP_Temp14
    ADC.W #!TB_Putoaminen-1                     ; C = 1
    STA.B DP_Temp14
    PLA
    SEC
    BRA -
+   TXA
    LDX.W #!TB_EnnenLeveys
    ORA.W #$0000
    RTS

; Sininen loppui tällä ruudulla. Kertoo syyn, jos yritys oli kesken. DP_Temp12 = MovementType
TB_Loppui:
    LDA.L TGP_Auki
    BNE .rts
    LDA.L TB_EdLiike
    CMP.W #$0005
    BEQ .tahtaus                                ; kyykystä: tähtäys irti, nousu tai käännös
    LDA.L TB_Hyppy
    BEQ .rts
    LDX.B DP_Temp12
    CPX.W #$001B
    BEQ .rts
    CPX.W #$0004
    BEQ .myohassa
    LDA.L TB_Avaus
    BNE .aikaisin
    CPX.W #$0008
    BEQ .pallo
    CPX.W #$000F
    BEQ .pallo
    LDA.W SamusYDirection
    BNE .tahtaus
    LDA.W #TB_Pallo
    BRA .teksti
  .tahtaus:
    LDA.W #TB_Tahtaa
    BRA .teksti
  .pallo:
    LDA.W #TB_Eteen
  .teksti:
    JSL TG_VirheTeksti
  .rts:
    RTS
  .aikaisin:
    JSR TB_Kohta
    BMI .ohi
    LDA.W #$FFFF
    BRA .ohi
  .myohassa:
    LDX.W #!TB_EnnenLeveys
    TXA
  .ohi:
    JSL TG_Ohi
    RTS

; Samus ei ole sininen. Pohjalla pylväs sulkeutuu, ja hyllyllä kerrotaan, miksi se on kiinni
TB_Hyllylla:
    LDA.W MovementType
    AND.W #$00FE
    ORA.W SamusYDirection                       ; vain seisoessa ja kävellessä
    BNE .rts
    LDA.L TG_Paluulla
    BNE .rts
    LDA.L TB_Pohja
    SEC
    SBC.W SamusYPosition
    BMI .pohjalla
    CMP.W #!TB_Hylly
    BCS .ylhaalla
  .pohjalla:
    JSL TG_TasoX
    LDA.W #$0000
    STA.L TB_Kerrottu
    CPX.W #!TB_SulkeutuuTaso
    BCC .rts                                    ; helpoilla tasoilla lohkojen läpi pääsee sinisen hypyn jälkeen tavallisella hypyllä
    STA.L TGP_Auki
  .rts:
    RTS
  .ylhaalla:
    LDA.L TGP_Auki
    ORA.L TB_Kerrottu
    BNE .rts
    INC
    STA.L TB_Kerrottu
    LDA.W #TB_Portti
    JSL TG_VirheTeksti
    RTS
