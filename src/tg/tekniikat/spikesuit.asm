; Spike suit: shinespark-lataus jää talteen, kun piikki osuu ladattuun palloon.
;
; Osuman jälkeen pallo avataan 1-2 ruudun päästä, ja hyppynappi painetaan ruudulla, jolla knockback loppuu. Samus jää silloin sparkin
; lähtöasentoon. Spark kestää alussa 60 ruutua (SpecialSamusPaletteType = 6). Vasta sen jälkeen lähtevä lento jättää
; SpecialPaletteTimerin arvoon 1, ja hyppy katsoo vain sitä: seuraava spark lähtee ilman latausta.
;
; Tasoilla 2-4 este aukeaa, kun spark on tallessa. Tasolla 4 huone alkaa alusta, jos tallessa olleen sparkin käyttää väärin.

; Ruudut lasketaan osumasta, ja osuman oma ruutu on 1. AJAMATTA: luvut on mitattu jäljitellyllä osumalla, ei oikealla piikillä.
!SU_Avaus    = 3                ; ensimmäinen ruutu, jolla pallon saa avata
!SU_AvausL   = 2
!SU_Hyppy    = 11               ; ainoa ruutu, jolla hyppy kelpaa
!SU_Myohaan  = 8                ; näin monta ruutua myöhässä painettu hyppy lasketaan vielä yritykseksi
!SU_Hylly    = 256              ; taso 4: tätä alempana käytetty spark on hukassa
!SU_Odotus   = 100              ; ruutuja viestistä huoneen alkuun

SU_Tila     = !TG_TekniikanMuisti+0      ; 0 ei mitään, 2 osuma, 4 lähtöasennossa, 6 odotettu tarpeeksi, 8 tallessa, 10 käytetään
SU_Kello    = !TG_TekniikanMuisti+2      ; ruutuja osumasta
SU_Avattu   = !TG_TekniikanMuisti+4      ; 1 = pallo avattiin ajoissa
SU_EdOsuma  = !TG_TekniikanMuisti+6      ; SamusKnockbackTimer edellisellä ruudulla
SU_EdLiike  = !TG_TekniikanMuisti+8      ; MovementType edellisellä ruudulla
SU_Loppu    = !TG_TekniikanMuisti+10     ; ruutuja huoneen alkuun, 0 = ei tulossa

TG_spikesuit:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, SU_Ruutu, SU_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "ROLL ONTO THE SPIKES",!N_Rivi,"PRESS ",!N_Ylos," AT ONCE",!N_Rivi,"WHEN YOU GET HIT",0
  .o2: db "CHARGE, ROLL TO THE SPIKES",!N_Rivi,"PRESS ",!N_Ylos," AS YOU GET HIT",!N_Rivi,"THEN ",!N_Hyppy," AS YOU STOP",0
  .o3: db "SHORT RUNWAY",!N_Rivi,"PRESS ",!N_Ylos," AS YOU GET HIT",!N_Rivi,"THEN ",!N_Hyppy," AS YOU STOP",0
  .o4: db "KEEP THE SPARK",!N_Rivi,"AND USE IT TO GO UP",!N_Rivi,"AT THE END OF THE ROOM",0

SU_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L SU_Loppu
SU_Nollaa:
    LDA.W #$0000
    STA.L SU_Tila
    STA.L SU_Avattu
    RTL

SU_Tilat: dw SU_Odottaa, SU_Osui, SU_Asennossa, SU_Valmis, SU_Tallessa, SU_Kaytossa

SU_Ruutu:
    LDA.L SU_Loppu
    BEQ +
    DEC
    STA.L SU_Loppu
    BNE .paluu
    LDX.W #$0000
    JML TG_Uudestaan
+   JSR SU_Osuma
    LDA.L SU_Tila
    TAX
    JSR (SU_Tilat,X)
    LDA.W MovementType
    AND.W #$00FF
    STA.L SU_EdLiike
    LDA.W SamusKnockbackTimer
    STA.L SU_EdOsuma
  .paluu:
    RTL

; Uusi osuma alkaa yrityksen. Talteen saatua sparkia osuma ei vie.
SU_Osuma:
    LDA.W SamusKnockbackTimer
    BEQ .paluu
    LDA.L SU_EdOsuma
    BNE .paluu
    LDA.L SU_Tila
    CMP.W #$0008
    BCS .paluu
    JSL TG_TasoX
    CPX.W #3*2
    BCS +
    LDA.W MaxEnergy                             ; tasoilla 1-3 saa yrittää rajatta
    STA.W Energy
+   LDA.W #$0000
    STA.L SU_Tila
    STA.L SU_Avattu
    LDA.L SU_EdLiike
    JSR SU_OnkoPallo
    BCC .eiPallo
    CPX.W #0*2
    BEQ +
    LDA.W SpecialSamusPaletteType
    CMP.W #$0001
    BNE .eiLatausta
+   LDA.W #$0000
    STA.L SU_Kello
    LDA.W #$0002
    STA.L SU_Tila
  .paluu:
    RTS
  .eiPallo:
    LDA.W #SU_T_Pallo
    BRA +
  .eiLatausta:
    LDA.W #SU_T_Lataa
+   JSL TG_VirheTeksti
    RTS

; A = MovementType. C = 1, jos Samus on pallona. X säilyy.
SU_OnkoPallo:
    CMP.W #$0004
    BEQ .on
    CMP.W #$0008
    BEQ .on
    CMP.W #$0009
    BEQ .on
    CLC
    RTS
  .on:
    SEC
    RTS

SU_Odottaa:
    RTS

SU_Osui:
    LDA.L SU_Kello
    INC
    STA.L SU_Kello
    LDA.L SU_Avattu
    BNE .hyppy
    LDA.B DP_Controller1New
    BIT.W #$0800                                ; ylös
    BNE .avaa
    LDA.L SU_Kello
    CMP.W #!SU_Hyppy+!SU_Myohaan
    BCC .paluu
    LDA.W #SU_T_Avaa
    BRA .virhe
  .avaa:
    LDA.L SU_Kello
    SEC
    SBC.W #!SU_Avaus
    BMI .vaarin
    CMP.W #!SU_AvausL
    BCS .vaarin
    PHA
    LDA.W #$0001
    STA.L SU_Avattu
    JSL TG_TasoX
    PLA
    CPX.W #0*2                                  ; tasolla 1 riittää avaus
    BNE .paluu
    LDX.W #!SU_AvausL
    JSL TG_Onnistui
    BRA .loppu
  .vaarin:
    LDX.W #!SU_AvausL
    JSL TG_Ohi
    BRA .loppu

  .hyppy:
    LDA.B DP_Controller1New
    BIT.W JumpBinding
    BNE .painettu
    LDA.L SU_Kello
    CMP.W #!SU_Hyppy+!SU_Myohaan
    BCC .paluu
    LDA.W #SU_T_Hyppaa
  .virhe:
    JSL TG_VirheTeksti
  .loppu:
    LDA.W #$0000
    STA.L SU_Tila
  .paluu:
    RTS
  .painettu:
    LDX.W #$0001
    LDA.L SU_Kello
    SEC
    SBC.W #!SU_Hyppy
    BNE .ohi
    JSL TG_Onnistui
    LDA.W #$0000
    STA.L SU_Kello
    LDA.W #$0004
    STA.L SU_Tila
    RTS
  .ohi:
    JSL TG_Ohi
    BRA .loppu

; Lähtöasento alkaa muutaman ruudun päästä hypystä.
SU_Asennossa:
    JSR SU_OnkoAsento
    BCS .asennossa
    LDA.L SU_Kello
    INC
    STA.L SU_Kello
    CMP.W #!SU_Myohaan
    BCC .paluu
    LDA.W #SU_T_Aikaisin                        ; lento lähti ennen aikojaan
    JSL TG_VirheTeksti
    LDA.W #$0000
    STA.L SU_Tila
    RTS
  .asennossa:
    LDA.W #!SU_Myohaan                          ; tästä eteenpäin asennosta lähtö on virhe
    STA.L SU_Kello
    LDA.W SpecialSamusPaletteType
    BNE .paluu
    LDA.W #SU_T_Nyt
    JSL TG_Palaute
    LDA.W #$0006
    STA.L SU_Tila
  .paluu:
    RTS

SU_OnkoAsento:
    LDA.W Pose
    CMP.W #$00C7
    BEQ .on
    CMP.W #$00C8
    BEQ .on
    CLC
    RTS
  .on:
    SEC
    RTS

; Odotettu tarpeeksi. Kun lento on ohi, spark on yhä tallessa.
SU_Valmis:
    JSR SU_Lentaako
    BCS .paluu
    LDA.W SpecialPaletteTimer
    BEQ .hukassa
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
    LDA.W #SU_T_Tallessa
    JSL TG_Palaute
    LDA.W #$0008
    STA.L SU_Tila
  .paluu:
    RTS
  .hukassa:
    JMP SU_Hukkui

; C = 1, kun Samus on sparkissa tai sen lähtöasennossa.
SU_Lentaako:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BEQ .on
    CLC
    RTS
  .on:
    SEC
    RTS

SU_Tallessa:
    JSR SU_Lentaako
    BCS .lahti
    LDA.W SpecialSamusPaletteType               ; uusi lataus korvaa talletetun
    CMP.W #$0001
    BEQ .hukassa
    LDA.W SpecialPaletteTimer
    BEQ .hukassa
    RTS
  .lahti:
    LDA.W #$000A
    STA.L SU_Tila
    RTS
  .hukassa:
    JMP SU_Hukkui

SU_Kaytossa:
    JSR SU_Lentaako
    BCS .paluu
    LDA.W MovementType                          ; putoaa vielä hyllylle
    AND.W #$00FF
    CMP.W #$0002
    BCS .paluu
    LDA.W SamusYPosition
    CMP.W #!SU_Hylly
    BCS SU_Hukkui
    LDA.W #$0000
    STA.L SU_Tila
  .paluu:
    RTS

SU_Hukkui:
    LDA.W #$0000
    STA.L SU_Tila
    JSL TG_TasoX
    CPX.W #3*2
    BNE .paluu
    LDA.W #SU_T_Hukassa
    JSL TG_VirheTeksti
    LDA.W #!SU_Odotus
    STA.L SU_Loppu
  .paluu:
    RTS

SU_T_Pallo:    db "TOUCH THE SPIKES AS A BALL",0
SU_T_Lataa:    db "CHARGE BEFORE THE SPIKES",0
SU_T_Avaa:     db "STAND UP AS YOU GET HIT",0
SU_T_Hyppaa:   db "THEN JUMP AS YOU STOP",0
SU_T_Aikaisin: db "WAIT BEFORE YOU FLY",0
SU_T_Nyt:      db "NOW HOLD JUMP AND A WAY",0
SU_T_Tallessa: db "SPARK STORED",0
SU_T_Hukassa:  db "THE STORED SPARK IS GONE",0
