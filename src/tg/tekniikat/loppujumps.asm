; JUMPS-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
;
; Osissa 1-3 on monta tekniikkaa peräkkäin samassa huoneessa. Vain yksi niistä on kerrallaan käynnissä, joten ne voivat käyttää samaa
; muistia: vaihe riippuu siitä, minkä tekniikan lattialla Samus viimeksi seisoi. Maalin pylvään avaa viimeinen tekniikka.
; Ensimmäisestä ei pääse ohi huoneen muodon takia. Osan 1 raon voi ylittää juosten, joten pylväs vaatii myös potkun pilarista (CWJ).

LJ_Vaihe    = !TG_TekniikanMuisti+42    ; monesko tekniikka on käynnissä, 0 = Samus ei ole vielä seissyt
LJ_Putki    = !TG_TekniikanMuisti+44    ; TG_Putki ennen tekniikan rutiinia
LJ_Kerrottu = !TG_TekniikanMuisti+46    ; 1 = kiinni olevasta pylväästä on jo kerrottu
LJ_Potkaistu = !TG_TekniikanMuisti+48   ; osa 1: 1 = pilarista on potkaistu
LJ_EdLiike  = !TG_TekniikanMuisti+6     ; osan 1 rako: MovementType edellisellä ruudulla. Sitä ennen on walljump.asm:n muisti
LJ_Lahto    = !TG_TekniikanMuisti+8     ; osan 1 rako: Samuksen x hypyn alussa, $7FFF = hyppyä ei lasketa

TG_loppujumps:
    %TG_Osa(0, 0, 0, 0, 0, LJ_Ruutu1, LJ_Yritys, 6, .o1)
    %TG_Osa(0, 0, 0, 0, 0, LJ_Ruutu2, LJ_Yritys, 1, .o2)
    %TG_Osa(!Morph|!Gravity|!SpringBall, 0, 0, 0, 0, LJ_Ruutu3, LJ_Yritys, 6, .o3)
    %TG_Osa(!Morph|!Grapple, 0, 0, 0, 0, LJ_Ruutu4, LJ_Yritys4, 6, .o4)
  .o1: db "WALK AND JUMP AT THE EDGE",!N_Rivi,"PRESS ",!N_Hyppy," PAST THE PILLAR",!N_Rivi,"THEN CROUCH JUMP TWICE",0
  .o2: db "CLIMB WITH ONE WALL ONLY",!N_Rivi,"THEN DAMAGE BOOST",!N_Rivi,"FROM THE RIPPER",0
  .o3: db "GRAVITY JUMP UP",!N_Rivi,"THEN SPRING BALL JUMP",!N_Rivi,"INTO THE SMALL GAP",0
  .o4: db "GRAPPLE JUMP UP THE SHAFT",!N_Rivi,"FOUR JUMPS IN A ROW",0
LJ_T_Pilari: db "KICK OFF THE PILLAR FIRST",0
LJ_T_Katto:  db "HIT THE CEILING OR RETAP ",!N_Oikea,0
LJ_T_Boost:  db "DAMAGE BOOST OPENS THIS",0
LJ_T_Pallo:  db "SPRING BALL JUMP OPENS THIS",0

; Osa 1: rako pikseleinä. Pilari on kolmen sarakkeen porras, joten potkun voi saada kolmesta reunasta.
; Samat kuin kartassa: testit/test_tg_loppujumps.py tarkistaa.
LJ_Lattia = 26*16       ; lähtötasanteen ja pilarin huipun korkeus
LJ_Reuna  = 26*16       ; lähtötasanteen oikea reuna
LJ_Pilari = 30*16       ; pilarin vasen reuna
LJ_Takana = 38*16       ; raon takaisen tasanteen vasen reuna
LJ_Alempi = 28*16       ; sen lattia
; Osat 2 ja 3: jälkimmäisen tekniikan alin lattia ja kielekkeen vasen reuna pylvään edessä. Samat kuin kartoissa: testit/test_tg_loppujumps.py tarkistaa.
LJ_Lattiat: dw 0, 16*16, 21*16
LJ_Reunat:  dw 0, 37*16, 51*16

