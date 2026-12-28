; tila 960
; X-Mode: X-Ray avataan juoksunappi pohjassa sillä ruudulla, jolla pakotettu liike (pommihyppy tai knockback)
; laukeaa juostessa. TimeIsFrozenFlag jää arvoon 1, mutta PoseInputHandler palautuu normaaliksi ($E913).
;
; Pommi-X-Mode (mitattu pelissä): pommi lasketaan, avataan pallo, astutaan hieman sivuun ja kävellään takaisin
; räjähdykseen juoksunappi pohjassa X-Ray valittuna sillä ruudulla, jolla SamusProjectile_BombTimers == 8.
; Ikkuna on yhden ruudun levyinen. X-Modessa aloitettu shinespark ja juoksunapin irrotus ennen törmäystä antaa
; blue suitin (SamusBoostCounter = 4).

!XM_Valittu  = 5                ; X-Rayn numero HUDissa
!XM_Pommi    = 8                ; SamusProjectile_BombTimers räjähdysruudulla
!XM_Aikaisin = 20               ; tätä pienempi pommiajastin X-Rayn avauksessa lasketaan liian aikaiseksi
!XM_Myohaan  = 12               ; näin monta ruutua räjähdyksen jälkeen painettu X-Ray on myöhässä

XM_Tilassa  = !TG_TekniikanMuisti+0     ; 1 = Samus on X-Modessa
XM_Sain     = !TG_TekniikanMuisti+2     ; 1 = X-Mode saatu lähtöviivan jälkeen
XM_Spark    = !TG_TekniikanMuisti+4     ; 1 = shinespark aloitettu X-Modessa
XM_EdXray   = !TG_TekniikanMuisti+6     ; TimeIsFrozenFlag edellisellä ruudulla
XM_EdPommi  = !TG_TekniikanMuisti+8     ; pienin aktiivinen pommiajastin edellisellä ruudulla
XM_Myohaan  = !TG_TekniikanMuisti+10    ; ruutuja räjähdyksestä (bt == 8), 0 = ei odoteta
XM_Muistut  = !TG_TekniikanMuisti+12    ; 1 = estemuistutus jo annettu

TG_xmode:
    %TG_Tekniikka(!Morph|!Bombs|!Speed|!XRay, 0, 0, 0, 0, XM_Ruutu, XM_Yritys)
    dw .o1, .o2, .o3
  .o1: db "LAY A BOMB, UNMORPH, STEP",!N_Rivi,"OUT, WALK BACK INTO BLAST",!N_Rivi,"HOLD ",!N_Juoksu," WITH X-RAY",0
  .o2: db "ENTER X-MODE PAST THE LINE",!N_Rivi,"BOMB, UNMORPH, WALK IN",!N_Rivi,"HOLD ",!N_Juoksu," WITH X-RAY",0
  .o3: db "CHARGE, THEN BOMB X-MODE",!N_Rivi,"SPARK AND LET GO EARLY",!N_Rivi,"WALK THROUGH WITH BLUE",0

XM_EsteX: dw 0, 24*16-24, 56*16-24

XM_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L XM_Sain
    STA.L XM_Spark
    STA.L XM_Myohaan
    STA.L XM_Muistut
    RTL

XM_Ruutu:
    JSR XM_PieninPommi
    STA.B DP_Temp12
    LDA.W TimeIsFrozenFlag
    BEQ .eiJaassa
    JSR XM_Jaassa
    BRA .loppu
  .eiJaassa:
    JSR XM_EiJaassa
    JSR XM_TarkistaMyohaan
    JSR XM_Muistuta
  .loppu:
    LDA.W TimeIsFrozenFlag
    STA.L XM_EdXray
    LDA.B DP_Temp12
    STA.L XM_EdPommi
    RTL

XM_Jaassa:
    LDA.L XM_Tilassa
    BNE .xmode
    LDA.W PoseInputHandler
    CMP.W #SamusPoseInputHandler_Normal
    BEQ .xmode
    LDA.L XM_EdXray
    BNE .toinenRuutu
    LDA.L XM_Myohaan
    BEQ +
    CMP.W #$0001                                ; oikea ikkunaruutu: PoseInputHandler palautuu vasta seuraavalla ruudulla
    BEQ .paluu
    DEC                                         ; 2 -> +1 ruutua myöhässä, 3 -> +2 jne.
    LDX.W #$0001
    JSL TG_Ohi
    LDA.W #$0000
    STA.L XM_Myohaan
    RTS
  .toinenRuutu:
    LDA.L XM_Myohaan
    CMP.W #$0001                                ; avattiin oikealla ruudulla, mutta X-Mode ei käynnistynyt -> ei kävelty räjähdykseen
    BNE .paluu
    LDA.W #$0000
    STA.L XM_Myohaan
    BRA .paikallaan
+   LDA.B DP_Temp12
    BEQ .paluu
    CMP.W #!XM_Pommi
    BEQ .paikallaan
    BCC .paluu
    CMP.W #!XM_Aikaisin+1
    BCS .paluu
    LDA.W #!XM_Pommi
    SEC
    SBC.B DP_Temp12
    LDX.W #$0001
    JSL TG_Ohi
  .paluu:
    RTS
  .paikallaan:
    LDA.W #XM_T_Kavele
    JSL TG_VirheTeksti
    RTS
  .xmode:
    LDA.W #$0000
    STA.L XM_Myohaan
    LDA.L XM_Tilassa
    BNE .jatkuu
    INC
    STA.L XM_Tilassa
    LDA.W #$0000
    STA.L XM_Spark
    LDX.W #$0001
    JSL TG_Onnistui
    LDA.L TG_Kesken
    BEQ .jatkuu
    LDA.W #$0001
    STA.L XM_Sain
    JSL TG_TasoX
    CPX.W #1*2
    BNE .jatkuu
    LDA.W #$0001
    STA.L TGP_Auki
  .jatkuu:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BNE .paluu
    LDA.W #$0001
    STA.L XM_Spark
    RTS

XM_EiJaassa:
    LDA.L XM_Tilassa
    BEQ .paluu
    LDA.W #$0000
    STA.L XM_Tilassa
    JSL TG_TasoX
    CPX.W #2*2
    BNE .nollaaSpark
    LDA.L XM_Sain
    AND.L XM_Spark
    BEQ .nollaaSpark
    LDA.W #$0000
    STA.L XM_Spark
    LDA.W SamusBoostCounter
    AND.W #$00FF
    CMP.W #$0004
    BNE .tormasi
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
    LDA.W #XM_T_Sininen
    JSL TG_Palaute
  .paluu:
    RTS
  .nollaaSpark:
    LDA.W #$0000
    STA.L XM_Spark
    RTS
  .tormasi:
    LDA.W #XM_T_Aikaisemmin
    JSL TG_VirheTeksti
    RTS

XM_TarkistaMyohaan:
    LDA.L XM_EdPommi
    CMP.W #!XM_Pommi+1
    BNE +
    LDA.B DP_Temp12
    CMP.W #!XM_Pommi
    BNE +
    LDA.W #$0001                                ; seuraava ruutu on oikea 1 ruudun X-Mode-ikkuna (älä kasvata vielä tällä ruudulla)
    STA.L XM_Myohaan
    RTS
+   LDA.L XM_Myohaan
    BEQ .paluu
    LDA.B DP_Controller1New
    AND.W DashBinding
    BNE .painoi
    LDA.L XM_Myohaan
    INC
    CMP.W #!XM_Myohaan+2
    BCC +
    LDA.W #$0000
+   STA.L XM_Myohaan
  .paluu:
    RTS
  .painoi:
    LDA.W SelectedHUDItem
    CMP.W #!XM_Valittu
    BNE .valitse
    LDA.L XM_Myohaan
    DEC
    BEQ .nollaa                                 ; 1 = varsinainen ikkunaruutu (ei myöhässä)
    LDX.W #$0001
    JSL TG_Ohi
    BRA .nollaa
  .valitse:
    LDA.W #XM_T_Valitse
    JSL TG_Palaute
  .nollaa:
    LDA.W #$0000
    STA.L XM_Myohaan
    RTS

XM_Muistuta:
    LDA.L TGP_Auki
    BNE .paluu
    JSL TG_TasoX
    LDA.W XM_EsteX,X
    BEQ .paluu
    CMP.W SamusXPosition
    BCS .pois
    LDA.L XM_Muistut
    BNE .paluu
    INC
    STA.L XM_Muistut
    LDA.W #XM_T_TeeXMode
    CPX.W #2*2
    BNE +
    LDA.W #XM_T_TarvitseeBlue
+   JSL TG_Palaute
  .paluu:
    RTS
  .pois:
    LDA.W #$0000
    STA.L XM_Muistut
    RTS

XM_PieninPommi:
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

XM_T_Kavele:        db "WALK INTO THE BLAST",0
XM_T_Valitse:       db "SELECT X-RAY",0
XM_T_Sininen:       db "X-MODE BLUE SUIT",0
XM_T_Aikaisemmin:   db "LET GO BEFORE CRASHING",0
XM_T_TeeXMode:      db "ENTER X-MODE FIRST",0
XM_T_TarvitseeBlue: db "GET BLUE SUIT IN X-MODE",0
