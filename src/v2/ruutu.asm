; Kevyt ruudun kulku ja piirto kahden Torizon ja HARD-Draygonin huoneissa. Nimet alkavat V2_GT_, koska rutiinit tehtiin ensin
; Golden Torizolle.

V2_GT_OmaPiirto = !V2_PomonMuisti+$04   ; bitti 0: ruudun kulki V2_GT_Viholliset. Bitit 1 ja 2: Golden ja Bomb Torizo näkyvät
V2_DR_Kerrosraja = !V2_PomonMuisti+$04  ; sama paikka: Draygon ei käytä sitä muuhun kuin tietoon, että ruutu kulki kevyttä reittiä
V2_GT_Muita     = !V2_PomonMuisti+$06   ; Samuksen alle piirrettävien ammusten määrä kertaa kaksi
V2_GT_Muut      = !V2_PomonMuisti+$08   ; ja niiden paikat, 18 sanaa

!GT_Bomb = $40                          ; Bomb Torizon vihollispaikka
!GT_Laatikko = 100                      ; näin kaukaa ammus tai Samus ei voi osua Torizoon eikä Draygoniin
!DR_PienenLaatikko = 64                 ; eikä pieneen Draygoniin
!DR_Vihollisia = 8                      ; Draygonin huoneessa: pomon neljä osaa ja neljä pientä Draygonia
!GT_Reuna         = $30                 ; osan yksikään sprite ei ole kauempana osan keskikohdasta
!GT_SpritejaOsassa = 28
!GT_Kokomuisteja = 128
!GT_Kokomuisti   = 12                   ; tavuja: kuvan osoite ja 40 spriten kokobitit
V2_GT_Koot       = $7E7880              ; vihollisten 2-31 lisämuisti: huoneessa on vain viholliset 0 ja 1

; === Ruudun kulku ============================================================
; Samat asiat samassa järjestyksessä kuin pelin rutiinissa GameState_8_MainGameplay, mutta ilman turhaa työtä: tyhjät paikat (PLM:t,
; spriteoliot, ammukset) ohitetaan yhdellä silmäyksellä, osumia ei tarkisteta kaukaa, ja Torizot ja Draygonin osat piirretään omalla
; rutiinilla. Lopputulos on sama. Testit vertaavat sitä pelin omiin rutiineihin.
org !ROM_V2_GT_89_Alku

V2_GT_Kehys:
    JSL DebugHandler
    AND.W #$FFFF
    BNE .ohi
    JSL PaletteFXObject_Handler
    JSL SamusCurrentStateHandler
    LDA.W DebugDisableSpriteInteractions
    BNE +
    JSL Samus_Projectiles_Interaction_Handling
+   JSL V2_GT_Viholliset
    JSL SamusNewStateHandler
    JSR V2_GT_Ammukset
    JSR V2_GT_PLMt
    JSL AnimatedTilesObject_Handler
    LDA.W DebugDisableSpriteInteractions
    BNE +
    JSR V2_GT_AmmustenOsumat
    JSL Process_Enemy_PowerBomb_Interaction
+   JSL Main_Scrolling_Routine
    JSR V2_GT_Kuva
    JSL Handle_Queuing_Enemy_BG2_Tilemap_VRAM_Transfer
  .ohi:
    JML GameState_8_MainGameplay_skipProcessing

; Kuten Enemy_Projectile_Handler
V2_GT_Ammukset:
    BIT.W EnemyProjectile_Enable
    BMI +
    RTS
+   PHB
    PEA.W $8686
    PLB
    PLB
    !GT_n = 17
    while !GT_n >= 0
        LDX.W #2*!GT_n
        LDA.W EnemyProjectile_ID,X
        BEQ +
        STX.W EnemyProjectile_Index
        JSL V2_GT_Ammus
+
        !GT_n #= !GT_n-1
    endif
    STZ.W EnemyProjectile_Index
    PLB
    RTS

; Kuten PLM_Handler
V2_GT_PLMt:
    BIT.W PLM_Flag
    BMI +
    RTS
+   PHB
    PEA.W $8484
    PLB
    PLB
    STZ.W PLM_DrawTilemapIndex
    !GT_n = 4
    while !GT_n >= 0
        LDA.W PLM_IDs+(16*!GT_n)
        !GT_k = 1
        while !GT_k < 8
            ORA.W PLM_IDs+(16*!GT_n)+(2*!GT_k)
            !GT_k #= !GT_k+1
        endif
        BEQ +
        LDX.W #(16*!GT_n)+14
        LDY.W #(16*!GT_n)-2
        JSR .kahdeksan
+
        !GT_n #= !GT_n-1
    endif
    STZ.W PLM_Index
    PLB
    RTS
  .kahdeksan:                           ; paikat X ... Y+2
    PHY
-   LDA.W PLM_IDs,X
    BEQ +
    STX.W PLM_Index
    JSL V2_GT_PLM
    LDX.W PLM_Index
+   DEX
    DEX
    TXA
    CMP.B $01,S
    BNE -
    PLY
    RTS

; Vihollisten ammukset Samukseen ja Samuksen ammukset niihin.
V2_GT_AmmustenOsumat:
    STZ.B DP_Temp12                     ; bitti 0: ammuksia on, bitti 15: jonkin niistä voi ampua
    !GT_n = 0
    while !GT_n < 18
        LDA.W EnemyProjectile_ID+(2*!GT_n)
        BEQ +
        LDA.W EnemyProjectile_Properties+(2*!GT_n)
        ORA.W #$0001
        TSB.B DP_Temp12
+
        !GT_n #= !GT_n+1
    endif
    LDA.B DP_Temp12
    BEQ .paluu
    PHA
    JSL EnemyProjectile_Samus_Collision_Handling
    PLA
    BPL .paluu
    JSL Projectile_vs_Projectile_Collision_Handling
  .paluu:
    RTS

; --- Viholliset: kuten Main_Enemy_Routine ---
V2_GT_Viholliset:
    LDA.W Enemy_properties2             ; harvinaiset tilanteet hoitaa peli
    !GT_n = 1
    while !GT_n < !DR_Vihollisia
        ORA.W Enemy_properties2+($40*!GT_n)
        !GT_n #= !GT_n+1
    endif
    AND.W #$0001
    ORA.W TimeIsFrozenFlag
    ORA.W DebugTimeIsFrozenForEnemies
    ORA.W DebugDisableSpriteInteractions
    BEQ +
    LDA.W #$0000
    STA.L V2_GT_OmaPiirto
    JML Main_Enemy_Routine
+   LDA.W #$0001
    STA.L V2_GT_OmaPiirto
    PHB
    PEA.W $A0A0
    PLB
    PLB
    LDA.W EnemyIndexToShake
    CMP.W #$FFFF
    BEQ +
    TAX
    LDA.W #$0040
    STA.W Enemy_shakeTimer,X
    LDA.W #$FFFF
    STA.W EnemyIndexToShake
+   STZ.W InteractiveEnemyIndicesIndex
    STZ.W ActiveEnemyIndicesIndex
  .seuraava:
    LDY.W ActiveEnemyIndicesIndex
    LDX.W ActiveEnemyIndices,Y
    CPX.W #$FFFF
    BEQ .loppu
    JSR .torizo
    INC.W ActiveEnemyIndicesIndex
    INC.W ActiveEnemyIndicesIndex
    BRA .seuraava
  .loppu:
    JSL V2_GT_Spriteoliot
    INC.W NumberOfTimesMainEnemyRoutineExecuted
    LDA.W #$FFFF
    STA.W EnemyIndexSamusCollidesLeft
    STA.W EnemyIndexSamusCollidesRight
    STA.W EnemyIndexSamusCollidesUp
    STA.W EnemyIndexSamusCollidesDown
    PLB
    RTL

  .torizo:
    STX.W EnemyIndex
    TXA
    CLC
    ADC.W #Enemy_ID
    STA.W EnemyDataPointer
    LDA.W Enemy_bank,X
    STA.W EnemyAIPointer+2
    LDA.W Enemy_properties,X
    BIT.W #$0400
    BNE .eiOsumia
    LDA.W Enemy_invincibilityTimer,X
    BEQ +
    DEC.W Enemy_invincibilityTimer,X
    BRA .eiOsumia
+   LDA.W Enemy_ID,X
    CMP.W #V2_DR_Pieni
    BNE +
    JSR V2_DR_Osumat
    BRA ++
+   JSR V2_GT_Osumat
++  LDX.W EnemyIndex
    LDA.W Enemy_ID,X
    BNE .eiOsumia
    BRL .piirretty
  .eiOsumia:
    STZ.W DisableDrawingOfEnemies
    LDY.W #$0000                        ; tekoäly: Enemy_AI:n alimman bitin numero + 1, tai 0
    LDA.W Enemy_AI,X
    BEQ +
-   INY
    LSR
    BCC -
+   TYA
    ASL
    CLC
    ADC.W Enemy_ID,X
    TAX
    LDA.W $0018,X
    STA.W EnemyAIPointer
    PHB
    JSL .tekoaly
    PLB
    LDX.W EnemyIndex
    INC.W Enemy_frameCounter,X
    LDA.W Enemy_properties,X
    BIT.W #$2000
    BEQ +
    JSL V2_GT_Kaskyt
    LDX.W EnemyIndex
+   LDA.W Enemy_properties,X
    BIT.W #$0300
    BNE .piirretty
    LDA.W DisableDrawingOfEnemies
    LSR
    BCS .piirretty
    LDA.W GlobalOffScreenEnemyProcessingFlag    ; 1 = Torizot, 2 = Draygon
    DEC
    BEQ +
    JSL V2_DR_Jonoon
    BRA .piirretty
+   LDA.W #$0002
    CPX.W #$0000
    BEQ +
    ASL
+   ORA.L V2_GT_OmaPiirto
    STA.L V2_GT_OmaPiirto
  .piirretty:
    LDX.W EnemyIndex
    LDA.W Enemy_flashTimer,X
    BEQ +
    DEC
    STA.W Enemy_flashTimer,X
    CMP.W #$0008
    BPL +
    LDA.W Enemy_AI,X
    AND.W #$FFFD
    STA.W Enemy_AI,X
+   RTS
  .tekoaly:
    LDX.W EnemyIndex
    LDA.W Enemy_bank,X
    STA.W EnemyAIPointer+2
    XBA
    PHA
    PLB
    PLB
    JML.W [EnemyAIPointer]

; X = vihollinen. Pelin rutiini käy läpi kaikki osumakohdat, joten se jää väliin, kun mikään ei ole lähellä.
macro V2_Osumat(osumat,laatikko)        ; laatikko: näin kaukaa ammus tai Samus ei voi osua vihollisen keskipisteestä mitattuna
    LDA.W SamusProjectile_ProjectileCounter
    BEQ ?pommit
    LDY.W #$0008
