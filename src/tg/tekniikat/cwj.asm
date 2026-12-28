; Continuous wall jump (CWJ): pyörivä hyppy pilarin yli ja potku sen takareunasta. Samus ohjaa koko ajan eteenpäin, joten vauhti säilyy.
;
; Tavallisessa wall jumpissa käännytään seinästä pois, tässä pilari jää taakse ja eteenpäin ohjaaminen on jo poispäin siitä. Potkun
; ikkunan tunnistaa siksi WJ_Ruutu.
;
; Peli (WallJump_Check) hyväksyy potkun vain, jos edellinenkin asento oli pyörivä hyppy (LastDifferentPoseMovementType). Hypyn
; alettua se on juoksu, ja se vaihtuu, kun Samus osuu kattoon tai eteen-nuoli päästetään ja painetaan uudestaan. The Moatissa vaihdon
; tekee katto, ja niin myös näissä huoneissa: katto on niin matalalla, että hyppy napin ollessa pohjassa osuu siihen aina.
;
; Raon voi ylittää juosten ilman potkua, joten maalin edessä on pylväs. Se aukeaa, kun jokaisesta pilarista on potkaistu hypyllä, joka
; alkoi pilaria edeltävältä tasanteelta ja jolla ei ole potkaistu mistään muusta.

CWJ_EdLiike  = !TG_TekniikanMuisti+6     ; MovementType edellisellä ruudulla. Sitä ennen on walljump.asm:n muisti
CWJ_Potkut   = !TG_TekniikanMuisti+8     ; bitti jokaisesta pilarista, josta on potkaistu
CWJ_Lahto    = !TG_TekniikanMuisti+10    ; Samuksen x hypyn alussa, $7FFF = hyppyä ei lasketa
CWJ_Kerrottu = !TG_TekniikanMuisti+12    ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_cwj:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, CWJ_Ruutu, CWJ_Aloita)
    dw .o1, .o1, .o1, .o4, .o5
  .o1: db "SPIN JUMP FROM THE STEP",!N_Rivi,"HOLD ",!N_Oikea," AND HIT THE CEILING",!N_Rivi,"PRESS ",!N_Hyppy," PAST THE PILLAR",0
  .o4: db "TWICE IN A ROW",!N_Rivi,"THE SECOND GAP IS LOWER",!N_Rivi,"AND NEEDS AN EARLIER KICK",0
  .o5: db "TWICE IN A ROW",!N_Rivi,"THEN RUN WITH ",!N_Juoksu,!N_Rivi,"AND MOCKBALL",0
CWJ_Katto:  db "HIT THE CEILING OR RETAP ",!N_Oikea,0
CWJ_Pilari: db "KICK OFF EVERY PILLAR",0

; Tasanteen lattia, pylvään vasen reuna ja pilarien oikeat reunat pikseleinä. Samat kuin kartoissa: testit/test_tg_cwj.py tarkistaa.
CWJ_Mitat:
    dw .t1, .t2, .t3, .t4, .t5, .loppu
  .t1: dw 13*16, $7FFF, 16*16, 0
  .t2: dw 13*16, 23*16, 16*16, 0
  .t3: dw 12*16, 21*16, 15*16, 0
  .t4: dw 12*16, 40*16, 16*16, 33*16, 0
  .t5: dw 12*16, 40*16, 15*16, 32*16, 0
  .loppu: dw 28*16, $7FFF, 30*16, 0             ; loppujumps, osa 1. Pylväästä kertoo sen oma rutiini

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
    STA.B DP_Temp18                             ; Samus tasanteen lattiaan verrattuna: seisoessa -21
    LDA.L CWJ_EdLiike
    TAX
    LDA.W MovementType
    AND.W #$00FF
    STA.L CWJ_EdLiike
    CMP.W #$0014
    BNE +
    CPX.W #$0014
    BEQ .paluu
    JSR CWJ_Pilarilla
    BEQ .muualta
    ORA.L CWJ_Potkut
    STA.L CWJ_Potkut
    TXA                                         ; kaikki bitit: viimeisen pilarin jälkeinen bitti - 1
    DEC
    CMP.L CWJ_Potkut
    BNE .paluu
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .muualta:
    LDA.W #$7FFF
    STA.L CWJ_Lahto
  .paluu:
    RTL

+   CMP.W #$0003
    BNE .maassa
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
    BNE .paluu
    LDA.W SamusXPosition
    STA.L CWJ_Lahto
    LDA.L TG_Paluulla
    BNE .paluu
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
    BCS .paluu
    LDA.L TGP_Auki
    ORA.L CWJ_Kerrottu
    BNE .paluu
    LDA.W #$0001
    STA.L CWJ_Kerrottu
    LDA.W #CWJ_Pilari
    JSL TG_VirheTeksti
    RTL

; A = sen pilarin bitti, jonka oikealla puolella Samus on potkun etäisyydellä ja jalat enintään 1,5 laattaa tasanteen alapuolella ja
; jonka vasemmalta puolelta hyppy alkoi, muuten 0. X = viimeisen pilarin jälkeinen bitti. Y = tason mitat, säilyy
CWJ_Pilarilla:
    PHY
    LDX.W #$0001
    STZ.B DP_Temp1A
    LDA.B DP_Temp18
    CMP.W #4
    BPL .matalalla
  .seuraava:
    LDA.W $0004,Y
    BEQ .loppu
    LDA.W SamusXPosition
    SEC
    SBC.W $0004,Y
    CMP.W #20
    BCS +
    LDA.L CWJ_Lahto
    ADC.W #24                                   ; pilarin päältä ei lasketa: siinä Samuksen x on vähintään reuna - 21
    CMP.W $0004,Y
    BCS +
    STX.B DP_Temp1A
+   TXA
    ASL
    TAX
    INY
    INY
    BRA .seuraava
  .matalalla:
  .loppu:
    PLY
    LDA.B DP_Temp1A
    RTS
