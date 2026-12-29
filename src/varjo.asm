; Varjo-Samus: piirto. Välihuoneiden vilahdukset ja Varjo-Samuksen taistelu käyttävät samoja rutiineja.
;
; Käyttö huoneen omassa koodissa. Kaikki kutsutaan JSL:llä, A, X ja Y ovat 16-bittisiä, eikä mikään niistä säily:
;   Varjo_Alusta      huoneen setup-ASM:ssä: nollaa muuttujat ja lataa varjon paletin
;   Varjo_AsetaAsento A = asento (sama numero kuin Samuksen Pose). Aloittaa asennon alusta, jos se vaihtui
;   Varjo_Animoi      joka ruudulla: asennon seuraava kuva pelin omassa tahdissa
;   Varjo_Piirra      joka ruudulla huoneen main-ASM:ssä. Ei tee mitään, kun Varjo_Nakyy on 0
;
; Laatat ovat videomuistissa $7000-$71FF ja paletti on spritejen paletti 1. Molemmat ovat vihollisten aluetta: varjoa ei voi käyttää
; huoneessa, jossa on vihollisia. Laatat siirretään (enintään 1 kt) vain, kun kuva vaihtuu.

Varjo_Nakyy      = $7FFA02      ; 0 = ei näy, 1 = näkyy
Varjo_X          = $7FFA04      ; paikka huoneessa pikseleinä, sama piste kuin SamusXPosition ja SamusYPosition
Varjo_Y          = $7FFA06
Varjo_Asento     = $7FFA08
Varjo_Ruutu      = $7FFA0A      ; asennon kuva, sama kuin SamusAnimationFrame
Varjo_Peili      = $7FFA0C      ; 1 = Samuksen peilikuva: asento ja kuva tulevat Samukselta. Ei tarvitse omia laattoja
                                ; 2 = oma asento peilattuna, esimerkiksi kuva, joka laahaa Samuksen perässä
Varjo_Ajastin    = $7FFA0E      ; ruutuja seuraavaan kuvaan
Varjo_KuvaAsento = $7FFA10      ; videomuistissa oleva kuva
Varjo_KuvaRuutu  = $7FFA12
Varjo_Vilkku     = $7FFA14      ; 1 = valkoinen: osuma tai varoitus
Varjo_Laskuri    = $7FFA16      ; NMI_FrameCounter edellisessä piirrossa. Tauko kirjoittaa laattojen päälle
Varjo_Maareet    = $7FFA18      ; laatat ja paletti spriten määreinä. Training Groundsin haamulla on oma paletti (tg/haamu.asm)
!Varjo_AmmusPaletti = $0A00
!Varjo_PiirtoKoko = $16

!Varjo_Laatat    = $7000        ; VRAM
!Varjo_Laatta    = $0100        ; sama spriten numerona
!Varjo_Paletti   = $0200        ; paletti 1 spriten määreissä

org !ROM_Varjo_81_Alku

Varjo_Alusta:
    LDX.W #!Varjo_PiirtoKoko-2
    LDA.W #$0000
-   STA.L Varjo_Nakyy,X
    DEX
    DEX
    BPL -
    DEC
    STA.L Varjo_KuvaAsento
    LDA.W #!Varjo_Paletti|!Varjo_Laatta
    STA.L Varjo_Maareet
    LDX.W #$001E
-   LDA.L .varit,X
    STA.L Palettes_SpriteP1,X
    STA.L TargetPalettes_SpriteP1,X
    DEX
    DEX
    BPL -
    RTL
  .varit:                               ; omat värit: tumma puku, punainen visiiri
    dw $0000,$1442,$4509,$0C21,$109F,$24A5,$598E,$494B
    dw $3908,$3068,$38C7,$2464,$30A6,$0C21,$2026,$1003

Varjo_AsetaAsento:
    CMP.L Varjo_Asento
    BNE +
    RTL
+   STA.L Varjo_Asento
    LDA.W #$0000
    STA.L Varjo_Ruutu
    BRA Varjo_LueViive

Varjo_Animoi:
    LDA.L Varjo_Ajastin
    DEC
    STA.L Varjo_Ajastin
    BEQ +
    BPL Varjo_LueViive_paluu
+   LDA.L Varjo_Ruutu
    INC
    STA.L Varjo_Ruutu
; Ajastin asennon ja kuvan mukaan pelin omasta taulukosta. Tavut $F0- ovat käskyjä: $FF = alusta, $FE n = n kuvaa taaksepäin.
; Muut vaihtaisivat Samuksen asentoa: varjo jää viimeiseen kuvaan.
Varjo_LueViive:
    PHB
    PEA.W $9191
    PLB
    PLB
    LDA.L Varjo_Asento
    ASL
    TAX
    LDA.W AnimationDelayTable,X
    STA.B DP_Temp12
  .lue:
    LDA.L Varjo_Ruutu
    TAY
    LDA.B (DP_Temp12),Y
    AND.W #$00FF
    CMP.W #$00F0
    BCC .aseta
    CMP.W #$00FF
    BEQ .alkuun
    CMP.W #$00FE
    BEQ .taakse
    CMP.W #$00F6                        ; seisominen: Samus jatkaisi huohotukseen, jos energiaa on vähän
    BEQ .alkuun
    TYA
    BEQ .odota
    DEC
    STA.L Varjo_Ruutu
  .odota:
    LDA.W #$0010
    BRA .aseta
  .taakse:
    INY
    LDA.B (DP_Temp12),Y
    AND.W #$00FF
    STA.B DP_Temp14
    DEY
    TYA
    SEC
    SBC.B DP_Temp14
    BPL +
  .alkuun:
    LDA.W #$0000
+   STA.L Varjo_Ruutu
    BRA .lue
  .aseta:
    STA.L Varjo_Ajastin
    PLB
  .paluu:
    RTL

; DP_Temp12 = ruudun y, 14 = ruudun x, 18 = laskuri, 1C = peilaus, 1E = laatat ja paletti
Varjo_Piirra:
    LDA.L Varjo_Nakyy
    BNE +
    RTL
+   PHB
    PEA.W $9292
    PLB
    PLB
    LDA.L Varjo_Peili
    STA.B DP_Temp1C
    CMP.W #$0001
    BNE .oma
    LDA.W Pose
    STA.L Varjo_Asento
    LDA.W SamusAnimationFrame
    STA.L Varjo_Ruutu
    LDA.W #!Varjo_Paletti
    BRA +
  .oma:
    LDA.L Varjo_Maareet
+   STA.B DP_Temp1E
    LDA.L Varjo_Vilkku
    BEQ +
    LDA.B DP_Temp1E
    EOR.W #!Varjo_Paletti               ; paletti 0
    STA.B DP_Temp1E
+   LDA.L Varjo_Laskuri
    INC
    CMP.W NMI_FrameCounter
    BEQ +
    LDA.W #$FFFF                        ; piirto oli välillä poissa: laatat siirretään uudestaan
    STA.L Varjo_KuvaAsento
+   LDA.W NMI_FrameCounter
    STA.L Varjo_Laskuri
    LDA.L Varjo_X
    SEC
    SBC.W Layer1XPosition
    STA.B DP_Temp14
    CLC
    ADC.W #$0030
    CMP.W #$0160
    BCS .ulkona
    LDA.L Varjo_Y
    SEC
    SBC.W Layer1YPosition
    STA.B DP_Temp12
    JSR Varjo_KuvanKorkeus
    CLC
    ADC.B DP_Temp12
    STA.B DP_Temp12
    CLC
    ADC.W #$0030
    CMP.W #$0140
    BCS .ulkona
    LDA.L Varjo_Asento
    ASL
    TAX
    LDA.L SamusSpritemapTableIndices_TopHalf,X
    CLC
    ADC.L Varjo_Ruutu
    JSR Varjo_Sprite
    JSR Varjo_OnkoAlaosaa
    BCC +
    LDA.L Varjo_Asento
    ASL
    TAX
    LDA.L SamusSpritemapTableIndices_BottomHalf,X
    CLC
    ADC.L Varjo_Ruutu
    JSR Varjo_Sprite
+   LDA.L Varjo_Peili
    CMP.W #$0001
    BEQ .ulkona                         ; peilikuvan laatat ovat Samuksen
    JSR Varjo_SiirraLaatat
  .ulkona:
    PLB
    RTL

; Palauttaa A = spritekuvan siirto pystysuunnassa asennon paikasta. Samat säännöt kuin pelissä: Calculate_SamusSpritemapPosition.
; Ei lueta SamusSpritemapYPositionia edes peilikuvassa (Varjo_Peili == 1): pelin omassa laskeutumisrutiinissa ($A4-$A7) on
; 16-bittinen latausbugi ilman AND #$00FF -maskia, ja haavoittumattomuusvilkun pimeillä ruuduilla arvo jää päivittämättä.
Varjo_KuvanKorkeus:
    LDA.L Varjo_Asento
    BEQ .kameraan
    CMP.W #$009B
    BEQ .kameraan
    SEC
    SBC.W #$00A4                        ; $A4-$A7: laskeutuminen
    CMP.W #$0004
    BCS +
    ASL #2
    ADC.L Varjo_Ruutu
    TAX
    LDA.L CalculateSamusSpritemapPosition_Standing_data,X
    BRA .ylos
+   LDA.L Varjo_Asento
    SBC.W #$0035                        ; $35-$40: kyykky, nousu ja pallo
    CMP.W #$000C
    BCS .tavallinen
    ASL
    ADC.L Varjo_Ruutu
    TAX
    LDA.L CalculateSamusSpritemapPosition_TransitionPoses_data,X
    BRA .etumerkki
  .kameraan:
    LDA.L Varjo_Ruutu
    CMP.W #$0002
    BCC .tavallinen
    LDA.W #$FFFF
    RTS
  .tavallinen:
    LDA.L Varjo_Asento
    ASL #3
    TAX
    LDA.L PoseDefinitions_YOffset,X
  .ylos:
    JSR .etumerkki
    EOR.W #$FFFF
    INC
    RTS
  .etumerkki:
    AND.W #$00FF
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   RTS

; C = 1, jos asennon alaosa on oma spritensä. Samat säännöt kuin pelissä: Draw_Samus_pointers.
Varjo_OnkoAlaosaa:
    LDA.L Varjo_Asento
    CMP.W #$00CB                        ; pystysyöksy (shinespark): ei alaosaa
    BEQ .ei
    CMP.W #$00CC
    BEQ .ei
    ASL #3
    TAX
    LDA.L PoseDefinitions_movementType,X
    AND.W #$00FF
    ASL
    TAX
    LDA.L .ylin,X
    STA.B DP_Temp16
    LDA.L .alin,X
    BMI .asento
    STA.B DP_Temp1A
    LDA.L Varjo_Ruutu
    CMP.B DP_Temp1A
    BCC .on
    CMP.B DP_Temp16
    BCC .ei
  .on:
    SEC
    RTS
  .ei:
    CLC
    RTS
  .asento:                              ; kierrehypyn ja muodonmuutoksen poikkeukset
    LDX.W #.poikkeukset_loppu-.poikkeukset-2
    LDA.L Varjo_Asento
-   CMP.L .poikkeukset,X
    BEQ .on
    DEX
    DEX
    BPL -
    CMP.W #$00F1                        ; kyykyn ja nousun suunnatut asennot
    BCS .on
    LDA.B DP_Temp16
    BEQ .ei
    LDA.L Varjo_Ruutu
    BEQ .on
    CMP.B DP_Temp16
    BCC .ei
    BRA .on
  .poikkeukset:
    dw $0081,$0082,$001B,$001C,$0035,$0036,$003B,$003C
  .poikkeukset_loppu:
; Liikelajin kuvat, joissa alaosaa ei ole: alin <= kuva < ylin. $FFFF = katso ensin asento
  .alin:
    dw $00FF,$00FF,$00FF,$FFFF,$0000,$00FF,$00FF,$0000,$0000,$0000,$00FF,$00FF,$00FF,$00FF
    dw $00FF,$FFFF,$00FF,$0000,$0000,$0000,$0003,$00FF,$00FF,$00FF,$00FF,$0002,$00FF,$00FF
  .ylin:
    dw $00FF,$00FF,$00FF,$000B,$00FF,$00FF,$00FF,$00FF,$00FF,$00FF,$00FF,$00FF,$00FF,$00FF
    dw $00FF,$0000,$00FF,$00FF,$00FF,$00FF,$000D,$00FF,$00FF,$00FF,$00FF,$0009,$00FF,$00FF

; A = spritekuvan numero. Ruudun ylä- tai alapuolelle jäävät spritet jätetään pois.
Varjo_Sprite:
    ASL
    TAX
    LDY.W SamusSpritemapTable,X
    BNE .osoite
    RTS
  .osoite:
    LDA.B DP_Temp1C
    BNE .oma
    LDA.B DP_Temp12
    CMP.W #$00E0
    BCS .oma
    LDA.B DP_Temp1E
    STA.B DP_Temp16
    JSL AddSpritemapToOAM
    STZ.B DP_Temp1C
    RTS
  .oma:
    LDA.W $0000,Y
    BNE +
    RTS
+   STA.B DP_Temp18
    INY
    INY
    LDX.W OAMStack
  .silmukka:
    CPX.W #$01FC
    BCC +
    STX.W OAMStack                      ; OAM on täynnä
    RTS
+
    LDA.W $0002,Y                       ; y on etumerkillinen tavu
    AND.W #$00FF
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   CLC
    ADC.B DP_Temp12
    CMP.W #$00E0
    BCC +
    CMP.W #$FFF1
    BCC .seuraava
+   STA.B DP_Temp1A
    LDA.W $0000,Y                       ; x: 9 bittiä, ylin bitti = 16x16
    PHA
    LDA.B DP_Temp1C
    BEQ .suora
    PLA
    BMI .iso
    EOR.W #$FFFF                        ; -x - 8
    CLC
    ADC.W #$FFF9
    BRA +
  .iso:
    EOR.W #$FFFF                        ; -x - 16
    CLC
    ADC.W #$FFF1
    BRA +
  .suora:
    PLA
+   CLC
    ADC.B DP_Temp14
    STA.W OAMLow,X
    AND.W #$0100
    STA.B DP_Temp20
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.W $0000,Y
    BPL +
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_sizeBit,X
    STA.B (DP_Temp16)
+   LDA.B DP_Temp20
    BEQ +
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp16)
+   LDA.B DP_Temp1A
    STA.W OAMLow+1,X
    LDA.W $0003,Y
    AND.W #$F1FF
    ORA.B DP_Temp1E
    STA.B DP_Temp20
    LDA.B DP_Temp1C
    BEQ +
    LDA.W #$4000
+   EOR.B DP_Temp20
    STA.W OAMLow+2,X
    INX #4
  .seuraava:
    TYA
    CLC
    ADC.W #$0005
    TAY
    DEC.B DP_Temp18
    BEQ .valmis
    JMP .silmukka
  .valmis:
    STX.W OAMStack
    RTS

Varjo_SiirraLaatat:
    LDA.L Varjo_Asento
    CMP.L Varjo_KuvaAsento
    BNE .vaihtui
    LDA.L Varjo_Ruutu
    CMP.L Varjo_KuvaRuutu
    BNE .vaihtui
    RTS
  .vaihtui:
    LDA.L Varjo_Asento
    STA.L Varjo_KuvaAsento
    ASL
    TAX
    LDA.L Varjo_Ruutu
    STA.L Varjo_KuvaRuutu
    ASL #2
    CLC
    ADC.W SamusTilesAnimation_AnimationDefinitionPointers,X
    TAX
    PHX
    JSR .maaritys
    CLC
    ADC.W SamusTopHalfTilesAnimation_TilesDefinitionPointers,X
    JSR .vram
    JSR Varjo_Siirto
    PLX
    INX
    INX
    LDA.W $0000,X
    AND.W #$00FF
    CMP.W #$00FF
    BEQ .valmis                         ; ei alaosaa
    JSR .maaritys
    CLC
    ADC.W SamusBottomHalfTilesAnimation_TilesDefinitionPointers,X
    JSR .vram
    PHA
    TXA
    CLC
    ADC.W #$0080
    TAX
    PLA
    JSR Varjo_Siirto
  .valmis:
    RTS
  .vram:                                ; X = kohde videomuistissa Varjo_Maareet-laatan mukaan ($0100 -> $7000, $01C0 -> $7C00)
    PHA
    LDA.L Varjo_Maareet
    AND.W #$01FF
    ASL #4
    CLC
    ADC.W #$6000
    TAX
    PLA
    RTS
  .maaritys:                            ; X = kuvan määritys: taulu ja kohta. Palauttaa X = taulu * 2, A = kohta * 7
    LDA.W $0000,X
    PHA
    XBA
    AND.W #$00FF
    STA.B DP_Temp12
    ASL #3
    SEC
    SBC.B DP_Temp12
    STA.B DP_Temp12
    PLA
    AND.W #$00FF
    ASL
    TAX
    LDA.B DP_Temp12
    RTS

; A = siirron määritys pankissa $92: osoite, pankki, ylärivin ja alarivin koko. X = kohde videomuistissa
Varjo_Siirto:
    STA.B DP_Temp12
    STX.B DP_Temp14
    LDX.W VRAMWriteStack
    LDA.B (DP_Temp12)
    STA.B VRAMWrite_src,X
    STA.B DP_Temp16
    LDY.W #$0002
    LDA.B (DP_Temp12),Y
    STA.B VRAMWrite_src+2,X
    AND.W #$00FF
    STA.B DP_Temp18
    INY
    LDA.B (DP_Temp12),Y
    STA.B VRAMWrite_size,X
    CLC
    ADC.B DP_Temp16
    STA.B VRAMWrite_src+7,X
    LDA.B DP_Temp14
    STA.B VRAMWrite_dest,X
    LDY.W #$0005
    LDA.B (DP_Temp12),Y
    BEQ .yksi
    STA.B VRAMWrite_size+7,X
    LDA.B DP_Temp18
    STA.B VRAMWrite_src+2+7,X
    LDA.B DP_Temp14
    CLC
    ADC.W #$0100
    STA.B VRAMWrite_dest+7,X
    TXA
    CLC
    ADC.W #14
    STA.W VRAMWriteStack
    RTS
  .yksi:
    TXA
    CLC
    ADC.W #7
    STA.W VRAMWriteStack
    RTS
Varjo_81Loppu:                          ; tästä jatkaa varjo/puku.asm

incsrc "varjo/vahinko.asm"
incsrc "varjo/laukaukset.asm"           ; jatkaa pankkia $A2
incsrc "varjo/taistelu.asm"
incsrc "varjo/puku.asm"
