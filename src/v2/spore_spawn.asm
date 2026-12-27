; Vaikeutettu Spore Spawn. Heiluu ja pudottaa itiöitä kuten tavallisesti.
; - Laskeutuu pimeässä ja hiljaisuudessa. Huone sammuu varoitukseksi, kun kuori alkaa aueta.
; - Kuori pysyy auki, kunnes siihen ammutaan. Sen ajan katosta laskeutuu myrkkypilvi, joka täyttää lopulta koko huoneen.
;   Osuma sulkee kuoren, ja pilvi haihtuu. Pilvessä energia laskee koko ajan.
; - Raivossa huone pimenee ja itiöt hakeutuvat Samukseen.

!SS_Kappale = 5
!SS_Aani_Karjunta = $002C               ; pomon oma ääni, kirjasto 2
!SS_Pilvi_VRAM = $7700                  ; tyhjää tilaa pomon laattojen jälkeen, laatat $170-$175 ja $180-$185
!SS_PilviLaatta = $2F70                 ; laatta $170, paletti 7: samat vihreät kuin pomolla, mutta kunto ei vaihda niitä
!SS_PilviHuippu = $0220                 ; huoneen Y, josta pilvi alkaa: HUDin alareuna, kun kamera on ylimmillään
!SS_Porras = 6                          ; pilven alareuna ohenee viidessä portaassa, joista kukin on näin monta riviä
!SS_HUD = 32                            ; HUDin korkeus kuvassa

V2_SS_Pilvi     = !V2_PomonMuisti+$00   ; pilven korkeus, 256 = pikseli
V2_SS_VariOlio  = !V2_PomonMuisti+$02   ; HDMA-olioiden numerot
V2_SS_TapaOlio  = !V2_PomonMuisti+$04
V2_SS_Puskuri   = !V2_PomonMuisti+$06   ; kumpi taulukko on käytössä: 0 tai $2A
V2_SS_Taulut    = !V2_PomonMuisti+$08   ; kaksi kertaa: väritaulukko $1E tavua ja sekoitustavan taulukko $0C tavua
V2_SS_Tyhja     = !V2_PomonMuisti+$5E   ; tyhjä HDMA-taulukko, aina 0

; === Kytkennät ===============================================================
org EnemyHeaders_SporeSpawn+$12         ; initAI
    dw V2_SS_Init
org EnemyHeaders_SporeSpawn+$18         ; mainAI
    dw V2_SS_Main
org InstList_SporeSpawn_OpenAndStop_0+$04       ; kuori alkaa aueta: dw Instruction_SporeSpawn_QueueSFXInY_Lib2_Max6
    dw V2_SS_KaskyAukeaa
org PreInstruction_EnemyProjectile_Spores       ; LDA.W EnemyProjectile_Var0,X
    JMP.W V2_Itio

; === Pomon omassa pankissa ===================================================
org !ROM_V2_SS_Oma_Alku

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
    JSL V2_SS_Ruutu
    LDX.W EnemyIndex
  .aja:
    JSR.W (SporeSpawn_function,X)
    RTL

V2_SS_KaskyAukeaa:
    JSL Instruction_SporeSpawn_QueueSFXInY_Lib2_Max6
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_SS_Varoitus
+   RTL
warnpc !ROM_V2_SS_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_SS_85_Alku

incsrc "myrkky.asm"

V2_SS_Alusta:
    LDX.W EnemyIndex
    LDA.W SporeSpawn_function,X
    CMP.W #RTS_A5EB1A
    BNE .paluu
    LDA.W #!V2_SS_Kunto
    STA.W Enemy_health,X
    JSL V2_NollaaPomo
    LDA.W #!V2_SS_Valo
    LDY.W #!V2_SS_RaivoValo
    JSL V2_ValoAlusta
    JSL Spawn_HDMAObject                ; lisättävä väri: punainen ja vihreä
    db $02,$32
    dw V2_SS_HDMALista
    STA.L V2_SS_VariOlio
    JSL Spawn_HDMAObject                ; lisätäänkö taustan itiöt vai väri
    db $00,$30
    dw V2_SS_HDMALista
    STA.L V2_SS_TapaOlio
    LDA.W #V2_SS_Piirra                 ; huoneen vaihto poistaa tämän
    STA.W EnemyGraphicsDrawnHook
    LDA.W #V2_SS_Piirra>>16
    STA.W EnemyGraphicsDrawnHook+2
  .paluu:
    RTL

