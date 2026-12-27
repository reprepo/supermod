; Wall jump: hyppynappi, kun Samus pyörii seinän vieressä ja ohjaa siitä poispäin.
;
; Peli (WallJump_Check) hyväksyy painalluksen sen jälkeen, kun pyörimisen kuva on hypännyt kohtaan $0A: se tapahtuu ensimmäisellä
; ruudulla, jolla ohjataan poispäin alle 8 pikselin päässä seinästä. Ikkuna alkaa siitä seuraavasta ruudusta.

!WJ_Kuva    = $000A             ; pyörimisen kuva, joka avaa ikkunan
!WJ_KuvaSA  = $001A             ; sama Screw Attackilla
!WJ_Leveys  = 9                 ; ikkuna ruutuina, kun hyppy painetaan seinän vieressä ohjaten koko ajan poispäin
!WJ_Aikaisin = 15               ; näin monta ruutua ennen ikkunaa painettu lasketaan yritykseksi
!WJ_Myohaan = 15

WJ_IkkunaAlku = !TG_TekniikanMuisti+0    ; TG_Ruudut, jolla ikkuna alkoi, 0 = ei auki
WJ_Painettu   = !TG_TekniikanMuisti+2    ; TG_Ruudut, jolla hyppyä painettiin ennen ikkunaa, 0 = ei
WJ_Hypyssa    = !TG_TekniikanMuisti+4    ; 1 = edellisellä ruudulla oli jo seinähyppy

TG_walljump:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, WJ_Ruutu, 0)
    dw .o1, .o2, 0, 0, 0
  .o1: db "SPIN JUMP INTO THE WALL",!N_Rivi,"HOLD AWAY FROM THE WALL",!N_Rivi,"AND PRESS ",!N_Hyppy,0
  .o2: db "KICK FROM WALL TO WALL",!N_Rivi,"HOLD AWAY FROM THE WALL",!N_Rivi,"AND PRESS ",!N_Hyppy,0

WJ_Ruutu:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0014
    BEQ .seinahyppy
    PHA
    LDA.W #$0000
    STA.L WJ_Hypyssa
    PLA
    CMP.W #$0003
    BEQ .pyorii
  .nollaa:
    LDA.W #$0000
    STA.L WJ_IkkunaAlku
    STA.L WJ_Painettu
    RTL

  .seinahyppy:
    LDA.L WJ_Hypyssa
    BNE .nollaa
    INC
    STA.L WJ_Hypyssa
    LDA.L TG_Ruudut
    SEC
    SBC.L WJ_IkkunaAlku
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
++  CPX.W SamusAnimationFrame                   ; C = 1: kuva on enintään avaava kuva
    BEQ .avautuu
    BCS .kiinni
    LDA.L WJ_IkkunaAlku                         ; ikkuna oli auki: painallus ilman hyppyä oli liian myöhään
    BEQ .paluu
    JSR .painoiko
    BEQ .paluu
    LDA.L TG_Ruudut
    SEC
    SBC.L WJ_IkkunaAlku
    CMP.W #!WJ_Leveys+!WJ_Myohaan
    BCS .nollaa
    CMP.W #!WJ_Leveys
    BCS +
    LDA.W #!WJ_Leveys
+   LDX.W #!WJ_Leveys
    JSL TG_Ohi
    BRA .nollaa

  .avautuu:                                     ; seuraavalla ruudulla hyppy onnistuu
    LDA.L TG_Ruudut
    INC
    STA.L WJ_IkkunaAlku
    LDA.L WJ_Painettu
    BNE .aikaisin
    JSR .painoiko
    BEQ .paluu
    LDA.L TG_Ruudut
    STA.L WJ_Painettu
  .aikaisin:
    LDA.L WJ_Painettu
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

  .kiinni:
    LDA.W #$0000
    STA.L WJ_IkkunaAlku
    JSR .painoiko
    BEQ .paluu
    LDA.L TG_Ruudut
    STA.L WJ_Painettu
    RTL

  .painoiko:
    LDA.B DP_Controller1New
    AND.W JumpBinding
    RTS
