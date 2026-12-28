; JUMPS-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
;
; Osissa 1-3 on kaksi tekniikkaa peräkkäin samassa huoneessa. Vain toinen niistä on kerrallaan käynnissä, joten ne voivat käyttää samaa
; muistia: vaihe on 2, kun Samus seisoo jälkimmäisen tekniikan lattialla tai sitä ylempänä, ja muuten 1. Maalin pylvään avaa
; jälkimmäinen tekniikka. Ensimmäisestä ei pääse ohi huoneen muodon takia.
;
; Osaan 1 tulee väliin vielä jatkuva wall jump (CWJ).

LJ_Vaihe    = !TG_TekniikanMuisti+42    ; 1 = ensimmäinen tekniikka, 2 = toinen, 0 = Samus ei ole vielä seissyt
LJ_Putki    = !TG_TekniikanMuisti+44    ; TG_Putki ennen tekniikan rutiinia
LJ_Kerrottu = !TG_TekniikanMuisti+46    ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_loppujumps:
    %TG_Osa(0, 0, 0, 0, 0, LJ_Ruutu1, LJ_Yritys, 6, .o1)
    %TG_Osa(0, 0, 0, 0, 0, LJ_Ruutu2, LJ_Yritys, 1, .o2)
    %TG_Osa(!Morph|!Gravity|!SpringBall, 0, 0, 0, 0, LJ_Ruutu3, LJ_Yritys, 6, .o3)
    %TG_Osa(!Morph|!Grapple, 0, 0, 0, 0, LJ_Ruutu4, LJ_Yritys4, 6, .o4)
  .o1: db "WALL JUMP UP THE SHAFT",!N_Rivi,"THEN CROUCH JUMP",!N_Rivi,"TO BOTH LEDGES",0
  .o2: db "CLIMB WITH ONE WALL ONLY",!N_Rivi,"THEN DAMAGE BOOST",!N_Rivi,"FROM THE RIPPER",0
  .o3: db "GRAVITY JUMP UP",!N_Rivi,"THEN SPRING BALL JUMP",!N_Rivi,"INTO THE SMALL GAP",0
  .o4: db "GRAPPLE JUMP UP THE SHAFT",!N_Rivi,"FOUR JUMPS IN A ROW",0
LJ_T_Boost:  db "DAMAGE BOOST OPENS THIS",0
LJ_T_Pallo:  db "SPRING BALL JUMP OPENS THIS",0

; Jälkimmäisen tekniikan alin lattia ja kielekkeen vasen reuna pylvään edessä. Samat kuin kartoissa: testit/test_tg_loppujumps.py tarkistaa.
LJ_Lattiat: dw 28*16, 16*16, 21*16
LJ_Reunat:  dw 0, 37*16, 51*16

LJ_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L LJ_Vaihe
    RTL

LJ_Ruutu1:
    LDX.W #$0000
    JSR LJ_ValitseVaihe
    LDA.L LJ_Vaihe
    CMP.W #$0002
    BEQ .kyykysta
    %TG_Kutsu(WJ_Ruutu)
    RTL
  .kyykysta:
    %TG_Kutsu(CJ_Ruutu)
    RTL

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

; X = osan rivi. Vaihe voi muuttua vain, kun Samus seisoo tai juoksee. C = 1: vaihe vaihtui, ja tekniikoiden muisti on nollattu.
LJ_ValitseVaihe:
    JSR LJ_Seisooko
    BCC .paluu
    LDY.W #$0001
    LDA.W LJ_Lattiat,X
    SEC
    SBC.W #20                                   ; seisovan Samuksen keskikohta on 21 pikseliä lattian yläpuolella
    CMP.W SamusYPosition
    BCC +
    INY
+   TYA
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
