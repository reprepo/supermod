; Yhden seinän wall jump: hypyn jälkeen ohjataan takaisin samaan seinään ja hypätään siitä uudestaan.
;
; Ajoitus on sama kuin tavallisessa wall jumpissa, joten ikkunan tunnistaa WJ_Ruutu. Jokainen hyppy nostaa enintään 100 pikseliä: siihen
; pääsee, kun seinästä ohjataan pois 12-20 ruutua ennen paluuta. Heti takaisin ohjaava nousee vain 40-60 pikseliä.

YS_EdLiike = !TG_TekniikanMuisti+16     ; MovementType edellisellä ruudulla. WJ_Ruutu käyttää muistin alkua
YS_Suunta  = !TG_TekniikanMuisti+18     ; edellisen seinähypyn suunta, 0 = maasta lähdön jälkeen ei ole hypätty

TG_yksiseina:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, YS_Ruutu, 0)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "KICK OFF THE WALL AND",!N_Rivi,"STEER BACK TO IT",!N_Rivi,"THEN KICK AGAIN",0
  .o2: db "TWO KICKS FROM ONE WALL",!N_Rivi,"STEER BACK IN BETWEEN",0
  .o3: db "FOUR KICKS FROM ONE WALL",!N_Rivi,"DO NOT HURRY BACK TO IT",0
  .o4: db "JUMP TO THE WALL",!N_Rivi,"THE LAVA IS DEADLY",0
  .o5: db "CLIMB THE WALL",!N_Rivi,"THEN RUN AND MOCKBALL",!N_Rivi,"OVER THE LAVA",0
YS_Vaihtui: db "USE THE SAME WALL",0

YS_Ruutu:
    JSL WJ_Ruutu
    LDA.L YS_EdLiike
    TAY
    LDA.W MovementType
    AND.W #$00FF
    STA.L YS_EdLiike
    CMP.W #$0014
    BEQ .seinahyppy
    LDA.W SamusYDirection                       ; maassa
    BNE .paluu
    LDA.W #$0000
    STA.L YS_Suunta
  .paluu:
    RTL
  .seinahyppy:
    CPY.W #$0014
    BEQ .paluu
    LDA.W PoseXDirection
    AND.W #$00FF
    TAX
    LDA.L YS_Suunta
    TAY
    TXA
    STA.L YS_Suunta
    CPY.W #$0000
    BEQ .paluu
    STY.B DP_Temp12
    CMP.B DP_Temp12
    BEQ .paluu
    LDA.W #YS_Vaihtui
    JSL TG_Palaute
    JSL TG_Virhe
    RTL
