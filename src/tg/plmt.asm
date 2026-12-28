; Training Groundsin omat PLM:t: X-Ray-ovi, este, maalitaulu ja paluureitti.
;
; Tekniikan rutiini ohjaa niitä muuttujilla, ja lähtöviiva palauttaa ne alkutilaan, kun tekniikka nollaa muuttujat.

TGP_Hyokkays = !TG_TekniikanMuisti+$36   ; 1 = charge-hyökkäys on käynnissä
TGP_Taulut  = !TG_TekniikanMuisti+$38    ; bitit: osutut taulut
TGP_Esilla  = !TG_TekniikanMuisti+$3A    ; bitit: näkyvät taulut
TGP_Kiinni  = !TG_TekniikanMuisti+$3C    ; 1 = X-Ray-ovi on sulkeutunut Samuksen päälle
TGP_Auki    = !TG_TekniikanMuisti+$3E    ; 1 = esteet ja X-Ray-ovi ovat auki, 2 = vain esteet

!TG_XrayOvi_Viive = 20          ; ruutuja oviaukossa ennen sulkeutumista
!TG_EsteLaatta = $8334          ; vaalea kivi, Samuksen takana

pushpc
org !ROM_TG_84_Alku

; === X-Ray-ovi: sulkeutuu Samuksen päälle ===================================
; Kun Samus on puoliksi kiinteän lohkon sisällä, hän ei putoa. Jos X-Ray loppuu kesken kyykyssä tehdyn käännöksen, peli nostaa
; hänet seisomaan 5 pikseliä ylemmäs eikä tarkista törmäystä (Set_NonXray_SamusPose), mutta kyykistyminen ei laske takaisin.
;
; Ovi on kartalla neljä päällekkäistä merkkiä 'o': rinne, jonka BTS 01 tarkoittaa, että vasen puolisko on ilmaa ja oikea kiinteä.
; Siksi Samus pääsee vain 8 pikselin syvyyteen, ja vasemmalle kävelemällä pääsee aina pois. BTS ei muutu.
TG_PLM_XrayOvi:
    dw RTS_84B3CF, TGP_Lista_OviAuki

TGP_Lista_OviAuki:
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_OviAuki
    dw $0001, TGP_Kuva_OviAuki
    dw Instruction_PLM_Sleep

TGP_Lista_OviKiinni:
    dw Instruction_PLM_ClearPreInstruction
    dw $0002, TGP_Kuva_Ovi2
    dw Instruction_PLM_QueueSound_Y_Lib3_Max6 : db $08
    dw $0002, TGP_Kuva_Ovi1
    dw $0002, TGP_Kuva_Ovi0
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_OviKiinni
    dw $0001, TGP_Kuva_OviKiinni
    dw Instruction_PLM_Sleep

TGP_Lista_OviAukeaa:
    dw Instruction_PLM_ClearPreInstruction
    dw Instruction_PLM_QueueSound_Y_Lib3_Max6 : db $07
    dw $0004, TGP_Kuva_Ovi0
    dw $0004, TGP_Kuva_Ovi1
    dw $0004, TGP_Kuva_Ovi2
    dw Instruction_PLM_GotoY, TGP_Lista_OviAuki

TGP_Lista_OviPois:                              ; tehtävä on tehty: läpi pääsee kävelemällä
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_Auki
    dw Instruction_PLM_QueueSound_Y_Lib3_Max6 : db $07
    dw $0001, TGP_Kuva_Tyhja
    dw Instruction_PLM_Sleep

; Pelin sinisen oven kuvat, mutta kaikki neljä lohkoa ovat koko ajan kiinteitä, eikä ammus avaa niitä.
TGP_Kuva_OviAuki:
    dw $8004, $10FF, $10FF, $10FF, $10FF, $0000
TGP_Kuva_OviKiinni:
    dw $8004, $800C, $802C, $882C, $880C, $0000
TGP_Kuva_Ovi0:
    dw $8004, $800D, $802D, $882D, $880D, $0000
TGP_Kuva_Ovi1:
    dw $8004, $800E, $802E, $882E, $880E, $0000
TGP_Kuva_Ovi2:
    dw $8004, $800F, $802F, $882F, $880F, $0000

; X = PLM. Samus on oviaukossa, kun hänen keskikohtansa on oven sarakkeessa ja riveillä eikä hän ole pallona.
TGP_Esi_OviAuki:
    LDA.L TGP_Auki
    DEC
    BEQ .pois
    LDA.W SamusYRadius
    CMP.W #16
    BCC .poissa
    JSR TGP_Etaisyys
    CMP.W #16
    BCS .poissa
    LDA.W PLM_YBlock
    ASL #4
    SEC
    SBC.W SamusYPosition
    EOR.W #$FFFF                                ; Samuksen y oven yläreunasta alaspäin, miinus yksi
    CMP.W #64
    BCS .poissa
    INC.W PLM_Vars,X
    LDA.W PLM_Vars,X
    CMP.W #!TG_XrayOvi_Viive
    BCC .paluu
    LDA.W #$0001
    STA.L TGP_Kiinni
    LDA.W #TGP_Lista_OviKiinni
    BRA TGP_Listaan
  .poissa:
    STZ.W PLM_Vars,X
  .paluu:
    RTS
  .pois:
    LDA.W #TGP_Lista_OviPois
    BRA TGP_Listaan

; Aukeaa, kun Samus on yli laatan päässä oven vasemmalla puolella tai kun tehtävä on tehty.
TGP_Esi_OviKiinni:
    LDA.L TGP_Auki
    DEC
    BEQ .pois
    JSR TGP_Etaisyys
    CMP.W #-16
    BPL .paluu
    LDA.W #$0000
    STA.L TGP_Kiinni
    LDA.W #TGP_Lista_OviAukeaa
    BRA TGP_Listaan
  .pois:
    LDA.W #$0000
    STA.L TGP_Kiinni
    LDA.W #TGP_Lista_OviPois
TGP_Listaan:
    STZ.W PLM_Vars,X
    STA.W PLM_InstListPointers,X
    LDA.W #1
    STA.L PLMExtra_InstructionTimers,X
TGP_Paluu:
TGP_Esi_OviKiinni_paluu:
    RTS

; Palauttaa A = Samuksen keskikohta PLM:n vasemmasta reunasta pikseleinä, negatiivinen vasemmalla.
TGP_Etaisyys:
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    ASL #4
    SEC
    SBC.W SamusXPosition
    EOR.W #$FFFF
    INC
    RTS

; Auki oleva ovi tai este: lähtöviiva sulkee. Listan ensimmäinen sana on X-Ray-ovella ja esteellä sama rakenne.
TGP_Esi_Auki:
    LDA.L TGP_Auki
    BNE TGP_Paluu
    LDA.W PLM_IDs,X
    CMP.W #TG_PLM_XrayOvi
    BNE +
    LDA.W #TGP_Lista_OviAuki
    BRA TGP_Listaan
+   LDA.W #TGP_Lista_EsteKiinni
    BRA TGP_Listaan

; === Este: neljä laattaa korkea pylväs, joka poistuu, kun TGP_Auki on 1 =====
TG_PLM_Este:
    dw RTS_84B3CF, TGP_Lista_EsteKiinni

TGP_Lista_EsteKiinni:
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_Este
    dw TGP_Palat, TGP_Kuva_Este4
    dw $0001, TGP_Kuva_Kivi
    dw Instruction_PLM_Sleep

TGP_Lista_EsteAukeaa:
    dw Instruction_PLM_ClearPreInstruction
    dw Instruction_PLM_QueueSound_Y_Lib3_Max6 : db $0E
    dw TGP_Palat, TGP_Kuva_Este3
    dw $0006, TGP_Kuva_Kivi
    dw TGP_Palat, TGP_Kuva_Este2
    dw $0006, TGP_Kuva_Kivi
    dw TGP_Palat, TGP_Kuva_Este1
    dw $0006, TGP_Kuva_Kivi
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_Auki
    dw TGP_Palat, TGP_Kuva_Tyhja
    dw $0001, TGP_Kuva_TauluPiilossa            ; ylin laatta tyhjänä
    dw Instruction_PLM_Sleep

; Pelin oma piirto ei siirry taustakartan alkuun kesken pystypylvään, vaan jatkaa sen yli, jos pylväs ylittää 16 rivin rajan:
; alaosa jäisi näkyviin ja kello saisi roskaa. Siksi laatat piirretään yksitellen. Listan seuraava kuva on vain ylin laatta.
; X = PLM, Y = osoitin kuvaan ($8004, neljä laattaa).
TGP_Palat:
    LDA.W $0000,Y
    INY
    INY
    PHY
    STA.L PLMExtra_DrawInstructionPointers,X
    PHA
    JSR Process_PLM_Draw_Instruction            ; kentän lohkot
    LDX.W PLM_Index
    JSL Calculate_PLM_Block_Coordinates
    LDA.W #CustomDrawInst_NumberOfBlocks
    STA.L PLMExtra_DrawInstructionPointers,X
    LDA.W #$0001
    STA.W CustomDrawInst_NumberOfBlocks
    STZ.W CustomDrawInst_Terminator
    PLY
    LDA.W #$0004
  .laatta:
    PHA
    INY
    INY
    PHY
    LDA.W $0000,Y
    STA.W CustomDrawInst_PLMBlock
    LDX.W PLM_Index
    JSR DrawPLM_HardCoded
    INC.W PLM_YBlock
    PLY
    PLA
    DEC
    BNE .laatta
    LDX.W PLM_Index
    PLY
    RTS

TGP_Kuva_Kivi:
    dw $0001, !TG_EsteLaatta, $0000
TGP_Kuva_Este4:
    dw $8004, !TG_EsteLaatta, !TG_EsteLaatta, !TG_EsteLaatta, !TG_EsteLaatta, $0000
TGP_Kuva_Este3:
    dw $8004, !TG_EsteLaatta, !TG_EsteLaatta, !TG_EsteLaatta, $00FF, $0000
TGP_Kuva_Este2:
    dw $8004, !TG_EsteLaatta, !TG_EsteLaatta, $00FF, $00FF, $0000
TGP_Kuva_Este1:
    dw $8004, !TG_EsteLaatta, $00FF, $00FF, $00FF, $0000
TGP_Kuva_Tyhja:
    dw $8004, $00FF, $00FF, $00FF, $00FF, $0000

TGP_Esi_Este:
    LDA.L TGP_Auki
    BNE +
    RTS
+   LDA.W #TGP_Lista_EsteAukeaa
    JMP TGP_Listaan

; === Maalitaulu: spiraali, johon charge-hyökkäyksen on osuttava =============
; Hyökkäysten ammukset kulkevat lohkojen läpi eivätkä törmää mihinkään, joten taulu vertaa itse niiden paikkaan.
; PLM:n arvo on taulun bitti (yksi bitti 0001-8000). Taulu on näkyvissä, kun sen bitti on muuttujassa TGP_Esilla.
!TG_TauluSade = 14              ; osuma, kun ammuksen keskikohta on enintään näin kaukana taulun keskeltä (x ja y)

TG_PLM_Taulu:
    dw RTS_84B3CF, TGP_Lista_TauluPiilossa

TGP_Lista_TauluPiilossa:
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_Taulu
    dw $0001, TGP_Kuva_TauluPiilossa
    dw Instruction_PLM_Sleep
TGP_Lista_TauluEsilla:
    dw $0001, TGP_Kuva_TauluEsilla
    dw Instruction_PLM_Sleep
TGP_Lista_TauluOsuma:
    dw Instruction_PLM_QueueSound_Y_Lib2_Max6 : db $09
    dw $0001, TGP_Kuva_TauluOsuma
    dw Instruction_PLM_Sleep

TGP_Kuva_TauluPiilossa:
    dw $0001, $00FF, $0000
TGP_Kuva_TauluEsilla:
    dw $0001, $01AF, $0000
TGP_Kuva_TauluOsuma:
    dw $0001, $0315, $0000

TGP_TauluListat:
    dw TGP_Lista_TauluPiilossa, TGP_Lista_TauluEsilla, TGP_Lista_TauluOsuma

; PLM_Vars = piirretty tila * 2: 0 piilossa, 2 esillä, 4 osuttu.
TGP_Esi_Taulu:
    LDY.W #$0000
    LDA.L TGP_Esilla
    AND.W PLM_RoomArgs,X
    BEQ .tila
    LDA.L TGP_Hyokkays
    BEQ +
    JSR .osuma
+   LDY.W #$0002
    LDA.L TGP_Taulut
    AND.W PLM_RoomArgs,X
    BEQ .tila
    LDY.W #$0004
  .tila:
    TYA
    CMP.W PLM_Vars,X
    BEQ .paluu
    STA.W PLM_Vars,X
    LDA.W TGP_TauluListat,Y
    STA.W PLM_InstListPointers,X
    LDA.W #1
    STA.L PLMExtra_InstructionTimers,X
  .paluu:
    RTS

  .osuma:
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    ASL #4
    CLC
    ADC.W #8
    STA.B DP_Temp12
    LDA.W PLM_YBlock
    ASL #4
    CLC
    ADC.W #8
    STA.B DP_Temp14
    LDY.W #$0006
-   LDA.W SamusProjectile_Types,Y
    BEQ +
    LDA.W SamusProjectile_XPositions,Y
    SEC
    SBC.B DP_Temp12
    CLC
    ADC.W #!TG_TauluSade
    CMP.W #!TG_TauluSade*2+1
    BCS +
    LDA.W SamusProjectile_YPositions,Y
    SEC
    SBC.B DP_Temp14
    CLC
    ADC.W #!TG_TauluSade
    CMP.W #!TG_TauluSade*2+1
    BCS +
    LDA.L TGP_Taulut
    ORA.W PLM_RoomArgs,X
    STA.L TGP_Taulut
    RTS
+   DEY
    DEY
    BPL -
    RTS

