; Peruspelin HARD: täyttöasemien vaihtokauppa ja YES/NO-vahvistus.
; - Energy Recharge Station: 1 missile per 3 HP (pyöristys ylös täyteen, tai kaikki saatavilla olevat ohjukset).
; - Missile Recharge Station: 1 HP per 1 missile (vain tavalliset ohjukset, pysähtyy viimeistään 1 HP:hen).
; - Samuksen alus ei käytä näitä PLM-rutiineja, joten alus täyttää edelleen ilmaiseksi.

org Instruction_PLM_Activate_EnergyStation          ; $848CAF: PHX : PHY : LDA.W MaxEnergy (5 tavua)
    JMP.W HP_EnergiaAsema
    NOP #2

org Instruction_PLM_Activate_MissileStation         ; $848CD0: PHX : PHY : LDA.W MaxMissiles (5 tavua)
    JMP.W HP_OhjusAsema
    NOP #2

org !ROM_HardPeli_84_Alku

HP_EnergiaAsema:
    PHX
    PHY
    LDA.L BR_Tila
    BNE .alkup
    LDA.L V2_PeliValinta
    BEQ .alkup
    LDA.W MaxEnergy
    CMP.W Energy
    BEQ .vapauta
    JSL HP_LaskeEnergiaVaihto
    JSL HP_AsemaVahvistus
    CMP.W #$0000
    BNE .vapauta
    LDA.W Missiles
    SEC
    SBC.L HP_AsemaHinta
    STA.W Missiles
    LDA.W Energy
    CLC
    ADC.L HP_AsemaMaara
    CMP.W MaxEnergy
    BCC +
    LDA.W MaxEnergy
+   STA.W Energy
    LDA.W #$0015                    ; ENERGY RECHARGE COMPLETED.
    JSL MessageBox_Routine
  .vapauta:
    LDA.W #$0001
    JSL Run_Samus_Command
    PLY
    PLX
    RTS
  .alkup:
    LDA.W MaxEnergy
    JMP.W Instruction_PLM_Activate_EnergyStation+5

HP_OhjusAsema:
    PHX
    PHY
    LDA.L BR_Tila
    BNE .alkup
    LDA.L V2_PeliValinta
    BEQ .alkup
    LDA.W MaxMissiles
    CMP.W Missiles
    BEQ .vapauta
    JSL HP_LaskeOhjusVaihto
    JSL HP_AsemaVahvistus
    CMP.W #$0000
    BNE .vapauta
    LDA.W Energy
    SEC
    SBC.L HP_AsemaHinta
    STA.W Energy
    LDA.W Missiles
    CLC
    ADC.L HP_AsemaMaara
    CMP.W MaxMissiles
    BCC +
    LDA.W MaxMissiles
+   STA.W Missiles
    LDA.W #$0016                    ; MISSILE RELOAD COMPLETED.
    JSL MessageBox_Routine
  .vapauta:
    LDA.W #$0001
    JSL Run_Samus_Command
    PLY
    PLX
    RTS
  .alkup:
    LDA.W MaxMissiles
    JMP.W Instruction_PLM_Activate_MissileStation+5

warnpc !ROM_HardPeli_84_Loppu+1

org HP_Sade_F0Loppu

; Laskee HP_AsemaHinta (ohjukset), HP_AsemaMaara (HP) ja HP_AsemaTyyppi = 0.
HP_LaskeEnergiaVaihto:
    LDA.W #$0000
    STA.L HP_AsemaTyyppi
    LDA.W Missiles
    BEQ .eiVaraa
    LDA.W MaxEnergy
    SEC
    SBC.W Energy                    ; puuttuva HP (> 0)
    PHA
    CLC
    ADC.W #$0002                    ; ceil(puuttuva / 3)
    STA.W $4204
    SEP #$20
    LDA.B #$03
    STA.W $4206
    NOP #7
    REP #$20
    LDA.W $4214                     ; tarvittavat ohjukset
    CMP.W Missiles
    BCC .taynna
    BEQ .taynna
    ; Ohjukset eivät riitä täyteen: käytä kaikki ohjukset, +3 HP per ohjus
    PLA
    LDA.W Missiles
    STA.L HP_AsemaHinta
    ASL
    CLC
    ADC.W Missiles
    STA.L HP_AsemaMaara
    RTL
  .taynna:
    STA.L HP_AsemaHinta
    PLA
    STA.L HP_AsemaMaara
    RTL
  .eiVaraa:
    STA.L HP_AsemaHinta
    STA.L HP_AsemaMaara
    RTL

; Laskee HP_AsemaHinta (HP), HP_AsemaMaara (ohjukset) ja HP_AsemaTyyppi = 1. Pysähtyy 1 HP:hen.
HP_LaskeOhjusVaihto:
    LDA.W #$0001
    STA.L HP_AsemaTyyppi
    LDA.W Energy
    CMP.W #$0002
    BCC .eiVaraa
    DEC                             ; käytettävissä oleva HP = Energy - 1
    PHA
    LDA.W MaxMissiles
    SEC
    SBC.W Missiles                  ; puuttuvat ohjukset (> 0)
    CMP.B $01,S
    BCC .taynna
    PLA                             ; energia ei riitä täyteen: käytä Energy - 1
    BRA .tallenna
  .taynna:
    PLX                             ; hylkää käytettävissä oleva HP
  .tallenna:
    STA.L HP_AsemaHinta
    STA.L HP_AsemaMaara
    RTL
  .eiVaraa:
    LDA.W #$0000
    STA.L HP_AsemaHinta
    STA.L HP_AsemaMaara
    RTL

HP_Asemat_F0Loppu:

org !ROM_HardPeli_85_Alku

; Näyttää täyttöaseman vahvistusruudun (YES/NO) ja tarkan hinnan, tai ilmoituksen jos resurssit eivät riitä.
; Palauttaa A = 0 (YES) tai A = 2 (NO / ei resursseja).
HP_AsemaVahvistus:
    PHP
    PHB
    PHX
    PHY
    PHK
    PLB
    JSL Cancel_Sound_Effects
    JSR.W Initialise_PPU_for_MessageBoxes
    JSR.W Clear_MessageBox_BG3Tilemap
    REP #$30
    JSR.W HP_KirjoitaAsemaViesti
    JSR.W Setup_PPU_for_Large_MessageBox
    JSR.W Play_2_Lag_Frames_of_Music_and_Sound_Effects
    JSR.W Open_MessageBox
    LDA.L HP_AsemaHinta
    BEQ .ilmoitus
    JSR.W Handle_MessageBox_Interaction_save
    BRA .sulje
  .ilmoitus:
    JSR.W BR_OdotaNappia
    LDA.W #$0002
    STA.W SaveConfirmationSelection
  .sulje:
    JSR.W Close_MessageBox
    JSR.W Clear_MessageBox_BG3Tilemap
    JSR.W Restore_PPU
    JSL Queue_Samus_Movement_SoundEffects
    JSR.W Play_2_Lag_Frames_of_Music_and_Sound_Effects
    REP #$30
    LDA.W SaveConfirmationSelection
    PLY
    PLX
    PLB
    PLP
    RTL

; Täyttää 6-rivisen viestilaatikon ($0180 tavua -> VRAM $59A0), sama koko kuin Save Stationilla.
HP_KirjoitaAsemaViesti:
    LDA.W #$0070
    STA.W MessageBoxAnim_BottomHalf
    LDA.W #$007C
    STA.W MessageBoxAnim_BottomHalfPlusRadius
    STZ.W MessageBoxAnim_YRadius
    LDX.W #$00DE
    LDA.W #$0000
-   STA.L MessageBoxBG3YScrollHDMADataTable,X
    DEX
    DEX
    BPL -
    ; Rivi 0: yläreuna
    LDX.W #$0000
    LDY.W #Small_MessageBox_TopBottomBorder_Tilemap
    JSR.W .kopioiRivi
    ; Rivi 1: otsikko (ENERGY RECHARGE tai MISSILE RELOAD)
    LDY.W #HP_Rivi_EnergiaOtsikko
    LDA.L HP_AsemaTyyppi
    BEQ +
    LDY.W #HP_Rivi_OhjusOtsikko
+   JSR.W .kopioiRivi
    ; Rivi 2: hintarivi tai puuttuva resurssi
    LDA.L HP_AsemaHinta
    BEQ .eiResurssia
    LDY.W #HP_Rivi_EnergiaHinta
    LDA.L HP_AsemaTyyppi
    BEQ +
    LDY.W #HP_Rivi_OhjusHinta
+   JSR.W .kopioiRivi
    ; Kirjoita 3-numeroinen hinta riviin 2 (energia: sarake 11 = $096, ohjus: sarake 12 = $098)
    LDX.W #$0096
    LDA.L HP_AsemaTyyppi
    BEQ +
    LDX.W #$0098
+   JSR.W .kirjoitaNumero
    LDX.W #$00C0
    ; Rivi 3: tyhjä
    LDY.W #HP_Rivi_Tyhja
    JSR.W .kopioiRivi
    ; Rivi 4: =>YES      NO
    LDY.W #MessageTilemaps_YES
    JSR.W .kopioiRivi
    BRA .alareuna
  .eiResurssia:
    LDY.W #HP_Rivi_EiOhjuksia
    LDA.L HP_AsemaTyyppi
    BEQ +
    LDY.W #HP_Rivi_EiEnergiaa
+   JSR.W .kopioiRivi
    LDY.W #HP_Rivi_Tyhja
    JSR.W .kopioiRivi
    LDY.W #HP_Rivi_Tyhja
    JSR.W .kopioiRivi
  .alareuna:
    ; Rivi 5: alareuna
    LDY.W #Small_MessageBox_TopBottomBorder_Tilemap
    JSR.W .kopioiRivi
    LDA.W #$0180
    STA.B DP_Temp09
    RTS

  .kopioiRivi:                      ; Y = lähderivi pankissa $85, X = kohde MessageBoxTilemapissa (+$40)
    LDA.W #$0020
    STA.B DP_Temp16
-   LDA.W $0000,Y
    STA.L MessageBoxTilemap,X
    INX
    INX
    INY
    INY
    DEC.B DP_Temp16
    BNE -
    RTS

; Kirjoittaa HP_AsemaHinta (1..999) kolmen laatan kenttään MessageBoxTilemap,X..X+4 (etunollat välilyönteinä).
  .kirjoitaNumero:
    LDA.L HP_AsemaHinta
    STA.W $4204
    SEP #$20
    LDA.B #100
    STA.W $4206
    NOP #7
    REP #$20
    LDA.W $4214                     ; sadat
    STA.B DP_Temp12
    LDA.W $4216                     ; jakojäännös (0..99)
    STA.W $4204
    SEP #$20
    LDA.B #10
    STA.W $4206
    NOP #7
    REP #$20
    LDA.W $4214                     ; kymmenet
    STA.B DP_Temp14
    LDA.W $4216                     ; ykköset
    STA.B DP_Temp16
    ; Sadat
    LDA.B DP_Temp12
    BEQ .eiSatoja
    JSR.W .numeroLaatta
    STA.L MessageBoxTilemap,X
    LDA.B DP_Temp14
    JSR.W .numeroLaatta
    STA.L MessageBoxTilemap+2,X
    BRA .ykkoset
  .eiSatoja:
    LDA.W #$3C4E
    STA.L MessageBoxTilemap,X
    LDA.B DP_Temp14
    BEQ .eiKymmenia
    JSR.W .numeroLaatta
    STA.L MessageBoxTilemap+2,X
    BRA .ykkoset
  .eiKymmenia:
    LDA.W #$3C4E
    STA.L MessageBoxTilemap+2,X
  .ykkoset:
    LDA.B DP_Temp16
    JSR.W .numeroLaatta
    STA.L MessageBoxTilemap+4,X
    RTS

  .numeroLaatta:                    ; A = 0..9 -> BG3-numerolaatta paletilla 7 ($3C00)
    PHX
    ASL
    TAX
    LDA.W HP_BG3Numerot,X
    PLX
    RTS

HP_BG3Numerot:
    dw $3C09,$3C00,$3C01,$3C02,$3C03,$3C04,$3C05,$3C06,$3C07,$3C08

; Viestirivit (32 laattaa, sisäosa sarakkeissa 6..24 = 19 merkkiä), sama tyyli kuin MessageTilemaps_save ($3Cxx)
' ' = $3C4E
'A' = $3CE0
'C' = $3CE2
'D' = $3CE3
'E' = $3CE4
'G' = $3CE6
'H' = $3CE7
'I' = $3CE8
'L' = $3CEB
'M' = $3CEC
'N' = $3CED
'O' = $3CEE
'R' = $3CF1
'S' = $3CF2
'T' = $3CF3
'U' = $3CF4
'Y' = $3CF8
'.' = $3CFA
'?' = $3CFE

HP_Rivi_EnergiaOtsikko:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "  ENERGY RECHARGE  "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
HP_Rivi_OhjusOtsikko:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "  MISSILE RELOAD   "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
HP_Rivi_EnergiaHinta:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw " USE     MISSILES? "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
HP_Rivi_OhjusHinta:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "  USE     ENERGY?  "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
HP_Rivi_EiOhjuksia:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "   NO MISSILES.    "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
HP_Rivi_EiEnergiaa:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw " NOT ENOUGH ENERGY."
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
HP_Rivi_Tyhja:
    dw $000E,$000E,$000E,$000E,$000E,$000E
    dw "                   "
    dw $000E,$000E,$000E,$000E,$000E,$000E,$000E
cleartable

warnpc !ROM_HardPeli_85_Loppu+1
