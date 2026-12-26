; Vaikeutettu Spore Spawn.
; - Laskeutuu pimeässä ja hiljaisuudessa. Heiluu nopeammin, ja suunta vaihtuu arvaamatta tärinän jälkeen.
; - Kuoren aukeaminen laukaisee piikkiviuhkan. Huone sammuu varoitukseksi, kun kuori alkaa aueta.
; - Kuoren sulkeutuessa lattialle kasvaa piikkejä Samuksen kohdalle. Oven kansi keskellä on aina turvallinen.
; - Raivossa huone pimenee, pomo nopeutuu, viuhkoja tulee kaksi ja itiöt hakeutuvat Samukseen.

!SS_Kappale = 5
!SS_Aani_Karjunta = $002C               ; pomon oma ääni, kirjasto 2
!SS_Piikit_VRAM = $7700                 ; tyhjää tilaa pomon laattojen jälkeen, laatat $170-$175 ja $180-$185
!SS_PiikkiLaatta = $0244                ; paletti 1 ja siirto pelin kuviosta (laatta $12C) laattaan $170
!SS_KirkasPaletti = (5-2)*$20           ; lattian piikkien paletti

; === Kytkennät ===============================================================
org EnemyHeaders_SporeSpawn+$12         ; initAI
    dw V2_SS_Init
org EnemyHeaders_SporeSpawn+$18         ; mainAI
    dw V2_SS_Main
org InstList_SporeSpawn_OpenAndStop_0+$04       ; kuori alkaa aueta: dw Instruction_SporeSpawn_QueueSFXInY_Lib2_Max6
    dw V2_SS_KaskyAukeaa
org InstList_SporeSpawn_OpenAndStop_0+$28       ; kuori on auki: dw Instruction_SporeSpawn_ClearDamagedFlag
    dw V2_SS_KaskyAuki
org InstList_SporeSpawn_CloseAndMove+$24        ; kuori sulkeutui: dw Instruction_SporeSpawn_IncreaseMaxXRadius
    dw V2_SS_KaskyKiinni
org PreInstruction_EnemyProjectile_Spores       ; LDA.W EnemyProjectile_Var0,X
    JMP.W V2_Itio

; === Pomon omassa pankissa ===================================================
org !ROM_V2_A5_Alku

V2_SS_Init:
    JSL InitAI_SporeSpawn
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_SS_Alusta
+   RTL

V2_SS_Main:
    LDX.W EnemyIndex
    LDA.L BR_Vaikea
    BEQ .aja
    JSL V2_SS_Ruutu                     ; A = 0: pomo tärisee paikallaan
    LDX.W EnemyIndex
    TAY
    BEQ .paluu
  .aja:
    JSR.W (SporeSpawn_function,X)
  .paluu:
    RTL

V2_SS_KaskyAukeaa:
    JSL Instruction_SporeSpawn_QueueSFXInY_Lib2_Max6
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_SS_Varoitus
+   RTL

V2_SS_KaskyAuki:
    JSL Instruction_SporeSpawn_ClearDamagedFlag
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_SS_Aukesi
+   RTL

V2_SS_KaskyKiinni:
    JSL Instruction_SporeSpawn_IncreaseMaxXRadius
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_SS_KasvataPiikit
+   RTL
warnpc !ROM_V2_A5_Loppu+1

; === Yhteinen koodipankki ====================================================
org V2_BT_Loppu85

incsrc "piikit.asm"

V2_SS_Alusta:
    LDX.W EnemyIndex
    LDA.W SporeSpawn_function,X
    CMP.W #RTS_A5EB1A
    BNE .paluu
    LDA.W #!V2_SS_Kunto
    STA.W Enemy_health,X
    LDA.W #$0000
    STA.L V2_Vaihe
    STA.L V2_Askeleet
    STA.L V2_Hiljaisuus
    STA.L V2_Tauko
    STA.L V2_ToinenViuhka
    LDA.W #!SS_KirkasPaletti
    STA.L V2_Kirkas
    LDA.W #!V2_SS_Valo
    LDY.W #!V2_SS_RaivoValo
    JSL V2_ValoAlusta
  .paluu:
    RTL

; Piikkien laatat näytönohjaimeen
V2_SS_LataaPiikit:
    LDX.W VRAMWriteStack
    LDY.W #$0000
-   LDA.W #$00C0
    STA.B VRAMWrite_size,X
    LDA.W #(V2_SS_LaatatYla>>16)
    STA.B VRAMWrite_src+2,X
    LDA.W #V2_SS_LaatatYla
    CPY.W #$0000
    BEQ +
    LDA.W #V2_SS_LaatatAla
+   STA.B VRAMWrite_src,X
    LDA.W #!SS_Piikit_VRAM
    CPY.W #$0000
    BEQ +
    LDA.W #!SS_Piikit_VRAM+$100
+   STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    TAX
    INY
    CPY.W #$0002
    BNE -
    STX.W VRAMWriteStack
    RTS

; Joka ruudulla ennen pomon omaa toimintoa. Palauttaa A = 0, jos toiminto jätetään väliin.
V2_SS_Ruutu:
    JSL V2_ValoRuutu
    LDX.W EnemyIndex
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .aja
    LDA.W Enemy_health,X
    BEQ .kuoli
    LDA.L V2_Vaihe
    BNE .taistelu
    LDA.W SporeSpawn_function,X
    CMP.W #Function_SporeSpawn_Moving
    BEQ .alkaa
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_SS_PimeysAlku
    BNE .aja
    JSR V2_SS_LataaPiikit
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!SS_Kappale
    JSL V2_Hiljenna
  .aja:
    LDA.W #$0001
    RTL
  .alkaa:
    LDA.W #$0001
    STA.L V2_Vaihe
    STA.L V2_Hiljaisuus                 ; musiikki alkaa seuraavalla ruudulla
    JSL V2_ValoPaalle
    JSR V2_SS_Karjaisu
    JSR V2_SS_ArvoSuunta
    BRA .aja
  .kuoli:
    LDA.W #$0003
    STA.L V2_Vaihe
    LDA.W #$0000
    STA.L V2_ValoTaso
    LDA.L V2_Hiljaisuus
    BEQ +
    LDA.W #$0001
    STA.L V2_Hiljaisuus
+   JSL V2_ValoPaalle
    BRA .aja
  .taistelu:
    CMP.W #$0001
    BNE +
    LDA.W Enemy_health,X
    CMP.W #!V2_SS_RaivoRaja
    BCS +
    JSR V2_SS_Raivo
+   LDA.L V2_ToinenViuhka
    BEQ +
    DEC
    STA.L V2_ToinenViuhka
    BNE +
    LDX.W #$0006
    LDY.W #$0007
    JSR V2_SS_Viuhka
+   LDX.W EnemyIndex
    LDA.W SporeSpawn_function,X
    CMP.W #Function_SporeSpawn_Moving
    BNE .aja
    LDA.W Enemy_instTimer,X             ; pitkä käsky = kuori kiinni
    CMP.W #$0020
    BCC +
    SBC.W #!V2_SS_Kiire
    STA.W Enemy_instTimer,X
+   LDA.L V2_Tauko
    BEQ .heiluu
    DEC
    STA.L V2_Tauko
    BNE .tarisee
    LDA.L SporeSpawn_angleDelta
    EOR.W #$FFFF
    INC
    STA.L SporeSpawn_angleDelta
    JSR V2_SS_ArvoSuunta
    BRA .aseta
  .tarisee:
    LSR
    LDA.W #$0003
    BCC +
    LDA.W #-3
+   CLC
    ADC.W Enemy_XPosition,X
    STA.W Enemy_XPosition,X
    LDA.W #$0000
    RTL
  .heiluu:
    LDA.L V2_Suunta
    DEC
    STA.L V2_Suunta
    BNE .aseta
    LDA.W #!V2_SS_Tauko
    STA.L V2_Tauko
    LDA.W #$000A                        ; rasahdus, kirjasto 2
    JSL QueueSound_Lib2_Max6
    LDA.W #$0000
    RTL
  .aseta:                               ; nopeus vaiheen mukaan, suunta ennallaan
    LDY.W #!V2_SS_Nopeus
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDY.W #!V2_SS_RaivoNopeus
+   TYA
    STA.B DP_Temp12
    LDA.L SporeSpawn_angleDelta
    ASL
    LDA.B DP_Temp12
    BCC +
    EOR.W #$FFFF
    INC
+   STA.L SporeSpawn_angleDelta
    LDA.W #$0001
    RTL

V2_SS_ArvoSuunta:
    PHX
    JSL GenerateRandomNumber
    PLX
    AND.W #!V2_SS_SuuntaArpa
    CLC
    ADC.W #!V2_SS_SuuntaVali
    STA.L V2_Suunta
    RTS

V2_SS_Karjaisu:
    LDA.W #!SS_Aani_Karjunta
    JSL QueueSound_Lib2_Max6
    RTS

V2_SS_Raivo:
    LDA.W #$0002
    STA.L V2_Vaihe
    LDA.W #$0001
    STA.L V2_ValoTaso
    LDA.W #!V2_SS_RaivonHiljaisuus
    JSL V2_ValoPois
    LDA.W #!V2_SS_RaivonHiljaisuus
    LDY.W #!SS_Kappale
    JSL V2_Hiljenna
    JSR V2_SS_Karjaisu
    RTS

; Kuori alkaa aueta: huone sammuu viuhkaan asti (45 ruutua).
V2_SS_Varoitus:
    PHX
    PHY
    LDA.W #45
    CMP.L V2_Pimea                      ; raivon alun pimeys jatkuu
    BCC +
    JSL V2_ValoPois
+   PLY
    PLX
    RTL

V2_SS_Aukesi:
    PHX
    PHY
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDA.W #!V2_SS_ToinenViuhka
    STA.L V2_ToinenViuhka
+   LDX.W #$0000
    LDY.W #$0006
    JSR V2_SS_Viuhka
    PLY
    PLX
    RTL

; X = ensimmäinen piikki taulukossa V2_Piikki_Suunnat, Y = montako
V2_SS_Viuhka:
    PHY
    PHX
    TXA
    LDY.W #V2_Ammus_Piikki
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
    PLX
    PLY
    INX
    DEY
    BNE V2_SS_Viuhka
    RTS

; Kaksi vierekkäistä lohkoa Samuksen alta. Jos hän on oven kannella, piikit kasvavat jommallekummalle puolelle.
V2_SS_KasvataPiikit:
    PHX
    PHY
    LDA.W SamusXPosition
    LSR #4
    CMP.W #6
    BCC .pari
    CMP.W #10
    BCS .pari
    JSL GenerateRandomNumber
    LSR
    LDA.W #4
    BCC .pari
    LDA.W #11
  .pari:
    PHA
    JSR .lohko
    PLA
    EOR.W #$0001
    JSR .lohko
    PLY
    PLX
    RTL
  .lohko:                               ; A = sarake
    CMP.W #16
    BCS .ohi
    TAX
    LDA.L .rivit,X
    AND.W #$00FF
    BEQ .ohi
    ASL #4
    STA.B DP_Temp12
    TXA
    ORA.B DP_Temp12
    STA.W CurrentBlockIndex
    LDA.W #V2_PLM_Kasvaa
    JSL Spawn_PLM_to_CurrentBlockIndex
  .ohi:
    RTS
  .rivit:                               ; lattian rivi sarakkeittain: portaat ja kuoppa, 0 = seinä tai ovi
    db 0, $2C, $2C, $2E, $2E, $2E, 0, 0, 0, 0, $2E, $2E, $2E, $2C, $2C, 0
warnpc !ROM_V2_85_Loppu+1

; === Lattian piikit ==========================================================
org V2_BT_Loppu84

V2_PLM_Kasvaa:
    dw V2_PLM_KasvaaAlku, V2_PLM_KasvaaLista

V2_PLM_KasvaaAlku:                      ; Y = PLM. Vain huoneen sammaleinen lattia kelpaa
    LDX.W PLM_BlockIndices,Y
    LDA.L LevelData,X
    STA.W PLM_Vars,Y
    AND.W #$F3FF
    CMP.W #$816A
    BEQ .kelpaa
    CMP.W #$816B
    BEQ .kelpaa
    LDA.W #$0000
    STA.W PLM_IDs,Y
  .kelpaa:
    RTS

V2_PLM_KasvaaLista:
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw Instruction_PLM_TimerEqualsY_8Bit : db !V2_SS_LattianVaroitus
  .varoitus:
    dw $0006,V2_PLM_Kuva_Nuput1
    dw $0006,V2_PLM_Kuva_Nuput2
    dw Instruction_PLM_DecrementTimer_GotoYIfNonZero, .varoitus
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw !V2_SS_LattiaPiikit/2,V2_PLM_Kuva_Okaat1
    dw !V2_SS_LattiaPiikit/2,V2_PLM_Kuva_Okaat2
    dw $0008,V2_PLM_Kuva_Nuput1
    dw Instruction_PLM_DrawPLMBlock
    dw Instruction_PLM_Delete

V2_PLM_Kuva_Nuput1: dw $0001,$81E7,$0000
V2_PLM_Kuva_Nuput2: dw $0001,$81E8,$0000
V2_PLM_Kuva_Okaat1: dw $0001,$A1E5,$0000
V2_PLM_Kuva_Okaat2: dw $0001,$A1E6,$0000
warnpc !ROM_V2_84_Loppu+1

; === Ammukset ================================================================
org V2_BT_Loppu86

V2_Ammus_Piikki:
    dw V2_Piikki_Alku, V2_Piikki_Liike, V2_Piikki_Lista
    db 4, 4
    dw $1000|!V2_SS_PiikkiVahinko, $0000, InstList_EnemyProjectile_Delete

V2_Piikki_Lista:
    dw $0010,EnemyProjSpritemaps_SporeSpawners_2
    dw Instruction_EnemyProjectile_GotoY, V2_Piikki_Lista

; Y = ammus, EnemyProjectile_InitParam0 = suunta
V2_Piikki_Alku:
    LDX.W EnemyIndex
    LDA.W Enemy_XPosition,X
    STA.W EnemyProjectile_XPositions,Y
    LDA.W Enemy_YPosition,X
    STA.W EnemyProjectile_YPositions,Y
    LDA.W EnemyProjectile_InitParam0
    ASL
    TAX
    LDA.W V2_Piikki_XNopeudet,X
    STA.W EnemyProjectile_XVelocity,Y
    LDA.W V2_Piikki_YNopeudet,X
    STA.W EnemyProjectile_YVelocity,Y
    LDA.W V2_Piikki_Kuvat,X
    STA.W EnemyProjectile_GraphicsIndices,Y
    RTS

V2_Piikki_Liike:
    JSR.W Move_EnemyProjectile_Horizontally
    BCS .pois
    JSR.W Move_EnemyProjectile_Vertically
    BCC .paluu
  .pois:
    STZ.W EnemyProjectile_ID,X
  .paluu:
    RTS

; Kulmat asteina oikealta alaspäin: ensin kuuden piikin viuhka, sitten raivovaiheen toinen viuhka aukkojen kohdalle
; (15, 45, 75, 105, 135, 165 ja 0, 30, 60, 90, 120, 150, 180). Luvut ovat kosineja ja sinejä 256-osina.
!N = !V2_SS_PiikkiNopeus
V2_Piikki_XNopeudet:
    dw !N*247/256, !N*181/256, !N*66/256, -!N*66/256, -!N*181/256, -!N*247/256
    dw !N, !N*222/256, !N*128/256, 0, -!N*128/256, -!N*222/256, -!N
V2_Piikki_YNopeudet:
    dw !N*66/256, !N*181/256, !N*247/256, !N*247/256, !N*181/256, !N*66/256
    dw 0, !N*128/256, !N*222/256, !N, !N*222/256, !N*128/256, 0

!Alas = !SS_PiikkiLaatta
!Viisto = !SS_PiikkiLaatta+2
!Sivulle = !SS_PiikkiLaatta+4
!Peili = $4000
V2_Piikki_Kuvat:
    dw !Sivulle, !Viisto, !Alas, !Alas, !Viisto|!Peili, !Sivulle|!Peili
    dw !Sivulle, !Viisto, !Viisto, !Alas, !Viisto|!Peili, !Viisto|!Peili, !Sivulle|!Peili

; Itiöt. Muuten kuten alkuperäisessä, mutta vaikeutetussa raivossa ne hakeutuvat Samukseen.
V2_Itio:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .hakeutuu
  .tavallinen:
    LDA.W EnemyProjectile_Var0,X
    JMP.W PreInstruction_EnemyProjectile_Spores+$03
  .hakeutuu:
    INC.W EnemyProjectile_Var0,X
    LDA.W EnemyProjectile_Var0,X
    CMP.W #!V2_SS_ItioAika
    BCC +
    STZ.W EnemyProjectile_ID,X
    RTS
+   LDA.W SamusXPosition
    CMP.W EnemyProjectile_XPositions,X
    LDA.W EnemyProjectile_XVelocity,X
    JSR .kiihdyta
    STA.W EnemyProjectile_XVelocity,X
    LDA.W SamusYPosition
    CMP.W EnemyProjectile_YPositions,X
    LDA.W EnemyProjectile_YVelocity,X
    JSR .kiihdyta
    STA.W EnemyProjectile_YVelocity,X
    JSR.W Move_EnemyProjectile_Horizontally
    JSR.W Move_EnemyProjectile_Vertically
    RTS
  .kiihdyta:                            ; A = nopeus, C = kohti suurempaa koordinaattia
    BCC .pienemmaksi
    ADC.W #!V2_SS_ItioKiihtyvyys-1
    BMI .paluu
    CMP.W #!V2_SS_ItioNopein
    BCC .paluu
    LDA.W #!V2_SS_ItioNopein
    RTS
  .pienemmaksi:
    SBC.W #!V2_SS_ItioKiihtyvyys-1
    BPL .paluu
    CMP.W #-!V2_SS_ItioNopein
    BCS .paluu
    LDA.W #-!V2_SS_ItioNopein
  .paluu:
    RTS
warnpc !ROM_V2_86_Loppu+1
