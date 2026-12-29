; tila 1536
; Draygon grapple kill: annetaan Draygonin tarttua Samukseen ja kiinnitytään Grapplella rikottuun seinätykkiin.
;
; Draygonin rikottu tykki antaa sähköiskun, joka tekee Draygoniin 256 vahinkoa joka kahdeksas ruutu (6000 HP = ~238 ruutua)
; ja Samukseen 1 vahinkoa ruudussa (Gravity+Varia 1/4 = ~60, ilman pukuja ~240).
; Pelin 20 sekunnin alkutanssi ohitetaan: lähtöviivan jälkeen Draygon hyökkää suoraan limalla (vuorotellen oikealta ja vasemmalta).
; Pelin oma kuolinnäytös ja Maridian pomolippu jäävät pois: Draygonin kuollessa sähköön hän katoaa ja maali saavutetaan.

!DG_Uusinta     = 75                    ; ruutuja ennen uutta yritystä (vapaa taso tai virhe)
!DG_SahkoMuisti = 6                     ; ruutuja sähköiskun päättymisestä: kuolema samalla ruudulla on yhä sähkökuolema
!DG_VasenX      = $FFB0                 ; pelin omat paluukoordinaatit (InitialDelay.done)
!DG_OikeaX      = $0250
!DG_AlkuY       = $FFB0
!DG_Kiihtyvyys  = $0018

DG_Vaihe        = !TG_TekniikanMuisti   ; 0 = alustus, 1 = odottaa viivaa, 2 = taistelu, 3 = häviää, 4 = poissa, 5 = uusinta
DG_Aika         = !TG_TekniikanMuisti+2 ; ruutuja vaiheen alusta
DG_Sahko        = !TG_TekniikanMuisti+4 ; > 0, kun Grapple on tai oli juuri kiinni rikotussa tykissä
DG_EdEnergia    = !TG_TekniikanMuisti+6 ; taso 3: edellinen energia kuoleman tunnistamiseen
DG_Epaonnistui  = !TG_TekniikanMuisti+8 ; 1 = ei saanut tappaa ampumalla / energia loppui

TG_draygongrapple:
    %TG_Tekniikka(!Varia|!Morph|!Gravity|!HiJump|!Grapple, !Charge, 0, 0, 0, DG_Ruutu, DG_Yritys)
    dw .o1, .o2, .o3, 0
  .o1: db "SELECT GRAPPLE. LET GOOP",!N_Rivi,"HIT YOU, THEN LET DRAYGON",!N_Rivi,"GRAB YOU AND ZAP A TURRET",0
  .o2: db "BREAK A TURRET WITH A",!N_Rivi,"SUPER, THEN GET GRABBED",!N_Rivi,"AND GRAPPLE THE SPARKS",0
  .o3: db "NO GRAVITY SUIT. BREAK A",!N_Rivi,"TURRET, GET GRABBED, AND",!N_Rivi,"FINISH BEFORE YOU RUN OUT",0

DG_EiSahko:   db "KILL WITH GRAPPLE SHOCK",0
DG_EiEnergia: db "OUT OF ENERGY",0

DG_Superit:   dw 0, 5, 5

; Oma HDMA-taulukko MainScreenLayersille: HUDilla vain BG3 ($04), kentällä BG1+BG2+BG3+OBJ ($17) kun Draygon on ruudussa,
; ja ilman BG2:ta ($15) kun hän on piilossa tai ruudun ulkopuolella (pelin oma taulukko jättää BG3:n pois).
DG_MainLayersPalla:
    db $1F, $04
    db $81, $17
    db $00
DG_MainLayersPois:
    db $1F, $04
    db $81, $15
    db $00

DG_Ammukset:
    JSL TG_TasoX
    LDA.W DG_Superit,X
    STA.W SuperMissiles
    BEQ .eiSupereita
    LDY.W MaxSuperMissiles
    STA.W MaxSuperMissiles
    TYA
    BNE .paluu
    PHX
    JSL AddSuperMissilesToHUDTilemap
    PLX
    RTL
  .eiSupereita:
    STA.W MaxSuperMissiles
  .paluu:
    RTL

