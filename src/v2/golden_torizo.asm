; Vaikeutettu Golden Torizo: huoneessa on alusta asti myös Bomb Torizo.
; - Golden Torizo (vihollinen 0) taistelee kuten alkuperäisessä. Bomb Torizo (vihollinen 1) liikkuu ja hyökkää kuten omassa huoneessaan
;   tavallisena: se ei kiipeä kattoon, eivätkä sen vatsa ja pää hajoa, koska molemmat pomot piirretään samoista laatoista.
; - Vain toinen ampuu kerrallaan, ja ammuksia on enintään !V2_GT_AmmuksiaEnintaan: muuten peli hidastuu.
; - Kun toinen kuolee, alkaa raivo: huone himmenee ja eloon jäänyt liikkuu ja hyökkää nopeammin.
; - Voitto kirjataan, kun kummankin kuolinkohtaus on ohi, järjestyksestä riippumatta.
; Alkuperäinen koodi haarautuu alueen mukaan (AreaIndex). Niissä kohdissa kysytään nyt, kumpi Torizo on vuorossa.

V2_GT_Loppuneet = !V2_PomonMuisti+$00   ; montako Torizoa on kuollut loppuun asti
V2_GT_Osuttu    = !V2_PomonMuisti+$02   ; viimeksi osuman saanut: $00 = Golden, $40 = Bomb. SHOW BOSS HEALTH näyttää sen kunnon
V2_GT_Laskuri   = !V2_PomonMuisti+$06   ; Samuksen ammusten määrä, kun pelin oma laskuri on hetken nollana
V2_GT_OmaPiirto = !V2_PomonMuisti+$04   ; 1 = Torizot piirtää tällä ruudulla V2_GT_Piirra eikä peli

!GT_Kappale = 5                         ; taistelumusiikki
!GT_Bomb = $40                          ; Bomb Torizon vihollispaikka
!GT_Apuri       = $80       ; vihollispaikka, jonka tekoäly ajetaan ennen Torizoja
!GT_BombX = $00A0                       ; istuu lattialla, jonka yli Samus kulkee herättämään Golden Torizon
!GT_BombY = $0183
!GT_LaatikkoX = 96                      ; näin kaukaa ammus ei voi osua Torizoon
!GT_LaatikkoY = 96

; === Kytkennät ===============================================================
org EnemyHeaders_GoldenTorizo+$18       ; mainAI
    dw V2_GT_Main
org EnemyHeaders_GoldenTorizo+$1C       ; hurtAI
    dw V2_GT_Hurt

org InitAI_Torizo_GTCode                ; JSR.W LoadInitialGoldenTorizoPalettes
    JSR.W V2_GT_Alustus

org Function_GoldenTorizo_WakeIfSamusIsBelowAndRightOfTargetPos_return-$06  ; LDA.W #$0001 : STA.W Enemy.instTimer,X
    JSL V2_GT_Heraa
    NOP #2

org Inst_Torizo_StartFightMusic_GoldenTorizoBellyPaletteFX  ; LDA.W #$0005 : JSL QueueMusic
    JSL V2_GT_Taistelu
    NOP #3

org Goto_GoldenTorizoHealthBasedPaletteHandling+$03 ; JSL GoldenTorizo_HealthBasedPalette_Handling
    JSL V2_GT_Varit

; Kumpi Torizo: LDA.W AreaIndex -> Z = 1, kun vuorossa on Bomb Torizo
org Instruction_Torizo_GotoY_IfFaceBlownUp_ElseGotoY2_IfGolden+$07
    JSR.W V2_GT_KumpiTorizo
org EnemyShot_Torizo_Normal
    JSR.W V2_GT_KumpiTorizo
org EnemyShot_Torizo_StandUp_SitDown
    JSR.W V2_GT_KumpiTorizo

org EnemyTouch_Torizo                   ; JSL NormalEnemyTouchAI_NoDeathCheck_External
    JSL V2_GT_Kosketus

; Kuolinkohtaus
org Instruction_Torizo_SetupPaletteTransitionToBlack    ; PHX : LDX.W #$001E
    JMP.W V2_GT_Mustaksi
    NOP
org Instruction_Torizo_AdvanceGradualColorChange        ; LDA.W #$0600
    JMP.W V2_GT_Varinvaihto
org Instruction_Torizo_SetBossBit_QueueElevatorMusic_SpawnDrops ; LDA.W #$0004
    JMP.W V2_GT_Voitto

; Hyökkäysten alut: vain toinen ampuu kerrallaan
org Instruction_Torizo_CallYIfSamusIsLessThan38PixelsInFront    ; LDA.W #$0038
    JMP.W V2_GT_LupaSivallukseen
org Instruction_GoldenTorizo_CallY_OrY2_ForAttack       ; TYA : INC #4
    JMP.W V2_GT_LupaHyokkaykseen
    NOP #2
