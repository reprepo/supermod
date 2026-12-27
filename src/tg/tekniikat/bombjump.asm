; Bomb jump: Samus nousee ilmassa pommi kerrallaan. Kun rytmi on löytynyt, yksi pommi lasketaan jokaisen nousun huipun jälkeen.
;
; Peli heittää Samuksen ylös ruudulla, jolla pommin laskuri on 8, jos
; - edellinen nousu on loppunut (BombJumpDirection = 0). Se kestää !BJ_Nousu ruutua, ja huipulla ollaan jo ennen sen loppua.
; - Samus on alle säteiden summan päässä pommista. Pommi jää paikalleen siihen, missä se laskettiin.
; Laskemisesta räjähdykseen on 52 ruutua, joten pommi nostaa aina toiseksi seuraavassa nousussa.
; Palkin ikkuna lasketaan jokaiselle pommille: montako ruutua aikaisemmin ja myöhemmin laskettuna se olisi vielä nostanut. Sekä pommin
; paikka että räjähdyksen hetki siirtyvät, ja putoavan Samuksen kiihtyvyys kumoutuu, joten ero muuttuu nopeuksien erotuksella.

!BJ_Nousu    = 28
!BJ_Laskuri  = 8                ; BombTimers, jolla peli tarkistaa osuman
!BJ_Palkki   = 24               ; leveämpi ikkuna ei mahdu palkkiin

BJ_EdSuunta  = !TG_TekniikanMuisti+0     ; BombJumpDirection edellisellä ruudulla
BJ_NousuAlku = !TG_TekniikanMuisti+2     ; TG_Ruudut, jolla nousu alkoi
BJ_EdY       = !TG_TekniikanMuisti+4     ; Samuksen korkeus edellisellä ruudulla: sillä peli tarkistaa osuman
BJ_EdNopeus  = !TG_TekniikanMuisti+6     ; pystynopeus * 256, alas positiivinen
BJ_EdYSuunta = !TG_TekniikanMuisti+8
BJ_Nopeudet  = !TG_TekniikanMuisti+10    ; pystynopeus, kun pommi laskettiin, 5 pommia
BJ_EdAjat    = !TG_TekniikanMuisti+20    ; pommien laskurit edellisellä ruudulla
BJ_Ero       = !TG_TekniikanMuisti+30    ; Samuksen korkeus pommista, ylöspäin positiivinen
BJ_Aiemmin   = !TG_TekniikanMuisti+32    ; ruutuja, jotka pommin olisi voinut laskea aikaisemmin
BJ_Myohemmin = !TG_TekniikanMuisti+34    ; ja myöhemmin
BJ_Sade      = !TG_TekniikanMuisti+36
BJ_Nopeus    = !TG_TekniikanMuisti+38
BJ_Vauhti    = !TG_TekniikanMuisti+40    ; viimeisin putoamisnopeus
BJ_Maassa    = !TG_TekniikanMuisti+42    ; ruutuja laskeutumisesta

TG_bombjump:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, BJ_Ruutu, 0)
    dw .o1, .o2, .o2, .o2, .o5
  .o1: db "AS A BALL LAY A BOMB ",!N_Ammu,!N_Rivi,"AND ONE MORE AS IT BLOWS",!N_Rivi,"THEN ONE AFTER EACH PEAK",0
  .o2: db "LAY A BOMB ",!N_Ammu,!N_Rivi,"AND ONE MORE AS IT BLOWS",!N_Rivi,"THEN ONE AFTER EACH PEAK",0
  .o5: db "MOCKBALL IN. BOMB JUMP UP",!N_Rivi,"AND WALL JUMP OUT",0
BJ_PysyPaalla: db "STAY ABOVE THE BOMB",0

BJ_Ruutu:
    LDA.W SamusYSpeedCombined
    LDY.W SamusYDirection
    CPY.W #$0002
    BEQ +
    CPY.W #$0001
    BEQ ++
    LDA.W #$0000
    BRA +
++  EOR.W #$FFFF
    INC
+   STA.L BJ_Nopeus
    CPY.W #$0000
    BNE .ilmassa
    LDA.L BJ_Maassa
    INC
    STA.L BJ_Maassa
    LDA.W BombJumpDirection                     ; maahan pudonnut aloittaa putken alusta
    BNE .pommit
    LDA.L TG_Putki
    BEQ .pommit
    JSL TG_Virhe
    BRA .pommit
  .ilmassa:
    CPY.W #$0002
    BNE .pommit
    STA.L BJ_Vauhti
    LDA.W #$0000
    STA.L BJ_Maassa

  .pommit:
    LDX.W #$0008
  .pommi:
    LDA.W SamusProjectile_BombTimers,X
    BEQ .seuraava
    TAY
    LDA.L BJ_EdAjat,X
    BNE +
    LDA.L BJ_Nopeus
    STA.L BJ_Nopeudet,X
+   CPY.W #!BJ_Laskuri
    BNE .seuraava
    PHX
    JSR BJ_Rajahti
    PLX
  .seuraava:
    LDA.W SamusProjectile_BombTimers,X
    STA.L BJ_EdAjat,X
    DEX
    DEX
    BPL .pommi

    LDA.L BJ_EdSuunta
    BNE +
    LDA.W BombJumpDirection
    BEQ +
    LDA.L TG_Ruudut
    STA.L BJ_NousuAlku
+   LDA.W BombJumpDirection
    STA.L BJ_EdSuunta
    LDA.W SamusYPosition
    STA.L BJ_EdY
    LDA.W SamusYDirection
    STA.L BJ_EdYSuunta
    LDA.L BJ_Nopeus
    STA.L BJ_EdNopeus
    RTL

; X = pommin paikka * 2
BJ_Rajahti:
    LDA.W SamusProjectile_YRadii+$A,X
    CLC
    ADC.W SamusYRadius
    STA.L BJ_Sade
    LDA.W SamusProjectile_YPositions+$A,X
    SEC
    SBC.L BJ_EdY
    STA.L BJ_Ero
    LDA.L BJ_EdSuunta
    BNE .kesken
    LDA.W BombJumpDirection
    BEQ +
    JMP .nosti
+
    LDA.W SamusProjectile_XPositions+$A,X
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.L BJ_Sade
    BCC .korkeus
    CMP.W #$001C                                ; kauempaa: Samus siirtyi tahallaan, esimerkiksi hyllylle
    BCS +
    LDA.L TG_Putki
    BEQ +
    JSL TG_Virhe
    LDA.W #BJ_PysyPaalla
    JSL TG_Palaute
+   RTS

  .kesken:                                      ; nousu vei voiman: pommi laskettiin näin monta ruutua liian aikaisin
    LDA.L TG_Ruudut
    SEC
    SBC.L BJ_NousuAlku
    SEC
    SBC.W #!BJ_Nousu
    BMI +
    LDA.W #$FFFF
+   LDX.W #!BJ_Palkki
    JSL TG_Ohi
    RTS

  .korkeus:
    LDA.L BJ_Ero
    BMI .alla
    SEC                                         ; Samus oli vielä pommin yläpuolella
    SBC.L BJ_Sade
    INC
    JSR .ruuduiksi
    INC
    EOR.W #$FFFF
    INC
    LDX.W #!BJ_Palkki
    JSL TG_Ohi
    RTS
  .alla:
    LDA.L BJ_Vauhti
    STA.L BJ_EdNopeus
    LDA.W #$0001
    SEC
    SBC.L BJ_Ero
    SEC
    SBC.L BJ_Sade
    JSR .ruuduiksi
    CLC
    ADC.L BJ_Maassa
    CLC
    ADC.W #!BJ_Palkki
    LDX.W #!BJ_Palkki
    JSL TG_Ohi
    RTS

  .nosti:
    LDA.L BJ_EdYSuunta                          ; maasta maassa lasketulla pommilla ei ole ajoitusta
    ORA.L BJ_Nopeudet,X
    BEQ .valmis
    LDA.L BJ_Sade
    DEC
    CLC
    ADC.L BJ_Ero
    JSR .ruuduiksi
    STA.L BJ_Myohemmin
    LDA.L BJ_Sade
    DEC
    SEC
    SBC.L BJ_Ero
    JSR .ruuduiksi
    STA.L BJ_Aiemmin
    LDA.L TG_Ruudut
    SEC
    SBC.L BJ_NousuAlku
    SEC
    SBC.W #!BJ_Nousu
    BPL +
    LDA.W #$0000
+   CMP.L BJ_Aiemmin
    BCS +
    STA.L BJ_Aiemmin
+   LDA.L BJ_Aiemmin
    CLC
    ADC.L BJ_Myohemmin
    INC
    TAX
    CMP.W #!BJ_Palkki+1
    BCS .levea
    LDA.L BJ_Aiemmin
    BRA .nayta
  .levea:                                       ; etäisyys lähempään reunaan pysyy oikeana
    LDX.W #!BJ_Palkki
    LDA.L BJ_Aiemmin
    CMP.W #!BJ_Palkki/2
    BCC .nayta
    LDA.L BJ_Myohemmin
    CMP.W #!BJ_Palkki/2
    BCC +
    LDA.W #(!BJ_Palkki/2)-1
+   EOR.W #$FFFF
    CLC
    ADC.W #!BJ_Palkki                           ; leveys - 1 - myöhemmin
  .nayta:
    JSL TG_Onnistui
  .valmis:
    RTS

; A = pikseleitä, X = pommin paikka * 2. Palauttaa, monessako kokonaisessa ruudussa ero muuttuu niin paljon
  .ruuduiksi:
    BPL +
    LDA.W #$0000
+   XBA
    AND.W #$FF00
    STA.B DP_Temp12
    LDA.L BJ_EdNopeus
    SEC
    SBC.L BJ_Nopeudet,X
    BMI .rajaton
    BEQ .rajaton
    STA.B DP_Temp14
    PHY
    LDY.W #$FFFF
    LDA.B DP_Temp12
  .jaa:
    INY
    CPY.W #!BJ_Palkki
    BCS +
    SEC
    SBC.B DP_Temp14
    BCS .jaa
+   TYA
    PLY
    RTS
  .rajaton:
    LDA.W #!BJ_Palkki
    RTS
