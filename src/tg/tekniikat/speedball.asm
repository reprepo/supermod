; Speedball: mockball täydessä vauhdissa. Samus menee palloksi juuri ennen laskeutumista, ja sininen vauhti säilyy: pallo rikkoo
; vauhtilohkot ja kulkee 9-10 pikseliä ruudussa.
;
; Täysi vauhti (SamusBoostCounter = 4) säilyy samoilla ehdoilla kuin mockballissa (mockball.asm):
; - alas painetaan ilmassa kahdesti, ja hyppynappi on pohjassa painallusten välissä. Muuten peli lopettaa vauhdin.
; - pallo koskee lattiaan, kun muuttuminen on vielä kesken: se kestää 5 ruutua.
; - eteen on pohjassa, kun muuttuminen loppuu.
; Ikkuna on siksi sama 9 ruutua ja seuranta yhteinen (MB_Seuraa), mutta Samus lentää sen aikana 5 laattaa. Lyhinkin hyppy kantaa
; täydessä vauhdissa 8 laattaa.

!SPB_Sininen  = 4                ; SamusBoostCounter täydessä vauhdissa

TG_speedball:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, SPB_Ruutu, 0)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "RUN ",!N_Juoksu," UNTIL YOU FLASH",!N_Rivi,"HOLD JUMP ",!N_Hyppy," AND PRESS ",!N_Alas,!N_Alas,!N_Rivi,"BEFORE LANDING, HOLD ",!N_Oikea,0
  .o2: db "FLASH, JUMP ",!N_Hyppy," ",!N_Alas,!N_Alas," ",!N_Oikea,!N_Rivi,"A SPEEDING BALL",!N_Rivi,"BREAKS THE BLOCKS",0
  .o3: db "TWO GAPS IN A ROW",!N_Rivi,"BUILD UP SPEED AGAIN",0
  .o4: db "FLASH AND LEAP THE LAVA",!N_Rivi,"MORPH AS YOU LAND",0
  .o5: db "LEAP LOW OVER THE LAVA",!N_Rivi,"SPEEDBALL INTO THE GAP",!N_Rivi,"THEN WALL JUMP UP",0
SPB_PidaHyppy: db "HOLD ",!N_Hyppy," WHILE PRESSING ",!N_Alas,!N_Alas,0
SPB_PidaEteen: db "HOLD FORWARD WHEN YOU LAND",0
SPB_Juokse:    db "RUN ",!N_Juoksu," LONGER TO FLASH",0

SPB_Ruutu:
    JSL MB_Seuraa
    BEQ .paluu
    DEC
    BNE .katosi
    LDA.L MB_EdPorras
    CMP.W #!SPB_Sininen
    BNE .hidas
    LDA.L MB_Kohta
    LDX.W #!MB_Leveys
    JSL TG_Onnistui
  .paluu:
    RTL
  .katosi:
    LDA.L MB_Kadotti
    BEQ +
    LDA.W #SPB_PidaHyppy
    BRA ++
+   LDA.L MB_Lahtoporras
    CMP.W #!SPB_Sininen
    BNE .hidas
    LDA.W #SPB_PidaEteen
    BRA ++
  .hidas:                                       ; tavallinen mockball tai hidas pallo
    LDA.W #SPB_Juokse
++  JSL TG_VirheTeksti
    RTL