org Instruction_GT_CallY_25Chance_IfSamusMorphedInFrontOfTorizo ; JSR.W CheckIfTorizoIsFacingSamus
    JMP.W V2_GT_LupaSateisiin
org Instruction_GoldenTorizo_CallY_25Chance_IfHealthLessThan789 ; LDA.W #$0788
    JMP.W V2_GT_LupaMuniin

; Ammukset: LDY.W #<ammus> : JSL SpawnEnemyProjectileY_ParameterA_<X tai Room>Graphics
macro V2_GT_Ammus(kohta, rutiini)
org <kohta>
    JSL <rutiini>
    NOP #3
endmacro
%V2_GT_Ammus(Instruction_GoldenTorizo_SpawnChozoOrbs+$01, V2_GT_Pallo)
%V2_GT_Ammus(Instruction_Torizo_SpawnGoldenTorizoSonicBoomWithParameterY+$04, V2_GT_Kaari)
%V2_GT_Ammus(Instruction_GoldenTorizo_SpawnEyeBeam+$04, V2_GT_Sade)
%V2_GT_Ammus(Instruction_GoldenTorizo_SpawnGoldenTorizoEgg+$01, V2_GT_Muna)
%V2_GT_Ammus(Instruction_Torizo_SpawnBombTorizosChozoOrbs+$01, V2_GT_BombPallo)
%V2_GT_Ammus(Instruction_Torizo_SpawnBombTorizosChozoOrbs+$08, V2_GT_BombPallo)
%V2_GT_Ammus(Instruction_Torizo_SpawnBombTorizosChozoOrbs+$0F, V2_GT_BombPallo)
%V2_GT_Ammus(Instruction_Torizo_SpawnBombTorizoSonicBoomWithParameterY+$04, V2_GT_BombKaari)
%V2_GT_Ammus(Instruction_Torizo_SpawnBombTorizoExplosiveSwipeWithParamY+$04, V2_GT_BombSivallus)

; Kaksi isoa pomoa on raskas ruutu, joten vihollislistan tekee tässä huoneessa oma rutiini. Pelin tavallinen polku ei muutu:
; tähän tullaan vain, kun GlobalOffScreenEnemyProcessingFlag on päällä. Peli itse käyttää arvoa $FFFF (Draygon ja Spore Spawn).
org Determine_Which_Enemies_to_Process_resetIndex-$03   ; JMP.W .loopProcessOffscreen
    JMP.W V2_GT_Vihollislista

; === Pomojen omassa pankissa =================================================
org !ROM_V2_GT_Oma_Alku

V2_GT_Hurt:
    LDA.L BR_Vaikea
    BNE +
    JML HurtAI_GoldenTorizo
+   JSL V2_GT_LaskuriTakaisin
    JSL HurtAI_GoldenTorizo
    JML V2_GT_Ruutu

V2_GT_Main:
    LDA.L BR_Vaikea
    BNE +
    JML MainAI_GoldenTorizo
+   JSL V2_GT_LaskuriTakaisin
    JSL MainAI_GoldenTorizo
    JML V2_GT_Ruutu

; Bomb Torizo tässä huoneessa. Kutsut: V2_BT_Hurt ja V2_BT_Main.
V2_GT_BombHurt:
    JSL V2_GT_LaskuriTakaisin
    LDX.W EnemyIndex
    LDA.W Enemy_health,X                ; kuolevan väri kuuluu rutiinille V2_GT_Varinvaihto
    BEQ V2_GT_BombMain_ruutu
    LDA.W Enemy_flashTimer,X
    LSR
    LDX.W #$001E
    BCS .valahdys
-   LDA.W Palette_Torizo_Normal_SpritePalette1,X
    STA.L Palettes_SpriteP7,X
    DEX
    DEX
    BPL -
    BRA V2_GT_BombMain_ruutu
  .valahdys:
    LDA.W #$7FFF
-   STA.L Palettes_SpriteP7,X
    DEX
    DEX
    BPL -
    BRA V2_GT_BombMain_ruutu

V2_GT_BombMain:
    JSL V2_GT_LaskuriTakaisin
    LDX.W EnemyIndex
    JSR.W (Torizo_function,X)
  .ruutu:
    JSL V2_GT_BombRuutu
    RTL

V2_GT_Alustus:
    JSR.W LoadInitialGoldenTorizoPalettes
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_GT_Alusta
    LDX.W #$001E
-   LDA.W Palette_Torizo_InitialBombTorizo_SpritePalette1,X
    STA.L TargetPalettes_SpriteP7,X
    DEX
    DEX
    BPL -
+   RTS

; Z = 1: vuorossa on Bomb Torizo. X ja Y säilyvät.
V2_GT_KumpiTorizo:
    PHX
    LDX.W EnemyIndex
    LDA.W Enemy_ID,X
    PLX
    EOR.W #EnemyHeaders_BombTorizo
    RTS

; Bomb Torizo istuu, kunnes Golden Torizon silmät ovat auenneet. Sitten molemmat nousevat yhtä aikaa.
V2_GT_BombOdottaa:
    LDA.W Enemy_instList                ; Golden Torizon käsky
    CMP.W #InstList_GoldenTorizo_Initial_2+$38
    BCC .paluu
    CMP.W #InstList_GoldenTorizo_Initial_3+$10
    BCS .paluu
    INC.W Enemy_instList,X
    INC.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
    LDX.W #$001E                        ; Golden Torizon käskylista häivyttää värin
-   LDA.W Palette_Torizo_Normal_SpritePalette1,X
    STA.L TargetPalettes_SpriteP7,X
    DEX
    DEX
    BPL -
    LDX.W EnemyIndex
  .paluu:
    RTS

V2_GT_BombLista:
    dw Instruction_Torizo_SetSteppedRightWithRightFootState
    dw Instruction_Torizo_SetAnimationLock
    dw Instruction_Torizo_FunctionInY, V2_GT_BombOdottaa
    dw $0001,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_0
    dw Instruction_Common_Sleep
    dw Instruction_Torizo_FunctionInY, RTS_AAC6AB
    dw $0020,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_0
    dw Instruction_Torizo_StandingUpMovement_IndexInY,$0010
    dw $000C,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_1
    dw Instruction_Torizo_StandingUpMovement_IndexInY,$0012
    dw $0008,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_2
    dw Instruction_Torizo_StandingUpMovement_IndexInY,$0014
    dw $0008,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_3
    dw Instruction_Torizo_StandingUpMovement_IndexInY,$0016
    dw $0008,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_4
    dw Instruction_Torizo_StandingUpMovement_IndexInY,$0018
    dw $0008,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_5
    dw Instruction_Torizo_StandingUpMovement_IndexInY,$001A
    dw $0050,ExtendedSpritemaps_Torizo_StandUp_SitDown_FacingRight_6
    dw V2_GT_BombValmis
    dw Instruction_Torizo_ClearAnimationLock
    dw Instruction_Common_GotoY, InstList_Torizo_FacingRight_Walking_LeftLegMoving

V2_GT_BombValmis:                       ; tästä alkaen siihen voi osua
    LDA.W Enemy_properties,X
    AND.W #$FBFF
    STA.W Enemy_properties,X
    RTL

; --- Hyökkäysten luvat. Kielletty hyökkäys jää väliin, ja pomo kävelee. Y = käskyn argumentit ---
V2_GT_LupaSivallukseen:
    JSR.W V2_GT_SaaAmpua
    BCC V2_GT_OhitaYksi
    LDA.W #$0038
    JMP.W Instruction_Torizo_CallYIfSamusIsLessThan38PixelsInFront+$03

V2_GT_LupaSateisiin:
    JSR.W V2_GT_SaaAmpua
    BCC V2_GT_OhitaYksi
    JSR.W CheckIfTorizoIsFacingSamus
    JMP.W Instruction_GT_CallY_25Chance_IfSamusMorphedInFrontOfTorizo+$03

V2_GT_LupaMuniin:                       ; munat aukaisevat vatsan laatoissa, jotka ovat myös Bomb Torizon
    LDA.L BR_Vaikea
    BEQ +
    LDA.W Enemy_health+!GT_Bomb
    BNE V2_GT_OhitaYksi
+   LDA.W #$0788
    JMP.W Instruction_GoldenTorizo_CallY_25Chance_IfHealthLessThan789+$03

V2_GT_LupaHyokkaykseen:
    JSR.W V2_GT_SaaAmpua
    BCC V2_GT_OhitaKaksi
    TYA
    INC #4
    JMP.W Instruction_GoldenTorizo_CallY_OrY2_ForAttack+$05

V2_GT_OhitaKaksi:
    INY
    INY
V2_GT_OhitaYksi:
    INY
    INY
    RTL

; C = 1: vuorossa oleva Torizo saa hyökätä. X ja Y säilyvät.
V2_GT_SaaAmpua:
    LDA.L BR_Vaikea
    BEQ .saa
    LDA.W AreaIndex
    BEQ .saa
    PHX
    TXA
    EOR.W #!GT_Bomb
    TAX
    LDA.W Enemy_health,X
    BEQ .yksin
    LDA.W Torizo_movementFunction,X
    CMP.W #Function_Torizo_Movement_Attacking
    BEQ .toinenAmpuu
    CMP.W #Function_GoldenTorizo_Movement_Attacking
    BEQ .toinenAmpuu
    LDA.W Torizo_function,X             ; silmäsäteet
    CMP.W #Function_GoldenTorizo_SimpleMovement
    BEQ .toinenAmpuu
  .yksin:
    PLX
    JSL V2_GT_LaskeAmmukset
    CMP.W #!V2_GT_AmmuksiaEnnenHyokkaysta+1
    BCS .eiSaa
  .saa:
    SEC
    RTS
  .toinenAmpuu:
    PLX
  .eiSaa:
    CLC
    RTS

; --- Kuolinkohtaus ---
V2_GT_Mustaksi:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W AreaIndex
    BEQ .tavallinen
    TXA
    BEQ .tavallinen
    RTL                                 ; Bomb Torizon paletti tummuu itse
  .tavallinen:
    PHX
    LDX.W #$001E
    JMP.W Instruction_Torizo_SetupPaletteTransitionToBlack+$04

V2_GT_Varinvaihto:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W AreaIndex
    BEQ .tavallinen
    TXA
    BNE .bomb
    LDA.L V2_Vaihe
    BNE .tavallinen
    LDA.W #$8600                        ; herätessä molemmat saavat värinsä yhtä aikaa
    BRA +
  .tavallinen:
    LDA.W #$0600
+   JMP.W Instruction_Torizo_AdvanceGradualColorChange+$03
  .bomb:                                ; joka toisella kerralla puolet kirkkaudesta
    LDA.W Enemy_loopCounter,X
    LSR
    BCC .paluu
    PHX
    LDX.W #$001E
-   LDA.L Palettes_SpriteP7,X
    LSR
    AND.W #$3DEF
    STA.L Palettes_SpriteP7,X
    DEX
    DEX
    BPL -
    PLX
  .paluu:
    RTL

; Kuolinkohtaus on ohi. Vasta jälkimmäinen kirjaa voiton.
V2_GT_Voitto:
    LDA.L BR_Vaikea
    BEQ .voitto
    LDA.W AreaIndex
    BEQ .voitto
    LDA.L V2_GT_Loppuneet
    INC
    STA.L V2_GT_Loppuneet
    CMP.W #$0002
    BCS .voitto
    RTL
  .voitto:
    LDA.W #$0004
    JMP.W Instruction_Torizo_SetBossBit_QueueElevatorMusic_SpawnDrops+$03
warnpc !ROM_V2_GT_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_GT_85_Alku

; Pomojen alustus, ennen kuin huone kirkastuu.
V2_GT_Alusta:
    PHX
    PHY
    LDA.W #!V2_GT_Kunto
    STA.W Enemy_health
    JSL V2_NollaaPomo
    LDA.W #!V2_GT_Valo
    LDY.W #!V2_GT_RaivoValo
    JSL V2_ValoAlusta
    LDA.W #$0001
    STA.W GlobalOffScreenEnemyProcessingFlag    ; oma vihollislista, ks. V2_GT_Vihollislista
    LDA.W #V2_GT_Valmistelu>>16
    STA.W Enemy_bank+!GT_Apuri
    LDA.W #$0500                        ; näkymätön, eikä siihen osu
    STA.W Enemy_properties+!GT_Apuri
    LDA.W #$0004
    STA.W Enemy_properties2+!GT_Apuri
    LDA.W #V2_GT_Piirra                 ; huoneen vaihto poistaa tämän
    STA.W EnemyGraphicsDrawnHook
    LDA.W #V2_GT_Piirra>>16
    STA.W EnemyGraphicsDrawnHook+2
    LDX.W #$003E                        ; Bomb Torizo on kopio, jolla on omat arvonsa. Laatat ovat samat
-   LDA.W Enemy_ID,X
    STA.W Enemy_ID+!GT_Bomb,X
    LDA.L EnemySpawnData,X
    STA.L EnemySpawnData+!GT_Bomb,X
    LDA.W #$0000
    STA.L Torizo_linkInstruction+!GT_Bomb,X
    DEX
    DEX
    BPL -
    LDA.W #EnemyHeaders_BombTorizo
    STA.W Enemy_ID+!GT_Bomb
    LDA.W #!GT_BombX
    STA.W Enemy_XPosition+!GT_Bomb
    LDA.W #!GT_BombY
    STA.W Enemy_YPosition+!GT_Bomb
    LDA.W #$0030
    STA.W Enemy_YHitboxRadius+!GT_Bomb
    LDA.W #$2C00                        ; ei vielä osu eikä siihen osu
    STA.W Enemy_properties+!GT_Bomb
    LDA.W #!V2_GT_BombKunto
    STA.W Enemy_health+!GT_Bomb
    LDA.W #ExtendedSpritemap_Common_Nothing
    STA.W Enemy_spritemap+!GT_Bomb
    LDA.W #V2_GT_BombLista
    STA.W Enemy_instList+!GT_Bomb
    LDA.W #$0001
    STA.W Enemy_instTimer+!GT_Bomb
    LDA.W #$0E00                        ; spritepaletti 7
    STA.W Enemy_palette+!GT_Bomb
    PLY
    PLX
    RTL

