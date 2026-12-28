; Mockball: Samus menee palloksi juuri ennen laskeutumista ja säilyttää juoksun vauhdin.
;
; Lisävauhti (SamusXExtraRunSpeed) säilyy, kun kolme ehtoa täyttyy:
; - alas painetaan ilmassa kahdesti, ja hyppynappi on pohjassa painallusten välissä. Muuten peli alkaa jarruttaa.
; - pallo koskee lattiaan, kun muuttuminen on vielä kesken: se kestää 5 ruutua. Valmis pallo menettää vauhdin laskeutuessaan.
; - eteen on pohjassa, kun muuttuminen loppuu.
; Ikkuna on 9 ruutua: aikaisin painallus on se, jolla pallo ehtii juuri lattiaan, ja viimeinen se, jolla Samus olisi laskeutumassa.

!MB_Leveys   = 9
!MB_Myohaan  = 15
!MB_Kesto    = 5                ; ruutuja, jotka muuttuminen kestää
!MB_Vauhti   = $0400            ; pikseliä ruudussa * 256: tavallinen pallo kulkee enintään 3,25, mockball 5,25
!MB_Odotus   = 16               ; ruutuja laskeutumisesta vauhdin mittaamiseen

MB_EdLiike   = !TG_TekniikanMuisti+0
MB_EdPose    = !TG_TekniikanMuisti+2
MB_Laskuri   = !TG_TekniikanMuisti+6    ; ruutuja laskeutumisesta, 0 = ei odoteta
MB_Kohta     = !TG_TekniikanMuisti+8    ; painalluksen kohta ikkunassa
MB_Y         = !TG_TekniikanMuisti+10   ; jalkojen korkeus painettaessa
MB_YNopeus   = !TG_TekniikanMuisti+12   ; ja putoamisnopeus * 256
MB_Maassa    = !TG_TekniikanMuisti+14   ; ruutuja siitä, kun Samus laskeutui tähdäten alas, 0 = ei
MB_Muuttuu   = !TG_TekniikanMuisti+16   ; ruutuja muuttumisen alusta
MB_Kadotti   = !TG_TekniikanMuisti+18   ; 1 = vauhti katosi jo ilmassa painallusten välissä
MB_EdJalat   = !TG_TekniikanMuisti+4
MB_EdVauhti  = !TG_TekniikanMuisti+20   ; lisävauhti edellisellä ruudulla * 256
MB_Lahtovauhti = !TG_TekniikanMuisti+22 ; ja silloin, kun Samus alkoi muuttua palloksi
MB_EdPorras  = !TG_TekniikanMuisti+24   ; vauhtiporras (SamusBoostCounter) samoin
MB_Lahtoporras = !TG_TekniikanMuisti+26

TG_mockball:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, MB_Ruutu, 0)
    dw .o1, .o2, .o2, .o2, .o5
  .o1: db "RUN ",!N_Juoksu," AND HOLD JUMP ",!N_Hyppy,!N_Rivi,"PRESS ",!N_Alas,!N_Alas," JUST BEFORE",!N_Rivi,"LANDING, THEN HOLD ",!N_Oikea,0
  .o2: db "RUN ",!N_Juoksu," JUMP ",!N_Hyppy," ",!N_Alas,!N_Alas," ",!N_Oikea,!N_Rivi,"A SLOW BALL FALLS",!N_Rivi,"THROUGH THE FLOOR",0
  .o5: db "ROLL THROUGH THE GAP",!N_Rivi,"STAND UP AND WALL JUMP",0
MB_PidaHyppy: db "HOLD ",!N_Hyppy," WHILE PRESSING ",!N_Alas,!N_Alas,0
MB_PidaEteen: db "HOLD FORWARD WHEN YOU LAND",0
MB_Juokse:    db "HOLD ",!N_Juoksu," TO RUN FASTER",0

MB_Ruutu:
    JSL MB_Seuraa
    BEQ .paluu
    DEC
    BNE .katosi
    LDA.L MB_Kohta
    LDX.W #!MB_Leveys
    JSL TG_Onnistui
  .paluu:
    RTL
  .katosi:
    LDA.L MB_EdVauhti
    BNE .hidas
    LDA.L MB_Kadotti
    BEQ +
    LDA.W #MB_PidaHyppy
    BRA ++
+   LDA.L MB_Lahtovauhti                        ; Samus ei juossut tai pysähtyi jo ennen painallusta
    BEQ .hidas
    LDA.W #MB_PidaEteen
    BRA ++
  .hidas:
    LDA.W #MB_Juokse                            ; vauhtia oli liian vähän
++  JSL TG_VirheTeksti
    RTL

; Seuraa muuttumista palloksi ja kertoo itse, jos painallus oli aikaisin tai myöhässä. Myös speedball.asm käyttää tätä.
; Palauttaa A ja Z: 0 = ei uutta, 1 = pallo kulkee kovaa (MB_Kohta = painalluksen kohta), 2 = vauhti katosi, vaikka ajoitus oli oikea.
MB_Seuraa:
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
+   LDA.L MB_EdPose                             ; laskeutui alas tähdäten: seuraava alas on liian myöhässä
    JSR .tahtaaAlas
    BNE +
    LDA.L MB_EdLiike
    CMP.W #$0002
    BEQ ++
    CMP.W #$0006
    BNE +
