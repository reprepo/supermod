; Vaikeutettu Draygon. Liikkeet, tykit, kunto ja vahinko ovat samat kuin tavallisena.
; - Takapuolesta roikkuu sähköjohto. Kun Samus on otteessa ja tarttuu Grapplella rikottuun tykkiin, sähkö menee Draygonista
;   johtoon: Draygon ei ota vahinkoa, johto syttyy, ja Samus menettää energiaa kaksi kertaa niin nopeasti kuin tavallisena.
; - Alkutanssi on hiljainen: huone on ensin musta ja sitten himmeä. Tykit eivät ammu, kun huone on musta.

!DR_Kappale = 5
!DR_Karjunta = $0073                    ; pomon oma ääni, kirjasto 2
!DR_Kirkkaat = 1<<5                     ; Draygon itse

; --- Johto ---
!DR_Helmia = 12                       ; johdon helmiä. V2_DR_Kulma ja V2_DR_KulmaNop vievät 2 tavua kukin helmeä kohti
!DR_JohtoX = $0026                      ; johdon juuri Draygonin keskeltä: vaakaan taaksepäin ja alas
!DR_JohtoY = $0032
!DR_JohdonPaletti = $0600               ; spritejen paletti 3. Draygonin huoneessa mikään muu ei käytä sitä
!DR_JohdonTarkeys = $2000

V2_DR_Kulma      = !V2_PomonMuisti+$00  ; helmien kulmat, 1/256 kulmayksikköä. 0 = suoraan alas, positiivinen = oikealle
V2_DR_KulmaNop   = !V2_PomonMuisti+$18  ; ja kääntymisnopeudet
V2_DR_EdellinenX = !V2_PomonMuisti+$30  ; Draygonin paikka edellisellä ruudulla
V2_DR_Sahko      = !V2_PomonMuisti+$32  ; ruutuja, jotka sähkö on kulkenut johdossa. 0 = johto on tumma

; === Kytkennät ===============================================================
org EnemyHeaders_DraygonBody+$12        ; initAI
    dw V2_DR_Init
org EnemyHeaders_DraygonBody+$18        ; mainAI
    dw V2_DR_Main
org HandleFiringWallTurret              ; LDA.W NMI_FrameCounter : AND.W #$003F
    JMP.W V2_DR_Tykit
org HurtAI_Draygon_loopSpritePalette7+$10       ; LDA.W GrappleConnectedFlags : BIT.W #$0001
    JSR.W V2_DR_Sahkoisku
    NOP #3
org Setup_DraygonsBrokenTurret+$0A      ; LDA.W PeriodicDamage : ADC.W #$0001 : STA.W PeriodicDamage
    JSR.W V2_DR_TykinSahko

; === Pomon omassa pankissa ===================================================
org !ROM_V2_DR_Oma_Alku

V2_DR_Init:
    JSL InitAI_DraygonBody
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #V2_DR_Piirto
    STA.W EnemyGraphicsDrawnHook
    JSL V2_DR_Alusta
+   RTL

V2_DR_Main:
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_DR_Ruutu
    BCS .paikallaan
+   JML MainAI_DraygonBody
  .paikallaan:                          ; sähkö kulkee johtoon: Draygon pysyy paikallaan kuten tavallisena, mutta ei ota vahinkoa
    RTL

V2_DR_Tykit:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.L V2_Pimea                      ; mustassa huoneessa ei näe, mistä tykit ampuvat
    BEQ .tavallinen
    RTS
  .tavallinen:
    LDA.W NMI_FrameCounter
    AND.W #$003F
    JMP.W HandleFiringWallTurret+$06

; Palauttaa Z = 0, jos tykin sähkö vahingoittaa Draygonia.
V2_DR_Sahkoisku:
    LDA.L BR_Vaikea
    BNE .ei
    LDA.W GrappleConnectedFlags
    BIT.W #$0001
    RTS
  .ei:
    LDA.W #$0000
    RTS

V2_DR_Piirto:
    JSL EnemyGraphicsDrawnHook_Draygon_SetBG2XYScroll
    JML V2_DR_Johto
warnpc !ROM_V2_DR_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_DR_85_Alku

V2_DR_Alusta:
    JSL V2_NollaaPomo
    LDA.W #!DR_Kirkkaat
    STA.L V2_Kirkkaat
    LDA.W #!V2_DR_Valo
    LDY.W #!V2_DR_RaivoValo
    JSL V2_ValoAlusta
    LDX.W #$001E
-   LDA.L V2_DR_JohdonVarit,X
    STA.L TargetPalettes_SpriteP3,X
    DEX
    DEX
    BPL -
    RTL

; Joka ruudulla ennen pomon omaa toimintoa. Palauttaa C = 1, jos Draygonin pitää pysyä paikallaan.
V2_DR_Ruutu:
    JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
    LDA.W Enemy_health
    BEQ .kuoli
    LDA.L V2_Vaihe
    BNE .taistelu
    LDA.W DraygonBody_function
    CMP.W #Function_DraygonBody_SwoopRight_Setup
    BEQ .alkaa
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_DR_PimeysAlku
    BNE +
    LDA.W #$0001                        ; mustan jälkeen tanssi näkyy raivon himmeässä valossa
    STA.L V2_ValoTaso
    LDA.W #!V2_DR_PimeysKesto
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!DR_Kappale
    JSL V2_Hiljenna
    BRA .paluu
+   CMP.W #$0004
    BNE .paluu
    JSR V2_DR_JohdonLaatat
  .paluu:
    CLC
    RTL
  .kuoli:
    JSL V2_PomoKuoli
    CLC
    RTL
  .alkaa:
    LDA.W #$0000
    STA.L V2_Askeleet
    STA.L V2_ValoTaso
    INC
    STA.L V2_Vaihe
    STA.L V2_Hiljaisuus                 ; musiikki alkaa seuraavalla ruudulla
    JSL V2_ValoPaalle
    LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
  .taistelu:
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .raivossa
    LDA.W Enemy_health
    CMP.W #!V2_DR_RaivoRaja
    BCS .raivossa
    LDA.W #!V2_DR_RaivonHiljaisuus
    LDY.W #!DR_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
  .raivossa:

; Samus on otteessa ja Grapple on kiinni tykissä. Alkuperäinen toiminto antaisi Draygonille vahinkoa.
V2_DR_Pistorasia:
    LDA.W GrappleConnectedFlags
    BIT.W #$0001
    BEQ .ei
    LDA.W DraygonBody_function
    CMP.W #Function_DraygonBody_GrabbedSamus_MovingToTargetPosition
    BEQ +
    CMP.W #Function_DraygonBody_GrabbedSamus_RisingSpiralMovement
    BNE .ei
+   LDA.W HackHandler
    CMP.W #SamusTimerHackHandler_GrabbedByDraygon
    BNE .irti
    LDA.L V2_DR_Sahko
    INC
    STA.L V2_DR_Sahko
    SEC
    RTL
  .irti:                                ; Samus rimpuili irti, vaikka Grapple on vielä kiinni: peli unohtaisi sen
    LDA.W #Function_DraygonBody_GrabbedSamus_FlyStraightUp
    STA.W DraygonBody_function
    STZ.W GrappleConnectedFlags
  .ei:
    LDA.W #$0000
    STA.L V2_DR_Sahko
    CLC
    RTL

; --- Sähköjohto ---------------------------------------------------------------
V2_DR_JohdonLaatat:
    PHB
    PHK
    PLB
    LDY.W #$0000
    LDX.W VRAMWriteStack
-   LDA.W #$0020
    STA.B VRAMWrite_size,X
    TYA
    ASL #4
    CLC
    ADC.W #V2_DR_Laatat
    STA.B VRAMWrite_src,X
    LDA.W #V2_DR_Laatat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W V2_DR_LaattaPaikat,Y
    AND.W #$01FF
    ASL #4
    ORA.W #$6000
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    TAX
    INY
    INY
    CPY.W #7*2
    BNE -
    STX.W VRAMWriteStack
    PLB
    RTS

; Kutsutaan joka ruudulla, kun viholliset on piirretty.
V2_DR_Johto:
    PHP
    PHB
    PHK
    PLB
    REP #$30
    LDA.W Enemy_ID
    CMP.W #EnemyHeaders_DraygonBody
    BNE .paluu
    LDA.L V2_Askeleet                   ; laatat eivät ole vielä näyttömuistissa
    BNE +
    LDA.L V2_Vaihe
    BEQ .paluu
