; Shinespark: täydestä juoksusta (Samus välkkyy, SamusBoostCounter = 4) alas lataa, ja hyppynappi suunnan kanssa ampuu Samuksen lentoon.
;
; Lataus kestää 180 ruutua (SpecialSamusPaletteType = 1). Hypyn jälkeen peli odottaa enintään 30 ruutua suuntaa: eteen, ylös tai
; tähtäys ylös (vinoon), hyppynappi yhä pohjassa. Ilman suuntaa lennetään suoraan ylös.

!SS_Ladattu  = $0001            ; SpecialSamusPaletteType
!SS_Laukaisu = $0006

SS_EdTyyppi  = !TG_TekniikanMuisti+0     ; SpecialSamusPaletteType edellisellä ruudulla
SS_EdLiike   = !TG_TekniikanMuisti+2     ; MovementType edellisellä ruudulla

TG_shinespark:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, SS_Ruutu, SS_Yritys)
    dw .o1, .o2, .o3, .o2, .o5
  .o1: db "RUN ",!N_Juoksu," UNTIL YOU FLASH",!N_Rivi,"PRESS ",!N_Alas," TO CHARGE",!N_Rivi,"HOLD ",!N_Hyppy," AND ",!N_Ylos," ",!N_Oikea," OR ",!N_TahtaaYlos,0
  .o2: db "RUN ",!N_Juoksu," UNTIL YOU FLASH",!N_Rivi,"PRESS ",!N_Alas," TO CHARGE",!N_Rivi,"HOLD ",!N_Hyppy," AND ",!N_Ylos," TO GO UP",0
  .o3: db "CHARGE WITH ",!N_Alas,!N_Rivi,"HOLD ",!N_Hyppy," AND ",!N_Oikea," TO GO AHEAD",!N_Rivi,"OR ",!N_Hyppy," AND ",!N_TahtaaYlos," TO GO UPWARD",0
  .o5: db "CHARGE. MOCKBALL THROUGH",!N_Rivi,"THE GAP. GO UP BEFORE",!N_Rivi,"THE CHARGE RUNS OUT",0
SS_Loppui:  db "A CHARGE LASTS 3 SECONDS",0
SS_Aikaisin: db "RUN UNTIL YOU FLASH",0

SS_Yritys:                      ; lähtöviiva poisti latauksen: se ei ole pelaajan virhe
    LDA.W #$0000
    STA.L SS_EdTyyppi
    RTL

SS_Ruutu:
    LDA.L SS_EdTyyppi
    TAY
    LDA.W SpecialSamusPaletteType
    STA.L SS_EdTyyppi
    CMP.W #!SS_Laukaisu
    BNE +
    CPY.W #!SS_Laukaisu
    BEQ .vaihe
    JSL TG_Suoritus
    BRA .vaihe
+   CMP.W #$0000
    BNE .vaihe
    CPY.W #!SS_Ladattu
    BNE .vaihe
    LDA.W #SS_Loppui
    JSL TG_VirheTeksti

  .vaihe:                                       ; kyykkyyn juoksusta, joka oli jo vauhdissa mutta ei täysi
    LDA.L SS_EdLiike
    TAY
    LDA.W MovementType
    AND.W #$00FF
    STA.L SS_EdLiike
    CMP.W #$000F
    BNE .valmis
    CPY.W #$0001
    BNE .valmis
    LDA.B DP_Controller1Input
    BIT.W #$0400
    BEQ .valmis
    LDA.W SpecialSamusPaletteType               ; ladattuna saa kyykistyä
    CMP.W #!SS_Ladattu
    BEQ .valmis
    LDA.W SamusBoostCounter
    AND.W #$00FF
    CMP.W #$0002
    BCC .valmis
    CMP.W #$0004
    BCS .valmis
    LDA.W #SS_Aikaisin
    JSL TG_VirheTeksti
  .valmis:
    RTL