?ammus:
    LDA.W SamusProjectile_Types,Y
    BEQ ?seuraava
    LDA.W SamusProjectile_XPositions,Y
    SEC
    SBC.W Enemy_XPosition,X
    CLC
    ADC.W #<laatikko>
    CMP.W #<laatikko>*2
    BCS ?seuraava
    LDA.W SamusProjectile_YPositions,Y
    SEC
    SBC.W Enemy_YPosition,X
    CLC
    ADC.W #<laatikko>
    CMP.W #<laatikko>*2
    BCS ?seuraava
    JSL <osumat>Ammuksiin
    BRA ?pommit
?seuraava:
    DEY
    DEY
    BPL ?ammus
?pommit:
    LDA.W SamusProjectile_BombCounter
    BEQ ?+
    JSL <osumat>Pommeihin
?+  LDA.W ContactDamageIndex            ; voltti nollaa Samuksen suojan kaukaakin
    BNE ?samus
    LDA.W SamusInvincibilityTimer
    BNE ?paluu
    LDX.W EnemyIndex
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    CLC
    ADC.W #<laatikko>
    CMP.W #<laatikko>*2
    BCS ?paluu
    LDA.W SamusYPosition
    SEC
    SBC.W Enemy_YPosition,X
    CLC
    ADC.W #<laatikko>
    CMP.W #<laatikko>*2
    BCS ?paluu
?samus:
    JSL <osumat>Samukseen
?paluu:
    RTS
endmacro

V2_GT_Osumat:                           ; Torizot ja Draygon
    %V2_Osumat(V2_GT_Osumat,!GT_Laatikko)

V2_DR_Osumat:                           ; pieni Draygon
    %V2_Osumat(V2_DR_Osumat,!DR_PienenLaatikko)

; --- Piirto: kuten Draw_Samus_Projectiles_Enemies_and_EnemyProjectiles, mutta Torizot eivät kulje piirtojonon kautta ---
V2_GT_Kuva:
    LDA.L V2_GT_OmaPiirto
    BNE +
    JSL Draw_Samus_Projectiles_Enemies_and_EnemyProjectiles
    RTS
+   PHB
    PEA.W $A0A0
    PLB
    PLB
    JSL V2_GT_PiirraSpriteoliot
    JSL DrawBombsAndProjectileExplosions
    PHB
    PEA.W EnemyProjSpritemaps>>8&$FF00
    PLB
    PLB
    LDA.W #$0000                        ; ensin etualan ammukset. Muut jäävät listaan odottamaan Samusta
    STA.L V2_GT_Muita
    JSL V2_GT_Tarina
    !GT_n = 17
    while !GT_n >= 0
        LDA.W EnemyProjectile_ID+(2*!GT_n)
        BEQ +
        LDX.W #2*!GT_n
        JSR .ammus
+
        !GT_n #= !GT_n-1
    endif
    PLB
    LDA.W GlobalOffScreenEnemyProcessingFlag    ; 1 = Torizot, 2 = Draygon
    DEC
    BEQ +
    LDX.W #0*2
    LDA.W #3*2
    STA.L V2_DR_Kerrosraja
    JSR V2_DR_Jonot
+   LDA.W OAMStack
    PHA
    JSL DrawSamusAndProjectiles
    PLA
    CMP.W OAMStack
    BCC +
    BEQ +
    LDA.W #$01FC                        ; taulukko täyttyi ja alkoi alusta. Peli piilottaisi kaikki spritet viimeisen jälkeen
    STA.W OAMStack
+   LDA.W GlobalOffScreenEnemyProcessingFlag    ; 1 = Torizot, 2 = Draygon
    DEC
    BEQ +
    LDX.W #3*2
    LDA.W #6*2
    STA.L V2_DR_Kerrosraja
    JSR V2_DR_Jonot
    BRA ++
+   JSR V2_GT_Piirra
++
    LDA.L V2_GT_Muita
    BEQ .valmis
    PHB
    PEA.W EnemyProjSpritemaps>>8&$FF00
    PLB
    PLB
    JSL V2_GT_Tarina
    LDY.W #$0000
-   TYX
    LDA.L V2_GT_Muut,X
    TAX
    PHY
    JSL V2_GT_PiirraAmmus
    PLY
    INY
    INY
    TYA
    CMP.L V2_GT_Muita
    BNE -
    PLB
  .valmis:
    PLB
    LDA.W GlobalOffScreenEnemyProcessingFlag    ; 1 = Torizot, 2 = Draygon
    DEC
    BEQ +
    PHB
    PEA.W $A0A0
    PLB
    PLB
    LDX.W #6*2
    LDA.W #8*2
    STA.L V2_DR_Kerrosraja
    JSR V2_DR_Jonot
    JSL Draw_Samus_Projectiles_Enemies_and_EnemyProjectiles_executeHook
    PLB
+   RTS
  .ammus:                               ; X = ammus
    LDA.W EnemyProjectile_Properties,X
    BIT.W #$1000
    BEQ +
    JSL V2_GT_PiirraAmmus
    RTS
+   TXY
    LDA.L V2_GT_Muita
    TAX
    TYA
    STA.L V2_GT_Muut,X
    INX
    INX
    TXA
    STA.L V2_GT_Muita
    RTS

; Draygonin osat pelin piirtojonoista. Osien kerros vaihtuu taistelun aikana. X = ensimmäinen kerros ja V2_DR_Kerrosraja viimeistä
; seuraava, molemmat kertaa kaksi. Peli piirtää Samuksen ennen kerrosta 3 ja muut kuin etualan ammukset ennen kerrosta 6.
V2_DR_Jonot:
    LDA.W EnemyDrawingQueues_Sizes,X
    BEQ .seuraava
    STA.W Temp_DrawingQueueSizeBackup
    STZ.W EnemyDrawingQueues_Sizes,X
    PHX
    LDA.W AddressesForEnemyDrawingQueues,X
    TAX
    CLC
    ADC.W Temp_DrawingQueueSizeBackup
    STA.W Temp_DrawingQueueSizeBackup   ; tässä jonon lopun osoite