++  LDA.W #$0000                                ; painallus voi osua jo laskeutumisen ruutuun
    STA.L MB_Maassa
    BRA ++
+   LDA.L MB_Maassa
    BEQ .lopuksi
++  INC
    STA.L MB_Maassa
    CMP.W #!MB_Myohaan
    BCS .unohda
    LDA.B DP_Controller1New
    BIT.W #$0400
    BEQ .lopuksi
    LDA.L MB_Maassa
    CLC
    ADC.W #!MB_Leveys-1
    LDX.W #!MB_Leveys
    JSL TG_Ohi
  .unohda:
    LDA.W #$0000
    STA.L MB_Maassa
    STA.L MB_Laskuri
  .lopuksi:
    JSR .muistiin
    LDA.W #$0000
    RTL

  .muistiin:
    LDA.B DP_Temp1C
    STA.L MB_EdLiike
    LDA.W Pose
    STA.L MB_EdPose
    JSR .lisavauhti
    STA.L MB_EdVauhti
    LDA.W SamusBoostTimer
    XBA
    AND.W #$00FF
    STA.L MB_EdPorras
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    STA.L MB_EdJalat
    LDA.B DP_Temp1C                             ; valmis pallo ilmassa: ruudut muuttumisen alusta
    CMP.W #$0008
    BNE +
    LDA.L MB_Muuttuu
    BEQ +
    INC
    STA.L MB_Muuttuu
+   RTS

  .ilmassa:
    LDA.W #$0000
    STA.L MB_Maassa
    STA.L MB_Laskuri
    LDA.W Pose
    JSR .tahtaaAlas
    BNE .eiKadonnut
    JSR .lisavauhti
    BNE .lopuksi
    LDA.L MB_EdVauhti
    BEQ .lopuksi
    LDA.W #$0001
    STA.L MB_Kadotti
    BRA .lopuksi
  .eiKadonnut:
    LDA.W #$0000
    STA.L MB_Kadotti
    BRA .lopuksi

  .muuttuu:                                     ; painalluksen ruudulla muistiin, missä jalat olivat
    LDA.L MB_EdLiike
    CMP.W #$0002
    BEQ +
    CMP.W #$0006
    BEQ +
    LDA.L MB_Muuttuu
    BNE ++
    JMP .lopuksi
++  INC
    STA.L MB_Muuttuu
    JMP .lopuksi
+   LDA.W #$0001
    STA.L MB_Muuttuu
    LDA.L MB_EdJalat                            ; pallon jalat ovat jo ylempänä
    STA.L MB_Y
    LDA.L MB_EdVauhti
    STA.L MB_Lahtovauhti
    LDA.L MB_EdPorras
    STA.L MB_Lahtoporras
    LDA.W SamusYSpeedCombined                   ; nopeus * 256
    STA.L MB_YNopeus
    JMP .lopuksi

  .pallona:
    LDA.L MB_Laskuri
    BEQ +
    JMP .odotetaan
+   LDA.L MB_Muuttuu
    BNE +
    JMP .lopuksi
+   LDA.L MB_EdLiike
    CMP.W #$000F
    BEQ .suoraan
    CMP.W #$0008
    BEQ .aikaisin
    BRA .hylkaa
  .aikaisin:                                    ; valmis pallo ehti pudota: ruudut muuttumisen lopusta
    LDA.L MB_Muuttuu
    EOR.W #$FFFF
    CLC
    ADC.W #!MB_Kesto+2
    BPL .hylkaa
    LDX.W #!MB_Leveys
    JSL TG_Ohi
  .hylkaa:
    LDA.W #$0000
    STA.L MB_Muuttuu
    STA.L MB_Laskuri
    JMP .lopuksi

  .suoraan:                                     ; kohta = 9 - ruudut, jotka putoaminen olisi vielä kestänyt
    LDA.W #$0000
    STA.L MB_Muuttuu
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    SEC
    SBC.L MB_Y
    BPL +
    LDA.W #$0000
+   XBA
    AND.W #$FF00
    STA.B DP_Temp12                             ; matka lattiaan * 256
    LDX.W #!MB_Leveys-1                         ; ruutu kerrallaan alas
    LDA.L MB_YNopeus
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
    STA.L MB_Kohta
    LDA.W #$0001
    STA.L MB_Laskuri
    JMP .lopuksi

  .odotetaan:
    INC
    STA.L MB_Laskuri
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
    CMP.W #!MB_Vauhti
    LDA.W #$0001
    BCS .tulos
    LDA.L MB_Laskuri
    CMP.W #!MB_Odotus
    BCS +
    JMP .lopuksi
+   LDA.W #$0002
  .tulos:
    PHA
    LDA.W #$0000
    STA.L MB_Laskuri
    JSR .muistiin
    PLA
    RTL

  .lisavauhti:
    LDA.W SamusXExtraRunSubSpeed+1
    AND.W #$00FF
    STA.B DP_Temp14
    LDA.W SamusXExtraRunSpeed-1
    AND.W #$FF00
    ORA.B DP_Temp14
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
