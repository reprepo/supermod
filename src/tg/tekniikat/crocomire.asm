; tila 1536
; Crocomire quick kill: monta osumaa samaan suun avautumiseen.
;
; Crocomirella ei ole energiaa: jokainen osuma auki olevaan suuhun lisää askelia taaksepäin (ohjus 1, lataussäde 2, super 3).
; Ensimmäinen osuma sulkee suun, mutta vasta 8 ruudun päästä. Sen aikana perille ehtii toinen ohjus tai super. Mitä useampi osuu, sitä
; harvemmin hänen tarvitsee avata suutaan: 22 askelta vie yksittäisillä ohjuksilla 22 työntöä, pareilla 11 ja ohjuksella ja superilla 6.
; Tekniikka laskee siis työnnöt. Aikaa ei voi verrata, koska hänen hyökkäyksensä ovat arpaa.
;
; Huoneessa ei ole siltaa: perille työnnetty Crocomire uppoaa lattian taakse. Pelin kuolinnäytös ja voittolippu eivät tule.

!CC_Askel   = 20                        ; pikseliä askelta kohti
!CC_Perilla = 740
!CC_Vara    = 48                        ; näin paljon alkupaikastaan hän voi astua eteenpäin
!CC_Uusinta = 90
!CC_Tyhjana = 120                       ; ruutuja ammusten loppumisesta: viimeinen ehtii osua
!CC_Vasen   = 48                        ; vapaa taso: tämän vasemmalla puolella huone alkaa alusta, kun hän on poissa

CC_Vaihe    = !TG_TekniikanMuisti       ; 0 = alustus, 1 = odottaa viivaa, 2 = taistelu, 3 = uppoaa, 4 = häviää, 5 = poissa, 6 = epäonnistui
CC_Aika     = !TG_TekniikanMuisti+2     ; ruutuja vaiheen alusta
CC_Tyonnot  = !TG_TekniikanMuisti+4
CC_Osumat   = !TG_TekniikanMuisti+6     ; askelia, jotka on ansaittu edellisen työnnön jälkeen
CC_EdLaskuri = !TG_TekniikanMuisti+8
CC_Taakse   = !TG_TekniikanMuisti+10    ; hän on perääntymässä
CC_Loppu    = !TG_TekniikanMuisti+12    ; ruutuja siitä, kun ammukset loppuivat

TG_crocomire:
    %TG_Tekniikka(!Morph, 0, 30, 0, 0, CC_Ruutu, CC_Yritys)
    dw .o1, .o2, .o3, .o4, 0
  .o1: db "SHOOT HIS OPEN MOUTH.",!N_Rivi,"HIT IT WITH TWO MISSILES",!N_Rivi,"BEFORE IT CLOSES",0
  .o2: db "TWO MISSILES EACH TIME",!N_Rivi,"THE MOUTH OPENS.",!N_Rivi,"YOU HAVE 9 PUSHES",0
  .o3: db "NOW THE WHOLE WAY.",!N_Rivi,"15 PUSHES, 45 MISSILES",0
  .o4: db "ONLY 7 PUSHES. FIRE",!N_Rivi,"A MISSILE AND A SUPER",!N_Rivi,"RIGHT AFTER IT",0
CC_Askelia:                             ; 13 tavua kukin
    db "STEPS BACK 1",0,"STEPS BACK 2",0,"STEPS BACK 3",0,"STEPS BACK 4",0,"STEPS BACK 5",0,"STEPS BACK 6",0
CC_Jaljella:                            ; 15 tavua kukin
    db "PUSHES LEFT  0",0,"PUSHES LEFT  1",0,"PUSHES LEFT  2",0,"PUSHES LEFT  3",0,"PUSHES LEFT  4",0,"PUSHES LEFT  5",0
    db "PUSHES LEFT  6",0,"PUSHES LEFT  7",0,"PUSHES LEFT  8",0,"PUSHES LEFT  9",0,"PUSHES LEFT 10",0,"PUSHES LEFT 11",0,"PUSHES LEFT 12",0,"PUSHES LEFT 13",0,"PUSHES LEFT 14",0
CC_EiTyontoja: db "OUT OF PUSHES",0
CC_EiAmmuksia: db "OUT OF AMMO",0
CC_Alkuun:     db "GO LEFT TO TRY AGAIN",0