; Lähtöviiva: Draygon tulee heti ampumaan limaa vasemmalta oikealle.
DG_Yritys:
    JSL DG_Ammukset
    LDA.L DG_Vaihe
    CMP.W #$0001
    BNE .paluu
    LDX.W #$00C0                                ; tuo Draygonin 4 osaa näkyviin
-   LDA.W Enemy_properties,X
    AND.W #$FEFF
    STA.W Enemy_properties,X
    TXA
    SEC
    SBC.W #$0040
    TAX
    BPL -
    LDA.W #Function_DraygonBody_GoopRight_Setup
    STA.W DraygonBody_function
    LDA.W #$0000
    STA.L DG_Sahko
    STA.L DG_Epaonnistui
    LDA.W Energy
    STA.L DG_EdEnergia
    LDA.W #$0002
    JSR DG_Vaiheeseen
  .paluu:
    RTL

DG_Vaiheeseen:
    STA.L DG_Vaihe
    LDA.W #$FFFF                                ; DG_Ruutu kasvattaa DG_Aikaa tämän jälkeen nollaan
    STA.L DG_Aika
    RTS

DG_Ruutu:
    LDA.L DG_Vaihe
    BEQ +
    LDA.W TimeIsFrozenFlag
    BNE .palaa
+   JSR DG_KorjaaHDMA
    LDA.L DG_Vaihe
    ASL
    TAX
    JSR.W (.vaiheet,X)
    LDA.L DG_Aika
    INC
    STA.L DG_Aika
  .palaa:
    RTL
  .vaiheet:
    dw DG_Alustus, DG_Odottaa, DG_Taistelu, DG_Haviaa, DG_Poissa, DG_Uusinta

; Korvaa DraygonMainScreenLayers-HDMA:n taulukon omallamme, jotta BG3-tekstit näkyvät myös tauon jälkeen
; ja BG2 on piilossa, kun Draygon on ruudun ulkopuolella tai poissa.
DG_KorjaaHDMA:
    LDY.W #$000A
-   LDA.W HDMAObject_ChannelBitflags,Y
    BEQ .seuraava
    LDA.W HDMAObject_PreInstructions,Y
    CMP.W #PreInstruction_DraygonMainScreenLayers
    BEQ .loytyi
    LDA.W HDMAObject_TablePointers,Y
    CMP.W #DG_MainLayersPalla
    BEQ .loytyi
    CMP.W #DG_MainLayersPois
    BEQ .loytyi
  .seuraava:
    DEY
    DEY
    BPL -
    RTS
  .loytyi:
    LDA.W #RTL_88DF91
    STA.W HDMAObject_PreInstructions,Y
    LDA.L DG_Vaihe
    CMP.W #$0002
    BNE .pois
    LDA.W Enemy_XPosition
    SEC
    SBC.W Layer1XPosition
    CLC
    ADC.W #$0040
    BMI .pois
    CMP.W #$0180
    BCS .pois
    LDA.W #DG_MainLayersPalla
    LDX.W #$0017
    BRA .aseta
  .pois:
    LDA.W #DG_MainLayersPois
    LDX.W #$0015
  .aseta:
    STA.W HDMAObject_TablePointers,Y
    SEP #$20
    TXA
    STA.B DP_MainScreenLayers
    REP #$20
    LDA.W HDMAObject_ChannelIndicesBanks,Y
    AND.W #$00FF
    TAX
    SEP #$20
    LDA.B #DG_MainLayersPalla>>16
    STA.W $4304,X
    REP #$20
    RTS

DG_Alustus:
    LDA.L DG_Aika
    BEQ +
    JMP .toinen
+   ; Aseta Draygonin taukokoukut (kuten SetupASM_SetPausingCodeForDraygon)
    LDA.W #PauseHook_Draygon>>8&$FF00
    STA.W PauseHook_Pause+1
    LDA.W #PauseHook_Draygon
    STA.W PauseHook_Pause
    LDA.W #UnpauseHook_Draygon>>8&$FF00
    STA.W PauseHook_Unpause+1
    LDA.W #UnpauseHook_Draygon
    STA.W PauseHook_Unpause
    ; Nollaa tykkien rikkoutumisliput edellisestä yrityksestä
    LDA.W #$0000
    STA.L $7E8802
    STA.L $7E8804
    STA.L $7E8806
    STA.L $7E8808
    JSL DG_Ammukset
    ; Alusta Draygonin paluukoordinaatit (normaalisti InitialDelay.done asettaa nämä)
    LDA.W #!DG_VasenX
    STA.L DraygonBody_leftSideResetXPosition
    LDA.W #!DG_OikeaX
    STA.L DraygonBody_rightSideResetXPosition
    LDA.W #!DG_AlkuY
    STA.L DraygonBody_resetYPosition
    LDA.W #!DG_Kiihtyvyys
    STA.L DraygonBody_swoopYAcceleration
    ; Pidä Draygon ja tykit hiljaa ja näkymättöminä ennen lähtöviivaa
    LDA.W #RTS_A58F1D
    STA.W DraygonBody_function
    LDX.W #$00C0
-   LDA.W Enemy_properties,X
    ORA.W #$0100
    STA.W Enemy_properties,X
    TXA
    SEC
    SBC.W #$0040
    TAX
    BPL -
    LDA.L TG_Paluulla                           ; maaliovelta tultaessa hän on jo poissa
    BEQ +
    LDA.W #$0003
    STA.L DG_Vaihe
    JMP DG_Haviaa
+   LDX.W #$0FFE                                ; InitAI_DraygonBody jättää viimeiset 15 laattaa tyhjentämättä
    LDA.W #$0338
-   STA.L EnemyBG2Tilemap,X
    DEX
    DEX
    BPL -
    LDA.W #$0000
    JSL TG_PomonTausta
    RTS
  .toinen:
    LDA.W #$0001
    JSL TG_PomonTausta
    LDA.W #$0001
    STA.L DG_Vaihe
DG_Odottaa:
    LDA.W #RTS_A58F1D
    STA.W DraygonBody_function
    RTS

DG_Taistelu:
    ; Vaihda turhat satunnaiset syöksyt suoraan limahyökkäykseen
    LDA.W DraygonBody_function
    CMP.W #Function_DraygonBody_SwoopRight_Setup
    BNE +
    LDA.W #Function_DraygonBody_GoopRight_Setup
    STA.W DraygonBody_function
    BRA ++
+   CMP.W #Function_DraygonBody_SwoopLeft_Setup
    BNE +
    LDA.W #Function_DraygonBody_GoopLeft_Setup
    STA.W DraygonBody_function
    BRA ++
+   ; Älä anna limojen loppua kesken huoneen (muuten lähtöviivalta oikealle juostessa limat kuluisivat seinän takana)
    CMP.W #Function_DraygonBody_GoopRight_FiringGoops
    BNE +
    LDA.W Enemy_XPosition
    BMI .lataaLima
    CMP.W #$01A0
    BCC .lataaLima
    BRA ++
+   CMP.W #Function_DraygonBody_GoopLeft_FiringGoops
    BNE ++
    LDA.W Enemy_XPosition
    BMI ++
    CMP.W #$0060
    BCC ++
  .lataaLima:
    LDA.W #$0010
    STA.L DraygonBody_goopCounter
++
    ; Seuraa Grapple-sähköiskua
    LDA.W GrappleConnectedFlags
    BIT.W #$0001
    BEQ .eiNyt
    LDA.W #!DG_SahkoMuisti
    STA.L DG_Sahko
    BRA .tarkistaKuolema
  .eiNyt:
    LDA.L DG_Sahko
    BEQ .tarkistaKuolema
    DEC
    STA.L DG_Sahko

  .tarkistaKuolema:
    ; Tarkista kuoliko Draygon
    LDA.W Enemy_health
    BEQ .draygonKuoli
    LDA.W DraygonBody_function
    CMP.W #Function_DraygonBody_DeathSequence_DriftToDeathSpot
    BEQ .draygonKuoli

    ; Taso 3 (ilman Gravitya): tarkista loppuiko Samuksen energia (TG_Energia nostaa sen takaisin MaxEnergyyn tasoilla 1-3)
    JSL TG_TasoX
    CPX.W #2*2
    BNE .paivitaEnergia
    LDA.W Energy
    CMP.W #$0003
    BCC .energiaLoppui
    CMP.L DG_EdEnergia
    BEQ .paivitaEnergia
    BCC .paivitaEnergia
    LDA.L DG_EdEnergia
    CMP.W #60
    BCS .paivitaEnergia
  .energiaLoppui:
    LDA.W #DG_EiEnergia
    JSL TG_VirheTeksti
    LDA.W #$0001
    STA.L DG_Epaonnistui
    LDA.W #GrappleBeamFunction_Dropped
    STA.W GrappleBeam_Function
    STZ.W GrappleConnectedFlags
    JSL ReleaseSamusFromDraygon_external
    LDA.W #$0003
    JMP DG_Vaiheeseen
  .paivitaEnergia:
    LDA.W Energy
    STA.L DG_EdEnergia
    RTS

  .draygonKuoli:
    ; Pysäytä pelin oma kuolinnäytös heti, jotta SRAMMirror_Boss ei koskaan muutu
    LDA.W #RTS_A58F1D
    STA.W DraygonBody_function
    LDA.W #$0001
    STA.W Enemy_health
    LDA.L DG_Sahko
    BNE .voitto
    ; Tapettiin ampumalla ilman sähköiskua (esim. omat varusteet)
    LDA.W #DG_EiSahko
    JSL TG_VirheTeksti
    LDA.W #$0001
    STA.L DG_Epaonnistui
    LDA.W #$0003
    JMP DG_Vaiheeseen
  .voitto:
    JSL TG_TasoX
    BNE .tasoVoitto
    ; Vapaa taso: kasvata putkea. Sekoituksessa TG_Maalissa nousee != 0 -> jää piiloon!
    JSL TG_Suoritus
    BRA .havia
  .tasoVoitto:
    JSL TG_MaaliSaavutettu
  .havia:
    LDA.W #$0003
    JMP DG_Vaiheeseen

; Piilota Draygonin neljä vihollispaikkaa ja tyhjennä kerros 2 kahdessa osassa.
DG_Haviaa:
    LDA.L DG_Aika
    BNE .toinen
    LDA.W #RTS_A58F1D
    STA.W DraygonBody_function
    LDX.W #$00C0
-   LDA.W Enemy_properties,X
    ORA.W #$0700
    STA.W Enemy_properties,X
    TXA
    SEC
    SBC.W #$0040
    TAX
    BPL -
    LDX.W #$0FFE
    LDA.W #$0338
-   STA.L EnemyBG2Tilemap,X
    DEX
    DEX
    BPL -
    LDA.W #$0000
    JSL TG_PomonTausta
    RTS
  .toinen:
    LDA.W #$0001
    JSL TG_PomonTausta
    LDA.L DG_Epaonnistui
    BNE .uudestaan
    JSL TG_TasoX
    BNE .poissa
    LDA.L TG_Maalissa                           ; sekoituksessa vapaa taso on läpäisty -> älä nollaa
    BNE .poissa
  .uudestaan:
    LDA.W #$0005
    JMP DG_Vaiheeseen
  .poissa:
    LDA.W #$0004
    JMP DG_Vaiheeseen

DG_Poissa:
    RTS

DG_Uusinta:
    LDA.L DG_Aika
    CMP.W #!DG_Uusinta
    BCC .paluu
    JSL TG_UusiYritys
  .paluu:
    RTS
