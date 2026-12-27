; Short charge: täysi vauhti lyhyellä radalla napauttamalla juoksunappia.
;
; Peli nostaa vauhtiporrasta (0-4) vain ruudulla, jolla juoksuanimaatio alkaa alusta, jos juoksunappi on silloin pohjassa. Muina
; ruutuina nappi vain kiihdyttää Samusta ja vie rataa. Portaiden välit ovat 25, 25, 20 ja 15 ruutua. Rataa kuluu 30
; laattaa, kun nappi on koko ajan pohjassa, 20 laattaa 12 ruudun painalluksilla ja 14 laattaa yhden ruudun painalluksilla.

!SC_Leveys  = 12                ; näin monta ruutua ennen kierroksen loppua painettu on hyvä
!SC_Myohaan = 8                 ; ja näin myöhässä painettu lasketaan yritykseksi

SC_Pito    = !TG_TekniikanMuisti+0  ; ruutuja, jotka nappi on ollut pohjassa
SC_Porras  = !TG_TekniikanMuisti+2  ; vauhtiporras edellisellä ruudulla
SC_Kuva    = !TG_TekniikanMuisti+4  ; animaation kuva edellisellä ruudulla
SC_Kierros = !TG_TekniikanMuisti+6  ; ruutuja kierroksen alusta, jos porras jäi saamatta. $FFFF = ei odoteta myöhäistä
SC_Painettu = !TG_TekniikanMuisti+8 ; 1 = nappia on painettu tällä kierroksella
SC_Valmis  = !TG_TekniikanMuisti+10 ; 1 = täysi vauhti on saatu: ei arvioida, ennen kuin Samus kääntyy tai ylittää lähtöviivan

TG_shortcharge:
    %TG_Tekniikka(!Speed, 0, 0, 0, 0, SC_Ruutu, SC_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "RUN AND TAP ",!N_Juoksu," FOUR TIMES",!N_Rivi,"DO NOT HOLD IT DOWN",!N_Rivi,"EACH TAP COMES SOONER",0
  .o2: db "TAP ",!N_Juoksu," FOUR TIMES",!N_Rivi,"FULL SPEED BREAKS BLOCKS",0
  .o3: db "HALF THE RUNWAY",!N_Rivi,"KEEP THE TAPS SHORT",0
  .o4: db "VERY SHORT TAPS",!N_Rivi,"THEN JUMP OVER THE LAVA",0
  .o5: db "CHARGE AND PRESS ",!N_Alas,!N_Rivi,"WALL JUMP TO THE LEDGE",!N_Rivi,"HOLD ",!N_Hyppy," AND PRESS ",!N_Oikea,0
SC_Pidempaan: db "HOLD IT A LITTLE LONGER",0

SC_Yritys:
    LDA.W #$0000
    STA.L SC_Valmis
    RTL

SC_Ruutu:
    LDA.B DP_Controller1Input
    AND.W DashBinding
    BNE .pohjassa
    LDA.W #$0000
    STA.L SC_Pito
    BRA .juokseeko
  .pohjassa:
    LDA.L SC_Pito
    INC
    BMI .juokseeko
    STA.L SC_Pito
    CMP.W #$0001
    BNE .juokseeko
    STA.L SC_Painettu
  .juokseeko:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0001
    BEQ .juoksee
    CMP.W #$000E                                ; kääntyy
    BNE +
    LDA.W #$0000
    STA.L SC_Valmis
+   LDA.W #$0000
    STA.L SC_Porras
    STA.L SC_Kuva
    STA.L SC_Painettu
    DEC
    STA.L SC_Kierros
    RTL

  .juoksee:
    LDA.L SC_Valmis
    BNE .kuva
    LDA.W SamusBoostTimer
    XBA
    AND.W #$00FF
    CMP.L SC_Porras
    BEQ .samaPorras
    STA.L SC_Porras
    TAY
    LDA.W #$FFFF
    STA.L SC_Kierros
    INC
    STA.L SC_Painettu
    TYA
    BEQ .kuva
    CMP.W #$0004
    BNE +
    LDA.W #$0001
    STA.L SC_Valmis
+   LDA.W #!SC_Leveys                           ; yhden ruudun painallus osuu ikkunan viimeiseen ruutuun
    LDX.W #!SC_Leveys
    SEC
    SBC.L SC_Pito
    BMI .ohi
    JSL TG_Onnistui
    BRA .kuva
  .ohi:
    JSL TG_Ohi
  .kuva:
    LDA.W SamusAnimationFrame
    STA.L SC_Kuva
    RTL

  .samaPorras:
    CMP.W #$0004
    BEQ .kuva
    LDA.W SamusAnimationFrame
    CMP.L SC_Kuva
    BCS .kesken
    LDA.L SC_Painettu                           ; kierros alkoi alusta eikä porras noussut
    TAX
    LDA.W #$0000
    STA.L SC_Kierros
    STA.L SC_Painettu
    TXA
    BEQ .kuva
    DEC                                         ; nappi nousi liian aikaisin: palaute on jo annettu
    DEC
    STA.L SC_Kierros
    LDA.W #SC_Pidempaan
    JSL TG_Palaute
    JSL TG_Virhe
    BRA .kuva
  .kesken:
    LDA.L SC_Kierros
    BMI .kuva
    INC
    STA.L SC_Kierros
    CMP.W #!SC_Myohaan+1
    BCC +
    LDA.W #$FFFF
    STA.L SC_Kierros
    BRA .kuva
+   LDA.L SC_Pito
    CMP.W #$0001
    BNE .kuva
    LDA.L SC_Kierros
    CLC
    ADC.W #!SC_Leveys-1
    TAY
    LDA.W #$FFFF
    STA.L SC_Kierros
    INC
    STA.L SC_Painettu
    TYA
    LDX.W #!SC_Leveys
    JSL TG_Ohi
    BRA .kuva
