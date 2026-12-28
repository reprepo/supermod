; Vaikeutettu Botwoon. Reiästä reikään uiminen ja sylky ovat alkuperäisiä.
; - Kun pomo on piilossa, huone sammuu.
; - Raivossa pomo ei enää palaa reikiin: se kiertelee ylhäällä ja ui sitten renkaaksi huoneen keskelle tai Samuksen ympärille.
;   Paikka arvotaan joka kerralla, ja kuplat näyttävät sen ennalta. Renkaasta pomo sylkee energiapalloja joka suuntaan.
; - Vartalo on vajaa puolet renkaasta, joten ulos pääsee aukosta. Renkaan alaosa kulkee lattian sisässä.

!BO_Kappale     = 5
!BO_Aani_Kuplat = $000F                 ; kirjasto 2
!BO_Aani_Pomo   = $007C
!BO_Kupla       = $3C41                 ; laatta ja ominaisuudet säteen kirkkailla väreillä. Kupla sykkii: tämä ja seuraava laatta
!BO_PalloLaatta = $3FC8                 ; laatta ja ominaisuudet: pomon oma sylky
!BO_Palloja     = 16                    ; kaksi kahdeksan pallon ryhmää
!BO_PalloSade   = 3
!BO_Matala      = $0098                 ; tätä alempaa noustaan jyrkästi
!BO_Lattia      = $00CC                 ; tätä alempana oleva osa on lattian sisässä
!BO_Askel        = 4                    ; pään suurin askel akselia kohti, kun se siirtyy renkaaseen
!BO_Lahella     = $0040                 ; renkaaseen käännytään tällä etäisyydellä keskipisteestä

; Tilat
!BO_Reiat       = 0                     ; alkuperäinen toiminta
!BO_Piilossa    = 2
!BO_Kiertaa     = 4
!BO_Lahestyy    = 6
!BO_Rengas      = 8

V2_BO_Tila       = !V2_PomonMuisti+$00
V2_BO_Ajastin    = !V2_PomonMuisti+$02
V2_BO_Odotettu   = !V2_PomonMuisti+$04  ; tämä käynti piilossa on jo odotettu
V2_BO_Kulma      = !V2_PomonMuisti+$08  ; uintisuunta: 0 = ylös, $40 = oikealle
V2_BO_Reitti     = !V2_PomonMuisti+$0A
V2_BO_KeskiX     = !V2_PomonMuisti+$0C  ; renkaan keskipiste
V2_BO_KeskiY     = !V2_PomonMuisti+$0E
V2_BO_Sade       = !V2_PomonMuisti+$10
V2_BO_Paikka     = !V2_PomonMuisti+$12  ; pään paikka renkaalla: 0 = ylhäällä, $40 = oikealla
V2_BO_Sylkyyn    = !V2_PomonMuisti+$14  ; ruutuja seuraavaan sylkyyn
V2_BO_Ryhma      = !V2_PomonMuisti+$16  ; palloryhmä, jota sylky käyttää: 0 tai 2
V2_BO_RyhmanKulma = !V2_PomonMuisti+$18 ; kaksi ryhmää: ensimmäisen pallon suunta
V2_BO_PalloX     = !V2_PomonMuisti+$1C  ; 256 = pikseli
V2_BO_PalloY     = !V2_PomonMuisti+$3C  ; 0 = ei palloa

; === Kytkennät ===============================================================
org EnemyHeaders_Botwoon+$12            ; initAI
    dw V2_BO_Init
org EnemyHeaders_Botwoon+$18            ; mainAI
    dw V2_BO_Main
org EnemyHeaders_Botwoon+$20            ; aika on pysähdyksissä. Alkuperäisellä pomolla ei ole tätä
    dw V2_BO_AikaSeis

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
    BRA .alkuperainen
  .elossa:
    LDA.L V2_Vaihe
    BNE +
    LDA.W #!V2_BO_PimeysAlku
    LDY.W #!BO_Kappale
    JSL V2_Alkupimeys
+   LDA.L V2_BO_Tila
    TAX
    JSR.W (.tilat,X)
    JSR V2_BO_Pallot
    LDX.W EnemyIndex
    JSR.W BotwoonHealthBasedPaletteHandling
    RTL
  .tilat:
    dw V2_BO_T_Reiat, V2_BO_T_Piilossa, V2_BO_T_Kiertaa, V2_BO_T_Lahestyy, V2_BO_T_Rengas