V2_SS_HDMALista:
    dw Instruction_HDMAObject_HDMATableBank : db V2_SS_Tyhja>>16
  .toista:
    dw $7777, V2_SS_Tyhja
    dw Instruction_HDMAObject_GotoY, .toista

; Pilven laatat näytönohjaimeen
V2_SS_LataaLaatat:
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
    LDA.W #!SS_Pilvi_VRAM
    CPY.W #$0000
    BEQ +
    LDA.W #!SS_Pilvi_VRAM+$100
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

; Joka ruudulla ennen pomon omaa toimintoa.
V2_SS_Ruutu:
    JSL V2_ValoRuutu
    JSR V2_SS_Myrkky
    LDX.W EnemyIndex
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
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
    BNE .paluu
    JSR V2_SS_LataaLaatat
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!SS_Kappale
    JSL V2_Hiljenna
  .paluu:
    RTL
  .alkaa:
    LDA.W #$0001
    STA.L V2_Vaihe
    STA.L V2_Hiljaisuus                 ; musiikki alkaa seuraavalla ruudulla
    JSL V2_ValoPaalle
    JSR V2_SS_Karjaisu
    RTL
  .kuoli:
    JSL V2_PomoKuoli
    RTL
  .taistelu:
    CMP.W #$0001
    BNE +
    LDA.W Enemy_health,X
    CMP.W #!V2_SS_RaivoRaja
    BCS +
    JSR V2_SS_Raivo
+   LDX.W EnemyIndex
    LDA.W SporeSpawn_function,X
    CMP.W #Function_SporeSpawn_Moving
    BEQ .paluu
    LDA.W #$0005                        ; kuori pysyy auki: käskylistan silmukka ei lopu ennen osumaa
    STA.W Enemy_loopCounter,X
    RTL
; Pilvi laskeutuu, kun kuori on auki, ja haihtuu muulloin. X = vihollinen ei säily.
V2_SS_Myrkky:
    LDX.W EnemyIndex
    LDA.L V2_Vaihe
    DEC
    CMP.W #$0002
    BCS .haihtuu                        ; ei vielä taistelua tai pomo on kuollut
    LDA.W Enemy_health,X
    BEQ .haihtuu
    LDA.W SporeSpawn_function,X
    CMP.W #RTS_A5EB1A
    BNE .haihtuu
    LDA.L V2_SS_Pilvi
    CLC
    ADC.W #!V2_SS_PilvenNopeus
    CMP.W #!V2_SS_PilviEnintaan*256
    BCC .aseta
    LDA.W #!V2_SS_PilviEnintaan*256
    BRA .aseta
  .haihtuu:
    LDA.L V2_SS_Pilvi
    BEQ .aseta
    SEC
    SBC.W #!V2_SS_PilvenHaihtuminen
    BCS .aseta
    LDA.W #$0000
  .aseta:
    STA.L V2_SS_Pilvi
    JSR V2_SS_PilvenTaulukot
    LDA.L V2_SS_Pilvi
    CMP.W #!V2_SS_PilviOhut*256
    BCC .paluu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
    JSR V2_SS_PilvenReuna               ; onko Samuksen pää pilvessä
    CLC
    ADC.W SamusYRadius
    CMP.W SamusYPosition
    BCC .paluu
    LDA.W PeriodicSubDamage
    CLC
    ADC.W #!V2_SS_MyrkynVahinko
    STA.W PeriodicSubDamage
    LDA.W PeriodicDamage
    ADC.W #$0000
    STA.W PeriodicDamage
  .paluu:
    RTS

