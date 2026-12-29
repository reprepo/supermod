; tila 1024
; G-Mode (God Mode / Grey Mode): kun automaattinen varatankki laukeaa X-Rayn ollessa päällä (GameState $1B) ja pelaaja
; irrottaa X-Ray-napin täsmälleen 3 ruudun ikkunassa juuri ennen täytön loppua, GameState palaa 8:aan tilassa
; TimeIsFrozenFlag = 0, PLM_Flag = 0. Vihollisen (Ripper) osuma vapauttaa Samuksen liikkumaan vapaasti PLM_Flag = 0 -tilassa,
; jolloin murtuvat palikat (murtuva) eivät murru ollenkaan (Spawn_PLM_to_CurrentBlockIndex poistuu heti kun PLM_Flag = 0).

!GM_KynnysX = 10*16             ; kynnysviivan sijainti pikseleinä
!GM_Vara    = 30                ; automaattisen varatankin energia (30 ruutua -> 3 ruudun ikkuna lopussa)
!GM_KuoppaY = 12*16+4           ; jos Samus putoaa murtuvan sillan läpi (y >= 196), palautus yrityksen alkuun

GM_Tila      = !TG_TekniikanMuisti+0    ; 0=odottaa, 1=1B käynnissä, 2=G-Mode jäässä, 3=vapaa G-Mode, 4=ei X-Rayta
GM_1B_Cnt    = !TG_TekniikanMuisti+2    ; ruutuja GameState $1B:ssä
GM_Irrotus   = !TG_TekniikanMuisti+4    ; GM_1B_Cnt arvo jolla X-Ray-nappi irrotettiin (0 = ei vielä)
GM_OikeaRaja = !TG_TekniikanMuisti+6    ; huoneen oikea turvaraja PLM-palautukselle
GM_Odotus    = !TG_TekniikanMuisti+8    ; ruutuja kynnyksellä ilman X-Rayta

TG_gmode:
    %TG_Tekniikka(!XRay|!HiJump, 0, 0, 0, 0, GM_Ruutu, GM_Yritys)
    dw .o1, .o2, .o3
  .o1: db "HOLD ",!N_Juoksu," AT LINE, RELEASE",!N_Rivi,"JUST BEFORE REFILL ENDS",!N_Rivi,"LET RIPPER HIT TO MOVE FREE",0
  .o2: db "ACTIVATE G-MODE AT THE LINE",!N_Rivi,"LET RIPPER FREE YOU, THEN",!N_Rivi,"RUN OVER CRUMBLE BLOCKS",0
  .o3: db "ACTIVATE G-MODE AND CROSS",!N_Rivi,"BOTH CRUMBLE BRIDGES",!N_Rivi,"WHILE PLMS ARE DISABLED",0

GM_PalautaPLM:
    JSL Enable_PLMs
    JSL Enable_Enemy_Projectiles
    JSL Enable_AnimatedTilesObjects
    JSL Enable_PaletteFXObjects
    RTS

GM_AlustaVara:
    LDA.W #100
    STA.W MaxReserveEnergy
    LDA.W #!GM_Vara
    STA.W ReserveEnergy
    LDA.W #$0001                                ; AUTO
    STA.W ReserveTankMode
    LDA.W #$0005                                ; X-Ray valittuna
    STA.W SelectedHUDItem
    LDA.W #99
    STA.W Energy
    RTS

GM_Yritys:
    JSR GM_PalautaPLM
    JSR GM_AlustaVara
    LDA.W #$0000
    STA.L GM_Tila
    STA.L GM_1B_Cnt
    STA.L GM_Irrotus
    STA.L GM_Odotus
    ; Lasketaan oikean oven turvaraja: RoomWidthBlocks * 16 - 48
    LDA.W RoomWidthBlocks
    ASL
    ASL
    ASL
    ASL
    SEC
    SBC.W #3*16
    STA.L GM_OikeaRaja
    RTL

GM_SiirraTaakse:
    LDA.W #!GM_KynnysX-24
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    STZ.W SamusXBaseSpeed
    STZ.W SamusXExtraRunSpeed
    LDA.W #$0000
    STA.L GM_Tila
    STA.L GM_Odotus
    RTS

GM_Ruutu:
    ; Turvallisuus: palautetaan PLM:t aina maalissa, siirtymässä tai ovien lähellä
    LDA.L TG_Maalissa
    ORA.L TG_Siirto
    BNE .turva
    LDA.W SamusXPosition
    CMP.W #3*16
    BCC .turva
    CMP.L GM_OikeaRaja
    BCC +
  .turva:
    LDA.W PLM_Flag
    BNE +
    LDA.W TimeIsFrozenFlag
    BNE +
    JSR GM_PalautaPLM
+   LDA.L TG_Paluulla
    BEQ +
    RTL
+   ; Jos Samus tippui murtuvan sillan läpi piikkikuoppaan (tasot 2-3), palautetaan kynnyksen eteen
    LDA.W SamusYPosition
    CMP.W #!GM_KuoppaY
    BCC +
    JSR GM_PalautaPLM
    JSR GM_AlustaVara
    LDA.W #8*16
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    LDA.W #10*16-21
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    STZ.W SamusXBaseSpeed
    STZ.W SamusYSpeed
    LDA.W #$0000
    STA.L GM_Tila
    LDA.W #GM_T_Murtui
    JSL TG_VirheTeksti
    RTL
