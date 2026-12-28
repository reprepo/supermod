; Vesi tai laava huoneessa tai kuuma huone, kartan asetus "vesi RIVI", "laava RIVI" tai "kuuma".
;
; Pelin oma vesi piirtyy BG3:lle, jossa ovat harjoituksen tekstit. Siksi käytössä on vain sen fysiikka: peli vertaa Samuksen
; paikkaa muuttujaan FX_YPosition. Vesi näkyy siitä, että pinnan alapuolelle lisätään sinistä (HDMA rekisteriin $2132).
; Laava on samanlainen: pelin oma fysiikka ja energian kuluminen muuttujasta FX_LavaAcidYPosition, ja sävy on punainen.
; Kuumassa huoneessa vahinko ja Samuksen hehku tulevat pelin omasta paletti-oliosta, ja sävy peittää koko kuvan.

!TGV_VesiHUD   = 32             ; HUDin ruuturivit, joiden päälle väri ei tule
!TGV_VesiSini  = $88            ; sininen 8 ja ...
!TGV_VesiVihrea = $43           ; ... vihreä 3
!TGV_LaavaPuna = $2E            ; punainen 14 ja ...
!TGV_LaavaVihrea = $43          ; ... vihreä 3
!TGV_ReunaRiveja = 3            ; BG3-rivit, jotka jäävät tekstirivien (naytto.asm) ulkopuolelle mutta näkyvät kuvassa
!TGV_VesiKoko  = 16             ; tavua taulukossa
!TGV_Laava     = $0002          ; FX_Type
!TGV_Vesi      = $0006
!TGV_KuumaPuna = $28            ; punainen 8 ja ...
!TGV_KuumaVihrea = $42          ; ... vihreä 2

org TG_PaluunLoppu

; Huoneen ensimmäinen ruutu. Huoneen lataus on nollannut pelin veden ja poistanut vanhat HDMA-oliot.
TG_AlustaVesi:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Vesi,X
    AND.W #!TGT_Kuuma-1
    STA.L TG_Vesi
    BNE +
    RTL
+   LDA.W #$0000
    STA.L TG_KuumaEnergia
    LDA.L !TG_TiedotPankki+!TGT_Vesi,X
    BMI +
    BIT.W #!TGT_Kuuma
    BEQ .vesi
    LDY.W #PaletteFXObjects_Norfair1_Tourian1
    JSL Spawn_PaletteFXObject
    BRA .savy
  .vesi:
    STA.W FX_YPosition
    LDA.W #!TGV_Vesi
    BRA ++
+   LDA.L TG_Vesi
    STA.W FX_LavaAcidYPosition
    LDA.W #!TGV_Laava
++  STA.W FX_Type
    STZ.W FX_LiquidOptions
  .savy:
    LDA.W #$0000
    STA.L TG_VesiVuoro
    JSR TG_VedenTaulu
    JSL Spawn_HDMAObject
    db $02, $32
    dw TG_VedenLista
    STA.L TG_VesiOlio
    JSL TG_VedenRuutu
  .paluu:
    RTL

TG_VedenLista:
    dw Instruction_HDMAObject_HDMATableBank : db TG_VesiTaulut>>16
    dw $7777, TG_VesiTaulut
    dw Instruction_HDMAObject_GotoY, TG_VedenLista

; Joka ruudulla: pinta seuraa kameraa. Taulukoita on kaksi, koska kuva lukee toista vielä, kun uutta kirjoitetaan.
TG_VedenRuutu:
    LDA.L TG_Vesi
    BEQ .paluu
    JSR TG_VedenTaulu
    JSR TG_KuumaRuutu
    LDA.L TG_VesiOlio
    TAX
    LDA.L TG_VesiVuoro
    CLC
    ADC.W #TG_VesiTaulut
    STA.W HDMAObject_TablePointers,X
    LDA.L TG_VesiVuoro
    EOR.W #!TGV_VesiKoko
    STA.L TG_VesiVuoro
    LDA.L TG_VesiEdTila
    TAX
    LDA.W GameState
    STA.L TG_VesiEdTila
    CMP.W #$0012
    BNE +
    CPX.W #$0012
    BEQ +
    LDX.W #(!TG_Riveja*2)-2                     ; paluu tauolta: tekstirivit heti, muuten väri tulisi rivi kerrallaan
    LDA.W #$0001
-   STA.L TG_Likaiset,X
    DEX
    DEX
    BPL -
+   LDA.L TG_Kierto
    CMP.W #!TGV_ReunaRiveja
    BCS .paluu
    ASL
    TAX
    PHB
    PHK
    PLB
    LDA.W TG_VedenReunat,X
    LDX.W #TG_VedenReunat>>16
    STX.B DP_Temp14
    LDX.W #TG_VedenTyhja
    LDY.W #$0040
    JSR BR_JonotaRivi
    PLB
  .paluu:
    RTL

; Kuumassa huoneessa energia pysyy, kun kello ei käy.
TG_KuumaRuutu:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Vesi,X
    BMI .paluu
    BIT.W #!TGT_Kuuma
    BEQ .paluu
    LDA.L TG_Ruudut                             ; hehkun 16 vaihetta. Pelissä ne tulevat Norfairin taustan paletista
    LSR
    LSR
    LSR
    AND.W #$000F
    STA.W PaletteFXObject_SamusInHeatIndex
    LDA.L TG_Kesken
    BEQ .pidetaan
    LDA.W SamusXPosition
    CMP.L !TG_TiedotPankki+!TGT_Lahto,X
    BCC .pidetaan
  .kuluu:
    LDA.W Energy
    STA.L TG_KuumaEnergia
    RTS
  .pidetaan:
    LDA.L TG_KuumaEnergia
    BEQ .kuluu
    STA.W Energy
    LDA.W #$FFFF                                ; seuraavan ruudun vahinko ei ylitä yhtä energiaa
    STA.W SubUnitEnergy
  .paluu:
    RTS

; Pelin tyhjä BG3-laatta on musta, ja sen kohdalle väri ei tule. Rivit vaihdetaan läpinäkyviksi samassa tahdissa kuin tekstirivit,
; jolloin ne palaavat myös tauon jälkeen.
TG_VedenReunat: dw $5800+(4*$20), $5800+(27*$20), $5800+(28*$20)
TG_VedenTyhja:
    fillword !TG_Tyhja
    fill 64

; Kirjoittaa taulukon TG_VesiVuoro. Taulukon rivi on ruuturivien määrä (1-127), sininen ja vihreä. Nolla lopettaa, ja viimeinen
; väri jää voimaan kuvan loppuun.
TG_VedenTaulu:
    LDA.L TG_VesiVuoro
    TAX
    LDA.L TG_Vesi
    SEC
    SBC.W Layer1YPosition
    BMI .ylla
    CMP.W #!TGV_VesiHUD
    BCS +
  .ylla:
    LDA.W #!TGV_VesiHUD
+   CMP.W #224
    BCC +
    LDA.W #224                                  ; pinta on kuvan alapuolella
+   CMP.W #128
    BCC +
    SBC.W #127
    PHA
    LDA.W #127
    JSR .kirkas
    PLA
+   JSR .kirkas
    SEP #$20
    LDA.B #$01
    STA.L TG_VesiTaulut,X
    LDA.W FX_Type
    CMP.B #!TGV_Laava
    BEQ .laava
    CMP.B #!TGV_Vesi
    BNE .kuuma
    LDA.B #!TGV_VesiSini
    STA.L TG_VesiTaulut+1,X
    LDA.B #!TGV_VesiVihrea
    BRA +
  .kuuma:
    LDA.B #!TGV_KuumaPuna
    STA.L TG_VesiTaulut+1,X
    LDA.B #!TGV_KuumaVihrea
    BRA +
  .laava:
    LDA.B #!TGV_LaavaPuna
    STA.L TG_VesiTaulut+1,X
    LDA.B #!TGV_LaavaVihrea
+   STA.L TG_VesiTaulut+2,X
    LDA.B #$00
    STA.L TG_VesiTaulut+3,X
    REP #$20
    RTS

  .kirkas:                                      ; A = ruuturivejä ilman väriä
    SEP #$20
    STA.L TG_VesiTaulut,X
    LDA.B #$E0                                  ; kaikki värit nollaan
    STA.L TG_VesiTaulut+1,X
    STA.L TG_VesiTaulut+2,X
    REP #$20
    INX
    INX
    INX
    RTS

TG_VedenLoppu:
