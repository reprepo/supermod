; Vaikeutetun pomohuoneen valo. Paletit 2-7 lasketaan huoneen alussa kahteen kirkkauteen, joten vaihto kesken taistelun on
; pelkkä kopiointi. Samus, ammukset, HUD ja spriteinä piirretyt pomot ovat muissa paleteissa ja näkyvät aina kirkkaina.
; Taustakerroksella piirretyn pomon ja vaarallisten lohkojen paletit merkitään muuttujaan V2_Kirkkaat ennen kutsua V2_ValoAlusta.

!V2_Valo_Koko = $00C0

; A = taistelun kirkkaus, Y = raivovaiheen kirkkaus (0-16).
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
    TYA
    JSR V2_OnkoKirkas
    BNE +
    LDA.B DP_Temp18
    BRA ++
+   LDA.W #16
++  STA.B DP_Temp12             ; kerroin
    PHX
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
  .kerro:                       ; A * kirkkaus / 16. Ei kertolaskurekistereitä: ovesta tultaessa keskeytys vierittää taustaa ja
    STA.B DP_Temp1A             ; käyttää niitä itse, jolloin tulo olisi satunnaisesti väärä
    LDA.B DP_Temp12
    STA.B DP_Temp1C
    LDA.W #$0000
    JSR .bitti
    JSR .bitti
    JSR .bitti
    JSR .bitti
    LSR.B DP_Temp1C
    BCC +
    CLC
    ADC.B DP_Temp1A
+   RTS
  .bitti:
    LSR.B DP_Temp1C
    BCC +
    CLC
    ADC.B DP_Temp1A
+   LSR
    RTS

; Palauttaa tason V2_ValoTaso (0 = taistelu, 1 = raivo) valon. Paletteihin V2_Kirkkaat ei kosketa, joten peli voi
; vaihtaa niiden värejä itse. X ja Y säilyvät.
V2_ValoPaalle:
    PHX
    PHY
    LDA.W #$0000
    STA.L V2_Pimea
    TAX
  .paletti:
    TXA
    JSR V2_OnkoKirkas
    BNE .ohi
    LDY.W #$0010
    LDA.L V2_ValoTaso
    BNE .raivo
-   LDA.L V2_Varit,X
    STA.L Palettes+$40,X
    INX
    INX
    DEY
    BNE -
    BRA .seuraava
  .raivo:
-   LDA.L V2_Varit+!V2_Valo_Koko,X
    STA.L Palettes+$40,X
    INX
    INX
    DEY
    BNE -
    BRA .seuraava
  .ohi:
    TXA
    CLC
    ADC.W #$0020
    TAX
  .seuraava:
    CPX.W #!V2_Valo_Koko
    BNE .paletti
    PLY
    PLX
    RTL

; A = värin kohta tavuina paletista 2 laskien. Palauttaa Z = 0, jos paletti pysyy kirkkaana. X ja Y säilyvät.
V2_OnkoKirkas:
    PHX
    LSR #5
    ASL
    TAX
    LDA.L V2_Kirkkaat
    AND.L .bitit,X
    PLX
    ORA.W #$0000                ; liput PLX:n jälkeen
    RTS
  .bitit:
    dw $0004, $0008, $0010, $0020, $0040, $0080

; Sammuttaa huoneen A ruuduksi, paitsi paletit V2_Kirkkaat. V2_ValoRuutu sytyttää valon. X ja Y säilyvät.
V2_ValoPois:
    PHX
    PHY
    STA.L V2_Pimea
    LDX.W #$0000
  .paletti:
    TXA
    JSR V2_OnkoKirkas
    BNE .ohi
    LDY.W #$0010
    LDA.W #$0000
-   STA.L Palettes+$40,X
    INX
    INX
    DEY
    BNE -
    BRA .seuraava
  .ohi:
    TXA
    CLC
    ADC.W #$0020
    TAX
  .seuraava:
    CPX.W #!V2_Valo_Koko
    BNE .paletti
    PLY
    PLX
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
