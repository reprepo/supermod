; tila 640
; GT Code (Golden Torizo code): pidä tarkalleen A, B, X ja Y ($C0C0) pohjassa Golden Torizon huoneen latautuessa.
; Koodi kutsuu suoraan alkuperäisen pelin Golden Torizo -tarkistusta ($AAC917 -> BR_GTHuijaus -> $AAC91E..AAC95D),
; joka antaa aidosti 700 energiaa, 300 varatankkia, 100 ohjusta, 20 superia, 20 power bombia, esineet $F337 ja säteet $100F.

!GT_Kynnys  = 16*16             ; kynnys, josta "ovi" Golden Torizon huoneeseen alkaa
!GT_PaluuX  = 11*16             ; palautuskohta epäonnistumisen jälkeen
!GT_Pimeys  = 24                ; ruutuja oven siirtymää (aika irrottaa D-pad ja painaa A+B+X+Y)
!GT_ABXY    = $C0C0             ; A ($0080) + B ($8000) + X ($0040) + Y ($4000)
!GT_Suunnat = $0F00             ; ylös/alas/vasen/oikea

GT_Vaihe   = !TG_TekniikanMuisti+0      ; 0 = odottaa kynnystä, 1 = siirtymä käynnissä, 2 = onnistui
GT_Ajastin = !TG_TekniikanMuisti+2      ; ruutuja jäljellä ennen GT-koodin tarkistusta

TG_gtcode:
    %TG_Tekniikka(0, 0, 0, 0, 0, GT_Ruutu, GT_Yritys)
    dw .o1
  .o1: db "STEP INTO THE GATEWAY",!N_Rivi,"RELEASE D-PAD, HOLD A B X Y",!N_Rivi,"DURING THE FADE FOR GT CODE",0

GT_Yritys:
    LDA.W #$0000
    STA.L GT_Vaihe
    STA.L GT_Ajastin
    STA.L TGP_Auki
    STZ.W ReserveEnergy
    STZ.W MaxReserveEnergy
    STZ.W ReserveTankMode
    RTL

GT_Ruutu:
    LDA.L GT_Vaihe
    BEQ .odota
    CMP.W #$0001
    BEQ .siirtyma
    RTL

  .odota:
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.W SamusXPosition
    CMP.W #!GT_Kynnys
    BCC .paluu
    LDA.W #$0001
    STA.L GT_Vaihe
    LDA.W #!GT_Pimeys
    STA.L GT_Ajastin
    LDA.W #$0000                                ; lukitaan Samus oven siirtymän ajaksi
    JSL Run_Samus_Command
    RTL

  .siirtyma:
    LDA.L GT_Ajastin
    DEC
    STA.L GT_Ajastin
    BEQ .tarkista
    CMP.W #$0008
    BCS .himmenna
    SEP #$20
    LDA.B #$02
    STA.B DP_Brightness
    REP #$20
  .paluu:
    RTL

  .himmenna:
    SEP #$20
    LDA.B DP_Brightness
    BEQ +
    DEC
    STA.B DP_Brightness
+   REP #$20
    RTL

  .tarkista:
    SEP #$20
    LDA.B #$0F
    STA.B DP_Brightness
    REP #$20
    LDA.W #$0001                                ; vapauta Samus
    JSL Run_Samus_Command
    LDA.W #$0002                                ; Norfair (AreaIndex != 0 Golden Torizolle)
    STA.W AreaIndex
    JSL $AAC917                                 ; alkuperäisen ROMin GT Code -tarkistus (BR_GTHuijaus -> $AAC91E..AAC95D)
    STZ.W AreaIndex
    LDA.W EquippedItems
    CMP.W #$F337
    BNE .epaonnistui
    LDA.W #$0002
    STA.L GT_Vaihe
    LDA.W #$0001
    STA.L TGP_Auki
    JSL LoadSamusSuitPalette
    JSL TG_Suoritus
    LDA.W #GT_T_Onnistui
    JSL TG_Palaute
    RTL

  .epaonnistui:
    LDA.W #$0000
    STA.L GT_Vaihe
    LDA.W #!GT_PaluuX
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    LDA.B DP_Controller1Input
    BIT.W #!GT_Suunnat
    BNE .suunta
    AND.W #!GT_ABXY
    CMP.W #!GT_ABXY
    BNE .puuttuu
    LDA.W #GT_T_Vain
    JSL TG_VirheTeksti
    RTL
  .suunta:
    LDA.W #GT_T_Suunta
    JSL TG_VirheTeksti
    RTL
  .puuttuu:
    LDA.W #GT_T_Puuttuu
    JSL TG_VirheTeksti
    RTL

GT_T_Suunta:   db "RELEASE D-PAD",0
GT_T_Puuttuu:  db "HOLD A B X Y",0
GT_T_Vain:     db "HOLD ONLY A B X Y",0
GT_T_Onnistui: db "GT CODE",0
