; Blue suit: täysi vauhti on päällä ilman juoksua. Samus särkee vauhtilohkot ja tappaa viholliset kävellen, kunnes puku menee.
;
; Pukuna on SamusBoostTimer = $0400, kun SamusRunningMomentumFlag = 0. Peli nollaa vauhdin (Cancel_SpeedBoosting) vain, kun lippu on 1,
; joten kävely, hyppy, pallo ja käännös eivät vie pukua. Juoksunappi ja suunta maassa asettavat lipun ja aloittavat vauhdin alusta.
; Kyykky lataa shinesparkin missä vain, ja lento käyttää puvun loppuun.
;
; Tasoilla 1-3 puvun saa vaalealta lattialta lähtöviivan jälkeen. Tasolla 4 se tehdään itse crystal sparkilla (crystalspark.asm).

!BL_AlkuX   = 8*16              ; vaalea lattia, jolta puvun saa
!BL_AlkuL   = 3*16
!BL_Kanto   = 46*16             ; taso 4: puku on tehtävä ennen laavaa ja kannettava sen yli
!BL_AlkuY   = 27*16-21          ; seisovan Samuksen keskikohta lattialla

; Paikat 16-27 ovat crystalspark.asm:n.
BL_Puku     = !TG_TekniikanMuisti+32     ; 0 ei pukua, 1 puku on päällä, 2 puvusta lähtenyt lento on kesken
BL_Seinat   = !TG_TekniikanMuisti+34     ; montako kohtaa puku on kantanut, kertaa kaksi
BL_Annettu  = !TG_TekniikanMuisti+36     ; 1 = tason 4 ammukset on annettu latauksen jälkeen
BL_Kerrottu = !TG_TekniikanMuisti+38     ; 1 = samasta asiasta on jo kerrottu

TG_bluesuit:
    %TG_Tekniikka(!Morph|!Bombs|!Speed, 0, 0, 0, 0, BL_Ruutu, BL_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "STOP ON THE PALE FLOOR",!N_Rivi,"THEN WALK THROUGH BLOCKS",!N_Rivi,"RUNNING LOSES THE SUIT",0
  .o2: db "CARRY THE SUIT TO THE END",!N_Rivi,"WALK AND JUMP",!N_Rivi,"BUT DO NOT TOUCH ",!N_Juoksu,0
  .o3: db "WALK THROUGH THE ENEMIES",!N_Rivi,"CROUCH ON THE PALE FLOOR",!N_Rivi,"THEN SPARK UP WITH ",!N_Hyppy,0
  .o4: db "CRYSTAL SPARK FOR A SUIT",!N_Rivi,"CARRY IT PAST THE LAVA",!N_Rivi,"AND SPARK UP AT THE END",0

; Kohdat, joiden ohi puku kannetaan. Viimeinen avaa pylvään, paitsi tasoilla 3 ja 4, joilla sen avaa lento.
BL_Kohdat: dw .k1, .k2, .k3, .k4
  .k1: dw 19*16, 28*16, 37*16, $FFFF
  .k2: dw 18*16, 34*16, 54*16, $FFFF
  .k3: dw 17*16, $FFFF
  .k4: dw 58*16, $FFFF
BL_Pylvas: dw $FFFF, 54*16, 34*16, 58*16         ; puku on kannettava tänne
BL_Viereen: dw $FFFF, 55*16, 56*16, 73*16        ; kiinni olevan pylvään edessä

BL_Yritys:
    LDA.W #$0000
    STA.L BL_Puku
    STA.L BL_Seinat
    STA.L BL_Kerrottu
    STA.L TGP_Auki
    JSL TG_TasoX
    CPX.W #3*2
    BNE +
    %TG_Kutsu(KS_Yritys)
+   RTL

BL_Ruutu:
    JSL TG_TasoX
    CPX.W #3*2
    BNE .annettu
    JSR BL_Ammukset
    LDA.L TGP_Auki                              ; pylvään avaa vasta lento, ei crystal spark
    PHA
    %TG_Kutsu(KS_Ruutu)
    PLA
    STA.L TGP_Auki
    LDA.L KS_Flash
    BNE .valmis
    LDA.L KS_Puku
    BEQ +
    LDA.L BL_Puku
    BNE +
    LDA.W SamusXPosition
    CMP.W #!BL_Kanto
    BCS .liianLahella
    LDA.W #$0001
    STA.L BL_Puku
    BRA +
  .liianLahella:
    LDA.W #BL_T_Kanna
    JSR BL_Kerro
    BRA +
  .annettu:
    JSR BL_Anna
+   JSR BL_Seuraa
    JSR BL_Vieressa
  .valmis:
    RTL

; Tason 4 ammukset. Muilla tasoilla niitä ei ole, joten ne lisätään myös HUDiin.
BL_Ammukset:
    LDA.L BL_Annettu
    BNE .paluu
    INC
    STA.L BL_Annettu
    JSL BL_AnnaAmmukset
  .paluu:
    RTS

; Myös flashsuit.asm
BL_AnnaAmmukset:
    LDA.W #10
    STA.W MaxMissiles
    STA.W MaxSuperMissiles
    INC
    STA.W MaxPowerBombs
    JSL AddMissilesToHUDTilemap
    JSL AddSuperMissilesToHUDTilemap
    JSL AddPowerBombsToHUDTilemap
    RTL

; Puku vaalealta lattialta. Juoksunapin on oltava irti: muuten puku menisi heti.
BL_Anna:
    LDA.L BL_Puku
    BNE .paluu
    LDA.W SamusXPosition
    SEC
    SBC.W #!BL_AlkuX
    CMP.W #!BL_AlkuL
    BCS .poissa
    LDA.W SamusYPosition
    CMP.W #!BL_AlkuY
    BNE .paluu
    LDA.B DP_Controller1Input
    AND.W DashBinding
    BNE .juoksee
    JSL Cancel_SpeedBoosting
    STZ.W SamusRunningMomentumFlag
    STZ.W SamusXExtraRunSpeed
    STZ.W SamusXExtraRunSubSpeed
    LDA.W #$0400
    STA.W SamusBoostTimer
    LDA.W #$0001
    STA.L BL_Puku
    LDA.W #BL_T_Puku
    JSL TG_Palaute
  .poissa:
    LDA.W #$0000
    STA.L BL_Kerrottu
  .paluu:
    RTS
  .juoksee:
    LDA.W #BL_T_Irti
    BRA BL_Kerro

; Teksti A kerran, kunnes BL_Kerrottu nollataan.
BL_Kerro:
    TAX
    LDA.L BL_Kerrottu
    BNE .paluu
    INC
    STA.L BL_Kerrottu
    TXA
    JSL TG_VirheTeksti
  .paluu:
    RTS

BL_Seuraa:
    LDA.L BL_Puku
    BEQ .paluu
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BEQ .lento
    LDA.L BL_Puku
    DEC
    BNE .lentoLoppui
    LDA.W SamusBoostTimer
    CMP.W #$0400
    BNE .meni
    LDA.W SamusRunningMomentumFlag
    BEQ BL_Kohta
  .meni:
    LDA.W #BL_T_Meni
    BRA .loppu
  .lento:
    LDA.L BL_Puku
    DEC
    BNE .paluu
    LDA.W #$0002
    STA.L BL_Puku
    JSL TG_TasoX
    CPX.W #2*2
    BCC .paluu
    LDA.W SamusXPosition
    CMP.W BL_Pylvas,X
    BCC .paluu
    LDA.W #$0001                                ; lento lähti vaalealta lattialta
    STA.L TGP_Auki
    JSL TG_Suoritus
  .paluu:
    RTS
  .lentoLoppui:
    LDA.L TGP_Auki
    BNE .hiljaa
    LDA.W #BL_T_Kului
  .loppu:
    JSL TG_VirheTeksti
  .hiljaa:
    LDA.W #$0000
    STA.L BL_Puku
    STA.L BL_Kerrottu
    RTS

; Puku päällä: seuraavan kohdan ohitus kasvattaa putkea.
BL_Kohta:
    JSL TG_TasoX
    LDA.W BL_Kohdat,X
    CLC
    ADC.L BL_Seinat
    TAY
    LDA.W $0000,Y
    CMP.W SamusXPosition
    BEQ +
    BCS .paluu
+   LDA.L BL_Seinat
    INC
    INC
    STA.L BL_Seinat
    PHX
    JSL TG_Suoritus
    PLX
    CPX.W #1*2
    BNE .paluu
    LDA.W SamusXPosition
    CMP.W BL_Pylvas,X
    BCC .paluu
    LDA.W #$0001
    STA.L TGP_Auki
  .paluu:
    RTS

; Kiinni olevan pylvään edessä: miksi se ei aukea
BL_Vieressa:
    LDA.L TGP_Auki
    ORA.L TG_Paluulla
    ORA.W SamusYDirection
    BNE .paluu
    JSL TG_TasoX
    LDA.W SamusXPosition
    CMP.W BL_Viereen,X
    BCC .paluu
    LDA.W #BL_T_Pylvas
    JMP BL_Kerro
  .paluu:
    RTS

BL_T_Puku:   db "BLUE SUIT. DO NOT RUN",0
BL_T_Irti:   db "LET GO OF RUN FIRST",0
BL_T_Meni:   db "RUNNING TOOK THE SUIT",0
BL_T_Kului:  db "THE SPARK USED UP THE SUIT",0
BL_T_Kanna:  db "CARRY A SUIT PAST THE LAVA",0
BL_T_Pylvas: db "BRING THE BLUE SUIT HERE",0
