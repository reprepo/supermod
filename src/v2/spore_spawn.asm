; Vaikeutettu Spore Spawn. Heiluu ja pudottaa itiöitä kuten tavallisesti.
; - Laskeutuu pimeässä ja hiljaisuudessa. Huone sammuu varoitukseksi, kun kuori alkaa aueta.
; - Kuori pysyy auki, kunnes siihen ammutaan. Sen ajan kuoren sisältä leviää pyöreä myrkkypilvi, joka täyttää lopulta koko huoneen.
;   Osuma sulkee kuoren, ja pilvi haihtuu. Pilvessä energia laskee koko ajan.
; - Raivossa huone pimenee ja itiöt hakeutuvat Samukseen.

!SS_Kappale = 5
!SS_Aani_Karjunta = $002C               ; pomon oma ääni, kirjasto 2
!SS_Pilvi_VRAM = $7700                  ; tyhjää tilaa pomon laattojen jälkeen, laatat $170-$175 ja $180-$185
!SS_PilviLaatta = $2F70                 ; laatta $170, paletti 7: samat vihreät kuin pomolla, mutta kunto ei vaihda niitä
!SS_HUD = 32                            ; HUDin korkeus kuvassa
!SS_Riveja = (224-!SS_HUD)/4            ; pilven taulukossa on yksi rivi neljää kuvan riviä kohti

; Ympyrä lasketaan viidessä osassa, yksi ruudussa, ettei peli hidastu. Valmis puskuri vaihdetaan näkyviin kerralla.
; Muisti on pelin puskuri, jota tässä huoneessa ei käytetä.
!SS_Taulu = $7E2000                     ; kaksi puskuria: ikkunan reunat ...
!SS_Moykyt = !SS_Taulu+$A0              ; ... möykyt valmiina OAM-riveinä, neljä (16 tavua) ryhmässä ...
!SS_MoykytYla = !SS_Taulu+$160          ; ... ryhmän OAM-ylätavu ...
!SS_MoykytKoko = !SS_Taulu+$16C         ; ... ja ryhmien koko tavuina
!SS_PuskuriKoko = $0170
!SS_TyhjaTaulu = !SS_Taulu+$9E          ; nolla: ikkunaa ei ole
!SS_MoykkyPaikat = $7E22E0              ; neljännesympyrän pisteet
!SS_Osia = 4                            ; alustuksen jälkeen

V2_SS_Pilvi     = !V2_PomonMuisti+$00   ; pilven säde, 256 = pikseli
V2_SS_PilviX    = !V2_PomonMuisti+$02   ; keskipiste huoneessa: ydin, kun kuori aukesi. Pomo on silloin paikallaan
V2_SS_PilviY    = !V2_PomonMuisti+$04
V2_SS_Puskuri   = !V2_PomonMuisti+$06   ; kumpi puskuri on näkyvissä: 0 tai !SS_PuskuriKoko
V2_SS_Oliot     = !V2_PomonMuisti+$08   ; HDMA-olioiden numerot: ikkuna, väri ja kaksi maskia
V2_SS_Nakyva    = !V2_PomonMuisti+$10   ; kuvassa olevan pilven säde pikseleinä. Vahinko lasketaan tästä
V2_SS_Osa       = !V2_PomonMuisti+$12   ; laskennan vaihe: 0 = alustus
V2_SS_Sade      = !V2_PomonMuisti+$14   ; laskettavan ympyrän säde
V2_SS_Riveja    = !V2_PomonMuisti+$16   ; jäljellä olevat rivit ja rivejä ruudussa
V2_SS_Kiintio   = !V2_PomonMuisti+$18
V2_SS_Kohta     = !V2_PomonMuisti+$1A   ; rivin etäisyys keskipisteestä, 65536 = säde, ja sen askel
V2_SS_Askel     = !V2_PomonMuisti+$1C
V2_SS_Alas      = !V2_PomonMuisti+$1E   ; rivien paikat taulukossa
V2_SS_Ylos      = !V2_PomonMuisti+$20
V2_SS_PowerBomb = !V2_PomonMuisti+$5E   ; ruutuja power bombin laskemisesta, 0 = ei power bombia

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

; === Myrkyn kuvat ja taulukot =================================================
org !ROM_V2_SS_89_Alku
incsrc "myrkky.asm"
warnpc !ROM_V2_SS_89_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_SS_85_Alku

macro SS_Olio(numero,tapa,rekisteri,lista)
    JSL Spawn_HDMAObject
    db <tapa>,<rekisteri>
    dw <lista>
    STA.L V2_SS_Oliot+(<numero>*2)
endmacro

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
    JSR V2_SS_LuoOliot
    LDX.W #$0000                        ; taulukoiden rivimäärät eivät muutu
    JSR .rivit
    LDX.W #!SS_PuskuriKoko
    JSR .rivit
    LDA.W #V2_SS_Piirra                 ; huoneen vaihto poistaa tämän
    STA.W EnemyGraphicsDrawnHook
    LDA.W #V2_SS_Piirra>>16
    STA.W EnemyGraphicsDrawnHook+2
  .paluu:
    RTL

  .rivit:
    LDA.W #!SS_HUD
    STA.L !SS_Taulu,X
    LDA.W #$0001                        ; vasen 1, oikea 0: tyhjä
    STA.L !SS_Taulu+1,X
    LDY.W #!SS_Riveja
-   INX #3
    LDA.W #$0004
    STA.L !SS_Taulu,X
    DEY
    BNE -
    LDA.W #$0000
    STA.L !SS_Taulu+3,X
    STA.L !SS_TyhjaTaulu
    RTS

V2_SS_LuoOliot:
    %SS_Olio(0, $01, $26, V2_SS_RamLista)       ; ikkunan 1 reunat: ympyrä
    %SS_Olio(1, $02, $32, V2_SS_RomLista)       ; lisättävä väri: punainen ja vihreä
    %SS_Olio(2, $00, $24, V2_SS_RomLista)       ; ikkuna koskee taustan itiöitä ...
    %SS_Olio(3, $00, $2F, V2_SS_RomLista)       ; ... ja peittää ne, jolloin väri näkyy niiden tilalla
    RTS

V2_SS_RamLista:
    dw Instruction_HDMAObject_HDMATableBank : db !SS_Taulu>>16
    dw $7777, !SS_TyhjaTaulu
    dw Instruction_HDMAObject_GotoY, V2_SS_RamLista
V2_SS_RomLista:
    dw Instruction_HDMAObject_HDMATableBank : db V2_SS_Tyhja>>16
    dw $7777, V2_SS_Tyhja
    dw Instruction_HDMAObject_GotoY, V2_SS_RomLista

; HDMA-taulukot, kun pilvi näkyy. HUDin kohdalla ei muutu mitään.
V2_SS_Tyhja:
    db $00
V2_SS_VariTaulu:
    db !SS_HUD,$20,$40, $01 : dw !V2_SS_PilvenVari : db $00
V2_SS_MaskiTaulu:
    db !SS_HUD,$00, $01,$02, $00
V2_SS_AlueTaulu:
    db !SS_HUD,$00, $01,$04, $00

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
    LDA.W #!V2_SS_PimeysAlku
    LDY.W #!SS_Kappale
    JSL V2_Alkupimeys
    BNE .paluu
    JSR V2_SS_LataaLaatat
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

; Pilvi leviää, kun kuori on auki, ja haihtuu muulloin.
V2_SS_Myrkky:
    LDA.W SamusProjectile_PowerBombFlag
    BEQ +
    JMP V2_SS_PowerBombi
