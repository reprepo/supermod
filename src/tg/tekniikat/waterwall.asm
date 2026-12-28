; tila 640
; Underwater wall jump (Fish Tank Climb): yhden seinän seinähyppy vedessä ilman Gravity-pukua.
;
; Vedessä hypyn ikkuna on sama 8 ruutua kuin kuivalla (WJ_Ruutu), mutta pystynopeus on pieni (0,5 px/ruutu Hi-Jumpilla) ja
; hyppynapin irrottaminen katkaisee nousun heti. Pitämällä hyppynappia pohjassa ja irrottamalla sen vain hetkeksi ennen uutta
; potkua (lyhyt painallus seinää kohti, sitten poispäin ja hyppy) Samus pysyy seinän 8 pikselin säteellä ja nousee tasaisesti:
; mitattu pelissä +3,5–4,0 px/hyppy Hi-Jumpilla ja +1,0–1,1 px/hyppy ilman Hi-Jumpia. Tavallinen hyppy vedessä nousee 101 px
; Hi-Jumpilla ja 49 px ilman.

!WW_Pinta  = 12*16

WW_EdLiike = !TG_TekniikanMuisti+16     ; MovementType edellisellä ruudulla (WJ_Ruutu käyttää +0..+5)
WW_EdY     = !TG_TekniikanMuisti+18     ; SamusYPosition edellisessä vedenalaisessa seinähypyssä (0 = ei vielä)
WW_Laskeva = !TG_TekniikanMuisti+20     ; peräkkäisiä vedenalaisia hyppyjä, joissa ei noustu

TG_waterwall:
    %TG_Tekniikka(!Morph|!HiJump, 0, 0, 0, 0, WW_Ruutu, WW_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "HOLD ",!N_Hyppy," UNDERWATER, RELEASE",!N_Rivi,"BRIEFLY TO KICK AGAIN.",!N_Rivi,"TAP INTO THE WALL FAST",0
  .o2: db "DIVE UNDER THE WALL AND",!N_Rivi,"CLIMB OUT ON ONE WALL",0
  .o3: db "A TALLER CLIMB.",!N_Rivi,"KEEP ",!N_Hyppy," HELD AND STAY",!N_Rivi,"CLOSE TO THE WALL",0
  .o4: db "SPIN JUMP OVER THE LAVA",!N_Rivi,"CATCH THE WALL MID-AIR",!N_Rivi,"AND CLIMB TO THE TOP",0
  .o5: db "NO HI-JUMP BOOTS.",!N_Rivi,"EACH KICK GAINS 1 PIXEL.",!N_Rivi,"STAY STEADY TO THE TOP",0
WW_Nopeammin: db "HOLD ",!N_Hyppy," AND KICK FASTER",0

WW_Yritys:
    LDA.W #$0000
    STA.L WW_EdY
    STA.L WW_Laskeva
    RTL

WW_Ruutu:
    LDA.W SamusYPosition
    CMP.W FX_YPosition                          ; vedenpinnan yläpuolella kuiva seinähyppy ei laskeudu vedenalaiseksi
    BCC .pinnalla
    %TG_Kutsu(WJ_Ruutu)
    BRA .tarkista
  .pinnalla:
    LDA.W #$0000
    STA.L WJ_IkkunaAlku
    STA.L WJ_Painettu
    LDA.W MovementType
    AND.W #$00FF
    STA.L WJ_EdLiike
  .tarkista:
    LDA.L WW_EdLiike
    TAY
    LDA.W MovementType
    AND.W #$00FF
    STA.L WW_EdLiike
    CMP.W #$0014
    BEQ .seinahyppy
    LDA.W SamusYDirection                       ; maassa -> nollaa noususeuranta
    BNE .paluu
    LDA.W #$0000
    STA.L WW_EdY
    STA.L WW_Laskeva
  .paluu:
    RTL

  .seinahyppy:
    CPY.W #$0014
    BEQ .paluu
    LDA.W SamusYPosition
    CMP.W FX_YPosition                          ; vedenpinnan yläpuolella -> kuiva hyppy
    BCC .kuivalla
    LDX.W SamusYPosition
    LDA.L WW_EdY
    BEQ .tallenna
    CMP.W SamusYPosition                        ; edellinen Y <= uusi Y -> ei noussut
    BCC .eiNoussut
    BEQ .eiNoussut
    LDA.W #$0000
    STA.L WW_Laskeva
    BRA .tallenna
  .eiNoussut:
    LDA.L WW_Laskeva
    INC
    STA.L WW_Laskeva
    CMP.W #$0002
    BCC .tallenna
    LDA.W #WW_Nopeammin
    JSL TG_Palaute
  .tallenna:
    TXA
    STA.L WW_EdY
    RTL
  .kuivalla:
    LDA.W #$0000
    STA.L WW_EdY
    STA.L WW_Laskeva
    RTL
