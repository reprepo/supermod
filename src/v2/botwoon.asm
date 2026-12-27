; Vaikeutettu Botwoon. Alkuperäinen pomo ui reiästä toiseen, ja tämä koodi lisää väliin omat tilansa.
; - Kun pomo on piilossa, huone sammuu. Pää kurkistaa väärästä reiästä, ja kuplat näyttävät, mistä pomo oikeasti tulee.
; - Häntä jättää happopilviä. Lattian lähellä on enintään yksi kerrallaan.
; - Virta vetää välillä vasemmalle tai oikealle. Kuplat näyttävät suunnan ennen vetoa.
; - Raivossa pomo ei enää palaa reikiin: se kiertelee ylhäällä, pysähtyy varoitukseksi ja syöksyy tai sylkee.
;   Syöksyn jälkeen se on hetken pökerryksissä.

!BO_Kappale     = 5
!BO_Aani_Kuplat = $000F                 ; kirjasto 2
!BO_Aani_Virta  = $0011
!BO_Aani_Pomo   = $007C
!BO_Aani_Tormays = $0024
!BO_Kupla       = $3C25                 ; laatta ja ominaisuudet: Draygonin kupla säteen kirkkailla väreillä
!BO_PilviLaatta = $3FC8                 ; laatta ja ominaisuudet: pomon oma sylky
!BO_Pilvia      = 6
!BO_PilviSade   = 5
!BO_SyoksyVasen = $0044                 ; syöksyn kohde on aina näiden välissä
!BO_SyoksyOikea = $00CC
!BO_Matala      = $0098                 ; tätä alempana oleva pilvi on lattian tasolla

; Tilat
!BO_Reiat       = 0                     ; alkuperäinen toiminta
!BO_Piilossa    = 2
!BO_Kiertaa     = 4
!BO_Varoittaa   = 6
!BO_Syoksyy     = 8
!BO_Sylkee      = 10
!BO_Pokerryksissa = 12

V2_BO_Tila       = !V2_PomonMuisti+$00
V2_BO_Ajastin    = !V2_PomonMuisti+$02
V2_BO_AitoX      = !V2_PomonMuisti+$04  ; pomon oikea paikka, kun pää näkyy väärässä reiässä
V2_BO_AitoY      = !V2_PomonMuisti+$06
V2_BO_Vale       = !V2_PomonMuisti+$08  ; väärä reikä, sama numerointi kuin targetHoleIndex
V2_BO_PilviLaskuri = !V2_PomonMuisti+$0A
V2_BO_Virta      = !V2_PomonMuisti+$0C  ; laskuri: vali, varoitus ja veto peräkkäin
V2_BO_Suunta     = !V2_PomonMuisti+$0E  ; 0 = oikealle, $FFFF = vasemmalle
V2_BO_Kulma      = !V2_PomonMuisti+$10  ; uintisuunta: 0 = ylös, $40 = oikealle
V2_BO_Reitti     = !V2_PomonMuisti+$12
V2_BO_Vuoro      = !V2_PomonMuisti+$14  ; joka kolmas hyökkäys on sylky
V2_BO_Alku       = !V2_PomonMuisti+$16
V2_BO_Vaaraton   = !V2_PomonMuisti+$18  ; ruutuja, jotka pää ei osu eikä siihen osu
V2_BO_PilviX     = !V2_PomonMuisti+$20
V2_BO_PilviY     = !V2_PomonMuisti+$2C
V2_BO_PilviAika  = !V2_PomonMuisti+$38  ; 0 = ei pilveä

; === Kytkennät ===============================================================
org EnemyHeaders_Botwoon+$12            ; initAI
    dw V2_BO_Init
org EnemyHeaders_Botwoon+$18            ; mainAI
    dw V2_BO_Main

org !ROM_V2_BO_Oma_Alku

V2_BO_Init:
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #!V2_BO_Kunto                 ; ennen alkuperäistä: se laskee nopeuden rajat tästä
    STA.W Enemy_health
    LDA.W #$0040                        ; pomo odottaa valmiiksi ensimmäisen reikänsä vieressä
    STA.W Enemy_XPosition
    LDA.W #$007C
    STA.W Enemy_YPosition
    JSL V2_NollaaPomo
    LDA.W #!V2_BO_VirtaVali
    STA.L V2_BO_Virta
    LDA.W #!V2_BO_Valo
    LDY.W #!V2_BO_RaivoValo
    JSL V2_ValoAlusta
+   JML InitAI_Botwoon

V2_BO_Main:
    LDX.W EnemyIndex
    LDA.L BR_Vaikea
    BNE +
  .alkuperainen:
    JML MainAI_Botwoon
+   JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .alkuperainen
    LDA.W Enemy_health
    BNE .elossa
    JSL V2_PomoKuoli
    LDA.L V2_BO_Tila
    CMP.W #!BO_Piilossa
    BNE .alkuperainen
    JSR V2_BO_PaaTakaisin
    BRA .alkuperainen
  .elossa:
    LDA.L V2_Vaihe
    BNE +
    JSR V2_BO_Alkupimeys
    BRA ++
+   JSR V2_BO_VirtaRuutu
    JSR V2_BO_Pilvet
++  LDA.L V2_BO_Tila
    TAX
    JSR.W (.tilat,X)
    LDX.W EnemyIndex
    JSR.W BotwoonHealthBasedPaletteHandling
    RTL
  .tilat:
    dw V2_BO_T_Reiat, V2_BO_T_Piilossa, V2_BO_T_Kiertaa, V2_BO_T_Varoittaa, V2_BO_T_Syoksyy, V2_BO_T_Sylkee, V2_BO_T_Pokerryksissa

; Huone sammuu ja musiikki vaikenee ennen kuin pomo herää.
V2_BO_Alkupimeys:
    LDA.L V2_BO_Alku
    INC
    STA.L V2_BO_Alku
    CMP.W #!V2_BO_PimeysAlku
    BNE .paluu
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!BO_Kappale
    JSL V2_Hiljenna
  .paluu:
    RTS

; --- Reiästä reikään -----------------------------------------------------------
V2_BO_T_Reiat:
    LDX.W EnemyIndex
    LDA.W Botwoon_function
    CMP.W #Function_Botwoon_GoThroughHole
    BNE .aja
    LDA.L Botwoon_headHiddenFlag        ; matka seinän takana on ohi: pomo olisi tulossa ulos
    BEQ .aja
    LDA.L Botwoon_previousHeadHiddenFlag
    BEQ .aja
    LDA.L Botwoon_goingThroughHoleFlag
    BNE .aja
    LDA.L V2_BO_AitoX                   ; tämä käynti on jo odotettu
    BNE .aja
    JMP V2_BO_Piiloon
  .aja:
    JSR.W (Botwoon_function,X)
    LDA.L Botwoon_headHiddenFlag
    BNE +
    LDA.W #$0000
    STA.L V2_BO_AitoX
+   LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .paluu
    LDA.W #!V2_BO_Uinti                 ; pomo tulee ulos viimeisen kerran
    STA.L Botwoon_speed
    LDA.W #$000C
    STA.W Botwoon_bodyTravelTime
    LDA.L Botwoon_headHiddenFlag
    BNE .paluu
    LDA.L Botwoon_tailShowingFlag
    BEQ .paluu
    LDA.W Botwoon_function
    CMP.W #Function_Botwoon_MovingAround
    BNE .paluu
    LDA.W Enemy_XPosition               ; koko pomo on ulkona: jatka samaan suuntaan omin voimin
    SEC
    SBC.L Botwoon_XPosition4FramesAgo
    STA.B DP_Temp12
    LDA.W Enemy_YPosition
    SEC
    SBC.L Botwoon_YPosition4FramesAgo
    STA.B DP_Temp14
    JSL CalculateAngleOf_12_14_Offset
    AND.W #$00FF
    STA.L V2_BO_Kulma
    JMP V2_BO_Kiertamaan
  .paluu:
    RTS

; --- Piilossa ------------------------------------------------------------------
V2_BO_Piiloon:
    LDA.W Enemy_XPosition
    STA.L V2_BO_AitoX
    LDA.W Enemy_YPosition
    STA.L V2_BO_AitoY
    LDA.W #!BO_Piilossa
    STA.L V2_BO_Tila
    LDA.W #$FFFF                        ; odotus alkaa, kun häntäkin on piilossa
    STA.L V2_BO_Ajastin

V2_BO_T_Piilossa:
    JSR V2_BO_PaaTakaisin
    JSR V2_BO_Vartalo
    LDA.L V2_BO_Ajastin
    BPL .odottaa
    LDA.L Botwoon_bodyHiddenFlag
    BEQ .paluu
    LDA.L V2_Vaihe
    BNE +
    INC
    STA.L V2_Vaihe
    LDA.W #!V2_BO_RaivonHiljaisuus      ; taistelun alussa pää näkyy myös monesta reiästä
    BRA .sammuta
