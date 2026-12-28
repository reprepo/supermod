; tila 768
; Zebetite skip (koehuoneet)

TG_zebetiteskip:
    %TG_Tekniikka(!Morph|!HiJump|!Speed, !Ice|!Wave, 0, 0, 0, ZS_Ruutu, ZS_Yritys)
    dw .o1, .o2
  .o1: db "FREEZE THE RINKA IN WALL",!N_Rivi,"JUMP INTO IT TO CLIP",!N_Rivi,"THROUGH THE ZEBETITE",0
  .o2: db "CHARGE A SHINESPARK",!N_Rivi,"SPARK DIAGONALLY INTO",!N_Rivi,"THE STEP UNDER ZEBETITE",0

ZS_Yritys:
    LDA.L SRAMMirror_Event
    AND.W #$FFC7
    STA.L SRAMMirror_Event
    LDA.W #$0003
    STA.W Zebetite_destroyedCounter
    RTL

ZS_Ruutu:
    LDA.L SRAMMirror_Event
    AND.W #$FFC7
    STA.L SRAMMirror_Event
    LDA.L TG_Paluulla
    ORA.L TG_Maalissa
    BEQ +
    LDA.W Enemy_properties
    ORA.W #$0200
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40
    ORA.W #$0200
    STA.W Enemy_properties+$40
+   RTL
