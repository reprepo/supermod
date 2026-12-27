; Vesi huoneessa, kartan asetus "vesi RIVI".
;
; Pelin oma vesi piirtyy BG3:lle, jossa ovat harjoituksen tekstit. Siksi käytössä on vain sen fysiikka: peli vertaa Samuksen
; paikkaa muuttujaan FX_YPosition. Vesi näkyy siitä, että pinnan alapuolelle lisätään sinistä (HDMA rekisteriin $2132).

!TGV_VesiHUD   = 32             ; HUDin ruuturivit, joiden päälle väri ei tule
!TGV_VesiSini  = $88            ; sininen 8 ja ...
!TGV_VesiVihrea = $43           ; ... vihreä 3
!TGV_VesiKoko  = 16             ; tavua taulukossa

org TG_PaluunLoppu

; Huoneen ensimmäinen ruutu. Huoneen lataus on nollannut pelin veden ja poistanut vanhat HDMA-oliot.
TG_AlustaVesi:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L $B80000+!TGT_Vesi,X
    STA.L TG_Vesi
    BEQ .paluu
    STA.W FX_YPosition
    LDA.W #$0006                                ; vesi
    STA.W FX_Type
    STZ.W FX_LiquidOptions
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
    LDA.L TG_VesiOlio
    TAX
    LDA.L TG_VesiVuoro
    CLC
    ADC.W #TG_VesiTaulut
    STA.W HDMAObject_TablePointers,X
    LDA.L TG_VesiVuoro
    EOR.W #!TGV_VesiKoko
    STA.L TG_VesiVuoro
  .paluu:
    RTL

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
    LDA.B #!TGV_VesiSini
    STA.L TG_VesiTaulut+1,X
    LDA.B #!TGV_VesiVihrea
    STA.L TG_VesiTaulut+2,X
    LDA.B #$00
    STA.L TG_VesiTaulut+3,X
    REP #$20
    RTS

  .kirkas:                                      ; A = ruuturivejä ilman väriä
    SEP #$20
    STA.L TG_VesiTaulut,X
    LDA.B #$80
    STA.L TG_VesiTaulut+1,X
    LDA.B #$40
    STA.L TG_VesiTaulut+2,X
    REP #$20
    INX
    INX
    INX
    RTS

TG_VedenLoppu:
