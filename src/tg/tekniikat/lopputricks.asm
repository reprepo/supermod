; TRICKS-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
; Osat käyttävät tekniikoiden omia rutiineja (%TG_Kutsu). Osissa 1 ja 3 on kaksi tekniikkaa samassa huoneessa.

LT_Odotus = !TG_TekniikanMuisti+42      ; osa 1: ruutuja portin sulkeutumisesta uuteen yritykseen
LT_Vaihe  = !TG_TekniikanMuisti+42      ; osa 3: 0 = charge-hyökkäykset, 1 = viimeinen hyökkäys on vielä käynnissä, 2 = Crystal Flash

!LT_Uudestaan = 90

TG_lopputricks:
    %TG_Osa(!Morph, 0, 0, 10, 0, LT_Ruutu1, LT_Yritys1, 3, .o1)
    %TG_Osa(!Morph|!XRay, 0, 0, 0, 0, LT_Ruutu2, LT_Yritys2, 6, .o2)
    %TG_Osa(!Morph|!Bombs, !Charge|!Wave, 10, 10, 13, LT_Ruutu3, LT_Yritys3, 6, .o3)
    %TG_Osa(!HiJump, $100F, 0, 0, 0, LT_Ruutu4, LT_Yritys4, 6, .o4)
    %TG_Osa(!Morph, !Charge, 0, 4, 0, LT_Ruutu5, LT_Yritys5, 4, .o5)
  .o1: db "OPEN THE GREEN GATE",!N_Rivi,"JUMP OVER THE SHAFT",!N_Rivi,"THEN MOONFALL DOWN",0
  .o2: db "X-RAY CLIMB THE WALL",!N_Rivi,"THEN WALL JUMP OUT",0
  .o3: db "TWO CHARGE COMBOS, NO MISS",!N_Rivi,"TAKE A HIT FROM THE SPIKES",!N_Rivi,"THEN CRYSTAL FLASH",0
  .o4: db "CROSS THE LINE AND PAUSE",!N_Rivi,"ADD PLASMA AT THE BOOTS",!N_Rivi,"HIT TWO ORBS AT A TIME",0
  .o5: db "KRAID WITH FOUR SUPERS",!N_Rivi,"EVERY ONE MUST HIT",0

; Osa 1. Kuilun pohjalta ei pääse takaisin, joten osa alkaa alusta, kun portti ehtii kiinni.
LT_Ruutu1:
    %TG_Kutsu(GG_Ruutu)
    %TG_Kutsu(MF_Ruutu)
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.L TGP_Auki
    BNE .paluu
    LDA.L LT_Odotus
    INC
    STA.L LT_Odotus
    CMP.W #!LT_Uudestaan
    BNE .paluu
    LDX.W #$0000
    JSL TG_Uudestaan
  .paluu:
    RTL

LT_Yritys1:
    LDA.W #$0000
    STA.L LT_Odotus
    %TG_Kutsu(GG_Yritys)
    %TG_Kutsu(MF_Yritys)
    RTL

LT_Ruutu2:
    %TG_Kutsu(XR_Ruutu)
    RTL
LT_Yritys2:
    %TG_Kutsu(XR_Yritys)
    RTL

; Osa 3. Este aukeaa vasta Crystal Flashista, vaikka charge-hyökkäysten rutiini avaisi sen jo viimeisestä osumasta.
LT_Ruutu3:
    LDA.L LT_Vaihe
    CMP.W #$0002
    BCS .flash
    %TG_Kutsu(CH_Ruutu)
    LDA.L LT_Vaihe
    BNE .loppuu
    LDA.L TGP_Auki
    BEQ .paluu
    LDA.L TG_Paluulla
    BNE .paluu
    LDA.W #$0000
    STA.L TGP_Auki
    INC
    STA.L LT_Vaihe
    STA.L CF_Annettu                            ; ammukset on jo annettu, ja niitä on kulunut
    LDA.W #LT_T_Flash
    JSL TG_Palaute
  .paluu:
    RTL
  .loppuu:
    LDA.L CH_Laukesi
    BNE .paluu
    LDA.W #$0002
    STA.L LT_Vaihe
    RTL
  .flash:
    %TG_Kutsu(CF_Ruutu)
    RTL

LT_Yritys3:
    LDA.W #$0000
    STA.L LT_Vaihe
    %TG_Kutsu(CF_Yritys)
    %TG_Kutsu(CH_Yritys)
    RTL

LT_Ruutu4:
    %TG_Kutsu(MU_Ruutu)
    RTL
LT_Yritys4:
    %TG_Kutsu(MU_Yritys)
    RTL

LT_Ruutu5:
    %TG_Kutsu(KQ_Ruutu)
    RTL
LT_Yritys5:
    %TG_Kutsu(KQ_Ammukset)
    RTL

LT_T_Flash: db "NOW CRYSTAL FLASH",0
