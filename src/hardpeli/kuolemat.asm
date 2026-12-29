; Peruspelin HARD: kuolemalaskuri (0..999).
; - Tallentuu heti kuoleman hetkellä SRAMiin (!HP_KuolematSRAM, 3 tallennuspaikkaa x 4 tavua), jotta lataaminen ei nollaa kuolemia.
; - Nollautuu uuden pelin alussa ja tiedoston poistossa (File Clear); kopioituu tiedoston kopioinnissa (File Copy).
; - Näkyy kolmessa paikassa:
;   1) SAMUS DATA -ruudussa HARD-sanan vieressä ("HARD D:XXX")
;   2) Taukovalikossa alakehyksessä ("HARD" vasemmalla, "DEATHS XXX" oikealla) sekä MAP- että SAMUS-sivulla
;   3) Pelin loppuruudussa CLEAR TIME -rivin alla ("DEATHS  XXX")

org $82DC95                         ; GameState_13_DeathSequence_Start: LDX.W #$017E : LDA.W #$0000 (6 tavua, silmukoiden ulkopuolella)
    JSL HP_Kuolema
    NOP #2

org $819CC8                         ; FileSelectMenu_Index19_FileClear_DoFileClear: LDA.W #$0000 : STA.L SRAM_Checksum0,X (7 tavua)
    JSL HP_TyhjennaPaikka
    NOP #3

org $8BD480                         ; CinematicFunction_Ending_Setup: STZ DP_IRQCmd : STZ DP_NextIRQCmd : LDX #$0008 (7 tavua)
    JSR.W HP_LoppuTalteen
    NOP #4

org $8BF440                         ; Inst_CineSpriteObject_SpawnClearTime_Minutes_OnesDigit: LDY #... : JSR Spawn (6 tavua)
    JSR.W HP_LoppuKuolematAseta
    NOP #3

org HP_Asemat_F0Loppu

; A = tallennuspaikka 0-2. Palauttaa A = kuolemat (0..999). Jos merkintä puuttuu tai on virheellinen, palauttaa 0. X ja Y säilyvät.
HP_LueKuolematSRAM:
    PHX
    AND.W #$0003
    ASL
    ASL
    TAX
    LDA.L !HP_KuolematSRAM,X
    EOR.W #$FFFF
    CMP.L !HP_KuolematSRAM+2,X
    BNE .nolla
    EOR.W #!HP_KuolemaAvain^$FFFF
    CMP.W #1000
    BCS .nolla
    PLX
    RTL
  .nolla:
    LDA.W #$0000
    PLX
    RTL

; A = kuolemat (0..999), Y = tallennuspaikka 0-2. X ja Y säilyvät.
HP_KirjoitaKuolematSRAM:
    PHX
    PHA
    TYA
    AND.W #$0003
    ASL
    ASL
    TAX
    PLA
    CMP.W #1000
    BCC +
    LDA.W #999
+   EOR.W #!HP_KuolemaAvain
    STA.L !HP_KuolematSRAM,X
    EOR.W #$FFFF
    STA.L !HP_KuolematSRAM+2,X
    PLX
    RTL

; Uusi peli alkaa tai tallennus ladataan (kutsutaan BR_AloitaPeli:stä, BR_Tila == 0).
; A = SRAMMirror_LoadingGameState (0 = uusi peli). A säilyy palatessa.
HP_AloitaTaiLataa:
    PHA
    PHY
    CMP.W #$0000
    BNE .lataa
    ; Uusi peli: nollaa paikan kuolemalaskuri vain HARDissa (NORMAL ei koske SRAMiin ennen tallennusta)
    LDA.W #$0000
    STA.L HP_Kuolemat
    LDA.L V2_PeliValinta
    BEQ .paluu
    LDY.W SaveSlotSelected
    LDA.W #$0000
    JSL HP_KirjoitaKuolematSRAM
    BRA .paluu
  .lataa:
    LDA.W SaveSlotSelected
    JSL HP_LueKuolematSRAM
    STA.L HP_Kuolemat
  .paluu:
    PLY
    PLA
    RTL

; Peli latautuu tallennuksesta / Game Overin jälkeen (kutsutaan BR_LataaAloituspaikka:sta, BR_Tila == 0).
HP_LataaKuolemat:
    LDA.W SaveSlotSelected
    JSL HP_LueKuolematSRAM
    STA.L HP_Kuolemat
    LDA.W #$0000
    STA.L HP_ValkeaSade
    RTL

; Samus kuoli (GameState_13_DeathSequence_Start). Korvaa LDX #$01FE : LDA.L Palettes,X.
HP_Kuolema:
    LDA.L BR_Tila
    BNE .paluu
    LDA.L V2_PeliValinta
    BEQ .paluu
    PHY
    LDA.W SaveSlotSelected
    JSL HP_LueKuolematSRAM
    CMP.W #999
    BCS +
    INC
