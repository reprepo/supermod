; HUDin napit, tekstit, kello ja ajoituspalkki.
;
; Tekstit ovat BG3-kerroksella huoneen päällä. TG_Rivit on niiden kopio RAMissa, ja sieltä lähtee joka ruudulla näytölle enintään
; kaksi muuttunutta riviä ja yksi vuorossa oleva. Vuoro palauttaa rivit myös tauon jälkeen.

!TG_Riveja     = 22             ; BG3-rivit 5-26
!TG_EkaRivi    = 5
!TG_Tyhja      = $2C0E          ; läpinäkyvä
!TG_Valkoinen  = $2C00          ; paletti 3
!TG_Oranssi    = $3C00          ; paletti 7
!TG_Vihrea     = $3800          ; paletti 6, väri asetetaan itse
!TG_VihreaVari = $33EC
; Omat laatat pelin tyhjien BG3-laattojen paikalla
!TGL_Vasen     = $60
!TGL_Oikea     = $61
!TGL_Ylos      = $62
!TGL_Alas      = $63
!TGL_Palkki    = $64            ; ikkunan ulkopuoli
!TGL_Ikkuna    = $65
!TGL_Merkki    = $66
; Rivit (TG_Rivit)
!TGR_Kello     = 0
!TGR_Ohje      = 2
!TGR_Tulos     = 2
!TGR_Palkki    = 18
!TGR_Palaute   = 19
!TG_PalkinSarake = 4
!TG_PalkinLeveys = 25
; Merkit tekstien sisällä: näppäin pelaajan omien asetusten mukaan, suunnat ja rivinvaihto
!N_Ammu    = $01
!N_Hyppy   = $02
!N_Juoksu  = $03
!N_Peru    = $04
!N_Valitse = $05
!N_TahtaaAlas = $06
!N_TahtaaYlos = $07
!N_Vasen   = $08
!N_Oikea   = $09
!N_Rivi    = $0A
!N_Ylos    = $0B
!N_Alas    = $0C

org Tiles_Standard_BG3+(!TGL_Vasen*$10)         ; väri 1 reuna, 2 täyttö, 3 musta tausta
    db $FF,$EF,$FF,$DF,$FF,$81,$FF,$01,$FF,$81,$FF,$DF,$FF,$EF,$FF,$FF
    db $FF,$F7,$FF,$FB,$FF,$81,$FF,$80,$FF,$81,$FF,$FB,$FF,$F7,$FF,$FF
    db $FF,$F7,$FF,$E3,$FF,$C1,$FF,$F7,$FF,$F7,$FF,$F7,$FF,$F7,$FF,$FF
    db $FF,$F7,$FF,$F7,$FF,$F7,$FF,$F7,$FF,$C1,$FF,$E3,$FF,$F7,$FF,$FF
    db $FF,$FF,$FF,$FF,$FF,$FF,$FF,$E7,$FF,$E7,$FF,$FF,$FF,$FF,$FF,$FF
    db $FF,$FF,$FF,$FF,$FF,$81,$FF,$81,$FF,$81,$FF,$81,$FF,$FF,$FF,$FF
    db $C3,$FF,$C3,$FF,$C3,$FF,$C3,$FF,$C3,$FF,$C3,$FF,$C3,$FF,$C3,$FF

org TG_MallinLoppu

TG_AlustaNaytto:
    PHB
    PHK
    PLB
    LDX.W #(!TG_Riveja*$40)-2
    LDA.W #!TG_Tyhja
-   STA.L TG_Rivit,X
    DEX
    DEX
    BPL -
    LDX.W #(!TG_Riveja*2)-2
    LDA.W #$0001
-   STA.L TG_Likaiset,X
    DEX
    DEX
    BPL -
    JSR TG_NaytaOhje
    JSR TG_PiirraKelloRivi
    PLB
    RTL

; Tason ohje. DB = $B8.
TG_NaytaOhje:
    LDA.W #$0001
    STA.L TG_OhjeNakyy
    LDA.L TG_Malli
    BEQ .ohje
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDA.W #TG_Tekstit_malli
    LDX.W #!TGR_Ohje
    JMP TG_OmaTeksti
  .ohje:
    LDA.W #!TG_Valkoinen
    STA.L TG_Vari
    JSR TG_TasonNumero
    ASL
    CLC
    ADC.W #!TGK_Ohjeet
    TAY
    JSR TG_TekniikkaDP
    LDA.B [DP_Temp12],Y
    BEQ .paluu
    STA.B DP_Temp12
    LDA.W #!TGR_Ohje
    JSR TG_PiirraTeksti
  .paluu:
    RTS

TG_YritysAlkoi:
    PHB
    PHK
    PLB
    LDA.L TG_OhjeNakyy
    BEQ .palkki
    LDA.L TG_Malli
    BNE .palkki
    LDA.W #$0000
    STA.L TG_OhjeNakyy
  .palkki:
    LDX.W #!TGR_Ohje
    LDY.W #6
    LDA.L TG_OhjeNakyy
    BNE +
-   JSR TG_TyhjennaRivi
    INX
    DEY
    BNE -
+   LDX.W #!TGR_Palkki
    JSR TG_TyhjennaRivi
    INX
    JSR TG_TyhjennaRivi
    PLB
    RTL

TG_MaaliNaytto:
    PHB
    PHK
    PLB
    LDA.L TG_Malli
    BNE .paluu
    LDA.W #!TG_Vihrea
    STA.L TG_Vari
    LDA.W #TG_Tekstit_ennatys
    LDX.W #!TGR_Tulos
    JSR TG_TyhjennaRivi
    INX
    JSR TG_TyhjennaRivi
    DEX
    PHA
    LDA.L TG_Maalissa
    CMP.W #$0002
    BEQ .piirra
    PLA
    LDA.W #TG_Tekstit_maali
    PHA
  .piirra:
    PLA
    JSR TG_OmaTeksti
    LDA.W #$0001                                ; pelin oma esineen poimintaääni olisi pitkä: valikon hyväksyntä riittää
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    JSR TG_PiirraKelloRivi
  .paluu:
    PLB
    RTL

; Joka ruudulla pelin aikana.
TG_Naytto:
    PHB
    PHK
    PLB
    JSR TG_TasonNumero
    CMP.W #$0000
    BEQ .kello                                  ; putki voi muuttua milloin vain
    LDA.L TG_Kesken
    BEQ +
  .kello:
    JSR TG_PiirraKelloRivi
+   SEP #$20                                    ; BG3 näyttää HUDin kartan alaosaa, kuten boss rushin tuloksissa
    LDA.B #$5A
    STA.B DP_GameplayBG1TilemapAddrSize
    LDA.B #$04
    TSB.B DP_MainScreenLayers
    REP #$20
    STZ.B DP_BG3XScroll
    STZ.B DP_BG3YScroll
    LDA.W #$0000
    STA.L BG3XPosition
    STA.L BG3YPosition
    LDA.W #!TG_VihreaVari
    STA.L Palettes_BG3P6FXPrimary
    JSR TG_LahetaRivit
    PLB
    RTL

; --- Rivien lähetys ---------------------------------------------------------

TG_LahetaRivit:
    LDX.W #$0000
    LDY.W #$0002                                ; enintään kaksi muuttunutta
  .etsi:
    LDA.L TG_Likaiset,X
    BEQ +
    LDA.W #$0000
    STA.L TG_Likaiset,X
    PHX
    PHY
    TXA
    LSR
    JSR .laheta
    PLY
    PLX
    DEY
    BEQ .kierto
+   INX
    INX
    CPX.W #!TG_Riveja*2
    BNE .etsi
  .kierto:
    LDA.L TG_Kierto
    INC
    CMP.W #!TG_Riveja
    BCC +
    LDA.W #$0000
+   STA.L TG_Kierto
  .laheta:                                      ; A = rivi 0-21
    ASL #5
    PHA
    ASL
    ADC.W #TG_Rivit
    TAX
    LDA.W #TG_Rivit>>16
    STA.B DP_Temp14
    PLA
    CLC
    ADC.W #$5800+(!TG_EkaRivi*$20)
    LDY.W #$0040
    JMP BR_JonotaRivi

; X = rivi. A, X ja Y säilyvät.
TG_TyhjennaRivi:
    PHA
    PHX
    PHY
    TXA
    JSR TG_RivinKohta
    LDY.W #$0020
    LDA.W #!TG_Tyhja
-   STA.L TG_Rivit,X
    INX
    INX
    DEY
    BNE -
    PLY
    PLX
    PLA
    RTS

; A = rivi. Merkitsee rivin lähetettäväksi ja palauttaa X = sen siirto TG_Riveissä.
TG_RivinKohta:
    ASL
    TAX
    PHA
    LDA.W #$0001
    STA.L TG_Likaiset,X
    PLA
    ASL #5
    TAX
    RTS

; --- Tekstit ----------------------------------------------------------------

; A = teksti pankissa $B8, X = rivi.
TG_OmaTeksti:
    STA.B DP_Temp12
    PHK
    PHK
    PLA
    STA.B DP_Temp14
    TXA

; Piirtää tekstin rivi kerrallaan keskitettynä, väri TG_Vari. DP_Temp12-14 = teksti, A = rivi. Teksti päättyy nollaan.
TG_PiirraTeksti:
    STA.L TG_RivinAlku
    LDY.W #$0000
  .rivi:
    LDX.W #$0000                                ; laattoja puskurissa * 2
  .merkki:
    LDA.B [DP_Temp12],Y
    AND.W #$00FF
    BEQ .rivinLoppu
    INY
    CMP.W #!N_Rivi
    BEQ .rivinLoppu
    CMP.W #!N_Vasen
    BCC .nappi
    CMP.W #$0020
    BCC .suunta
    PHX
    TAX
    LDA.L TG_Merkit-$20,X
    PLX
    AND.W #$00FF
    ORA.L TG_Vari
    BRA .lisaa
  .suunta:
    PHX
    TAX
    LDA.L .suunnat-!N_Vasen,X
    PLX
    AND.W #$00FF
    ORA.W #!TG_Oranssi
    BRA .lisaa
  .nappi:
    PHX
    ASL
    TAX
    LDA.W ShotBinding-2,X
    LDX.W #.napitLoppu-.napit-4
-   CMP.L .napit,X
    BEQ +
    DEX
    DEX
    DEX
    DEX
    BPL -
    LDX.W #$0000
+   LDA.L .napit+2,X
    PLX
  .lisaa:
    STA.L TG_Puskuri,X
    INX
    INX
    CPX.W #$0040
    BCC .merkki
    BRA .merkki_
  .merkki_:
    LDX.W #$003E
    BRA .merkki
  .rivinLoppu:
    STA.B DP_Temp1A                             ; 0 = koko teksti loppui
    STX.B DP_Temp16
    TXA                                         ; sarake = (32 - pituus) / 2
    LSR
    EOR.W #$FFFF
    SEC
    ADC.W #$0020
    AND.W #$FFFE
    STA.B DP_Temp18
    PHY
    LDA.L TG_RivinAlku
    TAX
    JSR TG_TyhjennaRivi
    INC
    STA.L TG_RivinAlku
    DEC
    JSR TG_RivinKohta
    TXA
    CLC
    ADC.B DP_Temp18
    TAY
    LDX.W #$0000
  .kopioi:
    CPX.B DP_Temp16
    BCS .kopioitu
    LDA.L TG_Puskuri,X
    PHX
    TYX
    STA.L TG_Rivit,X
    PLX
    INX
    INX
    INY
    INY
    BRA .kopioi
  .kopioitu:
    PLY
    LDA.B DP_Temp1A
    BNE .rivi
    RTS
  .suunnat:
    db !TGL_Vasen, !TGL_Oikea, 0, !TGL_Ylos, !TGL_Alas
  .napit:                                       ; ohjaimen bitti ja kirjain
    dw $0080,!TG_Oranssi|$E0, $8000,!TG_Oranssi|$E1, $0040,!TG_Oranssi|$F7, $4000,!TG_Oranssi|$F8
    dw $0020,!TG_Oranssi|$EB, $0010,!TG_Oranssi|$F1, $2000,!TG_Oranssi|$F2
  .napitLoppu:

; ASCII $20-$5F BG3-laattoina. Tuntematon merkki on tyhjä.
TG_Merkit:
    db $0F,$FF,$0F,$0F,$0F,$0F,$0F,$FC, $0F,$0F,$0F,$0F,$FA,$CF,$FB,$72        ;  !"#$%&'()*+,-./
    db $09,$00,$01,$02,$03,$04,$05,$06, $07,$08,$70,$0F,$0F,$0F,$0F,$FE        ; 0-9 :;<=>?
    db $0F,$E0,$E1,$E2,$E3,$E4,$E5,$E6, $E7,$E8,$E9,$EA,$EB,$EC,$ED,$EE        ; @A-O
    db $EF,$F0,$F1,$F2,$F3,$F4,$F5,$F6, $F7,$F8,$F9,$0F,$0F,$0F,$0F,$0F        ; P-Z

TG_Tekstit:
  .malli:    db "DEMO",0
  .maali:    db "CLEAR",0
  .ennatys:  db "NEW RECORD",0
  .aika:     db "TIME",0
  .putki:    db "STREAK",0
  .paras:    db "BEST",0
  .early:    db "EARLY",0
  .good:     db "GOOD",0
  .late:     db "LATE",0

; Teksti A pankista $B8 kohtaan X (siirto TG_Riveissä) ilman keskitystä. Palauttaa X = seuraava kohta.
TG_Suoraan:
    TAY
  .merkki:
    LDA.W $0000,Y
    AND.W #$00FF
    BEQ .paluu
    PHX
    TAX
    LDA.L TG_Merkit-$20,X
    AND.W #$00FF
    ORA.L TG_Vari
    PLX
    STA.L TG_Rivit,X
    INX
    INX
    INY
    BRA .merkki
  .paluu:
    RTS

; --- Kello ja ennätys ---------------------------------------------------------

TG_PiirraKelloRivi:
    LDA.W #!TG_Valkoinen
    STA.L TG_Vari
    LDA.W #!TGR_Kello
    JSR TG_RivinKohta
    JSR TG_TasonNumero
    CMP.W #$0000
    BEQ .putki
    LDA.W #TG_Tekstit_aika
    LDX.W #(!TGR_Kello*$40)+(2*2)
    JSR TG_Suoraan
    LDX.W #(!TGR_Kello*$40)+(7*2)
    LDA.L TG_Aika
    JSR TG_PiirraAika
    LDA.W #TG_Tekstit_paras
    LDX.W #(!TGR_Kello*$40)+(18*2)
    JSR TG_Suoraan
    JSR TG_HuoneenEnnatys
    BEQ .paluu
    LDX.W #(!TGR_Kello*$40)+(23*2)
    JMP TG_PiirraAika
  .putki:
    LDA.W #TG_Tekstit_putki
    LDX.W #(!TGR_Kello*$40)+(2*2)
    JSR TG_Suoraan
    LDX.W #(!TGR_Kello*$40)+(9*2)
    LDA.L TG_Putki
    JSR TG_PiirraLuku
    LDA.W #TG_Tekstit_paras
    LDX.W #(!TGR_Kello*$40)+(20*2)
    JSR TG_Suoraan
    JSR TG_HuoneenEnnatys
    LDX.W #(!TGR_Kello*$40)+(25*2)
    JMP TG_PiirraLuku
  .paluu:
    RTS

; Palauttaa A = nykyisen huoneen ennätys.
TG_HuoneenEnnatys:
    LDA.L TG_Huone
    ASL
    TAX
    LDA.L TG_Ennatykset,X
    RTS

; A = ruutuja, X = kohta TG_Riveissä: 0:12.34. DB = $B8.
TG_PiirraAika:
    STX.B DP_Temp1C
    LDY.W #$0000
-   CMP.W #60*60
    BCC +
    SBC.W #60*60
    INY
    BRA -
+   STA.W $4204
    SEP #$20
    LDA.B #60
    STA.W $4206
    REP #$20
    TYA                                         ; jakolasku kestää 16 sykliä
    JSR BR_Numerot
    LDA.W $4216
    PHA
    LDA.W $4214
    PHA
    TYA
    JSR .laatta
    LDA.W #!TG_Valkoinen|!Laatta_Kaksoispiste
    JSR .laatta
    PLA
    JSR .pari
    LDA.W #!TG_Valkoinen|!Laatta_Piste
    JSR .laatta
    PLX
    LDA.W BR_Sadasosat,X
    AND.W #$00FF
  .pari:
    JSR BR_Numerot
    JSR .laatta
    TYA
  .laatta:
    LDX.B DP_Temp1C
    STA.L TG_Rivit,X
    INX
    INX
    STX.B DP_Temp1C
    RTS

; A = 0-999, X = kohta. Kolme laattaa, ei etunollia.
TG_PiirraLuku:
    STX.B DP_Temp1C
    CMP.W #1000
    BCC +
    LDA.W #999
+   LDX.W #$0000
-   CMP.W #100
    BCC +
    SBC.W #100
    INX
    BRA -
+   STX.B DP_Temp1A
    JSR BR_Numerot
    LDX.B DP_Temp1A
    BNE .sadat
    CMP.W BR_Numerot_laatat
    BNE +
    LDA.W #!TG_Tyhja
+   PHA
    LDA.W #!TG_Tyhja
    BRA .kirjoita
  .sadat:
    PHA
    TXA
    ASL
    TAX
    LDA.W BR_Numerot_laatat,X
  .kirjoita:
    JSR TG_PiirraAika_laatta
    PLA
    JSR TG_PiirraAika_laatta
    TYA
    JMP TG_PiirraAika_laatta

; === Palaute: tekniikan rutiini kutsuu näitä =================================

; Onnistuminen, jolla on ajoitus. A = monesko ruutu ikkunassa (0 = ensimmäinen), X = ikkunan leveys. Kasvattaa putkea.
TG_Onnistui:
    PHB
    PHK
    PLB
    JSR TG_AsetaPalkki
    LDA.W #$0001
    STA.L TG_PalkkiTulos
    JSR TG_PiirraPalkki
    JSR TG_PutkiKasvaa
    PLB
    RTL

; Väärään aikaan painettu. A = ruutu ikkunan alusta: negatiivinen = liian aikaisin, vähintään leveys = liian myöhään. X = leveys.
TG_Ohi:
    PHB
    PHK
    PLB
    JSR TG_AsetaPalkki
    LDA.L TG_PalkkiArvo
    BMI .aikaisin
    LDA.W #$0002
    BRA +
  .aikaisin:
    LDA.W #$0000
+   STA.L TG_PalkkiTulos
    JSR TG_PiirraPalkki
    LDA.W #$0000
    STA.L TG_Putki
    PLB
    RTL

; Onnistuminen ilman ajoitusta.
TG_Suoritus:
    PHB
    PHK
    PLB
    JSR TG_PutkiKasvaa
    PLB
    RTL

; Virhe ilman ajoitusta.
TG_Virhe:
    LDA.W #$0000
    STA.L TG_Putki
    RTL

; Palauteteksti palkin alle. A = teksti kutsujan pankissa (DB).
TG_Palaute:
    STA.B DP_Temp12
    PHB
    PHB
    PLA
    STA.B DP_Temp14
    PHB
    PHK
    PLB
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDA.W #!TGR_Palaute
    JSR TG_PiirraTeksti
    PLB
    RTL

