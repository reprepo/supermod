; Crystal Flash: pallona power bomb, ja tasan neljä nappia pohjassa, kun räjähdys loppuu.
;
; Peli tarkistaa ehdot vain sillä ruudulla, jolla räjähdys päättyy (PowerBombExplosion_ClearnUp_TryCrystalFlash). Silloin Samuksen on
; oltava paikallaan täsmälleen räjähdyksen kohdalla, energian enintään 50, varatankkien tyhjät ja ammuksia vähintään 10 + 10 + 10.
; Laskettu power bomb on jo vähennetty, joten niitä tarvitaan 11. Epäonnistuminen kertoo ensimmäisen puuttuvan ehdon.
;
; Tasoilla 1-2 ammukset palautuvat yrityksen jälkeen. Tasoilla 3-5 huone alkaa alusta, kun ammukset eivät enää riitä.

!CF_EkaHuone  = 10*5            ; tekniikan numero * tasoja
!CF_Energia   = 50              ; suurin energia, jolla onnistuu
!CF_Odotus    = 100             ; ruutuja viestistä huoneen alkuun

CF_Rajahti   = !TG_TekniikanMuisti+0     ; PowerBombExplosionStatus edellisellä ruudulla
CF_Kaynnissa = !TG_TekniikanMuisti+2     ; 1 = Crystal Flash on käynnissä
CF_Loppu     = !TG_TekniikanMuisti+4     ; ruutuja huoneen alkuun, 0 = ei tulossa
CF_Alkanut   = !TG_TekniikanMuisti+6     ; 1 = lähtöviiva on ylitetty huoneen latauksen jälkeen

CF_Annettu   = !TG_TekniikanMuisti+8     ; 1 = huoneen omat ammukset on annettu latauksen jälkeen

TG_crystalflash:
    %TG_Tekniikka(!Morph|!Bombs, 0, 10, 10, 11, CF_Ruutu, CF_Yritys)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "LAY A POWER BOMB AS A BALL",!N_Rivi,"THEN HOLD L R ",!N_Alas," ",!N_Ammu,!N_Rivi,"UNTIL THE BLAST ENDS",0
  .o3: db "OPEN THE BLOCKS, BUT KEEP",!N_Rivi,"10 MISSILES, 10 SUPERS",!N_Rivi,"AND 11 POWER BOMBS",0
  .o4: db "ENERGY MUST BE 50 OR LESS",!N_Rivi,"TAKE ONE HIT ON THE WAY",0
  .o5: db "EVERYTHING AT ONCE",!N_Rivi,"FLASH ON THE LEDGE",0

; Superohjukset ja power bombit tasoittain. Ohjuksia on aina 10.
CF_Superit: dw 10, 10, 11, 10, 11
CF_Pommit:  dw 11, 11, 12, 11, 12

CF_Taso:                                        ; palauttaa X = (taso - 1) * 2
    LDA.L TG_Huone
    SEC
    SBC.W #!CF_EkaHuone
    ASL
    TAX
    RTS

CF_Ammukset:
    JSR CF_Taso
    LDA.W #10
    STA.W Missiles
    LDA.W CF_Superit,X
    STA.W SuperMissiles
    STA.W MaxSuperMissiles
    LDA.W CF_Pommit,X
    STA.W PowerBombs
    STA.W MaxPowerBombs
    RTS

CF_Alkuun:
    LDA.L TG_Huone
    LDX.W #$0000
    JSL TG_Siirry
    RTL

CF_Yritys:
    JSR CF_Taso
    CPX.W #2*2
    BCC .uusi
    LDA.L CF_Alkanut                            ; lohkot voivat olla jo auki, joten koko huone alkaa alusta
    BNE CF_Alkuun
  .uusi:
    LDA.W #$0001
    STA.L CF_Alkanut
    LDA.W #$0000
    STA.L TGP_Auki
    JSR CF_Ammukset
    RTL

CF_Ruutu:
    LDA.L CF_Annettu                            ; oikeat määrät näkyvät jo ennen lähtöviivaa
    BNE +
    INC
    STA.L CF_Annettu
    JSR CF_Ammukset
+
    LDA.L CF_Loppu
    BEQ +
    DEC
    STA.L CF_Loppu
    BEQ CF_Alkuun
    RTL
+   LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BEQ .kaynnissa
    LDA.L CF_Kaynnissa
    BEQ .eiKaynnissa
    LDA.W #$0000                                ; Crystal Flash loppui
    STA.L CF_Kaynnissa
    JSR CF_Taso
    CPX.W #0
    BNE .paluu
    JSR CF_Uudestaan
  .paluu:
    RTL

  .kaynnissa:
    LDA.L CF_Kaynnissa
    BNE .paluu
    INC
    STA.L CF_Kaynnissa
    STA.L TGP_Auki
    LDA.W #$0000
    STA.L CF_Rajahti
    JSL TG_Suoritus
    LDA.W #CF_T_Onnistui
    JSL TG_Palaute
    RTL

  .eiKaynnissa:
    LDA.L CF_Rajahti
    TAX
    LDA.W PowerBombExplosionStatus
    STA.L CF_Rajahti
    BNE .paluu
    CPX.W #$0000
    BNE .rajahdysLoppui

; Riittävätkö ammukset vielä? Räjähtämätön power bomb voi vielä onnistua.
    LDA.L TGP_Auki
    BNE .paluu
    JSR CF_Taso
    CPX.W #2*2
    BCC .paluu
    LDA.W Missiles
    CMP.W #10
    BCC .loppuivat
    LDA.W SuperMissiles
    CMP.W #10
    BCC .loppuivat
    LDA.W SamusProjectile_PowerBombFlag
    BNE .paluu
    LDA.W PowerBombs
    CMP.W #11
    BCS .paluu
  .loppuivat:
    LDA.W #CF_T_Loppuivat
    JSL TG_Palaute
    BRA .alkuun

  .rajahdysLoppui:
    JSR CF_Taso
    CPX.W #2*2
    BCC +
    LDA.L TGP_Auki
    BNE .paluu
    LDA.W PowerBombs                            ; lohkoon käytetty pommi ei ole yritys
    CMP.W #11
    BCS .paluu
+   JSL TG_Virhe
    JSR CF_Syy
    JSL TG_Palaute
    JSR CF_Taso
    CPX.W #2*2
    BCS .alkuun
    JSR CF_Uudestaan
    RTL
  .alkuun:
    LDA.W #!CF_Odotus
    STA.L CF_Loppu
    RTL

CF_Uudestaan:                                   ; tasot 1-2: sama tilanne uudestaan
    JSR CF_Ammukset
    LDA.W #!CF_Energia
    STA.W Energy
    RTS

; Palauttaa A = teksti, joka kertoo ensimmäisen puuttuvan ehdon.
CF_Syy:
    LDY.W #CF_T_Energia
    LDA.W Energy
    CMP.W #!CF_Energia+1
    BCS .valmis
    LDY.W #CF_T_Ohjukset
    LDA.W Missiles
    CMP.W #10
    BCC .valmis
    LDY.W #CF_T_Superit
    LDA.W SuperMissiles
    CMP.W #10
    BCC .valmis
    LDY.W #CF_T_Pommit
    LDA.W PowerBombs
    CMP.W #10
    BCC .valmis
    LDY.W #CF_T_Paikka
    LDA.W SamusXPosition
    CMP.W SamusProjectile_PowerBombExplosionXPosition
    BNE .valmis
    LDA.W SamusYPosition
    CMP.W SamusProjectile_PowerBombExplosionYPosition
    BNE .valmis
    LDY.W #CF_T_Napit
    LDA.W #$0430
    ORA.W ShotBinding
    STA.B DP_Temp12
    AND.B DP_Controller1Input
    CMP.B DP_Temp12
    BNE .valmis
    LDY.W #CF_T_Liikaa
  .valmis:
    TYA
    RTS

CF_T_Onnistui:  db "CRYSTAL FLASH",0
CF_T_Loppuivat: db "NOT ENOUGH AMMO LEFT",0
CF_T_Energia:   db "ENERGY MUST BE 50 OR LESS",0
CF_T_Ohjukset:  db "YOU NEED 10 MISSILES",0
CF_T_Superit:   db "YOU NEED 10 SUPER MISSILES",0
CF_T_Pommit:    db "YOU NEED 11 POWER BOMBS",0
CF_T_Paikka:    db "STAY ON THE BOMB",0
CF_T_Napit:     db "HOLD ALL FOUR BUTTONS",0
CF_T_Liikaa:    db "ONLY THE FOUR BUTTONS",0