+   LDA.L GM_Tila
    BEQ .odottaa
    CMP.W #$0001
    BNE +
    JMP.W .taytto
+   CMP.W #$0002
    BNE +
    JMP.W .odotaOsumaa
+   CMP.W #$0003
    BNE +
    JMP.W .vapaaGmode
+   JMP.W .eiXrayta

  .odottaa:
    LDA.W SamusXPosition
    CMP.W #!GM_KynnysX
    BCS +
    LDA.W #$0000
    STA.L GM_Odotus
    RTL
+   LDA.W SamusYSpeed
    BNE .loppu
    LDA.W Pose
    CMP.W #$00D5
    BEQ .laukaise
    CMP.W #$00D6
    BEQ .laukaise
    CMP.W #$00D9
    BEQ .laukaise
    CMP.W #$00DA
    BEQ .laukaise
    LDA.W MovementType
    AND.W #$00FF
    BEQ .odotaXray
    CMP.W #$0005
    BNE .loppu
  .odotaXray:
    LDA.L GM_Odotus
    INC
    STA.L GM_Odotus
    CMP.W #20
    BCC .loppu
  .laukaise:
    LDA.W #!GM_Vara
    STA.W ReserveEnergy
    LDA.W #$0001
    STA.W ReserveTankMode
    STZ.W Energy
    LDA.W #$0000
    STA.L GM_1B_Cnt
    STA.L GM_Irrotus
    LDA.W PLM_Flag
    BNE .ilmanXrayta
    LDA.W #$0001
    STA.L GM_Tila
    RTL
  .ilmanXrayta:
    LDA.W #$0004
    STA.L GM_Tila
  .loppu:
    RTL

  .taytto:
    LDA.W GameState
    CMP.W #$001B
    BNE .tayttoLoppui
    LDA.L GM_1B_Cnt
    INC
    STA.L GM_1B_Cnt
    LDA.L GM_Irrotus
    BNE .loppu
    LDA.B DP_Controller1Input
    BIT.W DashBinding
    BNE .loppu
    LDA.L GM_1B_Cnt
    STA.L GM_Irrotus
    RTL

  .tayttoLoppui:
    CMP.W #$0008
    BNE .loppu
    LDA.W TimeIsFrozenFlag
    BNE .myohassa
    LDA.W PLM_Flag
    BNE .aikaisin
    ; G-MODE ONNISTUI! (GameState=8, TimeIsFrozenFlag=0, PLM_Flag=0)
    LDA.L GM_1B_Cnt
    SEC
    SBC.W #$0003                                ; 3 ruudun ikkunan alku
    STA.B DP_Temp12
    LDA.L GM_Irrotus
    SEC
    SBC.B DP_Temp12
    BPL +
    LDA.W #$0000
+   CMP.W #$0003
    BCC +
    LDA.W #$0002
+   LDX.W #$0003
    JSL TG_Ajoitus
    JSL TG_Suoritus
    LDA.W #GM_T_Onnistui
    JSL TG_Palaute
    LDA.W #$0002
    STA.L GM_Tila
    RTL

  .myohassa:
    LDA.W #$0001
    LDX.W #$0003
    JSL TG_Ohi
    JSR GM_AlustaVara
    JSR GM_SiirraTaakse
    RTL

  .aikaisin:
    LDA.L GM_1B_Cnt
    SEC
    SBC.W #$0003
    STA.B DP_Temp12
    LDA.L GM_Irrotus
    SEC
    SBC.B DP_Temp12
    BMI +
    LDA.W #$FFFF
+   LDX.W #$0003
    JSL TG_Ohi
    JSR GM_AlustaVara
    JSR GM_SiirraTaakse
    RTL

  .odotaOsumaa:
    ; Kun Ripper osuu Samukseen, MovementHandler palautuu $A337:ksi samalla kun PLM_Flag pysyy 0:ssa!
    LDA.W MovementHandler
    CMP.W #$A337
    BNE .loppu2
    LDA.W #$0003
    STA.L GM_Tila
    LDA.W #GM_T_Vapaa
    JSL TG_Palaute
  .loppu2:
    RTL

  .vapaaGmode:
    ; Vapaalla tasolla voi kävellä takaisin lähtöviivan vasemmalle puolelle uuteen yritykseen
    LDA.W SamusXPosition
    CMP.W #!GM_KynnysX-32
    BCS .loppu2
    JSR GM_PalautaPLM
    JSR GM_AlustaVara
    LDA.W #$0000
    STA.L GM_Tila
    RTL

  .eiXrayta:
    LDA.W GameState
    CMP.W #$0008
    BNE .loppu2
    LDA.W #GM_T_PidXray
    JSL TG_VirheTeksti
    JSR GM_AlustaVara
    JSR GM_SiirraTaakse
    RTL

GM_T_PidXray:  db "HOLD X-RAY AT THE LINE",0
GM_T_Murtui:   db "ACTIVATE G-MODE FIRST",0
GM_T_Onnistui: db "G-MODE",0
GM_T_Vapaa:    db "MOBILE G-MODE",0
