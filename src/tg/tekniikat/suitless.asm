; tila 896
; Suitless Maridia: eteneminen vedessä ja juoksuhiekassa ilman Gravity Suitia hyppyjen, pommien ja jäädytettyjen vihollisten avulla.
;
; Maridian juoksuhiekka (erikoisilma BTS $80) käyttää pelin omaa koodia pankissa $94/$84: se aktivoituu, kun AreaIndex == 4 (Maridia).
; TG_Lataa nollaa AreaIndexin huoneenvaihdossa, joten SM_Ruutu pitää sen arvossa 4.

SM_Kaynnissa = !TG_TekniikanMuisti+0    ; 1 = lähtöviiva on ylitetty
SM_Hiekassa  = !TG_TekniikanMuisti+2    ; 1 = Samus on käynyt juoksuhiekassa tällä yrityksellä
SM_EdValmis  = !TG_TekniikanMuisti+4    ; 1 = vapaalla tasolla onnistuminen on jo kirjattu
SM_HiekkaNyt = !TG_TekniikanMuisti+6    ; ruutuja juoksuhiekassa peräkkäin (neuvoa varten)
SM_Ripper    = !TG_TekniikanMuisti+8    ; 1 = seisty jäädytetyn Ripperin päällä (taso 4)
SM_Kerrottu  = !TG_TekniikanMuisti+10   ; 1 = pylväästä on jo kerrottu (taso 4)

TG_suitless:
    %TG_Tekniikka(!Varia|!Morph|!Bombs|!HiJump, !Ice, 0, 0, 0, SM_Ruutu, SM_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "QUICKSAND UNDERWATER",!N_Rivi,"JUMP ",!N_Hyppy," QUICKLY TO CROSS",!N_Rivi,"WITHOUT GRAVITY SUIT",0
  .o2: db "TWO QUICKSAND PITS",!N_Rivi,"JUMP AS SOON AS YOU LAND",!N_Rivi,"BEFORE YOU SINK DEEP",0
  .o3: db "SINK INTO THE QUICKSAND",!N_Rivi,"MORPH AND BOMB THE BLOCK",!N_Rivi,"TO ESCAPE UNDER THE WALL",0
  .o4: db "CROSS THE SAND FREEZE THE",!N_Rivi,"RIPPER TO CLIMB THEN BOMB",!N_Rivi,"OUT OF THE SECOND PIT",0

SM_T_Yli:    db "SAND CLEARED",0
SM_T_Uppoa:  db "JUMP FASTER IN QUICKSAND",0
SM_T_Ripper: db "FREEZE THE RIPPER TO CLIMB",0

SM_Yritys:
    LDA.W #$0004
    STA.W AreaIndex
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L SM_Hiekassa
    STA.L SM_EdValmis
    STA.L SM_HiekkaNyt
    STA.L SM_Ripper
    STA.L SM_Kerrottu
    INC
    STA.L SM_Kaynnissa
    RTL

SM_Ruutu:
    LDA.W #$0004                                ; Maridia: pelin oma juoksuhiekka (erikoisilma BTS $80)
    STA.W AreaIndex
    LDA.L SM_Kaynnissa
    BEQ .paluu
    JSR SM_TarkistaRipper
    LDA.W SamusInQuicksand
    BEQ .ei_hiekassa
    LDA.W #$0001
    STA.L SM_Hiekassa
    LDA.L SM_HiekkaNyt
    INC
    STA.L SM_HiekkaNyt
    CMP.W #90
    BNE .tarkista_t4
    JSL TG_TasoX
    CPX.W #4                                    ; tasolla 3 upotaan tahallaan pommitunneliin
    BEQ .tarkista_t4
    CPX.W #6
    BEQ .tarkista_t4
    LDA.W #SM_T_Uppoa
    JSL TG_Palaute
    BRA .tarkista_t4

  .ei_hiekassa:
    LDA.W #$0000
    STA.L SM_HiekkaNyt
    JSL TG_TasoX
    CPX.W #0
    BNE .tarkista_t4
    ; Vapaalla tasolla onnistuu, kun on kuljettu juoksuhiekan yli oikealle tasanteelle (x >= 20*16)
    LDA.L SM_Hiekassa
    BEQ .paluu
    LDA.W SamusXPosition
    CMP.W #20*16
    BCC .paluu
    LDA.W SamusYDirection
    BNE .paluu
    LDA.L SM_EdValmis
    BNE .paluu
    LDA.W #$0001
    STA.L SM_EdValmis
    JSL TG_Suoritus
    LDA.W #SM_T_Yli
    JSL TG_Palaute
  .paluu:
    RTL

  .tarkista_t4:
    JSL TG_TasoX
    CPX.W #6
    BNE .paluu
    LDA.L TGP_Auki
    BNE .paluu
    LDA.L SM_Ripper
    BEQ .neuvo_t4
    LDA.L SM_Hiekassa
    BEQ .paluu
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .neuvo_t4:                                    ; yritys ohittaa seinähypyllä ilman Ripperiä
    LDA.W SamusXPosition
    CMP.W #38*16
    BCC .paluu
    LDA.W SamusYPosition
    CMP.W #16*16
    BCS .paluu
    LDA.L SM_Kerrottu
    BNE .paluu
    LDA.W #$0001
    STA.L SM_Kerrottu
    LDA.W #SM_T_Ripper
    JSL TG_VirheTeksti
    RTL

; Taso 4: tarkistaa seisooko Samus jäädytetyn Ripperin (indeksi 0) päällä.
SM_TarkistaRipper:
    LDA.W Enemy_ID
    BEQ .pois
    LDA.W Enemy_freezeTimer
    BEQ .pois
    LDA.W SamusYDirection
    BNE .pois
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0002
    BCS .pois
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    STA.B DP_Temp18
    LDA.W Enemy_YPosition
    SEC
    SBC.W Enemy_YHitboxRadius
    SEC
    SBC.B DP_Temp18
    CLC
    ADC.W #2
    CMP.W #5
    BCS .pois
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition
    BPL +
    EOR.W #$FFFF
    INC
+   STA.B DP_Temp1C
    LDA.W SamusXRadius
    CLC
    ADC.W Enemy_XHitboxRadius
    CMP.B DP_Temp1C
    BCC .pois
    LDA.W #$0001
    STA.L SM_Ripper
  .pois:
    RTS