+   LDA.W Enemy_health
    CMP.W #!V2_BO_RaivoRaja
    BCS .tavallinen
    LDA.W #!V2_BO_RaivonHiljaisuus
    LDY.W #!BO_Kappale
    JSL V2_AloitaRaivo
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #!V2_BO_RaivonHiljaisuus
    BRA .ajastin
  .tavallinen:
    LDA.W #!V2_BO_Odotus
  .sammuta:
    PHA
    LDA.W #$7FFF
    JSL V2_ValoPois
    PLA
  .ajastin:
    STA.L V2_BO_Ajastin
  .paluu:
    RTS

  .odottaa:
    DEC
    STA.L V2_BO_Ajastin
    BNE +
    JSL V2_ValoPaalle                   ; pomo tulee ulos
    LDA.L V2_Hiljaisuus
    BEQ ++
    LDA.W #$0001                        ; musiikki alkaa samalla
    STA.L V2_Hiljaisuus
++  LDA.W #!BO_Reiat
    STA.L V2_BO_Tila
    RTS
+   CMP.W #!V2_BO_Kuplat
    BCS +
    PHA
    JSR V2_BO_Kuplii
    PLA
+
-   CMP.W #!V2_BO_ValeAlku+8            ; pitkässä odotuksessa sama toistuu
    BCC +
    SBC.W #!V2_BO_ValeAlku+8-!V2_BO_ValeLoppu
    BRA -
+   CMP.W #!V2_BO_ValeLoppu
    BCC .paluu
    CMP.W #!V2_BO_ValeAlku
    BEQ .uusiVale
    BCS .paluu
    ; väärä pää näkyy: vain kuva siirtyy, vartalon jälki jää oikeaan reikään
    LDA.L V2_BO_Vale
    TAY
    LDA.W BotwoonHoleHitboxes_leftBoundary,Y
    CLC
    ADC.W #$0004
    STA.W Enemy_XPosition
    LDA.W BotwoonHoleHitboxes_topBoundary,Y
    CLC
    ADC.W #$0004
    STA.W Enemy_YPosition
    LDA.W #$0002
    STA.W Enemy_layer
    LDX.W EnemyIndex
    JSL CalculateAngleOfSamusFromEnemy
    CLC
    ADC.W #$0010
    AND.W #$00E0
    LSR #4
    TAY
    LDA.W InstListPointers_Botwoon,Y
    JMP V2_BO_PaanKuva
  .uusiVale:
    JSL GenerateRandomNumber            ; mikä tahansa muu reikä kuin oikea
    AND.W #$0030                        ; alin bitti vuorottelee
    LSR
    CMP.W #$0018
    BNE +
    LDA.W #$0008
+   CLC
    ADC.W #$0008
    ADC.L Botwoon_targetHoleIndex
    AND.W #$0018
    STA.L V2_BO_Vale
    LDA.W #!BO_Aani_Pomo
    JSL QueueSound_Lib2_Max6
    RTS

; Pää takaisin oikeaan paikkaan ja piiloon.
V2_BO_PaaTakaisin:
    LDA.L V2_BO_AitoX
    STA.W Enemy_XPosition
    LDA.L V2_BO_AitoY
    STA.W Enemy_YPosition
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
    LDA.W #InstList_Botwoon_Hide

; A = pään käskylista.
V2_BO_PaanKuva:
    CMP.L Botwoon_instList
    BEQ .paluu
    STA.L Botwoon_instList
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    STZ.W Enemy_loopCounter
  .paluu:
    RTS

; Vartalo seuraa päätä, kuten alkuperäisessä, mutta kevyemmin, jotta uudet toiminnot eivät hidasta peliä. Vapaana uidessa pään suunta
; menee paikkahistoriaan X:n ylätavuun (0 = ei tiedossa, muuten kuvan numero + 1), ja jäsenet lukevat sen sieltä.
V2_BO_Vartalo:
    JSR.W UpdateBotwoonPositionHistory
    LDA.L V2_BO_Tila
    CMP.W #!BO_Kiertaa
    BCS .vapaana
    JSR.W UpdateBotwonBodyProjectilePositions
    BRA .kulmat
  .vapaana:                             ; mikään jäsen ei piiloudu eikä tule esiin: pelkät paikat riittävät
    LDX.W Botwoon_positionHistoryIndex
    LDA.L V2_BO_Kulma
    LSR #5
    ASL
    INC
    XBA
    ORA.W Enemy_XPosition
    STA.L BotwoonPositionHistory,X
    TXA
    SEC
    SBC.W Botwoon_bodyTravelTime
    AND.W #$03FF
    STA.B DP_Temp12
    STZ.B DP_Temp16                     ; montako suuntaa puuttuu
    LDX.W #$0018
-   LDA.L Botwoon_projectileIndices,X
    TAY
    STX.B DP_Temp14
    LDX.B DP_Temp12
    LDA.L BotwoonPositionHistory+2,X
    STA.W EnemyProjectile_YPositions,Y
    LDA.L BotwoonPositionHistory,X
    PHA
    AND.W #$00FF
    STA.W EnemyProjectile_XPositions,Y
    PLA
    XBA
    AND.W #$00FF
    BEQ .puuttuu
    DEC
    STA.W CinematicSpriteObject_YSubPosition+2,Y
    BRA +
  .puuttuu:
    INC.B DP_Temp16
+   TXA
    SEC
    SBC.W Botwoon_bodyTravelTime
    AND.W #$03FF
    STA.B DP_Temp12
    LDX.B DP_Temp14
    DEX
    DEX
    BPL -
    LDA.W CinematicSpriteObject_YSubPosition+2,Y        ; hännänpää
    ORA.W #$0020
    STA.W CinematicSpriteObject_YSubPosition+2,Y
    LDA.B DP_Temp16                     ; raivon alussa historia on vielä vanhaa
    BEQ .valmis
  .kulmat:
    JSR V2_BO_Kulmat
  .valmis:
    JMP.W UpdateBotwoonPositionHistoryIndex

; Kuin SetBotwoonInstListTableIndices, mutta joka ruudulla vain joka neljäs jäsen.
V2_BO_Kulmat:
    LDA.W NMI_FrameCounter
    AND.W #$0003
    ASL
    EOR.W #$FFFF
    SEC
    ADC.W #$0018                        ; $18 = ensimmäinen jäsen pään jälkeen, 0 = hännänpää
  .jasen:
    STA.B DP_Temp16
    TAX
    STZ.B DP_Temp18
    LDA.L Botwoon_projectileIndices,X
    TAY
    LDA.L Botwoon_bodyHiddenFlag,X
    BEQ +
    LDA.W #$0100
    STA.B DP_Temp18
+   CPX.W #$0000
    BNE +
    LDA.W #$0200
    TSB.B DP_Temp18
+   CPX.W #$0018
    BNE .edellisesta
    LDA.W Enemy_XPosition
    SEC
    SBC.W EnemyProjectile_XPositions,Y
    STA.B DP_Temp12
    LDA.W Enemy_YPosition
    BRA +
  .edellisesta:
    LDA.W EnemyProjectile_XPositions+2,Y
    SEC
    SBC.W EnemyProjectile_XPositions,Y
    STA.B DP_Temp12
    LDA.W EnemyProjectile_YPositions+2,Y
+   SEC
    SBC.W EnemyProjectile_YPositions,Y
    STA.B DP_Temp14
    JSL CalculateAngleOf_12_14_Offset
    CLC
    ADC.B DP_Temp18
    LSR #5
    ASL
    STA.W CinematicSpriteObject_YSubPosition+2,Y        ; ammuksen oma muuttuja, sama kuin alkuperäisessä
    LDA.B DP_Temp16
    SEC
    SBC.W #$0008
    BPL .jasen
    RTS

; Oikea reikä kuplii. A = ruutuja jäljellä.
V2_BO_Kuplii:
    CMP.W #!V2_BO_Kuplat-1
    BNE +
    LDA.W #!BO_Aani_Kuplat
    JSL QueueSound_Lib2_Max6
+   LDA.L Botwoon_targetHoleIndex
    TAX
    LDY.W #$000E
  .kupla:
    TYA
    ASL
    ADC.L V2_BO_Ajastin                 ; laskuri pienenee, joten kuplat nousevat
    AND.W #$001F
    CLC
    ADC.W BotwoonHoleHitboxes_topBoundary,X
    SBC.W #$0017
    STA.B DP_Temp14
    LDA.W .paikat,Y
    CLC
    ADC.W BotwoonHoleHitboxes_leftBoundary,X
    STA.B DP_Temp12
    LDA.W #!BO_Kupla
    JSR V2_BO_Sprite
    DEY
    DEY
    BPL .kupla
    RTS
  .paikat:
    dw 0, 9, -8, 4, -4, 7, -7, 2

; Piirtää 8x8-spriten suoraan. $12, $14 = paikka, A = laatta ja ominaisuudet. X ja Y säilyvät. Kamera on taistelun ajan paikassa
; 0, 0 ja kaikki paikat ovat huoneen sisällä, joten reunoja ei tarvitse tarkistaa. Näin taistelu ei hidastu.
V2_BO_Sprite:
    PHX
    LDX.W OAMStack
    CPX.W #$0200
    BCS .paluu
    STA.W OAMLow+2,X
    LDA.B DP_Temp14
    XBA
    ORA.B DP_Temp12
    STA.W OAMLow,X
    TXA
    CLC
    ADC.W #$0004
    STA.W OAMStack
  .paluu:
    PLX
    RTS

; --- Raivo: vapaa uinti ----------------------------------------------------------
V2_BO_Kiertamaan:
    LDA.W #!V2_BO_KiertoAika
    STA.L V2_BO_Ajastin
    LDA.W #!BO_Kiertaa
    STA.L V2_BO_Tila
    LDA.W #Function_Botwoon_Head_MovingAround
    STA.W Botwoon_headFunction
    LDA.W #!V2_BO_Uinti
    STA.L Botwoon_speed
    RTS

V2_BO_T_Kiertaa:
    LDA.L V2_BO_Reitti
    TAX
    LDA.L .pisteet,X
    SEC
    SBC.W Enemy_XPosition
    STA.B DP_Temp12
    LDA.L .pisteet+2,X
    SEC
    SBC.W Enemy_YPosition
    STA.B DP_Temp14
    LDA.B DP_Temp12                     ; tarpeeksi lähellä: seuraava piste
    CLC
    ADC.W #$0018
    CMP.W #$0030
    BCS .kaanny
    LDA.B DP_Temp14
    CLC
    ADC.W #$0014
    CMP.W #$0028
    BCS .kaanny
    TXA
    CLC
    ADC.W #$0004
    AND.W #$000F
    STA.L V2_BO_Reitti
  .kaanny:
    JSL CalculateAngleOf_12_14_Offset
    SEC
    SBC.L V2_BO_Kulma
    AND.W #$00FF
    TAY
    LDA.W #!V2_BO_Kaannos
    STA.B DP_Temp12
    LDA.W Enemy_YPosition               ; lattialta noustaan jyrkästi
    CMP.W #!BO_Matala
    BCC +
    LDA.W #!V2_BO_Kaannos*3
    STA.B DP_Temp12
+   CPY.W #$0080
    BCC .myota
    LDA.W #$0000
    SBC.B DP_Temp12
    STA.B DP_Temp12
  .myota:
    LDA.L V2_BO_Kulma
    CLC
    ADC.B DP_Temp12
    AND.W #$00FF
    STA.L V2_BO_Kulma
    JSR V2_BO_Ui
    LDA.L V2_BO_Vaaraton                ; pökerryksestä lähtiessä pää ei osu nurkassa olevaan Samukseen
    BEQ +
    DEC
    STA.L V2_BO_Vaaraton
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
+   LDA.L V2_BO_Ajastin
    DEC
    STA.L V2_BO_Ajastin
    BMI .valmis
  .eiViela:
    RTS
  .valmis:
    LDA.W Enemy_YPosition               ; hyökkäys alkaa aina ylhäältä, jotta sen ehtii väistää
    CMP.W #$006C
    BCS .eiViela
    LDA.L V2_BO_Vuoro                   ; joka kolmas hyökkäys on sylky
    CMP.W #$0002
    BCS .sylky
    LDA.L V2_BO_Virta                   ; virta voi painaa Samuksen seinää vasten: silloin ei syöksytä
    CMP.W #!V2_BO_VirtaVaro+!V2_BO_VirtaAika+1
    BCC .sylky
    LDA.W SamusXPosition                ; seinän vieressä syöksyä ei ehtisi väistää: pomo sylkee sinne
    CMP.W #!BO_SyoksyVasen
    BCC .sylky
    CMP.W #!BO_SyoksyOikea+1
    BCS .sylky
    LDA.W Enemy_XPosition               ; loiva syöksy sulkisi koko lattian: odota, että Samus on melkein alla
    SEC
    SBC.W SamusXPosition
    CLC
    ADC.W #!V2_BO_SyoksyMatka
    CMP.W #!V2_BO_SyoksyMatka*2
    BCC .syoksy
    LDA.L V2_BO_Ajastin
    CMP.W #-!V2_BO_OdotaAlle
    BCS .paluu
  .sylky:
    LDA.W #$0000
    STA.L V2_BO_Vuoro
    LDA.W #Function_Botwoon_Spitting    ; viisi sylkyä
    STA.W Botwoon_function
    LDA.W #Function_Botwoon_Head_Spitting_SetAngleAndShow
    STA.W Botwoon_headFunction
    LDA.W #$0010
    STA.L Botwoon_spitTimer
    LDA.W #!BO_Sylkee
    STA.L V2_BO_Tila
    RTS
  .syoksy:
    LDA.L V2_BO_Vuoro
    INC
    STA.L V2_BO_Vuoro
    LDA.W #!V2_BO_SyoksyVaro
    STA.L V2_BO_Ajastin
    LDA.W #!BO_Varoittaa
    STA.L V2_BO_Tila
    LDA.W Enemy_XPosition
    STA.L V2_BO_AitoX
    LDA.W #!BO_Aani_Pomo
    JSL QueueSound_Lib2_Max6
  .paluu:
    RTS
  .pisteet:
    dw $0048,$005C, $00C0,$0054, $00C8,$0074, $0050,$0078

; Pää pysähtyy, tärisee ja kääntyy Samukseen.
V2_BO_T_Varoittaa:
    LDA.L V2_BO_Ajastin
    DEC
    STA.L V2_BO_Ajastin
    BEQ .lahtee
    CMP.W #!V2_BO_SyoksyLukko
    BCC .tarisee
    LDA.W SamusYPosition
    SEC
    SBC.W Enemy_YPosition
    STA.B DP_Temp14
    LDA.W SamusXPosition                ; kohde jää irti seinästä
    CMP.W #!BO_SyoksyVasen
    BCS +
    LDA.W #!BO_SyoksyVasen
+   CMP.W #!BO_SyoksyOikea
    BCC +
    LDA.W #!BO_SyoksyOikea
+   SEC
    SBC.W Enemy_XPosition
    STA.B DP_Temp12
    JSL CalculateAngleOf_12_14_Offset
    AND.W #$00FF
    STA.L V2_BO_Kulma
    CLC
    ADC.W #$0010
    AND.W #$00E0
    LSR #4
    TAY
    LDA.W InstListPointers_Botwoon,Y
    JSR V2_BO_PaanKuva
  .tarisee:
    LDA.L V2_BO_Ajastin
    AND.W #$0002
    DEC
    CLC
    ADC.L V2_BO_AitoX
    STA.W Enemy_XPosition
    RTS
  .lahtee:
    LDA.L V2_BO_AitoX
    STA.W Enemy_XPosition
    LDA.W #60
    STA.L V2_BO_Ajastin
    LDA.W #!BO_Syoksyy
    STA.L V2_BO_Tila
    LDA.W #!V2_BO_SyoksyNopeus
    STA.L Botwoon_speed
    LDA.W #!BO_Aani_Pomo
    JSL QueueSound_Lib2_Max6

V2_BO_T_Syoksyy:
    JSR V2_BO_Ui
    BCS .tormasi
    LDA.L V2_BO_Ajastin
    DEC
    STA.L V2_BO_Ajastin
    BNE .paluu
    JMP V2_BO_Kiertamaan
  .tormasi:                             ; seinään tai lattiaan: vastaiskun paikka
    LDA.W #!V2_BO_Pokerrys
    STA.L V2_BO_Ajastin
    LDA.W #!BO_Pokerryksissa
    STA.L V2_BO_Tila
    LDA.W #$0018                        ; pieni tärähdys
    STA.W EarthquakeType
    LDA.W #$000C
    STA.W EarthquakeTimer
    LDA.W #!BO_Aani_Tormays
    JSL QueueSound_Lib2_Max6
  .paluu:
    RTS

V2_BO_T_Pokerryksissa:
    LDA.L V2_BO_Ajastin
    DEC
    STA.L V2_BO_Ajastin
    BNE .paluu
    LDY.W #$0018                        ; ylös ja keskelle päin
    LDA.W Enemy_XPosition
    CMP.W #$0080
    BCC +
    LDY.W #$00E8
+   TYA
    STA.L V2_BO_Kulma
    LDA.W #!V2_BO_LahtoAika
    STA.L V2_BO_Vaaraton
    JMP V2_BO_Kiertamaan
  .paluu:
    RTS

V2_BO_T_Sylkee:
    LDX.W EnemyIndex
    JSR.W (Botwoon_headFunction,X)
    LDA.W Botwoon_headFunction
    CMP.W #Function_Botwoon_Head_MovingAround
    BNE .paluu
    LDA.W #Function_Botwoon_MovingAround
    STA.W Botwoon_function
    JMP V2_BO_Kiertamaan
  .paluu:
    RTS

; Ui suuntaan V2_BO_Kulma. Palauttaa C = 1, jos pää osui alueen reunaan.
V2_BO_Ui:
    LDA.W #$0140
    SEC
    SBC.L V2_BO_Kulma
    AND.W #$00FF
    STA.L Botwoon_targetHoleAngle
    JSR.W MoveBotwoonAccordingToSpeedAndAngleToTargetHole
    LDY.W #$0000
    LDA.W Enemy_XPosition
    CMP.W #$0030
    BCS +
    LDA.W #$0030
    INY
+   CMP.W #$00D8
    BCC +
    LDA.W #$00D8
    INY
+   STA.W Enemy_XPosition
    LDA.W Enemy_YPosition
    CMP.W #$004C
    BCS +
    LDA.W #$004C
    INY
+   CMP.W #$00BC
    BCC +
    LDA.W #$00BC
    INY
+   STA.W Enemy_YPosition
    PHY
    JSR.W Function_Botwoon_Head_MovingAround
    JSR V2_BO_Vartalo
    PLA
    CMP.W #$0001
    RTS

; --- Happopilvet -----------------------------------------------------------------
V2_BO_Pilvet:
    LDA.L Botwoon_bodyHiddenFlag        ; häntä on näkyvissä
    BNE .vanhat
    LDA.W Botwoon_function
    CMP.W #Function_Botwoon_Spitting
    BEQ .vanhat
    LDA.L V2_BO_PilviLaskuri
    INC
    STA.L V2_BO_PilviLaskuri
    CMP.W #!V2_BO_PilviVali
    BCC .vanhat
    LDA.W #$0000
    STA.L V2_BO_PilviLaskuri
    JSR V2_BO_UusiPilvi
  .vanhat:
    LDX.W #(!BO_Pilvia-1)*2
  .pilvi:
    LDA.L V2_BO_PilviAika,X
    BEQ .seuraava
    DEC
    STA.L V2_BO_PilviAika,X
    BEQ .seuraava
    JSR V2_BO_PiirraPilvi
  .seuraava:
    DEX
    DEX
    BPL .pilvi
    RTS

V2_BO_UusiPilvi:
    LDA.L Botwoon_projectileIndices
    TAY
    LDA.W EnemyProjectile_YPositions,Y
    CMP.W #!BO_Matala
    BCC .etsi
    LDX.W #(!BO_Pilvia-1)*2             ; lattian tasolla saa olla vain yksi
-   LDA.L V2_BO_PilviAika,X
    BEQ +
    LDA.L V2_BO_PilviY,X
    CMP.W #!BO_Matala
    BCS .paluu
+   DEX
    DEX
    BPL -
  .etsi:
    LDX.W #(!BO_Pilvia-1)*2
-   LDA.L V2_BO_PilviAika,X
    BEQ .vapaa
    DEX
    DEX
    BPL -
  .paluu:
    RTS
  .vapaa:
    LDA.W #!V2_BO_PilviAika
    STA.L V2_BO_PilviAika,X
    LDA.W EnemyProjectile_XPositions,Y
    STA.L V2_BO_PilviX,X
    LDA.W EnemyProjectile_YPositions,Y
    STA.L V2_BO_PilviY,X
    RTS

; A = ruutuja jäljellä, X = pilvi. Vaaraton pilvi vilkkuu.
V2_BO_PiirraPilvi:
    CMP.W #!V2_BO_PilviSyttyy
    BCC .vaaraton
    CMP.W #!V2_BO_PilviAika-!V2_BO_PilviSyttyy
    BCS .vaaraton
    PHA
    TXA                                 ; osuma tarkistetaan joka toisella ruudulla, pilvet vuorotellen
    LSR
    EOR.W NMI_FrameCounter
    LSR
    BCS +
    JSR V2_BO_PilviOsuuko
+   PLA
    LDY.W #$0008                        ; kolme palaa
    BRA .piirra
  .vaaraton:
    LDY.W #$0000                        ; vain ylin pala
    BIT.W #$0002
    BNE .paluu
  .piirra:                              ; kuin V2_BO_Sprite, mutta kaikki palat kerralla: paikka on Y * 256 + X
    LSR #2
    AND.W #$0003
    CLC
    ADC.W #!BO_PilviLaatta
    STA.B DP_Temp14
    LDA.L V2_BO_PilviY,X
    XBA
    ORA.L V2_BO_PilviX,X
    STA.B DP_Temp12
    PHX
    LDX.W OAMStack
    CPX.W #$0200-8
    BCS .taynna
    SEC
    SBC.W #$0704
    STA.W OAMLow,X
    LDA.B DP_Temp14
    STA.W OAMLow+2,X
    TYA
    BEQ .loppu
    LDA.B DP_Temp12
    SEC
    SBC.W #$0108
    STA.W OAMLow+4,X
    ADC.W #$0007                        ; C = 1, joten + 8
    STA.W OAMLow+8,X
    LDA.B DP_Temp14
    STA.W OAMLow+10,X
    EOR.W #$0002
    STA.W OAMLow+6,X
  .loppu:
    TYA
    CLC
    ADC.W #$0004
    ADC.W OAMStack
    STA.W OAMStack
  .taynna:
    PLX
  .paluu:
    RTS

V2_BO_PilviOsuuko:
    LDA.W SamusInvincibilityTimer
    BNE .paluu
    LDA.L V2_BO_PilviX,X
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W #!BO_PilviSade
    BMI +
    CMP.W SamusXRadius
    BCS .paluu
+   LDA.L V2_BO_PilviY,X
    SEC
    SBC.W SamusYPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W #!BO_PilviSade
    BMI +
    CMP.W SamusYRadius
    BCS .paluu
+   PHX
    LDA.W #!V2_BO_PilviVahinko
    JSL Suit_Damage_Division
    JSL Deal_A_Damage_to_Samus
    PLX
    LDA.W #$0060
    STA.W SamusInvincibilityTimer
    LDA.W #$0005
    STA.W SamusKnockbackTimer
    LDY.W #$0000                        ; poispäin pilvestä
    LDA.L V2_BO_PilviX,X
    CMP.W SamusXPosition
    BCS +
    INY
+   STY.W KnockbackXDirection
  .paluu:
    RTS

; --- Virta -----------------------------------------------------------------------
V2_BO_VirtaRuutu:
    LDA.L V2_BO_Tila                    ; uusi veto ei ala syöksyn eikä pökerryksen aikana
    CMP.W #!BO_Varoittaa
    BEQ .seis
    CMP.W #!BO_Syoksyy
    BEQ .seis
    CMP.W #!BO_Pokerryksissa
    BNE +
  .seis:
    RTS
+   LDA.L V2_BO_Virta
    DEC
    STA.L V2_BO_Virta
    BPL +
    LDY.W #!V2_BO_VirtaVali+!V2_BO_VirtaVaro+!V2_BO_VirtaAika
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE ++
    LDY.W #!V2_BO_VirtaRaivo+!V2_BO_VirtaVaro+!V2_BO_VirtaAika
++  TYA
    STA.L V2_BO_Virta
  .paluu:
    RTS
+   CMP.W #!V2_BO_VirtaVaro+!V2_BO_VirtaAika
    BEQ .varoitus
    BCS .paluu
    CMP.W #!V2_BO_VirtaAika
    BCS .kuplat
    PHA                                 ; veto: 256 = pikseli ruudussa
    LDA.W #!V2_BO_VirtaVoima
    EOR.L V2_BO_Suunta
    XBA
    PHA
    AND.W #$FF00
    STA.W ExtraSamusXSubDisplacement
    PLA
    AND.W #$00FF
    BIT.W #$0080
    BEQ ++
    ORA.W #$FF00
++  STA.W ExtraSamusXDisplacement
    PLA
    LDY.W #$000E                        ; vedon aikana kaksi vanaa riittää
    BRA +
  .kuplat:
    LDY.W #$001E
+   ASL
    EOR.L V2_BO_Suunta                  ; laskuri pienenee: käännä kulkusuunta
    EOR.W #$FFFF
    STA.B DP_Temp12
    PHX
    LDX.W OAMStack                      ; sama kuin V2_BO_Sprite, mutta 16 kuplaa kerralla
    CPX.W #$0200-16*4+1
    BCS .taynna
  .kupla:
    LDA.B DP_Temp12
    CLC
    ADC.W .x,Y
    AND.W #$00FF
    CMP.W #$0020
    BCC +
    CMP.W #$00E8
    BCS +
    ORA.W .y,Y
    STA.W OAMLow,X
    LDA.W #!BO_Kupla
    STA.W OAMLow+2,X
    INX
    INX
    INX
    INX
+   DEY
    DEY
    BPL .kupla
    STX.W OAMStack
  .taynna:
    PLX
    RTS
  .varoitus:
    LDY.W #$0000
    JSL GenerateRandomNumber
    BIT.W #$0010
    BEQ +
    DEY
+   TYA
    STA.L V2_BO_Suunta
    LDA.W #!BO_Aani_Virta
    JSL QueueSound_Lib2_Max6
    RTS
  .x:                                   ; neljä neljän kuplan vanaa
    dw   0,   7,  14,  21, 130, 137, 144, 151,  60,  67,  74,  81, 190, 197, 204, 211
  .y:                                   ; ylätavussa, kuten OAMissa
    dw $5400, $5600, $5400, $5200, $7400, $7200, $7400, $7600, $9400, $9600, $9400, $9200, $B400, $B200, $B400, $B600
warnpc !ROM_V2_BO_Oma_Loppu+1
