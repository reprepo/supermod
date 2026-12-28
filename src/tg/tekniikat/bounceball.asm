; tila 640
; Bounce ball: Samus juoksee, hyppää ja menee palloksi ilmassa hyppynappi pohjassa. Juoksuvauhti säilyy, ja pallo pomppaa vedessä
; noin 14 laattaa eteenpäin. Jaloin vesi vie vauhdin heti.
;
; Pallo pomppaa, kun se putoaa vähintään 3 pikseliä ruudussa (MorphBallBounceState 0 -> 1).

BP_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
BP_EdPomppu  = !TG_TekniikanMuisti+2     ; MorphBallBounceState edellisellä ruudulla
BP_EdLiike   = !TG_TekniikanMuisti+4     ; MovementType edellisellä ruudulla
BP_Allas     = !TG_TekniikanMuisti+6     ; tehdyt altaat * 2
BP_Vauhti    = !TG_TekniikanMuisti+8     ; juoksunapin lisävauhti ensimmäisessä pompussa
BP_Juoksu    = !TG_TekniikanMuisti+12    ; juoksunapin lisävauhti viimeksi maassa
BP_EdIsku    = !TG_TekniikanMuisti+10    ; SamusInvincibilityTimer edellisellä ruudulla

TG_bounceball:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, BP_Ruutu, BP_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "RUN ",!N_Juoksu,", JUMP AND HOLD ",!N_Hyppy,!N_Rivi,"PRESS ",!N_Alas,!N_Alas," IN THE AIR",!N_Rivi,"AND BOUNCE IN THE WATER",0
  .o2: db "BOUNCE AT FULL SPEED",!N_Rivi,"TO OPEN THE PILLAR",0
  .o3: db "LAND ON THE LIGHT STONES",!N_Rivi,"AND BOUNCE OVER THE SPIKES",0
  .o4: db "TWO POOLS",!N_Rivi,"BOUNCE IN BOTH OF THEM",0

; Altaiden vasemmat reunat pikseleinä, 0 = kaikki tehty
BP_Altaat:  dw 0, .yksi, .piikit, .kaksi
  .yksi:  dw 1, 0
  .piikit: dw 864, 0                           ; piikkien vasen reuna: osumaton pomppu sen takana kelpaa
  .kaksi: dw 1, 1360, 0

BP_Yritys:
    LDA.W #$0000
    STA.L BP_Allas
    STA.L TGP_Auki
    INC
    STA.L BP_Kaynnissa
    RTL

BP_Ruutu:
    LDA.L BP_Kaynnissa
    BNE +
    RTL
+   LDA.W LiquidPhysicsType
    BNE +
    JMP .muista
+
    LDA.W SamusInvincibilityTimer
    BEQ .ehja
    LDA.L BP_EdIsku
    BEQ +
    JMP .muista
+   LDA.W #BP_T_Piikki
    BRA .virhe
  .ehja:
    LDA.W MorphBallBounceState
    BNE +
    JMP .maassa
+
    CMP.L BP_EdPomppu
    BEQ .muista
    CMP.W #$0001
    BNE .toinen
    LDA.W SamusXExtraRunSpeed
    STA.L BP_Vauhti
    BEQ .hidas
    JSL TG_TasoX
    CPX.W #2*2
    BNE .laske
    BRA .muista
  .toinen:                                      ; piikkitasolla lasketaan toinen pomppu, joka osuu piikkien taakse
    LDA.L BP_Vauhti
    BEQ .muista
    JSL TG_TasoX
    CPX.W #2*2
    BNE .muista
  .laske:
    CPX.W #0*2                                  ; vapaalla tasolla pomppuja saa tehdä loputtomasti
    BEQ .kelpaa
    LDA.W BP_Altaat,X
    CLC
    ADC.L BP_Allas
    TAX
    LDA.W $0000,X
    BEQ .muista
    CMP.W SamusXPosition
    BCS .muista
    LDA.L BP_Allas
    INC #2
    STA.L BP_Allas
    LDA.W $0002,X
    BNE .kelpaa
    LDA.W #$0001
    STA.L TGP_Auki
  .kelpaa:
    JSL TG_Suoritus
    BRA .muista
  .hidas:
    LDA.L BP_Juoksu
    BEQ +
    LDA.W #BP_T_Hidas
    BRA .virhe
+   LDA.W #BP_T_Juokse
  .virhe:
    JSL TG_VirheTeksti
  .muista:
    LDA.W SamusInvincibilityTimer
    STA.L BP_EdIsku
    LDA.W MorphBallBounceState
    STA.L BP_EdPomppu
    LDA.W MovementType
    AND.W #$00FF
    STA.L BP_EdLiike
    CMP.W #$0002                                ; 0 ja 1 = seisoo tai juoksee
    BCS +
    LDA.W SamusXExtraRunSpeed
    STA.L BP_Juoksu
+   RTL

  .maassa:                                      ; pallo pohjaan ilman pomppua: se tehtiin liian myöhään
    LDA.L BP_EdPomppu
    BNE .muista
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0004
    BNE .muista
    LDA.L BP_EdLiike
    CMP.W #$0008
    BEQ +
    CMP.W #$000F
    BNE .muista
+   LDA.L TGP_Auki
    BNE .muista
    LDA.W #BP_T_Myohaan
    JMP .virhe

BP_T_Hidas:   db "HOLD JUMP AS YOU MORPH",0
BP_T_Juokse:  db "RUN LONGER BEFORE YOU JUMP",0
BP_T_Myohaan: db "MORPH EARLIER",0
BP_T_Piikki:  db "LAND ON THE LIGHT STONES",0
