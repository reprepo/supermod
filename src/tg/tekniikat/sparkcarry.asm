; tila 768
; Shinechargen kuljetus: lataus otetaan radalla ja viedään esteiden yli ja läpi paikkaan, josta spark lähtee.
;
; Mitattu pelissä: lataus kestää 179 ruutua ja säilyy juostessa, volteissa, pallona ja pallon avauksessa. Hyppynappi paikaltaan
; ja ylös tai tähtäys voltissa laukaisevat sparkin, joten matkalla hypätään vain juoksusta.
; Pylväs aukeaa, kun spark lähtee tason laukaisupaikalta, ja sulkeutuu, jos lento ei päättynyt perille.

!KUL_Ladattu  = $0001           ; SpecialSamusPaletteType
!KUL_Laukaisu = $0006

KUL_EdTyyppi = !TG_TekniikanMuisti+0     ; SpecialSamusPaletteType edellisellä ruudulla
KUL_Lento    = !TG_TekniikanMuisti+2     ; 1 = laukaisupaikalta lähtenyt spark on kesken
KUL_Kerrottu = !TG_TekniikanMuisti+4     ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_sparkcarry:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, KUL_Ruutu, KUL_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "RUN, THEN CROUCH WHEN BLUE",!N_Rivi,"KEEP MOVING. A STANDING",!N_Rivi,"JUMP USES THE CHARGE UP",0
  .o2: db "CROUCH NEAR THE BLOCKS",!N_Rivi,"SPIN JUMP OVER THEM AND",!N_Rivi,"SPARK UP ON THE PALE FLOOR",0
  .o3: db "ROLL THROUGH THE TUNNEL",!N_Rivi,"THE CHARGE STAYS ON",!N_Rivi,"SPARK UP ON THE PALE FLOOR",0
  .o4: db "CARRY THE CHARGE ACROSS",!N_Rivi,"JUMP AT THE LAVA, PRESS ",!N_Ylos,!N_Rivi,"THEN HOLD ",!N_Hyppy," AND ",!N_Oikea,0
  .o5: db "SPARK FROM THE PALE FLOOR",!N_Rivi,"HOLD ",!N_Hyppy," AND ",!N_TahtaaYlos,!N_Rivi,"TO FLY UP THE SLANT",0

; Laukaisupaikka alkaa kohdasta Vasen ja pylvään puoli kohdasta Oikea. Lennon pitää päättyä: vähintään LoppuX, enintään LoppuY
KUL_Vasen: dw 1008, 976, 928, 944, 944
KUL_Oikea: dw 1360, 1056, 1008, 1280, 1040
KUL_LoppuX: dw 0, 0, 0, 1280, 0
KUL_LoppuY: dw 9999, 232, 232, 9999, 186
KUL_Suunnat: dw KUL_T_Kuilu, KUL_T_Kuilu, KUL_T_Kuilu, KUL_T_Aukko, KUL_T_Vino

KUL_Yritys:
    LDA.W #$0000
    STA.L KUL_EdTyyppi
    STA.L KUL_Lento
    STA.L KUL_Kerrottu
    STA.L TGP_Auki
    RTL

KUL_Ruutu:
    JSL TG_TasoX
    LDA.L KUL_EdTyyppi
    TAY
    LDA.W SpecialSamusPaletteType
    STA.L KUL_EdTyyppi
    CMP.W #!KUL_Laukaisu
    BNE .eiLaukaisua
    CPY.W #!KUL_Laukaisu
    BEQ .lento
    LDA.W SamusXPosition
    LDY.W #KUL_T_Aikaisin
    CMP.W KUL_Vasen,X
    BCC .virhe
    LDA.W #$0001
    STA.L KUL_Lento
    STA.L TGP_Auki
    RTL
  .eiLaukaisua:
    CMP.W #$0000
    BNE .lento
    CPY.W #!KUL_Ladattu
    BNE .lento
    LDY.W #KUL_T_Loppui
  .virhe:
    TYA
    JSL TG_VirheTeksti
    RTL
  .lento:                                       ; päättyikö laukaisupaikalta lähtenyt lento perille
    LDA.L KUL_Lento
    BEQ .ylhaalla
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BEQ .rts
    LDA.L KUL_EdTyyppi
    BNE .rts                                    ; lähtöasento ei ole vielä alkanut
    STA.L KUL_Lento
    LDA.W SamusXPosition
    CMP.W KUL_LoppuX,X
    BCC .vaara
    LDA.W KUL_LoppuY,X
    CMP.W SamusYPosition
    BCC .vaara
    JSL TG_Suoritus
  .rts:
    RTL
  .ylhaalla:                                    ; ylhäällä ilman sparkia: kerrotaan, miksi pylväs on kiinni
    LDA.L TGP_Auki
    ORA.L KUL_Kerrottu
    ORA.L TG_Paluulla
    BNE .rts
    TXA
    BEQ .rts                                    ; tasolla 1 ei ole pylvästä
    LDA.W MovementType
    AND.W #$00FE
    BNE .rts                                    ; vain seisoessa ja kävellessä
    LDA.W SamusXPosition
    CMP.W KUL_Oikea,X
    BCC .rts
    LDA.W #$0001
    STA.L KUL_Kerrottu
    LDY.W #KUL_T_Pylvas
    BRA .virhe
  .vaara:
    LDA.W #$0000
    STA.L TGP_Auki
    LDY.W KUL_Suunnat,X
    BRA .virhe

KUL_T_Aikaisin: db "TOO SOON. JUMP ONLY ON A RUN",0
KUL_T_Loppui:   db "CHARGE RAN OUT. GO FASTER",0
KUL_T_Pylvas:   db "CARRY A SPARK TO OPEN THIS",0
KUL_T_Kuilu:    db "SPARK STRAIGHT UP THE SHAFT",0
KUL_T_Aukko:    db "SPARK LEVEL WITH THE GAP",0
KUL_T_Vino:     db "SPARK UP THE SLANT",0
