; Vaikeutettu Golden Torizo: huoneessa on alusta asti myös Bomb Torizo.
; - Golden Torizo (vihollinen 0) taistelee kuten alkuperäisessä. Bomb Torizo (vihollinen 1) liikkuu ja hyökkää kuten omassa huoneessaan
;   tavallisena: se ei kiipeä kattoon, eivätkä sen vatsa ja pää hajoa, koska molemmat pomot piirretään samoista laatoista.
; - Vain toinen ampuu kerrallaan, ja ammuksia on enintään !V2_GT_AmmuksiaEnintaan: muuten peli hidastuu.
; - Kun toinen kuolee, alkaa raivo: huone himmenee ja eloon jäänyt liikkuu ja hyökkää nopeammin.
; - Voitto kirjataan, kun kummankin kuolinkohtaus on ohi, järjestyksestä riippumatta.
; Alkuperäinen koodi haarautuu alueen mukaan (AreaIndex). Niissä kohdissa kysytään nyt, kumpi Torizo on vuorossa.

V2_GT_Loppuneet = !V2_PomonMuisti+$00   ; montako Torizoa on kuollut loppuun asti
V2_GT_Osuttu    = !V2_PomonMuisti+$02   ; viimeksi osuman saanut: $00 = Golden, $40 = Bomb. SHOW BOSS HEALTH näyttää sen kunnon
V2_GT_OmaPiirto = !V2_PomonMuisti+$04   ; bitti 0: ruudun kulki V2_GT_Viholliset. Bitit 1 ja 2: Golden ja Bomb Torizo näkyvät
V2_DR_Kerrosraja = !V2_PomonMuisti+$04  ; sama paikka: Draygon ei käytä sitä muuhun kuin tietoon, että ruutu kulki kevyttä reittiä
V2_GT_Muita     = !V2_PomonMuisti+$06   ; Samuksen alle piirrettävien ammusten määrä kertaa kaksi
V2_GT_Muut      = !V2_PomonMuisti+$08   ; ja niiden paikat, 18 sanaa

!GT_Kappale = 5                         ; taistelumusiikki
!GT_Bomb = $40                          ; Bomb Torizon vihollispaikka
!GT_BombX = $00A0                       ; istuu lattialla, jonka yli Samus kulkee herättämään Golden Torizon
!GT_BombY = $0183
!GT_Laatikko = 100                      ; näin kaukaa ammus tai Samus ei voi osua Torizoon eikä Draygoniin
!DR_PienenLaatikko = 64                 ; eikä pieneen Draygoniin
!DR_Vihollisia = 8                      ; Draygonin huoneessa: pomon neljä osaa ja neljä pientä Draygonia
!GT_Reuna         = $30                 ; osan yksikään sprite ei ole kauempana osan keskikohdasta
!GT_SpritejaOsassa = 28
!GT_Kokomuisteja = 128
!GT_Kokomuisti   = 12                   ; tavuja: kuvan osoite ja 40 spriten kokobitit
V2_GT_Koot       = $7E7880              ; vihollisten 2-31 lisämuisti: huoneessa on vain viholliset 0 ja 1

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

; Kaksi isoa pomoa on raskas ruutu, joten vihollislistan ja koko ruudun tekee tässä huoneessa oma rutiini. Pelin tavallinen polku
; ei muutu: tähän tullaan vain, kun GlobalOffScreenEnemyProcessingFlag on päällä. Peli itse käyttää arvoa $FFFF (Draygon ja Spore
; Spawn).
org Determine_Which_Enemies_to_Process_resetIndex-$03   ; JMP.W .loopProcessOffscreen
    JMP.W V2_GT_Vihollislista

; === Pomojen omassa pankissa =================================================
org !ROM_V2_GT_Oma_Alku

V2_GT_Hurt:
    LDA.L BR_Vaikea
    BNE +
    JML HurtAI_GoldenTorizo
+   JSL HurtAI_GoldenTorizo
    JML V2_GT_Ruutu

V2_GT_Main:
    LDA.L BR_Vaikea
    BNE +
    JML MainAI_GoldenTorizo
+   JSL MainAI_GoldenTorizo
    JML V2_GT_Ruutu

