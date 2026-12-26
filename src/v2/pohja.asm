; Vaikeutettujen pomojen kytkin valikossa ja kaikille pomoille yhteiset osat.
; BR_Vaikea on 1 vain boss rushissa, kun HARD on valittu. Muuten peli käyttäytyy kuin ilman tätä kansiota.

!V2_RivinKohta   = 8*$40                    ; rivi BOSS RUSH
!V2_NormalKohta  = !V2_RivinKohta+(15*2)
!V2_HardKohta    = !V2_RivinKohta+(23*2)
!V2_BossRushRivi = 5                        ; MenuOptionIndex

org !ROM_V2_82_Alku

; Valikon avaaminen palauttaa tavalliset pomot. Kutsu: BR_MuokkaaValikko, DB = $82.
V2_ValikonTeksti:
    LDA.W #$0000
    STA.L BR_Vaikea
    STA.L V2_Valinta
    LDX.W #.hard-.normal-2
-   LDA.W .normal,X
    STA.L GameOptionsTilemap_Options+!V2_NormalKohta,X
    LDA.W .normalAla,X
    STA.L GameOptionsTilemap_Options+!V2_NormalKohta+$40,X
    DEX
    DEX
    BPL -
    LDX.W #.normalAla-.hard-2
-   LDA.W .hard,X
    ORA.W #$0400
    STA.L GameOptionsTilemap_Options+!V2_HardKohta,X
    LDA.W .hardAla,X
    ORA.W #$0400
    STA.L GameOptionsTilemap_Options+!V2_HardKohta+$40,X
    DEX
    DEX
    BPL -
    RTS
  .normal:
    dw $0027,$0000,$000D,$0026,$000A,$0025
  .hard:
    dw $0021,$000A,$000D,$000D
  .normalAla:
    dw $0037,$0010,$003A,$0036,$001A,$0035
  .hardAla:
    dw $0031,$001A,$003A,$001D

; Vasen ja oikea vaihtavat rivillä BOSS RUSH valintaa NORMAL / HARD.
V2_ValikonVaihto:
    LDA.W MenuOptionIndex
    CMP.W #!V2_BossRushRivi
    BNE .valmis
    LDA.B DP_Controller1New
    BIT.W #$0300
    BEQ .valmis
    LDA.W #$0037
    JSL QueueSound_Lib1_Max6
    LDA.L V2_Valinta
    EOR.W #$0001
    STA.L V2_Valinta
    LDY.W #$0000                            ; valittu kirkkaana, toinen himmeänä
    TAX
    BEQ +
    LDY.W #$0400
+   TYA
    LDX.W #!V2_NormalKohta
    LDY.W #6
    JSR .vari
    EOR.W #$0400
    LDX.W #!V2_HardKohta
    LDY.W #4
    JSR .vari
  .valmis:
    RTS
  .vari:                                    ; A = paletti, säilyy. Valikko piirretään uudestaan myös pohjasta
    STA.B DP_Temp12
-   LDA.L GameOptionsMenuTilemap,X
    AND.W #$E3FF
    ORA.B DP_Temp12
    STA.L GameOptionsMenuTilemap,X
    STA.L GameOptionsTilemap_Options,X
    LDA.L GameOptionsMenuTilemap+$40,X
    AND.W #$E3FF
    ORA.B DP_Temp12
    STA.L GameOptionsMenuTilemap+$40,X
    STA.L GameOptionsTilemap_Options+$40,X
    INX
    INX
    DEY
    BNE -
    LDA.B DP_Temp12
    RTS

; Kierros alkaa. Kutsu: BR_ValitseBossRush.
V2_OtaKayttoon:
    LDA.L V2_Valinta
    STA.L BR_Vaikea
    RTS
warnpc !ROM_V2_82_Loppu+1

org Suit_Damage_Division        ; vihollisen vahinko: STA.B DP_Temp12 : LDA.W EquippedItems
    JSL V2_Vahinko
    NOP

org !ROM_V2_85_Alku

V2_Vahinko:
    STA.B DP_Temp12
    LDA.L BR_Vaikea
    BEQ .valmis
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .valmis
    LDA.W NMI_FrameCounter      ; peli vähentäisi jokaisen samalla ruudulla osuvan pallon. Tässä vain ensimmäinen sattuu
    CMP.L V2_OsumaRuutu
    BEQ .yksiRiittaa
    STA.L V2_OsumaRuutu
    LDA.L BR_Pomo
    PHX
    PHY
    ASL
    TAX
    LDA.L V2_Kertoimet,X
    TAY
    LDA.W #$0000
    CLC
-   ADC.B DP_Temp12
    DEY
    BNE -
    STA.B DP_Temp12
    PLY
    PLX
  .valmis:
    LDA.W EquippedItems
    RTL
  .yksiRiittaa:
    STZ.B DP_Temp12
    BRA .valmis

V2_Kertoimet:
    %V2_Vahinkokertoimet()

incsrc "valo.asm"

V2_PohjaLoppu:
