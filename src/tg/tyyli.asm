; Chozojen koulun ulkoasu: omat värit ja laattakopiot, jotka huoneet/tg/_koulu.txt määrittelee.
;
; Laatasto ja paletti tulevat ROMista, ja tämä muuttaa ne RAMissa. Siksi patchissa ei ole pelin grafiikkaa.
; Kutsutaan huoneen setup-ASM:stä: silloin laatasto on ladattu, mutta huonetta ei ole vielä piirretty.
; Tiedosto sijoitetaan pankkiin, josta JSL onnistuu. A, X ja Y muuttuvat, 16-bittinen tila.

org TG_VarusteetLoppu

TG_KoulunTyyli:
    PHB
    PHK
    PLB
    LDY.W #$0000
  .vari:
    LDX.W Tyyli_koulu_Varit,Y
    BMI .kopiot
    LDA.W Tyyli_koulu_Varit+2,Y
    STA.L TargetPalettes_BGP0,X
    INY
    INY
    INY
    INY
    BRA .vari
  .kopiot:
    LDY.W #$0000
  .laatta:
    LDA.W Tyyli_koulu_Kopiot,Y
    BMI .valmis
    STA.B DP_Temp12                             ; kohde
    LDX.W Tyyli_koulu_Kopiot+2,Y                ; lähde
    LDA.W #$0004
    STA.B DP_Temp14
  .osa:                                         ; laatassa on neljä 8x8-osaa
    LDA.L TileTable,X
    AND.W Tyyli_koulu_Kopiot+4,Y
    ORA.W Tyyli_koulu_Kopiot+6,Y
    PHX
    LDX.B DP_Temp12
    STA.L TileTable,X
    PLX
    INX
    INX
    INC.B DP_Temp12
    INC.B DP_Temp12
    DEC.B DP_Temp14
    BNE .osa
    TYA
    CLC
    ADC.W #$0008
    TAY
    BRA .laatta
  .valmis:
    PLB
    RTL



incsrc "tg_tyyli.asm"
