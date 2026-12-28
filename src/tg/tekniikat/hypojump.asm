; tila 1024
; Hypo jump (viivästetty seinähyppy): seinähypyn 8 ruudun ikkunassa odotetaan poispäin ohjaten, ennen kuin painetaan
; hyppyä. Samus liukuu kauemmas seinästä ja kiertää sen yläpuolella olevan ulkoneman.
;
; Seinähypyn ikkuna on sama kuin walljump.asm:ssä (SamusAnimationFrame = $0B, leveys 8 ruutua, 0-7).
; Tässä hyväksytään vain ikkunan loppuosa: tasolla 1 ruudut 4-7 (leveys 4), tasolla 2 ruudut 5-7 (leveys 3) ja
; tasolla 3 ruudut 6-7 (leveys 2). Liian aikainen seinähyppy näyttää EARLY-palkin eikä avaa pylvästä.

!HY_Kuva     = $000B
!HY_KuvaSA   = $001B
!HY_Leveys   = 8
!HY_Aikaisin = 15
!HY_Myohaan  = 15

HY_IkkunaAlku = !TG_TekniikanMuisti+0   ; TG_Ruudut, jolla seinähypyn ikkuna alkaa, 0 = ei
HY_Painettu   = !TG_TekniikanMuisti+2   ; TG_Ruudut, jolla hyppyä painettiin ennen ikkunaa
HY_EdLiike    = !TG_TekniikanMuisti+4   ; MovementType edellisellä ruudulla
HY_Tehty      = !TG_TekniikanMuisti+6   ; hyväksyttyjen viivästettyjen seinähyppyjen määrä
HY_Kerrottu   = !TG_TekniikanMuisti+8   ; 1 = pylvään syy kerrottu

TG_hypojump:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, HY_Ruutu, HY_Yritys)
    dw .o1, .o2, .o3
  .o1: db "HOLD AWAY FROM THE WALL",!N_Rivi,"WAIT BEFORE PRESSING ",!N_Hyppy,!N_Rivi,"TO DRIFT OUT FURTHER",0
  .o2: db "DELAY YOUR WALL JUMP",!N_Rivi,"TO CURVE AROUND THE LEDGE",0
  .o3: db "TWO LATE WALL JUMPS",!N_Rivi,"WAIT TO THE VERY END",!N_Rivi,"OF THE WALL JUMP WINDOW",0

HY_MinViive: dw 4, 5, 6                 ; pienin hyväksytty viive (0-7) tasoittain
HY_IkLeveys: dw 4, 3, 2                 ; hyväksytyn ikkunan leveys (8 - HY_MinViive)
HY_Vaadittu: dw 0, 1, 3                 ; vaadittujen seinien bittimaski (1 = 1. seinä, 2 = 2. seinä)
HY_Viereen:  dw $FFFF, 39*16, 39*16     ; kiinni olevan pylvään edessä

HY_Yritys:
    LDA.W #$0000
    STA.L HY_IkkunaAlku
    STA.L HY_Painettu
    STA.L HY_Tehty
    STA.L HY_Kerrottu
    STA.L TGP_Auki
    RTL

HY_Ruutu:
    JSR HY_Vieressa
    LDA.W MovementType
    AND.W #$00FF
    TAX
    LDA.L HY_EdLiike
    TAY
    TXA
    STA.L HY_EdLiike
    CMP.W #$0014
    BEQ .seinahyppy
    CMP.W #$0003
    BNE .nollaa
    CPY.W #$0003
    BEQ .pyorii
  .nollaa:
    LDA.W #$0000
    STA.L HY_IkkunaAlku
    STA.L HY_Painettu
    RTL

  .seinahyppy:
    CPY.W #$0014
    BEQ .nollaa
    LDA.L HY_IkkunaAlku
    BEQ .nollaa
    JSR .kulunut
    PHA
    JSL TG_TasoX
    PLA
    SEC
    SBC.W HY_MinViive,X
    BMI .liianAikaisin
    PHA
    LDA.W HY_IkLeveys,X
    TAX
    PLA
    JSL TG_Onnistui
    JSL TG_TasoX
    CPX.W #$0000
    BEQ .nollaa
    LDA.W #$0001                                ; 1. ulkoneman seinä (sarake 20)
    LDY.W SamusXPosition
    CPY.W #16*16
    BCC .nollaa
    CPY.W #21*16
    BCC .merkkaa
    LDA.W #$0002                                ; 2. ulkoneman seinä (sarake 27)
    CPY.W #23*16
    BCC .nollaa
    CPY.W #28*16
    BCS .nollaa
  .merkkaa:
    ORA.L HY_Tehty
    STA.L HY_Tehty
    AND.W HY_Vaadittu,X
    CMP.W HY_Vaadittu,X
    BNE .nollaa
    LDA.W #$0001
    STA.L TGP_Auki
    BRA .nollaa

  .liianAikaisin:
    PHA
    LDA.W HY_IkLeveys,X
    TAX
    PLA
    JSL TG_Ohi
    BRA .nollaa

  .pyorii:
    LDX.W #!HY_Kuva
    LDA.W Pose
    CMP.W #$0081
    BEQ +
    CMP.W #$0082
    BNE ++