TG_PutkiKasvaa:
    LDA.L TG_Putki
    CMP.W #999
    BCS +
    INC
    STA.L TG_Putki
+   JSR TG_TasonNumero
    CMP.W #$0000
    BNE .paluu
    LDA.L TG_OmatVarusteet
    ORA.L TG_Hidastus
    ORA.L TG_Malli
    BNE .paluu
    LDA.L TG_Putki
    JSL TG_TarkistaPutki
  .paluu:
    RTS

TG_AsetaPalkki:
    STA.L TG_PalkkiArvo
    TXA
    CMP.W #!TG_PalkinLeveys-4
    BCC +
    LDA.W #!TG_PalkinLeveys-4
+   STA.L TG_PalkkiLeveys
    RTS

TG_PiirraPalkki:
    LDA.W #!TG_PalkinLeveys                     ; ikkunan alku palkissa
    SEC
    SBC.L TG_PalkkiLeveys
    LSR
    STA.B DP_Temp12
    CLC
    ADC.L TG_PalkkiLeveys
    STA.B DP_Temp14                             ; ja loppu
    LDA.B DP_Temp12
    CLC
    ADC.L TG_PalkkiArvo
    BPL +
    LDA.W #$0000
+   CMP.W #!TG_PalkinLeveys
    BCC +
    LDA.W #!TG_PalkinLeveys-1
+   STA.B DP_Temp16                             ; merkin paikka
    LDX.W #!TGR_Palkki
    JSR TG_TyhjennaRivi
    LDX.W #(!TGR_Palkki*$40)+(!TG_PalkinSarake*2)
    LDY.W #$0000
  .laatta:
    LDA.W #!TG_Valkoinen|!TGL_Palkki
    CPY.B DP_Temp12
    BCC +
    CPY.B DP_Temp14
    BCS +
    LDA.W #!TG_Vihrea|!TGL_Ikkuna
+   CPY.B DP_Temp16
    BNE +
    AND.W #$FF00
    ORA.W #!TGL_Merkki
+   STA.L TG_Rivit,X
    INX
    INX
    INY
    CPY.W #!TG_PalkinLeveys
    BNE .laatta

    LDX.W #!TGR_Palaute
    JSR TG_TyhjennaRivi
    LDA.L TG_PalkkiTulos
    ASL
    TAX
    LDA.W .varit,X
    STA.L TG_Vari
    LDA.W .sanat,X
    LDX.W #(!TGR_Palaute*$40)+(12*2)
    JSR TG_Suoraan
    LDA.L TG_PalkkiTulos
    CMP.W #$0001
    BEQ .paluu
    LDA.L TG_PalkkiArvo                         ; montako ruutua ohi
    BMI .aikaisin
    SEC
    SBC.L TG_PalkkiLeveys
    INC
    BRA +
  .aikaisin:
    EOR.W #$FFFF
    INC
+   LDX.W #(!TGR_Palaute*$40)+(17*2)
    JSR TG_PiirraLuku
  .paluu:
    RTS
  .sanat:
    dw TG_Tekstit_early, TG_Tekstit_good, TG_Tekstit_late
  .varit:
    dw !TG_Oranssi, !TG_Vihrea, !TG_Oranssi

; === HUD ====================================================================

!TG_HUD1 = HUDTilemap_Row1Minimap-HUDTilemap
!TG_HUD2 = HUDTilemap_Row2Minimap-HUDTilemap
!TG_HUD3 = HUDTilemap_Row3Minimap-HUDTilemap

TG_TyhjennaHUD:
    LDX.W #$000A
    LDA.W #!Laatta_Tyhja
-   STA.L HUDTilemap_Row1Minimap,X
    STA.L HUDTilemap_Row2Minimap,X
    STA.L HUDTilemap_Row3Minimap,X
    DEX
    DEX
    BPL -
    LDA.W #BR_HUD_Ylarivi>>16                   ; kartan yläreunan pisteviiva
    STA.B DP_Temp14
    LDX.W #BR_HUD_Ylarivi
    LDA.W #$581A
    LDY.W #12
    JMP BR_JonotaRivi

