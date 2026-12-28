; tila 576
; Mid-air spark: ladattu Samus hyppää juoksusta ja painaa ilmassa ylös. Spark alkaa siitä kohdasta, ja suunta valitaan
; lähtöasennossa kuten maassa. Paikaltaan hyppynappi laukaisee sparkin jo maassa.

!MS_Ladattu  = $0001            ; SpecialSamusPaletteType
!MS_Laukaisu = $0006

!MS_AukkoYla  = 307             ; tason 3 aukko: Samuksen y, jolla vaakalento mahtuu siihen
!MS_AukkoAla  = 349
!MS_KuiluVasen = 757            ; tason 4 kuilu: Samuksen x, jolla nousu mahtuu siihen
!MS_KuiluOikea = 810

MS_EdTyyppi  = !TG_TekniikanMuisti+0     ; SpecialSamusPaletteType edellisellä ruudulla
MS_Ilmassa   = !TG_TekniikanMuisti+2     ; ruutuja ilmassa ennen tätä ruutua

TG_midairspark:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, MS_Ruutu, MS_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "CHARGE A SPARK, THEN RUN",!N_Rivi,"AND SPIN JUMP ",!N_Hyppy,!N_Rivi,"PRESS ",!N_Ylos," IN THE AIR",0
  .o2: db "SPARK IN THE AIR",!N_Rivi,"TO OPEN THE PILLAR",0
  .o3: db "PRESS ",!N_Ylos," AT THE RIGHT HEIGHT",!N_Rivi,"THEN HOLD ",!N_Hyppy," AND ",!N_Oikea,!N_Rivi,"TO FLY INTO THE GAP",0
  .o4: db "CHARGE NEAR THE LAVA",!N_Rivi,"PRESS ",!N_Ylos," UNDER THE SHAFT",!N_Rivi,"AND HOLD ",!N_Hyppy," TO GO UP",0

MS_Yritys:
    LDA.W #$0000
    STA.L MS_EdTyyppi
    STA.L MS_Ilmassa
    STA.L TGP_Auki
    RTL

MS_Ruutu:
    LDA.L MS_EdTyyppi
    TAY
    LDA.W SpecialSamusPaletteType
    STA.L MS_EdTyyppi
    CMP.W #!MS_Laukaisu
    BNE .loppuiko
    CPY.W #!MS_Laukaisu
    BEQ .valmis
    LDA.L MS_Ilmassa
    CMP.W #$0002                                ; paikaltaan hyppynappi on yhden ruudun hyppy ennen laukaisua
    BCS .ilmasta
    LDA.W #MS_T_Maasta
    BRA .virhe
  .ilmasta:
    JSL TG_TasoX
    CPX.W #2*2
    BCC .kelpaa
    BNE .kuilu
    LDY.W #MS_T_Korkealla
    LDA.W SamusYPosition
    CMP.W #!MS_AukkoYla
    BCC .vaarasta
    LDY.W #MS_T_Matalalla
    CMP.W #!MS_AukkoAla+1
    BCS .vaarasta
    BRA .kelpaa
  .kuilu:
    LDY.W #MS_T_Kuilu
    LDA.W SamusXPosition
    CMP.W #!MS_KuiluVasen
    BCC .vaarasta
    CMP.W #!MS_KuiluOikea+1
    BCS .vaarasta
  .kelpaa:
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
    BRA .valmis
  .vaarasta:
    TYA
    BRA .virhe
  .loppuiko:
    CMP.W #$0000
    BNE .valmis
    CPY.W #!MS_Ladattu
    BNE .valmis
    LDA.W #MS_T_Loppui
  .virhe:
    JSL TG_VirheTeksti
  .valmis:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0002                                ; hyppy, voltti tai putoaminen
    BEQ .lisaa
    CMP.W #$0003
    BEQ .lisaa
    CMP.W #$0006
    BEQ .lisaa
    LDA.W #$FFFF
    BRA +
  .lisaa:
    LDA.L MS_Ilmassa
+   INC
    STA.L MS_Ilmassa
    RTL

MS_T_Maasta: db "RUN BEFORE YOU JUMP",0
MS_T_Korkealla: db "TOO HIGH FOR THE GAP",0
MS_T_Matalalla: db "TOO LOW FOR THE GAP",0
MS_T_Kuilu:  db "NOT UNDER THE SHAFT",0
MS_T_Loppui: db "THE CHARGE RAN OUT",0
