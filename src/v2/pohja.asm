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
    LSR
    LSR
    CMP.W #300                  ; peli ohittaa vahingon, joka on suitin jakamisen jälkeen tasan 300
    BCC +
    ORA.W #$0007
+   STA.B DP_Temp12
    PLY
    PLX
  .valmis:
    LDA.W EquippedItems
    RTL
  .yksiRiittaa:
    STZ.B DP_Temp12
    BRA .valmis

; Pomon oman koodin osuma Samukseen. A = vahinko ennen kerrointa ja pukua, Y = heiton suunta: 0 = vasemmalle, 1 = oikealle. X säilyy.
V2_SatutaSamusta:
    PHX
    PHY
    JSL Suit_Damage_Division
    JSL Deal_A_Damage_to_Samus
    LDA.W #$0060
    STA.W SamusInvincibilityTimer
    LDA.W #$0005
    STA.W SamusKnockbackTimer
    PLY
    STY.W KnockbackXDirection
    PLX
    RTL

V2_Kertoimet:
    dw !V2_BT_Vahinko, !V2_SS_Vahinko, !V2_KR_Vahinko, !V2_CR_Vahinko, !V2_PH_Vahinko, !V2_BO_Vahinko, !V2_DR_Vahinko, !V2_GT_Vahinko, !V2_RI_Vahinko, !V2_MB_Vahinko

; Pomon kunto, jossa raivovaihe alkaa. Devmode aloittaa raivon tästä.
V2_RaivoRajat:
    dw !V2_BT_RaivoRaja, !V2_SS_RaivoRaja, !V2_KR_RaivoRaja, !V2_CR_RaivoRaja, !V2_PH_RaivoRaja, !V2_BO_RaivoRaja, !V2_DR_RaivoRaja, !V2_GT_RaivoRaja, !V2_RI_RaivoRaja, !V2_MB_RaivoRaja

; Tämän pankin apurutiinit, kutsu JSR.

; Y = varattuja ammuspaikkoja, myös räjähdykset ja pudotetut tavarat. Muuttaa X:n.
V2_LaskeAmmukset:
    LDY.W #$0000
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    INY
+   DEX
    DEX
    BPL -
    RTS

; A = |A|. Etumerkki luetaan lipuista, joten A on ladattava juuri ennen kutsua. X ja Y säilyvät.
V2_Itseisarvo:
    BPL +
    EOR.W #$FFFF
    INC
+   RTS

; Pomon alustuksen alku: nollaa V2:n muuttujat ja pomon oman muistin. X ja Y säilyvät.
V2_NollaaPomo:
    PHX
    LDA.W #$0000
    LDX.W #!V2_PomonMuistiKoko-2
-   STA.L !V2_PomonMuisti,X
    DEX
    DEX
    BPL -
    STA.L V2_Pimea
    STA.L V2_ValoTaso
    STA.L V2_Hiljaisuus
    STA.L V2_Vaihe
    STA.L V2_Askeleet
    STA.L V2_Hyokkays
    STA.L V2_Kirkkaat
    PLX
    RTL

; Joka ruudulla ennen kuin pomo herää: ruudulla A huone sammuu ja musiikki vaikenee, kunnes pomo sytyttää valon. Y = taistelun
; kappale. Palauttaa Z = 1 vain sillä ruudulla.
V2_Alkupimeys:
    STA.B DP_Temp12
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.B DP_Temp12
    BNE .paluu
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    JSL V2_Hiljenna
    LDA.W #$0000
  .paluu:
    RTL

; Raivovaihe alkaa: huone on musta ja musiikki vaiti A ruutua, ja sitten palaa himmeämpi valo ja kappale Y. X ja Y säilyvät.
V2_AloitaRaivo:
    PHX
    PHY
    PHA
    JSL V2_Hiljenna
    LDA.W #$0002
    STA.L V2_Vaihe
    DEC
    STA.L V2_ValoTaso
    PLA
    JSL V2_ValoPois
    PLY
    PLX
    RTL

; Pomo kuoli: taistelun valo palaa. Jos musiikki oli vaiti, se alkaa. X ja Y säilyvät.
V2_PomoKuoli:
    LDA.W #$0003
    STA.L V2_Vaihe
    LDA.W #$0000
    STA.L V2_ValoTaso
    LDA.L V2_Hiljaisuus
    BEQ +
    LDA.W #$0001
    STA.L V2_Hiljaisuus
+   JSL V2_ValoPaalle
    RTL

incsrc "valo.asm"
warnpc !ROM_V2_85_Loppu+1
