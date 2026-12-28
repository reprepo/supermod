; tila 768
; Chain temporary blue: sininen tila alkaa speedballista ilman latauksen odotusta, ja samalla tilalla noustaan monen vauhtilohkorivin
; läpi. Hyppyjen ketju on sama kuin tekniikassa tempblue, ja sen rutiini tunnistaa hypyt ja avaukset.
;
; Mitattu pelissä:
; - Lattialla rullaavan sinisen pallon avaus jättää sinisen päälle, jos tähtäysnappi on pohjassa viimeistään 7 ruutua avauksesta
;   ja eteen on irti viimeistään 7 ruudun kuluttua. Latausta ei tule, joten hyppy on heti sininen eikä shinespark.
; - Sininen hyppy ei hidastu vauhtilohkoissa. Se nousee 93 pikseliä, joten neljän tai viiden laatan kerrokset sopivat pallolle.
; - Lohkot hajoavat myös sinisen Samuksen alta: laskeutumispaikka on aina kiveä.
; Pylväs aukeaa, kun sininen hyppy alkaa kyykystä ylimmästä välikerroksesta. Rako estää juoksun loppuosassa, joten sinisenä pääsee sinne
; vain alhaalta alkaneella ketjulla.

CT_EdLiike   = !TG_TekniikanMuisti+$20   ; tavut 0-19 ovat tekniikan tempblue
CT_EdSininen = !TG_TekniikanMuisti+$22
CT_Avaus     = !TG_TekniikanMuisti+$24   ; ruutuja siitä, kun pallo avattiin lattialla. 0 = ei kesken
CT_Auki      = !TG_TekniikanMuisti+$26
CT_Kerrottu  = !TG_TekniikanMuisti+$28   ; 1 = kiinni olevasta pylväästä on jo kerrottu

!CT_AvausKesto = 20                      ; näin kauan lattialla avatun pallon jälkeen sinisen loppuminen johtuu avauksesta

TG_chainblue:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, CT_Ruutu, CT_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "ROLL A SPEEDBALL. HOLD ",!N_TahtaaYlos,!N_Rivi,"PRESS ",!N_Ylos," AND LET GO OF ",!N_Oikea,!N_Rivi,"YOU CAN JUMP AT ONCE",0
  .o2: db "UNMORPH ON THE PALE FLOOR",!N_Rivi,"JUMP AND MORPH IN THE AIR",!N_Rivi,"LAND BLUE AND JUMP AGAIN",0
  .o3: db "STAY BLUE THROUGH",!N_Rivi,"THREE ROWS OF BLOCKS",0
  .o4: db "THREE ROWS AND A WALL",!N_Rivi,"DO NOT LAND IN THE SPIKES",0
CT_T_Tahtaa: db "HOLD AIM AS YOU UNMORPH",0
CT_T_Eteen:  db "LET GO OF FORWARD SOONER",0
CT_T_Pallo:  db "ROLL A SPEEDBALL INSTEAD",0
CT_T_Seina:  db "UNMORPH BEFORE THE WALL",0
CT_T_Portti: db "STAY BLUE THROUGH EVERY ROW",0

; Näin paljon lähtöviivaa ylempänä sinisen hypyn on alettava ja Samuksen seistävä pylvään kerroksessa
CT_Hyppy: dw 999, 76, 140, 156
CT_Hylly: dw 999, 140, 204, 220

CT_Yritys:
    LDA.W #$0000
    STA.L CT_EdLiike
    STA.L CT_EdSininen
    STA.L CT_Avaus
    STA.L CT_Auki
    STA.L CT_Kerrottu
    %TG_Kutsu(TB_Yritys)
    RTL

CT_Ruutu:
    LDA.W #$0001
    STA.L TB_Kerrottu                           ; tempbluen oma pylväsneuvo ei sovi tähän
    LDA.L TB_Hyppy
    PHA
    %TG_Kutsu(TB_Ruutu)
    JSR CT_Kyykysta
    LDA.W MovementType
    AND.W #$00FF
    TAY
    PLA
    BNE +
    LDA.L TB_Hyppy
    BEQ +
    JSR CT_HyppyAlkoi
+   JSR CT_Aloitus
    JSR CT_Hyllylla
    TYA
    STA.L CT_EdLiike
    LDA.L TB_EdSininen
    STA.L CT_EdSininen
    LDA.L TG_Paluulla
    BNE +
    LDA.L CT_Auki
    STA.L TGP_Auki
+   RTL

; Sininen loppui kyykyssä, jossa on lataus: Samus kyykistyi juoksusta eikä avannut palloa. Tempbluen neuvo tähtäyksestä ei auta tässä
CT_Kyykysta:
    LDA.L CT_EdSininen
    BEQ .rts
    LDA.L TB_EdSininen
    BNE .rts
    LDA.L CT_EdLiike
    CMP.W #$0005
    BNE .rts
    LDA.W SpecialPaletteTimer
    BEQ .rts
    LDA.W #CT_T_Pallo
    JSL TG_VirheTeksti
  .rts:
    RTS

; Samus nousi tällä ruudulla kyykystä siniseen hyppyyn
CT_HyppyAlkoi:
    JSL TG_TasoX
    JSR CT_Korkeus
    CMP.W CT_Hyppy,X
    BCC .rts
    LDA.W #$0001
    STA.L CT_Auki
  .rts:
    RTS

; A = Samuksen korkeus lähtöviivan lattiasta. Kyykky ja hyppy ovat matalampia kuin seisova, joten verrataan jalkoja
CT_Korkeus:
    LDA.L TB_Pohja
    CLC
    ADC.W #$0015
    SEC
    SBC.W SamusYPosition
    SBC.W SamusYRadius
    BPL +
    LDA.W #$0000
+   RTS

; Pallon avaus lattialla. Se ei ole hyppyketjun osa, joten tempblue ei saa laskea sitä. Y = MovementType
CT_Aloitus:
    CPY.W #$000F
    BNE .kesken
    LDA.L CT_EdLiike
    CMP.W #$0004
    BNE .kesken
    LDA.L TB_EdSininen
    BEQ .rts
    LDA.W #$0000
    STA.L TB_Avaus
    INC
    STA.L CT_Avaus
    RTS
  .kesken:
    LDA.L TB_EdSininen
    BNE .sininen
    LDA.L CT_EdSininen
    BEQ .nollaa
    LDA.L CT_Avaus
    BNE .avauksesta
    CPY.W #$0004
    BNE .rts
    LDA.L CT_EdLiike
    CMP.W #$0004
    BNE .rts
    LDA.W #CT_T_Seina
    BRA .teksti
  .avauksesta:
    LDA.W #CT_T_Tahtaa
    CPY.W #$0005
    BEQ .teksti
    LDA.W #CT_T_Eteen
  .teksti:
    JSL TG_VirheTeksti
  .nollaa:
    LDA.W #$0000
    STA.L CT_Avaus
  .rts:
    RTS
  .sininen:
    LDA.L CT_Avaus
    BEQ .rts
    INC
    CMP.W #!CT_AvausKesto
    BCC +
    LDA.W #$0000
+   STA.L CT_Avaus
    RTS

; Pylvään kerroksessa ilman ketjua: kertoo kerran, miksi pylväs on kiinni
CT_Hyllylla:
    LDA.L TG_Paluulla
    ORA.L CT_Auki
    ORA.L TB_EdSininen
    ORA.W SamusYDirection
    BNE .rts
    PHY
    JSL TG_TasoX
    PLY
    JSR CT_Korkeus
    CMP.W CT_Hylly,X
    LDA.W #$0000
    BCC .muista
    LDA.L CT_Kerrottu
    BNE .rts
    PHY
    LDA.W #CT_T_Portti
    JSL TG_VirheTeksti
    PLY
    LDA.W #$0001
  .muista:
    STA.L CT_Kerrottu
  .rts:
    RTS