+   LDX.W #!HY_KuvaSA
++  STX.B DP_Temp12
    LDA.W SamusAnimationFrame
    CMP.B DP_Temp12
    BCC .ohi
    LDA.L HY_IkkunaAlku
    BEQ .avautuu
    JSR .kulunut
    BMI .paluu
    CMP.W #!HY_Leveys
    BCS .avautuu
    JSR .painoiko
    BEQ .paluu
    LDA.B DP_Controller1Input
    AND.W #$0300
    BNE .myohassa
    LDA.W #HY_T_Poispain
    JSL TG_VirheTeksti
    RTL                                         ; älä nollaa HY_IkkunaAlku:a kesken saman $0B-ikkunan

  .avautuu:
    LDA.L TG_Ruudut
    INC
    STA.L HY_IkkunaAlku
    JSR .painoiko
    BEQ +
    LDA.L TG_Ruudut
    STA.L HY_Painettu
+   LDA.L HY_Painettu
    BEQ .paluu
    SEC
    SBC.L HY_IkkunaAlku
    PHA
    LDA.W #$0000
    STA.L HY_Painettu
    PLA
    CMP.W #-!HY_Aikaisin
    BCC .paluu
    PHA
    JSL TG_TasoX
    PLA
    SEC
    SBC.W HY_MinViive,X
    PHA
    LDA.W HY_IkLeveys,X
    TAX
    PLA
    JSL TG_Ohi
  .paluu:
    RTL

  .ohi:
    JSR .painoiko
    BEQ .paluu
    LDA.L TG_Ruudut
    STA.L HY_Painettu
    LDA.L HY_IkkunaAlku
    BEQ .paluu
    JSR .kulunut
    CMP.W #!HY_Leveys+!HY_Myohaan
    BCS .paluu
    CMP.W #!HY_Leveys                           ; $0B katkesi ennenaikaisesti seinään päin kääntymiseen
    BCS .myohassa
    LDA.W #HY_T_Poispain
    JSL TG_VirheTeksti
    JMP .nollaa
  .myohassa:
    JSR .kulunut
    CMP.W #!HY_Leveys
    BCS +
    LDA.W #!HY_Leveys
+   PHA
    JSL TG_TasoX
    PLA
    SEC
    SBC.W HY_MinViive,X
    PHA
    LDA.W HY_IkLeveys,X
    TAX
    PLA
    JSL TG_Ohi
    JMP .nollaa

  .painoiko:
    LDA.B DP_Controller1New
    AND.W JumpBinding
    RTS

  .kulunut:
    LDA.L TG_Ruudut
    SEC
    SBC.L HY_IkkunaAlku
    RTS

HY_Vieressa:
    LDA.L TGP_Auki
    ORA.L TG_Paluulla
    ORA.L HY_Kerrottu
    ORA.W SamusYDirection
    BNE .paluu
    JSL TG_TasoX
    LDA.W SamusXPosition
    CMP.W HY_Viereen,X
    BCC .paluu
    LDA.W #$0001
    STA.L HY_Kerrottu
    LDA.W #HY_T_Pylvas
    JSL TG_VirheTeksti
  .paluu:
    RTS

HY_T_Poispain: db "HOLD AWAY FROM THE WALL",0
HY_T_Pylvas:   db "DELAY THE WALL JUMP MORE",0
