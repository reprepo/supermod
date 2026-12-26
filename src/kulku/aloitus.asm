; Kierroksen aloitus, kuolema ja tallennuksen esto.

org $82EEC3                 ; GameOptionsMenu_4_StartGame: LDA.L SRAMMirror_LoadingGameState
    JSL BR_AloitaPeli

org $82805B                 ; pelin lataus: JSL LoadFromLoadStation
    JSL BR_LataaAloituspaikka

org $818000                 ; SaveToSRAM: PHP : REP #$30 : PHB
    JML BR_EstaTallennus

org $81915D                 ; Game Over, "jatka peliä": LDA.L SRAMMirror_LoadingGameState
    JML BR_GameOverJatka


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
    LDA.L SRAMMirror_LoadingGameState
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


; Antaa vuorossa olevan pomon kyvyt ja aseet. Pelaajan pois kytkemät kyvyt pysyvät pois, uudet kytketään päälle.
BR_AnnaKyvyt:
    LDA.L BR_Pomo
    ASL
    TAX
    LDA.W CollectedItems
    EOR.W #$FFFF
    AND.L BR_PomoKyvyt,X    ; uudet
    ORA.W EquippedItems
    STA.W EquippedItems
    LDA.L BR_PomoKyvyt,X
    STA.W CollectedItems
    LDA.W CollectedBeams
    EOR.W #$FFFF
    AND.L BR_PomoSateet,X
    ORA.W EquippedBeams
    AND.L BR_PomoSateet,X   ; korvattu säde pois
    STA.W EquippedBeams
    LDA.L BR_PomoSateet,X
    STA.W CollectedBeams
    LDA.L BR_PomoKyvyt,X
    BIT.W #!Grapple
    BEQ .eiGrapplea
    JSL AddGrappleToHUDTilemap
  .eiGrapplea:
    LDA.L BR_Pomo
    ASL
    TAX
    LDA.L BR_PomoKyvyt,X
    BIT.W #!XRay
    BEQ .eiXRayta
    JSL AddXrayToHUDTilemap
  .eiXRayta:                ; jatkuu suoraan aseisiin

; Antaa vuorossa olevaan pomoon mennessä saadut aseet. Uusi ase tulee kerran täytenä: maksimi kertoo, onko se jo saatu.
BR_AnnaAseet:
    LDA.L BR_Pomo
    CMP.W #!BR_SuperohjuksetPomo
    BCC .eiSuperohjuksia
    LDA.W MaxSuperMissiles
    BNE .eiSuperohjuksia
    LDA.W #!BR_AseitaTaynna
    STA.W SuperMissiles
    STA.W MaxSuperMissiles
    JSL AddSuperMissilesToHUDTilemap
  .eiSuperohjuksia:
    LDA.L BR_Pomo
    CMP.W #!BR_PowerBombitPomo
    BCC .paluu
    LDA.W MaxPowerBombs
    BNE .paluu
    LDA.W #!BR_AseitaTaynna
    STA.W PowerBombs
    STA.W MaxPowerBombs
    JSL AddPowerBombsToHUDTilemap
  .paluu:
    RTL


; Samuksen aloituspaikka: aloituskammio.
BR_LataaAloituspaikka:
    LDA.L BR_Tila
    BNE .bossRush
    JML LoadFromLoadStation
  .bossRush:
    LDA.W #$0001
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
    PHB
    PHA
    LDA.L BR_Tila
    BNE .esta
    PLA
    JML $818004
  .esta:
    PLA
    PLB
    PLP
    RTL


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

BR_AloitusLoppu:
