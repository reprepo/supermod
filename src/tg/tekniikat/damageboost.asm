; Damage boost: osuman jälkeinen tönäisy muuttuu nopeaksi lennoksi, kun hyppynappi ja suunta selän taakse ovat pohjassa.
;
; Tönäisy (MovementType $0A) kestää viisi ruutua. Peli ($91:8113) katsoo joka ruudulla, ovatko hyppy ja katselusuunnan vastainen
; suunta pohjassa, ja vaihtaa silloin asennoksi lennon ($19): 5 pikseliä ruudussa poispäin katselusuunnasta. Painalluksia ei tarvitse
; aloittaa ikkunassa, mutta liian aikaisin painettu suunta kääntää Samuksen, ja silloin osuma ei tönäise. Ikkuna alkaa osuman ruudusta.
; Jos Samus seisoo ja suunta vihollista kohti on osuessa pohjassa, tönäisy ei nosta häntä ja lento loppuu heti lattiaan.

!DB_Leveys = 5
!DB_Aikaisin = 15               ; näin monta ruutua ennen osumaa tehty käännös lasketaan yritykseksi
!DB_Myohaan = 15

DB_EdLiike    = !TG_TekniikanMuisti+0    ; MovementType edellisellä ruudulla
DB_Osuma      = !TG_TekniikanMuisti+2    ; TG_Ruudut, jolla vihollinen osui, 0 = ei ole osunut
DB_Suunta     = !TG_TekniikanMuisti+4    ; suunta, joka on pohjassa hyppynapin kanssa, 0 = ei
DB_Painettu   = !TG_TekniikanMuisti+6    ; TG_Ruudut, jolla se painettiin
DB_Kaannos    = !TG_TekniikanMuisti+8    ; TG_Ruudut, jolla Samus alkoi kääntyä hyppynappi pohjassa
DB_EdAjastin  = !TG_TekniikanMuisti+10   ; SamusInvincibilityTimer edellisellä ruudulla
DB_Odottaa    = !TG_TekniikanMuisti+12   ; 1 = osuman tulosta ei ole vielä kerrottu
DB_Poispain   = !TG_TekniikanMuisti+14   ; suunta, joka tekee tästä osumasta lennon
DB_Nahdyt     = !TG_TekniikanMuisti+16   ; ikkunassa pohjassa olleet: bitti 0 = suunta, 1 = hyppy
DB_Heikko     = !TG_TekniikanMuisti+18   ; 1 = Samus seisoi ja painoi vihollista kohti
DB_EdSuuntaY  = !TG_TekniikanMuisti+20   ; SamusYDirection edellisellä ruudulla, 0 = maassa

TG_damageboost:
    %TG_Tekniikka(0, 0, 0, 0, 0, DB_Ruutu, 0)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "FACE THE RIPPER, JUMP UP",!N_Rivi,"AS IT HITS, KEEP HOLDING ",!N_Hyppy,!N_Rivi,"AND PRESS AWAY FROM IT",0
  .o2: db "FACE ",!N_Vasen," UNDER THE RIPPER",!N_Rivi,"JUMP UP. AS IT HITS YOU",!N_Rivi,"PRESS ",!N_Oikea," AND KEEP HOLDING ",!N_Hyppy,0
  .o3: db "TWO BOOSTS IN A ROW",!N_Rivi,"WAIT UNTIL YOU STOP",!N_Rivi,"FLASHING IN BETWEEN",0
  .o4: db "BOOST OVER THE LAVA",!N_Rivi,"THE FIRST RIPPER MOVES",0
  .o5: db "BOOST, WALL JUMP UP",!N_Rivi,"AND BOOST AGAIN",0
DB_Irti:  db "LET GO OF FORWARD SOONER",0
DB_Hyppy: db "KEEP HOLDING JUMP TOO",0
DB_Pois:  db "PRESS AWAY AS IT HITS",0

DB_Ruutu:
    JSR .tunnista
    LDA.W SamusYDirection
    STA.L DB_EdSuuntaY
    RTL

  .tunnista:
    LDX.W #$0000                                ; hyppynappi ja tasan yksi suunta
    LDA.B DP_Controller1Input
    AND.W JumpBinding
    BEQ +
    LDA.B DP_Controller1Input
    AND.W #$0300
    CMP.W #$0300
    BEQ +
    TAX
+   TXA
    CMP.L DB_Suunta
    BEQ +
    STA.L DB_Suunta
    CMP.W #$0000
    BEQ +
    LDA.L TG_Ruudut
    STA.L DB_Painettu
+   LDA.L DB_EdLiike
    TAY
    LDA.W MovementType
    AND.W #$00FF
    STA.L DB_EdLiike
    TAX
    CPX.W #$000E
    BEQ .kaantyy
    CPX.W #$0017
    BEQ .kaantyy
    CPX.W #$0018
    BNE +
  .kaantyy:
    CPY.W #$000E
    BEQ +
    CPY.W #$0017
    BEQ +
    CPY.W #$0018
    BEQ +
    LDA.B DP_Controller1Input
    AND.W JumpBinding
    BEQ +
    LDA.L TG_Ruudut
    STA.L DB_Kaannos
+   LDA.L DB_EdAjastin
    STA.B DP_Temp12
    LDA.W SamusInvincibilityTimer
    STA.L DB_EdAjastin
    CMP.B DP_Temp12
    BEQ .eiOsumaa
    BCC .eiOsumaa

; Uusi osuma. X = liike, Y = liike ennen osumaa.
    LDA.L TG_Ruudut
    STA.L DB_Osuma
    LDA.W #$0000
    STA.L DB_Nahdyt
    STA.L DB_Heikko
    STA.L DB_Odottaa
    LDA.L DB_Kaannos
    BEQ +
    CLC
    ADC.W #!DB_Aikaisin
    CMP.L TG_Ruudut
    BCC +
    LDA.L DB_Painettu                           ; kääntyi juuri ennen osumaa
    SEC
    SBC.L TG_Ruudut
    BMI ++
    LDA.W #$FFFF
++  LDX.W #!DB_Leveys
    JSL TG_Ohi
    LDA.W #$0000
    STA.L DB_Kaannos
    RTS
+   CPX.W #$000A
    BNE .paluu
    LDA.W #$0001
    STA.L DB_Odottaa
    LDA.L DB_EdSuuntaY                          ; oli maassa
    BNE +
    LDA.W KnockbackDirection
    CMP.W #$0004
    BCC +
    LDA.W #$0001
    STA.L DB_Heikko
+   LDY.W #$0200
    LDA.W PoseXDirection
    AND.W #$00FF
    CMP.W #$0004                                ; katsoo vasemmalle
    BNE +
    LDY.W #$0100
+   TYA
    STA.L DB_Poispain
    BRA .odottaa

  .eiOsumaa:
    CPX.W #$0019
    BNE +
    CPY.W #$0019
    BEQ .paluu
    LDA.L DB_Osuma
    BEQ .paluu
    JMP .lentaa
+   LDA.L DB_Odottaa
    BEQ .paluu

  .odottaa:
    JSR .kulunut
    CMP.W #!DB_Leveys+!DB_Myohaan
    BCS .ohi
    CMP.W #!DB_Leveys
    BCS .myohassa
    LDA.B DP_Controller1Input
    AND.L DB_Poispain
    BEQ +
    LDA.L DB_Nahdyt
    ORA.W #$0001
    STA.L DB_Nahdyt
+   LDA.B DP_Controller1Input
    AND.W JumpBinding
    BEQ .paluu
    LDA.L DB_Nahdyt
    ORA.W #$0002
    STA.L DB_Nahdyt
  .paluu:
    RTS

  .myohassa:
    LDA.L DB_Suunta
    CMP.L DB_Poispain
    BNE .paluu
    LDA.L DB_Painettu
    CMP.L TG_Ruudut
    BNE .paluu
    JSR .kulunut
    LDX.W #!DB_Leveys
    JSL TG_Ohi
    BRA .valmis

; Osumasta on jo kauan eikä kumpaakaan nappia painettu enää: kerrotaan, kumpi puuttui.
  .ohi:
    LDA.L DB_Nahdyt
    BEQ .valmis
    LDX.W #DB_Hyppy
    CMP.W #$0001
    BEQ +
    LDX.W #DB_Pois
+   TXA
    BRA .teksti

  .lentaa:
    LDA.L DB_Heikko
    BEQ +
    LDA.W #DB_Irti
  .teksti:
    JSL TG_VirheTeksti
    BRA .valmis
+   LDA.L DB_Painettu
    SEC
    SBC.L DB_Osuma
    BPL +
    LDA.W #$0000                                ; painoi jo ennen osumaa, mutta ei ehtinyt kääntyä
+   LDX.W #!DB_Leveys
    JSL TG_Onnistui
  .valmis:
    LDA.W #$0000
    STA.L DB_Odottaa
    STA.L DB_Kaannos
    RTS

  .kulunut:                                     ; ruutuja osumasta
    LDA.L TG_Ruudut
    SEC
    SBC.L DB_Osuma
    RTS
