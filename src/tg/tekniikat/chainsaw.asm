; tila 640
; Chainsaw Beam: tauolla Charge ja Ice pois, Wave päällä, ja saappaissa vasen + A samalla ruudulla (Spazer + Plasma = $000D).
; Lataamaton laukaus ($000D) poistaa itsensä heti samalla ruudulla (pelin oma $90B8D0 -> Clear_Projectile), jolloin ampumisnappi
; tulittaa pikavauhtia lähietäisyydeltä (Chainsaw Beam) rikkomatta SRAMia tai ennätyksiä.

!CS_Sateet   = $000D            ; Wave + Spazer + Plasma (ilman Chargea ja Icea)

CS_Laukauksia = !TG_TekniikanMuisti+0   ; onnistuneiden Chainsaw-laukausten määrä tällä yrityksellä
CS_Valmis     = !TG_TekniikanMuisti+2   ; 1 = este avattu

TG_chainsaw:
    %TG_Tekniikka(!HiJump, !Charge|!Ice|!Wave|!Spazer, 0, 0, 0, CS_Ruutu, CS_Yritys)
    dw .o1
  .o1: db "PAUSE: CHARGE AND ICE OFF",!N_Rivi,"AT BOOTS PRESS ",!N_Vasen,"A TOGETHER",!N_Rivi,"THEN FIRE CHAINSAW BEAM",0

CS_Yritys:
    LDA.W CollectedBeams
    ORA.W #!Plasma
    STA.W CollectedBeams
    LDA.W #$0000
    STA.L CS_Laukauksia
    STA.L CS_Valmis
    STA.L TGP_Auki
    RTL

CS_Ruutu:
    LDA.L TG_Paluulla
    BNE .loppu
    LDA.L CS_Valmis
    BNE .loppu
    ; Tarkistetaan uusi laukaisu (ShotBinding painettu)
    LDA.B DP_Controller1New
    BIT.W ShotBinding
    BEQ .loppu
    ; Tarkistetaan että ollaan normaalissa pelitilassa eikä tauolla
    LDA.W GameState
    CMP.W #$0008
    BNE .loppu
    ; Tarkistetaan oikeat säteet: Wave + Spazer + Plasma ($000D), Charge ja Ice pois!
    LDA.W EquippedBeams
    AND.W #$100F
    CMP.W #!CS_Sateet
    BEQ .chainsaw
    BIT.W #!Charge
    BNE .chargePaalla
    BIT.W #!Ice
    BNE .icePaalla
    BIT.W #!Wave
    BEQ .eiWavea
    LDA.W #CS_T_Saappaat
    JSL TG_VirheTeksti
    RTL
  .chargePaalla:
    LDA.W #CS_T_Charge
    JSL TG_VirheTeksti
    RTL
  .icePaalla:
    LDA.W #CS_T_Ice
    JSL TG_VirheTeksti
    RTL
  .eiWavea:
    LDA.W #CS_T_Wave
    JSL TG_VirheTeksti
    RTL

  .chainsaw:
    ; Aito Chainsaw Beam -laukaus ($000D)! Pelin oma koodi laukaisi ja siivosi sen samalla ruudulla.
    ; 3 nopeaa laukausta (tai 1) avaa esteen -> vaaditaan 3 laukausta jotta pikakonekivääri tuntuu aidolta!
    LDA.L CS_Laukauksia
    INC
    STA.L CS_Laukauksia
    CMP.W #$0003
    BCC .loppu
    LDA.W #$0001
    STA.L CS_Valmis
    STA.L TGP_Auki
    JSL TG_Suoritus
    LDA.W #CS_T_Onnistui
    JSL TG_Palaute
  .loppu:
    RTL

CS_T_Charge:   db "TURN CHARGE OFF",0
CS_T_Ice:      db "TURN ICE OFF",0
CS_T_Wave:     db "TURN WAVE ON",0
CS_T_Saappaat: db "AT BOOTS PRESS ",!N_Vasen,"A TOGETHER",0
CS_T_Onnistui: db "CHAINSAW BEAM",0