+   JSR V2_DR_Vari
    LDA.W TimeIsFrozenFlag
    BNE +
    JSR V2_DR_Heiluta
+   JSR V2_DR_PiirraJohto
  .paluu:
    PLB
    PLP
    RTL

; Jokainen helmi kääntyy edellisen mukana pienellä viiveellä, joten liike kulkee johtoa pitkin kuin aalto.
V2_DR_Heiluta:
    LDA.W Enemy_XPosition
    TAY
    LDA.L V2_DR_EdellinenX
    STY.B DP_Temp12
    SEC
    SBC.B DP_Temp12
    PHA
    TYA
    STA.L V2_DR_EdellinenX
    PLA
    BPL +                               ; johto jää jälkeen liikkeestä. Siirtymä kuvan ulkopuolella ei saa sinkauttaa sitä
    CMP.W #-$0005
    BCS ++
    LDA.W #-$0005
    BRA ++
+   CMP.W #$0005
    BCC ++
    LDA.W #$0005
++  ASL #3
    XBA
    AND.W #$FF00
    STA.B DP_Temp14
    LDA.W NMI_FrameCounter              ; ja heiluu paikallaankin
    ASL
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    ASL #4
    CLC
    ADC.B DP_Temp14
    STA.B DP_Temp14                     ; kulma, johon juuri pyrkii
    LDX.W #$0000
  .helmi:
    LDA.B DP_Temp14
    SEC
    SBC.L V2_DR_Kulma,X
    JSR .puolet
    JSR .puolet
    JSR .puolet
    CLC
    ADC.L V2_DR_KulmaNop,X
    JSR .puolet                         ; vaimennus: ilman sitä heilahdus kasvaisi helmi helmeltä ja johto menisi kerälle
    STA.L V2_DR_KulmaNop,X
    CLC
    ADC.L V2_DR_Kulma,X
    STA.L V2_DR_Kulma,X
    STA.B DP_Temp14
    INX
    INX
    CPX.W #!DR_Helmia*2
    BNE .helmi
    RTS
  .puolet:
    CMP.W #$8000
    ROR
    RTS

V2_DR_PiirraJohto:
    LDA.W #!DR_JohtoX                   ; takapuoli on katseen vastakkaisella puolella
    TAY
    LDA.L DraygonBody_facingDirection
    BEQ +
    LDY.W #-!DR_JohtoX
+   TYA
    CLC
    ADC.W Enemy_XPosition
    SEC
    SBC.W Layer1XPosition
    STA.B DP_Temp12
    LDA.W Enemy_YPosition
    CLC
    ADC.W #!DR_JohtoY
    SEC
    SBC.W Layer1YPosition
    STA.B DP_Temp14
    STZ.B DP_Temp18                     ; paikka juuresta, 1/256 pikseliä
    STZ.B DP_Temp1A
    LDY.W #$0000
  .helmi:
    TYX
    LDA.L V2_DR_Kulma,X
    XBA
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR .kertaaVali
    CLC
    ADC.B DP_Temp18
    STA.B DP_Temp18
    TXA                                 ; pelin kosinitaulukko loppuu kesken kierroksen
    CLC
    ADC.W #$0080
    AND.W #$01FE
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR .kertaaVali
    CLC
    ADC.B DP_Temp1A
    STA.B DP_Temp1A
    LDA.W .laatat,Y
    STA.B DP_Temp20
    LDA.W #-$0004
    STA.B DP_Temp1C
    STA.B DP_Temp1E
    JSR .sprite
    INY
    INY
    CPY.W #!DR_Helmia*2
    BNE .helmi
    LDY.W #.alas                        ; pistoke osoittaa johdon pään suuntaan
    LDA.L V2_DR_Kulma+(!DR_Helmia*2)-2
    CLC
    ADC.W #$2000
    CMP.W #$4000
    BCC .pistoke
    LDY.W #.oikealle
    CMP.W #$8000
    BCC .pistoke
    LDY.W #.ylos
    CMP.W #$C000
    BCC .pistoke
    LDY.W #.vasemmalle
  .pistoke:
    LDA.W #$0004
  .osa:
    PHA
    LDA.W $0000,Y
    STA.B DP_Temp1C
    LDA.W $0002,Y
    STA.B DP_Temp1E
    LDA.W $0004,Y
    STA.B DP_Temp20
    JSR .sprite
    TYA
    CLC
    ADC.W #$0006
    TAY
    PLA
    DEC
    BNE .osa
    RTS

  .kertaaVali:                          ; helmien väli on 5 pikseliä
    STA.B DP_Temp16
    ASL #2
    CLC
    ADC.B DP_Temp16
    RTS