+
    LDA.L V2_SS_PowerBomb
    BEQ .tavallinen
    LDA.W #$0000                        ; räjähdys on ohi: pilvi voi taas näkyä
    STA.L V2_SS_PowerBomb
    JSR V2_SS_LuoOliot
  .tavallinen:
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
    BNE +
    LDA.W Enemy_XPosition,X             ; pilvi alkaa ytimestä
    STA.L V2_SS_PilviX
    LDA.W Enemy_YPosition,X
    STA.L V2_SS_PilviY
    LDA.W #$0400
+   CLC
    ADC.W #!V2_SS_PilvenNopeus
    CMP.W #!V2_SS_PilviEnintaan*256
    BCC .aseta
    LDA.W #!V2_SS_PilviEnintaan*256
    BRA .aseta
  .haihtuu:
    LDA.L V2_SS_Pilvi
    BEQ .paluu
    SEC
    SBC.W #!V2_SS_PilvenHaihtuminen
    BCC .loppui
    CMP.W #$0400
    BCS .aseta
  .loppui:
    LDA.W #$0000
    STA.L V2_SS_Pilvi
    STA.L V2_SS_Nakyva
    STA.L V2_SS_Osa
    TAX                                 ; kaikki taulukot tyhjiksi
    LDA.W #!SS_TyhjaTaulu
    BRA V2_SS_Taulukot
  .aseta:
    STA.L V2_SS_Pilvi
    JSR V2_SS_Ympyra
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
    JSR V2_SS_OnkoPilvessa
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

; Power bomb hajottaa pilven. Räjähdys tarvitsee saman ikkunan ja lisäksi HDMA-kanavia, ja pilvi varaa niitä neljä: ilman tätä
; räjähdys ei näkyisi ja HUD katoaisi sen ajaksi. Pilvi imeytyy pois ennen räjähdystä, joka tulee 60 ruudun päästä.
!SS_PommiVapauta = 50
V2_SS_PowerBombi:
    LDA.L V2_SS_PowerBomb
    CMP.W #!SS_PommiVapauta
    BCS .paluu                          ; kanavat on jo vapautettu
    INC
    STA.L V2_SS_PowerBomb
    CMP.W #!SS_PommiVapauta
    BEQ .vapauta
    LDA.L V2_SS_Pilvi
    BEQ .paluu
    LSR #3
    EOR.W #$FFFF
    SEC
    ADC.L V2_SS_Pilvi
    CMP.W #$0400
    BCC .tyhja
    JMP V2_SS_Myrkky_aseta
  .tyhja:
    JMP V2_SS_Myrkky_loppui
  .vapauta:
    JSR V2_SS_Myrkky_loppui
    LDX.W #$0006
-   LDA.L V2_SS_Oliot,X
    TAY
    LDA.W #$0000
    STA.W HDMAObject_ChannelBitflags,Y
    DEX
    DEX
    BPL -
  .paluu:
    RTS

; A = ikkunan taulukko, X = 0: muut tyhjiksi, 6: muut käyttöön
V2_SS_Taulukot:
    PHX
    PHA
    LDA.L V2_SS_Oliot
    TAX
    PLA
    STA.W HDMAObject_TablePointers,X
    PLX
    !i = 1
    while !i < 4
        LDA.L .taulukot+((!i-1)*2),X
        TAY
        PHX
        LDA.L V2_SS_Oliot+(!i*2)
        TAX
        TYA
        STA.W HDMAObject_TablePointers,X
        PLX
        !i #= !i+1
    endif
    RTS
  .taulukot:
    dw V2_SS_Tyhja, V2_SS_Tyhja, V2_SS_Tyhja
    dw V2_SS_VariTaulu, V2_SS_MaskiTaulu, V2_SS_AlueTaulu

; C = 1, jos Samuksen keskikohta on pilvessä: sama ympyrä kuin kuvassa.
V2_SS_OnkoPilvessa:
    LDA.L V2_SS_Nakyva
    CMP.W #$0001
    BCC .ei
    LDA.W SamusXPosition
    SEC
    SBC.L V2_SS_PilviX
    JSR .nelio
    BCC .ei
    STA.B DP_Temp12
    LDA.W SamusYPosition
    SEC
    SBC.L V2_SS_PilviY
    JSR .nelio
    BCC .ei
    CLC
    ADC.B DP_Temp12
    BCS .kaukana
    STA.B DP_Temp12
    LDA.L V2_SS_Nakyva
    JSR .nelio
    CMP.B DP_Temp12                     ; C = 1, jos säde on vähintään yhtä suuri kuin etäisyys
    RTS
  .kaukana:
    CLC
  .ei:
    RTS
  .nelio:                               ; A = luku, palauttaa neliön ja C = 1, jos se mahtuu
    BIT.W #$8000
    BEQ +
    EOR.W #$FFFF
    INC
+   CMP.W #$0100
    BCS .liikaa
    SEP #$20
    STA.W $4202
    STA.W $4203
    REP #$20
    PHA
    PLA
    LDA.W $4216
    SEC
    RTS
  .liikaa:
    CLC
    RTS

; Laskee ympyrästä yhden osan siihen puskuriin, joka ei ole näkyvissä. Ylä- ja alapuoli lasketaan kerralla.
V2_SS_Ympyra:
    LDA.L V2_SS_Puskuri
    EOR.W #!SS_PuskuriKoko
    STA.B DP_Temp1E
    LDA.L V2_SS_PilviX
    STA.B DP_Temp14
    LDA.L V2_SS_Osa
    BEQ .alusta
    JMP .jatka

  .alusta:
    INC
    STA.L V2_SS_Osa
    LDX.B DP_Temp1E
    LDA.W #$0000
    STA.L !SS_MoykytKoko,X
    STA.L V2_SS_Kohta
    LDY.W #!SS_Riveja/8                 ; rivit tyhjiksi
-   LDA.W #$0001
    !i = 0
    while !i < 8
        STA.L !SS_Taulu+4+(!i*3),X
        !i #= !i+1
    endif
    TXA
    CLC
    ADC.W #$0018
    TAX
    DEY
    BNE -
    LDA.W #$FFFF                        ; askel = 4 riviä / säde
    STA.W $4204
    LDA.L V2_SS_Pilvi+1
    AND.W #$00FF
    STA.L V2_SS_Sade
    SEP #$20
    STA.W $4206
    REP #$20
    LDA.L V2_SS_PilviY                  ; keskipisteen rivi taulukossa
    SEC
    SBC.W Layer1YPosition
    SEC
    SBC.W #!SS_HUD-2
    LSR #2                              ; ydin on aina HUDin alapuolella
    STA.B DP_Temp16
    LDA.W $4214
    ASL #2
    STA.L V2_SS_Askel
    LDA.W #!SS_Riveja                   ; montako riviä: kauemman reunan etäisyys
    SEC
    SBC.B DP_Temp16
    CMP.B DP_Temp16
    BCS +
    LDA.B DP_Temp16
+   INC
    STA.L V2_SS_Riveja
    LSR #2
    INC
    STA.L V2_SS_Kiintio
    LDA.B DP_Temp16                     ; rivit tavuina
    ASL
    CLC
    ADC.B DP_Temp16
    STA.L V2_SS_Alas
    STA.L V2_SS_Ylos
    LDA.L V2_SS_Sade                    ; möykyn keskikohta on vähän reunan sisällä
    SEC
    SBC.W #$0003
    SEP #$20
    STA.W $4202
    REP #$20
    LDX.W #$0000