; Devmoden START IN RAGE: Bomb Torizo on kuollut jo valmiiksi.
V2_GT_SuoraanRaivoon:
    LDA.W #$0000
    STA.W Enemy_health+!GT_Bomb
    LDA.W Enemy_properties+!GT_Bomb
    ORA.W #$0200
    STA.W Enemy_properties+!GT_Bomb
    LDA.W #$0001
    STA.L V2_GT_Loppuneet
    RTL

; Devmoden SHOW BOSS HEALTH: sen kunto, johon viimeksi osui, ja toisen kuoltua eloon jääneen. X ja Y säilyvät.
V2_GT_NaytettavaKunto:
    PHX
    LDA.L V2_GT_Osuttu
    TAX
    LDA.W Enemy_health,X
    BNE +
    TXA
    EOR.W #!GT_Bomb
    TAX
    LDA.W Enemy_health,X
+   PLX
    ORA.W #$0000
    RTL

; Samus tuli alakertaan. Huone sammuu, ja pimeässä näkyvät vain patsaat, joiden silmät aukeavat.
V2_GT_Heraa:
    LDA.W #$0001
    STA.W Enemy_instTimer,X
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
+   RTL

V2_GT_Taistelu:
    LDA.L BR_Vaikea
    BEQ .musiikki
    LDA.W #$0001
    STA.L V2_Vaihe
    JSL V2_ValoPaalle
    JSR V2_BT_Huuto
  .musiikki:
    LDA.W #!GT_Kappale
    JML QueueMusicDataOrTrack_8FrameDelay

; Pomon väri kunnon mukaan. A = kunto
V2_GT_Varit:
    PHA
    LDA.L BR_Vaikea
    BEQ +
    PLA
    LSR                                 ; väri vaihtuu koko taistelun ajan
    BRA ++
+   PLA
++  JML GoldenTorizo_HealthBasedPalette_Handling

; Golden Torizo, joka ruudulla.
V2_GT_Ruutu:
    JSR V2_GT_Yhteinen
    JSR V2_GT_KumpiPiirtaa
    LDX.W #!GT_Bomb
    JSR V2_GT_LaskuriPois
    LDX.W EnemyIndex
    BRA V2_GT_Torizo

; Bomb Torizo, joka ruudulla. Yhteiset asiat hoitaa Golden Torizo niin kauan kuin se on huoneessa.
V2_GT_BombRuutu:
    LDA.W Enemy_ID
    CMP.W #EnemyHeaders_GoldenTorizo
    BEQ +
    JSR V2_GT_Yhteinen
+   LDA.L V2_GT_OmaPiirto
    STA.W DisableDrawingOfEnemies
    LDX.W EnemyIndex

; X = Torizo. Osuman kirjaus ja raivon nopeus: käskyn ajastin kuluu joka toisella ruudulla kaksi.
V2_GT_Torizo:
    LDA.W Enemy_health,X
    BEQ .valmis
    LDA.W Enemy_flashTimer,X
    BEQ +
    TXA
    STA.L V2_GT_Osuttu
+   LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .valmis
    LDA.W Torizo_function,X
    CMP.W #Function_GoldenTorizo_NormalMovement
    BEQ +
    CMP.W #Function_Torizo_NormalMovement
    BNE .valmis
+   LDA.W NMI_FrameCounter
    AND.W #!V2_GT_RaivoNopeusMaski
    BNE .valmis
    LDA.W Enemy_instTimer,X
    CMP.W #$0002
    BCC .valmis
    DEC.W Enemy_instTimer,X
  .valmis:
    RTL

; Kaksi Torizoa piirretään itse, koska pelin oma piirto on niille liian hidas. Peli piirtää kuitenkin, jos superohjus on kiinniotettu
; tai ilmassa tai toinen Torizo on poissa: superohjus ja munat kuuluvat pomon taakse, ja hook piirtää kaiken muun taakse.
V2_GT_KumpiPiirtaa:
    LDA.W Enemy_ID+!GT_Bomb
    BEQ .peli
    LDA.W Torizo_behavioralProperties
    BIT.W #$1000
    BNE .peli
    LDA.W #EnemyProjectile_GoldenTorizoSuperMissile
    !GT_n = 0
    while !GT_n < 18
        CMP.W EnemyProjectile_ID+(2*!GT_n)
        BEQ .peli
        !GT_n #= !GT_n+1
    endif
    LDA.W #$0001
    STA.L V2_GT_OmaPiirto
    STA.W DisableDrawingOfEnemies
    RTS
  .peli:
    LDA.W #$0000
    STA.L V2_GT_OmaPiirto
    RTS

; Valo ja taistelun vaihe.
V2_GT_Yhteinen:
    JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    BEQ .valmis
    CMP.W #$0003
    BEQ .valmis
    LDA.W Enemy_health
    ORA.W Enemy_health+!GT_Bomb
    BEQ .kuolivat
    LDA.L V2_Vaihe
    DEC
    BNE .valmis
    LDA.W Enemy_health
    BEQ V2_GT_Raivo
    LDA.W Enemy_health+!GT_Bomb
    BEQ V2_GT_Raivo
  .valmis:
    RTS
  .kuolivat:
    LDA.W #$0000
    STA.L V2_Hiljaisuus                 ; peli vaihtaa kappaleen itse
    JSL V2_PomoKuoli
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTS

V2_GT_Raivo:
    LDA.W #!V2_GT_RaivonHiljaisuus
    LDY.W #!GT_Kappale
    JSL V2_AloitaRaivo
    JSR V2_BT_Huuto
    LDA.W #$0004
    STA.W EarthquakeType
    LDA.W #$0060
    STA.W EarthquakeTimer
    RTS

; Bomb Torizon oma kosketusvahinko olisi tässä vaiheessa kierrosta mitätön, joten se lyö kuten Golden Torizo.
; Pelin rutiini ei käynnistä kuolinkohtausta, kun Samuksen voltti vie kunnon nollaan. Vaikeutettuna kunto 0 tarkoittaa kuolemaa,
; joten viimeinen piste jää seuraavalle laukaukselle.
V2_GT_Kosketus:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W AreaIndex
    BEQ .tavallinen
    LDX.W EnemyIndex
    LDA.W ContactDamageIndex            ; Samus vahingoittaa pomoa
    BNE .samusLyo
    TXA
    BEQ .tavallinen
    LDA.W #EnemyHeaders_GoldenTorizo
    STA.W Enemy_ID,X
    JSL NormalEnemyTouchAI_NoDeathCheck_External
    LDA.W #EnemyHeaders_BombTorizo
    STA.W Enemy_ID,X
    RTL
  .samusLyo:
    LDA.W Enemy_health,X
    BEQ .tavallinen                     ; kuolee jo
    JSL NormalEnemyTouchAI_NoDeathCheck_External
    LDA.W Enemy_health,X
    BNE +
    INC.W Enemy_health,X
+   RTL
  .tavallinen:
    JML NormalEnemyTouchAI_NoDeathCheck_External

; --- Ammukset. A = parametri. Vaikeutettu pomo jättää ammuksen väliin, jos niitä on jo paljon. X säilyy ---
V2_GT_Pallo:
    LDY.W #EnemyProjectile_GoldenTorizoChozoOrbs
    BRA V2_GT_AmmuX
V2_GT_Kaari:
    LDY.W #EnemyProjectile_GoldenTorizoSonicBoom
    BRA V2_GT_AmmuX
V2_GT_Sade:
    LDY.W #EnemyProjectile_GoldenTorizoEyeBeam
    BRA V2_GT_AmmuHuone
V2_GT_Muna:
    LDY.W #EnemyProjectile_GoldenTorizoEgg
    BRA V2_GT_AmmuHuone
V2_GT_BombPallo:
    LDY.W #V2_Ammus_BombPallo
    JSR V2_GT_KaksiTorizoa
    BCS V2_GT_AmmuHuone                 ; ei pomon palettia 7: ammuksen omat värit ovat keltaiset
    LDY.W #EnemyProjectile_BombTorizoChozoOrbs
    BRA V2_GT_AmmuX
V2_GT_BombKaari:
    LDY.W #V2_Ammus_BombKaari
    JSR V2_GT_KaksiTorizoa
    BCS V2_GT_AmmuHuone
    LDY.W #EnemyProjectile_BombTorizoSonicBoom
V2_GT_AmmuX:
    JSR V2_GT_Tilaa
    BCC V2_GT_EiAmmu
    JML SpawnEnemyProjectileY_ParameterA_XGraphics
V2_GT_BombSivallus:
    LDY.W #V2_Ammus_BombSivallus
    JSR V2_GT_KaksiTorizoa
    BCS V2_GT_AmmuHuone
    LDY.W #EnemyProjectile_BombTorizoExplosiveSwipe
V2_GT_AmmuHuone:
    JSR V2_GT_Tilaa
    BCC V2_GT_EiAmmu
    JML SpawnEnemyProjectileY_ParameterA_RoomGraphics
V2_GT_EiAmmu:
    RTL

; C = 1: vaikeutettu Golden Torizon huone. A, X ja Y säilyvät.
V2_GT_KaksiTorizoa:
    PHA
    LDA.L BR_Vaikea
    BEQ .ei
    LDA.W AreaIndex
    BEQ .ei
    PLA
    SEC
    RTS
  .ei:
    PLA
    CLC
    RTS

; C = 1: uusi ammus mahtuu. A, X ja Y säilyvät.
V2_GT_Tilaa:
    JSR V2_GT_KaksiTorizoa
    BCC .mahtuu
    PHA
    JSL V2_GT_LaskeAmmukset
    CMP.W #!V2_GT_AmmuksiaEnintaan
    PLA
    BCC .mahtuu
    CLC
    RTS
  .mahtuu:
    SEC
    RTS

; Palauttaa A = montako vahingoittavaa ammusta on: pudotuksia, pölyä ja räjähdyksiä ei lasketa. X ja Y säilyvät.
V2_GT_LaskeAmmukset:
    PHX
    PHY
    LDY.W #$0000
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    LDA.W EnemyProjectile_Properties,X
    AND.W #$0FFF
    BEQ +
    INY
+   DEX
    DEX
    BPL -
    TYA
    PLY
    PLX
    RTL

; Osumien tarkistus kahteen isoon pomoon on raskas. Peli ohittaa sen, jos Samuksen ammusten laskuri on nolla, joten laskuri on nollana
; sen pomon tarkistuksen ajan, jota lähellä ei ole yhtään ammusta. Seuraava tekoäly palauttaa laskurin.
; Apurin tekoäly: ajetaan listan ensimmäisenä eli juuri ennen ensimmäisen Torizon tarkistusta.
V2_GT_Valmistelu:
    STZ.W Enemy_ID+!GT_Apuri            ; muu peli ei saa nähdä apuria
    JSL V2_GT_LaskuriTakaisin
    LDX.W #$0000
    LDA.W Enemy_ID
    BNE +
    LDX.W #!GT_Bomb
+   JSR V2_GT_LaskuriPois
    RTL

; X = Torizo, jonka tarkistus on seuraavana. Laatikko on kaikkia pomon kuvia suurempi.
V2_GT_LaskuriPois:
    LDA.W SamusProjectile_ProjectileCounter
    BEQ .paluu
    LDA.W Enemy_ID,X
    BEQ .paluu                          ; kukaan ei palauttaisi laskuria
    LDY.W #$0008
  .ammus:
    LDA.W SamusProjectile_Types,Y
    BEQ .seuraava
    LDA.W SamusProjectile_XPositions,Y
    SEC
    SBC.W Enemy_XPosition,X
    CLC
    ADC.W #!GT_LaatikkoX
    CMP.W #!GT_LaatikkoX*2
    BCS .seuraava
    LDA.W SamusProjectile_YPositions,Y
    SEC
    SBC.W Enemy_YPosition,X
    CLC
    ADC.W #!GT_LaatikkoY
    CMP.W #!GT_LaatikkoY*2
    BCC .paluu
  .seuraava:
    DEY
    DEY
    BPL .ammus
    LDA.W SamusProjectile_ProjectileCounter
    STA.L V2_GT_Laskuri
    STZ.W SamusProjectile_ProjectileCounter
  .paluu:
    RTS

V2_GT_LaskuriTakaisin:
    LDA.L V2_GT_Laskuri
    BEQ .paluu
    CLC
    ADC.W SamusProjectile_ProjectileCounter
    STA.W SamusProjectile_ProjectileCounter
    LDA.W #$0000
    STA.L V2_GT_Laskuri
  .paluu:
    RTL

; EnemyGraphicsDrawnHook: molemmat Torizot, jos peli jätti ne piirtämättä. Kuva on sama kuin pelin omasta rutiinista
; WriteEnemyOAM_IfNotFrozenOrInvincibleFrame, mutta sivussa olevasta osasta ei tehdä näkymättömiä spritejä. Kutsuja palauttaa pankin.
V2_GT_Piirra:
    JSL V2_GT_LaskuriTakaisin           ; jos viimeisen pomon tekoäly jäi ajamatta
    LDA.L V2_GT_OmaPiirto
    BEQ .paluu
    LDA.W #$0000
    STA.L V2_GT_OmaPiirto
    PEA.W $AAAA
    PLB
    PLB
    TAX
    JSR .torizo
    LDX.W #!GT_Bomb
    JSR .torizo
  .paluu:
    RTL
  .torizo:
    LDA.W Enemy_ID,X
    BEQ .eiKuvaa
    LDA.W Enemy_properties,X
    BIT.W #$0300                        ; näkymätön tai poistettu
    BEQ +
  .eiKuvaa:
    RTS
+   LDA.W Enemy_XPosition,X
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
    ADC.W #$0040
    CMP.W #$0180
    BCS .seuraavaOsa
    LDA.W $0002,Y
    CLC
    ADC.W Temp_YPositionOnScreen
    STA.B DP_Temp12
    PHY
    LDX.W $0004,Y
    TXY
    BIT.W #$FF00
    BNE .reunalla
    JSR .nakyy
    BRA +
  .reunalla:
    CLC
    ADC.W #$0080
    BIT.W #$FE00
    BNE +
    JSL AddSpritemapToOAM_WithBaseTileNumber_Offscreen_8B96
+   PLY
  .seuraavaOsa:
    TYA
    CLC
    ADC.W #$0008
    TAY
    DEC.W RemainingEnemySpritemapEntries
    BNE .osa
    RTS

