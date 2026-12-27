; Wall jump: hyppynappi, kun Samus pyörii seinän vieressä ja ohjaa siitä poispäin.
;
; Peli (WallJump_Check) hyväksyy painalluksen, kun pyörimisen kuva on hypännyt kohtaan $0B. Se tapahtuu ruudulla, jolla Samus ohjaa
; ensimmäisen kerran poispäin alle 8 pikselin päässä seinästä. Ikkuna alkaa seuraavasta ruudusta ja kestää kuvan ajan.

!WJ_Kuva    = $000B
!WJ_KuvaSA  = $001B             ; sama Screw Attackilla
!WJ_Leveys  = 8
!WJ_Aikaisin = 15               ; näin monta ruutua ikkunan ulkopuolella painettu lasketaan yritykseksi
!WJ_Myohaan = 15

WJ_IkkunaAlku = !TG_TekniikanMuisti+0    ; TG_Ruudut, jolla ikkuna alkaa, 0 = seinää ei ole ollut
WJ_Painettu   = !TG_TekniikanMuisti+2    ; TG_Ruudut, jolla hyppyä painettiin ennen ikkunaa, 0 = ei
WJ_EdLiike    = !TG_TekniikanMuisti+4    ; MovementType edellisellä ruudulla

TG_walljump:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, WJ_Ruutu, 0)
    dw .o1, .o2, .o2, .o4, .o5
  .o1: db "SPIN JUMP INTO THE WALL",!N_Rivi,"HOLD AWAY FROM THE WALL",!N_Rivi,"AND PRESS ",!N_Hyppy,0
  .o2: db "KICK FROM WALL TO WALL",!N_Rivi,"HOLD AWAY FROM THE WALL",!N_Rivi,"AND PRESS ",!N_Hyppy,0
  .o4: db "MIND THE SPIKES",!N_Rivi,"HOLD AWAY FROM THE WALL",!N_Rivi,"AND PRESS ",!N_Hyppy,0
  .o5: db "MOCKBALL IN. WALL JUMP UP",!N_Rivi,"THEN RUN AND SHINESPARK",!N_Rivi,"UP TO THE LEDGE",0
WJ_Poispain: db "HOLD AWAY FROM THE WALL",0

WJ_Ruutu:
    LDA.W MovementType
    AND.W #$00FF
    TAX
    LDA.L WJ_EdLiike
    TAY
    TXA
    STA.L WJ_EdLiike
    CMP.W #$0014
    BEQ .seinahyppy
    CMP.W #$0003
    BNE .nollaa
    CPY.W #$0003                                ; hypyn aloittanut painallus ei ole yritys
    BEQ .pyorii
  .nollaa:
    LDA.W #$0000
    STA.L WJ_IkkunaAlku
    STA.L WJ_Painettu
    RTL

  .seinahyppy:
    CPY.W #$0014
    BEQ .nollaa
    JSR .kulunut
    CMP.W #!WJ_Leveys
    BCC +
    LDA.W #!WJ_Leveys-1
+   LDX.W #!WJ_Leveys
    JSL TG_Onnistui
    BRA .nollaa

  .pyorii:
    LDX.W #!WJ_Kuva
    LDA.W Pose
    CMP.W #$0081
    BEQ +
    CMP.W #$0082
    BNE ++
+   LDX.W #!WJ_KuvaSA
++  STX.B DP_Temp12
    LDA.W SamusAnimationFrame
    CMP.B DP_Temp12
    BCC .ohi
    LDA.L WJ_IkkunaAlku
    BEQ .avautuu
    JSR .kulunut
    BMI .paluu
    CMP.W #!WJ_Leveys
    BCS .avautuu
    JSR .painoiko                               ; ikkuna on auki, mutta hyppy ei lähtenyt
    BEQ .paluu
    LDA.B DP_Controller1Input
    AND.W #$0300
    BNE .myohassa
    LDA.W #WJ_Poispain
    JSL TG_Palaute
    JSL TG_Virhe
    BRA .nollaa

  .avautuu:
    LDA.L TG_Ruudut
    INC
    STA.L WJ_IkkunaAlku
    JSR .painoiko
    BEQ +
    LDA.L TG_Ruudut
    STA.L WJ_Painettu
+   LDA.L WJ_Painettu
    BEQ .paluu
    SEC
    SBC.L WJ_IkkunaAlku
    PHA
    LDA.W #$0000
    STA.L WJ_Painettu
    PLA
    CMP.W #-!WJ_Aikaisin
    BCC .paluu
    LDX.W #!WJ_Leveys
    JSL TG_Ohi
  .paluu:
    RTL

  .ohi:                                         ; ikkuna on kiinni
    JSR .painoiko
    BEQ .paluu
    LDA.L TG_Ruudut
    STA.L WJ_Painettu
    LDA.L WJ_IkkunaAlku
    BEQ .paluu
    JSR .kulunut
    CMP.W #!WJ_Leveys+!WJ_Myohaan
    BCS .paluu
  .myohassa:
    JSR .kulunut
    CMP.W #!WJ_Leveys
    BCS +
    LDA.W #!WJ_Leveys
+   LDX.W #!WJ_Leveys
    JSL TG_Ohi
    JMP .nollaa

  .painoiko:
    LDA.B DP_Controller1New
    AND.W JumpBinding
    RTS

  .kulunut:                                     ; ruutuja ikkunan alusta
    LDA.L TG_Ruudut
    SEC
    SBC.L WJ_IkkunaAlku
    RTS