-   SEP #$20
    LDA.L V2_SS_Sini,X
    STA.W $4203
    REP #$20
    PHA
    PLA
    LDA.W $4217
    AND.W #$00FF
    STA.L !SS_MoykkyPaikat,X
    INX
    INX
    CPX.W #$001A
    BNE -
    RTS

  .jatka:
    SEP #$20
    LDA.L V2_SS_Sade
    STA.W $4202                         ; kertoja pysyy samana koko ajan
    REP #$20
    LDA.L V2_SS_Askel
    STA.B DP_Temp1A
    LDA.L V2_SS_Alas
    STA.B DP_Temp16
    LDA.L V2_SS_Ylos
    STA.B DP_Temp20
    LDA.L V2_SS_Riveja
    BNE +
    JMP .moykyt
+   STA.B DP_Temp12
    LDA.L V2_SS_Kiintio
    STA.B DP_Temp18
    LDA.L V2_SS_Kohta
  .rivi:
    STA.B DP_Temp1C
    XBA
    AND.W #$00FF
    TAX
    SEP #$20
    LDA.L V2_SS_Kaari,X
    STA.W $4203
    REP #$20
    LDA.B DP_Temp14
    CLC
    NOP
    ADC.W $4217
    AND.W #$01FF
    CMP.W #$0100
    BCC +
    LDA.W #$00FF
+   XBA
    STA.B DP_Temp22
    LDA.W $4217
    AND.W #$00FF
    STA.B DP_Temp24
    LDA.B DP_Temp14
    SEC
    SBC.B DP_Temp24
    BPL +
    LDA.W #$0000
+   ORA.B DP_Temp22
    TAY
    LDA.B DP_Temp16
    CMP.W #!SS_Riveja*3
    BCS +
    ADC.B DP_Temp1E
    TAX
    TYA
    STA.L !SS_Taulu+4,X
+   LDA.B DP_Temp20
    CMP.W #!SS_Riveja*3
    BCS +
    ADC.B DP_Temp1E
    TAX
    TYA
    STA.L !SS_Taulu+4,X
+   INC.B DP_Temp16
    INC.B DP_Temp16
    INC.B DP_Temp16
    LDA.B DP_Temp20
    SEC
    SBC.W #$0003
    STA.B DP_Temp20
    DEC.B DP_Temp12
    BEQ .rivitValmiit
    LDA.B DP_Temp1C
    CLC
    ADC.B DP_Temp1A
    BCS .rivitValmiit                   ; säteen ulkopuolella
    DEC.B DP_Temp18
    BNE .rivi
    STA.L V2_SS_Kohta
    LDA.B DP_Temp16
    STA.L V2_SS_Alas
    LDA.B DP_Temp20
    STA.L V2_SS_Ylos
    LDA.B DP_Temp12
    BRA +
  .rivitValmiit:
    LDA.W #$0000
+   STA.L V2_SS_Riveja
  .moykyt:
    JSR V2_SS_LaskeMoykyt
    LDA.L V2_SS_Osa
    INC
    CMP.W #!SS_Osia+1
    BCC +
    LDA.B DP_Temp1E                     ; valmis: puskuri näkyviin
    STA.L V2_SS_Puskuri
    LDA.L V2_SS_Sade
    STA.L V2_SS_Nakyva
    LDA.W #$0000
    STA.L V2_SS_Osa
    LDA.B DP_Temp1E
    CLC
    ADC.W #!SS_Taulu
    LDX.W #$0006
    JMP V2_SS_Taulukot
+   STA.L V2_SS_Osa
    RTS

; Yksi reunan möykky puskuriin X. $12, $22 = keskipiste, x ja y = etäisyys siitä, 1 = vähennetään
macro SS_Moykky(n,x,y,vahennaX,vahennaY)
    LDA.B DP_Temp22
    if <vahennaY>
        SEC
        SBC.B $<y>
    else
        CLC
        ADC.B $<y>
    endif
    CMP.W #$00E0
    BCS ?piiloon
    CMP.W #!SS_HUD
    BCC ?piiloon
    XBA
    STA.B DP_Temp24
    LDA.B DP_Temp12
    if <vahennaX>
        SEC
        SBC.B $<x>
    else
        CLC
        ADC.B $<x>
    endif
    CMP.W #$0100
    BCC ?kuvassa
    CMP.W #$FFF1
    BCC ?piiloon
    AND.W #$00FF                        ; vasemman reunan yli
    TAY
    LDA.B DP_Temp26
    ORA.W #1<<(<n>*2)
    STA.B DP_Temp26
    TYA
?kuvassa:
    ORA.B DP_Temp24
    STA.L !SS_Moykyt+(<n>*4),X
    LDA.B DP_Temp1A
    STA.L !SS_Moykyt+(<n>*4)+2,X
    INC.B DP_Temp18
?piiloon:
endmacro

; Reunan möykyistä neljäsosa: enintään 3 pistettä neljännesympyrältä. Juovalle mahtuu vain 34 laattaa, ja ylimääräiset söisivät
; pomosta paloja. Siksi pienessä ympyrässä on vähemmän möykkyjä, eikä kokonaan kuoren taakse jääviä piirretä. $1E = puskuri
V2_SS_LaskeMoykyt:
    LDA.L V2_SS_PilviX
    SEC
    SBC.W #$0008
    STA.B DP_Temp12
    LDA.L V2_SS_PilviY
    SEC
    SBC.W Layer1YPosition
    SEC
    SBC.W #$0009
    STA.B DP_Temp14
    LDA.L V2_SS_Osa                     ; X = 0...22: sini kohdassa X, kosini kohdassa 24 - X
    DEC
    ASL
    STA.B DP_Temp1C
    ASL
    ADC.B DP_Temp1C
    TAX
    LDA.L V2_SS_Sade
    CMP.W #20
    BCS +
    TXA                                 ; 8 möykkyä: joka toinen osa
    BIT.W #$0004
    BEQ .piste
    RTS
+   JSR .piste
    LDA.L V2_SS_Sade
    CMP.W #38
    BCS +
    RTS                                 ; 16 möykkyä
+   CMP.W #72
    BCS +
    INC.B DP_Temp1C                     ; 32 möykkyä: ensimmäinen ja kolmas
    INC.B DP_Temp1C
    BRA .seuraava
+   JSR .seuraava
  .seuraava:
    LDX.B DP_Temp1C
    INX
    INX
  .piste:
    STX.B DP_Temp1C
    LDA.L !SS_MoykkyPaikat,X
    STA.B DP_Temp16
    LDA.W NMI_FrameCounter              ; aalto
    LSR #2
    ADC.B DP_Temp1C
    LSR
    AND.W #$000F
    TAX
    LDA.L .aalto,X
    AND.W #$00FF
    CLC
    ADC.B DP_Temp14
    STA.B DP_Temp22
    LDA.B DP_Temp1C
    AND.W #$0006
    TAX
    LDA.L .kuvat,X
    STA.B DP_Temp1A
    LDA.B DP_Temp1C
    EOR.W #$FFFF
    SEC
    ADC.W #$0018
    TAX
    LDA.L !SS_MoykkyPaikat,X
    STA.B DP_Temp20
    LDX.B DP_Temp1E
    TXA
    CLC
    ADC.L !SS_MoykytKoko,X
    TAX
    LDA.W #$00AA                        ; kaikki 16 x 16
    STA.B DP_Temp26
    STZ.B DP_Temp18
    LDA.W #$F000                        ; oletus: piilossa
    STA.L !SS_Moykyt,X
    STA.L !SS_Moykyt+4,X
    STA.L !SS_Moykyt+8,X
    STA.L !SS_Moykyt+12,X
    LDA.B DP_Temp16                     ; neljä neljännestä: (s,-c) (c,s) (-s,c) (-c,-s)
    LDY.B DP_Temp20
    JSR .kuorenTakana
    BCC +
    JMP .sivut
