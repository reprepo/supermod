; Vaikeutettu Draygon. Liikkeet, tykit, kunto ja vahinko ovat samat kuin tavallisena.
; - Takapuolesta roikkuu sähköjohto, joka ylettyy aina lattiaan. Kun Samus on otteessa ja tarttuu Grapplella rikottuun tykkiin, sähkö menee Draygonista
;   johtoon: Draygon ei ota vahinkoa, johto syttyy, ja Samus menettää energiaa kuusi kertaa niin nopeasti kuin tavallisena.
; - Alkutanssi on hiljainen: huone on ensin musta ja sitten himmeä. Tykit eivät ammu, kun huone on musta.

!DR_Kappale = 5
!DR_Karjunta = $0073                    ; pomon oma ääni, kirjasto 2
!DR_Kirkkaat = 1<<5                     ; Draygon itse

; --- Johto ---
!DR_Paloja = 36                         ; johdossa on 16 pikselin paloja niin paljon, että se ylettyy lattiaan Draygonin ylimmästäkin kohdasta
!DR_JohtoX = $0026                      ; johdon juuri Draygonin keskeltä: vaakaan taaksepäin ja alas
!DR_JohtoY = $0032
!DR_LattiaY = $01CC                     ; lattialla makaavan johdon keskikohta
!DR_RomuY = $0180                      ; tämän alapuolella johto piirretään etualan putkien ja romun eteen
!DR_L = $2600                           ; spritejen paletti 3 ja tärkeys 2. Draygonin huoneessa mikään muu ei käytä palettia 3
!DR_LL = !DR_L|$1000                   ; sama tärkeydellä 3
!DR_X = $4000
!DR_Y = $8000

!DR_Pala0 = $01E8                       ; neljä 2x2 laatan kuvaa: 0, 30, 60 ja 90 astetta
!DR_RunkoPysty = $0147                  ; ja neljä käyttämätöntä yksittäistä paikkaa pistokkeelle
!DR_PiikkiPysty = $010B
!DR_RunkoVaaka = $010C
!DR_PiikkiVaaka = $011B

; Vihollispaikkojen 8-31 lisämuisti: Draygonin huoneessa on enintään kahdeksan vihollista
V2_DR_Kulma      = $7E7A00              ; palojen kulmat, 1/256 kulmayksikköä. 0 = suoraan alas, positiivinen = oikealle
V2_DR_PalaX      = $7E7A80              ; palojen alapäiden paikat huoneessa. Lattialla oleva pala jää paikalleen, kunnes johto vetää sitä
V2_DR_EdellinenX = $7E7B00              ; Draygonin paikka edellisellä ruudulla
V2_DR_Sahko      = $7E7B02              ; ruutuja, jotka sähkö on kulkenut johdossa. 0 = johto on tumma
V2_DR_Laskuri    = $7E7B04              ; NMI_FrameCounter edellisellä ruudulla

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
    LDX.W #$0106
    LDA.W #$0000
-   STA.L V2_DR_Kulma-2,X
    DEX
    DEX
    BNE -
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
    JSR V2_DR_Vaahto
    LDA.L V2_DR_Laskuri
    TAX
    LDA.W NMI_FrameCounter
    STA.L V2_DR_Laskuri
    STX.B DP_Temp12
    SEC
    SBC.B DP_Temp12
    CMP.W #$0010
    BCC +
    JSR V2_DR_JohdonLaatat              ; huoneeseen tultiin tai tauko päättyi: tauko lataa huoneen omat laatat takaisin
+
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
+
  .paluu:
    CLC
    RTL
  .kuoli:
    JSL V2_PomoKuoli
    JSR V2_DR_PienetPois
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
    JSR V2_DR_PienetEsiin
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

; --- Ragen pienet Draygonit ---------------------------------------------------
V2_DR_PienetEsiin:
    PHB
    PHK
    PLB
    LDX.W #.paikat
-   PHX
    JSL SpawnEnemy
    PLA
    CLC
    ADC.W #$0010
    TAX
    CPX.W #.paikat+$40
    BNE -
    PLB
    RTS
  .paikat:                              ; x, y, käskylista, ominaisuudet (liikkuu kuvan ulkopuolellakin), numero
    dw V2_DR_Pieni,$FFF0,$00A0,V2_DR_PieniOikealle,$2800,$0000,$0000,$0000
    dw V2_DR_Pieni,$0210,$00A0,V2_DR_PieniVasemmalle,$2800,$0000,$0001,$0000
    dw V2_DR_Pieni,$FFF0,$0140,V2_DR_PieniOikealle,$2800,$0000,$0002,$0000
    dw V2_DR_Pieni,$0210,$0140,V2_DR_PieniVasemmalle,$2800,$0000,$0003,$0000

; Draygon kuoli: pienet Draygonit räjähtävät ja niiden ammukset katoavat. Pudotuksia ei tule.
V2_DR_PienetPois:
    LDX.W #$0000
  .vihollinen:
    LDA.W Enemy_ID,X
    CMP.W #V2_DR_Pieni
    BNE +
    LDA.W Enemy_XPosition,X
    STA.B DP_Temp12
    LDA.W Enemy_YPosition,X
    STA.B DP_Temp14
    LDA.W #$0003
    STA.B DP_Temp16
    STZ.B DP_Temp18
    STZ.W Enemy_ID,X
    PHX
    JSL Create_Sprite_Object
    PLX
+   TXA
    CLC
    ADC.W #$0040
    TAX
    CPX.W #$0800
    BNE .vihollinen
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    CMP.W #V2_DR_PienenAmmus
    BNE +
    STZ.W EnemyProjectile_ID,X
+   DEX
    DEX
    BPL -
    RTS

; --- Sähköjohto ---------------------------------------------------------------
; Suun vaahdon neljä viimeistä kuvaa ovat johdon laattojen paikalla: vaahto katoaa ennen niitä.
V2_DR_Vaahto:
    LDX.W #$003E
-   LDA.L SpriteObjects_InstListPointers,X
    CMP.W #InstList_SpriteObject_3D_DraygonFoamingAtTheMouth+$0C
    BNE +
    LDA.L SpriteObjects_InstructionsTimers,X
    CMP.W #$0001
    BNE +
    LDA.W #$0000
    STA.L SpriteObjects_InstListPointers,X
+   DEX
    DEX
    BPL -
    RTS

V2_DR_JohdonLaatat:
    PHB
    PHK
    PLB
    LDY.W #$0000
    LDX.W VRAMWriteStack
-   LDA.W .siirrot,Y
    STA.B VRAMWrite_size,X
    LDA.W .siirrot+2,Y
    STA.B VRAMWrite_src,X
    LDA.W #V2_DR_Laatat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W .siirrot+4,Y
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    TAX
    TYA
    CLC
    ADC.W #$0006
    TAY
    CPY.W #6*6
    BNE -
    STX.W VRAMWriteStack
    PLB
    RTS
  .siirrot:
    dw $0100,V2_DR_Laatat,$6000|(!DR_Pala0<<4), $0100,V2_DR_Laatat+$0100,$6000|((!DR_Pala0+$10)<<4)
    dw $0020,V2_DR_Laatat+$0200,$6000|(!DR_RunkoPysty<<4), $0020,V2_DR_Laatat+$0220,$6000|(!DR_PiikkiPysty<<4)
    dw $0020,V2_DR_Laatat+$0240,$6000|(!DR_RunkoVaaka<<4), $0020,V2_DR_Laatat+$0260,$6000|(!DR_PiikkiVaaka<<4)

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
    LDA.L V2_DR_Laskuri                 ; laatat eivät ole vielä näyttömuistissa
    BEQ .paluu
    JSR V2_DR_Vari
    JSR V2_DR_PiirraJohto
  .paluu:
    PLB
    PLP
    RTL

; Johto on ketju paloja. Riippuvat palat kääntyvät kukin edellisen mukana pienellä viiveellä, joten liike kulkee johtoa pitkin kuin
; aalto. Kun johto ylettyy lattiaan, loput palat makaavat siinä, ja kukin liikkuu vasta, kun edellinen vetää sitä.
!DR_KetjuX = DP_Temp12                  ; 1/16 pikseliä, siirretty 256 pikseliä, jotta luku pysyy positiivisena
!DR_KetjuY = DP_Temp14
!DR_AlkuX = DP_Temp18                   ; palan yläpää ja alapää huoneessa
!DR_AlkuY = DP_Temp1A
!DR_LoppuX = DP_Temp1C
!DR_LoppuY = DP_Temp1E
!DR_Kuva = DP_Temp20
!DR_Kohde = DP_Temp24                   ; kulma, johon seuraava pala pyrkii
!DR_Viimeinen = DP_Temp26
!DR_Numero = DP_Temp2A
!DR_Pysahdys = DP_Temp2C

V2_DR_PiirraJohto:
    LDA.W TimeIsFrozenFlag
    STA.B !DR_Pysahdys
    JSR .juurenKulma
    LDA.W #!DR_JohtoX                   ; takapuoli on katseen vastakkaisella puolella
    TAY
    LDA.L DraygonBody_facingDirection
    BEQ +
    LDY.W #-!DR_JohtoX
+   TYA
    CLC
    ADC.W Enemy_XPosition
    STA.B !DR_AlkuX
    CLC
    ADC.W #$0100
    ASL #4
    STA.B !DR_KetjuX
    LDA.W Enemy_YPosition
    CLC
    ADC.W #!DR_JohtoY
    STA.B !DR_AlkuY
    CLC
    ADC.W #$0100
    ASL #4
    STA.B !DR_KetjuY
    LDX.W #$0000
  .riippuva:
    STX.B !DR_Numero
    LDA.B !DR_Pysahdys
    BNE +
    LDA.B !DR_Kohde
    SEC
    SBC.L V2_DR_Kulma,X
    CMP.W #$8000
    ROR
    CMP.W #$8000
    ROR
    CLC
    ADC.L V2_DR_Kulma,X
    STA.L V2_DR_Kulma,X
+   LDA.L V2_DR_Kulma,X
    STA.B !DR_Kohde
    XBA
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X  ; 16 * sini 1/16 pikselin tarkkuudella
    CLC
    ADC.B !DR_KetjuX
    STA.B !DR_KetjuX
    LSR #4
    SEC
    SBC.W #$0100
    STA.B !DR_LoppuX
    TXA                                 ; kosini sinitaulukosta: pelin kosinitaulukko loppuu kesken kierroksen
    CLC
    ADC.W #$0080
    AND.W #$01FE
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    CLC
    ADC.B !DR_KetjuY
    STA.B !DR_KetjuY
    LSR #4
    SEC
    SBC.W #$0100
    STA.B !DR_LoppuY
    BMI +
    CMP.W #!DR_LattiaY
    BCS .osuuLattiaan
+   LDX.B !DR_Numero
    LDA.B !DR_LoppuX
    STA.L V2_DR_PalaX,X
    JSR .kulmanKuva
    JSR .pala
    LDA.B !DR_LoppuX
    STA.B !DR_AlkuX
    LDA.B !DR_LoppuY
    STA.B !DR_AlkuY
    LDX.B !DR_Numero
    INX
    INX
    CPX.W #!DR_Paloja*2
    BNE .riippuva
    LDY.W #.alas
    BRL .pistoke

  .osuuLattiaan:                        ; tämä pala on vinossa ilman ja lattian välissä
    LDA.W #!DR_LattiaY
    STA.B !DR_LoppuY
    SEC
    SBC.B !DR_AlkuY
    BPL +
    LDA.W #$0000
+   CMP.W #$0010
    BCC +
    LDA.W #$0010
+   ASL
    TAY
    LDX.B !DR_Numero
    LDA.W .vinonKuva,Y
    STA.B !DR_Kuva
    LDA.L V2_DR_PalaX,X
    SEC
    SBC.B !DR_AlkuX
    BMI +
    LDA.B !DR_AlkuX
    CLC
    ADC.W .vinonLeveys,Y
    BRA ++
+   LDA.B !DR_Kuva
    ORA.W #!DR_X
    STA.B !DR_Kuva
    LDA.B !DR_AlkuX
    SEC
    SBC.W .vinonLeveys,Y
++  STA.B !DR_LoppuX
    STA.L V2_DR_PalaX,X
    JSR .pala
    LDA.W #!DR_LattiaY
    STA.B !DR_AlkuY
    LDA.W #$7FFF
    STA.B !DR_Viimeinen
    LDY.W #.oikealle
    LDX.B !DR_Numero
    BRA .seuraava
  .lattialla:
    STX.B !DR_Numero
    LDY.W #.oikealle
    LDA.L V2_DR_PalaX,X
    SEC
    SBC.B !DR_AlkuX
    BMI .vasemmalla
    CMP.W #$0011
    BCC +
    LDA.W #$0010
+   PHA
    LDA.W #!DR_LL|(!DR_Pala0+6)
    BRA .vedetty
  .vasemmalla:
    LDY.W #.vasemmalle
    CMP.W #-$0010
    BCS +
    LDA.W #-$0010
+   PHA
    LDA.W #!DR_LL|(!DR_Pala0+6)|!DR_X
  .vedetty:
    STA.B !DR_Kuva
    PLA
    CLC
    ADC.B !DR_AlkuX
    STA.B !DR_LoppuX
    STA.L V2_DR_PalaX,X
    CLC
    ADC.B !DR_AlkuX
    SEC
    SBC.B !DR_Viimeinen                 ; kasassa olevista paloista piirretään vain ne, jotka näkyvät erikseen
    CLC
    ADC.W #$0008
    CMP.W #$0011
    BCC .seuraava
    LDA.B !DR_LoppuX
    CLC
    ADC.B !DR_AlkuX
    STA.B !DR_Viimeinen
    PHY
    JSR .pala
    PLY
    LDX.B !DR_Numero
  .seuraava:
    LDA.B !DR_LoppuX
    STA.B !DR_AlkuX
    INX
    INX
    CPX.W #!DR_Paloja*2
    BNE .lattialla

  .pistoke:
    LDA.W #$0004
  .osa:
    PHA
    LDA.W $0000,Y
    CLC
    ADC.B !DR_AlkuX
    STA.B !DR_LoppuX
    LDA.W $0002,Y
    CLC
    ADC.B !DR_AlkuY
    STA.B !DR_LoppuY
    LDA.W $0004,Y
    STA.B !DR_Kuva
    JSR .pieniSprite
    TYA
    CLC
    ADC.W #$0006
    TAY
    PLA
    DEC
    BNE .osa
    RTS

; Kulma, johon johdon juuri pyrkii: jää jälkeen liikkeestä ja heiluu paikallaankin.
  .juurenKulma:
    LDA.L V2_DR_EdellinenX
    SEC
    SBC.W Enemy_XPosition
    BPL +                               ; siirtymä kuvan ulkopuolella ei saa sinkauttaa johtoa
    CMP.W #-$0005
    BCS ++
    LDA.W #-$0005
    BRA ++
+   CMP.W #$0005
    BCC ++
    LDA.W #$0005
++  ASL #2
    XBA
    AND.W #$FF00
    STA.B !DR_Kohde
    LDA.W Enemy_XPosition
    STA.L V2_DR_EdellinenX
    LDA.W NMI_FrameCounter
    ASL
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    ASL #3
    CLC
    ADC.B !DR_Kohde
    STA.B !DR_Kohde
    RTS

  .kulmanKuva:
    LDY.W #!DR_L
    LDA.B !DR_Kohde
    BPL +
    EOR.W #$FFFF
    LDY.W #!DR_L|!DR_X
+   STY.B !DR_Kuva
    LDY.W #!DR_Pala0
    CMP.W #$0B00
    BCC +
    LDY.W #!DR_Pala0+2
    CMP.W #$2000
    BCC +
    LDY.W #!DR_Pala0+4
+   TYA
    ORA.B !DR_Kuva
    LDY.B !DR_LoppuY
    BMI +
    CPY.W #!DR_RomuY
    BCC +
    ORA.W #!DR_LL
+   STA.B !DR_Kuva
    RTS

; 16x16-sprite palan keskelle.
  .pala:
    LDA.B !DR_AlkuY
    CLC
    ADC.B !DR_LoppuY
    CMP.W #$8000
    ROR
    SEC
    SBC.W #$0008
    SEC
    SBC.W Layer1YPosition
    CMP.W #$00E0
    BCC +
    CMP.W #-$000F
    BCC .ohi
+   TAY
    LDA.B !DR_AlkuX
    CLC
    ADC.B !DR_LoppuX
    CMP.W #$8000
    ROR
    SEC
    SBC.W #$0008
    SEC
    SBC.W Layer1XPosition
    CMP.W #$0100
    BCC +
    CMP.W #-$000F
    BCC .ohi
+   LDX.W OAMStack
    CPX.W #$01FC                        ; täynnä: seuraava kirjoitus alkaisi alusta ja peittäisi muita
    BCS .ohi
    STA.W OAMLow,X
    STA.B DP_Temp22
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_sizeBit,X
    JSR .kirjoita
  .ohi:
    RTS

; 8x8-sprite kohtaan (LoppuX, LoppuY). Y säilyy.
  .pieniSprite:
    PHY
    LDA.B !DR_LoppuY
    SEC
    SBC.W Layer1YPosition
    CMP.W #$00E0
    BCC +
    CMP.W #-$0007
    BCC .ohiPieni
+   TAY
    LDA.B !DR_LoppuX
    SEC
    SBC.W Layer1XPosition
    CMP.W #$0100
    BCC +
    CMP.W #-$0007
    BCC .ohiPieni
+   LDX.W OAMStack
    CPX.W #$01FC
    BCS .ohiPieni
    STA.W OAMLow,X
    STA.B DP_Temp22
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    JSR .kirjoita
  .ohiPieni:
    PLY
    RTS

  .kirjoita:                            ; A = ylemmän OAMin sana, Y = pystypaikka
    PHA
    LDA.B DP_Temp22
    AND.W #$0100
    BEQ +
    PLA
    ORA.L MapOfOAMIndex_highXPosBit,X
    PHA
+   PLA
    STA.B (DP_Temp16)
    SEP #$20
    TYA
    STA.W OAMLow+1,X
    REP #$20
    LDA.B !DR_Kuva
    STA.W OAMLow+2,X
    TXA
    CLC
    ADC.W #$0004
    STA.W OAMStack
    RTS

  .vinonLeveys:                         ; sqrt(16² - korkeus²)
    dw 16,16,16,16,15,15,15,14,14,13,12,12,11,9,8,6,0
  .vinonKuva:
    dw !DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6)
    dw !DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4)
    dw !DR_LL|(!DR_Pala0+2),!DR_LL|(!DR_Pala0+2),!DR_LL|(!DR_Pala0+2),!DR_LL|(!DR_Pala0+2),!DR_LL|!DR_Pala0
  .alas:
    dw -8,0,!DR_L|!DR_RunkoPysty, 0,0,!DR_L|!DR_RunkoPysty|!DR_X, -8,8,!DR_L|!DR_PiikkiPysty, 0,8,!DR_L|!DR_PiikkiPysty|!DR_X
  .oikealle:                            ; lattialla pistoke makaa kyljellään hieman ylempänä kuin johto, jotta se ei uppoa
    dw 0,-12,!DR_LL|!DR_RunkoVaaka, 0,-4,!DR_LL|!DR_RunkoVaaka|!DR_Y, 8,-12,!DR_LL|!DR_PiikkiVaaka, 8,-4,!DR_LL|!DR_PiikkiVaaka|!DR_Y
  .vasemmalle:
    dw -8,-12,!DR_LL|!DR_RunkoVaaka|!DR_X, -8,-4,!DR_LL|!DR_RunkoVaaka|!DR_X|!DR_Y
    dw -16,-12,!DR_LL|!DR_PiikkiVaaka|!DR_X, -16,-4,!DR_LL|!DR_PiikkiVaaka|!DR_X|!DR_Y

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
    db $07,$03,$0B,$07,$0B,$07,$08,$07,$0C,$00,$03,$00,$04,$03,$04,$03,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,$07,$00,$0F,$00,$0F,$00
    db $20,$C0,$10,$E0,$10,$E0,$10,$E0,$30,$00,$C0,$00,$E0,$00,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$00,$E0,$00,$F0,$00,$F0,$00
    db $13,$0C,$38,$1F,$5C,$3F,$48,$3F,$60,$1C,$23,$18,$14,$03,$04,$03,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,$07,$00,$0F,$00,$0F,$00
    db $00,$00,$80,$00,$80,$00,$80,$00,$00,$00,$C0,$00,$E0,$00,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$00,$E0,$00,$F0,$00,$F0,$00
    db $00,$00,$38,$00,$4C,$30,$E2,$7C,$70,$FC,$23,$F8,$84,$73,$84,$73,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,$07,$00,$0F,$00,$0F,$00
    db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$00,$E0,$00,$FE,$3E,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$00,$E0,$00,$F0,$00,$FE,$00
    db $00,$00,$00,$00,$00,$00,$00,$00,$78,$00,$8B,$70,$E4,$F3,$E4,$F3,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,$07,$00,$0F,$00,$0F,$00
    db $00,$00,$00,$00,$00,$00,$00,$00,$1E,$1E,$F1,$31,$FC,$20,$DC,$40,$00,$00,$00,$00,$00,$00,$00,$00,$DE,$00,$F1,$0E,$E0,$1F,$C0,$3F
    db $07,$00,$07,$01,$06,$06,$0F,$0C,$0B,$08,$0B,$08,$08,$08,$04,$04,$0F,$00,$0F,$00,$06,$01,$0C,$03,$08,$07,$08,$07,$08,$07,$04,$03
    db $E0,$00,$E0,$80,$60,$60,$30,$30,$10,$10,$10,$10,$10,$10,$20,$20,$F0,$00,$F0,$00,$60,$80,$30,$C0,$10,$E0,$10,$E0,$10,$E0,$20,$C0
    db $07,$00,$07,$00,$03,$01,$01,$01,$01,$01,$01,$01,$01,$01,$00,$00,$0F,$00,$0F,$00,$07,$00,$03,$00,$01,$00,$01,$00,$01,$00,$00,$00
    db $E0,$00,$F8,$F8,$C4,$84,$E6,$06,$62,$02,$02,$02,$04,$04,$C8,$C8,$F0,$00,$F8,$00,$84,$78,$06,$F8,$02,$FC,$02,$FC,$04,$F8,$C8,$30
    db $77,$00,$07,$00,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$00,$0F,$00,$07,$00,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00
    db $F1,$61,$F9,$41,$D8,$40,$40,$40,$41,$41,$32,$32,$1C,$1C,$00,$00,$E1,$1E,$C1,$3E,$C0,$3F,$C0,$3F,$41,$3E,$32,$0C,$1C,$00,$00,$00
    db $07,$F0,$07,$F0,$8B,$70,$78,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$00,$0F,$00,$07,$00,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00
    db $C0,$40,$E0,$20,$F1,$31,$1E,$1E,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$3F,$E0,$1F,$F1,$0E,$DE,$00,$00,$00,$00,$00,$00,$00,$00,$00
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
    LDA.W #!V2_DR_SahkonVahinko-1
+   ADC.W PeriodicDamage
    CLC
    RTS
warnpc !ROM_V2_DR_84_Loppu+1

; === Pienet Draygonit ========================================================
org !ROM_V2_DR_A0_Alku
V2_DR_Pieni:                            ; Evirin otsikko, mutta yhdessä osassa ja omalla tekoälyllä
    dw $0600,Palette_Evir,!V2_DR_PienenKunto,!V2_DR_PienenVahinko,$0010,$0012
    db V2_DR_PieniInit>>16,$00
    dw $004A,$0000,V2_DR_PieniInit,$0001,$0000,V2_DR_PieniMain
    dw Common_GrappleAI_CancelGrappleBeam,RTL_A8804C,Common_NormalEnemyFrozenAI,$0000,$0004,$0000,$0000
    dw CommonA8_NormalEnemyPowerBombAI,$0000,$0000,$0000
    dw CommonA8_NormalEnemyTouchAI,CommonA8_NormalEnemyShotAI,$0000
    dl Tiles_Evir
    db $05
    dw EnemyDropChances_Evir_EvirProjectile,EnemyVulnerabilities_Evir,EnemyName_Evir
warnpc !ROM_V2_DR_A0_Loppu+1

org !ROM_V2_DR_A8_Alku
!DR_P_Numero = Enemy_init0              ; 0-3. Parilliset lähestyvät Samusta vasemmalta. 0 ja 1 syöksyvät, 2 ja 3 ampuvat
!DR_P_Tila = Enemy_var0                 ; 0 leijuu, 2 varoittaa, 4 syöksyy
!DR_P_Ajastin = Enemy_var1
!DR_P_NopeusX = Enemy_var2              ; 1/256 pikseliä ruudussa
!DR_P_NopeusY = Enemy_var3
!DR_P_Lista = Enemy_var4
!DR_P_Huippu = $0180
!DR_P_Kiihtyvyys = $000C

V2_DR_PieniInit:
    LDX.W EnemyIndex
    LDA.W #$0E00                        ; laatat ja väripaletti 7 ovat ladattuina alkutanssia varten
    STA.W Enemy_palette,X
    STZ.W Enemy_GFXOffset,X
    LDA.W Enemy_instList,X
    STA.W !DR_P_Lista,X
    LDA.W #!V2_DR_PienenVali-(3*!V2_DR_PienenPorrastus)
    LDY.W !DR_P_Numero,X
    BEQ +
-   CLC
    ADC.W #!V2_DR_PienenPorrastus
    DEY
    BNE -
+   STA.W !DR_P_Ajastin,X
    RTL

V2_DR_PieniMain:
    LDX.W EnemyIndex
    LDY.W !DR_P_Tila,X
    PHK
    PLB
    LDA.W .tilat,Y
    STA.B DP_Temp12
    JSR .suorita
    LDX.W EnemyIndex
    LDA.W !DR_P_NopeusX,X
    XBA
    AND.W #$FF00
    CLC
    ADC.W Enemy_XSubPosition,X
    STA.W Enemy_XSubPosition,X
    LDA.W !DR_P_NopeusX,X
    JSR .kokonaiset
    ADC.W Enemy_XPosition,X
    STA.W Enemy_XPosition,X
    LDA.W !DR_P_NopeusY,X
    XBA
    AND.W #$FF00
    CLC
    ADC.W Enemy_YSubPosition,X
    STA.W Enemy_YSubPosition,X
    LDA.W !DR_P_NopeusY,X
    JSR .kokonaiset
    ADC.W Enemy_YPosition,X
    STA.W Enemy_YPosition,X
    RTL
  .suorita:
    JMP.W (DP_Temp12)
  .tilat:
    dw .leijuu,.varoittaa,.syoksyy
  .kokonaiset:                          ; C säilyy
    XBA
    AND.W #$00FF
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   RTS

  .leijuu:
    JSR .katso
    JSR .lahesty
    LDA.L V2_Pimea                      ; mustassa huoneessa ei hyökätä
    BNE +
    DEC.W !DR_P_Ajastin,X
    BNE +
    LDA.W #$0002
    STA.W !DR_P_Tila,X
    LDA.W #!V2_DR_PienenVaroitus
    STA.W !DR_P_Ajastin,X
+   RTS

  .varoittaa:
    JSR .katso
    STZ.W !DR_P_NopeusX,X
    STZ.W !DR_P_NopeusY,X
    LDA.W #$0002
    STA.W Enemy_flashTimer,X
    STA.W Enemy_shakeTimer,X
    DEC.W !DR_P_Ajastin,X
    BNE .valmis
    LDA.W !DR_P_Numero,X
    CMP.W #$0002
    BCS .ammu
    JSL CalculateAngleOfSamusFromEnemy
    AND.W #$00FF
    PHA
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR .syoksynNopeus
    LDX.W EnemyIndex
    STA.W !DR_P_NopeusX,X
    PLA
    SEC
    SBC.W #$0040
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR .syoksynNopeus
    LDX.W EnemyIndex
    STA.W !DR_P_NopeusY,X
    LDA.W #$0004
    STA.W !DR_P_Tila,X
    LDA.W #!V2_DR_PienenSyoksy
    STA.W !DR_P_Ajastin,X
    LDA.W #$0066
    JSL QueueSound_Lib2_Max6
  .valmis:
    RTS
  .syoksynNopeus:                       ; 3,5-kertaisena
    STA.B DP_Temp12
    ASL #3
    SEC
    SBC.B DP_Temp12
    CMP.W #$8000
    ROR
    RTS
  .ammu:
    LDA.W Enemy_XPosition,X
    STA.B DP_Temp12
    LDA.W Enemy_YPosition,X
    STA.B DP_Temp14
    LDA.W #$0002
    LDY.W #V2_DR_PienenAmmus
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    LDX.W EnemyIndex
    LDA.W #$005E
    JSL QueueSound_Lib2_Max6
    BRA .leijumaan

  .syoksyy:
    DEC.W !DR_P_Ajastin,X
    BEQ .leijumaan
    LDA.W Enemy_YPosition,X             ; ei lattian läpi
    CMP.W #$01A8
    BCC .valmis
    LDA.W !DR_P_NopeusY,X
    BMI .valmis
  .leijumaan:
    STZ.W !DR_P_Tila,X
    STZ.W !DR_P_NopeusX,X
    STZ.W !DR_P_NopeusY,X
    LDA.W #!V2_DR_PienenVali
    STA.W !DR_P_Ajastin,X
    RTS

  .katso:                               ; kääntyy Samukseen päin
    LDY.W #V2_DR_PieniOikealle
    LDA.W Enemy_XPosition,X
    BMI +
    CMP.W SamusXPosition
    BCC +
    LDY.W #V2_DR_PieniVasemmalle
+   TYA
    CMP.W !DR_P_Lista,X
    BEQ +
    STA.W !DR_P_Lista,X
    STA.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
+   RTS

  .lahesty:                             ; kiihdyttää kohti paikkaansa Samuksen yläpuolella
    LDA.W !DR_P_Numero,X
    ASL
    TAY
    LDA.W SamusXPosition
    CLC
    ADC.W .sivulla,Y
    CMP.W #$0030
    BPL +
    LDA.W #$0030
+   CMP.W #$01D0
    BMI +
    LDA.W #$01D0
+   SEC
    SBC.W Enemy_XPosition,X
    STA.B DP_Temp12
    LDA.W !DR_P_NopeusX,X
    JSR .kiihdyta
    STA.W !DR_P_NopeusX,X
    LDA.W SamusYPosition
    SEC
    SBC.W .ylla,Y
    CMP.W #$0040
    BPL +
    LDA.W #$0040
+   SEC
    SBC.W Enemy_YPosition,X
    STA.B DP_Temp12
    LDA.W !DR_P_NopeusY,X
    JSR .kiihdyta
    STA.W !DR_P_NopeusY,X
    RTS
  .sivulla:
    dw -$0038,$0038,-$0060,$0060
  .ylla:
    dw $0058,$0058,$0028,$0028
  .kiihdyta:                            ; A = nopeus, Temp12 = matka kohteeseen
    BIT.B DP_Temp12
    BMI +
    CLC
    ADC.W #!DR_P_Kiihtyvyys
    CMP.W #!DR_P_Huippu
    BMI ++
    LDA.W #!DR_P_Huippu
    RTS
+   SEC
    SBC.W #!DR_P_Kiihtyvyys
    CMP.W #-!DR_P_Huippu
    BPL ++
    LDA.W #-!DR_P_Huippu
++  RTS

V2_DR_PieniVasemmalle:
    dw $000A,.kuva0,$000A,.kuva1,$000A,.kuva2,$000A,.kuva1
    dw Instruction_CommonA8_GotoY,V2_DR_PieniVasemmalle
macro DR_Pala(koko,x,y,laatta,kaanto)
    dw (<koko><<15)|((<x>)&$01FF)
    db <y>
    dw $2000|(<kaanto><<14)|<laatta>
endmacro
macro DR_PieniKuva(suunta,alas)         ; päästä ja vartalosta kahdeksan spriteä. Käsiä ei piirretä, jotta spritet riittävät
    dw $0008
    if <suunta> == 0
        %DR_Pala(1,$00,$FC,$D6,0)
        %DR_Pala(1,-$10,$FC,$D4,0)
        %DR_Pala(1,$00,$EC,$D2,0)
        %DR_Pala(1,-$10,$EC,$D0,0)
        %DR_Pala(1,$04,$FB+<alas>,$D8,0)
        %DR_Pala(1,$02,$02+<alas>,$DC,0)
        %DR_Pala(0,$00,$0F+<alas>,$F6,0)
        %DR_Pala(0,$00,$07+<alas>,$F5,0)
    else
        %DR_Pala(1,-$10,$FC,$D6,1)
        %DR_Pala(1,$00,$FC,$D4,1)
        %DR_Pala(1,-$10,$EC,$D2,1)
        %DR_Pala(1,$00,$EC,$D0,1)
        %DR_Pala(1,-$14,$FB+<alas>,$D8,1)
        %DR_Pala(1,-$12,$02+<alas>,$DC,1)
        %DR_Pala(0,-$08,$0F+<alas>,$F6,1)
        %DR_Pala(0,-$08,$07+<alas>,$F5,1)
    endif
endmacro
  .kuva0:
    %DR_PieniKuva(0,0)
  .kuva1:
    %DR_PieniKuva(0,1)
  .kuva2:
    %DR_PieniKuva(0,2)
V2_DR_PieniOikealle:
    dw $000A,.kuva0,$000A,.kuva1,$000A,.kuva2,$000A,.kuva1
    dw Instruction_CommonA8_GotoY,V2_DR_PieniOikealle
  .kuva0:
    %DR_PieniKuva(1,0)
  .kuva1:
    %DR_PieniKuva(1,1)
  .kuva2:
    %DR_PieniKuva(1,2)
warnpc !ROM_V2_DR_A8_Loppu+1

; --- Ammus: lentää suoraan siihen, missä Samus oli ---
org !ROM_V2_DR_86_Alku
V2_DR_PienenAmmus:
    dw .alku,PreInstruction_EnemyProj_DraygonsWallTurretProjectile_Fired,.kaskyt
    db $06,$06
    dw $1000|!V2_DR_PienenVahinko,$0000,InstList_EnemyProj_MiscDust_3_SmallExplosion
  .alku:
    PHX
    JSR.W PlaceAndAim_DraygonsWallTurretProjectile
    LDA.W #$0E00
    STA.W EnemyProjectile_GraphicsIndices,Y
    PLX
    RTS
  .kaskyt:
    dw $0010,V2_DR_AmmuksenKuva
    dw Instruction_EnemyProjectile_GotoY,.kaskyt
warnpc !ROM_V2_DR_86_Loppu+1

org !ROM_V2_DR_8D_Alku
V2_DR_AmmuksenKuva:
    dw $0001
    %DR_Pala(1,-$08,$F8,$DE,0)
warnpc !ROM_V2_DR_8D_Loppu+1