; Kuvan osa spriteiksi. DB:Y = osa, $12 = Y, $14 = X, $03 = paletti.
  .nakyy:
    LDA.W $0000,Y
    BEQ .tyhja
    STA.B DP_Temp18                     ; spritejä jäljellä
    LDA.B DP_Temp14
    AND.W #$01FF
    STA.B DP_Temp14
    STZ.B DP_Temp1E                     ; neljän spriten koko- ja reunabitit
    LDA.W OAMStack
    AND.W #$000C                        ; monesko neljästä. Y siirtyy niin, että siirtymät täsmäävät
    LSR
    TAX
    TYA
    INC
    INC
    SEC
    SBC.L .siirrot,X
    TAY
    LDA.L .alut,X
    PHA
    LDA.W OAMStack
    AND.W #$01F0
    TAX
    RTS                                 ; hyppy oikeaan kohtaan
  .tyhja:
    RTS
  .siirrot:
    dw 0, 5, 10, 15
  .alut:
    dw .s0-1, .s1-1, .s2-1, .s3-1

macro V2_GT_Sprite(n)
  .s<n>:
    LDA.W 5*<n>,Y
    CLC
    ADC.B DP_Temp14
    STA.W OAMLow+(4*<n>),X
    BPL .pieni<n>
    AND.W #$0100
    BNE .reuna<n>
    LDA.W #$0002<<(2*<n>)
    TSB.B DP_Temp1E
  .y<n>:
    SEP #$20
    LDA.W 5*<n>+2,Y
    BMI .ylos<n>
    ADC.B DP_Temp12
    BCC .yValmis<n>
  .piiloon<n>:
    LDA.B #$F0
    BRA .yValmis<n>
  .reuna<n>:
    LDA.W #$0003<<(2*<n>)
    TSB.B DP_Temp1E
    BRA .y<n>
  .pieni<n>:
    AND.W #$0100
    BEQ .y<n>
    LDA.W #$0001<<(2*<n>)
    TSB.B DP_Temp1E
    BRA .y<n>
  .ylos<n>:
    ADC.B DP_Temp12
    BCC .piiloon<n>
  .yValmis<n>:
    STA.W OAMLow+(4*<n>)+1,X
    REP #$20
    LDA.W 5*<n>+3,Y                     ; Torizojen ensimmäinen laatta on 0
    ORA.B DP_Temp03
    STA.W OAMLow+(4*<n>)+2,X
    DEC.B DP_Temp18
endmacro

    %V2_GT_Sprite(0)
    BNE +
    BRL .loppu0
+
    %V2_GT_Sprite(1)
    BNE +
    BRL .loppu1
+
    %V2_GT_Sprite(2)
    BNE +
    BRL .loppu2
+
    %V2_GT_Sprite(3)
    JSR .bitit
    TXA
    CLC
    ADC.W #$0010
    AND.W #$01FF
    TAX
    LDA.B DP_Temp18
    BEQ .valmis
    STZ.B DP_Temp1E
    TYA
    CLC
    ADC.W #5*4
    TAY
    BRL .s0
  .loppu0:
    LDA.W #$0004
    BRA .loppu
  .loppu1:
    LDA.W #$0008
    BRA .loppu
  .loppu2:
    LDA.W #$000C
  .loppu:
    STA.B DP_Temp12
    JSR .bitit
    TXA
    CLC
    ADC.B DP_Temp12
    TAX
  .valmis:
    STX.W OAMStack
    RTS
  .bitit:
    TXA                                 ; yksi tavu neljää spriteä kohti
    LSR #4
    CLC
    ADC.W #OAMHigh
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    ORA.B DP_Temp1E
    STA.B (DP_Temp16)
    RTS
warnpc !ROM_V2_GT_85_Loppu+1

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

; Apuri ja Torizot. Muita vihollisia huoneessa ei ole.
  .torizot:
    LDA.W #.apurinOtsikko-$18
    STA.W Enemy_ID+!GT_Apuri
    LDA.W #!GT_Apuri
    STA.W ActiveEnemyIndices
    LDX.W #$0000
    LDY.W #$0002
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
    CPX.W #!GT_Bomb*2
    BNE .torizo
    STY.W ActiveEnemyIndicesStackPointer
    LDA.W #$FFFF
    STA.W ActiveEnemyIndices,Y
    LDY.W InteractiveEnemyIndicesStackPointer
    STA.W InteractiveEnemyIndices,Y
    PLB
    RTL
  .apurinOtsikko:                       ; kohdat $18-$20: tekoälyt. Ajan ollessa pysähdyksissä ($20) ei tehdä mitään
    dw V2_GT_Valmistelu, V2_GT_Valmistelu, V2_GT_Valmistelu, V2_GT_Valmistelu, $0000
warnpc !ROM_V2_GT_A0_Loppu+1
