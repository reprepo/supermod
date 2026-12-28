; Continuous wall jump (CWJ): pyörivä hyppy pilarin yli ja potku sen takareunasta. Samus ohjaa koko ajan eteenpäin, joten vauhti säilyy.
;
; Tavallisessa wall jumpissa käännytään seinästä pois, tässä pilari jää taakse ja eteenpäin ohjaaminen on jo poispäin siitä. Potkun
; ikkunan tunnistaa siksi WJ_Ruutu.
;
; Peli (WallJump_Check) hyväksyy potkun vain, jos edellinenkin asento oli pyörivä hyppy (LastDifferentPoseMovementType). Hypyn
; alettua se on juoksu, ja se vaihtuu, kun Samus osuu kattoon tai eteen-nuoli päästetään ja painetaan uudestaan. The Moatissa vaihdon
; tekee katto, ja niin myös näissä huoneissa: katto on niin matalalla, että hyppy napin ollessa pohjassa osuu siihen aina.
;
; Vauhtia ei voi hidastaa ilmassa, ja potkuun kelpaa vain 8 pikselin alue pilarin takana, joten hypyn kohta ratkaisee. Tasoilla 1-4
; kävellään: vauhti on aina sama. Pilarin takareunan portaat antavat hypyn kohtaan varaa: myöhempi hyppy potkaisee alemmasta portaasta.
; Taso 5 on The Moat: samat mitat, Speed Booster ja juoksu, ja portaiden alla oleva osa kelpaa hieman myöhäisemmälle hypylle.
;
; Raon voi ylittää juosten ilman potkua, joten maalin edessä on pylväs. Se aukeaa, kun jokaisesta pilarista on potkaistu hypyllä, joka
; alkoi pilaria edeltävältä tasanteelta ja jolla ei ole potkaistu mistään muusta.

!CWJ_Syva = 96                           ; alin porras on 4 laattaa lähtötasanteen alapuolella, laava 7
CWJ_EdLiike  = !TG_TekniikanMuisti+6     ; MovementType edellisellä ruudulla. Sitä ennen on walljump.asm:n muisti
CWJ_Potkut   = !TG_TekniikanMuisti+8     ; bitti jokaisesta pilarista, josta on potkaistu
CWJ_Lahto    = !TG_TekniikanMuisti+10    ; Samuksen x hypyn alussa, $7FFF = hyppyä ei lasketa
CWJ_Kerrottu = !TG_TekniikanMuisti+12    ; 1 = kiinni olevasta pylväästä on jo kerrottu
CWJ_LahtoY   = !TG_TekniikanMuisti+16    ; Samuksen y hypyn alussa
CWJ_Juoksi   = !TG_TekniikanMuisti+14    ; muu kuin 0 = hypyssä oli juoksunapin lisävauhtia

TG_cwj:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, CWJ_Ruutu, CWJ_Aloita)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "WALK AND JUMP AT THE EDGE",!N_Rivi,"HOLD ",!N_Oikea," AND HIT THE CEILING",!N_Rivi,"PRESS ",!N_Hyppy," PAST THE PILLAR",0
  .o3: db "WALK, DO NOT RUN",!N_Rivi,"JUMP AS YOU REACH",!N_Rivi,"THE LAST BLOCK",0
  .o4: db "TWICE IN A ROW",!N_Rivi,"THE SECOND JUMP IS",!N_Rivi,"FROM THE VERY EDGE",0
  .o5: db "THE MOAT: DROP DOWN AND",!N_Rivi,"BACK AGAINST THE STEP",!N_Rivi,"HOLD ",!N_Juoksu,", JUMP AT LAST BLOCK",0
CWJ_Katto:   db "HIT THE CEILING OR RETAP ",!N_Oikea,0
CWJ_Pilari:  db "KICK OFF EVERY PILLAR",0
CWJ_Kavele:  db "LESS SPEED: DO NOT HOLD ",!N_Juoksu,0
CWJ_Juokse:  db "MORE SPEED: HOLD ",!N_Juoksu,0
CWJ_Aikaisin: db "JUMP CLOSER TO THE EDGE",0
CWJ_Myohaan: db "JUMP A LITTLE EARLIER",0