; 8x8-sprite kohtaan juuri + paikka + (Temp1C, Temp1E). Temp20 = laatta ja kääntö. Y säilyy.
  .sprite:
    LDA.B DP_Temp1A
    JSR .kokonaiset
    CLC
    ADC.B DP_Temp14
    ADC.B DP_Temp1E
    CMP.W #$00E0
    BCC +
    CMP.W #-$0007
    BCC .ohi
+   STA.B DP_Temp22
    LDA.B DP_Temp18
    JSR .kokonaiset
    CLC
    ADC.B DP_Temp12
    ADC.B DP_Temp1C
    CMP.W #$0100
    BCC +
    CMP.W #-$0007
    BCC .ohi
+   LDX.W OAMStack
    CPX.W #$01FC                        ; täynnä: seuraava kirjoitus alkaisi alusta ja peittäisi muita
    BCS .ohi
    STA.W OAMLow,X
    AND.W #$0100
    BEQ +
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp16)
+   SEP #$20
    LDA.B DP_Temp22
    STA.W OAMLow+1,X
    REP #$20
    LDA.B DP_Temp20
    STA.W OAMLow+2,X
    TXA
    CLC
    ADC.W #$0004
    STA.W OAMStack
  .ohi:
    RTS
  .kokonaiset:
    XBA
    AND.W #$00FF
    CMP.W #$0080
    BCC +
    ORA.W #$FF00
+   RTS

!DR_L = !DR_JohdonTarkeys|!DR_JohdonPaletti
!DR_Helmi1 = $010B                      ; Draygonin laatastossa seitsemän käyttämätöntä paikkaa
!DR_Helmi2 = $010C
!DR_Helmi3 = $011B
!DR_RunkoPysty = $0147
!DR_PiikkiPysty = $0176
!DR_RunkoVaaka = $0177
!DR_PiikkiVaaka = $017F
!DR_X = $4000
!DR_Y = $8000
  .laatat:
    !i = 0
    while !i < !DR_Helmia/3
        dw !DR_L|!DR_Helmi1, !DR_L|!DR_Helmi2, !DR_L|!DR_Helmi3
        !i #= !i+1
    endif
  .alas:
    dw -8,0,!DR_L|!DR_RunkoPysty, 0,0,!DR_L|!DR_RunkoPysty|!DR_X, -8,8,!DR_L|!DR_PiikkiPysty, 0,8,!DR_L|!DR_PiikkiPysty|!DR_X
  .ylos:
    dw -8,-8,!DR_L|!DR_RunkoPysty|!DR_Y, 0,-8,!DR_L|!DR_RunkoPysty|!DR_X|!DR_Y
    dw -8,-16,!DR_L|!DR_PiikkiPysty|!DR_Y, 0,-16,!DR_L|!DR_PiikkiPysty|!DR_X|!DR_Y
  .oikealle:
    dw 0,-8,!DR_L|!DR_RunkoVaaka, 0,0,!DR_L|!DR_RunkoVaaka|!DR_Y, 8,-8,!DR_L|!DR_PiikkiVaaka, 8,0,!DR_L|!DR_PiikkiVaaka|!DR_Y
  .vasemmalle:
    dw -8,-8,!DR_L|!DR_RunkoVaaka|!DR_X, -8,0,!DR_L|!DR_RunkoVaaka|!DR_X|!DR_Y
    dw -16,-8,!DR_L|!DR_PiikkiVaaka|!DR_X, -16,0,!DR_L|!DR_PiikkiVaaka|!DR_X|!DR_Y

V2_DR_LaattaPaikat:
    dw !DR_Helmi1, !DR_Helmi2, !DR_Helmi3, !DR_RunkoPysty, !DR_PiikkiPysty, !DR_RunkoVaaka, !DR_PiikkiVaaka

; Tumma johto, tai sähkön aikana valo, joka juoksee johtoa pitkin.
V2_DR_Vari:
    LDY.W #V2_DR_JohdonVarit
    LDA.L V2_DR_Sahko
    BEQ .kopioi
    LDY.W #V2_DR_JohdonVarit_valo1
    AND.W #$0006
    BEQ .kopioi
    LDY.W #V2_DR_JohdonVarit_valo2
    CMP.W #$0004
    BCC .kopioi
    LDY.W #V2_DR_JohdonVarit_valo3
  .kopioi:
    LDX.W #$0000
-   LDA.W $0000,Y
    STA.L Palettes_SpriteP3,X
    INY
    INY
    INX
    INX
    CPX.W #$0020
    BNE -
    RTS

; 1-3, 4-6 ja 7-9: helmien reuna, pinta ja kiilto. 10-12: pistokkeen runko. 13-14: piikit.
V2_DR_JohdonVarit:
    dw $3800, $1CE7,$2529,$4210, $1CE7,$2529,$4210, $1CE7,$2529,$4210, $1CE7,$318C,$4A52, $5294,$39CE, $0000
  .valo1:
    dw $3800, $02DF,$53FF,$7FFF, $0196,$02DF,$2BFF, $0110,$0A1C,$02DF, $02DF,$53FF,$7FFF, $7FFF,$53FF, $0000
  .valo2:
    dw $3800, $0110,$0A1C,$02DF, $02DF,$53FF,$7FFF, $0196,$02DF,$2BFF, $0196,$02DF,$2BFF, $53FF,$02DF, $0000
  .valo3:
    dw $3800, $0196,$02DF,$2BFF, $0110,$0A1C,$02DF, $02DF,$53FF,$7FFF, $02DF,$53FF,$7FFF, $7FFF,$53FF, $0000

V2_DR_Laatat:
    db $3C,$00,$42,$3C,$B1,$7E,$A1,$7E,$81,$7E,$81,$7E,$42,$3C,$3C,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    db $00,$00,$3C,$00,$4E,$30,$5E,$20,$7E,$00,$7E,$00,$3C,$00,$00,$00,$3C,$00,$7E,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$7E,$00,$3C,$00
    db $3C,$3C,$42,$42,$B1,$81,$A1,$81,$81,$81,$81,$81,$42,$42,$3C,$3C,$3C,$00,$42,$3C,$81,$7E,$81,$7E,$81,$7E,$81,$7E,$42,$3C,$3C,$00
    db $00,$03,$03,$1F,$1E,$3E,$1C,$3C,$1F,$3F,$1F,$3F,$0F,$3F,$00,$1F,$00,$03,$00,$1F,$01,$3F,$03,$3F,$00,$3F,$00,$3F,$00,$3F,$00,$1F
    db $0A,$04,$0A,$04,$0A,$04,$0A,$04,$0A,$04,$0C,$00,$00,$00,$00,$00,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0C,$0C,$00,$00,$00,$00
    db $00,$00,$00,$00,$00,$3E,$3E,$7F,$36,$F7,$72,$F3,$7A,$FB,$FE,$FF,$00,$00,$00,$00,$00,$3E,$00,$7F,$08,$FF,$0C,$FF,$04,$FF,$00,$FF
    db $00,$00,$00,$00,$00,$00,$FC,$00,$02,$FC,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FC,$FC,$FE,$FE,$FC,$FC,$00,$00,$00,$00
warnpc !ROM_V2_DR_85_Loppu+1

; === Tykin sähkö =============================================================
org !ROM_V2_DR_84_Alku

; Samuksen vahinko, kun Grapple on kiinni rikotussa tykissä. Kutsun jälkeen tuleva ADC.W #$0001 : STA.W PeriodicDamage säilyy.
V2_DR_TykinSahko:
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #$0001
+   ADC.W PeriodicDamage
    CLC
    RTS
warnpc !ROM_V2_DR_84_Loppu+1