; Bomb Torizo tässä huoneessa. Kutsut: V2_BT_Hurt ja V2_BT_Main.
V2_GT_BombHurt:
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
    JSL V2_GT_KaksiTorizoa
    BCC .saa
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
    JSL V2_GT_KaksiTorizoa
    BCC .tavallinen
    TXA
    BEQ .tavallinen
    RTL                                 ; Bomb Torizon paletti tummuu itse
  .tavallinen:
    PHX
    LDX.W #$001E
    JMP.W Instruction_Torizo_SetupPaletteTransitionToBlack+$04

V2_GT_Varinvaihto:
    JSL V2_GT_KaksiTorizoa
    BCC .tavallinen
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
    JSL V2_GT_KaksiTorizoa
    BCC .voitto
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
    LDX.W #(!GT_Kokomuisteja*!GT_Kokomuisti)-2
    LDA.W #$0000
-   STA.L V2_GT_Koot,X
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
    LSR
    PLA
    BCC +
    LSR                                 ; väri vaihtuu koko taistelun ajan
+   JML GoldenTorizo_HealthBasedPalette_Handling

; Golden Torizo, joka ruudulla.
V2_GT_Ruutu:
    JSR V2_GT_Yhteinen
    LDX.W EnemyIndex
    BRA V2_GT_Torizo

; Bomb Torizo, joka ruudulla. Yhteiset asiat hoitaa Golden Torizo niin kauan kuin se on huoneessa.
V2_GT_BombRuutu:
    LDA.W Enemy_ID
    CMP.W #EnemyHeaders_GoldenTorizo
    BEQ +
    JSR V2_GT_Yhteinen
+   LDX.W EnemyIndex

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
    JSL V2_GT_KaksiTorizoa
    BCC .tavallinen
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
    JSL V2_GT_KaksiTorizoa
    BCS V2_GT_AmmuHuone                 ; ei pomon palettia 7: ammuksen omat värit ovat keltaiset
    LDY.W #EnemyProjectile_BombTorizoChozoOrbs
    BRA V2_GT_AmmuX
V2_GT_BombKaari:
    LDY.W #V2_Ammus_BombKaari
    JSL V2_GT_KaksiTorizoa
    BCS V2_GT_AmmuHuone
    LDY.W #EnemyProjectile_BombTorizoSonicBoom
V2_GT_AmmuX:
    JSR V2_GT_Taynna
    BCS V2_GT_EiAmmu
    JML SpawnEnemyProjectileY_ParameterA_XGraphics
V2_GT_BombSivallus:
    LDY.W #V2_Ammus_BombSivallus
    JSL V2_GT_KaksiTorizoa
    BCS V2_GT_AmmuHuone
    LDY.W #EnemyProjectile_BombTorizoExplosiveSwipe
V2_GT_AmmuHuone:
    JSR V2_GT_Taynna
    BCS V2_GT_EiAmmu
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
    RTL
  .ei:
    PLA
    CLC
    RTL

; C = 1: uusi ammus ei mahdu. A, X ja Y säilyvät.
V2_GT_Taynna:
    JSL V2_GT_KaksiTorizoa
    BCC +
    PHA
    JSL V2_GT_LaskeAmmukset
    CMP.W #!V2_GT_AmmuksiaEnintaan
    PLA
+   RTS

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

warnpc !ROM_V2_GT_85_Loppu+1

; === Ruudun kulku ============================================================
; Kahden Torizon ja HARD-Draygonin huoneissa. Samat asiat samassa järjestyksessä kuin pelin rutiinissa GameState_8_MainGameplay,
; mutta ilman turhaa työtä: tyhjät paikat (PLM:t, spriteoliot, ammukset) ohitetaan yhdellä silmäyksellä, osumia ei tarkisteta
; kaukaa, ja Torizot ja Draygonin osat piirretään omalla rutiinilla. Lopputulos on sama. Testit vertaavat sitä pelin omiin rutiineihin.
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
+   JSL DrawSamusAndProjectiles
    LDA.W GlobalOffScreenEnemyProcessingFlag    ; 1 = Torizot, 2 = Draygon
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
    CMP.W #$0200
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
    CMP.W #$0200
    BCS .piirretty
    LDA.B DP_Temp12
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
