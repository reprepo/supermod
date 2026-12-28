; BALL-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
; Huoneet on tehty niin, ettei niistä pääse läpi ilman tekniikoita, joten osilla ei ole omia rutiineja.

TG_loppuball:
    %TG_Osa(!Morph, 0, 0, 0, 0, 0, 0, 1, .o1)
    %TG_Osa(!Morph|!Bombs|!Speed, 0, 0, 0, 0, 0, 0, 1, .o2)
  .o1: db "MOCKBALL OVER THE FLOOR",!N_Rivi,"THEN MORPH IN MID-AIR",!N_Rivi,"INTO THE GAP",0
  .o2: db "SPEEDBALL PAST THE LAVA",!N_Rivi,"THEN BOMB JUMP UP",0
