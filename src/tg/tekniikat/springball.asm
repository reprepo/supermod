; Spring Ball -hyppy: pallo hyppää kesken ilmalennon, kun Spring Ball kytketään päälle tauolla.
;
; Peli antaa pallolle tauon jälkeen maassa olevan jousipallon asennon ($91:E83A), ja siitä voi hypätä. Asento säilyy vain niin
; kauan kuin pallo nousee. Peli kulkee vielä 31 ruutua Startin painamisesta kuvan himmetessä, joten Start painetaan heti hypyn alussa
; ja palloksi mennään himmennyksen aikana. Ikkuna alkaa, kun kuva palaa, ja loppuu nousun loppuessa: enintään 13 ruutua.
; Hyppy nousee 213 pikseliä, tavallinen 98.

!SB_Myohaan = 15
!SB_EnitenLeveytta = 40

SB_EdTila  = !TG_TekniikanMuisti+0      ; GameState edellisellä ruudulla
SB_Ruutuja = !TG_TekniikanMuisti+2      ; ruutuja tauon lopusta. $FFFF = yritystä ei odoteta
SB_Leveys  = !TG_TekniikanMuisti+4      ; ikkunan leveys, 0 = pallo ei noussut enää
SB_Paalla  = !TG_TekniikanMuisti+6      ; Spring Ballin bitti edellisellä ruudulla

TG_springball:
    %TG_Tekniikka(!Morph|!SpringBall, 0, 0, 0, 0, SB_Ruutu, SB_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "JUMP AND PAUSE AT ONCE",!N_Rivi,"MORPH ",!N_Alas,!N_Alas," AS IT FADES",!N_Rivi,"SPRING BALL ON, THEN ",!N_Hyppy,0
  .o2: db "JUMP, PAUSE AND MORPH",!N_Rivi,"TURN SPRING BALL ON",!N_Rivi,"JUMP AS THE GAME RETURNS",0
  .o3: db "PAUSE EARLY IN THE JUMP",!N_Rivi,"HOLD ",!N_Hyppy," UNTIL IT IS DARK",0
  .o4: db "FLY OVER THE LAVA",!N_Rivi,"INTO THE SMALL GAP",0
  .o5: db "WALL JUMP FIRST",!N_Rivi,"THEN SPRING BALL JUMP",0
SB_EiPallo: db "MORPH WHILE IT FADES",0
SB_EiNouse: db "PAUSE EARLIER IN THE JUMP",0
SB_EiPaalla: db "TURN SPRING BALL ON",0

; Lähtöviiva antoi varusteet uudestaan. Jos viivan yli hypätään, Spring Ball jäisi päälle ja tauolla kytkeminen ottaisi sen pois.
SB_Yritys:
    LDA.W GameState
    CMP.W #$0012
    BNE +
    CMP.L SB_EdTila                             ; tauko päättyi juuri: pelaaja on voinut kytkeä sen
    BNE .paluu
+   LDA.W EquippedItems
    AND.W #~!SpringBall
    ORA.L SB_Paalla
    STA.W EquippedItems
  .paluu:
    RTL

SB_Ruutu:
    LDA.W EquippedItems
    AND.W #!SpringBall
    STA.L SB_Paalla
    LDA.L SB_EdTila
    TAY
    LDA.W GameState
    STA.L SB_EdTila
    CMP.W #$0012
    BNE .kulkee
    CPY.W #$0012
    BEQ .kulkee
    JMP .palasi
  .kulkee:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0002                                ; seisoo tai juoksee: Spring Ball pois seuraavaa yritystä varten
    BCS +
    LDA.W EquippedItems
    AND.W #~!SpringBall
    STA.W EquippedItems
    BRA .eiOdoteta
+   TAX
    LDA.L SB_Ruutuja
    BMI .paluu
    INC
    STA.L SB_Ruutuja
    CPX.W #$0012                                ; hyppäsi
    BNE +
    LDA.L SB_Leveys
    BEQ .eiOdoteta
    TAX
    LDA.L SB_Ruutuja
    JSL TG_Onnistui
    BRA .eiOdoteta
+   LDA.L SB_Leveys
    CLC
    ADC.W #!SB_Myohaan
    CMP.L SB_Ruutuja
    BCC .eiOdoteta
    LDA.B DP_Controller1New
    AND.W JumpBinding
    BEQ .paluu
    LDA.L SB_Leveys
    TAX
    LDA.L SB_Ruutuja
    JSL TG_Ohi
  .eiOdoteta:
    LDA.W #$FFFF
    STA.L SB_Ruutuja
  .paluu:
    RTL

; Kuva palasi tauolta juuri nyt.
  .palasi:
    LDA.W #$FFFF
    STA.L SB_Ruutuja
    LDA.W SamusYDirection                       ; maassa ei ole yritystä
    BEQ .paluu
    LDA.W EquippedItems
    BIT.W #!SpringBall
    BEQ .eiPaalla
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0012                                ; hyppäsi jo ensimmäisellä ruudulla
    BEQ .nousee
    CMP.W #$0013
    BEQ .eiNouse
    CMP.W #$0011
    BNE .eiPallo
    LDA.W SamusYDirection
    CMP.W #$0001
    BEQ .nousee
  .eiNouse:
    LDA.W #SB_EiNouse
    BRA .virhe
  .eiPaalla:
    LDA.W #SB_EiPaalla
    BRA .virhe
  .eiPallo:
    LDA.W #SB_EiPallo
  .virhe:
    JSL TG_Palaute
    JSL TG_Virhe
    RTL
  .nousee:
    LDA.W #$0000
    STA.L SB_Ruutuja
    LDA.W SamusYSubSpeed+1                      ; nousun kesto: nopeus jaettuna painovoimalla
    AND.W #$00FF
    STA.B DP_Temp12
    LDA.W SamusYSpeed
    XBA
    AND.W #$FF00
    ORA.B DP_Temp12
    STA.B DP_Temp12
    LDA.W SamusYSubAcceleration+1
    AND.W #$00FF
    BEQ .paluu
    STA.B DP_Temp14
    LDX.W #$0000
    LDA.B DP_Temp12
-   INX
    CPX.W #!SB_EnitenLeveytta
    BCS +
    SEC
    SBC.B DP_Temp14
    BEQ +
    BCS -
+   TXA
    STA.L SB_Leveys
    RTL