CC_Alkupaikat: dw 300, 480, 300, 300
CC_Raja:       dw 0, 9, 15, 7           ; työntöjä
CC_Ohjuksia:   dw 30, 30, 45, 12
CC_Supereita:  dw 10, 0, 0, 10

CC_Yritys:
    LDA.W #$0002
    JSR CC_Vaiheeseen
CC_Ammukset:
    JSL TG_TasoX
    LDA.W CC_Ohjuksia,X
    STA.W Missiles
    STA.W MaxMissiles
    LDA.W CC_Supereita,X
    STA.W SuperMissiles
    STA.W MaxSuperMissiles
    RTL

; A = uusi vaihe.
CC_Vaiheeseen:
    STA.L CC_Vaihe
    LDA.W #$0000
    STA.L CC_Aika
    RTS

CC_Ruutu:
    LDA.W #$0101                                ; Crocomire sulkee huoneensa kaksi ensimmäistä ruutua ja siirtää kameraa
    STA.L Scrolls
    STA.L Scrolls+2
    STZ.W CameraDistanceIndex
    LDA.L CC_Vaihe
    ASL
    TAX
    JSR.W (.vaiheet,X)
    LDA.L CC_Aika
    INC
    STA.L CC_Aika
    RTL
  .vaiheet:
    dw CC_Alustus, CC_Odottaa, CC_Taistelu, CC_Uppoaa, CC_Haviaa, CC_Poissa, CC_Epaonnistui

CC_Alustus:
    LDA.L CC_Aika
    BNE .toinen
    JSL CC_Ammukset
    LDA.W CC_Alkupaikat,X
    STA.W Enemy_XPosition
    LDA.L TG_Paluulla                           ; maaliovelta tultaessa hän on jo poissa
    BEQ +
    LDA.W #$0004
    STA.L CC_Vaihe
    JMP CC_Haviaa
+   LDA.W #$0000
    JSL TG_PomonTausta
    RTS
  .toinen:
    LDA.W #$0001
    JSL TG_PomonTausta
    LDA.W #$0001
    STA.L CC_Vaihe
CC_Odottaa:
    RTS

CC_Taistelu:
    JSL TG_TasoX
    CPX.W #$0000
    BNE +
    JSL CC_Ammukset
+   CPX.W #$0004                                ; tasoilla 1 ja 2 hän ei sylje tulipalloja, jotka pysäyttävät ohjukset
    BCS +
    LDA.W Crocomire_fightFunctionIndex
    CMP.W #$0008
    BNE +
    LDA.W #$0006
    STA.W Crocomire_fightFunctionIndex
    LDA.W #InstList_Crocomire_StepForward+2     ; ohi arvonnasta, joka aloittaisi tulipallot
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
+   LDA.W CC_Alkupaikat,X
    SEC
    SBC.W #!CC_Vara
    CMP.W Enemy_XPosition
    BCC +
    STA.W Enemy_XPosition
+   LDA.W Enemy_XPosition
    CMP.W #!CC_Perilla
    BCC +
    JMP .perilla
+   LDA.W Crocomire_stepCounter
    TAY
    SEC
    SBC.L CC_EdLaskuri
    BMI +
    CLC
    ADC.L CC_Osumat
    STA.L CC_Osumat
+   TYA
    STA.L CC_EdLaskuri
    LDA.W Enemy_instList
    CMP.W #InstList_Crocomire_StepBack
    BCC .eiTaakse
    CMP.W #InstList_Crocomire_WaitForFirstSecondDamage
    BCS .eiTaakse
    LDA.L CC_Taakse
    BNE .paluu
    INC
    STA.L CC_Taakse
    JMP CC_Tyonto
  .eiTaakse:
    LDA.W #$0000
    STA.L CC_Taakse
    CPX.W #$0000
    BEQ .paluu
    LDY.W #CC_EiTyontoja
    LDA.L CC_Tyonnot
    CMP.W CC_Raja,X
    BCS .virhe
    LDA.W Missiles
    ORA.W SuperMissiles
    BEQ +
    LDA.W #$0000
    STA.L CC_Loppu
    RTS
+   LDA.L CC_Loppu
    INC
    STA.L CC_Loppu
    CMP.W #!CC_Tyhjana
    BCC .paluu
    LDY.W #CC_EiAmmuksia
  .virhe:
    TYA
    JSL TG_VirheTeksti
    LDA.W #$0006
    JMP CC_Vaiheeseen
  .paluu:
    RTS

  .perilla:
    CPX.W #$0000
    BNE +
    LDA.W #CC_Alkuun
    JSL TG_Palaute
    BRA ++
+   JSL TG_MaaliSaavutettu
++  LDA.W #$0052                                ; pelin oma lopputila, jossa hän ei tee mitään
    STA.W Crocomire_deathSequenceIndex
    LDA.W Enemy_properties
    ORA.W #$0500                                ; kädet ja kieli ovat spritejä: ne eivät uppoa lattian taakse vaan katoavat
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40
    ORA.W #$0500
    STA.W Enemy_properties+$40
    LDA.W #$0025
    JSL QueueSound_Lib2_Max6
    LDA.W #$0003
    JMP CC_Vaiheeseen

; Hän lähti perääntymään: yksi työntö. X = taso.
CC_Tyonto:
    LDA.L CC_Tyonnot
    INC
    STA.L CC_Tyonnot
    CPX.W #$0000
    BEQ .vapaa
    LDA.W CC_Raja,X
    SEC
    SBC.L CC_Tyonnot
    STA.B DP_Temp12
    ASL
    ASL
    ASL
    ASL
    SEC
    SBC.B DP_Temp12
    CLC
    ADC.W #CC_Jaljella
    JSL TG_Palaute
    BRA .nollaa
  .vapaa:
    LDA.L CC_Osumat
    BEQ .nollaa
    CMP.W #$0007
    BCC +
    LDA.W #$0006
+   DEC
    STA.B DP_Temp12
    ASL
    CLC
    ADC.B DP_Temp12
    ASL
    ASL
    CLC
    ADC.B DP_Temp12
    CLC
    ADC.W #CC_Askelia
    PHA
    CMP.W #CC_Askelia+13
    BCC +
    JSL TG_Suoritus
    BRA ++
+   JSL TG_Virhe
++  PLA
    JSL TG_Palaute
  .nollaa:
    LDA.W #$0000
    STA.L CC_Osumat
    RTS

CC_Uppoaa:
    LDA.W Enemy_YPosition
    CLC
    ADC.W #$0003
    STA.W Enemy_YPosition
    PHB
    PEA.W $A4A4                                 ; rutiini lukee taulukkonsa omasta pankistaan
    PLB
    PLB
    LDX.W #$0000
    JSL UpdateCrocomireBG2Scroll
    PLB
    LDA.L CC_Aika
    CMP.W #42
    BCC .paluu
    LDA.W #$0004
    STA.L CC_Vaihe
    LDA.W #$FFFF                                ; CC_Ruutu kasvattaa sen nollaan
    STA.L CC_Aika
  .paluu:
    RTS

; Taustakerros tyhjäksi kahdessa osassa, ja vihollinen pois.
CC_Haviaa:
    LDA.L CC_Aika
    BNE .toinen
    LDA.W Enemy_properties
    ORA.W #$0700
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40
    ORA.W #$0700
    STA.W Enemy_properties+$40
    LDA.W #$0052
    STA.W Crocomire_deathSequenceIndex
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
    LDA.W #$0005
    STA.L CC_Vaihe
    RTS

; Vapaalla tasolla ei ole maalia, joten viiva ei aloita alusta.
CC_Poissa:
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.W SamusXPosition
    CMP.W #!CC_Vasen
    BCS .paluu
    JSL TG_UusiYritys
  .paluu:
    RTS

CC_Epaonnistui:
    LDA.L CC_Aika
    CMP.W #!CC_Uusinta
    BNE .paluu
    JSL TG_UusiYritys
  .paluu:
    RTS

; Pelissä hän syöksyy jokaisella askeleella, kun piikkiseinä on lähellä (x < 768). Harjoitteluhuoneessa ei ole piikkejä.
; Palauttaa N = 1, jos syöksy alkaa.
CC_Piikkiseina:
    LDA.L TG_Tila
    BEQ +
    LDA.W #$0000
    RTL
+   LDA.W Enemy_XPosition
    CMP.L CrocomireConstants_XThresholdSpikeWall
    RTL

pushpc
org FightAI_Crocomire_6_SteppingForward_step    ; LDA.W Enemy.XPosition : CMP.W CrocomireConstants_XThresholdSpikeWall
    JSL CC_Piikkiseina
    NOP
    NOP
assert pc() == FightAI_Crocomire_6_SteppingForward_step+6
pullpc
