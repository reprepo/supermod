; tila 1024
; Slope spark: osuma viholliseen mäen alla, taakse + hyppy laskeutumisen läpi ja irrotus. Samus jää shinesparkin
; lähtöasentoon (Pose $C7/$C8) normaalilla liikerutiinilla (SamusMovementHandler_Normal), vaikka latausajastin loppuu.
; Myöhemmin ylös + hyppy (tai taakse / viistoon + hyppy) laukaisee shinesparkin.
;
; Tasoilla 1 ja 2 lataus annetaan mäen päällä ja alla, joten pelaaja harjoittelee pelkkää ajoitusta. Tasolla 3 lataus
; juostaan itse ennen mäkeä. Tasoilla 2 ja 3 maalin pylväs aukeaa vasta, kun lähtöasentoa on pidetty vilkkumisen loppuun
; asti (SpecialPaletteTimer = 0) ja spark on laukaistu siitä.

!SL_PintaY = 27*16-21           ; seisovan Samuksen keskikohta lattialla

SL_Tila     = !TG_TekniikanMuisti+0      ; 0 ei, 1 slope spark päällä, 2 pidetty vilkkumisen loppuun, 3 laukaistu siitä
SL_Osui     = !TG_TekniikanMuisti+2      ; 1 = tönäisy on ollut käynnissä tämän yrityksen aikana
SL_Kerrottu = !TG_TekniikanMuisti+4      ; 1 = pylvään syy kerrottu

TG_slopespark:
    %TG_Tekniikka(!Speed, 0, 0, 0, 0, SL_Ruutu, SL_Yritys)
    dw .o1, .o2, .o3
  .o1: db "WALK INTO ENEMY AT SLOPE",!N_Rivi,"HOLD ",!N_Vasen," ",!N_Hyppy," THEN LET GO",!N_Rivi,"WAIT, THEN ",!N_Ylos," ",!N_Hyppy," TO SPARK",0
  .o2: db "SLOPE SPARK AT THE ENEMY",!N_Rivi,"WAIT UNTIL FLASHING STOPS",!N_Rivi,"THEN SPARK UP WITH ",!N_Ylos," ",!N_Hyppy,0
  .o3: db "CHARGE, CROSS THE SLOPE",!N_Rivi,"SLOPE SPARK AT THE ENEMY",!N_Rivi,"WAIT, THEN SPARK UP",0

SL_Viereen: dw $FFFF, 39*16, 71*16       ; kiinni olevan pylvään edessä

SL_Yritys:
    LDA.W #$0000
    STA.L SL_Tila
    STA.L SL_Osui
    STA.L SL_Kerrottu
    STA.L TGP_Auki
    RTL

SL_Ruutu:
    JSR SL_Lataus
    JSR SL_Seuraa
    JSR SL_Vieressa
    RTL

; Tasoilla 1 ja 2 lataus ja energia pysyvät täynnä mäellä ennen osumaa.
SL_Lataus:
    JSL TG_TasoX
    CPX.W #2*2
    BCS .paluu
    LDA.L SL_Tila
    BNE .paluu
    LDA.W Pose
    CMP.W #$0050
    BCS .paluu
    LDA.W #99
    STA.W Energy
    LDA.W SamusXPosition
    CMP.W #14*16
    BCC .paluu
    CMP.W #21*16
    BCS .paluu
    LDA.W #$0001
    STA.W SpecialSamusPaletteType
    LDA.W #180
    STA.W SpecialPaletteTimer
  .paluu:
    RTS

SL_Seuraa:
    LDA.L SL_Tila
    BEQ .etsii
    DEC
    BNE +
    JMP .odottaa
+   DEC
    BNE +
    JMP .valmis
+   RTS                                         ; 3 = jo laukaistu

  .etsii:
    LDA.W Pose
    CMP.W #$00C7
    BEQ .tuuli
    CMP.W #$00C8
    BEQ .tuuli
    CMP.W #$00CA
    BEQ .liianPitkaan
    CMP.W #$00C9
    BEQ .liianPitkaan
    LDA.W SamusKnockbackTimer
    BEQ .tarkistaOsuma
    LDA.W #$0001
    STA.L SL_Osui
    LDA.W KnockbackDirection
    CMP.W #$0001
    BNE .paluu
    LDA.W #$0002
    STA.L SL_Osui
  .paluu:
    RTS

  .tarkistaOsuma:
    LDA.L SL_Osui
    BEQ .paluu
    CMP.W #$0002
    BNE .nollaaOsui
    LDA.W #SL_T_Eteen
    JSL TG_VirheTeksti
  .nollaaOsui:
    LDA.W #$0000
    STA.L SL_Osui
    RTS

  .liianPitkaan:
    LDA.L SL_Osui
    BEQ .paluu
    LDA.W #$0000
    STA.L SL_Osui
    LDA.W #SL_T_Pitkaan
    JSL TG_VirheTeksti
    RTS

  .tuuli:
    LDA.W MovementHandler
    CMP.W #SamusMovementHandler_Normal
    BNE .tavallinen
    LDA.W #$0001
    STA.L SL_Tila
    LDA.W #$0000
    STA.L SL_Osui
    LDA.W #SL_T_Paaalla
    JSL TG_Palaute
    JSL TG_TasoX
    CPX.W #$0000
    BNE .paluu
    JSL TG_Suoritus
    RTS

  .tavallinen:
    LDA.L SL_Osui
    BEQ .paluu
    LDA.W #$0000
    STA.L SL_Osui
    LDA.W #SL_T_Lyhyt
    JSL TG_VirheTeksti
    RTS

  .odottaa:                                     ; slope spark päällä, odotetaan vilkkumisen loppua
    LDA.W Pose
    CMP.W #$00C7
    BEQ +
    CMP.W #$00C8
    BEQ +
    BRA .aikaisin
+   LDA.W SpecialPaletteTimer
    BNE .paluu2
    LDA.W #$0002
    STA.L SL_Tila
    JSL TG_Suoritus
    LDA.W #SL_T_Valmis
    JSL TG_Palaute
    RTS

  .aikaisin:
    LDA.W #$0000
    STA.L SL_Tila
    LDA.W SpecialPaletteTimer
    CMP.W #57
    BCC +
    LDA.W #SL_T_Pitkaan
    JSL TG_VirheTeksti
    RTS
+   JSL TG_TasoX
    CPX.W #$0000
    BEQ .vapaaLaukaisu
    LDA.W #SL_T_Aikaisin
    JSL TG_VirheTeksti
    RTS
  .vapaaLaukaisu:
    LDA.W #SL_T_Laukaistu
    JSL TG_Palaute
    RTS

  .valmis:                                      ; vilkkuminen loppui: laukaisu avaa pylvään
    LDA.W Pose
    CMP.W #$00C9
    BCC .paluu2
    CMP.W #$00CF
    BCS .paluu2
    LDA.W #$0003
    STA.L SL_Tila
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
    JSL TG_TasoX
    CPX.W #$0000
    BNE .paluu2
    LDA.W #$0000                                ; vapaalla tasolla voi kokeilla heti uudestaan
    STA.L SL_Tila
  .paluu2:
    RTS

; Kiinni olevan pylvään edessä: miksi se ei aukea
SL_Vieressa:
    LDA.L TGP_Auki
    ORA.L TG_Paluulla
    ORA.L SL_Kerrottu
    ORA.W SamusYDirection
    BNE .paluu
    JSL TG_TasoX
    LDA.W SamusXPosition
    CMP.W SL_Viereen,X
    BCC .paluu
    LDA.W #$0001
    STA.L SL_Kerrottu
    LDA.W #SL_T_Pylvas
    JSL TG_VirheTeksti
  .paluu:
    RTS

SL_T_Paaalla:   db "SLOPE SPARK. WAIT FOR IT",0
SL_T_Valmis:    db "NOW PRESS UP AND JUMP",0
SL_T_Laukaistu: db "SLOPE SPARK FIRED",0
SL_T_Aikaisin:  db "WAIT UNTIL FLASHING STOPS",0
SL_T_Eteen:     db "HOLD FORWARD WHEN HIT",0
SL_T_Pitkaan:   db "LET GO SOONER AFTER LANDING",0
SL_T_Lyhyt:     db "HOLD BACK AND JUMP LONGER",0
SL_T_Pylvas:    db "USE A SLOPE SPARK FIRST",0