; Pelin aikana: pohjassa olevat napit pikkukartan paikalla.
TG_HUD:
    PHB
    PHK
    PLB
    JSR TG_TyhjennaHUD
    LDA.L TG_NaytaNapit
    BEQ .paluu
    LDY.W #.loppu-.napit-6
  .nappi:
    LDX.W .napit,Y
    LDA.L TG_Napit
    AND.W .napit+2,Y
    BEQ +
    LDA.W .napit+4,Y
    ORA.W #!TG_Oranssi
    BRA ++
+   LDA.W .napit+4,Y
    ORA.W #!Pal_Himmea|$2000
++  STA.L HUDTilemap,X
    DEY
    DEY
    DEY
    DEY
    DEY
    DEY
    BPL .nappi
  .paluu:
    PLB
    RTL
  .napit:                                       ; paikka, ohjaimen bitti, laatta
    dw !TG_HUD1+0,$0020,$EB, !TG_HUD1+4,$0800,!TGL_Ylos, !TG_HUD1+8,$0040,$F7, !TG_HUD1+10,$0010,$F1
    dw !TG_HUD2+2,$0200,!TGL_Vasen, !TG_HUD2+6,$0100,!TGL_Oikea, !TG_HUD2+8,$4000,$F8, !TG_HUD2+10,$0080,$E0
    dw !TG_HUD3+0,$2000,$F2, !TG_HUD3+4,$0400,!TGL_Alas, !TG_HUD3+8,$8000,$E1
  .loppu:

; Tauolla: Select palaa listaan, ja X käynnistää mallisuorituksen.
TG_Tauko:
    PHB
    PHK
    PLB
    JSR TG_TyhjennaHUD
    LDA.W #TG_TaukoOhje>>16
    LDX.W #$000A
-   LDA.W TG_TaukoOhje,X
    STA.L HUDTilemap_Row1Minimap,X
    LDA.W TG_TaukoOhje+12,X
    STA.L HUDTilemap_Row2Minimap,X
    DEX
    DEX
    BPL -
    JSR TG_OnkoMalli
    BEQ +
    LDX.W #$000A
-   LDA.W TG_TaukoOhje+24,X
    STA.L HUDTilemap_Row3Minimap,X
    DEX
    DEX
    BPL -
+   LDA.L TG_Malli
    BNE .paluu
    LDA.W GameState
    CMP.W #$000F                                ; ei enää, jos Start on jo sulkemassa taukoa
    BNE .paluu
    LDA.B DP_Controller1New
    BIT.W #$2000
    BNE .listaan
    BIT.W #$0040
    BEQ .paluu
    JSR TG_OnkoMalli
    BEQ .paluu
    LDA.W #$0001
    STA.L TG_MalliPyynto
    LDA.W #$1000                                ; tauko sulkeutuu kuten Startista
    TSB.B DP_Controller1New
    TSB.B DP_Controller1Input
    BRA .paluu
  .listaan:
    JSR Dev_NollaaObjektit
    LDA.W #$0002
    STA.W GameState
    LDA.W #!Dev_TilaHaivytys
    STA.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
  .paluu:
    PLB
    RTL

; Palauttaa Z = 0, kun huoneella on mallisuoritus.
TG_OnkoMalli:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L $B80000+!TGT_Nauha,X
    ORA.L $B80000+!TGT_Nauha+1,X
    RTS

TG_TaukoOhje:
    dw $3CF2,$3CE4,$3CEB,$3CE4,$3CE2,$3CF3      ; SELECT
    dw !Laatta_Tyhja,$3CEB,$3CE8,$3CF2,$3CF3,!Laatta_Tyhja  ;  LIST
    dw $3CF7,!Laatta_Tyhja,$3CE3,$3CE4,$3CEC,$3CEE          ; X DEMO

TG_NaytonLoppu:
