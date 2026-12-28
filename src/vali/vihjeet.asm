; Vihjeet: kolme joka kierroksella, eri huoneissa. Yksi on helpossa paikassa, yksi vaatii perustekniikan ja yksi vaikean, ja
; arvonta päättää, mikä on missäkin. Jokainen paikka onnistuu kyvyillä, jotka Samuksella on siinä huoneessa aina.

!Vihje_Huoneita = 8             ; vihjeitä on huoneissa 1-8. Huone 9 on käytävä, jossa reitti aukeaa

; Uuden kierroksen arvonta. BR_AlustaKierros on nollannut muuttujat.
Vihje_Arvo:
    LDA.W #!Vihje_Huoneita
    JSR Vihje_Satunnainen
    INC
    STA.L BR_VihjeHuoneet
    LDA.W #!Vihje_Huoneita-1    ; toinen: ensimmäinen hypätään yli
    JSR Vihje_Satunnainen
    INC
    CMP.L BR_VihjeHuoneet
    BCC +
    INC
+   STA.L BR_VihjeHuoneet+2
    CMP.L BR_VihjeHuoneet
    BCS .jarjestyksessa
    STA.B DP_Temp12             ; pienempi ja suurempi kahdesta
    LDA.L BR_VihjeHuoneet
    STA.B DP_Temp14
    BRA .kolmas
  .jarjestyksessa:
    STA.B DP_Temp14
    LDA.L BR_VihjeHuoneet
    STA.B DP_Temp12
  .kolmas:
    LDA.W #!Vihje_Huoneita-2
    JSR Vihje_Satunnainen
    INC
    CMP.B DP_Temp12
    BCC +
    INC
+   CMP.B DP_Temp14
    BCC +
    INC
+   STA.L BR_VihjeHuoneet+4
    LDA.W #6
    JSR Vihje_Satunnainen
    ASL
    TAX
    LDA.L .jarjestykset,X
    AND.W #$0003
    STA.L BR_VihjePaikat
    LDA.L .jarjestykset,X
    LSR #4
    AND.W #$0003
    STA.L BR_VihjePaikat+2
    LDA.L .jarjestykset,X
    XBA
    AND.W #$0003
    STA.L BR_VihjePaikat+4
    RTL

  .jarjestykset:                ; paikat 0-2 kaikissa järjestyksissä
    dw $0210, $0120, $0201, $0021, $0102, $0012

; A = vaihtoehtojen määrä. Palauttaa A = 0 - määrä-1. DP_Temp16 muuttuu.
Vihje_Satunnainen:
    STA.B DP_Temp16
    JSL GenerateRandomNumber
    XBA                         ; alimmat bitit toistuvat lyhyin välein
    AND.W #$00FF
  .jako:
    CMP.B DP_Temp16
    BCC .valmis
    SBC.B DP_Temp16
    BRA .jako
  .valmis:
    RTS

; Tässä huoneessa oleva vihje, jota ei ole vielä löydetty: BR_VihjePaikka ja sen PLM. DB = $9B.
Vihje_Alusta:
    LDA.W #$FFFF
    STA.L BR_VihjePaikka
    LDX.W #$0000
    LDY.W #$0001                ; vihjeen bitti
  .vihjeet:
    TYA
    AND.L BR_VihjeLoydetyt
    BNE .seuraava
    LDA.L BR_VihjeLukko
    BNE .lukittu
    LDA.L BR_VihjeHuoneet,X
    CMP.L BR_Valihuone
    BEQ .tassa
  .seuraava:
    TYA
    ASL
    TAY
    INX
    INX
    CPX.W #!BR_Vihjeita_Kaikki*2
    BNE .vihjeet
    RTS

  .lukittu:
    LDA.L BR_Valihuone
    CMP.W #!Vihje_Huoneita+1
    BCS .seuraava
    LDA.L BR_VihjeLukko
    DEC
    BRA .luo
  .tassa:
    LDA.L BR_VihjePaikat,X
  .luo:
    STA.L BR_VihjePaikka
    ASL
    ASL
    CLC
    ADC.L Vali_Tieto
    TAX
    TYA
    STA.L Vali_Vihje
    STZ.B DP_Temp16
    LDA.W !VT_Vihjeet+2,X
    XBA
    ORA.W !VT_Vihjeet,X
    LDY.W #PLM_Vihje
    JMP.W Vali_LuoPLM

; PLM:n jokainen ruutu. X = PLM. Kun Samus koskee vihjeeseen, merkitsee sen löydetyksi, kertoo määrän ja palauttaa C = 1.
; Tauon häivytyksissä PLM:t pyörivät yhä: vihje odottaa, kunnes peli jatkuu, jotta viesti ei aukea pimenevään kuvaan.
Vihje_Kosketus:
    LDA.W GameState
    CMP.W #$0008
    BEQ +
    CLC
    RTL
+   PHX
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    LDX.W SamusXPosition
    LDY.W SamusXRadius
    JSR .etaisyys
    BCS .ei
    LDA.W PLM_YBlock
    LDX.W SamusYPosition
    LDY.W SamusYRadius
    JSR .etaisyys
    BCS .ei
    LDA.L Vali_Vihje
    ORA.L BR_VihjeLoydetyt
    STA.L BR_VihjeLoydetyt
    LDA.W #$FFFF
    STA.L BR_VihjePaikka
    LDA.L BR_Vihjeita
    INC
    STA.L BR_Vihjeita
    CMP.W #!BR_Vihjeita_Kaikki
    BNE +
    LDA.W #$0001
    STA.L BR_Reitti
+   JSL Vihje_NaytaViesti
    PLX
    SEC
    RTL
  .ei:
    PLX
    CLC
    RTL

; A = laatta, X = Samuksen paikka, Y = säde. C = 0, kun Samus ulottuu laatan keskelle asti neljän pikselin varalla.
  .etaisyys:
    ASL #4
    CLC
    ADC.W #8
    STX.B DP_Temp12
    SEC
    SBC.B DP_Temp12
    BPL +
    EOR.W #$FFFF
    INC
+   STY.B DP_Temp12
    SEC
    SBC.W #4
    BMI .sisalla
    CMP.B DP_Temp12
    RTS
  .sisalla:
    CLC
    RTS