LJ_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L LJ_Vaihe
    STA.L LJ_Potkaistu
    RTL

LJ_Ruutu1:
    JSR LJ_Seisooko
    BCC .sama
    LDY.W #$0003
    LDA.W SamusYPosition
    CMP.W #LJ_Alempi-20                         ; seisovan Samuksen keskikohta on 21 pikseliä lattian yläpuolella
    BCS .kuoppa
    LDX.W SamusXPosition
    CPX.W #LJ_Takana-8                          ; reunalla voi seistä, kun x on 5 pikseliä sen ulkopuolella
    BCS +
  .kuoppa:
    DEY
    CMP.W #LJ_Lattia-20
    BCC +
    DEY                                         ; alhaalla tai pilarin kuopassa: potkut alkavat alusta
    LDA.W #$0000
    STA.L LJ_Potkaistu
+   JSR LJ_Vaihda
  .sama:
    LDA.L LJ_Vaihe
    CMP.W #$0003
    BCS .kyykysta
    %TG_Kutsu(WJ_Ruutu)
    JSR LJ_Potku
  .paluu:
    RTL
  .kyykysta:
    LDA.L TGP_Auki
    BNE .paluu
    %TG_Kutsu(CJ_Ruutu)
    LDA.L LJ_Potkaistu
    BNE .paluu
    LDA.L TGP_Auki                              ; molemmat reunat voi nousta myös ilman potkua. Syy kerrotaan heti raon jälkeen ja
    CMP.L LJ_Kerrottu                           ; uudestaan, kun crouch jumpit onnistuivat
    BNE .paluu
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L CJ_Alku                               ; muuten sama nousu onnistuisi joka ruudulla uudestaan
    INC
    STA.L LJ_Kerrottu
    LDA.W #LJ_T_Pilari
    JSL TG_VirheTeksti
    RTL

; Osan 1 rako: laskee potkun pilarin takareunasta (tekniikka: cwj.asm), kun hyppy alkoi lähtötasanteelta eikä muualta ole potkaistu.
LJ_Potku:
    LDA.L LJ_EdLiike
    TAX
    LDA.W MovementType
    AND.W #$00FF
    STA.L LJ_EdLiike
    CMP.W #$0014
    BEQ .potku
    CMP.W #$0003
    BEQ .pyorii
    JSR LJ_Seisooko
    BCC .paluu
    LDA.W SamusXPosition
    STA.L LJ_Lahto
  .paluu:
    RTS

  .potku:
    CPX.W #$0014
    BEQ .paluu
    JSR .takana
    BCC +
    LDA.W #$7FFF
    STA.L LJ_Lahto
    RTS
+   LDA.W #$0001
    STA.L LJ_Potkaistu
    RTS

  .pyorii:                                      ; painallus, jota peli ei hyväksy, koska edellinen asento ei ollut pyörivä
    CPX.W #$0003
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
    JSR .takana
    BCS .paluu
    LDA.W #LJ_T_Katto
    JSL TG_VirheTeksti
    RTS

; C = 0: hyppy alkoi lähtötasanteelta, ja Samus on pilarin huipun alapuolella ja potkun etäisyydellä jostain sen portaasta
  .takana:
    LDA.L LJ_Lahto
    CMP.W #LJ_Reuna+5                           ; tasanteen reunalla x on enintään 4 pikseliä sen ulkopuolella, raossa enemmän
    BCS .ei
    LDA.W #LJ_Lattia-17
    CMP.W SamusYPosition
    BCS .ei
    LDA.W SamusXPosition
    SEC
    SBC.W #LJ_Pilari+16                         ; ylimmän portaan oikea reuna
    CMP.W #2*16+20
  .ei:
    RTS

