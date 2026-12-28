; Lava dive: sukelletaan laavaan ilman Gravitya ja noustaan seinähypyillä ylös, ennen kuin energia loppuu.
;
; Laava on pelin omaa (kartan asetus laava): hyppy on hidas ja matala, ja energiaa kuluu 15 sekunnissa Varian kanssa. Mitattu
; pelissä: Hi-Jump-hyppy nousee laavassa 175 pikseliä, joten sitä syvemmältä pääsee ylös vain seinähypyillä. Tasoilla 1-3 laava
; ei tapa: runko täyttää loppuneen energian (TG_Energia), eikä portti silloin aukea.

!LD_Alku     = 8*16             ; lähtötasanteen oikea reuna
!LD_Raja     = 15*16            ; tämän oikealla puolella ovat kuilu ja maalitasanne. Tasolla 1 vain tasanne
!LD_Pinta    = 12*16
!LD_Syvalla  = 23*16            ; täältä yksi hyppy ei riitä tasanteelle

LD_Kavi    = !TG_TekniikanMuisti+0      ; 1 = Samus on käynyt syvällä eikä ole sen jälkeen seissyt askelmalla
LD_Hypyt   = !TG_TekniikanMuisti+2      ; seinähypyt laavassa pohjalta lähdön jälkeen
LD_Loppui  = !TG_TekniikanMuisti+4      ; 1 = energia loppui tällä yrityksellä
LD_EdLiike = !TG_TekniikanMuisti+6
LD_Energia = !TG_TekniikanMuisti+8      ; edellisellä ruudulla

TG_lavadive:
    %TG_Tekniikka(!HiJump|!Varia, 0, 0, 0, 0, LD_Ruutu, LD_Yritys)
    dw .o1, .o2, .o2, .o4, .o5
  .o1: db "LAVA EATS YOUR ENERGY",!N_Rivi,"SINK IN AND WALL JUMP OUT",!N_Rivi,"HOLD ",!N_Hyppy," TO RISE HIGHER",0
  .o2: db "DIVE UNDER THE WALL AND",!N_Rivi,"WALL JUMP UP THE SHAFT",!N_Rivi,"BEFORE ENERGY RUNS OUT",0
  .o4: db "A WIDE SHAFT: CROSS IT",!N_Rivi,"WITH EVERY WALL JUMP",!N_Rivi,"NO ENERGY TO WASTE",0
  .o5: db "WEAVE PAST THE LEDGES",!N_Rivi,"NO ENERGY TO WASTE",0
LD_Loppu:  db "TOO SLOW: OUT OF ENERGY",0
LD_Yksi:   db "WALL JUMP TO GET HIGHER",0
LD_Lisaa:  db "KEEP WALL JUMPING",0
LD_Ylos:   db "OUT OF THE LAVA",0
LD_Pohjat: dw 24*16, 27*16, 42*16, 42*16, 42*16 ; pohjan y-raja tasoittain: ulkonemat ja paluuaskelmat jäävät ylemmäs

LD_Yritys:
    LDA.W #$0000
    STA.L LD_Kavi
    STA.L LD_Hypyt
    STA.L LD_Loppui
    STA.L TGP_Auki
    DEC
    STA.L LD_Energia
    RTL

LD_Ruutu:
    LDA.L LD_Energia
    BEQ +
    CMP.W Energy
    BCS +
    LDA.W #$0001                                ; energia nousi: se oli loppunut
    STA.L LD_Loppui
+   LDA.W Energy
    STA.L LD_Energia
    LDA.L LD_EdLiike
    TAY
    LDA.W MovementType
    AND.W #$00FF
    STA.L LD_EdLiike
    CMP.W #$0014
    BNE +
    CPY.W #$0014
    BEQ +
    LDA.W SamusYPosition
    CMP.W #!LD_Pinta
    BCC +
    LDA.L LD_Hypyt
    INC
    STA.L LD_Hypyt
+   LDA.W SamusYPosition
    CMP.W #!LD_Syvalla
    BCC .matalalla
    LDA.W #$0001
    STA.L LD_Kavi
    JSL TG_TasoX
    LDA.W SamusYPosition
    CMP.W LD_Pohjat,X                           ; ulkonemat ja paluuaskelmat eivät ole pohja
    BCC .matalalla
    LDA.W SamusYDirection
    BNE .pohjaPaluu
    LDA.L LD_Hypyt                              ; putosi takaisin pohjalle
    BEQ .pohjaPaluu
    LDY.W #LD_Yksi
    CMP.W #$0002
    BCC +
    LDY.W #LD_Lisaa
+   TYA
    JSL TG_VirheTeksti
    BRA .hypytNollaan
  .pohjaPaluu:
    RTL

  .matalalla:
    LDY.W SamusYDirection
    BNE .paluu
    LDY.W SamusXPosition
    CPY.W #!LD_Raja
    BCC .vasen
    CMP.W #!LD_Pinta
    BCS .paluu                                  ; seisoo kuilun ulkonemalla
    LDA.L LD_Kavi
    BEQ .vapaaNollaus
    LDA.L LD_Loppui
    BEQ .onnistui
    LDA.W #LD_Loppu
    JSL TG_VirheTeksti
  .vapaaNollaus:
    JSL TG_TasoX
    CPX.W #$0000
    BNE .alkuun
    LDA.W #$0000
    STA.L LD_Loppui
    LDA.W MaxEnergy                             ; vapaalla tasolla seuraava sukellus alkaa täydellä energialla
    STA.W Energy
    STA.L LD_Energia
    BRA .alkuun
  .vasen:
    CPY.W #!LD_Alku                             ; lähtötasanteella (ei askelmalla): uusi yritys alkaa ilman loppumislippua
    BCS .alkuun
    LDA.W #$0000
    STA.L LD_Loppui
    BRA .alkuun
  .onnistui:
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
    LDA.W #LD_Ylos
    JSL TG_Palaute
    BRA .vapaaNollaus
  .alkuun:
    LDA.W #$0000
    STA.L LD_Kavi
  .hypytNollaan:
    LDA.W #$0000
    STA.L LD_Hypyt
  .paluu:
    RTL
