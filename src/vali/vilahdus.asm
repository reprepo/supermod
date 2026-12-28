; Varjon vilahdukset: Varjo-Samus seisoo huoneessa ja katsoo Samukseen. Kun Samus tulee tarpeeksi lähelle, se juoksee pois ja
; liukenee pimeään. Joka huoneessa se päästää lähemmäs. Varjo ei koske Samukseen, eikä siihen voi osua.
; Piirto on tiedostossa varjo.asm. Paikka tulee kartan rivistä "varjo x y".

!Vilahdus_Vauhti = 3            ; pikseliä ruudussa
!Vilahdus_Porras = 5            ; ruutuja himmennysten välissä
!Vilahdus_Portaita = 5          ; niin monta kertaa varjon värit puolitetaan
!Vilahdus_Korkeusero = $00B0    ; pikseliä: toisessa kerroksessa oleva Samus ei säikäytä varjoa
!Vilahdus_PutoamisAlku = 20     ; ruutuja putoamisen alusta ennen himmennystä (aukko loppuu y = 224)

Vilahdus_Laskuri = !Vali_RAM_Alku+$06   ; ruutuja pakenemisen alusta
Vilahdus_Suunta  = !Vali_RAM_Alku+$08   ; 0 = pakenee oikealle, 1 = vasemmalle, 2 = putoaa aukkoon

; Huoneen setup-ASM. DB = $9B.
Vilahdus_Alusta:
    JSL Varjo_Alusta
    LDA.L Vali_Tieto
    TAX
    LDA.W !VT_Varjo,X
    BEQ .paluu                  ; kartassa ei ole varjoa
    STA.L Varjo_X
    LDA.W !VT_Varjo+2,X
    STA.L Varjo_Y
    LDA.W #$0001
    STA.L Varjo_Nakyy
  .paluu:
    RTS

; Joka ruudulla. DB = $9B.
Vilahdus_Ruutu:
    LDA.L Varjo_Nakyy
    BNE +
    RTS
+   LDA.L BR_VarjoVilahti
    CMP.W #$0002
    BNE +
    RTS                         ; vilahdus on ohi: varjo on muun koodin käytössä
+   CMP.W #$0001
    BNE +
    JMP .pakenee
+   LDA.W SamusXPosition        ; varjo katsoo Samukseen: 1 = oikealle, 2 = vasemmalle
    CMP.L Varjo_X
    LDA.W #$0001
    BCS +
    INC
+   JSL Varjo_AsetaAsento
    LDA.L BR_Valihuone          ; viimeinen käytävä ja salainen reitti: varjo putoaa aukkoon, kun lattia pettää alta
    CMP.W #!Vali_Huoneita
    BNE .normaali
    LDA.L BR_Reitti
    BEQ .normaali
    LDA.L LevelData+(2*(!Reitti_Rivi*96+!Reitti_Sarake+1))
    AND.W #$F000
    BNE .piirra
    LDA.W #$0001
    STA.L BR_VarjoVilahti
    LDA.W #$0002
    STA.L Vilahdus_Suunta
    LDA.W SamusXPosition        ; putoaminen: $29 = oikealle, $2A = vasemmalle
    CMP.L Varjo_X
    LDA.W #$0029
    BCS +
    INC
+   JSL Varjo_AsetaAsento
    BRA .piirra
  .normaali:
    LDA.L Varjo_Y
    SEC
    SBC.W SamusYPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!Vilahdus_Korkeusero
    BCS .piirra
    LDA.L BR_Valihuone
    ASL
    TAX
    LDA.L Varjo_X
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W .etaisyydet-2,X
    BCS .piirra
    LDA.W #$0001
    STA.L BR_VarjoVilahti
    LDX.W #$0000                ; poispäin Samuksesta
    LDA.L Varjo_X
    CMP.W SamusXPosition
    BCS +
    INX
+   TXA
    STA.L Vilahdus_Suunta
    CLC
    ADC.W #$0009                ; juoksu: $09 = oikealle, $0A = vasemmalle
    JSL Varjo_AsetaAsento
  .piirra:
    JSL Varjo_Animoi
    JSL Varjo_Piirra
  .paluu:
    RTS

  .pakenee:
    LDA.L Vilahdus_Suunta
    CMP.W #$0002
    BEQ .putoaa
    LSR
    LDA.L Varjo_X
    BCS .vasemmalle
    ADC.W #!Vilahdus_Vauhti
    BRA +
  .vasemmalle:
    SBC.W #!Vilahdus_Vauhti
+   STA.L Varjo_X
    LDA.L Vilahdus_Laskuri
    INC
    STA.L Vilahdus_Laskuri
    CMP.W #!Vilahdus_Porras*!Vilahdus_Portaita
    BCS .kadonnut
  .jako:
    SEC
    SBC.W #!Vilahdus_Porras
    BEQ .himmenna
    BPL .jako
    BRA .piirra
  .putoaa:
    LDA.L Vilahdus_Laskuri
    LSR #2
    INC
    CMP.W #$0007
    BCC +
    LDA.W #$0006
+   CLC
    ADC.L Varjo_Y
    STA.L Varjo_Y
    LDA.L Vilahdus_Laskuri
    INC
    STA.L Vilahdus_Laskuri
    SEC
    SBC.W #!Vilahdus_PutoamisAlku
    BCC .piirra
    BEQ .piirra
    CMP.W #!Vilahdus_Porras*!Vilahdus_Portaita
    BCC .jako
    BRA .kadonnut
  .himmenna:
    LDX.W #$001E
  .vari:
    LDA.L Palettes_SpriteP1,X
    LSR
    AND.W #$3DEF
    STA.L Palettes_SpriteP1,X
    DEX
    DEX
    BPL .vari
    JMP .piirra
  .kadonnut:
    LDA.W #$0002
    STA.L BR_VarjoVilahti
    LDA.W #$0000
    STA.L Varjo_Nakyy
    RTS

  .etaisyydet:                  ; pikseliä huoneissa 1-9
    dw 120, 112, 104, 96, 84, 72, 60, 48, 36
