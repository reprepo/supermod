; Vaikeutetun pomohuoneen valo. Paletit 2-7 lasketaan huoneen alussa kahteen kirkkauteen, joten vaihto kesken taistelun on
; pelkkä kopiointi. Samus, pomo, ammukset ja HUD ovat muissa paleteissa ja näkyvät aina kirkkaina.

!V2_Valo_Koko = $00C0

; A = taistelun kirkkaus, Y = raivovaiheen kirkkaus (0-16), V2_Kirkas = paletti, joka pysyy aina kirkkaana.
; Kutsutaan pomon alustuksessa ennen kuin kuva kirkastuu.
V2_ValoAlusta:
    PHX
    PHY
    LDX.W #$0000
    JSR V2_LaskePaletti
    PLA
    LDX.W #!V2_Valo_Koko
    JSR V2_LaskePaletti
    LDX.W #!V2_Valo_Koko-2
-   LDA.L V2_Varit,X
    STA.L TargetPalettes_BGP2,X
    DEX
    DEX
    BPL -
    LDA.W #$0000
    STA.L V2_ValoTaso
    STA.L V2_Pimea
    PLX
    RTL

; A = kirkkaus, X = kohde taulukossa V2_Varit
V2_LaskePaletti:
    STA.B DP_Temp18
    LDY.W #$0000
  .vari:
    LDA.B DP_Temp18
    STA.B DP_Temp12             ; kerroin
    TYA
    AND.W #$FFE0
    CMP.L V2_Kirkas
    BNE +
    LDA.W #16
    STA.B DP_Temp12
+   PHX
    TYX
    LDA.L TargetPalettes_BGP2,X
    PLX
    STA.B DP_Temp14
    AND.W #$001F
    JSR .kerro
    STA.B DP_Temp16
    LDA.B DP_Temp14
    LSR #5
    AND.W #$001F
    JSR .kerro
    ASL #5
    TSB.B DP_Temp16
    LDA.B DP_Temp14+1
    LSR #2
    AND.W #$001F
    JSR .kerro
    XBA
    ASL #2
    ORA.B DP_Temp16
    STA.L V2_Varit,X
    INX
    INX
    INY
    INY
    CPY.W #!V2_Valo_Koko
    BNE .vari
    RTS
  .kerro:                       ; A * kirkkaus / 16
    SEP #$20
    STA.L $004202
    LDA.B DP_Temp12
    STA.L $004203
    REP #$20
    NOP #3
    LDA.L $004216
    LSR #4
    RTS

; Palauttaa tason V2_ValoTaso (0 = taistelu, 1 = raivo) valon.
V2_ValoPaalle:
    PHP
    REP #$30
    PHX
    PHY
    LDA.W #$0000
    STA.L V2_Pimea
    LDX.W #V2_Varit
    LDA.L V2_ValoTaso
    BEQ +
    LDX.W #V2_Varit+!V2_Valo_Koko
+   LDY.W #Palettes+$40
    LDA.W #!V2_Valo_Koko-1
    PHB
    db $54,$7E,$7F              ; MVN pankista $7F pankkiin $7E
    PLB
    PLY
    PLX
    PLP
    RTL

; Sammuttaa huoneen A ruuduksi, paitsi paletin V2_Kirkas. V2_ValoRuutu sytyttää valon.
V2_ValoPois:
    PHP
    REP #$30
    PHX
    PHY
    STA.L V2_Pimea
    LDA.W #$0000
    STA.L Palettes+$40
    LDX.W #Palettes+$40
    LDY.W #Palettes+$42
    LDA.W #!V2_Valo_Koko-3
    PHB
    db $54,$7E,$7E
    PLB
    LDA.L V2_Kirkas
    BMI .valmis
    TAX
    LDY.W #$0020
-   LDA.L V2_Varit,X
    STA.L Palettes+$40,X
    INX
    INX
    DEY
    DEY
    BNE -
  .valmis:
    PLY
    PLX
    PLP
    RTL

; Joka ruudulla pomon tekoälystä: pimeyden ja hiljaisuuden loppu.
V2_ValoRuutu:
    LDA.L V2_Pimea
    BEQ .musiikki
    DEC
    STA.L V2_Pimea
    BNE .musiikki
    JSL V2_ValoPaalle
  .musiikki:
    LDA.L V2_Hiljaisuus
    BEQ .valmis
    DEC
    STA.L V2_Hiljaisuus
    BNE .valmis
    LDA.L V2_Kappale
    JSL QueueMusicDataOrTrack_8FrameDelay
  .valmis:
    RTL

; Musiikki vaikenee A ruuduksi, ja sitten alkaa kappale Y.
V2_Hiljenna:
    STA.L V2_Hiljaisuus
    TYA
    STA.L V2_Kappale
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTL
