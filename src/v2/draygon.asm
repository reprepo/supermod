; Vaikeutettu Draygon. Liikkeet, tykit, kunto ja vahinko ovat samat kuin tavallisena.
; - Takapuolesta roikkuu sähköjohto, joka ylettyy aina lattiaan. Kun Samus on otteessa ja tarttuu Grapplella rikottuun tykkiin, sähkö menee Draygonista
;   johtoon: Draygon ei ota vahinkoa, johto syttyy, ja Samus menettää energiaa kuusi kertaa niin nopeasti kuin tavallisena.
; - Alkutanssi on hiljainen: huone on ensin musta ja sitten himmeä. Tykit eivät ammu, kun huone on musta.

!DR_Kappale = 5
!DR_Karjunta = $0073                    ; pomon oma ääni, kirjasto 2
!DR_Kirkkaat = 1<<5                     ; Draygon itse

; --- Johto ---
!DR_Paloja = 36                         ; johdossa on 16 pikselin paloja niin paljon, että se ylettyy lattiaan Draygonin ylimmästäkin kohdasta
!DR_Lattialla = 4                       ; näin monta palaa makaa lattialla, muu johto on Draygonin sisällä: juovalle mahtuu 34 laattaa
!DR_JohtoX = $0026                      ; johdon juuri Draygonin keskeltä: vaakaan taaksepäin ja alas
!DR_JohtoY = $0032
!DR_LattiaY = $01CC                     ; lattialla makaavan johdon keskikohta
!DR_L = $2600                           ; spritejen paletti 3 ja tärkeys 2. Draygonin huoneessa mikään muu ei käytä palettia 3
!DR_LL = !DR_L|$1000                   ; sama tärkeydellä 3
!DR_X = $4000
!DR_Y = $8000

!DR_PienenLaatta = $D4                  ; kahdeksan laattaa ja kahdeksan niiden alla: ragessa Evirin alaosaa ja käsiä ei muuten tarvita
!DR_Pala0 = $01E8                       ; neljä 2x2 laatan kuvaa: 0, 30, 60 ja 90 astetta
!DR_RunkoPysty = $0147                  ; ja neljä käyttämätöntä yksittäistä paikkaa pistokkeelle
!DR_PiikkiPysty = $010B
!DR_RunkoVaaka = $010C
!DR_PiikkiVaaka = $011B

; Vihollispaikkojen 8-31 lisämuisti: Draygonin huoneessa on enintään kahdeksan vihollista
V2_DR_Kulma      = $7E7A00              ; palojen kulmat, 1/256 kulmayksikköä. $4000 = suoraan alas, suurempi = oikealle
V2_DR_PalaX      = $7E7A48              ; lattialla olevien palojen kaukaiset päät: ensin vinon palan, sitten makaavien. Pala jää
                                        ; paikalleen, kunnes johto vetää sitä
V2_DR_MaaX       = $7E7A58              ; makaavien palojen valmiiksi laskettu kuva samoilla paikoilla kuin V2_DR_PalaX:ssä
V2_DR_MaaKuva    = $7E7A68
V2_DR_SpriteX    = $7E7A90              ; riippuvien palojen ja vinon palan valmiiksi laskettu kuva: paikat huoneessa
V2_DR_SpriteY    = $7E7AD8
V2_DR_SpriteKuva = $7E7B20
V2_DR_EdellinenX = $7E7B68              ; Draygonin paikka edellisellä ruudulla
V2_DR_Sahko      = $7E7B6A              ; ruutuja, jotka sähkö on kulkenut johdossa. 0 = johto on tumma
V2_DR_Laskuri    = $7E7B6C              ; NMI_FrameCounter edellisellä ruudulla
V2_DR_Vuoro      = $7E7B6E              ; johto lasketaan kahdessa osassa vuororuuduin
V2_DR_LaskettuX  = $7E7B70              ; johdon juuri, kun riippuvat palat laskettiin
V2_DR_LaskettuY  = $7E7B72
V2_DR_Riippuvia  = $7E7B74              ; ensimmäinen lattiaan osuva pala, kahden välein
!DR_MuistinLoppu = $0176
V2_DR_Koottu     = $7E7B80              ; pienen Draygonin alaosa kahdessa asennossa, 16 laattaa kumpikin
!DR_Siirto = $0100                      ; paikat ovat näin paljon suurempia, jotta ne pysyvät positiivisina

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
    LDA.W #$0002
    STA.W GlobalOffScreenEnemyProcessingFlag    ; kevyt ruudun kulku: V2_GT_Vihollislista ja V2_GT_Kehys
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

; Kaikki pienet Draygonit huiskuttavat pyrstöään samaan tahtiin: alaosan laatat vaihtuvat 16 ruudun välein.
V2_DR_PienenLaatat:
    LDA.W NMI_FrameCounter
    AND.W #$0010
    ASL #5
    CLC
    ADC.W #V2_DR_Koottu
    LDY.W #V2_DR_Koottu>>16
  .siirto:                              ; A ja Y = laattojen osoite ja pankki. Ylemmän rivin jälkeen toinen rivi
    LDX.W VRAMWriteStack
    STA.B VRAMWrite_src,X
    CPY.W #V2_DR_Koottu>>16             ; ROMissa rivit ovat 16 laatan välein, kootussa kuvassa kahdeksan
    BEQ +
    CLC
    ADC.W #$0100
+   CLC
    ADC.W #$0100
    STA.B VRAMWrite_src+7,X
    TYA
    STA.B VRAMWrite_src+2,X
    STA.B VRAMWrite_src+9,X
    LDA.W #$0100
    STA.B VRAMWrite_size,X
    STA.B VRAMWrite_size+7,X
    LDA.W #$6000|(!DR_PienenLaatta<<4)
    STA.B VRAMWrite_dest,X
    LDA.W #$6000|((!DR_PienenLaatta+$10)<<4)
    STA.B VRAMWrite_dest+7,X
    TXA
    CLC
    ADC.W #$000E
    STA.W VRAMWriteStack
    RTL

; Johdon omat laatat: 16 laatan rivi, sen alempi puolisko ja pistokkeen neljä laattaa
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
    LDX.W #!DR_MuistinLoppu
    LDA.W #$0000
-   STA.L V2_DR_Kulma-2,X
    DEX
    DEX
    BNE -
    LDX.W #!DR_Paloja*2
    LDA.W #$4000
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
    JSL V2_DR_KokoaPieni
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
    CPX.W #$0000                        ; alustuksen jälkeen aina, olipa ruutulaskuri mikä tahansa
    BEQ ++
    SEC
    SBC.B DP_Temp12
    CMP.W #$0010
    BCC +
++  JSR V2_DR_JohdonLaatat              ; huoneeseen tultiin tai tauko päättyi: tauko lataa huoneen omat laatat takaisin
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
    BNE .paluu
    LDA.W #$0001                        ; mustan jälkeen tanssi näkyy raivon himmeässä valossa
    STA.L V2_ValoTaso
    LDA.W #!V2_DR_PimeysKesto
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!DR_Kappale
    JSL V2_Hiljenna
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
    BEQ V2_DR_Pistorasia
    LDA.W Enemy_health
    CMP.W #!V2_DR_RaivoRaja
    BCS V2_DR_Pistorasia
    LDA.W #!V2_DR_RaivonHiljaisuus
    LDY.W #!DR_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
    JSR V2_DR_PienetEsiin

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
    CMP.W #!V2_DR_SahkonKesto
    BCS .paastaa
    SEC
    RTL
  .paastaa:                             ; ote irtoaa kuten Draygonin kuollessa: ensin Grapple, sitten Samus. Draygon lentää ylös
    LDA.W #GrappleBeamFunction_Dropped
    STA.W GrappleBeam_Function
    LDA.W #Function_DraygonBody_GrabbedSamus_FlailTail_FlyStraightUp
    STA.W DraygonBody_function
    BRA .ei
  .irti:                                ; Samus rimpuili irti, vaikka Grapple on vielä kiinni: peli unohtaisi sen
    LDA.W #Function_DraygonBody_GrabbedSamus_FlyStraightUp
    STA.W DraygonBody_function
    STZ.W GrappleConnectedFlags
    LDA.W #GrappleBeamFunction_Dropped  ; isku ei jatku
    STA.W GrappleBeam_Function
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
    JSL V2_DR_PienenLaatat
    RTS
  .paikat:                              ; x, y, -, ominaisuudet (liikkuu kuvan ulkopuolellakin, piirretään itse), numero
    dw V2_DR_Pieni,$FFF0,$00A0,$0000,$0900,$0000,$0000,$0000
    dw V2_DR_Pieni,$0210,$00A0,$0000,$0900,$0000,$0001,$0000
    dw V2_DR_Pieni,$FFF0,$0140,$0000,$0900,$0000,$0002,$0000
    dw V2_DR_Pieni,$0210,$0140,$0000,$0900,$0000,$0003,$0000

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
    LDA.W Enemy_properties,X            ; peli poistaa vihollisen seuraavan ruudun alussa. ID:tä ei saa nollata tässä: peli käsittelee
    ORA.W #$0200                        ; ne vielä tällä ruudulla ja jumiutuisi
    STA.W Enemy_properties,X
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
    LDA.W #Tiles_Evir+$0080             ; Evirin omat laatat takaisin: Evirit hautaavat Draygonin
    LDY.W #Tiles_Evir>>16
    JSL V2_DR_PienenLaatat_siirto
    RTS

; --- Sähköjohto ---------------------------------------------------------------
; Suun vaahdon neljä viimeistä kuvaa ovat johdon laattojen paikalla: vaahto katoaa ennen niitä.
V2_DR_Vaahto:                           ; neljäsosa spriteistä ruudussa: neljäs kuva kestää seitsemän ruutua
    LDA.W NMI_FrameCounter
    AND.W #$0003
    ASL #4
    TAX
    LDY.W #$0008
-   LDA.L SpriteObjects_InstListPointers,X
    CMP.W #InstList_SpriteObject_3D_DraygonFoamingAtTheMouth+$0C
    BNE +
    LDA.W #$0000
    STA.L SpriteObjects_InstListPointers,X
+   INX
    INX
    DEY
    BNE -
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
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    JSL V2_DR_PienenLaatat
+   RTS
  .siirrot:
    dw $0100,V2_DR_Laatat,$6000|(!DR_Pala0<<4), $0100,V2_DR_Laatat+$0100,$6000|((!DR_Pala0+$10)<<4)
    dw $0020,V2_DR_Laatat+$0200,$6000|(!DR_RunkoPysty<<4), $0020,V2_DR_Laatat+$0220,$6000|(!DR_PiikkiPysty<<4)
    dw $0020,V2_DR_Laatat+$0240,$6000|(!DR_RunkoVaaka<<4), $0020,V2_DR_Laatat+$0260,$6000|(!DR_PiikkiVaaka<<4)

; Kutsutaan joka ruudulla, kun viholliset on piirretty.
V2_DR_Johto:
    PHP
    PHB
    REP #$30
    LDA.W Enemy_ID
    CMP.W #EnemyHeaders_DraygonBody
    BNE .paluu
    LDA.L V2_DR_Laskuri                 ; laatat eivät ole vielä näyttömuistissa
    BEQ .paluu
    PHK
    PLB
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    JSL V2_DR_PiirraPienet
    LDA.W NMI_FrameCounter
    AND.W #$000F
    BNE +
    JSL V2_DR_PienenLaatat
+   JSR V2_DR_Vari
    PEA.W SineCosineTables_8bitSine_SignExtended>>8&$FF00
    PLB
    PLB
    JSR V2_DR_Juuri
    LDA.W TimeIsFrozenFlag
    BNE .piirra
    LDA.L V2_DR_Vuoro
    EOR.W #$0001
    STA.L V2_DR_Vuoro
    BEQ +
    JSR V2_DR_LaskeRiippuvat
    BRA .piirra
+   JSR V2_DR_LaskeMuut
  .piirra:
    PHK
    PLB
    JSR V2_DR_PiirraJohto
  .paluu:
    PLB
    PLP
    RTL

; Johto on ketju paloja. Riippuvat palat kääntyvät kukin edellisen mukana pienellä viiveellä, joten liike kulkee johtoa pitkin kuin
; aalto. Lattiaan osuva pala on vinossa, ja sen perässä laahaa neljä makaavaa palaa: kukin liikkuu vasta, kun
; edellinen vetää sitä. Loput johdosta eivät näy: ne tulevat ulos, kun Draygon nousee.
!DR_KetjuX = DP_Temp12                  ; 1/16 pikseliä
!DR_KetjuY = DP_Temp14
!DR_JuuriX = DP_Temp18
!DR_JuuriY = DP_Temp1A
!DR_AlkuX = DP_Temp1C
!DR_Viimeinen = DP_Temp1E
!DR_Kuva = DP_Temp20
!DR_Apu = DP_Temp22
!DR_KameraX = DP_Temp24
!DR_KameraY = DP_Temp26
!DR_Raja = DP_Temp28
!DR_Pakko = DP_Temp2A
!DR_Tilaa = $01FD-(!DR_Paloja*4)        ; OAMissa on tilaa koko johdolle, jos paikka on tätä pienempi

V2_DR_Juuri:
    LDA.W #!DR_JohtoX                   ; takapuoli on katseen vastakkaisella puolella
    TAY
    LDA.L DraygonBody_facingDirection
    BEQ +
    LDY.W #-!DR_JohtoX
+   TYA
    CLC
    ADC.W Enemy_XPosition
    CLC
    ADC.W #!DR_Siirto
    STA.B !DR_JuuriX
    LDA.W Enemy_YPosition
    CLC
    ADC.W #!DR_JohtoY+!DR_Siirto
    STA.B !DR_JuuriY
    RTS

; Ensimmäinen osa: riippuvien palojen paikat. Paikka on 16x16-spriten vasen yläkulma. Pankki on $A0 sinitaulukoiden vuoksi.
V2_DR_LaskeRiippuvat:
    LDA.B !DR_JuuriX
    STA.L V2_DR_LaskettuX
    SEC
    SBC.W #$0008
    ASL #4
    STA.B !DR_KetjuX
    LDA.B !DR_JuuriY
    STA.L V2_DR_LaskettuY
    SEC
    SBC.W #$0010
    ASL #4
    STA.B !DR_KetjuY
    LDX.W #$0000
-   LDA.L V2_DR_Kulma,X
    XBA
    AND.W #$007F
    ASL
    TAY
    LDA.W SineCosineTables_NegativeCosine_SignExtended,Y
    CLC
    ADC.B !DR_KetjuX
    STA.B !DR_KetjuX
    LSR #4
    STA.L V2_DR_SpriteX,X
    LDA.W SineCosineTables_8bitSine_SignExtended,Y
    CLC
    ADC.B !DR_KetjuY
    STA.B !DR_KetjuY
    LSR #4
    CMP.W #!DR_LattiaY+!DR_Siirto-$10
    BCS .osuuLattiaan
    STA.L V2_DR_SpriteY,X
    LDA.W V2_DR_KulmanKuva,Y
    STA.L V2_DR_SpriteKuva,X
    INX
    INX
    CPX.W #!DR_Paloja*2
    BNE -
    TXA
    STA.L V2_DR_Riippuvia
    RTS
  .osuuLattiaan:                        ; tämä pala on vinossa ilman ja lattian välissä
    STA.B !DR_Apu
    TXA
    STA.L V2_DR_Riippuvia
    LDA.W #!DR_LattiaY+!DR_Siirto
    SEC
    SBC.B !DR_Apu
    BPL +
    LDA.W #$0000
+   CMP.W #$0011
    BCC +
    LDA.W #$0010
+   ASL
    TAY                                 ; Y = 2 * palan korkeus
    LSR #2
    STA.B !DR_Apu
    LDA.W #!DR_LattiaY+!DR_Siirto-8
    SEC
    SBC.B !DR_Apu
    STA.L V2_DR_SpriteY,X
    PHX
    TYX
    LDA.L V2_DR_VinonLeveys,X
    STA.B !DR_Apu
    LDA.L V2_DR_VinonKuva,X
    STA.B !DR_Kuva
    PLX
    LDA.L V2_DR_SpriteX,X               ; kallistuu sinne, missä muu johto on
    CLC
    ADC.W #$0008
    STA.B !DR_AlkuX
    LDA.L V2_DR_PalaX+2
    CMP.B !DR_AlkuX
    BCS +
    LDA.B !DR_Kuva
    ORA.W #!DR_X
    STA.B !DR_Kuva
    LDA.W #$0000
    SEC
    SBC.B !DR_Apu
    STA.B !DR_Apu
+   LDA.B !DR_Kuva
    STA.L V2_DR_SpriteKuva,X
    LDA.B !DR_AlkuX
    CLC
    ADC.B !DR_Apu
    STA.L V2_DR_PalaX
    CLC
    ADC.B !DR_AlkuX
    LSR
    SEC
    SBC.W #$0008
    STA.L V2_DR_SpriteX,X
    LDY.W #$0004                        ; viimeiset riippuvat palat piirretään etualan putkien ja romun eteen
-   DEX
    DEX
    BMI +
    LDA.L V2_DR_SpriteKuva,X
    ORA.W #!DR_LL
    STA.L V2_DR_SpriteKuva,X
    DEY
    BNE -
+   RTS

; Toinen osa: riippuvien palojen kulmat ja lattialla olevat palat.
V2_DR_LaskeMuut:
    LDA.L V2_DR_EdellinenX
    SEC
    SBC.W Enemy_XPosition
    BPL +                               ; siirtymä kuvan ulkopuolella ei saa sinkauttaa johtoa
    CMP.W #-$000A
    BCS ++
    LDA.W #-$000A
    BRA ++
+   CMP.W #$000A
    BCC ++
    LDA.W #$000A
++  ASL
    XBA
    AND.W #$FF00
    STA.B !DR_Apu
    LDA.W Enemy_XPosition
    STA.L V2_DR_EdellinenX
    LDA.W NMI_FrameCounter
    ASL
    AND.W #$00FF
    ASL
    TAY
    LDA.W SineCosineTables_8bitSine_SignExtended,Y
    ASL #3
    CLC
    ADC.B !DR_Apu
    CLC
    ADC.W #$4000
    PHA
    LDA.L V2_DR_Riippuvia
    TAX
    INC
    INC
    STA.B !DR_Raja
    CPX.W #!DR_Paloja*2
    BNE +
    STX.B !DR_Raja
+   PLA
    LDX.W #$0000
-   SEC                                 ; A = edellisen palan kulma
    SBC.L V2_DR_Kulma,X
    CMP.W #$8000
    ROR
    CLC
    ADC.L V2_DR_Kulma,X
    STA.L V2_DR_Kulma,X
    INX
    INX
    CPX.B !DR_Raja
    BNE -

    LDA.L V2_DR_Riippuvia
    CMP.W #!DR_Paloja*2
    BEQ .paluu                          ; johto ei osu lattiaan
    LDA.L V2_DR_PalaX
    STA.B !DR_AlkuX
    LDA.W #$7FFF
    STA.B !DR_Viimeinen
    LDX.W #$0002
  .pala:
    LDY.W #!DR_LL|(!DR_Pala0+6)
    LDA.L V2_DR_PalaX,X
    SEC
    SBC.B !DR_AlkuX
    BPL +
    LDY.W #!DR_LL|(!DR_Pala0+6)|!DR_X
    CMP.W #-$0010
    BCS ++
    LDA.W #-$0010
    BRA ++
+   CMP.W #$0011
    BCC ++
    LDA.W #$0010
++  STY.B !DR_Kuva
    CLC
    ADC.B !DR_AlkuX
    STA.L V2_DR_PalaX,X
    TAY
    CLC
    ADC.B !DR_AlkuX
    STA.B !DR_Apu
    STY.B !DR_AlkuX
    SEC
    SBC.B !DR_Viimeinen
    CLC
    ADC.W #$0004
    CMP.W #$0009
    BCS +
    LDA.W #$0000                        ; kasassa olevista paloista piirretään vain ne, jotka näkyvät erikseen
    STA.L V2_DR_MaaKuva,X
    BRA .seuraava
+   LDA.B !DR_Kuva
    STA.L V2_DR_MaaKuva,X
    LDA.B !DR_Apu
    STA.B !DR_Viimeinen
    LSR
    SEC
    SBC.W #$0008
    STA.L V2_DR_MaaX,X
  .seuraava:
    INX
    INX
    CPX.W #(!DR_Lattialla+1)*2
    BNE .pala
  .paluu:
    RTS

; Riippuva osa seuraa Draygonia joka ruudulla, vaikka se lasketaan vain joka toisella. Tietopankki on $7E: siellä näkyvät sekä
; johdon taulukot että OAM.
V2_DR_PiirraJohto:
    PEA.W $7E7E
    PLB
    PLB
    LDY.W OAMStack
    STY.B !DR_Pakko
    LDA.W Layer1XPosition
    CLC
    ADC.W #!DR_Siirto
    CLC
    ADC.W V2_DR_LaskettuX
    SEC
    SBC.B !DR_JuuriX
    STA.B !DR_KameraX
    LDA.W Layer1YPosition
    CLC
    ADC.W #!DR_Siirto
    CLC
    ADC.W V2_DR_LaskettuY
    SEC
    SBC.B !DR_JuuriY
    STA.B !DR_KameraY
    LDX.W #$0000
    LDA.W V2_DR_Riippuvia
    BEQ +
    STA.B !DR_Raja
    JSR .riippuvat
+   LDA.W Layer1XPosition
    CLC
    ADC.W #!DR_Siirto
    STA.B !DR_KameraX
    LDA.W Layer1YPosition
    CLC
    ADC.W #!DR_Siirto
    STA.B !DR_KameraY
    LDX.W V2_DR_Riippuvia
    CPX.W #!DR_Paloja*2
    BEQ +
    TXA
    INC
    INC
    STA.B !DR_Raja
    PHY
    JSR .riippuva                       ; pala ilman ja lattian välissä
    PLX
    LDA.W V2_DR_Vuoro
    BNE ++
    JSR .tayte
++  PHY
    JSR .lattialla
    PLX
    LDA.W V2_DR_Vuoro
    BEQ +
    JSR .tayte
+   STY.W OAMStack
    JSR .koot
    PHK
    PLB

    LDA.L V2_DR_Riippuvia               ; pistoke
    CMP.W #!DR_Paloja*2
    BNE +
    LDA.L V2_DR_SpriteX+(!DR_Paloja*2)-2
    CLC
    ADC.W #$0008
    STA.B !DR_JuuriX
    LDA.L V2_DR_SpriteY+(!DR_Paloja*2)-2
    CLC
    ADC.W #$0010
    LDY.W #.alas
    BRA ++
+   LDY.W #.oikealle
    LDA.L V2_DR_PalaX+(!DR_Lattialla*2)
    STA.B !DR_JuuriX
    CMP.L V2_DR_PalaX+(!DR_Lattialla*2)-2
    BCS +
    LDY.W #.vasemmalle
+   LDA.W #!DR_LattiaY+!DR_Siirto
++  STA.B !DR_JuuriY
    LDA.B !DR_JuuriX
    SEC
    SBC.B !DR_KameraX
    CLC
    ADC.W #$0010
    CMP.W #$0120
    BCS .loppu
    LDX.W OAMStack
    CPX.W #$01F0                        ; täynnä: seuraava kirjoitus alkaisi alusta ja peittäisi muita
    BCS .loppu
    LDA.W #$0004
  .osa:
    PHA
    LDA.W $0002,Y
    CLC
    ADC.B !DR_JuuriY
    SEC
    SBC.B !DR_KameraY
    CMP.W #$00E0
    BCC +
    CMP.W #-$0007
    BCC .ohi
+   XBA
    AND.W #$FF00
    STA.B !DR_Apu
    LDA.W $0000,Y
    CLC
    ADC.B !DR_JuuriX
    SEC
    SBC.B !DR_KameraX
    CMP.W #$0100
    BCC +
    CMP.W #-$0007
    BCC .ohi
    PHY
    TXY
    JSR .vasenReuna
    PLY
+   ORA.B !DR_Apu
    STA.W OAMLow,X
    LDA.W $0004,Y
    STA.W OAMLow+2,X
    INX #4
  .ohi:
    TYA
    CLC
    ADC.W #$0006
    TAY
    PLA
    DEC
    BNE .osa
    STX.W OAMStack
  .loppu:
    RTS

; Riippuvat palat X:stä rajaan. Y = OAMin seuraava paikka. Palat ovat järjestyksessä ylhäältä alas.
  .riippuvat:
    LDA.B !DR_KameraY
    SEC
    SBC.W #$000F
-   CMP.W V2_DR_SpriteY,X
    BCC .riippuva
    INX
    INX
    CPX.B !DR_Raja
    BNE -
    RTS
  .riippuva:
    CPY.W #!DR_Tilaa                    ; tavallisesti koko johto mahtuu
    BCC .seuraavaPala
    LDA.B !DR_Raja
    JSR .mahtuvat
    BCC .valmis
  .seuraavaPala:
    LDA.W V2_DR_SpriteY,X
    SEC
    SBC.B !DR_KameraY
    CMP.W #$00E0
    BCC +
    CMP.W #-$000F
    BCC .valmis
+   XBA
    AND.W #$FF00
    STA.B !DR_Apu
    LDA.W V2_DR_SpriteX,X
    SEC
    SBC.B !DR_KameraX
    CMP.W #$0100
    BCS .riippuvaReunassa
-   ORA.B !DR_Apu
    STA.W OAMLow,Y
    LDA.W V2_DR_SpriteKuva,X
    STA.W OAMLow+2,Y
    INY #4
  .seuraavaRiippuva:
    INX
    INX
    CPX.B !DR_Raja
    BNE .seuraavaPala
  .valmis:
    RTS
  .riippuvaReunassa:
    CMP.W #-$000F
    BCC .seuraavaRiippuva
    JSR .vasenReuna
    BRA -

; A = viimeisen palan jälkeinen pala. Raja = A tai niin monta palaa kuin OAMiin mahtuu. C = 0, jos yhtään ei mahdu.
  .mahtuvat:
    STA.B !DR_Raja
    STX.B !DR_Kuva
    STY.B !DR_Apu
    LDA.W #$01FC
    SEC
    SBC.B !DR_Apu
    BEQ .eiMahdu
    BCC .eiMahdu
    LSR
    CLC
    ADC.B !DR_Kuva
    CMP.B !DR_Raja
    BCS +
    STA.B !DR_Raja
    SEC
+   RTS
  .eiMahdu:
    CLC
    RTS

; Kokonaan lattialla olevat palat.
  .lattialla:
    LDA.W #!DR_LattiaY+!DR_Siirto-8
    SEC
    SBC.B !DR_KameraY
    CMP.W #$00E0
    BCS .valmis
    XBA
    STA.B !DR_Apu
    LDX.W #$0002
  .lattiapala:
    CPY.W #$01FC
    BCS .valmis
    LDA.W V2_DR_MaaKuva,X
    BEQ .seuraavaLattialla
    STA.W OAMLow+2,Y
    LDA.W V2_DR_MaaX,X
    SEC
    SBC.B !DR_KameraX
    CMP.W #$0100
    BCS .lattiaReunassa
-   ORA.B !DR_Apu
    STA.W OAMLow,Y
    INY #4
  .seuraavaLattialla:
    INX
    INX
    CPX.W #(!DR_Lattialla+1)*2
    BNE .lattiapala
    RTS
  .lattiaReunassa:
    CMP.W #-$000F
    BCC .seuraavaLattialla
    JSR .vasenReuna
    BRA -

; Johdon osat lasketaan vuororuuduin, joten nopeassa liikkeessä niiden väliin jää aukko: riippuvan osan laskuruudulla lattian ja
; toisella ruudulla riippuvan osan reunaan. Se täytetään yhdellä palalla. X = OAM-paikka, josta jälkimmäinen osa alkaa.
  .eiTaytetta:
    RTS
  .tayte:
    CPX.B !DR_Pakko                     ; osien palat ovat OAMissa peräkkäin, jos molemmista näkyy jotain
    BEQ .eiTaytetta
    STX.B !DR_Apu
    CPY.B !DR_Apu
    BEQ .eiTaytetta
    CPY.W #$01FC
    BCS .eiTaytetta
    SEP #$20
    LDA.W OAMLow+1,X
    SEC
    SBC.W OAMLow-3,X
    STA.B !DR_Kuva
    CLC
    ADC.B #$11
    CMP.B #$23
    LDA.W OAMLow,X
    BCS +
    SBC.W OAMLow-4,X                    ; C = 0
    INC
    STA.B !DR_Apu
    CLC
    ADC.B #$11
    CMP.B #$23
    BCS ++
    LDA.B !DR_Kuva                      ; vinossa rako näkyy jo, kun |x| + |y| on 24. Se on |x + y| tai |x - y|
    ADC.B !DR_Apu                       ; C = 0
    CLC
    ADC.B #$17
    CMP.B #$2F
    BCS ++
    LDA.B !DR_Kuva
    SEC
    SBC.B !DR_Apu
    CLC
    ADC.B #$17
    CMP.B #$2F
    BCC .taynna
    BRA ++
+   SBC.W OAMLow-4,X
    STA.B !DR_Apu
++  LDA.B !DR_Apu
    CLC
    ADC.B #$30
    CMP.B #$61
    BCS .taynna                         ; välissä on näkymättömiä paloja
    LDA.B !DR_Apu
    CMP.B #$80
    ROR
    BMI +
    CLC
    ADC.W OAMLow-4,X
    BCS .taynna                         ; täytepala olisi kuvan sivureunan takana
    BRA ++
+   CLC
    ADC.W OAMLow-4,X
    BCC .taynna
++  CMP.B #$F1                          ; vasemman reunan takana oleva pala näkyisi oikeassa reunassa: sen yhdeksäs bitti puuttuu
    BCS .taynna
    STA.W OAMLow,Y
    LDA.B !DR_Kuva
    CMP.B #$80
    ROR
    CLC
    ADC.W OAMLow-3,X
    STA.W OAMLow+1,Y
    REP #$20
    LDA.W OAMLow-2,X
    STA.W OAMLow+2,Y
    INY #4
  .taynna:
    REP #$20
    RTS

; Vaakapaikan yhdeksäs bitti spritelle Y. Palauttaa paikan alimmat kahdeksan bittiä.
  .vasenReuna:
    PHX
    TYX
    PHA
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp16)
    PLA
    AND.W #$00FF
    PLX
    RTS

; Merkitsee juuri kirjoitetut spritet 16x16:ksi. OAMin yläosassa on neljä spriteä tavussa, ja aiemmat spritet jäävät ennalleen.
  .koot:
    LDA.B !DR_Pakko                     ; ensimmäinen tavu: spritestä alkaen ylöspäin
    AND.W #$000C
    LSR #2
    TAX
    LDA.L .alkutavu,X
    STA.B !DR_Kuva
    LDA.B !DR_Pakko
    LSR #4
    TAX
    LDA.W OAMStack
    SEC
    SBC.B !DR_Pakko
    BEQ .koottu
    LDA.W OAMStack
    LSR #4
    STA.B !DR_Raja
    SEP #$20
    LDA.B !DR_Kuva
-   ORA.W OAMHigh,X
    STA.W OAMHigh,X
    LDA.B #$AA
    INX
    CPX.B !DR_Raja
    BCC -
    BEQ -
    REP #$20
    LDA.W OAMStack                      ; viimeinen tavu: vain käytetyt spritet
    AND.W #$000C
    LSR #2
    TAX
    LDA.L .lopputavu,X
    LDX.B !DR_Raja
    SEP #$20
    AND.W OAMHigh,X
    STA.W OAMHigh,X
    REP #$20
  .koottu:
    RTS
  .alkutavu:
    db $AA,$A8,$A0,$80,$00
  .lopputavu:
    db $00,$03,$0F,$3F,$00

  .alas:
    dw -8,0,!DR_L|!DR_RunkoPysty, 0,0,!DR_L|!DR_RunkoPysty|!DR_X, -8,8,!DR_L|!DR_PiikkiPysty, 0,8,!DR_L|!DR_PiikkiPysty|!DR_X
  .oikealle:                            ; lattialla pistoke makaa kyljellään hieman ylempänä kuin johto, jotta se ei uppoa
    dw 0,-12,!DR_LL|!DR_RunkoVaaka, 0,-4,!DR_LL|!DR_RunkoVaaka|!DR_Y, 8,-12,!DR_LL|!DR_PiikkiVaaka, 8,-4,!DR_LL|!DR_PiikkiVaaka|!DR_Y
  .vasemmalle:
    dw -8,-12,!DR_LL|!DR_RunkoVaaka|!DR_X, -8,-4,!DR_LL|!DR_RunkoVaaka|!DR_X|!DR_Y
    dw -16,-12,!DR_LL|!DR_PiikkiVaaka|!DR_X, -16,-4,!DR_LL|!DR_PiikkiVaaka|!DR_X|!DR_Y

V2_DR_VinonLeveys:                         ; sqrt(16² - korkeus²)
    dw 16,16,16,16,15,15,15,14,14,13,12,12,11,9,8,6,0
V2_DR_VinonKuva:
    dw !DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6),!DR_LL|(!DR_Pala0+6)
    dw !DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4),!DR_LL|(!DR_Pala0+4)
    dw !DR_LL|(!DR_Pala0+2),!DR_LL|(!DR_Pala0+2),!DR_LL|(!DR_Pala0+2),!DR_LL|(!DR_Pala0+2),!DR_LL|!DR_Pala0

; Tumma johto, tai sähkön aikana valo, joka juoksee johtoa pitkin.
V2_DR_Vari:
    LDY.W #V2_DR_JohdonVarit
    LDA.L V2_DR_Sahko
    BNE +
    LDA.W NMI_FrameCounter              ; tumma väri riittää palauttaa silloin tällöin
    AND.W #$0007
    BEQ .kopioi
    RTS
+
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
    dw EnemyDropChances_Evir_EvirProjectile
    dw EnemyVulnerabilities_Powamp      ; kaikki aseet tehoavat eikä mikään jäädytä. Eviriä jääsäde vain jäädyttäisi vahingoittamatta
    dw EnemyName_Evir
V2_DR_KulmanKuva:                       ; johdon riippuvan palan kuva, kun kulma on -64...63
!i = -64
while !i < 64
    if !i < -32
        dw !DR_L|(!DR_Pala0+4)|!DR_X
    elseif !i < -10
        dw !DR_L|(!DR_Pala0+2)|!DR_X
    elseif !i < 11
        dw !DR_L|!DR_Pala0
    elseif !i < 33
        dw !DR_L|(!DR_Pala0+2)
    else
        dw !DR_L|(!DR_Pala0+4)
    endif
    !i #= !i+1
endif
warnpc !ROM_V2_DR_A0_Loppu+1

org !ROM_V2_DR_A8_Alku
!DR_P_Numero = Enemy_init0              ; 0-3. Parilliset lähestyvät Samusta vasemmalta. 0 ja 1 syöksyvät, 2 ja 3 ampuvat
!DR_P_Tila = Enemy_var0                 ; 0 leijuu, 2 varoittaa, 4 syöksyy
!DR_P_Ajastin = Enemy_var1
!DR_P_NopeusX = Enemy_var2              ; 1/256 pikseliä ruudussa
!DR_P_NopeusY = Enemy_var3
!DR_P_Lahella = Enemy_var4              ; Samus on lähellä tai power bomb räjähtää: osumat tarkistetaan joka ruudulla
!DR_P_Huippu = $0180
!DR_P_Kiihtyvyys = $0018               ; joka toisella ruudulla

V2_DR_PieniInit:
    LDX.W EnemyIndex
    LDA.W #$0E00                        ; laatat ja väripaletti 7 ovat ladattuina alkutanssia varten
    STA.W Enemy_palette,X
    STZ.W Enemy_GFXOffset,X
    LDA.W #V2_DR_PieniOikealle
    STA.W Enemy_spritemap,X
    LDA.W #!V2_DR_PienenVali-(3*!V2_DR_PienenPorrastus)
    LDY.W !DR_P_Numero,X
    BEQ +
-   CLC
    ADC.W #!V2_DR_PienenPorrastus
    DEY
    BNE -
+   STA.W !DR_P_Ajastin,X
    RTL

V2_DR_PieniMain:                        ; tietopankki on jo tämä
    LDX.W EnemyIndex
    JSR .osuttavuus
    LDA.W !DR_P_Tila,X
    BNE +
    JSR .leijuu
    BRA .liiku
+   CMP.W #$0002
    BNE +
    JSR .varoittaa
    BRA .liiku
+   JSR .syoksyy
  .liiku:
    LDX.W EnemyIndex
    LDA.W !DR_P_NopeusX,X
    XBA
    STA.B DP_Temp12
    AND.W #$FF00
    CLC
    ADC.W Enemy_XSubPosition,X
    STA.W Enemy_XSubPosition,X
    LDA.B DP_Temp12
    AND.W #$00FF                        ; C säilyy
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   ADC.W Enemy_XPosition,X
    STA.W Enemy_XPosition,X
    LDA.W !DR_P_NopeusY,X
    XBA
    STA.B DP_Temp12
    AND.W #$FF00
    CLC
    ADC.W Enemy_YSubPosition,X
    STA.W Enemy_YSubPosition,X
    LDA.B DP_Temp12
    AND.W #$00FF
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   ADC.W Enemy_YPosition,X
    STA.W Enemy_YPosition,X
    RTL

; Osumien tarkistus on pelin raskain osa vihollista kohti. Se tehdään joka ruudulla vain, kun Samus on lähellä, ja vuororuuduin, kun
; Samuksen ammuksia on ilmassa: ammus ei ehdi vihollisen läpi kahdessa ruudussa. Läheisyys tutkitaan vuororuuduin, kun suuntaa ei lasketa.
  .osuttavuus:
    LDA.W !DR_P_Numero,X
    EOR.W NMI_FrameCounter
    LSR
    BCC .tutki
    LDA.W !DR_P_Lahella,X
    BNE .osuttava
  .eiOsuttava:
    LDA.W Enemy_properties,X
    ORA.W #$0400
    STA.W Enemy_properties,X
    RTS
  .tutki:
    LDA.W Enemy_XPosition,X
    SBC.W SamusXPosition                ; C = 0
    CLC
    ADC.W #$0029
    CMP.W #$0051
    BCS +
    LDA.W Enemy_YPosition,X
    SBC.W SamusYPosition                ; C = 0
    CLC
    ADC.W #$0039
    CMP.W #$0071
    BCC .lahella
+   LDA.W PowerBombExplosionStatus
    BNE .lahella
    STZ.W !DR_P_Lahella,X
    LDA.W SamusProjectile_ProjectileCounter
    ORA.W SamusProjectile_BombCounter
    BEQ .eiOsuttava
  .osuttava:
    LDA.W Enemy_properties,X
    AND.W #$FBFF
    STA.W Enemy_properties,X
    RTS
  .lahella:
    LDA.W #$0001
    STA.W !DR_P_Lahella,X
    BRA .osuttava

  .leijuu:
    LDA.W !DR_P_Numero,X                ; suunta ja vauhti lasketaan vuororuuduin
    EOR.W NMI_FrameCounter
    LSR
    BCC +
    JSR .katso
    JSR .lahesty
+   LDA.L V2_Pimea                      ; mustassa huoneessa ei hyökätä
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
    STA.W Enemy_spritemap,X
    RTS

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
    dw -$0038,$0038,-$0046,$0046        ; kamera on Samuksen edellä: kauempana ampuva olisi puoliksi kuvan ulkopuolella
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

; Pelin oma piirto veisi neljältä pieneltä Draygonilta noin kymmenesosan ruudun ajasta. Tämä tekee saman noin neljänneksessä siitä.
V2_DR_PiirraPienet:
    PHB
    PHK
    PLB
    LDX.W #$0100                        ; SpawnEnemy löysi aina ensimmäiset vapaat paikat, 4-7
  .vihollinen:
    LDA.W Enemy_ID,X
    CMP.W #V2_DR_Pieni
    BNE +
    PHX
    JSR .piirra
    PLX
+   TXA
    CLC
    ADC.W #$0040
    TAX
    CPX.W #$0200
    BNE .vihollinen
    PLB
    RTL

  .piirra:
    LDA.W Enemy_YPosition,X
    SEC
    SBC.W Layer1YPosition
    CLC
    ADC.W #$000C                        ; ylempänä pää näkyisi kuvan alareunassa
    CMP.W #$00F4
    BCS .ohi
    SBC.W #$000B                        ; C = 0
    STA.B DP_Temp12
    LDA.W Enemy_XPosition,X
    SEC
    SBC.W Layer1XPosition
    CLC
    ADC.W #$0018
    CMP.W #$0130
    BCS .ohi
    SBC.W #$0017
    STA.B DP_Temp14
    LDA.W Enemy_shakeTimer,X
    BEQ +
    DEC.W Enemy_shakeTimer,X
    AND.W #$0001
    ASL
    DEC
    CLC
    ADC.B DP_Temp14
    STA.B DP_Temp14
+   LDY.W Enemy_spritemap,X
    LDA.W OAMStack
    CMP.W #$01D0
    BCS .ohi
    LDA.B DP_Temp14
    SEC
    SBC.W #$0014
    CMP.W #$00D8
    BCS +
    LDA.W Enemy_flashTimer,X
    BNE .osuma
    JMP .nopea
+   LDA.W #$FFFF                        ; osa on kuvan sivun ulkopuolella
    BRA .varovasti
  .ohi:
    RTS
  .osuma:                               ; vilkkuu valkoisena
    LDA.W NumberOfTimesMainEnemyRoutineExecuted
    AND.W #$0002
    BNE +
    JMP .nopea
+   LDA.W #$F1FF

; Hitaampi piirto: jokaisen palan reunat tutkitaan. A = värin maski. Piiloon jäävä pala menee kuvan alapuolelle, jotta OAM-paikat ja
; siten koot ovat samat kuin nopeassa piirrossa.
  .varovasti:
    STA.B DP_Temp18
    LDA.B DP_Temp12
    XBA
    AND.W #$FF00
    SEC
    SBC.W #$2000
    STA.B DP_Temp12
    LDA.B DP_Temp14
    SEC
    SBC.W #$0020
    STA.B DP_Temp14
    LDX.W OAMStack
    LDA.W #$0006
    STA.B DP_Temp1A
  .pala:
    LDA.W $0000,Y
    AND.W #$FF00
    CLC
    ADC.B DP_Temp12
    STA.B DP_Temp1C
    LDA.W $0000,Y
    AND.W #$00FF
    CLC
    ADC.B DP_Temp14
    CMP.W #$0100
    BCS .reunassa
-   ORA.B DP_Temp1C
    STA.W OAMLow,X
    LDA.W $0002,Y
    AND.B DP_Temp18
    STA.W OAMLow+2,X
    INX #4
    INY #4
    DEC.B DP_Temp1A
    BNE .pala
    TXA
    STA.W OAMStack
    SEC
    SBC.W #$0018
    TAX
    JMP .koko
  .reunassa:
    CMP.W #-$000F
    BCS +
    LDA.W #$F000
    STA.B DP_Temp1C
    BRA -
+   PHA
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp16)
    PLA
    AND.W #$00FF
    BRA -

  .nopea:
    LDA.B DP_Temp12
    XBA
    AND.W #$FF00
    ORA.B DP_Temp14
    SEC
    SBC.W #$2020
    STA.B DP_Temp16
    LDX.W OAMStack
    CLC
    !i = 0
    while !i < 6
        LDA.W $0000+(!i*4),Y
        ADC.B DP_Temp16
        STA.W OAMLow+(!i*4),X
        LDA.W $0002+(!i*4),Y
        STA.W OAMLow+2+(!i*4),X
        CLC
        !i #= !i+1
    endif
    TXA
    ADC.W #$0018
    STA.W OAMStack
  .koko:
    TXA                                 ; kaikki kuusi ovat 16x16
    AND.W #$000C
    TAY
    TXA
    LSR #4
    TAX
    LDA.W .koot,Y
    ORA.W OAMHigh,X
    STA.W OAMHigh,X
    LDA.W .koot+2,Y
    ORA.W OAMHigh+2,X
    STA.W OAMHigh+2,X
    RTS
  .koot:
    dd $00000AAA,$00002AA8,$0000AAA0,$0002AA80

macro DR_Koottava(laatta,x,y)
    dw (<laatta>-$D0)*$20
    db (<x>)+8,(<y>)+8
endmacro
macro DR_KokoaTavut(tavu)               ; rivi yhteen laattaan: 1 = vasen, 0 = oikea
    SEP #$20
    !i = 0
    while !i < 4
        LDA.L V2_DR_Koottu+(!i&1)+((!i&2)*8),X
        AND.B !DR_K_Maski+<tavu>
        ORA.B !DR_K_Tasot+(!i*2)+<tavu>
        STA.L V2_DR_Koottu+(!i&1)+((!i&2)*8),X
        !i #= !i+1
    endif
    REP #$20
endmacro
V2_DR_PieniVasemmalle:
macro DR_Pala(x,y,laatta,kaanto)        ; paikat ovat 32 pikseliä suurempina, jotta summa ei vuoda tavusta toiseen. Paletti on 7
    dw (((<y>)+$20)<<8)|((<x>)+$20),$2E00|(<kaanto><<14)|<laatta>
endmacro
; Pää on kaksi 16x16-spriteä pelin omista laatoista. Alaosa on neljä: se kootaan yhdeksi kuvaksi, jotta päällekkäiset palat eivät
; täytä juovia. Näin pieni Draygon vie juovalta neljä laattaa eikä yhdeksää.
    %DR_Pala(-$10,-20,$D0,0)
    %DR_Pala($00,-20,$D2,0)
    %DR_Pala(-$0E,-4,!DR_PienenLaatta,0)
    %DR_Pala($02,-4,!DR_PienenLaatta+2,0)
    %DR_Pala(-$0E,12,!DR_PienenLaatta+4,0)
    %DR_Pala($02,12,!DR_PienenLaatta+6,0)
V2_DR_PieniOikealle:
    %DR_Pala($00,-20,$D0,1)
    %DR_Pala(-$10,-20,$D2,1)
    %DR_Pala(-$02,-4,!DR_PienenLaatta,1)
    %DR_Pala(-$12,-4,!DR_PienenLaatta+2,1)
    %DR_Pala(-$02,12,!DR_PienenLaatta+4,1)
    %DR_Pala(-$12,12,!DR_PienenLaatta+6,1)

; Kokoaa ROMin Evirin vartalosta ja pyrstöstä 32x32 pikselin kuvan kahdessa asennossa: toisessa pyrstö on kaksi pikseliä alempana.
; Kestää muutaman ruudun, joten se tehdään huoneeseen tultaessa.
!DR_K_Lahde = DP_Temp12                 ; 24 bittiä
!DR_K_Rivi = DP_Temp16
!DR_K_Sarake = DP_Temp18                ; laatan sarake * $20, -$20 = kuvan vasemmalla puolella
!DR_K_Siirto = DP_Temp1A
!DR_K_Kohde = DP_Temp1C
!DR_K_Asento = DP_Temp1E                ; 0 tai $200
!DR_K_Tasot = DP_Temp20                 ; neljä bittitasoa, 16 bittiä kukin
!DR_K_Maski = DP_Temp28
V2_DR_KokoaPieni:
    PHB
    PHK
    PLB
    LDX.W #$03FE
    LDA.W #$0000
-   STA.L V2_DR_Koottu,X
    DEX
    DEX
    BPL -
    LDA.W #Tiles_Evir>>16
    STA.B !DR_K_Lahde+2
    STZ.B !DR_K_Asento
  .asento:
    LDY.W #$0000
  .pala:
    LDA.W .palat,Y
    CLC
    ADC.W #Tiles_Evir
    STA.B !DR_K_Lahde
    LDA.W .palat+2,Y
    AND.W #$0007
    STA.B !DR_K_Siirto
    LDA.W .palat+2,Y
    AND.W #$00F8
    ASL #2
    SEC
    SBC.W #$0020
    STA.B !DR_K_Sarake
    LDA.W .palat+3,Y
    AND.W #$00FF
    SEC
    SBC.W #$0008
    CPY.W #.vartalo-.palat
    BCS +
    LDX.B !DR_K_Asento
    BEQ +
    INC
    INC
+   STA.B !DR_K_Rivi
    PHY
    LDY.W #$0000
  .rivi:
    LDA.B !DR_K_Rivi
    CMP.W #$0020
    BCC +
    JMP .ohi
+   AND.W #$0007
    ASL
    ORA.B !DR_K_Asento
    STA.B !DR_K_Kohde
    LDA.B !DR_K_Rivi
    AND.W #$0008
    ASL #5
    TSB.B !DR_K_Kohde
    LDA.B !DR_K_Rivi
    AND.W #$0010
    ASL #3
    TSB.B !DR_K_Kohde
    LDA.B [!DR_K_Lahde],Y
    LDX.W #$0000
    JSR .tasot
    PHY
    TYA
    CLC
    ADC.W #$0010
    TAY
    LDA.B [!DR_K_Lahde],Y
    PLY
    LDX.W #$0004
    JSR .tasot
    LDA.B !DR_K_Tasot
    ORA.B !DR_K_Tasot+2
    ORA.B !DR_K_Tasot+4
    ORA.B !DR_K_Tasot+6
    STA.B !DR_K_Maski
    LDX.B !DR_K_Siirto
    BEQ +
-   LSR.B !DR_K_Tasot
    LSR.B !DR_K_Tasot+2
    LSR.B !DR_K_Tasot+4
    LSR.B !DR_K_Tasot+6
    LSR.B !DR_K_Maski
    DEX
    BNE -
+   LDA.B !DR_K_Maski
    EOR.W #$FFFF
    STA.B !DR_K_Maski
    LDA.B !DR_K_Sarake
    BMI +
    ORA.B !DR_K_Kohde
    TAX
    %DR_KokoaTavut(1)
+   LDA.B !DR_K_Sarake
    CLC
    ADC.W #$0020
    CMP.W #$0080
    BCS .ohi
    ORA.B !DR_K_Kohde
    TAX
    %DR_KokoaTavut(0)
  .ohi:
    INC.B !DR_K_Rivi
    INY
    INY
    CPY.W #$0010
    BEQ +
    JMP .rivi
+   PLY
    INY #4
    CPY.W #.loppu-.palat
    BEQ +
    JMP .pala
+   LDA.B !DR_K_Asento
    BNE +
    LDA.W #$0200
    STA.B !DR_K_Asento
    JMP .asento
+   PLB
    RTL
  .tasot:                               ; kaksi bittitasoa sanoiksi, joissa pikselit ovat ylätavussa
    PHA
    XBA
    AND.W #$FF00
    STA.B !DR_K_Tasot,X
    PLA
    AND.W #$FF00
    STA.B !DR_K_Tasot+2,X
    RTS
  .palat:                               ; paikka Evirin laatoissa, x + 8 ja y + 8. Takimmaisesta etummaiseen
    %DR_Koottava($F5,14,11)
    %DR_Koottava($F6,14,19)
    %DR_Koottava($DC,16,6)
    %DR_Koottava($DD,24,6)
    %DR_Koottava($EC,16,14)
    %DR_Koottava($ED,24,14)
    %DR_Koottava($D8,18,-1)
    %DR_Koottava($D9,26,-1)
    %DR_Koottava($E8,18,7)
    %DR_Koottava($E9,26,7)
  .vartalo:                             ; ei liiku
    %DR_Koottava($D4,-2,0)
    %DR_Koottava($D5,6,0)
    %DR_Koottava($E5,6,8)
    %DR_Koottava($D6,14,0)
    %DR_Koottava($D7,22,0)
    %DR_Koottava($E6,14,8)
  .loppu:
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
V2_DR_AmmuksenKuva:                     ; pelin oma muoto, ei DR_Palan: 2x2 laattaa, keskikohta ammuksen paikassa
    dw $0001
    dw $81F8 : db $F8 : dw $20DE
warnpc !ROM_V2_DR_8D_Loppu+1