; Varatankki täyttyy tai X-Ray on käytössä: pomon oma rutiini ei kulje, mutta itse piirretyt pallot ja kuplat näkyvät.
V2_BO_AikaSeis:
    LDA.L BR_Vaikea
    BEQ .paluu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
    LDA.L V2_BO_Tila
    CMP.W #!BO_Lahestyy
    BNE +
    JSR V2_BO_RenkaanKuplat
+   JSR V2_BO_Pallot
  .paluu:
    RTL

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
    LDA.L V2_BO_Odotettu                ; tämä käynti on jo odotettu
    BNE .aja
    JMP V2_BO_Piiloon
  .aja:
    JSR.W (Botwoon_function,X)
    LDA.L Botwoon_headHiddenFlag
    BNE +
    LDA.W #$0000
    STA.L V2_BO_Odotettu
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
    LDA.W #$0001
    STA.L V2_BO_Odotettu
    LDA.W #!BO_Piilossa
    STA.L V2_BO_Tila
    LDA.W #$FFFF                        ; odotus alkaa, kun häntäkin on piilossa
    STA.L V2_BO_Ajastin

V2_BO_T_Piilossa:
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
    LDA.W #InstList_Botwoon_Hide
    JSR V2_BO_PaanKuva
    JSR V2_BO_Vartalo
    LDA.L V2_BO_Ajastin
    BPL .odottaa
    LDA.L Botwoon_bodyHiddenFlag
    BEQ .paluu
    LDA.L V2_Vaihe
    BNE +
    INC
    STA.L V2_Vaihe
    LDA.W #!V2_BO_RaivonHiljaisuus
    BRA .sammuta
+   LDA.W Enemy_health
    CMP.W #!V2_BO_RaivoRaja
    BCS .tavallinen
    LDA.W #!V2_BO_RaivonHiljaisuus
    LDY.W #!BO_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!V2_BO_RaivonHiljaisuus
    BRA .sammuta
  .tavallinen:
    LDA.W #!V2_BO_Odotus
  .sammuta:
    STA.L V2_BO_Ajastin
    LDA.W #$7FFF
    JSL V2_ValoPois
  .paluu:
    RTS
  .odottaa:
    DEC
    STA.L V2_BO_Ajastin
    BNE .paluu
    JSL V2_ValoPaalle                   ; pomo tulee ulos
    LDA.L V2_Hiljaisuus
    BEQ +
    LDA.W #$0001                        ; musiikki alkaa samalla
    STA.L V2_Hiljaisuus
+   LDA.W #!BO_Reiat
    STA.L V2_BO_Tila
    RTS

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
    PHA
    LDA.W EnemyProjectile_YPositions,Y  ; renkaan alaosa kulkee lattian sisässä
    CMP.W #!BO_Lattia
    PLA
    BCC ++
    ORA.W #$0010
++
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
    JSR V2_BO_UiReittia
    LDA.L V2_BO_Ajastin
    DEC
    STA.L V2_BO_Ajastin
    BPL .paluu

    JSL GenerateRandomNumber            ; paikka arvotaan. Alin bitti vuorottelee
    BIT.W #$0010
    BEQ .samus
    LDA.W #$0080
    STA.L V2_BO_KeskiX
    LDA.W #!V2_BO_RengasKeskiY
    BRA .paikka
  .samus:
    LDA.W SamusXPosition                ; koko rengas mahtuu seinien väliin
    CMP.W #!V2_BO_RengasSade+$28
    BCS +
    LDA.W #!V2_BO_RengasSade+$28
+   CMP.W #$00D8-!V2_BO_RengasSade
    BCC +
    LDA.W #$00D8-!V2_BO_RengasSade
+   STA.L V2_BO_KeskiX
    LDA.W SamusYPosition
    CMP.W #!V2_BO_RengasSade+$4C
    BCS +
    LDA.W #!V2_BO_RengasSade+$4C
+   CMP.W #$00BB
    BCC .paikka
    LDA.W #$00BB
  .paikka:
    STA.L V2_BO_KeskiY
    LDA.W #!V2_BO_RengasVaro
    STA.L V2_BO_Ajastin
    LDA.W #!BO_Lahestyy
    STA.L V2_BO_Tila
    LDA.W #!BO_Aani_Kuplat
    JSL QueueSound_Lib2_Max6
  .paluu:
    RTS

V2_BO_UiReittia:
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
    BRA V2_BO_UiKohti
  .pisteet:
    dw $0048,$005C, $00C0,$0054, $00C8,$0074, $0050,$0078

; A = suunta, johon pää kääntyy vähitellen.
V2_BO_UiKohti:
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
    LDA.W #$0002
    STA.W Enemy_layer
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
    JSR V2_BO_KuvanSuunta
    LDA.W InstListPointers_Botwoon,Y
    JSR V2_BO_PaanKuva
    JSR V2_BO_Vartalo
    PLA
    CMP.W #$0001
    RTS

; Palauttaa Y = paikka pään kuvien taulukossa. Pelin oma valinta jättää kuvan ennalleen, kun pomo ui tasan vasemmalle:
; pää katsoisi yläreunassa taaksepäin.
V2_BO_KuvanSuunta:
    LDA.L V2_BO_Kulma
    CLC
    ADC.W #$0010
    AND.W #$00E0
    LSR #4
    TAY
    RTS

; A = uusi paikka, Y = nykyinen. Palauttaa uuden paikan enintään !BO_Askel pikselin päästä nykyisestä. X säilyy.
; Renkaan säde on alussa arvio, joten pää hyppäisi renkaaseen siirtyessään.
V2_BO_Tasaa:
    STY.B DP_Temp12
    SEC
    SBC.B DP_Temp12
    BMI .taakse
    CMP.W #!BO_Askel+1
    BCC .valmis
    LDA.W #!BO_Askel
    BRA .valmis
  .taakse:
    CMP.W #-!BO_Askel
    BCS .valmis
    LDA.W #-!BO_Askel
  .valmis:
    CLC
    ADC.B DP_Temp12
    RTS

; --- Rengas ----------------------------------------------------------------------
; Kuplat näyttävät renkaan. Kun varoitusaika on kulunut, pää ui kohti renkaan reunaa.
V2_BO_T_Lahestyy:
    JSR V2_BO_RenkaanKuplat
    LDA.L V2_BO_Ajastin
    BEQ .kohti
    DEC
    STA.L V2_BO_Ajastin
    JMP V2_BO_UiReittia
  .kohti:
    LDA.L V2_BO_KeskiX
    SEC
    SBC.W Enemy_XPosition
    STA.B DP_Temp12
    LDA.L V2_BO_KeskiY
    SEC
    SBC.W Enemy_YPosition
    STA.B DP_Temp14
    LDA.B DP_Temp12                     ; onko pää jo lähellä: neliö riittää
    CLC
    ADC.W #!BO_Lahella
    CMP.W #!BO_Lahella*2
    BCS +
    LDA.B DP_Temp14
    CLC
    ADC.W #!BO_Lahella
    CMP.W #!BO_Lahella*2
    BCC .renkaaseen
+   JSL CalculateAngleOf_12_14_Offset
    SEC
    SBC.W #$0018                        ; keskipiste jää oikealle: rengas kiertää myötäpäivään
    AND.W #$00FF
    JMP V2_BO_UiKohti
  .renkaaseen:
    LDA.B DP_Temp12                     ; säde alussa: arvio etäisyydestä, pitempi + 3/8 lyhyemmästä
    BPL +
    EOR.W #$FFFF
    INC
+   STA.B DP_Temp16
    LDA.B DP_Temp14
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.B DP_Temp16
    BCS +
    PHA
    LDA.B DP_Temp16
    PLX
    STX.B DP_Temp16
+   PHA                                 ; $16 = lyhyempi
    LDA.B DP_Temp16
    ASL
    ADC.B DP_Temp16
    LSR #3
    STA.B DP_Temp16
    PLA
    CLC
    ADC.B DP_Temp16
    STA.L V2_BO_Sade
    JSL CalculateAngleOf_12_14_Offset   ; suunta päästä keskipisteeseen: vastakkainen on pään paikka
    CLC
    ADC.W #$0080
    AND.W #$00FF
    STA.L V2_BO_Paikka
    LDA.W #!V2_BO_RengasAika
    STA.L V2_BO_Ajastin
    LDA.W #!V2_BO_SylkyVali
    STA.L V2_BO_Sylkyyn
    LDA.W #!BO_Rengas
    STA.L V2_BO_Tila
    LDA.W #!BO_Aani_Pomo
    JSL QueueSound_Lib2_Max6

V2_BO_T_Rengas:
    LDA.L V2_BO_Sade                    ; säde muuttuu vähitellen oikeaksi
    CMP.W #!V2_BO_RengasSade
    BEQ ++
    BCC +
    DEC
    DEC
    CMP.W #!V2_BO_RengasSade
    BCS ++
    LDA.W #!V2_BO_RengasSade
    BRA ++
+   INC
++  STA.L V2_BO_Sade
    LDA.L V2_BO_Paikka
    CLC
    ADC.W #!V2_BO_RengasNopeus
    AND.W #$00FF
    STA.L V2_BO_Paikka
    PHA
    CLC
    ADC.W #$0040
    AND.W #$00FF
    STA.L V2_BO_Kulma
    PLA
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR .kertaaSade
    CLC
    ADC.L V2_BO_KeskiX
    LDY.W Enemy_XPosition
    JSR V2_BO_Tasaa
    STA.W Enemy_XPosition
    LDA.L SineCosineTables_NegativeCosine_SignExtended,X
    JSR .kertaaSade
    CLC
    ADC.L V2_BO_KeskiY
    LDY.W Enemy_YPosition
    JSR V2_BO_Tasaa
    STA.W Enemy_YPosition

    LDA.W #$0002                        ; pään kuva
    STA.W Enemy_layer
    JSR V2_BO_KuvanSuunta
    LDA.W Enemy_YPosition
    CMP.W #!BO_Lattia
    BCC .nakyy
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
    LDA.W #InstList_Botwoon_Hide
    BRA .kuva
  .nakyy:
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
    LDA.L V2_BO_Sylkyyn
    CMP.W #!V2_BO_SylkyVaro
    BCC .suuAuki
    LDA.W InstListPointers_Botwoon,Y
    BRA .kuva
  .suuAuki:
    LDA.W InstListPointers_Botwoon_spit,Y
  .kuva:
    JSR V2_BO_PaanKuva
    JSR V2_BO_Vartalo

    LDA.L V2_BO_Sylkyyn
    DEC
    BPL +
    LDA.W #$0000
+   STA.L V2_BO_Sylkyyn
    BNE +
    LDA.W Enemy_YPosition               ; lattian sisältä ei syljetä: odota, että pää nousee
    CMP.W #!BO_Lattia-$10
    BCS +
    JSR V2_BO_SyljeJokaSuuntaan
+   LDA.L V2_BO_Ajastin
    BEQ .poistuu
    DEC
    STA.L V2_BO_Ajastin
    RTS
  .poistuu:
    LDA.L V2_BO_Paikka                  ; renkaasta lähdetään ylös, vasemmalta puolelta
    CMP.W #$00C0
    BCC +
    JMP V2_BO_Kiertamaan
+   RTS
  .kertaaSade:                          ; A = -256...256, palauttaa A * säde / 256. X säilyy
    PHP
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #$0100
    BCC +
    LDA.W #$00FF
+   SEP #$20
    STA.W $4202
    LDA.L V2_BO_Sade
    STA.W $4203
    REP #$20
    PHA
    PLA
    LDA.W $4216
    CLC
    ADC.W #$0080
    XBA
    AND.W #$00FF
    PLP
    BPL +
    EOR.W #$FFFF
    INC
+   RTS

; Kahdeksan kuplaa pyörii renkaan paikalla.
V2_BO_RenkaanKuplat:
    LDA.W #!V2_BO_RengasSade
    STA.L V2_BO_Sade
    LDA.W NMI_FrameCounter
    AND.W #$0004
    LSR #2
    ADC.W #!BO_Kupla                    ; LSR jätti C = 0
    STA.B DP_Temp16
    LDY.W #$00E0
  .kupla:
    TYA
    CLC
    ADC.W NMI_FrameCounter
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_NegativeCosine_SignExtended,X
    JSR V2_BO_T_Rengas_kertaaSade
    CLC
    ADC.L V2_BO_KeskiY
    CMP.W #!BO_Lattia
    BCS .seuraava
    SBC.W #$0003
    STA.B DP_Temp14
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR V2_BO_T_Rengas_kertaaSade
    CLC
    ADC.L V2_BO_KeskiX
    SEC
    SBC.W #$0004
    LDX.W OAMStack                      ; kuten V2_BO_Sprite, mutta nopeammin
    CPX.W #$0200
    BCS .paluu
    STA.B DP_Temp12
    LDA.B DP_Temp14
    XBA
    ORA.B DP_Temp12
    STA.W OAMLow,X
    LDA.B DP_Temp16
    STA.W OAMLow+2,X
    TXA
    CLC
    ADC.W #$0004
    STA.W OAMStack
  .seuraava:
    TYA
    SEC
    SBC.W #$0020
    TAY
    BPL .kupla
  .paluu:
    RTS

; --- Energiapallot ---------------------------------------------------------------
; Vartalo vie 13 ammuspaikkaa 18:sta, joten pallot ovat omia: ne liikutetaan, piirretään ja tarkistetaan tässä.
V2_BO_SyljeJokaSuuntaan:
    LDA.W #!V2_BO_SylkyVali
    STA.L V2_BO_Sylkyyn
    JSL GenerateRandomNumber            ; suunnat kiertyvät, joten turvapaikka vaihtuu joka kerralla
    LSR
    AND.W #$001F
    PHA
    LDA.L V2_BO_Ryhma
    EOR.W #$0002
    STA.L V2_BO_Ryhma
    TAX
    PLA
    STA.L V2_BO_RyhmanKulma,X
    TXA
    ASL #3
    TAX
    LDY.W #$0008
-   LDA.W Enemy_XPosition
    XBA
    STA.L V2_BO_PalloX,X
    LDA.W Enemy_YPosition
    XBA
    STA.L V2_BO_PalloY,X
    INX
    INX
    DEY
    BNE -
    LDA.W #!BO_Aani_Pomo
    JSL QueueSound_Lib2_Max6
    RTS

V2_BO_Pallot:
    LDX.W #(!BO_Palloja-1)*2
  .pallo:
    LDA.L V2_BO_PalloY,X
    BNE +
    JMP .seuraava
+   LDA.W TimeIsFrozenFlag
    BEQ .liikkuu
    LDA.L V2_BO_PalloX,X
    XBA
    AND.W #$00FF
    STA.B DP_Temp12
    LDA.L V2_BO_PalloY,X
    XBA
    AND.W #$00FF
    STA.B DP_Temp14
    JMP .piirra
  .liikkuu:
    TXA                                 ; suunta = ryhmän kulma + $20 * paikka ryhmässä
    AND.W #$0010
    LSR #3
    TAY
    PHX
    TYX
    LDA.L V2_BO_RyhmanKulma,X
    PLX
    STA.B DP_Temp12
    TXA
    AND.W #$000E
    ASL #4
    ADC.B DP_Temp12
    ASL
    TXY
    TAX
    LDA.L SineCosineTables_NegativeCosine_SignExtended,X
    STA.B DP_Temp14
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    STA.B DP_Temp12
    TYX
    ASL                                 ; nopeus on 1,5 pikseliä ruudussa
    CLC
    ADC.B DP_Temp12
    CMP.W #$8000
    ROR
    CLC
    ADC.L V2_BO_PalloX,X
    STA.L V2_BO_PalloX,X
    XBA
    AND.W #$00FF
    STA.B DP_Temp12
    SEC
    SBC.W #$0024                        ; seinä
    CMP.W #$00DC-$0024
    BCS .pois
    LDA.B DP_Temp14
    ASL
    CLC
    ADC.B DP_Temp14
    CMP.W #$8000
    ROR
    CLC
    ADC.L V2_BO_PalloY,X
    STA.L V2_BO_PalloY,X
    XBA
    AND.W #$00FF
    STA.B DP_Temp14
    SEC
    SBC.W #$0038                        ; katto ja lattia
    CMP.W #!BO_Lattia-$0038
    BCS .pois

    LDA.W SamusInvincibilityTimer
    BNE .piirra
    LDA.B DP_Temp12
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W #!BO_PalloSade
    BMI +
    CMP.W SamusXRadius
    BCS .piirra
+   LDA.B DP_Temp14
    SEC
    SBC.W SamusYPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W #!BO_PalloSade
    BMI +
    CMP.W SamusYRadius
    BCS .piirra
+   JSR V2_BO_PalloOsui
  .pois:
    LDA.W #$0000
    STA.L V2_BO_PalloY,X
    BRA .seuraava
  .piirra:
    LDA.B DP_Temp12
    SEC
    SBC.W #$0004
    STA.B DP_Temp12
    LDA.B DP_Temp14
    SEC
    SBC.W #$0005
    STA.B DP_Temp14
    LDA.W NMI_FrameCounter
    LSR #2
    AND.W #$0003
    CLC
    ADC.W #!BO_PalloLaatta
    JSR V2_BO_Sprite
  .seuraava:
    DEX
    DEX
    BMI +
    JMP .pallo
+   RTS

; $12 = pallon X. X säilyy.
V2_BO_PalloOsui:
    LDY.W #$0000                        ; poispäin pallosta
    LDA.B DP_Temp12
    CMP.W SamusXPosition
    BCS +
    INY
+   LDA.W #!V2_BO_SylkyVahinko
    JSL V2_SatutaSamusta
    RTS
warnpc !ROM_V2_BO_Oma_Loppu+1
