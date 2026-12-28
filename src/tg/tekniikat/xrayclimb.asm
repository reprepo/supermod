; X-Ray climb: kyykky, X-Ray pohjaan, käännös ja X-Ray irti. Käännöksen on oltava kesken, kun X-Ray loppuu.
;
; Peli lopettaa X-Rayn kolmessa ruudussa irrotuksen jälkeen, ja käännös kestää viisi. Siksi käännösnapin voi painaa kaksi ruutua
; ennen irrotusta tai enintään kaksi sen jälkeen. Ovi ja sen säännöt ovat tiedostossa tg/plmt.asm.

!XR_Leveys   = 5                ; ikkuna ruutuina
!XR_Ennen    = 2                ; ikkuna alkaa näin monta ruutua ennen irrotusta
!XR_Myohaan  = 15               ; näin monta ruutua X-Rayn jälkeen painettu lasketaan myöhästyneeksi
!XR_Valittu  = 5                ; X-Rayn numero HUDissa
!XR_Kamera   = $0070            ; kamera nousee, kun Samus on ruudulla tätä ylempänä

!XR_Ulos     = 30               ; ruutuja, jotka vasenta on pidettävä kyykyssä pohjassa ennen kuin Samus liukuu ulos

XR_Xray     = !TG_TekniikanMuisti+0     ; 1 = X-Ray oli päällä edellisellä ruudulla
XR_Kyykky   = !TG_TekniikanMuisti+2     ; 1 = se alkoi kyykyssä
XR_Painettu = !TG_TekniikanMuisti+4     ; TG_Ruudut, jolla käännettiin, 0 = ei vielä
XR_Irti     = !TG_TekniikanMuisti+6     ; TG_Ruudut, jolla X-Ray irrotettiin, 0 = ei vielä
XR_Odotus   = !TG_TekniikanMuisti+8     ; ruutuja, jotka käännöstä vielä odotetaan
XR_Seinassa = !TG_TekniikanMuisti+10    ; 1 = ovi oli kiinni edellisellä ruudulla
XR_Vasen    = !TG_TekniikanMuisti+12    ; ruutuja, jotka vasen on ollut kyykyssä pohjassa

TG_xrayclimb:
    %TG_Tekniikka(!Morph|!Bombs|!XRay, 0, 0, 0, 0, XR_Ruutu, XR_Yritys)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "LET THE DOOR CLOSE ON YOU",!N_Rivi,"SELECT X-RAY AND CROUCH",!N_Rivi,"HOLD ",!N_Juoksu," TURN AS YOU LET GO",0
  .o3: db "SELECT X-RAY AND CROUCH",!N_Rivi,"HOLD ",!N_Juoksu," TURN AS YOU LET GO",!N_Rivi,"CLIMB TO THE TOP",0
  .o4: db "TWO SCREENS OF WALL",!N_Rivi,"FIND A STEADY RHYTHM",0
  .o5: db "CLIMB THE WALL",!N_Rivi,"THEN WALL JUMP OUT",0

;
; Seinän päällä on pylväs, koska seinän ohi pääsisi muuten yhden seinän wall jumpeilla. Se aukeaa, kun X-Ray-askel onnistuu tämän
; rivin yläpuolella: puolitoista laattaa seinän yläreunan alla. 0 = ei pylvästä. Viimeisenä lopputaso.
XR_Pylvas: dw 0, 0, (14*16)+24, (16*16)+24, (18*16)+24, (26*16)+24

XR_AvaaPylvas:
    JSL TG_TasoX
    LDA.W XR_Pylvas,X
    CMP.W SamusYPosition
    BCC +
    LDA.W #$0002
    STA.L TGP_Auki
+   RTS

XR_T_Valitse: db "SELECT X-RAY",0

XR_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    RTL

; Kyykyssä juoksunappi ei tee muuta, joten pelaaja yritti X-Rayta.
XR_Neuvo:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0005
    BNE +
    JSL XR_Valitse
+   RTS

; Jos juoksunappia painettiin eikä X-Ray ole valittuna, neuvoo valitsemaan sen. Y säilyy.
XR_Valitse:
    LDA.B DP_Controller1New
    AND.W DashBinding
    BEQ +
    LDA.W SelectedHUDItem
    CMP.W #!XR_Valittu
    BEQ +
    PHY
    PHB
    PHK
    PLB
    LDA.W #XR_T_Valitse
    JSL TG_Palaute
    PLB
    PLY
+   RTL

; Seinä on muutaman pikselin Samuksen sisällä, joten kyykystä ei mahdu nousemaan, eikä vasemmalle pääsisi kuin pallona. Samus
; siirtyy pikselin ruudussa. Kun seinä ei ole enää tiellä, peli nostaa hänet itse, ja hän kävelee pois.
XR_UlosKyykysta:
    LDA.L TGP_Kiinni
    BEQ .nollaa
    LDA.W TimeIsFrozenFlag
    BNE .nollaa
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0005
    BNE .nollaa
    LDA.B DP_Controller1Input
    BIT.W #$0200
    BEQ .nollaa
    LDA.L XR_Vasen
    INC
    STA.L XR_Vasen
    CMP.W #!XR_Ulos
    BCC .paluu
    DEC.W SamusXPosition
  .paluu:
    RTS
  .nollaa:
    LDA.W #$0000
    STA.L XR_Vasen
    RTS

