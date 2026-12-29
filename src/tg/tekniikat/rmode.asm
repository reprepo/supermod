; tila 1024
; R-Mode (Reserve Mode): kun automaattinen varatankki (ReserveTankMode = AUTO) laukeaa X-Rayn ollessa päällä ja pelaaja
; pitää X-Rayn pohjassa koko täytön yli (GameState $1B -> 8), peli jää tilaan TimeIsFrozenFlag = 1, PLM_Flag = 0, Pose = $D5/$D9
; (aito R-Mode). Tasolla 3 pelaaja aktivoi R-Moden kyykyssä ja tekee R-Mode-käännöksen (käännös + X-Ray irti).

!RM_KynnysX = 10*16             ; kynnysviivan sijainti pikseleinä
!RM_Vara    = 30                ; automaattisen varatankin energia (30 ruudun täyttö)

RM_Tila     = !TG_TekniikanMuisti+0     ; 0=odottaa kynnystä, 1=1B käynnissä, 2=R-Mode aktiivinen, 3=valmis, 4=ei X-Rayta
RM_Kyykky   = !TG_TekniikanMuisti+2     ; 1=aktivoitiin kyykyssä (taso 3)
RM_Kaanto   = !TG_TekniikanMuisti+4     ; 1=kääntönappi painettu R-Modessa (taso 3)
RM_Odotus   = !TG_TekniikanMuisti+6     ; ruutuja kynnyksellä ilman X-Rayta (antaa ajan kyykistyä tasolla 3)

TG_rmode:
    %TG_Tekniikka(!XRay|!HiJump, 0, 0, 0, 0, RM_Ruutu, RM_Yritys)
    dw .o1, .o2, .o3
  .o1: db "HOLD ",!N_Juoksu," AT THE LINE AS",!N_Rivi,"RESERVE REFILLS AND KEEP",!N_Rivi,"HOLDING PAST THE REFILL",0
  .o2: db "ACTIVATE R-MODE AT THE LINE",!N_Rivi,"HOLD ",!N_Juoksu," PAST RESERVE REFILL",!N_Rivi,"TO OPEN THE BARRIER",0
  .o3: db "CROUCH AND HOLD ",!N_Juoksu," AT LINE",!N_Rivi,"KEEP HOLDING PAST REFILL",!N_Rivi,"THEN TURN AS YOU LET GO",0

RM_PalautaPLM:
    JSL Enable_PLMs
    JSL Enable_Enemy_Projectiles
    JSL Enable_AnimatedTilesObjects
    JSL Enable_PaletteFXObjects
    RTS

RM_AlustaVara:
    LDA.W #100
    STA.W MaxReserveEnergy
    LDA.W #!RM_Vara
    STA.W ReserveEnergy
    LDA.W #$0001                                ; AUTO
    STA.W ReserveTankMode
    LDA.W #$0005                                ; X-Ray valittuna
    STA.W SelectedHUDItem
    LDA.W #99
    STA.W Energy
    RTS

RM_Yritys:
    JSR RM_PalautaPLM
    JSR RM_AlustaVara
    LDA.W #$0000
    STA.L RM_Tila
    STA.L RM_Kyykky
    STA.L RM_Kaanto
    STA.L RM_Odotus
    STA.L TGP_Auki
    RTL

RM_SiirraTaakse:
    LDA.W #!RM_KynnysX-24
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    STZ.W SamusXBaseSpeed
    STZ.W SamusXExtraRunSpeed
    LDA.W #$0000
    STA.L RM_Tila
    STA.L RM_Kyykky
    STA.L RM_Kaanto
    STA.L RM_Odotus
    RTS

RM_Ruutu:
    ; Turvallisuus: jos maalissa tai huoneesta poistutaan, palautetaan PLM:t
    LDA.L TG_Maalissa
    ORA.L TG_Siirto
    BNE .turva
    LDA.W SamusXPosition
    CMP.W #3*16
    BCS +
  .turva:
    LDA.W PLM_Flag
    BNE +
    LDA.W TimeIsFrozenFlag
    BNE +
    JSR RM_PalautaPLM
+   LDA.L TG_Paluulla
    BEQ +
    RTL
+   LDA.L RM_Tila
    BEQ .odottaa
    CMP.W #$0001
    BNE +
    JMP.W .taytto
+   CMP.W #$0002
    BNE +
    JMP.W .rmodeAktiivinen
+   CMP.W #$0004
    BNE +
    JMP.W .eiXrayta
+   ; RM_Tila == 3 (valmis): vapaalla tasolla voi palata vasemmalle uuteen yritykseen
    LDA.W SamusXPosition
    CMP.W #!RM_KynnysX-32
    BCS .loppu
    JSR RM_AlustaVara
    LDA.W #$0000
    STA.L RM_Tila
    STA.L RM_Kyykky
    STA.L RM_Kaanto
  .loppu:
    RTL

  .odottaa:
    LDA.W SamusXPosition
    CMP.W #!RM_KynnysX
    BCS +
    LDA.W #$0000
    STA.L RM_Odotus
    RTL
+   LDA.W SamusYSpeed
    BNE .loppu
    ; Tasolla 3 (TG_Taso == 2) kynnys laukeaa heti kyykky-X-Rayssa (D9/DA); pelkkä kyykky odottaa 25 ruutua
    JSL TG_TasoX
    CPX.W #$0004
    BEQ .tarkistaKyykky
    LDA.W Pose
    CMP.W #$00D5
    BEQ .laukaise
    CMP.W #$00D6
    BEQ .laukaise
  .tarkistaKyykky:
    LDA.W Pose
    CMP.W #$00D9
    BEQ .laukaiseKyykky
    CMP.W #$00DA
    BEQ .laukaiseKyykky
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0005                                ; kyykky
    BEQ .odotaIlmanXrayta
    JSL TG_TasoX
    CPX.W #$0004
    BEQ .loppu
    LDA.W MovementType
    AND.W #$00FF
    BNE .loppu                                  ; 0 = seisoo paikallaan
  .odotaIlmanXrayta:
    LDA.L RM_Odotus
    INC
    STA.L RM_Odotus
    CMP.W #20
    BCC .loppu
    BRA .laukaise
  .laukaiseKyykky:
    LDA.W #$0001
    STA.L RM_Kyykky
  .laukaise:
    ; Varmistetaan että varatankki on AUTO ja täynnä, ja pudotetaan energia 0:aan (kuten ovikynnykseltä)
    LDA.W #!RM_Vara
    STA.W ReserveEnergy
    LDA.W #$0001
    STA.W ReserveTankMode
    STZ.W Energy
    LDA.W PLM_Flag
    BNE .ilmanXrayta
    LDA.W #$0001
    STA.L RM_Tila
    RTL
  .ilmanXrayta:
    LDA.W #$0004
    STA.L RM_Tila
    RTL

  .taytto:
    ; Odotetaan kunnes GameState $1B päättyy ja palaa 8:aan
    LDA.W GameState
    CMP.W #$0008
    BEQ +
    RTL
+   LDA.W TimeIsFrozenFlag
    BEQ .irrottiAikaisin
    LDA.W PLM_Flag
    BNE .irrottiAikaisin
    ; R-Mode on aktiivinen! (GameState=8, TimeIsFrozenFlag=1, PLM_Flag=0)
    JSL TG_TasoX
    CPX.W #$0004
    BEQ .taso3OdotaKaanto
    LDA.W #$0003
    STA.L RM_Tila
    JSL TG_Suoritus
    LDA.W #RM_T_Onnistui
    JSL TG_Palaute
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .taso3OdotaKaanto:
    LDA.W #$0002
    STA.L RM_Tila
    LDA.W #$0000
    STA.L RM_Kaanto
    LDA.W #RM_T_Onnistui
    JSL TG_Palaute
    RTL

  .irrottiAikaisin:
    ; Jos meni G-Modeen (TF=0, PLM=0), vapautetaan Samus jottei jää jumiin
    LDA.W PLM_Flag
    BNE +
    JSR RM_PalautaPLM
    LDA.W #$0001
    STA.W Pose
    STA.W PreviousPose
    LDA.W #$A337
    STA.W MovementHandler
    LDA.W #SamusPoseInputHandler_Normal
    STA.W PoseInputHandler
+   LDA.W #RM_T_Pida
    JSL TG_VirheTeksti
    JSR RM_AlustaVara
    JSR RM_SiirraTaakse
    RTL

  .eiXrayta:
    LDA.W GameState
    CMP.W #$0008
    BNE .loppu2
    LDA.W #RM_T_PidXray
    JSL TG_VirheTeksti
    JSR RM_AlustaVara
    JSR RM_SiirraTaakse
  .loppu2:
    RTL

  .rmodeAktiivinen:
    ; Taso 3: pelaaja on R-Modessa kyykyssä -> käännös + X-Ray irti avaa esteen
    LDA.B DP_Controller1Input
    BIT.W #$0200                                ; vasen (käännös)
    BEQ +
    LDA.W #$0001
    STA.L RM_Kaanto
+   LDA.W TimeIsFrozenFlag
    BNE .loppu2
    LDA.L RM_Kaanto
    BEQ .eiKaantoa
    LDA.W PoseXDirection
    AND.W #$00FF
    CMP.W #$0004                                ; kääntyi vasemmalle
    BNE .eiKaantoa
    LDA.W #$0003
    STA.L RM_Tila
    JSL TG_Suoritus
    LDA.W #RM_T_Kaanto
    JSL TG_Palaute
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .eiKaantoa:
    LDA.W #RM_T_Kaanna
    JSL TG_VirheTeksti
    JSR RM_AlustaVara
    JSR RM_SiirraTaakse
    RTL

RM_T_PidXray:  db "HOLD X-RAY AT THE LINE",0
RM_T_Pida:     db "HOLD X-RAY PAST REFILL",0
RM_T_Kaanna:   db "TURN LEFT AS YOU LET GO",0
RM_T_Onnistui: db "R-MODE",0
RM_T_Kaanto:   db "R-MODE STANDUP",0