-   LDA.W $0000,X
    STZ.W $0000,X
    STA.W EnemyIndex
    PHX
    CMP.W #$0080
    BCS +
    JSL V2_DR_PiirraVihollinen          ; vartalo ja silmä ovat taustakuvaa
    BRA ++
+   JSL V2_DR_PiirraOsa
++  PLX
    INX
    INX
    CPX.W Temp_DrawingQueueSizeBackup
    BNE -
    PLX
  .seuraava:
    INX
    INX
    TXA
    CMP.L V2_DR_Kerrosraja
    BNE V2_DR_Jonot
    RTS

; Näkyvät Torizot. Kuva on sama kuin pelin omasta rutiinista WriteEnemyOAM_IfNotFrozenOrInvincibleFrame.
; Torizon spritet ovat peräkkäin ja alkavat neljällä jaollisesta paikasta, joten niiden kokobitit voi kopioida muistista
; V2_GT_Koot sen sijaan, että ne laskettaisiin joka ruudulla. Reunojen yli menevät osat piirtää hitaampi rutiini .reunalla.
V2_GT_Piirra:
    PHB
    PEA.W $AAAA
    PLB
    PLB
    LDA.L V2_GT_OmaPiirto
    BIT.W #$0002
    BEQ +
    LDX.W #$0000
    JSR .torizo
+   LDA.L V2_GT_OmaPiirto
    BIT.W #$0004
    BEQ +
    LDX.W #!GT_Bomb
    JSR .torizo
+   PLB
    RTS
  .torizo:
    LDA.W Enemy_XPosition,X
    SEC
    SBC.W Layer1XPosition
    STA.W Temp_XPositionOnScreen
    LDA.W Enemy_YPosition,X
    SEC
    SBC.W Layer1YPosition
    STA.W Temp_YPositionOnScreen
    LDA.W Enemy_shakeTimer,X
    BEQ .eiTarise
    DEC.W Enemy_shakeTimer,X
    LDA.W Enemy_frameCounter,X
    AND.W #$0002
    BEQ +
    DEC.W Temp_XPositionOnScreen
    BRA .eiTarise
+   INC.W Temp_XPositionOnScreen
  .eiTarise:
    LDA.W Enemy_flashTimer,X
    BEQ +
    LDA.W NumberOfTimesMainEnemyRoutineExecuted
    AND.W #$0002
    BEQ +
    LDA.W #$0000
    BRA ++
+   LDA.W Enemy_palette,X
++  STA.B DP_Temp03
    STZ.B DP_Temp00
    LDY.W Enemy_spritemap,X
    LDA.W Temp_XPositionOnScreen        ; sivussa olevan pomon spritet eivät saa viedä paikkoja
    CLC
    ADC.W #$0030
    CMP.W #$0160
    BCS .ahdas
    LDA.W Temp_YPositionOnScreen
    CLC
    ADC.W #$0060
    CMP.W #$01E0
    BCS .ahdas
    LDX.W OAMStack
    CPX.W #$0200-(4*40)-$0F             ; kuvassa on enintään 40 spriteä, ja taulukosta (128) on jäätävä yksi yli
    BCC +
  .ahdas:
    BRL .pelinTapaan
+
-   TXA                                 ; tyhjiä spritejä, kunnes paikka on neljällä jaollinen
    BIT.W #$000C
    BEQ +
    LDA.W #$00F0
    STA.W OAMLow+1,X
    INX #4
    BRA -
+   STX.W OAMStack
    LSR #4
    STA.B DP_Temp12
    TYA                                 ; kuvan paikka kokojen muistissa
    LSR #2
    AND.W #(!GT_Kokomuisteja-1)*4
    STA.B DP_Temp14
    ASL
    ADC.B DP_Temp14
    TAX
    TYA
    CMP.L V2_GT_Koot,X
    BEQ +
    JSR V2_GT_LaskeKoot
+   PHY
    LDY.B DP_Temp12
    !GT_n = 0
    while !GT_n < 5
        LDA.L V2_GT_Koot+2+(2*!GT_n),X
        STA.W OAMHigh+(2*!GT_n),Y
        !GT_n #= !GT_n+1
    endif
    PLY
    LDA.W $0000,Y
    AND.W #$00FF
    STA.W RemainingEnemySpritemapEntries
    INY
    INY
  .osa:
    LDA.W $0000,Y
    CLC
    ADC.W Temp_XPositionOnScreen
    STA.B DP_Temp14
    LDA.W $0002,Y
    CLC
    ADC.W Temp_YPositionOnScreen
    STA.B DP_Temp12
    PHY
    LDX.W $0004,Y
    SEC
    SBC.W #!GT_Reuna
    CMP.W #$0100-(2*!GT_Reuna)
    BCS .reunalla
    LDA.B DP_Temp14
    SBC.W #!GT_Reuna-1                  ; C = 0
    CMP.W #$0100-(2*!GT_Reuna)
    BCS .reunalla
    CPX.W #Spritemap_Torizo_Blank       ; sen ainoa sprite on kuvan ulkopuolella
    BEQ .reunalla
    TXY
    LDA.W $0000,Y
    ASL
    TAX
    LDA.L .alut,X
    PHA                                 ; hyppy kohtaan, josta alkaen spritejä on osan verran
    TXA
    ASL
    LDX.W OAMStack
    ADC.W OAMStack
    STA.W OAMStack
    RTS
  .valmis:
    PLY
  .seuraavaOsa:
    TYA
    CLC
    ADC.W #$0008
    TAY
    DEC.W RemainingEnemySpritemapEntries
    BNE .osa
    RTS

  .reunalla:
    TXY
    LDA.B DP_Temp12
    BIT.W #$FF00
    BNE +
    JSL AddSpritemapToOAM_WithBaseTileNumber_8B22
    BRA .valmis
+   JSL AddSpritemapToOAM_WithBaseTileNumber_Offscreen_8B96
    BRA .valmis

; Pomo on kuvan ulkopuolella, tai kaikki ei ehkä mahdu taulukkoon. Osa, joka ei mahdu, jää pois: pelin oma rutiini kirjoittaisi
; taulukon alusta uudestaan, ja silloin koko kuvan spritet katoaisivat ruuduksi.
  .pelinTapaan:
    LDA.W $0000,Y
    AND.W #$00FF
    STA.W RemainingEnemySpritemapEntries
    INY
    INY
  .pelinOsa:
    LDA.W $0002,Y
    CLC
    ADC.W Temp_YPositionOnScreen
    STA.B DP_Temp12
    ADC.W #$0080
    BIT.W #$FE00
    BNE .pelinSeuraava
    LDA.W $0000,Y
    CLC
    ADC.W Temp_XPositionOnScreen
    STA.B DP_Temp14
    ADC.W #$0040
    CMP.W #$0180
    BCS .pelinSeuraava
    PHY
    LDA.W $0004,Y
    TAY
    LDA.W $0000,Y
    ASL #2
    ADC.W OAMStack
    CMP.W #$0200
    BCS ++
    LDA.B DP_Temp12
    BIT.W #$FF00
    BNE +
    JSL AddSpritemapToOAM_WithBaseTileNumber_8B22
    BRA ++
+   JSL AddSpritemapToOAM_WithBaseTileNumber_Offscreen_8B96
++  PLY
  .pelinSeuraava:
    TYA
    CLC
    ADC.W #$0008
    TAY
    DEC.W RemainingEnemySpritemapEntries
    BNE .pelinOsa
    RTS

  .alut:
    dw .valmis-1
    !GT_n = 1
    while !GT_n <= !GT_SpritejaOsassa
        dw .s!GT_n-1
        !GT_n #= !GT_n+1
    endif

; Yhden osan spritet lopusta alkuun. DB:Y = osa, X = paikka OAMissa, $12 = Y, $14 = X, $03 = paletti, C = 0. Sana kerrallaan: seuraava
; kirjoitus korjaa aina edellisen liian tavun. Muistinumero C pysyy nollana, koska kohdat ovat kaukana reunoista.
    !GT_n = !GT_SpritejaOsassa
    while !GT_n > 0
      .s!GT_n:
        LDA.W (5*!GT_n)-3,Y
        ADC.B DP_Temp14
        STA.W OAMLow+(4*!GT_n)-4,X
        LDA.W (5*!GT_n)-1,Y
        ADC.B DP_Temp12
        STA.W OAMLow+(4*!GT_n)-3,X
        LDA.W 5*!GT_n,Y                 ; Torizojen ensimmäinen laatta on 0
        ORA.B DP_Temp03
        STA.W OAMLow+(4*!GT_n)-2,X
        !GT_n #= !GT_n-1
    endif
    BRL .valmis

; DB:Y = kuva, X = sen paikka muistissa V2_GT_Koot. Laskee spritejen kokobitit OAMin yläosan muodossa. Y ja X säilyvät.
V2_GT_LaskeKoot:
    PHX
    PHY
    TYA
    STA.L V2_GT_Koot,X
    LDA.W #$0000
    !GT_n = 0
    while !GT_n < 5
        STA.L V2_GT_Koot+2+(2*!GT_n),X
        !GT_n #= !GT_n+1
    endif
    LDA.W $0000,Y
    AND.W #$00FF
    STA.B DP_Temp16                     ; osia jäljellä
    LDA.W #$0002
    STA.B DP_Temp18                     ; spriten kokobitti
  .osa:
    PHY
    LDA.W $0006,Y
    TAY
    LDA.W $0000,Y
    STA.B DP_Temp14                     ; spritejä jäljellä
  .sprite:
    LDA.W $0002,Y
    BPL +
    LDA.L V2_GT_Koot+2,X
    ORA.B DP_Temp18
    STA.L V2_GT_Koot+2,X
+   ASL.B DP_Temp18
    ASL.B DP_Temp18
    BNE +
    LDA.W #$0002
    STA.B DP_Temp18
    INX
    INX
+   TYA
    CLC
    ADC.W #$0005
    TAY
    DEC.B DP_Temp14
    BNE .sprite
    PLA
    CLC
    ADC.W #$0008
    TAY
    DEC.B DP_Temp16
    BNE .osa
    PLY
    PLX
    RTS
warnpc !ROM_V2_GT_89_Loppu+1

; === Ammukset ================================================================
; Samat kuin Bomb Torizolla, mutta vahinko on Golden Torizon tasoa.
org !ROM_V2_GT_86_Alku

V2_Ammus_BombPallo:
    dw InitAI_EnemyProjectile_BombTorizoChozoOrbs, PreInstruction_EnemyProjectile_BombTorizosChozoOrbs, InstList_EnemyProjectile_TorizoChozoOrbs_Left
    db 7, 7
    dw $9000|!V2_GT_BombPalloVahinko, $0000, InstList_EnemyProjectile_Shot_TorizoChozoOrbs
V2_Ammus_BombKaari:
    dw InitAI_EnemyProjectile_TorizoSonicBoom, PreInstruction_EnemyProjectile_TorizoSonicBoom, InstList_EnemyProjectile_TorizoSonicBoom_FiredLeft
    db 3, 20
    dw $1000|!V2_GT_BombKaariVahinko, $0000, InstList_EnemyProjectile_Delete
V2_Ammus_BombSivallus:
    dw InitAI_EnemyProjectile_BombTorizoExplosiveSwipe, RTS_86A919, InstList_EnemyProjectile_BombTorizoExplosionSwipe
    db 16, 16
    dw $5000|!V2_GT_BombSivallusVahinko, $0000, InstList_EnemyProjectile_Delete

V2_GT_Ammus:                            ; X = ammus
    JSR.W Process_Enemy_Projectile
    RTL
; X = ammus. Jos kaikki sen spritet eivät mahdu, se jää piirtämättä: täysi taulukko alkaisi alusta, ja koko kuva katoaisi ruuduksi.
V2_GT_PiirraAmmus:
    LDY.W EnemyProjectile_SpritemapPointers,X
    LDA.W $0000,Y                       ; spritejen määrä
    ASL #2
    CLC
    ADC.W OAMStack
    CMP.W #$0200
    BCS +
    JSR.W Draw_EnemyProjectile
+   RTL
V2_GT_Tarina:                           ; palauttaa $22 ja $24 = ruudun tärinän siirtymät
    JSR.W Get_Values_for_Screen_Shaking
    RTL
warnpc !ROM_V2_GT_86_Loppu+1

; === Vihollislista ===========================================================
org !ROM_V2_GT_A0_Alku
V2_GT_Vihollislista:                    ; A = GlobalOffScreenEnemyProcessingFlag, EnemyIndex ja molempien listojen pituudet = 0
    BPL .torizot
; Muut huoneet: paikka 0 kuten pelin omassa silmukassa mutta nopeammin, joten tänne hyppääminen ei maksa mitään.
    LDA.W Enemy_ID
    BEQ .muut
    CMP.W #EnemyHeaders_Respawn
    BEQ .muut
    LDA.W Enemy_properties
    BIT.W #$0200
    BNE .poistettu
    STZ.W ActiveEnemyIndices
    STZ.W InteractiveEnemyIndices
    LDX.W #$0002
    STX.W ActiveEnemyIndicesStackPointer
    BIT.W #$0400
    BNE .muut
    STX.W InteractiveEnemyIndicesStackPointer
  .muut:
    JMP.W Determine_Which_Enemies_to_Process_nextProcessOffscreen
  .poistettu:
    STZ.W Enemy_ID
    BRA .muut

; Torizot tai Draygon. Muita vihollisia huoneessa ei ole.
  .torizot:
    LDX.W #!GT_Bomb*2
    DEC
    BEQ +
    LDX.W #!DR_Vihollisia*$40
+   STX.B DP_Temp12
    LDX.W #$0000
    TXY
  .torizo:
    LDA.W Enemy_ID,X
    BEQ .seuraava
    LDA.W Enemy_properties,X
    BIT.W #$0200
    BEQ +
    STZ.W Enemy_ID,X
    BRA .seuraava
+   TXA
    STA.W ActiveEnemyIndices,Y
    INY
    INY
    LDA.W Enemy_properties,X
    BIT.W #$0400
    BNE .seuraava
    PHY
    TXA
    LDY.W InteractiveEnemyIndicesStackPointer
    STA.W InteractiveEnemyIndices,Y
    INY
    INY
    STY.W InteractiveEnemyIndicesStackPointer
    PLY
  .seuraava:
    TXA
    CLC
    ADC.W #!GT_Bomb
    TAX
    CPX.B DP_Temp12
    BNE .torizo
    STY.W ActiveEnemyIndicesStackPointer
    LDA.W #$FFFF
    STA.W ActiveEnemyIndices,Y
    LDY.W InteractiveEnemyIndicesStackPointer
    STA.W InteractiveEnemyIndices,Y
    PLB
    LDA.B $02,S                         ; kuka kutsui: pelaaminen vai huoneen vaihto tai tauko
    CMP.W #(GameState_8_MainGameplay+6)>>8
    BNE +
    LDA.B $01,S
    CMP.W #GameState_8_MainGameplay+6
    BNE +
    PLA                                 ; ei palata: ruudun loput tekee V2_GT_Kehys
    SEP #$20
    PLA
    REP #$20
    JML V2_GT_Kehys
+   RTL

; Pelin rutiinit, joita voi kutsua vain tästä pankista
V2_GT_OsumatAmmuksiin:
    JSR.W Enemy_vs_Projectile_CollisionHandling_ExtendedSpritemap
    RTL
V2_GT_OsumatPommeihin:
    JSR.W Enemy_vs_Bomb_CollisionHandling_ExtendedSpritemap
    RTL
V2_GT_OsumatSamukseen:
    JSR.W Enemy_vs_Samus_CollisionHandling_ExtendedSpritemap
    RTL
V2_GT_Kaskyt:
    JSR.W ProcessEnemyInstructions
    RTL
V2_DR_OsumatAmmuksiin:
    JSR.W Enemy_vs_Projectile_CollisionHandling
    RTL
V2_DR_OsumatPommeihin:
    JSR.W Enemy_vs_Bomb_CollisionHandling
    RTL
V2_DR_OsumatSamukseen:
    JSR.W Enemy_vs_Samus_CollisionHandling
    RTL
V2_DR_Jonoon:                           ; EnemyIndex = vihollinen
    JSR.W AddEnemyToDrawingQueue
    RTL
V2_DR_PiirraVihollinen:                 ; EnemyIndex = vihollinen
    JSR.W WriteEnemyOAM_IfNotFrozenOrInvincibleFrame
    RTL
warnpc !ROM_V2_GT_A0_Loppu+1

; === Spriteoliot ==============================================================
; Oliot syntyvät ensimmäiseen vapaaseen paikkaan taulukon lopusta alkaen, joten useimmat kahdeksan paikan ryhmistä ovat tyhjiä.
org !ROM_V2_GT_B4_Alku

V2_GT_Spriteoliot:                      ; kuten HandleSpriteObjects, kun aika ei ole pysähtynyt
    PHB
    PEA.W $7E7E
    PLB
    PLB
    !GT_n = 3
    while !GT_n >= 0
        LDA.W SpriteObjects_InstListPointers+(16*!GT_n)
        !GT_k = 1
        while !GT_k < 8
            ORA.W SpriteObjects_InstListPointers+(16*!GT_n)+(2*!GT_k)
            !GT_k #= !GT_k+1
        endif
        BEQ +
        LDX.W #(16*!GT_n)+14
        JSR .kahdeksan
+
        !GT_n #= !GT_n-1
    endif
    LDA.W #-2
    STA.W SpriteObjectIndex
    PLB
    RTL
  .kahdeksan:                           ; X = ryhmän viimeinen paikka
    LDY.W #$0008
  .olio:
    LDA.W SpriteObjects_InstListPointers,X
    BEQ .seuraava
    LDA.W SpriteObjects_DisableFlags,X
    LSR
    BCS .seuraava
    LDA.W SpriteObjects_InstructionsTimers,X
    BMI .kasky
    DEC
    STA.W SpriteObjects_InstructionsTimers,X
    BNE .seuraava
    LDA.W SpriteObjects_InstListPointers,X
    CLC
    ADC.W #$0004
    STA.W SpriteObjects_InstListPointers,X
    PHX
    TAX
    LDA.L SpriteObjectInstLists,X
    PLX
    CMP.W #$8000
    BCS .kasky
    STA.W SpriteObjects_InstructionsTimers,X
  .seuraava:
    DEX
    DEX
    DEY
    BNE .olio
    RTS
  .kasky:                               ; käskyt eivät käytä Y:tä
    STX.W SpriteObjectIndex
    STA.B DP_Temp12
    PEA.W .kaskyn_jalkeen-1
    JMP.W (DP_Temp12)
  .kaskyn_jalkeen:
    LDX.W SpriteObjectIndex
    BRA .seuraava

V2_GT_PiirraSpriteoliot:                ; kuten DrawSpriteObjects
    PHB
    PEA.W SpriteObjectInstLists>>8
    PLB
    PLB
    !GT_n = 3
    while !GT_n >= 0
        LDA.L SpriteObjects_InstListPointers+(16*!GT_n)
        !GT_k = 1
        while !GT_k < 8
            ORA.L SpriteObjects_InstListPointers+(16*!GT_n)+(2*!GT_k)
            !GT_k #= !GT_k+1
        endif
        BEQ +
        LDX.W #(16*!GT_n)+14
        JSR .kahdeksan
+
        !GT_n #= !GT_n-1
    endif
    PLB
    RTL
  .kahdeksan:                           ; X = ryhmän viimeinen paikka
    LDY.W #$0008
  .olio:
    LDA.L SpriteObjects_InstListPointers,X
    BEQ .seuraava
    LDA.L SpriteObjects_XPositions,X
    SEC
    SBC.W Layer1XPosition
    STA.B DP_Temp14
    CLC
    ADC.W #$0010
    BMI .seuraava
    CMP.W #$0120
    BPL .seuraava
    LDA.L SpriteObjects_YPositions,X
    SEC
    SBC.W Layer1YPosition
    STA.B DP_Temp12
    BMI .seuraava
    CMP.W #$0110
    BPL .seuraava
    LDA.L SpriteObjects_Palettes,X
    AND.W #$0E00
    STA.B DP_Temp03
    LDA.L SpriteObjects_Palettes,X
    AND.W #$01FF
    STA.B DP_Temp00
    PHY
    PHX
    LDA.L SpriteObjects_InstListPointers,X
    TAX
    LDA.W SpriteObjectInstLists+2,X
    TAY
    LDA.W $0000,Y                       ; ei piirretä, jos kaikki spritet eivät mahdu
    ASL #2
    CLC
    ADC.W OAMStack
    CMP.W #$0200
    BCS +
    JSL AddSpritemapToOAM_WithBaseTileNumber_NoOffScreen
+   PLX
    PLY
  .seuraava:
    DEX
    DEX
    DEY
    BNE .olio
    RTS

; Draygonin häntä ja kädet: noin 30 spriteä. Kuva on sama kuin pelin rutiinista WriteEnemyOAM_IfNotFrozenOrInvincibleFrame, mutta
; kun osa on kokonaan kuvassa ja mahtuu taulukkoon, sen spritet kirjoitetaan ilman reunojen tarkistusta. Kokonaan kuvan ulkopuolella
; olevaa osaa ei lasketa. Draygon on siellä suuren osan taistelusta.
!DR_SpritejaOsassa = 24                 ; enintään
!DR_OsaVasemmalle = 44                  ; näin kaukana osan keskikohdasta spriten vasen yläkulma voi olla
!DR_OsaOikealle = 28
!DR_OsaYlos = 32
!DR_OsaAlas = 35
!DR_SamukselleTilaa = $0060             ; ennen Samusta piirrettävä osa jättää hänelle ja hänen ammuksilleen 24 spriteä
V2_DR_PiirraOsa:
    LDX.W EnemyIndex
    LDA.W Enemy_freezeTimer,X
    BEQ +
    JML V2_DR_PiirraVihollinen
+   PHB
    PEA.W $A5A5
    PLB
    PLB
    LDA.W Enemy_XPosition,X
    SEC
    SBC.W Layer1XPosition
    STA.W Temp_XPositionOnScreen
    LDA.W Enemy_YPosition,X
    SEC
    SBC.W Layer1YPosition
    STA.W Temp_YPositionOnScreen
    LDA.W Enemy_shakeTimer,X            ; superohjuksen osuma tärisyttää kaksi ruutua kerrallaan kumpaankin suuntaan
    BEQ ++
    DEC.W Enemy_shakeTimer,X
    LDA.W Enemy_frameCounter,X
    AND.W #$0002
    BEQ +
    DEC.W Temp_XPositionOnScreen
    BRA ++
+   INC.W Temp_XPositionOnScreen
++  LDA.W Enemy_flashTimer,X
    BEQ +
    LDA.W NumberOfTimesMainEnemyRoutineExecuted
    AND.W #$0002
    BEQ +
    LDA.W #$0000
    BRA ++
+   LDA.W Enemy_palette,X
++  STA.B DP_Temp03
    STZ.B DP_Temp00
    LDY.W Enemy_spritemap,X
    LDA.W $0000,Y
    AND.W #$00FF
    STA.W RemainingEnemySpritemapEntries
    INY
    INY
  .osa:
    LDA.W $0000,Y
    CLC
    ADC.W Temp_XPositionOnScreen
    STA.B DP_Temp14
    CLC
    ADC.W #!DR_OsaOikealle+15
    CMP.W #!DR_OsaOikealle+15+$100+!DR_OsaVasemmalle
    BCS .seuraava
    LDA.W $0002,Y
    CLC
    ADC.W Temp_YPositionOnScreen
    STA.B DP_Temp12
    CLC
    ADC.W #!DR_OsaAlas+15
    CMP.W #!DR_OsaAlas+15+$100+!DR_OsaYlos      ; rivien 241-255 spritet näkyvät myös kuvan yläreunassa, kuten pelissä
    BCS .seuraava
    PHY
    LDA.W $0004,Y
    TAY
    LDA.B DP_Temp14
    SEC
    SBC.W #!GT_Reuna
    CMP.W #$0100-(2*!GT_Reuna)
    BCS .hitaasti
    LDA.B DP_Temp12
    SBC.W #!GT_Reuna-1                  ; C = 0
    CMP.W #$0100-(2*!GT_Reuna)
    BCS .hitaasti
    LDA.W $0000,Y
    CMP.W #!DR_SpritejaOsassa+1
    BCS .hitaasti
    ASL
    TAX
    ASL
    ADC.W OAMStack
    CMP.W #$0200-!DR_SamukselleTilaa
    BCS .hitaasti
    PHA
    LDA.L .alut,X
    PHA                                 ; hyppy kohtaan, josta alkaen spritejä on osan verran
    LDX.W OAMStack
    CLC
    RTS
  .valmis:
    PLA
    STA.W OAMStack
  .piirretty:
    PLY
  .seuraava:
    TYA
    CLC
    ADC.W #$0008
    TAY
    DEC.W RemainingEnemySpritemapEntries
    BNE .osa
    PLB
    RTL
  .hitaasti:
    LDA.W $0000,Y                       ; osa jää pois, jos se ei mahdu: täysi taulukko alkaisi alusta, ja kuva katoaisi ruuduksi
    ASL #2
    CLC
    ADC.W OAMStack
    CMP.W #$0200-!DR_SamukselleTilaa
    BCC +
    CMP.W #$0200
    BCS .piirretty
    LDA.L V2_DR_Kerrosraja
    CMP.W #3*2
    BEQ .piirretty
+   LDA.B DP_Temp12
    BIT.W #$FF00
    BNE +
    JSL AddSpritemapToOAM_WithBaseTileNumber_8B22
    BRA .piirretty
+   JSL AddSpritemapToOAM_WithBaseTileNumber_Offscreen_8B96
    BRA .piirretty

  .alut:
    dw .valmis-1
    !GT_n = 1
    while !GT_n <= !DR_SpritejaOsassa
        dw .s!GT_n-1
        !GT_n #= !GT_n+1
    endif

; Kuten Torizon spritet rutiinissa V2_GT_Piirra, mutta 16x16-spriten kokobitti lisätään tässä.
    !GT_n = !DR_SpritejaOsassa
    while !GT_n > 0
      .s!GT_n:
        LDA.W (5*!GT_n)-3,Y
        BPL +
        LDA.L MapOfOAMIndexToHighOAM_address+(4*!GT_n)-4,X
        STA.B DP_Temp16
        LDA.B (DP_Temp16)
        ORA.L MapOfOAMIndex_sizeBit+(4*!GT_n)-4,X
        STA.B (DP_Temp16)
        LDA.W (5*!GT_n)-3,Y
+       ADC.B DP_Temp14
        STA.W OAMLow+(4*!GT_n)-4,X
        LDA.W (5*!GT_n)-1,Y
        ADC.B DP_Temp12
        STA.W OAMLow+(4*!GT_n)-3,X
        LDA.W 5*!GT_n,Y
        ORA.B DP_Temp03
        STA.W OAMLow+(4*!GT_n)-2,X
        !GT_n #= !GT_n-1
    endif
    BRL .valmis
warnpc !ROM_V2_GT_B4_Loppu+1

org !ROM_V2_GT_84_Alku
V2_GT_PLM:                              ; X = PLM
    JSR.W Process_PLM
    RTL
warnpc !ROM_V2_GT_84_Loppu+1