+   %SS_Moykky(0, 16, 20, 0, 1)
    %SS_Moykky(2, 16, 20, 1, 0)
  .sivut:
    LDA.B DP_Temp20
    LDY.B DP_Temp16
    JSR .kuorenTakana
    BCC +
    JMP .ryhma
+   %SS_Moykky(1, 20, 16, 0, 0)
    %SS_Moykky(3, 20, 16, 1, 1)
  .ryhma:
    LDA.B DP_Temp18                     ; kokonaan kuvan ulkopuolella olevaa ryhmää ei lasketa mukaan
    BEQ .ohi
    LDX.B DP_Temp1E
    LDA.L !SS_MoykytKoko,X
    TAY
    CLC
    ADC.W #$0010
    STA.L !SS_MoykytKoko,X
    TYA
    LSR #4
    CLC
    ADC.B DP_Temp1E
    TAX
    SEP #$20
    LDA.B DP_Temp26
    STA.L !SS_MoykytYla,X
    REP #$20
  .ohi:
    RTS
  .kuorenTakana:                        ; A, Y = etäisyys keskipisteestä. C = 1, jos kuori peittää möykyn
    PHA
    LDA.W Enemy_XPosition               ; osuman jälkeen pomo lähtee pilven keskeltä
    SEC
    SBC.L V2_SS_PilviX
    CLC
    ADC.W #$0008
    CMP.W #$0011
    BCS .lahtenyt
    LDA.W Enemy_YPosition
    SEC
    SBC.L V2_SS_PilviY
    CLC
    ADC.W #$0008
    CMP.W #$0011
  .lahtenyt:
    PLA                                 ; ei muuta C:tä
    BCS .eiTakana
    CMP.W #30
    BCS .eiTakana
    CPY.W #34
    BCC .eiTakana
    CPY.W #47
    BCS .eiTakana
    SEC
    RTS
  .eiTakana:
    CLC
    RTS
  .aalto:
    db 0, 1, 2, 3, 3, 3, 2, 1, 0, 0, 0, 1, 2, 2, 1, 0
  .kuvat:
    dw !SS_PilviLaatta, !SS_PilviLaatta+2, !SS_PilviLaatta+4, !SS_PilviLaatta|$4002

; EnemyGraphicsDrawnHook: näkyvän puskurin möykyt OAMiin. Kutsuja palauttaa pankin.
V2_SS_Piirra:
    LDA.L V2_SS_Nakyva
    BEQ .paluu
    LDX.W OAMStack                      ; ryhmä alkaa neljän spriten rajalta, jotta ylätavun voi kopioida kokonaan
-   TXA
    BIT.W #$000F
    BEQ +
    LDA.W #$F000
    STA.L $7E0000+OAMLow,X
    INX #4
    BRA -
+   STA.B DP_Temp12
    LDA.L V2_SS_Puskuri
    TAX
    LDA.W #$0200                        ; enintään sen verran kuin OAMiin mahtuu
    SEC
    SBC.B DP_Temp12
    CMP.L !SS_MoykytKoko,X
    BCC +
    LDA.L !SS_MoykytKoko,X
+   CMP.W #$0001
    BCC .paluu
    STA.B DP_Temp14
    PHX
    LDA.B DP_Temp12
    ADC.W #OAMLow-1                     ; C = 1
    TAY
    TXA
    CLC
    ADC.W #!SS_Moykyt
    TAX
    LDA.B DP_Temp14
    DEC
    MVN $7E,$7E
    LDA.B DP_Temp12
    LSR #4
    CLC
    ADC.W #OAMHigh
    TAY
    PLA
    CLC
    ADC.W #!SS_MoykytYla
    TAX
    LDA.B DP_Temp14
    LSR #4
    DEC
    MVN $7E,$7E
    LDA.B DP_Temp12
    CLC
    ADC.B DP_Temp14
    STA.W OAMStack
  .paluu:
    RTL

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
