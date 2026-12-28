; Speedball: mockball täydessä vauhdissa. Samus menee palloksi juuri ennen laskeutumista, ja sininen vauhti säilyy: pallo rikkoo
; vauhtilohkot ja kulkee 9-10 pikseliä ruudussa.
;
; Täysi vauhti (SamusBoostCounter = 4) säilyy samoilla ehdoilla kuin mockballissa (mockball.asm):
; - alas painetaan ilmassa kahdesti, ja hyppynappi on pohjassa painallusten välissä. Muuten peli lopettaa vauhdin.
; - pallo koskee lattiaan, kun muuttuminen on vielä kesken: se kestää 5 ruutua.
; - eteen on pohjassa, kun muuttuminen loppuu.
; Ikkuna on siksi sama 9 ruutua, mutta Samus lentää sen aikana 5 laattaa. Lyhinkin hyppy kantaa täydessä vauhdissa 8 laattaa.

!SPB_Leveys   = 9
!SPB_Myohaan  = 15
!SPB_Kesto    = 5                ; ruutuja, jotka muuttuminen kestää
!SPB_Vauhti   = $0400            ; pikseliä ruudussa * 256: tavallinen pallo kulkee enintään 3,25, mockball yli 5
!SPB_Sininen  = 4                ; SamusBoostCounter täydessä vauhdissa
!SPB_Odotus   = 16               ; ruutuja laskeutumisesta vauhdin mittaamiseen

SPB_EdLiike   = !TG_TekniikanMuisti+0
SPB_EdPose    = !TG_TekniikanMuisti+2
SPB_Laskuri   = !TG_TekniikanMuisti+6    ; ruutuja laskeutumisesta, 0 = ei odoteta
SPB_Kohta     = !TG_TekniikanMuisti+8    ; painalluksen kohta ikkunassa
SPB_Y         = !TG_TekniikanMuisti+10   ; jalkojen korkeus painettaessa
SPB_YNopeus   = !TG_TekniikanMuisti+12   ; ja putoamisnopeus * 256
SPB_Maassa    = !TG_TekniikanMuisti+14   ; ruutuja siitä, kun Samus laskeutui tähdäten alas, 0 = ei
SPB_Muuttuu   = !TG_TekniikanMuisti+16   ; ruutuja muuttumisen alusta
SPB_Kadotti   = !TG_TekniikanMuisti+18   ; 1 = vauhti katosi jo ilmassa painallusten välissä
SPB_EdJalat   = !TG_TekniikanMuisti+4
SPB_EdVauhti  = !TG_TekniikanMuisti+20   ; lisävauhti edellisellä ruudulla * 256
SPB_EdPorras  = !TG_TekniikanMuisti+22   ; vauhtiporras edellisellä ruudulla
SPB_Lahtoporras = !TG_TekniikanMuisti+24 ; ja silloin, kun Samus alkoi muuttua palloksi

TG_speedball:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, SPB_Ruutu, 0)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "RUN ",!N_Juoksu," UNTIL YOU FLASH",!N_Rivi,"HOLD JUMP ",!N_Hyppy," AND PRESS ",!N_Alas,!N_Alas,!N_Rivi,"BEFORE LANDING, HOLD ",!N_Oikea,0
  .o2: db "FLASH, JUMP ",!N_Hyppy," ",!N_Alas,!N_Alas," ",!N_Oikea,!N_Rivi,"A SPEEDING BALL",!N_Rivi,"BREAKS THE BLOCKS",0
  .o3: db "TWO GAPS IN A ROW",!N_Rivi,"BUILD UP SPEED AGAIN",0
  .o4: db "FLASH AND LEAP THE LAVA",!N_Rivi,"MORPH AS YOU LAND",0
  .o5: db "LEAP LOW OVER THE LAVA",!N_Rivi,"SPEEDBALL INTO THE GAP",!N_Rivi,"THEN WALL JUMP UP",0
SPB_PidaHyppy: db "HOLD ",!N_Hyppy," WHILE PRESSING ",!N_Alas,!N_Alas,0
SPB_PidaEteen: db "HOLD FORWARD WHEN YOU LAND",0
SPB_Juokse:    db "RUN ",!N_Juoksu," LONGER TO FLASH",0

SPB_Ruutu:
    LDA.W MovementType
    AND.W #$00FF
    STA.B DP_Temp1C
    CMP.W #$000F
    BNE +
    JMP .muuttuu
+   CMP.W #$0004
    BNE +
    JMP .pallona
+   CMP.W #$0002
    BEQ ++
    CMP.W #$0006
    BNE +
++  JMP .ilmassa
+   LDA.L SPB_EdPose                             ; laskeutui alas tähdäten: seuraava alas on liian myöhässä
    JSR .tahtaaAlas
    BNE +
    LDA.L SPB_EdLiike
    CMP.W #$0002
    BEQ ++
    CMP.W #$0006
    BNE +
++  LDA.W #$0000                                ; painallus voi osua jo laskeutumisen ruutuun
    STA.L SPB_Maassa
    BRA ++
+   LDA.L SPB_Maassa
    BEQ .lopuksi
++  INC
    STA.L SPB_Maassa
    CMP.W #!SPB_Myohaan
    BCS .unohda
    LDA.B DP_Controller1New
    BIT.W #$0400
    BEQ .lopuksi
    LDA.L SPB_Maassa
    CLC
    ADC.W #!SPB_Leveys-1
    LDX.W #!SPB_Leveys
    JSL TG_Ohi
  .unohda:
    LDA.W #$0000
    STA.L SPB_Maassa
    STA.L SPB_Laskuri
  .lopuksi:
    LDA.B DP_Temp1C
    STA.L SPB_EdLiike
    LDA.W Pose
    STA.L SPB_EdPose
    JSR .lisavauhti
    STA.L SPB_EdVauhti
    JSR .porras
    STA.L SPB_EdPorras
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    STA.L SPB_EdJalat
    LDA.B DP_Temp1C                             ; valmis pallo ilmassa: ruudut muuttumisen alusta
    CMP.W #$0008
    BNE +
    LDA.L SPB_Muuttuu
    BEQ +
    INC
    STA.L SPB_Muuttuu
+   RTL

  .ilmassa:
    LDA.W #$0000
    STA.L SPB_Maassa
    STA.L SPB_Laskuri
    LDA.W Pose
    JSR .tahtaaAlas
    BNE .eiKadonnut
    JSR .lisavauhti
    BNE .lopuksi
    LDA.L SPB_EdVauhti
    BEQ .lopuksi
    LDA.W #$0001
    STA.L SPB_Kadotti
    BRA .lopuksi
  .eiKadonnut:
    LDA.W #$0000
    STA.L SPB_Kadotti
    BRA .lopuksi

  .muuttuu:                                     ; painalluksen ruudulla muistiin, missä jalat olivat
    LDA.L SPB_EdLiike
    CMP.W #$0002
    BEQ +
    CMP.W #$0006
    BEQ +
    LDA.L SPB_Muuttuu
    BNE ++
    JMP .lopuksi
++  INC
    STA.L SPB_Muuttuu
    JMP .lopuksi
+   LDA.W #$0001
    STA.L SPB_Muuttuu
    LDA.L SPB_EdJalat                            ; pallon jalat ovat jo ylempänä
    STA.L SPB_Y
    LDA.L SPB_EdPorras
    STA.L SPB_Lahtoporras
    LDA.W SamusYSpeedCombined                   ; nopeus * 256
    STA.L SPB_YNopeus
    JMP .lopuksi

  .pallona:
    LDA.L SPB_Laskuri
    BEQ +
    JMP .odotetaan
+   LDA.L SPB_Muuttuu
    BNE +
    JMP .lopuksi
+   LDA.L SPB_EdLiike
    CMP.W #$000F
    BEQ .suoraan
    CMP.W #$0008
    BEQ .aikaisin
    BRA .hylkaa
  .aikaisin:                                    ; valmis pallo ehti pudota: ruudut muuttumisen lopusta
    LDA.L SPB_Muuttuu
    EOR.W #$FFFF
    CLC
    ADC.W #!SPB_Kesto+2
    BPL .hylkaa
    LDX.W #!SPB_Leveys
    JSL TG_Ohi
  .hylkaa:
    LDA.W #$0000
    STA.L SPB_Muuttuu
    STA.L SPB_Laskuri
    JMP .lopuksi

  .suoraan:                                     ; kohta = 9 - ruudut, jotka putoaminen olisi vielä kestänyt
    LDA.W #$0000
    STA.L SPB_Muuttuu
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    SEC
    SBC.L SPB_Y
    BPL +
    LDA.W #$0000
+   XBA
    AND.W #$FF00
    STA.B DP_Temp12                             ; matka lattiaan * 256
    LDX.W #!SPB_Leveys-1                         ; ruutu kerrallaan alas
    LDA.L SPB_YNopeus
    STA.B DP_Temp14
  .putoaa:
    LDA.B DP_Temp12
    SEC
    SBC.B DP_Temp14
    BCC .laskettu
    BEQ .laskettu
    STA.B DP_Temp12
    LDA.B DP_Temp14
    CLC
    ADC.W #$001C                                ; painovoima
    STA.B DP_Temp14
    DEX
    BNE .putoaa
  .laskettu:
    TXA
    STA.L SPB_Kohta
    LDA.W #$0001
    STA.L SPB_Laskuri
    JMP .lopuksi

  .odotetaan:
    INC
    STA.L SPB_Laskuri
    LDA.W SamusXBaseSpeed-1
    AND.W #$FF00
    STA.B DP_Temp12
    LDA.W SamusXBaseSubSpeed+1
    AND.W #$00FF
    ORA.B DP_Temp12
    STA.B DP_Temp12
    JSR .lisavauhti
    CLC
    ADC.B DP_Temp12
    CMP.W #!SPB_Vauhti
    BCS .nopea
    LDA.L SPB_Laskuri
    CMP.W #!SPB_Odotus
    BCS +
    JMP .lopuksi
+   LDA.W #$0000
    STA.L SPB_Laskuri
    LDA.L SPB_Kadotti
    BEQ +
    LDA.W #SPB_PidaHyppy
    BRA ++
+   LDA.L SPB_Lahtoporras
    CMP.W #!SPB_Sininen
    BNE .hidas
    LDA.W #SPB_PidaEteen
    BRA ++
  .hidas:                                       ; tavallinen mockball tai hidas pallo
    LDA.W #SPB_Juokse
++  JSL TG_VirheTeksti
    JMP .lopuksi
  .nopea:
    LDA.W #$0000
    STA.L SPB_Laskuri
    JSR .porras
    CMP.W #!SPB_Sininen
    BNE .hidas
    LDA.L SPB_Kohta
    LDX.W #!SPB_Leveys
    JSL TG_Onnistui
    JMP .lopuksi

  .lisavauhti:
    LDA.W SamusXExtraRunSubSpeed+1
    AND.W #$00FF
    STA.B DP_Temp14
    LDA.W SamusXExtraRunSpeed-1
    AND.W #$FF00
    ORA.B DP_Temp14
    RTS

  .porras:
    LDA.W SamusBoostTimer
    XBA
    AND.W #$00FF
    RTS

  .tahtaaAlas:                                  ; Z = 1, kun A on ilmassa alas tähtäävä asento
    CMP.W #$0017
    BEQ +
    CMP.W #$0018
    BEQ +
    CMP.W #$002D
    BEQ +
    CMP.W #$002E
+   RTS
