; Suuri finaali: kaksi tärkeintä tekniikkaa joka sivulta. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
; Osien 1 ja 2 huoneista ei pääse läpi ilman tekniikoita, joten niillä ei ole omia rutiineja.

TG_finaali:
    %TG_Osa(!Morph, 0, 0, 0, 0, 0, 0, 1, .o1)
    %TG_Osa(!Speed, 0, 0, 0, 0, 0, 0, 1, .o2)
    %TG_Osa(!Morph|!Bombs, 0, 0, 10, 0, FI_Ruutu3, FI_Yritys3, 3, .o3)
  .o1: db "MOCKBALL TWICE",!N_Rivi,"THEN WALL JUMP UP",0
  .o2: db "SHORT CHARGE. PRESS ",!N_Alas,!N_Rivi,"AT THE EDGE AND SPARK",!N_Rivi,"OVER THE LAVA",0
  .o3: db "GATE GLITCH WITH A SUPER",!N_Rivi,"DAMAGE BOOST OFF A RIPPER",!N_Rivi,"THEN BOMB JUMP UP",0

FI_Ruutu3:
    %TG_Kutsu(GG_Ruutu)
    RTL
FI_Yritys3:
    %TG_Kutsu(GG_Yritys)
    RTL
