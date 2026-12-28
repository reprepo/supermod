; tila 960
; Superjump: X-Modessa laukaistu pystysuora shinespark kiihtyy 7 pikseliä ruudussa (ys = 7, 14, 21, 29, 36, 44...).
; Kun juoksunappi (X-Ray) irrotetaan lennon aikana ennen törmäystä, Samus lentää yhdellä ruudulla yli kiinteän katon
; läpi ylempään kerrokseen ja saa blue suitin.
;
; Mitattu pelissä: 11 laattaa katon alla irrotusikkuna 1 laatan paksun katon läpi on 4 ruutua (hold 32-34 ja 29).

!SJ_Valittu  = 5                ; X-Rayn numero HUDissa
!SJ_Pommi    = 8                ; SamusProjectile_BombTimers räjähdysruudulla
!SJ_Aikaisin = 20               ; aikainen X-Ray-avaus pommiin nähden
!SJ_Myohaan  = 12               ; myöhäinen X-Ray-avaus räjähdyksen jälkeen
!SJ_KattoY   = 18*16            ; katon yläreuna pikseleinä: tämän yläpuolelle pääsy = läpäisy
!SJ_KattoX   = 60*16            ; tason 1 paluuaukko alkaa sarakkeesta 60: vain kiinteän katon alta tehty kelpaa
!SJ_YlaRaja  = 3*16             ; yläkaton alapinta: tämän yläpuolella Samus on jo katon sisällä tai OOB
!SJ_YlaPalautus = 4*16          ; turvallinen korkeus yläkaton alla
!SJ_Lento    = 22               ; ruutuja irrotuksesta, joina tarkistetaan katon läpäisy

SJ_Tilassa  = !TG_TekniikanMuisti+0     ; 1 = Samus on X-Modessa
SJ_Spark    = !TG_TekniikanMuisti+2     ; 1 = shinespark aloitettu X-Modessa
SJ_MaxYSpd  = !TG_TekniikanMuisti+4     ; suurin SamusYSpeed X-Mode-sparkin aikana
SJ_Lento    = !TG_TekniikanMuisti+6     ; ruutuja jäljellä katon läpäisyn tarkistukseen
SJ_EdXray   = !TG_TekniikanMuisti+8     ; TimeIsFrozenFlag edellisellä ruudulla
SJ_EdPommi  = !TG_TekniikanMuisti+10    ; pienin pommiajastin edellisellä ruudulla
SJ_Myohaan  = !TG_TekniikanMuisti+12    ; ruutuja räjähdyksestä

TG_superjump:
    %TG_Tekniikka(!Morph|!Bombs|!Speed|!XRay, 0, 0, 0, 0, SJ_Ruutu, SJ_Yritys)
    dw .o1, .o2
  .o1: db "CHARGE, THEN BOMB X-MODE",!N_Rivi,"HOLD ",!N_Juoksu,", PRESS ",!N_Hyppy," TO SPARK",!N_Rivi,"LET GO OF ",!N_Juoksu," TO CLIP UP",0
  .o2: db "CHARGE, THEN BOMB X-MODE",!N_Rivi,"SPARK UP AND LET GO OF ",!N_Juoksu,!N_Rivi,"CLIP THROUGH THE CEILING",0

SJ_Yritys:
    LDA.W #$0000
    STA.L SJ_Spark
    STA.L SJ_MaxYSpd
    STA.L SJ_Lento
    STA.L SJ_Myohaan
    RTL

SJ_Ruutu:
    ; Estä X-Mode-pystysparkin karkaaminen yläkaton sisään (y=11 softlock) tai huoneen yläreunan yli (OOB wrap)
    LDA.W SamusYPosition
    BMI .rajaaYla
    CMP.W #!SJ_YlaRaja
    BCS +
  .rajaaYla:
    LDA.W #!SJ_YlaPalautus
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    STZ.W SamusYSpeed
    STZ.W SamusYSubSpeed
+   JSR SJ_PieninPommi
    STA.B DP_Temp12
    LDA.W TimeIsFrozenFlag
    BEQ .eiJaassa
    JSR SJ_Jaassa
    BRA .loppu
  .eiJaassa:
    JSR SJ_EiJaassa
    JSR SJ_TarkistaLento
    JSR SJ_TarkistaMyohaan
  .loppu:
    LDA.W TimeIsFrozenFlag
    STA.L SJ_EdXray
    LDA.B DP_Temp12
    STA.L SJ_EdPommi
    RTL

SJ_Jaassa:
    LDA.L SJ_Tilassa
    BNE .xmode
    LDA.W PoseInputHandler
    CMP.W #SamusPoseInputHandler_Normal
    BEQ .xmode
    LDA.L SJ_EdXray
    BNE .toinenRuutu
    LDA.L SJ_Myohaan
    BEQ +
    CMP.W #$0001                                ; oikea ikkunaruutu: PoseInputHandler palautuu vasta seuraavalla ruudulla
    BEQ .paluu
    DEC
    LDX.W #$0001
    JSL TG_Ohi
    LDA.W #$0000
    STA.L SJ_Myohaan
    RTS
  .toinenRuutu:
    LDA.L SJ_Myohaan
    CMP.W #$0001
    BNE .paluu
    LDA.W #$0000
    STA.L SJ_Myohaan
    BRA .paikallaan
