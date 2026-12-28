; BALL-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
; Osien 1 ja 2 huoneista ei pääse läpi ilman tekniikoita, joten niillä ei ole omia rutiineja.

!LB_Kuilu = 32*16               ; osa 3: tästä oikealle on double bomb jumpin kuilu

LB_Kuilussa = !TG_TekniikanMuisti+32     ; osa 3: 1 = Samus on kuilun puolella

TG_loppuball:
    %TG_Osa(!Morph, 0, 0, 0, 0, 0, 0, 1, .o1)
    %TG_Osa(!Morph|!Bombs|!Speed, 0, 0, 0, 0, 0, 0, 1, .o2)
    %TG_Osa(!Morph|!Bombs, 0, 0, 0, 0, LB_Ruutu3, LB_Yritys3, 4, .o3)
  .o1: db "MOCKBALL OVER THE FLOOR",!N_Rivi,"THEN MORPH IN MID-AIR",!N_Rivi,"INTO THE GAP",0
  .o2: db "SPEEDBALL PAST THE LAVA",!N_Rivi,"THEN BOMB JUMP UP",0
  .o3: db "DIAGONAL BOMB JUMP TWICE",!N_Rivi,"THEN DOUBLE BOMB JUMP",!N_Rivi,"NINE FAST LIFTS IN A ROW",0

; Osa 3. Pylväs laskee nopeita nousuja putkesta (TG_Putki), joten rakojen onnistumiset nollataan ennen kuilua.
LB_Yritys3:
    %TG_Kutsu(DBJ_Yritys)
    RTL

LB_Ruutu3:
    LDA.W SamusXPosition
    CMP.W #!LB_Kuilu
    BCS .kuilu
    LDA.W #$0000
    STA.L LB_Kuilussa
    %TG_Kutsu(VB_Ruutu)
    RTL
  .kuilu:
    LDA.L LB_Kuilussa
    BNE +
    INC
    STA.L LB_Kuilussa
    LDA.W #$0000
    STA.L TG_Putki
+   %TG_Kutsu(DBJ_Ruutu)
    RTL