; === Paluureitti: laatat, jotka ovat toisin maalin jälkeen ======
; PLM:n arvo on kaksi peräkkäistä luetteloa pankissa !TG_TiedotPankki (tyokalut/tg.py, asetus "paluu"): laatat
; TG_Paluulla-arvolla 1 ja 0. Lähtöviiva nollaa muuttujan, ja kartan omat laatat palaavat, myös särkyneet (TG_PaluuKierros).
; BTS ei muutu, joten kartan lohkot toimivat sen jälkeen ennallaan.
TG_PLM_Paluu:
    dw TGP_Alusta_Paluu, TGP_Lista_Paluu

; Y = PLM. Peli pitää vapaaseen tilaan tehtyjä PLM:iä esineinä ja sekoaa X-Rayssa, jos arvo on yli $7FFF
; (Load_Item_and_Room_Special_Xray_Blocks). Siksi tunnus vaihtuu pelin omaan.
TGP_Alusta_Paluu:
    LDA.W #PLMEntries_nothing
    STA.W PLM_IDs,Y
    LDA.W #$0000
    STA.W PLM_Vars,Y
    RTS

TGP_Lista_Paluu:
    dw Instruction_PLM_PreInstruction_inY, TGP_Esi_Paluu
    dw Instruction_PLM_Sleep

; PLM_Vars = piirretty tila. Alusta alkavassa huoneessa ei piirretä mitään.
TGP_Esi_Paluu:
    LDA.L TG_PaluuKierros                       ; parillinen
    ORA.L TG_Paluulla
    CMP.W PLM_Vars,X
    BEQ .paluu
    STA.W PLM_Vars,X
    LDA.W PLM_RoomArgs,X                        ; lista on huoneen tietojen pankissa: määrä, laatat ja sama kartan omista laatoista
    TAX
    LDA.L !TG_TiedotPankki,X
    ASL
    STA.B DP_Temp12                             ; laattojen tavut
    TXA
    CLC
    ADC.B DP_Temp12
    TAX                                         ; viimeinen laatta. Pinossa lista kasvaa alaspäin
    LDA.L TG_PaluuKierros
    ORA.L TG_Paluulla
    LSR
    BCS +
    TXA
    ADC.B DP_Temp12
    INC
    INC
    TAX
+   PEA.W $0000                                 ; pino näkyy pankissa $84, joten piirto lukee listan sieltä
    LDA.B DP_Temp12
    LSR
    TAY
-   LDA.L !TG_TiedotPankki,X
    PHA
    DEX
    DEX
    DEY
    BNE -
    LDA.L !TG_TiedotPankki,X
    PHA
    LDX.W PLM_Index
    TSC
    INC
    STA.L PLMExtra_DrawInstructionPointers,X
    JSR .vapauta
    JSR Process_PLM_Draw_Instruction
    LDX.W PLM_Index
    JSL Calculate_PLM_Block_Coordinates
    JSR DrawPLM_HardCoded
    LDX.W PLM_Index
    LDA.W #InstList_PLM_DefaultPLMDrawInstruction
    STA.L PLMExtra_DrawInstructionPointers,X
    PLA                                         ; laattoja, sitten laatat ja nolla
    INC
    ASL
    STA.B DP_Temp12
    TSC
    CLC
    ADC.B DP_Temp12
    TCS
  .paluu:
    RTS

; Murenevat lohkot, jotka särkyivät juuri ennen maalia, palautuisivat hetken päästä paluureitin päälle. Siksi näiden laattojen
; muut PLM:t poistetaan. X säilyy. DP_Temp12 = laattojen tavut
  .vapauta:
    LDA.B DP_Temp12
    CLC
    ADC.W PLM_BlockIndices,X
    STA.B DP_Temp12
    LDY.W #$004E
-   LDA.W PLM_IDs,Y
    BEQ +
    CMP.W #PLMEntries_nothing                   ; toinen paluureitti
    BEQ +
    LDA.W PLM_BlockIndices,Y
    CMP.W PLM_BlockIndices,X
    BCC +
    CMP.B DP_Temp12
    BCS +
    LDA.W #$0000
    STA.W PLM_IDs,Y
+   DEY
    DEY
    BPL -
    RTS

; === Pelin portti: yläosa kiinteäksi =========================================
; X = portin PLM, säilyy. Huoneen alussa portin yläosa on kiinteä, mutta uudestaan sulkeutuneena ammuttava: silloin säde pysähtyisi
; siihen eikä gate glitch onnistuisi.
TGP_PortinYlaosa:
    PHX
    LDA.W PLM_BlockIndices,X
    TAX
    LDA.L LevelData,X
    AND.W #$0FFF
    ORA.W #$8000
    STA.L LevelData,X
    PLX
    RTL

warnpc !ROM_TG_84_Loppu+1
pullpc
