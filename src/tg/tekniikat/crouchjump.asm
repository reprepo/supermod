; Crouch jump ja down-grab: hyppy kyykystä, ja huipulla alas-nuoli vetää jalat ylös reunan päälle.
;
; Mitattu pelissä ilman Hi-Jumpia, jalkojen korkeus huipulla: tavallinen hyppy 113 pikseliä, kyykystä 121, tavallinen alas
; tähdäten 122 ja molemmat yhdessä 130. Huoneiden reunat ovat 128 pikseliä korkeita, joten vain molemmat yhdessä riittävät.
; Alas painettuna yksin Samuksen korkeus puolittuu. Reunan yli pääsee, kun alas vaihtuu eteen-nuoleen jalkojen ollessa reunan
; yläpuolella: 13 ruutua hypyn huipun ympärillä. Alas ja eteen yhtä aikaa tähtää vinosti eikä lyhennä Samusta.

!CJ_Reuna   = 128
!CJ_Leveys  = 13
!CJ_Yritys  = 96                ; tätä matalammalla alas ei ole reunan yritys

CJ_EdLiike   = !TG_TekniikanMuisti+0
CJ_EdJalat   = !TG_TekniikanMuisti+2
CJ_EdAlas    = !TG_TekniikanMuisti+4    ; 1 = Samus tähtäsi edellisellä ruudulla suoraan alas
CJ_Alku      = !TG_TekniikanMuisti+6    ; jalkojen korkeus hypyn alussa, 0 = hyppyä ei seurata
CJ_Kyykysta  = !TG_TekniikanMuisti+8
CJ_Yli       = !TG_TekniikanMuisti+10   ; ruutuja siitä, kun lyhennetyn Samuksen jalat nousivat reunan tasolle
CJ_Kohta     = !TG_TekniikanMuisti+12   ; irrotuksen kohta ikkunassa + 1, 0 = ei vielä
CJ_Vinossa   = !TG_TekniikanMuisti+14   ; 1 = huipulla painettiin alas ja eteen yhtä aikaa
CJ_EdSuunta  = !TG_TekniikanMuisti+16   ; SamusYDirection edellisellä ruudulla: hyppynapin irrotus kääntää sen heti
CJ_Noustu    = !TG_TekniikanMuisti+18   ; bitti jokaisesta reunasta, jolle on noustu crouch jumpilla
CJ_Kerrottu  = !TG_TekniikanMuisti+20   ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_crouchjump:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, CJ_Ruutu, CJ_Aloita)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "CROUCH ",!N_Alas," THEN HOLD JUMP ",!N_Hyppy,!N_Rivi,"PRESS ",!N_Alas," AT THE TOP",!N_Rivi,"THEN HOLD ",!N_Oikea,0
  .o3: db "THREE LEDGES",!N_Rivi,"CROUCH BEFORE EVERY JUMP",0
  .o4: db "SMALL STEPS",!N_Rivi,"THE LAVA IS DEADLY",0
  .o5: db "WALL JUMP UP THE SHAFT",!N_Rivi,"THEN TWO LEDGES",!N_Rivi,"OVER THE LAVA",0
CJ_Reunat:    db "CROUCH JUMP EVERY LEDGE",0
CJ_EiKyykkya: db "CROUCH BEFORE YOU JUMP",0
CJ_Matala:    db "HOLD ",!N_Hyppy," UNTIL THE TOP",0
CJ_Yhdessa:   db !N_Alas," ALONE FIRST, THEN FORWARD",0
CJ_EteenHeti: db "FORWARD RIGHT AFTER ",!N_Alas,0

; Reunojen lattiat tasoittain alhaalta ylös. Maalin edessä oleva pylväs aukeaa, kun kaikille on noustu crouch jumpilla: muuten
; reunat voisi nousta helposti yhden seinän hypyllä. Sama kuin kartoissa: testit/test_tg_crouchjump.py tarkistaa.
CJ_Lattiat:
    dw .t1, .t2, .t3, .t4, .t5, .loppu
  .t1: dw 0
  .t2: dw 21*16, 0
  .t3: dw 35*16, 27*16, 19*16, 0
  .t4: dw 35*16, 27*16, 19*16, 0
  .t5: dw 19*16, 11*16, 0
  .loppu: dw 20*16, 12*16, 0                    ; loppujumps, osa 1

CJ_Aloita:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L CJ_Noustu
    STA.L CJ_Kerrottu
    RTL

; Samus seisoo reunalla. A = 1, jos hän nousi sille crouch jumpilla, muuten 0
CJ_Reunalla:
    STA.B DP_Temp1E
    LDA.L TGP_Auki
    BNE .paluu
    JSL TG_TasoX
    LDY.W CJ_Lattiat,X
    LDA.W $0000,Y
    BEQ .paluu
    LDA.W SamusYPosition
    CLC
    ADC.W #21+4                                 ; keskikohdasta: laskeutuessa Samus voi olla vielä lyhennettynä
    AND.W #$FFF0
    STA.B DP_Temp1C
    LDX.W #$0001                                ; reunan bitti
  .seuraava:
    LDA.W $0000,Y
    CMP.B DP_Temp1C
    BEQ .tama
    INY
    INY
    TXA
    ASL
    TAX
    LDA.W $0000,Y
    BNE .seuraava
    LDA.W #$0000                                ; alempana kuin mikään reuna: pylväästä saa kertoa taas
    STA.L CJ_Kerrottu
  .paluu:
    RTS
  .tama:
    LDA.B DP_Temp1E
    BEQ +
    TXA
    ORA.L CJ_Noustu
    STA.L CJ_Noustu
+   LDA.W $0002,Y
    BNE .paluu                                  ; ei vielä ylin reuna
    TXA                                         ; kaikki bitit: ylimmän reunan bitti * 2 - 1
    ASL
    DEC
    CMP.L CJ_Noustu
    BEQ .auki
    LDA.L CJ_Kerrottu
    BNE .paluu
    LDA.W #$0001
    STA.L CJ_Kerrottu
    LDA.W #CJ_Reunat
    JSL TG_VirheTeksti
    RTS
  .auki:
    LDA.W #$0001
    STA.L TGP_Auki
    RTS

CJ_Ruutu:
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    STA.B DP_Temp18                             ; jalat nyt
    LDA.W MovementType
    AND.W #$00FF
    STA.B DP_Temp1A
    STZ.B DP_Temp1C                             ; 1 = tähtää suoraan alas
    CMP.W #$0002
    BEQ .ilmassa
    CMP.W #$0006
    BEQ .ilmassa
    LDA.L CJ_Alku
    BNE +
    LDA.B DP_Temp1A                             ; seisoo tai kävelee
    CMP.W #$0002
    BCS .lopuksi
    LDA.W #$0000
    JSR CJ_Reunalla
    BRA .lopuksi
+   JSR .irrotus                                ; irrotus ja laskeutuminen voivat osua samaan ruutuun
    JSR .laskeutui
    LDA.W #$0000
    STA.L CJ_Alku
  .lopuksi:
    LDA.B DP_Temp1A
    STA.L CJ_EdLiike
    LDA.B DP_Temp18
    STA.L CJ_EdJalat
    LDA.B DP_Temp1C
    STA.L CJ_EdAlas
    LDA.W SamusYDirection
    STA.L CJ_EdSuunta
    RTL

  .ilmassa:
    LDA.W Pose
    CMP.W #$0017
    BEQ +
    CMP.W #$0018
    BEQ +
    CMP.W #$002D
    BEQ +
    CMP.W #$002E
    BNE ++
+   INC.B DP_Temp1C
++  LDA.B DP_Temp1A
    CMP.W #$0002
    BNE .seuraa
    LDA.L CJ_EdLiike
    CMP.W #$0002
    BEQ .seuraa
    CMP.W #$0006
    BEQ .seuraa
    LDX.W #$0000                                ; hyppy alkoi
    CMP.W #$0005
    BNE +
    INX
+   TXA
    STA.L CJ_Kyykysta
    LDA.L CJ_EdJalat
    STA.L CJ_Alku
    LDA.W #$0000
    STA.L CJ_Yli
    STA.L CJ_Kohta
    STA.L CJ_Vinossa
    STA.L CJ_EdAlas
  .seuraa:
    LDA.L CJ_Alku
    BEQ .lopuksi
    JSR .irrotus
    JSR .korkeus
    CMP.W #!CJ_Reuna
    BCS +
    LDA.L CJ_Yli                                ; huipun jälkeen lasketaan loppuun asti
    BEQ .vinossa
+   LDA.L CJ_Yli
    INC
    STA.L CJ_Yli
  .vinossa:
    LDA.W Pose                                  ; vinosti alas tähtäävät ilma-asennot
    CMP.W #$006B
    BEQ .merkitse
    CMP.W #$006C
    BEQ .merkitse
    CMP.W #$006F
    BEQ .merkitse
    CMP.W #$0070
    BEQ .merkitse
  .lopuksi2:
    JMP .lopuksi
  .merkitse:
    LDA.W #$0001
    STA.L CJ_Vinossa
    JMP .lopuksi

; A = kuinka korkealla lyhennetyn Samuksen jalat ovat hypyn alkuun verrattuna, vähintään 0
  .korkeus:
    LDA.L CJ_Alku
    SEC
    SBC.W SamusYPosition
    SBC.W #10
    BPL +
    LDA.W #$0000
+   RTS

  .irrotus:
    LDA.L CJ_EdAlas
    BEQ .rts
    LDA.B DP_Temp1C
    BNE .rts
    LDA.L CJ_Kohta
    BNE .rts
    JSR .korkeus
    CMP.W #!CJ_Yritys
    BCC .rts
    LDA.L CJ_Kyykysta
    BNE +
    LDA.W #CJ_EiKyykkya
    BRA .neuvo
+   LDA.L CJ_Yli
    BNE +
    LDA.L CJ_EdSuunta
    CMP.W #$0002
    BEQ .matala
    JSR .korkeus                                ; vielä nousemassa: montako ruutua reunan korkeuteen puuttui
    SBC.W #!CJ_Reuna                            ; C on 0 tai 1: yhden pikselin ero ei haittaa
    CMP.W #-6                                   ; viimeiset kuusi pikseliä noustaan pikseli ruudussa, sitä ennen kaksi
    BPL ++
    SEC
    ROR
    SBC.W #3
++  LDX.W #!CJ_Leveys
    JSL TG_Ohi
    BRA .valmis
  .matala:
    LDA.W #CJ_Matala
    BRA .neuvo
+   CMP.W #!CJ_Leveys+1
    BCS +
    STA.L CJ_Kohta
    RTS
+   DEC
    LDX.W #!CJ_Leveys
    JSL TG_Ohi
    BRA .valmis
  .neuvo:
    JSL TG_VirheTeksti
  .valmis:
    LDA.W #$0000
    STA.L CJ_Alku
  .rts:
    RTS

  .laskeutui:
    LDA.L CJ_Alku
    BEQ .rts
    LDA.L CJ_Kohta
    BEQ .eiIrrotusta
    LDA.L CJ_Alku
    SEC
    SBC.B DP_Temp18
    CMP.W #!CJ_Reuna-1
    BMI .alas
    LDA.L CJ_Kohta
    DEC
    LDX.W #!CJ_Leveys
    JSL TG_Onnistui
    LDA.W #$0001
    JMP CJ_Reunalla
  .alas:
    LDA.W #CJ_EteenHeti
    BRA .neuvo
  .eiIrrotusta:
    LDA.L CJ_Vinossa
    BNE .yhdessa
    LDA.L CJ_Yli                                ; asento jää voimaan, kunnes jokin toinen nappi vaihtaa sen
    BNE .alas
    RTS
  .yhdessa:
    LDA.W #CJ_Yhdessa
    BRA .neuvo