; Alimman tasanteen lattia, pylvään vasen reuna, juostaanko (1), ja jokaisesta pilarista neljä sanaa: ylimmän portaan oikea reuna, alue
; sen oikealla puolella, jolla potku kelpaa, sekä hypyn ensimmäinen ja viimeinen kelpaava x. Pikseleinä, samat kuin kartoissa:
; testit/test_tg_cwj.py tarkistaa.
CWJ_Mitat:
    dw .t1, .t2, .t3, .t4, .t5, .loppu
  .t1: dw 15*16, $7FFF, 0, 17*16, 52, 173, 191, 0
  .t2: dw 15*16, 26*16, 0, 17*16, 52, 173, 191, 0
  .t3: dw 15*16, 26*16, 0, 17*16, 36, 173, 181, 0
  .t4: dw 17*16, 55*16, 0, 17*16, 36, 173, 181, 46*16, 20, 636, 641, 0
  .t5: dw 13*16, 38*16, 1, 25*16, 52, 203, 211, 0
  .loppu: dw 28*16, $7FFF, 0, 31*16, 52, 397, 415, 0  ; loppujumps, osa 1. Pylväästä kertoo sen oma rutiini

CWJ_Aloita:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L CWJ_Potkut
    STA.L CWJ_Kerrottu
    RTL

CWJ_Ruutu:
    %TG_Kutsu(WJ_Ruutu)
    JSL TG_TasoX
    LDY.W CWJ_Mitat,X
    LDA.W SamusYPosition
    SEC
    SBC.W $0000,Y
    STA.B DP_Temp18                             ; Samus alimman tasanteen lattiaan verrattuna: seisoessa -21
    JSR CWJ_Syvalla
    BCC +
    JSR CWJ_Neuvo
+   LDA.L CWJ_EdLiike
    TAX
    LDA.W MovementType
    AND.W #$00FF
    STA.L CWJ_EdLiike
    CMP.W #$0014
    BNE +
    CPX.W #$0014
    BEQ .paluu
    JSR CWJ_Pilarilla
    ORA.L CWJ_Potkut
    STA.L CWJ_Potkut
    LDA.W #$7FFF                                ; samalla hypyllä ei lasketa toista potkua
    STA.L CWJ_Lahto
    TXA                                         ; kaikki bitit: viimeisen pilarin jälkeinen bitti - 1
    DEC
    CMP.L CWJ_Potkut
    BNE .paluu
    LDA.W #$0001
    STA.L TGP_Auki
  .paluu:
    RTL

+   CMP.W #$0003
    BNE .maassa
    LDA.W SamusXExtraRunSpeed
    ORA.W SamusXExtraRunSubSpeed
    ORA.L CWJ_Juoksi                            ; osuma nollaa vauhdin jo ennen kuin hyppy loppuu
    STA.L CWJ_Juoksi
    CPX.W #$0003                                ; hypyn aloittanut painallus ei ole potku
    BNE .paluu
    LDA.B DP_Controller1New
    AND.W JumpBinding
    BEQ .paluu
    LDA.W LastDifferentPoseMovementType
    AND.W #$00FF
    CMP.W #$0003
    BEQ .paluu
    CMP.W #$0014
    BEQ .paluu
    JSR CWJ_Pilarilla
    BEQ .paluu
    LDA.W #CWJ_Katto
    JSL TG_VirheTeksti
    RTL

  .maassa:
    LDA.W SamusYDirection
    BNE .loppu
    JSR CWJ_Neuvo                               ; laskeutui pilarin päälle tai kuoppaan
    LDA.W SamusXPosition
    STA.L CWJ_Lahto
    LDA.W SamusYPosition
    STA.L CWJ_LahtoY
    LDA.W SamusXExtraRunSpeed                   ; jo maassa: reunan yli voi juosta hyppäämättä
    ORA.W SamusXExtraRunSubSpeed
    STA.L CWJ_Juoksi
    LDA.L TG_Paluulla
    BNE .loppu
    LDA.B DP_Temp18
    BMI +
    LDA.W #$7FFF                                ; kuopassa: seuraava yritys tarvitsee uudet potkut
    STA.L CWJ_Lahto
    JSL CWJ_Aloita
    RTL
+   LDA.W $0002,Y
    SEC
    SBC.W #24
    CMP.W SamusXPosition
    BCS .loppu
    LDA.L TGP_Auki
    ORA.L CWJ_Kerrottu
    ORA.L TG_PalkkiAika                         ; neuvo hypystä ensin
    BNE .loppu
    LDA.W #$0001
    STA.L CWJ_Kerrottu
    LDA.W #CWJ_Pilari
    JSL TG_VirheTeksti
  .loppu:
    RTL

; C = Samus on pudonnut niin syvälle hypyn alusta, että pilarista ei enää potkaista
CWJ_Syvalla:
    LDA.W SamusYPosition
    SEC
    SBC.L CWJ_LahtoY
    BCC .paluu
    CMP.W #!CWJ_Syva
  .paluu:
    RTS

; Potkutta jäänyt hyppy: neuvo vauhdista tai hypyn kohdasta, jos ne eivät käyneet. Y = tason mitat, säilyy kuten X
CWJ_Neuvo:
    PHX
    PHY
    LDA.L CWJ_Lahto                             ; 0 = Samus ei ole vielä seissyt
    DEC
    CMP.W #$7FFE
    BCC +
    PLY
    PLX
    RTS
+   TYA                                         ; pilari, jonka vasemmalta puolelta hyppy alkoi
    TAX
  .seuraava:
    LDA.W $0006,X
    BEQ .paluu
    LDA.L CWJ_Lahto
    CLC
    ADC.W #24
    CMP.W $0006,X
    BCC +
    TXA
    CLC
    ADC.W #8
    TAX
    BRA .seuraava
+   JSR CWJ_Syvalla
    BCS +
    LDA.W $0006,X                               ; laskeutui samalle tasanteelle tai seuraavalle: pilari ei ole kohdalla
    SEC
    SBC.W #32
    CMP.W SamusXPosition
    BCS .paluu
+   LDA.L CWJ_Lahto                             ; kävellessä lähtöpaikka seuraa Samusta
    CLC
    ADC.W #40
    CMP.W SamusXPosition
    BCS .paluu
    LDA.L CWJ_Juoksi
    BEQ +
    LDA.W #$0001
+   CMP.W $0004,Y
    BEQ .kohta
    LDY.W #CWJ_Kavele
    BCS .kerro
    LDY.W #CWJ_Juokse
    BRA .kerro
  .kohta:
    LDY.W #CWJ_Aikaisin
    LDA.L CWJ_Lahto
    CMP.W $000A,X
    BCC .kerro
    LDY.W #CWJ_Myohaan
    LDA.W $000C,X
    CMP.L CWJ_Lahto
    BCS .paluu
  .kerro:
    LDA.W #$7FFF                                ; kerran hyppyä kohti
    STA.L CWJ_Lahto
    TYA
    JSL TG_VirheTeksti
  .paluu:
    PLY
    PLX
    RTS

; A = sen pilarin bitti, jonka oikealla puolella Samus on potkun etäisyydellä ja jonka vasemmalta puolelta hyppy alkoi, muuten 0.
; X = viimeisen pilarin jälkeinen bitti. Y = tason mitat, säilyy
CWJ_Pilarilla:
    PHY
    LDX.W #$0001
    STZ.B DP_Temp1A
  .seuraava:
    LDA.W $0006,Y
    BEQ .loppu
    LDA.W SamusXPosition
    SEC
    SBC.W $0006,Y
    CMP.W $0008,Y
    BCS +
    LDA.L CWJ_Lahto
    ADC.W #24                                   ; pilarin päältä ei lasketa: siinä Samuksen x on vähintään reuna - 21
    CMP.W $0006,Y
    BCS +
    STX.B DP_Temp1A
+   TXA
    ASL
    TAX
    TYA
    CLC
    ADC.W #8
    TAY
    BRA .seuraava
  .loppu:
    PLY
    LDA.B DP_Temp1A
    RTS