LJ_Ruutu2:
    LDX.W #$0002
    JSR LJ_ValitseVaihe
    LDA.L LJ_Vaihe
    CMP.W #$0002
    BEQ .lento
    %TG_Kutsu(YS_Ruutu)
    RTL
  .lento:
    LDA.L TG_Putki
    STA.L LJ_Putki
    %TG_Kutsu(DB_Ruutu)
    LDX.W #$0002
    LDA.W #LJ_T_Boost
    JSR LJ_Pylvas
    RTL

; Osa 3. Kummassakin vaiheessa on vain sen tekniikan varusteet, jotta tauon varustesivu on sama kuin harjoituksissa.
LJ_Ruutu3:
    LDX.W #$0004
    JSR LJ_ValitseVaihe
    BCC .samat
    LDA.L LJ_Vaihe
    CMP.W #$0002
    BEQ +
    LDA.W CollectedItems
    AND.W #~(!Morph|!SpringBall)
    ORA.W #!Gravity
    STA.W CollectedItems
    LDA.W EquippedItems
    AND.W #~(!Morph|!SpringBall)
    ORA.W #!Gravity
    BRA ++
+   LDA.W CollectedItems
    AND.W #~!Gravity
    ORA.W #!Morph|!SpringBall
    STA.W CollectedItems
    LDA.W EquippedItems
    AND.W #~(!Gravity|!SpringBall)
    ORA.W #!Morph
++  STA.W EquippedItems
    JSL LoadSamusSuitPalette
  .samat:
    LDA.L LJ_Vaihe
    CMP.W #$0002
    BEQ .pallo
    %TG_Kutsu(GJ_Ruutu)
    RTL
  .pallo:
    LDA.L TG_Putki
    STA.L LJ_Putki
    %TG_Kutsu(SB_Ruutu)
    LDX.W #$0004
    LDA.W #LJ_T_Pallo
    JSR LJ_Pylvas
    RTL

LJ_Ruutu4:
    %TG_Kutsu(GP_Ruutu)
    RTL
LJ_Yritys4:
    %TG_Kutsu(GP_Yritys)
    RTL

; Osat 2 ja 3, X = osan rivi. Vaihe voi muuttua vain, kun Samus seisoo tai juoksee.
; C = 1: vaihe vaihtui, ja tekniikoiden muisti on nollattu.
LJ_ValitseVaihe:
    JSR LJ_Seisooko
    BCC LJ_Vaihda_paluu
    LDY.W #$0001
    LDA.W LJ_Lattiat,X
    SEC
    SBC.W #20                                   ; seisovan Samuksen keskikohta on 21 pikseliä lattian yläpuolella
    CMP.W SamusYPosition
    BCC +
    INY
+
; Y = uusi vaihe
LJ_Vaihda:
    TYA
    CMP.L LJ_Vaihe
    CLC
    BEQ .paluu
    STA.L LJ_Vaihe
    LDA.W #$0000
    STA.L LJ_Kerrottu
    LDX.W #40
-   STA.L !TG_TekniikanMuisti,X
    DEX
    DEX
    BPL -
    SEC
  .paluu:
    RTS

; C = 1: Samus seisoo tai juoksee maassa. X säilyy
LJ_Seisooko:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0002
    BCS .ei
    LDA.W SamusYDirection
    BNE .ei
    SEC
    RTS
  .ei:
    CLC
    RTS

; Avaa pylvään, kun tekniikka juuri onnistui. Kiinni olevan pylvään edessä kerrotaan kerran, mitä puuttuu. X = osan rivi, A = teksti
LJ_Pylvas:
    TAY
    LDA.L TGP_Auki
    BNE .paluu
    LDA.L LJ_Putki
    CMP.L TG_Putki
    BCS +
    LDA.W #$0001
    STA.L TGP_Auki
    RTS
+   LDA.L LJ_Kerrottu
    BNE .paluu
    JSR LJ_Seisooko
    BCC .paluu
    LDA.W SamusXPosition
    CMP.W LJ_Reunat,X
    BCC .paluu
    LDA.W #$0001
    STA.L LJ_Kerrottu
    TYA
    JSL TG_VirheTeksti
  .paluu:
    RTS
