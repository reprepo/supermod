; Kierroksen aloitus, kuolema ja tallennuksen esto.

org $82EEC3                 ; GameOptionsMenu_4_StartGame: LDA.L SRAMMirror_LoadingGameState
    JSL BR_AloitaPeli

org $82805B                 ; pelin lataus: JSL LoadFromLoadStation
    JSL BR_LataaAloituspaikka

org $818000                 ; SaveToSRAM: PHP : REP #$30 : PHB
    JML BR_EstaTallennus

org $81915D                 ; Game Over, "jatka peliä": LDA.L SRAMMirror_LoadingGameState
    JML BR_GameOverJatka

org GameState_1E_22_25_Intro_CeresGoesBoom_SamusGoesToZebes ; $828B0E: alkuintro ja lento Zebesille
    JSL BR_IntroRuutu


org BR_KoodiAlku

; Peli alkaa asetusvalikosta. Palauttaa A:ssa pelitilan, johon siirrytään (0 = intro).
BR_AloitaPeli:
    LDA.L BR_Tila           ; valikko on valinnut tilan
    BEQ .tavallinen
  .bossRush:
    JSL BR_AlustaKierros
    LDA.W #$0006            ; suoraan pelin lataukseen, ei introa eikä karttaa
    RTL
  .tavallinen:
    LDA.W DisableMinimap    ; BR_MerkitseKartta jättää tähän arvon $8000-, eikä uusi peli nollaa sitä
    BPL +
    STZ.W DisableMinimap
+   LDA.L SRAMMirror_LoadingGameState
    JSL HP_AloitaTaiLataa
    RTL


; Asettaa kierroksen alkutilan. Näppäinasetukset ja valikon muut valinnat säilyvät.
BR_AlustaKierros:
    PHP
    REP #$30
    PHX
    LDA.W #$0000
    LDX.W #$00EE
  .tapahtumat:              ; $7ED820-D90F: tapahtumat, pomot, esineet, ovet, asemat
    STA.L SRAMMirror_Event,X
    DEX
    DEX
    BPL .tapahtumat
    LDA.W #$FFFF
    LDX.W #$003E
  .esineet:                 ; pomohuoneiden esineet on jo kerätty: ne toisivat ammuksia ja energiaa
    STA.L SRAMMirror_Items,X
    DEX
    DEX
    BPL .esineet
    LDA.W #$4000            ; Spore Spawnin huoneen vihreä ovi ($2E) on sininen: superohjuksia ei vielä ole
    STA.L SRAMMirror_Doors+4
    LDA.W #$0000
    LDX.W #$06FE
  .kartta:
    STA.L ExploredMapTiles,X
    DEX
    DEX
    BPL .kartta
    STA.L BR_Pomo
    STA.L BR_KelloKay
    STA.L BR_Valmis
    STA.L BR_PaikkaX
    STA.L BR_ViestiNahty
    LDX.W #BR_ValintaMuistiLoppu-BR_Valinta-2
  .valinta:                 ; uusi kierros arpoo puuttuvat kyvyt uudestaan
    STA.L BR_Valinta,X
    DEX
    DEX
    BPL .valinta
    LDX.W #!BR_V4MuistiKoko-2
  .vihjeet:                 ; vihjeet häviävät kuolemassa
    STA.L !BR_V4Muisti_Alku,X
    DEX
    DEX
    BPL .vihjeet
    JSL Vihje_Arvo
    JSL Varjo_NollaaVahingot
    STZ.W IGTFrames
    STZ.W IGTSeconds
    STZ.W IGTMinutes
    STZ.W IGTHours
    STZ.W CollectedItems
    STZ.W EquippedItems
    STZ.W CollectedBeams
    STZ.W EquippedBeams
    STZ.W ReserveMissiles
    LDA.W #1499
    STA.W Energy
    STA.W MaxEnergy
    LDA.W #400
    STA.W ReserveEnergy
    STA.W MaxReserveEnergy
    LDA.W #$0001            ; varatankit käyttöön automaattisesti
    STA.W ReserveTankMode
    LDA.W #230
    STA.W Missiles
    STA.W MaxMissiles
    STZ.W SuperMissiles     ; nämä antaa BR_AnnaAseet myöhemmin
    STZ.W MaxSuperMissiles
    STZ.W PowerBombs
    STZ.W MaxPowerBombs
    STZ.W SelectedHUDItem
    STZ.W AutoCancelHUDItemIndex
    JSL BR_NollaaKello
    JSL BR_AnnaKyvyt
    LDA.W #$0005            ; ei Ceresiä eikä laskeutumista
    STA.L SRAMMirror_LoadingGameState
    PLX
    PLP
    RTL


; Samuksen aloituspaikka: aloituskammio.
BR_LataaAloituspaikka:
    LDA.L BR_Tila
    BNE .bossRush
    STA.L BR_Vaikea         ; kuoleman jälkeen: tallennushuoneessa ei ole pomoa (V2_HuoneVaihtuu)
    JSL HP_LataaKuolemat
    JML LoadFromLoadStation
  .bossRush:
    LDA.L TG_Tila
    BEQ +
    JML TG_LataaAloituspaikka
+   LDA.W #$0001
    STA.W SaveStationLockoutFlag
    LDA.W #Huone_Aloitus
    STA.W RoomPointer
    LDA.W #Ovi_Aloitukseen
    STA.W DoorPointer
    STZ.W DoorBTS
    STZ.W Layer1XPosition
    STZ.W BG1XOffset
    STZ.W Layer1YPosition
    STZ.W BG1YOffset
    STZ.B DP_BG1XScroll
    STZ.B DP_BG1YScroll
    LDA.W #$0080+!Huone_AlkuSamusX
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    LDA.W #!Huone_AlkuSamusY
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    LDA.L Huone_Aloitus+1
    AND.W #$00FF
    STA.W AreaIndex
    STZ.W LoadStationIndex
    STZ.W DisableMinimap
    JSL LoadMirrorOfCurrentAreasMapExplored
    RTL


; Kierrosta ei voi tallentaa, eikä se saa koskea tallennuspaikkaan.
BR_EstaTallennus:
    PHP
    REP #$30
    PHA
    LDA.L BR_Tila
    BNE .esta
    LDA.B $01,S
    JSL .tallenna
    LDA.B $01,S
    JSL V2_MerkitseTallennus
  .esta:
    PLA
    PLP
    RTL
  .tallenna:
    PHP                     ; korvatut käskyt
    REP #$30
    PHB
    JML $818004


; Game Over -ruudun "jatka": boss rushissa kierros alkaa alusta.
BR_GameOverJatka:
    LDA.L BR_Tila
    BNE .bossRush
    LDA.L SRAMMirror_LoadingGameState
    JML $819161
  .bossRush:
    JSL BR_AlustaKierros
    LDA.W #$0006
    STA.W GameState
    JML $81917B             ; RTS


; Alkuintron ($1E) ja Ceresin räjähdyksen ($22) ohitus Startilla suoraan Zebesin laskeutumispaikalle.
; $25 (Samus kuoli Ceresillä) ei ohitu. Jos Startia ei paineta, intro ja Ceres toimivat täysin alkuperäisesti.
BR_AloitusLoppu:

org !ROM_Kulku_80_Alku

BR_IntroRuutu:
    JSL GameState_1E_22_25_Intro_CeresGoesBoom_SamusGoesToZebes_8B
    PHP
    REP #$30
    LDA.W GameState
    CMP.W #$001E
    BEQ .tarkistaNappi
    CMP.W #$0022
    BNE .paluu
  .tarkistaNappi:
    LDA.B DP_Controller1New
    BIT.W #$1000            ; Start
    BNE .ohita
  .paluu:
    PLP
    RTL
  .ohita:
    LDA.W GameState
    CMP.W #$001E
    BNE .laskeutumispaikalle
    ; CinematicFunction_Intro_Initial tallensi napit (BackupControllerBindingsDemo) ja antoi 900 ohjusta.
    LDX.W #$000C
  .palautaNapit:
    LDA.W BackupControllerBindingsDemo,X
    STA.W ShotBinding,X
    DEX
    DEX
    BPL .palautaNapit
    STZ.W MaxMissiles
    STZ.W Missiles
  .laskeutumispaikalle:
    LDA.W MaxEnergy
    STA.W Energy
    SEP #$20
    LDA.B #$80              ; kuva mustaksi heti, ettei Mode 7 -tila vilahda ennen huoneen latausta
    STA.B DP_Brightness
    REP #$20
    JSL EnableNMI
    JSL Wait_End_VBlank_Clear_HDMA
    JSL DisableHVCounterInterrupts
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    STZ.B DP_BG2XScroll
    STZ.B DP_BG3XScroll
    STZ.B DP_BG2YScroll
    STZ.B DP_BG3YScroll
    STZ.W CeresStatus
    STZ.W TimerStatus
    STZ.B DP_IRQCmd
    STZ.B DP_NextIRQCmd
    LDA.W #MessageBoxIndex-2-Mode7TransformationAngle
    TAX
  .nollaaIntro:
    STZ.W Mode7TransformationAngle,X
    DEX
    DEX
    BPL .nollaaIntro
    STZ.W AreaIndex
    STZ.W LoadStationIndex
    JSL LoadMirrorOfCurrentAreasMapExplored
    LDA.L SRAMMirror_UsedSaveStationsElevators
    ORA.W #$0001
    STA.L SRAMMirror_UsedSaveStationsElevators
    LDA.W #$0005
    STA.L SRAMMirror_LoadingGameState
    LDA.W SaveSlotSelected
    JSL SaveToSRAM
    LDA.W #$0006
    STA.W GameState
    PLP
    RTL

warnpc !ROM_Kulku_80_Loppu+1
