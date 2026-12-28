; Hell run: kuuma huone ilman Variaa. Energiaa kuluu 15 sekunnissa, joten huoneen läpi on juostava pysähtymättä.
;
; Kuumuus on rungon asetus (kuuma, vesi.asm). Tasoilla 1-3 runko täyttää loppuneen energian (TG_Energia), mutta portti ei silloin
; aukea. Viimeisellä tasolla energian loppuminen tappaa.

!HE_Seisoo = 24                         ; ruutuja paikallaan ennen neuvoa

HE_Energia = !TG_TekniikanMuisti+0      ; edellisellä ruudulla
HE_Loppui  = !TG_TekniikanMuisti+2      ; 1 = energia loppui tällä yrityksellä
HE_Valmis  = !TG_TekniikanMuisti+4      ; 1 = yritys on ratkennut
HE_Paikka  = !TG_TekniikanMuisti+6      ; ruutuja paikallaan

TG_hellrun:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, HE_Ruutu, HE_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "HEAT EATS YOUR ENERGY",!N_Rivi,"HOLD ",!N_Juoksu," AND DO NOT STOP",0
  .o2: db "JUMP BEFORE THE BLOCKS",!N_Rivi,"SO YOU NEVER BUMP INTO ONE",0
  .o3: db "MORPH INTO THE TUNNELS",!N_Rivi,"A MOCKBALL IS THE FASTEST",0
  .o4: db "NO ENERGY TO WASTE",!N_Rivi,"SHORT JUMPS ARE FASTER",0
HE_Hidas:  db "TOO SLOW: OUT OF ENERGY",0
HE_Hyva:   db "YOU MADE IT",0
HE_Seis:   db "DO NOT STOP",0

; Tästä eteenpäin yritys on perillä: portin eteen (tasolla 4 ei ole porttia, joten maaliviiva)
HE_Perilla: dw 37*16, 69*16, 101*16, 139*16

HE_Yritys:
    LDA.W #$0000
    STA.L HE_Loppui
    STA.L HE_Valmis
    STA.L HE_Paikka
    STA.L TGP_Auki
    DEC
    STA.L HE_Energia
    RTL

HE_Ruutu:
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.L HE_Energia
    CMP.W Energy
    BCS +
    LDA.W #$0001                                ; energia nousi: se oli loppunut
    STA.L HE_Loppui
    LDA.L HE_Valmis                             ; jos energia loppui vielä portin ja maalin välissä, suoritus ei kelpaa
    BEQ +
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L TG_Kesken
    LDA.W #HE_Hidas
    JSL TG_VirheTeksti
    RTL
+   LDA.W Energy
    STA.L HE_Energia
    LDA.L HE_Valmis
    BNE .paluu
    JSL TG_TasoX
    LDA.W SamusXPosition
    CMP.W HE_Perilla,X
    BCS .perilla
    CMP.L TG_EdellinenX
    BEQ +
    LDA.W #$0000
    STA.L HE_Paikka
  .paluu:
    RTL
+   LDA.L HE_Paikka
    INC
    STA.L HE_Paikka
    CMP.W #!HE_Seisoo
    BNE .paluu
    LDA.W #HE_Seis
    JSL TG_Palaute
    RTL

  .perilla:
    LDA.W #$0001
    STA.L HE_Valmis
    LDA.L HE_Loppui
    BEQ +
    LDA.W #HE_Hidas
    JSL TG_VirheTeksti
    BRA .vapaaLoppu
+   LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus                             ; ennen TG_Kesken=0:aa, jotta sekoitus (SK_VapaaOnnistui) läpäisee vapaan tason
    LDA.W #HE_Hyva
    JSL TG_Palaute
  .vapaaLoppu:
    JSL TG_TasoX
    BNE .paluu
    LDA.W #$0000                                ; vapaa taso (ei maalia): kuumuus pysähtyy perillä
    STA.L TG_Kesken
    RTL
