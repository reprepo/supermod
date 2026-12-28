; Moonfall: hyppy moonwalkista aivan reunalla. Samus putoaa kesken hypyn alun, ja putoamisen nopeuskatto jää pois.
;
; Tavallinen putoaminen pysähtyy nopeuteen 5 pikseliä ruudussa, moonfall kiihtyy koko matkan. Yli 14 pikselin nopeus voisi painaa
; Samuksen osin lattian sisään, joten kuilu saa olla enintään 40 laattaa.
; Muuttujat ovat gate glitchin muuttujien jälkeen, koska TRICKS-sivun lopputaso käyttää molempia samassa huoneessa.
; Moonwalk on käytössä vain näissä huoneissa: peli kysyy asetusta rutiinista MF_Moonwalk, eikä pelaajan omaan asetukseen kosketa.

MF_Tila   = !TG_TekniikanMuisti+26      ; 0 = reunan yläpuolella, 1 = putoaa, 2 = putoaminen on arvioitu
MF_Aika   = !TG_TekniikanMuisti+28      ; ruutuja siitä, kun Samus ohitti reunan
MF_Yritti = !TG_TekniikanMuisti+30      ; Samuksen x, kun hyppyä painettiin moonwalkissa. 0 = ei painettu

!MF_Nopeus   = 6                        ; pikseliä ruudussa: tavallinen putoaminen ei yllä tähän
!MF_Matka    = 32                       ; näin kaukana reunan alapuolella putoaminen on alkanut
!MF_Reuna    = 139                      ; tästä oikealle hyppy onnistuu. Kuilu alkaa kohdasta 144
!MF_Kaannos  = $00BF                    ; ensimmäinen kuudesta asennosta, joissa moonwalk vaihtuu hypyksi
!MF_Arvio    = 90                       ; ruutuja, joiden jälkeen hidas putoaminen on tavallinen

TG_moonfall:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, MF_Ruutu, MF_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "FACE LEFT, HOLD ",!N_Ammu," AND ",!N_TahtaaYlos,!N_Rivi,"BACK UP ",!N_Oikea," TO THE EDGE",!N_Rivi,"JUMP ",!N_Hyppy," WHILE HOLDING ALL",0
  .o2: db "FALL FASTER THAN NORMAL",!N_Rivi,"BEFORE THE GATE CLOSES",0
  .o3: db "A FASTER GATE",!N_Rivi,"HOLD ",!N_Vasen," WHILE YOU FALL",0
  .o4: db "STEER BETWEEN THE SPIKES",!N_Rivi,"WHILE YOU FALL",0
  .o5: db "MORPH WHILE YOU FALL",!N_Rivi,"AND ROLL THROUGH THE GAP",0
MF_Aikaisin:  db "JUMP CLOSER TO THE EDGE",0
MF_Irti:      db "KEEP HOLDING ALL BUTTONS",0
MF_Tavallinen: db "JUMP WHILE BACKING UP",0
MF_Hidas:     db "THE GATE CLOSED",0

; Ruutuja reunan ohituksesta portin sulkeutumiseen, tasoittain. 0 = ei porttia. Moonfall on portilla 96-102 ruudussa, nopein
; mitattu tavallinen putoaminen 130 ruudussa (40 laattaa). Tasolla 4 kuilu on 33 laattaa, mutta piikit on kierrettävä
MF_Portti: dw 0, 124, 120, 108, 108

MF_Yritys:
    LDA.W #$0000
    STA.L MF_Tila
    STA.L MF_Aika
    STA.L MF_Yritti
    INC
    STA.L TGP_Auki
    RTL

MF_Ruutu:
    LDA.L TG_Kesken
    BNE +
    LDA.L TG_Maalissa                           ; maalista ja maaliovelta pääsee takaisin portin läpi
    ORA.L TG_Paluulla
    BEQ .paluu
    LDA.W #$0001
    STA.L TGP_Auki
  .paluu:
    RTL
+   LDA.L MF_Tila
    BNE .putoaa
    LDA.W Pose
    SEC
    SBC.W #!MF_Kaannos
    CMP.W #6
    BCS +
    LDA.B DP_Controller1New
    AND.W JumpBinding
    BEQ +
    LDA.W SamusXPosition
    STA.L MF_Yritti
+   LDA.L TG_HuoneTiedot
    TAX
    LDA.W SamusYPosition
    SEC
    SBC.L !TG_TiedotPankki+!TGT_AlkuY,X
    BMI .paluu
    CMP.W #!MF_Matka
    BCC .paluu
    LDA.W #$0001
    STA.L MF_Tila
  .putoaa:
    LDA.L MF_Aika
    INC
    STA.L MF_Aika
    LDA.L MF_Tila
    CMP.W #$0002
    BEQ .portti
    LDA.W SamusYSpeed                           ; moonfall jatkaa hypyn nopeutta nollan ali: arvo on negatiivinen
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!MF_Nopeus
    BCC .hidas
    JSR .arvioitu
    JSL TG_Suoritus
    BRA .portti
  .hidas:
    LDA.L MF_Aika
    CMP.W #!MF_Arvio
    BCC .portti
    JSR .arvioitu
    LDA.L MF_Yritti
    BEQ +
    CMP.W #!MF_Reuna
    LDA.W #MF_Aikaisin
    BCC ++
    LDA.W #MF_Irti
    BRA ++
+   LDA.W #MF_Tavallinen
++  JSL TG_VirheTeksti

  .portti:
    JSL TG_TasoX
    LDA.L TGP_Auki
    BEQ .paluu2
    LDA.W MF_Portti,X
    BEQ .paluu2
    CMP.L MF_Aika
    BCS .paluu2
    LDA.W SamusXPosition                        ; portti ei sulkeudu Samuksen päälle eikä hänen taakseen
    CMP.W #(8*16)+8
    BCC .paluu2
    LDA.W #$0000
    STA.L TGP_Auki
    LDA.W #MF_Hidas
    JSL TG_VirheTeksti
  .paluu2:
    RTL
  .arvioitu:
    LDA.W #$0002
    STA.L MF_Tila
    RTS

; Kutsu: InitializeSamusPose_Moonwalking. Palauttaa Z = 1, kun moonwalk ei ole käytössä, ja C = 0.
MF_Moonwalk:
    LDA.L TG_Tila
    BEQ .asetus
    LDA.L TG_Tekniikka
    CMP.W #TG_moonfall
    BEQ +
    CMP.W #TG_lopputricks                       ; lopputason osa 1
    BNE .asetus
+   LDA.L TG_Tekniikka+1                        ; samassa kohdassa voi olla tekniikka myös toisessa pankissa
    CMP.W #TG_moonfall>>8
    BEQ +
    CMP.W #TG_lopputricks>>8
    BNE .asetus
+
    LDA.W #$0001
    CLC
    RTL
  .asetus:
    LDA.W Moonwalk
    CLC
    RTL

pushpc
org InitializeSamusPose_Moonwalking             ; LDA.W Moonwalk : BEQ .enabled : CLC : RTS
    JSL MF_Moonwalk
    BEQ InitializeSamusPose_Moonwalking_enabled
    RTS
pullpc
