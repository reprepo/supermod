; tila 640
; Spacetime beam: kaikki säteet paitsi Wave päällä (Charge + Ice + Spazer + Plasma = $100E, tai ilman Chargea $000E).
; Varustesivulla Wave kytketään pois, ja saappaiden kohdalla painetaan Vasen + A samalla ruudulla, jolloin Plasma
; menee päälle Spazerin rinnalle. Sitten ammutaan lataamaton laukaus vasemmalle.
; Lataamaton Spacetime-laukaus on sallittu tg/sateet.asm:ssä eikä sotke SRAMia tai ennätyksiä.

!ST_Kaikki     = !Charge|!Wave|!Ice|!Spazer|!Plasma
!ST_AlkuSateet = !Charge|!Wave|!Ice|!Spazer
!ST_Spacetime  = !Ice|!Spazer|!Plasma           ; $000E: Ice + Spazer + Plasma ilman Wavea
!ST_Vasemmalle = $0007                          ; SamusProjectile_Directions

ST_Annettu = !TG_TekniikanMuisti+0              ; 1 = alkusäteet (ilman Plasmaa) on asetettu
ST_Tehty   = !TG_TekniikanMuisti+2              ; 1 = Spacetime Beam ammuttu tällä yrityksellä
ST_EdAmmus = !TG_TekniikanMuisti+4              ; SamusProjectile_Types,0 edellisellä ruudulla

TG_spacetime:
    %TG_Tekniikka(!HiJump, !ST_Kaikki, 0, 0, 0, ST_Ruutu, ST_Yritys)
    dw .o1
  .o1: db "PAUSE: TURN WAVE OFF",!N_Rivi,"AT BOOTS PRESS ",!N_Vasen,"A TOGETHER",!N_Rivi,"THEN SHOOT LEFT UNCHARGED",0

ST_Yritys:
    JSL TG_PoistaSateet
    LDA.W #$0000
    STA.L ST_Tehty
    STA.L ST_EdAmmus
    STA.L TGP_Auki
    JSR ST_AlkuSateet
    RTL

ST_AlkuSateet:
    JSL TG_OmatKaytossa
    BNE .paluu
    LDA.W #!ST_AlkuSateet
    STA.W EquippedBeams
    JSL Load_Beam_Palette_External
  .paluu:
    RTS

ST_Ruutu:
    LDA.L ST_Annettu
    BNE +
    INC
    STA.L ST_Annettu
    JSR ST_AlkuSateet
+   LDA.L TG_Kesken
    BEQ .paluu
    LDA.L ST_Tehty
    BNE .paluu
    ; Tarkistetaan uudet ammukset (indeksit 0..8)
    LDX.W #$0008
  .etsi:
    LDA.W SamusProjectile_Types,X
    BEQ .seuraava
    AND.W #$801F
    CMP.W #$800E                                ; lataamaton Spacetime ($800E / $900E, ei Wavea, ei ladattu bitti 4)
    BEQ .onSpacetime
  .seuraava:
    DEX
    DEX
    BPL .etsi
    ; Jos uusi tavallinen laukaus lähti, annetaan tarkka neuvo
    LDA.W SamusProjectile_Types
    BEQ .tallenna
    CMP.L ST_EdAmmus
    BEQ .tallenna
    JSR ST_Neuvo
  .tallenna:
    LDA.W SamusProjectile_Types
    STA.L ST_EdAmmus
  .paluu:
    RTL

  .onSpacetime:
    LDA.W SamusProjectile_Directions,X
    AND.W #$000F
    CMP.W #!ST_Vasemmalle
    BNE .vaaraSuunta
    JSL TG_PoistaSateet                         ; aito Spacetime-ammus ylikirjoittaisi huoneen muistia lennettyään
    LDA.W #$0001
    STA.L ST_Tehty
    STA.L TGP_Auki
    JSL TG_Suoritus
    LDA.W #ST_T_Onnistui
    JSL TG_Palaute
    RTL

  .vaaraSuunta:
    JSL TG_PoistaSateet
    LDA.W #ST_T_Vasen
    JSL TG_VirheTeksti
    RTL

ST_Neuvo:
    LDA.W EquippedBeams
    BIT.W #!Wave
    BNE .wavePois
    AND.W #!ST_Spacetime
    CMP.W #!ST_Spacetime
    BNE .saappaat
    LDA.W SamusProjectile_Types
    BIT.W #$0010                                ; ladattu laukaus
    BNE .lataamaton
    RTS
  .wavePois:
    LDA.W #ST_T_Wave
    JSL TG_VirheTeksti
    RTS
  .saappaat:
    LDA.W #ST_T_Saappaat
    JSL TG_VirheTeksti
    RTS
  .lataamaton:
    LDA.W #ST_T_Lataamaton
    JSL TG_VirheTeksti
    RTS

ST_T_Wave:       db "TURN OFF WAVE BEAM",0
ST_T_Saappaat:   db "PAUSE: BOOTS ",!N_Vasen,"A TOGETHER",0
ST_T_Lataamaton: db "SHOOT UNCHARGED",0
ST_T_Vasen:      db "SHOOT STRAIGHT LEFT",0
ST_T_Onnistui:   db "SPACETIME BEAM",0