; A = pilven alareuna huoneen koordinaatteina
V2_SS_PilvenReuna:
    LDA.L V2_SS_Pilvi+1
    AND.W #$00FF
    CLC
    ADC.W #!SS_PilviHuippu
    RTS

macro SS_Porras(jaljella,vari)          ; yksi porras: sen alla on vielä näin monta porrasta
    LDA.B DP_Temp12
    SEC
    SBC.W #!SS_Porras*<jaljella>
    BCC ?ohi
    BEQ ?ohi
    CMP.W #!SS_Porras
    BCC ?vajaa
    LDA.W #!SS_Porras
  ?vajaa:
    LDY.W #<vari>
    JSR V2_SS_PilvenTaulukot_vari
  ?ohi:
endmacro

; HDMA-taulukot: pilven kohdalla kuvaan lisätään väri, muualla taustan itiöt. Uudet taulukot tehdään siihen puskuriin, jota
; kuva ei nyt käytä.
V2_SS_PilvenTaulukot:
    JSR V2_SS_PilvenReuna
    SEC
    SBC.W Layer1YPosition
    SEC
    SBC.W #!SS_HUD
    BMI .tyhja
    CMP.W #224-!SS_HUD
    BCC +
    LDA.W #224-!SS_HUD
+   TAY
    LDA.L V2_SS_Pilvi+1
    AND.W #$00FF
    BEQ .tyhja
    TYA
    BNE .pilvi
  .tyhja:
    LDY.W #V2_SS_Tyhja
    TYA
    JMP.W .kayttoon
  .pilvi:
    STA.B DP_Temp12                     ; rivejä
    LDA.L V2_SS_Puskuri
    EOR.W #$002A
    STA.L V2_SS_Puskuri
    TAX
    LDA.W #!SS_HUD
    LDY.W #$4020
    JSR .vari
    LDA.B DP_Temp12                     ; sakea osa portaiden yläpuolella
    SEC
    SBC.W #!SS_Porras*5
    BCC .portaat
    BEQ .portaat
    CMP.W #$0061
    BCC +
    PHA
    LDA.W #$0060
    LDY.W #!V2_SS_PilvenVari
    JSR .vari
    PLA
    SEC
    SBC.W #$0060
+   LDY.W #!V2_SS_PilvenVari
    JSR .vari
  .portaat:
    %SS_Porras(4,!V2_SS_Porras4)
    %SS_Porras(3,!V2_SS_Porras3)
    %SS_Porras(2,!V2_SS_Porras2)
    %SS_Porras(1,!V2_SS_Porras1)
    %SS_Porras(0,!V2_SS_Porras0)
    LDA.W #$0001
    LDY.W #$4020
    JSR .vari
    LDA.W #$0000
    STA.L V2_SS_Taulut,X

    LDA.L V2_SS_Puskuri                 ; sekoitustapa: $02 = taustan itiöt, $00 = väri
    TAX
    LDA.W #$0200|!SS_HUD
    STA.L V2_SS_Taulut+$1E,X
    INX
    INX
    LDA.B DP_Temp12
    CMP.W #$0061
    BCC +
    LDA.W #$0060
    STA.L V2_SS_Taulut+$1E,X
    INX
    INX
    LDA.B DP_Temp12
    SEC
    SBC.W #$0060
+   STA.L V2_SS_Taulut+$1E,X
    LDA.W #$0201
    STA.L V2_SS_Taulut+$20,X
    LDA.W #$0000
    STA.L V2_SS_Taulut+$22,X
    LDA.L V2_SS_Puskuri
    CLC
    ADC.W #V2_SS_Taulut
    TAY
    CLC
    ADC.W #$001E
  .kayttoon:                            ; Y = väritaulukko, A = sekoitustavan taulukko
    PHA
    LDA.L V2_SS_VariOlio
    TAX
    TYA
    STA.W HDMAObject_TablePointers,X
    LDA.L V2_SS_TapaOlio
    TAX
    PLA
    STA.W HDMAObject_TablePointers,X
    RTS
  .vari:                                ; A = rivejä, Y = värit. X etenee
    STA.L V2_SS_Taulut,X
    TYA
    STA.L V2_SS_Taulut+1,X
    INX
    INX
    INX
    RTS

; EnemyGraphicsDrawnHook: pilven reunan möykyt aaltoilevat. Kutsuja palauttaa pankin.
V2_SS_Piirra:
    LDA.L V2_SS_Pilvi+1
    AND.W #$00FF
    CMP.W #!V2_SS_PilviOhut
    BCC +
    JSR V2_SS_PilvenReuna
    SEC
    SBC.W Layer1YPosition
    CMP.W #!SS_HUD+12
    BCC +
    CMP.W #232
    BCC ++
+   RTL
++  SEC
    SBC.W #12                           ; möykyn yläreuna on 12 pikseliä pilven reunan yläpuolella
    STA.B DP_Temp12
    LDY.W #$0010
  .moykky:
    LDX.W OAMStack
    CPX.W #$0200
    BCC +
    RTL
+   TYA
    ASL #4
    SEC
    SBC.W #$0008                        ; ensimmäinen on puoliksi vasemman reunan takana
    STA.B DP_Temp14
    TYA                                 ; aallon vaihe
    ASL
    STA.B DP_Temp16
    TYA
    CLC
    ADC.B DP_Temp16
    STA.B DP_Temp16
    LDA.W NMI_FrameCounter
    LSR #3
    CLC
    ADC.B DP_Temp16
    AND.W #$000F
    PHX
    TAX
    LDA.L .aalto,X
    AND.W #$00FF
    PLX
    CLC
    ADC.B DP_Temp12
    CMP.W #$00E0
    BCS .seuraava
    XBA
    STA.B DP_Temp16
    LDA.B DP_Temp14
    AND.W #$00FF
    ORA.B DP_Temp16
    STA.W OAMLow,X
    PHX
    TYX
    LDA.L .kuvat-1,X
    PLX
    PHA
    AND.W #$4000
    STA.B DP_Temp16
    PLA
    XBA
    AND.W #$0006
    CLC
    ADC.W #!SS_PilviLaatta
    ORA.B DP_Temp16
    STA.W OAMLow+2,X
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_sizeBit,X
    CPY.W #$0000
    BNE +
    ORA.L MapOfOAMIndex_highXPosBit,X
+   STA.B (DP_Temp16)
    TXA
    CLC
    ADC.W #$0004
    STA.W OAMStack
  .seuraava:
    DEY
    BMI .paluu
    JMP.W .moykky
  .paluu:
    RTL
  .aalto:
    db 0, 1, 2, 3, 4, 4, 3, 2, 1, 0, 0, 1, 2, 2, 1, 0
  .kuvat:                               ; kuva 0, 2 tai 4 ja peilaus $40
    db $00,$42,$04,$02,$40,$44,$02,$00,$44,$42,$00,$04,$42,$40,$02,$04,$40

V2_SS_Karjaisu:
    LDA.W #!SS_Aani_Karjunta
    JSL QueueSound_Lib2_Max6
    RTS

V2_SS_Raivo:
    LDA.W #!V2_SS_RaivonHiljaisuus
    LDY.W #!SS_Kappale
    JSL V2_AloitaRaivo
    JSR V2_SS_Karjaisu
    RTS

; Kuori alkaa aueta: huone sammuu, kunnes kuori on auki (45 ruutua).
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

warnpc !ROM_V2_SS_85_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_SS_86_Alku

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
warnpc !ROM_V2_SS_86_Loppu+1
