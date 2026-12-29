; Peruspelin HARD:
; 1) Vaarallisten alueiden (Norfair, Wrecked Ship, Maridia, Tourian) hidas valoisuuspulssi 1,0x <-> 0,85x
;    (päivittää DP_Brightness-arvon pelitilassa $08 -> NMI:n oma Update_IO_Registers kirjoittaa $2100:aan ilman NMI-kuormaa).
; 2) Tiukemmat pakoajat: Ceres 1:00 -> 0:45, Zebes 3:00 -> 2:00.

org $809E0D                         ; ProcessTimer_CeresStart: LDA.W #$0100 : JSL.L SetTimer (7 tavua)
    JSR.W HP_CeresAika
    JSL SetTimer

org $809E20                         ; ProcessTimer_MotherBrainStart: LDA.W #$0300 : JSL.L SetTimer (7 tavua)
    JSR.W HP_ZebesAika
    JSL SetTimer

org !ROM_HardPeli_80_Alku

; Kutsutaan BR_PeliRuudusta (GameState == 8, BR_Tila == 0, V2_PeliValinta != 0). A, X, Y 16-bittisiä.
HP_ValoPulssi:
    LDA.L BR_Vaikea                 ; HARD-pomotaisteluilla on oma valo
    BNE .paluu
    LDA.W GameState
    CMP.W #$0008
    BNE .paluu
    LDA.W AreaIndex                 ; 2=Norfair, 3=Wrecked Ship, 4=Maridia, 5=Tourian
    CMP.W #$0002
    BCC .paluu
    CMP.W #$0006
    BCS .paluu
    SEP #$20
    LDA.B DP_Brightness
    AND.B #$8C                      ; kosketaan vain normaaliin kirkkauteen ($0D..$0F tai ovensiirtymän $1F), ei häivytyksiin
    CMP.B #$0C
    BNE .paluu8
    REP #$20
    PHX
    LDA.L HP_ValoRuutu
    INC
    STA.L HP_ValoRuutu
    LSR #4                          ; 16 askelta x 16 ruutua = 256 ruutua (~4,27 s) per sykli
    AND.W #$000F
    TAX
    SEP #$20
    LDA.L .pulssi,X
    STA.B DP_Brightness
    REP #$20
    PLX
  .paluu:
    RTL
  .paluu8:
    REP #$20
    RTL

; 15/15 = 1,00x, 14/15 = 0,93x, 13/15 = 0,867x (~0,85x). Symmetrinen, hidas hengitys.
  .pulssi:
    db $0F,$0F,$0F,$0F,$0F, $0E,$0E,$0E, $0D,$0D,$0D,$0D,$0D, $0E,$0E,$0E

; Palauttaa A = Ceresin pakoaika BCD-muodossa ($0045 HARDissa, $0100 normaalisti).
HP_CeresAika:
    LDA.L BR_Tila
    BNE .norm
    LDA.L V2_PeliValinta
    BEQ .norm
    LDA.W #$0045
    RTS
  .norm:
    LDA.W #$0100
    RTS

; Palauttaa A = Zebesin pakoaika BCD-muodossa ($0200 HARDissa, $0300 normaalisti).
HP_ZebesAika:
    LDA.L BR_Tila
    BNE .norm
    LDA.L V2_PeliValinta
    BEQ .norm
    LDA.W #$0200
    RTS
  .norm:
    LDA.W #$0300
    RTS

warnpc !ROM_HardPeli_80_Loppu+1