+   STA.L HP_Kuolemat
    LDY.W SaveSlotSelected
    JSL HP_KirjoitaKuolematSRAM
    PLY
  .paluu:
    LDX.W #$017E                    ; korvatut käskyt
    LDA.W #$0000
    RTL

; File Copy: kopioi kuolemalaskurin lähtöpaikasta kohdepaikkaan. X ja Y säilyvät.
HP_KopioiKuolemat:
    PHX
    PHY
    LDA.W TitleMenu_FileCopySrcFileClearSlot
    JSL HP_LueKuolematSRAM
    LDY.W TitleMenu_FileCopyDestSlot
    JSL HP_KirjoitaKuolematSRAM
    PLY
    PLX
    RTL

; File Clear: nollaa poistetun paikan HARD-merkinnän ja kuolemalaskurin. Korvaa LDA #$0000 : STA.L SRAM_Checksum0,X.
HP_TyhjennaPaikka:
    PHY
    LDY.W TitleMenu_FileCopySrcFileClearSlot
    LDA.W #$0000
    JSL HP_KirjoitaKuolematSRAM
    PHX
    TYA
    AND.W #$0003
    ASL
    ASL
    TAX
    LDA.W #$0000
    STA.L !V2_Merkinnat,X
    STA.L !V2_Merkinnat+2,X
    PLX
    PLY
    LDA.W #$0000                    ; korvatut käskyt
    STA.L SRAM_Checksum0,X
    RTL

; Jaetaan A (0..999) kolmeksi numeroksi: HP_LoppuKuolemat (+0 sadat, +2 kymmenet, +4 ykköset). X ja Y säilyvät.
HP_JaaKolmeNumeroa:
    STA.W $4204
    SEP #$20
    LDA.B #100
    STA.W $4206
    NOP #7
    REP #$20
    LDA.W $4214
    STA.L HP_LoppuKuolemat
    LDA.W $4216
    STA.W $4204
    SEP #$20
    LDA.B #10
    STA.W $4206
    NOP #7
    REP #$20
    LDA.W $4214
    STA.L HP_LoppuKuolemat+2
    LDA.W $4216
    STA.L HP_LoppuKuolemat+4
    RTL

; SAMUS DATA -ruutu: piirtää "DEATHS XXX" oikealle tasattuna (sarakkeet 21..30, suoraan 00:00 alle) samalle riville kuin HARD.
; X = HARDin alku MenuTilemapissa (sarake 3), Y = paikka 0-2. X ja Y säilyvät.
HP_NaytaKuolematValikossa:
    PHX
    PHY
    TYA
    JSL HP_LueKuolematSRAM
    JSL HP_JaaKolmeNumeroa
    LDA.W #$206D                    ; 'D'
    STA.L MenuTilemap+36,X
    LDA.W #$206E                    ; 'E'
    STA.L MenuTilemap+38,X
    LDA.W #$206A                    ; 'A'
    STA.L MenuTilemap+40,X
    LDA.W #$207D                    ; 'T'
    STA.L MenuTilemap+42,X
    LDA.W #$2071                    ; 'H'
    STA.L MenuTilemap+44,X
    LDA.W #$207C                    ; 'S'
    STA.L MenuTilemap+46,X
    ; Oikealle tasatut numerot sarakkeisiin 28..30 (X+50..X+54)
    LDA.L HP_LoppuKuolemat          ; sadat
    BEQ .eiSatoja
    CLC
    ADC.W #$2060
    STA.L MenuTilemap+50,X
    LDA.L HP_LoppuKuolemat+2
    CLC
    ADC.W #$2060
    STA.L MenuTilemap+52,X
    BRA .ykkoset
  .eiSatoja:
    LDA.L HP_LoppuKuolemat+2        ; kymmenet
    BEQ .ykkoset
    CLC
    ADC.W #$2060
    STA.L MenuTilemap+52,X
  .ykkoset:
    LDA.L HP_LoppuKuolemat+4        ; ykköset
    CLC
    ADC.W #$2060
    STA.L MenuTilemap+54,X
    PLY
    PLX
    RTL

; Taukovalikko (MAP ja SAMUS): kirjoittaa alakehyksen riville 24 (VRAM $3B00) sanat "HARD" ja "DEATHS XXX".
; Kutsutaan BR_LataaTauko:sta, kun pakkopimennys on vielä päällä ja BR_Tila == 0.
HP_TaukoKuolemat:
    LDA.L V2_PeliValinta
    BNE +
    RTL
+   PHX
    PHY
    LDA.L HP_Kuolemat
    JSL HP_JaaKolmeNumeroa
    SEP #$20
    LDA.B #$80
    STA.W $2115                     ; VRAM-osoite kasvaa yhdellä sanalla
    REP #$20
    ; Vasemmalle (rivi 24, sarakkeet 2..7): " HARD "
    LDA.W #$3B02
    STA.W $2116
    LDX.W #$0000
-   LDA.L .hardLaatat,X
    STA.W $2118
    INX
    INX
    CPX.W #.hardLaatatLoppu-.hardLaatat
    BNE -
    ; Oikealle (rivi 24, sarakkeet 18..29): " DEATHS XXX "
    LDA.W #$3B12
    STA.W $2116
    LDX.W #$0000
-   LDA.L .deathsLaatat,X
    STA.W $2118
    INX
    INX
    CPX.W #.deathsLaatatLoppu-.deathsLaatat
    BNE -
    ; Numerot (etunollat välilyönteinä $2801)
    LDA.L HP_LoppuKuolemat
    BEQ .tEiSatoja
    CLC
    ADC.W #$2804
    STA.W $2118
    LDA.L HP_LoppuKuolemat+2
    CLC
    ADC.W #$2804
    STA.W $2118
    BRA .tYkkoset
  .tEiSatoja:
    LDA.W #$2801
    STA.W $2118
    LDA.L HP_LoppuKuolemat+2
    BEQ .tEiKymmenia
    CLC
    ADC.W #$2804
    STA.W $2118
    BRA .tYkkoset
  .tEiKymmenia:
    LDA.W #$2801
    STA.W $2118
  .tYkkoset:
    LDA.L HP_LoppuKuolemat+4
    CLC
    ADC.W #$2804
    STA.W $2118
    LDA.W #$2801                    ; loppuun väli ennen kehysviivaa
    STA.W $2118
    PLY
    PLX
  .paluu:
    RTL

; Taukovalikon fontti: 'A'..'Z' = $30..$49, '0'..'9' = $04..$0D, tyhjä = $01. Paletti $2400 = kulta, $2800 = valkoinen.
  .hardLaatat:
    dw $2801, $2430+('H'-'A'), $2430+('A'-'A'), $2430+('R'-'A'), $2430+('D'-'A'), $2801
  .hardLaatatLoppu:
  .deathsLaatat:
    dw $2801, $2430+('D'-'A'), $2430+('E'-'A'), $2430+('A'-'A'), $2430+('T'-'A'), $2430+('H'-'A'), $2430+('S'-'A'), $2801
  .deathsLaatatLoppu:

HP_Kuolemat_F0Loppu:
warnpc !ROM_HardPeli_F0_Loppu+1

; --- Pelin loppuruutu (pankit $8B ja $8C) ------------------------------------

org !ROM_HardPeli_8B_Alku

; Ennen kuin loppuvideo purkaa grafiikkaa pankkiin $7F, otetaan HARD-lippu ja kuolemat talteen SRAMiin (!HP_LoppuSRAM).
HP_LoppuTalteen:
    LDA.L BR_Tila
    BNE .eiHard
    LDA.L V2_PeliValinta
    BEQ .eiHard
    LDA.W #$0001
    STA.L !HP_LoppuSRAM
    LDA.L HP_Kuolemat
    STA.L !HP_LoppuSRAM+2
    BRA .jatka
  .eiHard:
    LDA.W #$0000
    STA.L !HP_LoppuSRAM
    STA.L !HP_LoppuSRAM+2
  .jatka:
    STZ.B DP_IRQCmd                 ; korvatut käskyt
    STZ.B DP_NextIRQCmd
    LDX.W #$0008
    RTS

; Korvaa Inst_CineSpriteObject_SpawnClearTime_Minutes_OnesDigit:n keskiosan. DB = $8B.
HP_LoppuKuolematAseta:
    LDY.W #CinematicSpriteObjectDefinitions_ClearTime_Minutes_OnesDigit
    JSR.W Spawn_CinematicSpriteObject_Y
    LDA.L !HP_LoppuSRAM
    BEQ .paluu
    LDA.L !HP_LoppuSRAM+2
    JSL HP_JaaKolmeNumeroa
    LDY.W #HP_CineDef_Deaths
    JSR.W Spawn_CinematicSpriteObject_Y
    ; Spawnaa numerot vasemmalle tasattuna X = $009C, $00A4, $00AC (CLEAR TIME -numeroiden alle)
    LDA.L HP_LoppuKuolemat
    BEQ .eiSatoja
    LDA.W #$009C
    LDY.W #HP_CineDef_Deaths_Sadat
    JSR.W Spawn_CinematicSpriteObject_Y
    LDA.W #$00A4
    LDY.W #HP_CineDef_Deaths_Kymmenet
    JSR.W Spawn_CinematicSpriteObject_Y
    LDA.W #$00AC
    LDY.W #HP_CineDef_Deaths_Ykkoset
    JSR.W Spawn_CinematicSpriteObject_Y
    RTS
  .eiSatoja:
    LDA.L HP_LoppuKuolemat+2
    BEQ .vainYkkoset
    LDA.W #$009C
    LDY.W #HP_CineDef_Deaths_Kymmenet
    JSR.W Spawn_CinematicSpriteObject_Y
    LDA.W #$00A4
    LDY.W #HP_CineDef_Deaths_Ykkoset
    JSR.W Spawn_CinematicSpriteObject_Y
    RTS
  .vainYkkoset:
    LDA.W #$009C
    LDY.W #HP_CineDef_Deaths_Ykkoset
    JSR.W Spawn_CinematicSpriteObject_Y
  .paluu:
    RTS

HP_CineDef_Deaths:
    dw HP_CineInit_Deaths, PreInstruction_CinematicSpriteObject_Text, HP_CineInst_Deaths
HP_CineDef_Deaths_Sadat:
    dw HP_CineInit_Sadat, PreInstruction_CinematicSpriteObject_Text, InstList_ClearTimeDigit_0
HP_CineDef_Deaths_Kymmenet:
    dw HP_CineInit_Kymmenet, PreInstruction_CinematicSpriteObject_Text, InstList_ClearTimeDigit_0
HP_CineDef_Deaths_Ykkoset:
    dw HP_CineInit_Ykkoset, PreInstruction_CinematicSpriteObject_Text, InstList_ClearTimeDigit_0

HP_CineInst_Deaths:
    dw $000F, HP_Spritemap_DEATHS
    dw CinematicSpriteObject_Instruction_GotoY
    dw HP_CineInst_Deaths

HP_CineInit_Deaths:
    LDA.W #$0080
    STA.W CinematicSpriteObject_XPositions,Y
    LDA.W #$00B8                    ; 24 px CLEAR TIME -rivin ($00A0) alla
    STA.W CinematicSpriteObject_YPositions,Y
    LDA.W #$0200                    ; keltainen, kuten CLEAR TIME
    STA.W CinematicSpriteObject_PaletteIndices,Y
    RTS

HP_CineInit_Sadat:
    LDA.L HP_LoppuKuolemat
    BRA HP_CineInit_Numero
HP_CineInit_Kymmenet:
    LDA.L HP_LoppuKuolemat+2
    BRA HP_CineInit_Numero
HP_CineInit_Ykkoset:
    LDA.L HP_LoppuKuolemat+4
HP_CineInit_Numero:
    JSR.W CinematicSpriteObject_InstListPointer_PlusA_Times8
    LDA.W CinematicSpriteObject_InitParam
    STA.W CinematicSpriteObject_XPositions,Y
    LDA.W #$00B8
    STA.W CinematicSpriteObject_YPositions,Y
    LDA.W #$0000                    ; valkoinen, kuten CLEAR TIME -numerot
    STA.W CinematicSpriteObject_PaletteIndices,Y
    RTS

warnpc !ROM_HardPeli_8B_Loppu+1

org !ROM_HardPeli_8C_Alku

; "DEATHS" (6 kirjainta x 2 laattaa = 12 spritemap-riviä), vasen reuna X = $1C0 kuten "CLEAR TIME".
; Kukin spritemap-rivi: dw x_off : db y_off : dw (prio<<12)|(pal<<9)|tile
macro HP_LoppuLaatta(x, y, tile)
    dw <x>
    db <y>
    dw $3000|<tile>
endmacro

HP_Spritemap_DEATHS:
    dw $000C
    %HP_LoppuLaatta($01C0, $F8, $0123)      ; D ylä
    %HP_LoppuLaatta($01C0, $00, $0133)      ; D ala
    %HP_LoppuLaatta($01C8, $F8, $0124)      ; E ylä
    %HP_LoppuLaatta($01C8, $00, $0134)      ; E ala
    %HP_LoppuLaatta($01D0, $F8, $0120)      ; A ylä
    %HP_LoppuLaatta($01D0, $00, $0130)      ; A ala
    %HP_LoppuLaatta($01D8, $F8, $0143)      ; T ylä
    %HP_LoppuLaatta($01D8, $00, $0153)      ; T ala
    %HP_LoppuLaatta($01E0, $F8, $0127)      ; H ylä
    %HP_LoppuLaatta($01E0, $00, $0137)      ; H ala
    %HP_LoppuLaatta($01E8, $F8, $0142)      ; S ylä
    %HP_LoppuLaatta($01E8, $00, $0152)      ; S ala

warnpc !ROM_HardPeli_8C_Loppu+1
