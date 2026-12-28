; Crystal spark: Crystal Flash kesken shinesparkin lähtöasennon. Vauhti jää täyteen, ja Samus särkee lohkot kävellen (blue suit).
;
; Lähtöasento kestää 30 ruutua, ja räjähdyksen on loputtava sen aikana. Samuksen on silloin oltava täsmälleen räjähdyksen
; kohdalla. Lattialla seisova Samus on palloa ylempänä, joten power bomb lasketaan ilmassa tarkalleen seisovan Samuksen korkeudelle.
; Muut ehdot ovat Crystal Flashin (crystalflash.asm).
;
; Tasolla 1 lataus tulee itsestään, kun pommi on laskettu. Juoksu sinisenä vie puvun, joten tason 3 lohkot särjetään kävellen.

!KS_Korkeus = 22                ; Samuksen keskikohta lattiasta lähtöasennossa
!KS_Vara    = 3                 ; tasoilla 1 ja 2 pommin korkeus saa heittää näin monta pikseliä: pelissä se on osuttava tarkalleen
!KS_Energia = 50
!KS_Lataus  = 180

; Muistin alku on spikesuit.asm:n: loppuspeed_3 käyttää molempia.
KS_Annettu  = !TG_TekniikanMuisti+16     ; 1 = ammukset on annettu latauksen jälkeen
KS_Pommi    = !TG_TekniikanMuisti+18     ; SamusProjectile_PowerBombFlag edellisellä ruudulla
KS_Rajahti  = !TG_TekniikanMuisti+20     ; PowerBombExplosionStatus edellisellä ruudulla
KS_Lahti    = !TG_TekniikanMuisti+22     ; 1 = spark on lähtenyt pommin laskun jälkeen
KS_Flash    = !TG_TekniikanMuisti+24     ; 1 = Crystal Flash on käynnissä
KS_Puku     = !TG_TekniikanMuisti+26     ; 1 = blue suit on saatu

TG_crystalspark:
    %TG_Tekniikka(!Morph|!Bombs|!Speed, 0, 10, 10, 11, KS_Ruutu, KS_Yritys)
    dw .o1, .o2, .o3
  .o1: db "HOP AND LAY A POWER BOMB",!N_Rivi,"AS THE BLAST ENDS PRESS ",!N_Hyppy,!N_Rivi,"THEN HOLD L R ",!N_Alas," ",!N_Ammu,0
  .o2: db "CHARGE, SPIN JUMP AT ONCE",!N_Rivi,"AND LAY THE BOMB. BE QUICK",!N_Rivi,"OR THE CHARGE RUNS OUT",0
  .o3: db "GET THE BLUE SUIT",!N_Rivi,"THEN WALK THROUGH BLOCKS",!N_Rivi,"RUNNING LOSES IT",0

KS_Lattiat: dw 192, 192, 432, 432, 0, 368   ; lattian yläreuna tasoittain. Neljäs: bluesuit_4, viimeinen: loppuspeed_3

KS_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L KS_Puku
    JSR KS_Alusta
    RTL

KS_Alusta:
    LDA.W #10
    STA.W Missiles
    STA.W SuperMissiles
    INC
    STA.W PowerBombs
    LDA.W #!KS_Energia
    STA.W Energy
    RTS

KS_Ruutu:
    LDA.L KS_Annettu
    BNE +
    INC
    STA.L KS_Annettu
    JSR KS_Alusta
+   JSR KS_AnnaLataus
    JSR KS_Lasku
    JSR KS_Lento
    JSR KS_Loppu
    JSR KS_Menetys
    LDA.W SamusProjectile_PowerBombFlag
    STA.L KS_Pommi
    LDA.W PowerBombExplosionStatus
    STA.L KS_Rajahti
    RTL

; Taso 1: lataus pysyy täynnä pommin laskusta räjähdyksen loppuun.
KS_AnnaLataus:
    JSL TG_TasoX
    CPX.W #0*2
    BNE .paluu
    LDA.W SpecialSamusPaletteType
    CMP.W #$0002
    BCS .paluu
    LDA.W SamusProjectile_PowerBombFlag
    BEQ .pois
    LDA.L KS_Lahti
    BNE .paluu
    LDA.W #$0001
    STA.W SpecialSamusPaletteType
    LDA.W #!KS_Lataus
    STA.W SpecialPaletteTimer
  .paluu:
    RTS
  .pois:
    LDA.L KS_Pommi
    BEQ .paluu
    LDA.W SpecialSamusPaletteType
    BEQ .paluu
    STZ.W SpecialSamusPaletteType
    STZ.W SpecialPaletteTimer
    JSL LoadSamusSuitPalette
    RTS

; Pommin lasku: korkeus kerrotaan heti, koska räjähdykseen on pitkä aika.
KS_Lasku:
    LDA.W SamusProjectile_PowerBombFlag
    BEQ .paluu
    LDA.L KS_Pommi
    BNE .paluu
    LDA.W #$0000
    STA.L KS_Lahti
    LDX.W #$0012
-   LDA.W SamusProjectile_Types,X
    AND.W #$0F00
    CMP.W #$0300
    BEQ .pommi
    DEX
    DEX
    CPX.W #$000A
    BCS -
  .paluu:
    RTS
  .pommi:
    PHX
    JSL TG_TasoX
    LDA.W KS_Lattiat,X
    CPX.W #2*2
    PLX
    BCS .tarkka
    SBC.W #!KS_Korkeus-1                        ; C = 0
    STA.B DP_Temp12
    SEC
    SBC.W SamusProjectile_YPositions,X
    BEQ .tarkka
    CLC
    ADC.W #!KS_Vara
    CMP.W #2*!KS_Vara+1
    BCS .tarkka
    LDA.B DP_Temp12                             ; pommi siirtyy oikealle korkeudelle
    STA.W SamusProjectile_YPositions,X
    LDA.W #KS_T_Helpotettu
    BRA +
  .tarkka:
    LDA.W SamusProjectile_YPositions,X
    JSR KS_KorkeusTeksti
+   JSL TG_Palaute
    RTS

; A = räjähdyksen y. Palauttaa A = teksti. Z = 1, jos korkeus on oikea.
KS_KorkeusTeksti:
    PHA
    JSL TG_TasoX
    PLA
    CLC
    ADC.W #!KS_Korkeus
    LDY.W #KS_T_Hyva
    CMP.W KS_Lattiat,X
    BEQ .valmis
    LDY.W #KS_T_Ylhaalla
    BCC +
    LDY.W #KS_T_Alhaalla
+   TYA                                         ; Z = 0
    RTS
  .valmis:
    TYA
    SEP #$02
    RTS

; Lähtikö Samus lentoon ennen räjähdyksen loppua?
KS_Lento:
    LDA.W Pose
    CMP.W #$00C9
    BCC .paluu
    CMP.W #$00CF
    BCS .paluu
    LDA.W #$0001
    STA.L KS_Lahti
  .paluu:
    RTS

KS_Loppu:
    LDA.W Pose
    CMP.W #$00D3
    BEQ .flash
    CMP.W #$00D4
    BEQ .flash
    LDA.L KS_Flash
    BNE .flashLoppui
    LDA.L KS_Rajahti
    BEQ .paluu
    LDA.W PowerBombExplosionStatus
    BNE .paluu
    LDA.L KS_Puku
    BNE .paluu
    JSR KS_Syy
    JSL TG_VirheTeksti
    JSR KS_Alusta
  .paluu:
    RTS

  .flash:
    LDA.L KS_Flash
    BNE .paluu
    INC
    STA.L KS_Flash
    LDA.W SamusBoostTimer
    CMP.W #$0400
    BNE .tavallinen
    LDA.W #$0001
    STA.L KS_Puku
    STA.L TGP_Auki
    JSL TG_Suoritus
    LDA.W #KS_T_Onnistui
    JSL TG_Palaute
    RTS
  .tavallinen:
    LDA.W #KS_T_Hyppaa
    JSL TG_VirheTeksti
    RTS

  .flashLoppui:
    LDA.W #$0000
    STA.L KS_Flash
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .uudestaan
    LDA.L KS_Puku
    BNE .paluu
    BRA .alusta
  .uudestaan:                                   ; vapaa taso: sama tilanne uudestaan
    JSL Cancel_SpeedBoosting
    STZ.W SamusBoostTimer
    LDA.W #$0000
    STA.L KS_Puku
  .alusta:
    JMP KS_Alusta

; Puvun voi menettää juoksemalla. Uusi yritys on heti mahdollinen.
KS_Menetys:
    LDA.L KS_Puku
    BEQ .paluu
    LDA.L KS_Flash
    BNE .paluu
    LDA.W SamusBoostTimer
    CMP.W #$0400
    BEQ .paluu
    LDA.W #$0000
    STA.L KS_Puku
    JSR KS_Alusta
    JSL TG_TasoX
    CPX.W #2*2
    BNE .paluu
    LDA.W #KS_T_Hukassa
    JSL TG_VirheTeksti
  .paluu:
    RTS

; Palauttaa A = teksti, joka kertoo ensimmäisen puuttuvan ehdon.
KS_Syy:
    LDA.W SamusProjectile_PowerBombExplosionYPosition
    JSR KS_KorkeusTeksti
    BNE .valmis
    LDA.L KS_Lahti
    BEQ +
    LDA.W #KS_T_Aikaisin
    RTS
+   LDA.W Pose
    CMP.W #$00C7
    BEQ .asennossa
    CMP.W #$00C8
    BEQ .asennossa
    LDA.W SpecialSamusPaletteType               ; tasolla 1 lataus tulee itsestään ja on jo poistettu
    BNE +
    JSL TG_TasoX
    CPX.W #0*2
    BEQ +
    LDA.W #KS_T_Loppui
    RTS
+   LDA.W #KS_T_Hyppaa
    RTS
  .asennossa:
    LDA.W SamusXPosition
    CMP.W SamusProjectile_PowerBombExplosionXPosition
    BEQ +
    LDA.W #KS_T_Paikka
    RTS
+   LDA.W #KS_T_Napit
  .valmis:
    RTS

KS_T_Hyva:     db "THE BOMB HEIGHT IS RIGHT",0
KS_T_Helpotettu: db "CLOSE ENOUGH ON THIS LEVEL",0
KS_T_Loppui:   db "THE CHARGE RAN OUT",0
KS_T_Ylhaalla: db "THE BOMB IS TOO HIGH",0
KS_T_Alhaalla: db "THE BOMB IS TOO LOW",0
KS_T_Aikaisin: db "YOU JUMPED TOO EARLY",0
KS_T_Hyppaa:   db "JUMP AS THE BLAST ENDS",0
KS_T_Paikka:   db "STAND WHERE THE BOMB WAS",0
KS_T_Napit:    db "HOLD ONLY THE FOUR BUTTONS",0
KS_T_Onnistui: db "BLUE SUIT",0
KS_T_Hukassa:  db "THE BLUE SUIT IS GONE",0