+   LDA.B DP_Temp12
    BEQ .paluu
    CMP.W #!SJ_Pommi
    BEQ .paikallaan
    BCC .paluu
    CMP.W #!SJ_Aikaisin+1
    BCS .paluu
    LDA.W #!SJ_Pommi
    SEC
    SBC.B DP_Temp12
    LDX.W #$0001
    JSL TG_Ohi
  .paluu:
    RTS
  .paikallaan:
    LDA.W #SJ_T_Kavele
    JSL TG_VirheTeksti
    RTS
  .xmode:
    LDA.W #$0000
    STA.L SJ_Myohaan
    LDA.L SJ_Tilassa
    BNE .jatkuu
    INC
    STA.L SJ_Tilassa
    LDA.W #$0000
    STA.L SJ_Spark
    STA.L SJ_MaxYSpd
    LDX.W #$0001
    JSL TG_Ajoitus
  .jatkuu:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BNE .paluu
    LDA.L SJ_Spark
    BNE .seuraaNopeus
    ; Hyväksy vain kiinteän katon alta alkanut superjump (ei paluuaukosta eikä yläkerroksesta)
    LDA.W SamusYPosition
    CMP.W #!SJ_KattoY
    BCC .paluu
    JSL TG_TasoX
    CPX.W #$0000
    BNE +
    LDA.W SamusXPosition
    CMP.W #!SJ_KattoX
    BCS .paluu
+   LDA.W #$0001
    STA.L SJ_Spark
  .seuraaNopeus:
    LDA.W SamusYSpeed
    CMP.L SJ_MaxYSpd
    BCC .paluu
    STA.L SJ_MaxYSpd
    RTS

SJ_EiJaassa:
    LDA.L SJ_Tilassa
    BEQ .paluu
    LDA.W #$0000
    STA.L SJ_Tilassa
    LDA.L SJ_Spark
    BEQ .paluu
    LDA.W SamusYPosition
    CMP.W #!SJ_KattoY
    BCC .onnistui
    LDA.L SJ_MaxYSpd
    BNE .odotaLento
    LDA.W #SJ_T_Odota
    JSL TG_VirheTeksti
    LDA.W #$0000
    STA.L SJ_Spark
  .paluu:
    RTS
  .odotaLento:
    LDA.W #!SJ_Lento
    STA.L SJ_Lento
    RTS
  .onnistui:
    LDA.W #$0000
    STA.L SJ_Spark
    STA.L SJ_Lento
    JSL TG_Suoritus
    LDA.W #SJ_T_Onnistui
    JSL TG_Palaute
    RTS

SJ_TarkistaLento:
    LDA.L SJ_Lento
    BEQ .paluu
    LDA.W SamusYPosition
    CMP.W #!SJ_KattoY
    BCC .lapi
    LDA.L SJ_Lento
    DEC
    STA.L SJ_Lento
    BNE .paluu
    LDA.W #$0000
    STA.L SJ_Spark
    LDA.W #SJ_T_Irrota
    JSL TG_VirheTeksti
  .paluu:
    RTS
  .lapi:
    LDA.W #$0000
    STA.L SJ_Lento
    STA.L SJ_Spark
    JSL TG_Suoritus
    LDA.W #SJ_T_Onnistui
    JSL TG_Palaute
    RTS

SJ_TarkistaMyohaan:
    LDA.L SJ_EdPommi
    CMP.W #!SJ_Pommi+1
    BNE +
    LDA.B DP_Temp12
    CMP.W #!SJ_Pommi
    BNE +
    LDA.W #$0001                                ; seuraava ruutu on oikea 1 ruudun X-Mode-ikkuna
    STA.L SJ_Myohaan
    RTS
+   LDA.L SJ_Myohaan
    BEQ .paluu
    LDA.B DP_Controller1New
    AND.W DashBinding
    BNE .painoi
    LDA.L SJ_Myohaan
    INC
    CMP.W #!SJ_Myohaan+2
    BCC +
    LDA.W #$0000
+   STA.L SJ_Myohaan
  .paluu:
    RTS
  .painoi:
    LDA.W SelectedHUDItem
    CMP.W #!SJ_Valittu
    BNE .valitse
    LDA.L SJ_Myohaan
    DEC
    BEQ .nollaa
    LDX.W #$0001
    JSL TG_Ohi
    BRA .nollaa
  .valitse:
    LDA.W #SJ_T_Valitse
    JSL TG_Palaute
  .nollaa:
    LDA.W #$0000
    STA.L SJ_Myohaan
    RTS

SJ_PieninPommi:
    LDY.W #$FFFF
    LDX.W #$0008
  .silmukka:
    LDA.W SamusProjectile_BombTimers,X
    BEQ .seuraava
    STY.B DP_Temp14
    CMP.B DP_Temp14
    BCS .seuraava
    TAY
  .seuraava:
    DEX
    DEX
    BPL .silmukka
    TYA
    CMP.W #$FFFF
    BNE +
    LDA.W #$0000
+   RTS

SJ_T_Kavele:   db "WALK INTO THE BLAST",0
SJ_T_Valitse:  db "SELECT X-RAY",0
SJ_T_Odota:    db "WAIT FOR SPARK TO MOVE",0
SJ_T_Irrota:   db "LET GO OF ",!N_Juoksu," MID-SPARK",0
SJ_T_Onnistui: db "SUPERJUMP",0
