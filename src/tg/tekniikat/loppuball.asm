; BALL-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
; Osien 1 ja 2 huoneista ei pääse läpi ilman tekniikoita, joten niillä ei ole omia rutiineja.

!LB_Kuilu = 32*16               ; osa 3: tästä oikealle on double bomb jumpin kuilu

; Osa 4: ylemmän tasanteen vasen reuna, alemman tasanteen lattia ja sen korkeus lähtölattiasta. Samat kuin kartassa: testit/test_tg_loppu.py tarkistaa.
LB_Ylempi  = 37*16
LB_Alempi  = 23*16
!LB_Nousu   = 4*16

LB_Kuilussa = !TG_TekniikanMuisti+32     ; osa 3: 1 = Samus on kuilun puolella
LB_Toinen   = !TG_TekniikanMuisti+34     ; osa 4: 1 = ensimmäinen ketju onnistui, ja toinen lähtee alemmalta tasanteelta

TG_loppuball:
    %TG_Osa(!Morph, 0, 0, 0, 0, 0, 0, 1, .o1)
    %TG_Osa(!Morph|!Bombs|!Speed, 0, 0, 0, 0, 0, 0, 1, .o2)
    %TG_Osa(!Morph|!Bombs, 0, 0, 0, 0, LB_Ruutu3, LB_Yritys3, 4, .o3)
    %TG_Osa(!Morph|!Bombs, 0, 0, 0, 0, LB_Ruutu4, LB_Yritys4, 6, .o4)
  .o1: db "MOCKBALL OVER THE FLOOR",!N_Rivi,"THEN MORPH IN MID-AIR",!N_Rivi,"INTO THE GAP",0
  .o2: db "SPEEDBALL PAST THE LAVA",!N_Rivi,"THEN BOMB JUMP UP",0
  .o3: db "DIAGONAL BOMB JUMP TWICE",!N_Rivi,"THEN DOUBLE BOMB JUMP",!N_Rivi,"NINE FAST LIFTS IN A ROW",0
  .o4: db "CHAINED BOMB JUMP TWICE:",!N_Rivi,"TWO PUSHES IN THE AIR",!N_Rivi,"THEN FOUR OVER THE LAVA",0
LB_T_Alempi: db "FIRST TWO PUSHES IN THE AIR",0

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

; Osa 4: kaksi ketjua jatkuvaa vinoa bomb jumpia. Alemmalle tasanteelle pääsee hyppäämälläkin, joten kumpikin ketju lasketaan
; tekniikan omalla rutiinilla: sen avaama portti vaihtaa ensin vain vaiheen.
LB_Yritys4:
    %TG_Kutsu(CB_Yritys)
    LDA.W #$0000
    STA.L LB_Toinen
    RTL

LB_Ruutu4:
    %TG_Kutsu(CB_Ruutu)
    LDA.L TG_Paluulla
    BNE .paluu
    LDA.L LB_Toinen
    BNE .toinen
    LDA.L TGP_Auki
    BEQ .paluu
    LDA.W #$0000
    STA.L TGP_Auki
    LDA.W SamusXPosition
    CMP.W #LB_Ylempi-8
    BCS .ohitti
    LDA.W #$0001
    STA.L LB_Toinen
    LDA.W #$0004
    STA.L CB_Vaadittu
    LDA.W #!LB_Nousu
    STA.L CB_Pohja
  .paluu:
    RTL
  .ohitti:                                      ; ketju vain ylemmälle tasanteelle
    LDA.W #LB_T_Alempi
    JSL TG_VirheTeksti
    RTL

  .toinen:                                      ; lähtölattialla molemmat ketjut alkavat alusta
    LDA.W SamusYDirection
    BNE .paluu
    LDA.W SamusYPosition
    CMP.W #LB_Alempi
    BCC .paluu
    JSL LB_Yritys4
    RTL