XR_Ruutu:
    LDA.L TG_Maalissa
    BEQ +
    LDA.W #$0001
    STA.L TGP_Auki
+   JSR .kamera
    JSR XR_UlosKyykysta
    LDA.L TGP_Kiinni
    CMP.L XR_Seinassa
    BEQ +
    STA.L XR_Seinassa
    CMP.W #$0000
    BNE +
    JSL TG_Virhe                                ; pois seinästä: putki katkeaa
+   LDA.W TimeIsFrozenFlag
    BEQ .eiXrayta
    JSL XR_Himmenna
    LDA.L XR_Xray
    BNE .kaynnissa
    INC                                         ; X-Ray alkoi
    STA.L XR_Xray
    LDA.W #$0000
    STA.L XR_Painettu
    STA.L XR_Irti
    STA.L XR_Odotus
    LDX.W #$0000
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0005
    BNE +
    INX
+   TXA
    STA.L XR_Kyykky
  .kaynnissa:
    LDA.L XR_Irti
    BNE +
    LDA.B DP_Controller1Input
    AND.W DashBinding
    BNE +
    LDA.L TG_Ruudut
    STA.L XR_Irti
+   LDA.L XR_Painettu
    BNE .paluu
    LDA.W MovementType                          ; ensimmäinen käännös
    AND.W #$00FF
    CMP.W #$000E
    BNE .paluu
    LDA.L TG_Ruudut
    STA.L XR_Painettu
  .paluu:
    RTL

  .eiXrayta:
    JSR XR_Neuvo
    LDA.L XR_Xray
    BEQ .jalkeen
    LDA.W #$0000                                ; X-Ray loppui tällä ruudulla
    STA.L XR_Xray
    LDA.L TGP_Kiinni
    AND.L XR_Kyykky
    BEQ .paluu
    LDA.W MovementType                          ; seisoo, tai juoksee, jos suunta on vielä pohjassa
    AND.W #$00FF
    CMP.W #$0002
    BCC .nousi
    LDA.L XR_Painettu
    BNE .ohi
    LDA.W #!XR_Myohaan
    STA.L XR_Odotus
    BRA .jalkeen                                ; käännös voi alkaa jo tällä ruudulla
  .nousi:
    JSR .kohta
    LDX.W #!XR_Leveys
    JSL TG_Onnistui
    JSR XR_AvaaPylvas
    RTL
  .ohi:
    JSR .kohta
    CMP.W #!XR_Leveys                           ; varma virhe ei saa näyttää osuneelta
    BCS +
    LDA.W #-1
+   LDX.W #!XR_Leveys
    JSL TG_Ohi
    RTL

  .jalkeen:                                     ; käännös vasta X-Rayn jälkeen
    LDA.L XR_Odotus
    BEQ .paluu
    DEC
    STA.L XR_Odotus
    LDA.B DP_Controller1New
    AND.W #$0300
    BEQ .paluu
    LDA.L TG_Ruudut
    STA.L XR_Painettu
    LDA.W #$0000
    STA.L XR_Odotus
    JSR .kohta
    CMP.W #!XR_Leveys
    BPL +
    LDA.W #!XR_Leveys
+   LDX.W #!XR_Leveys
    JSL TG_Ohi
    RTL

  .kohta:                                       ; käännöksen kohta ikkunassa
    LDA.L XR_Painettu
    SEC
    SBC.L XR_Irti
    CLC
    ADC.W #!XR_Ennen
    RTS

; Pelin oma kamera ei seuraa nousua, koska X-Ray siirtää myös Samuksen edellisen paikan: hän nousisi pois kuvasta. Kamera saa uskoa
; hänen liikkuneen pikselin. X-Rayn aikana kuva ei saa liikkua.
  .kamera:
    LDA.W TimeIsFrozenFlag
    BNE +
    LDA.L TGP_Kiinni
    BEQ +
    LDA.W SamusYPosition
    CMP.W SamusPreviousYPosition
    BNE +
    SEC
    SBC.W Layer1YPosition
    BMI ++
    CMP.W #!XR_Kamera
    BCS +
++  INC.W SamusPreviousYPosition
+   RTS

; X-Ray valaisee tyhjän taustan harmaaksi. Kun sitä käytetään monta kertaa sekunnissa, koko kuva välkkyisi.
XR_Himmenna:
    LDA.W #$0000
    STA.L Palettes
    SEP #$20
    LDA.B #$20
    STA.B DP_ColorMathSubScreenBackdropColor0
    LDA.B #$40
    STA.B DP_ColorMathSubScreenBackdropColor1
    LDA.B #$80
    STA.B DP_ColorMathSubScreenBackdropColor2
    REP #$20
    RTL
