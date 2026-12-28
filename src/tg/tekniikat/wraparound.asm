; tila 896
; Wrap-around shot: Wave-säteen lohkot haetaan kentästä laskulla rivi * leveys + sarake. Peli tarkistaa vain, että säteen keskikohta on
; huoneessa. Kun leveän säteen oikea reuna on jo huoneen ulkopuolella, sarakkeet jatkuvat seuraavan rivin alkuun: säde osuu huoneen
; vasempaan reunaan yhtä laattaa alempana. Vain pystysuunnassa liikkuva säde tekee näin, joten vaakaan ammuttu ei osu.
;
; Osuma kelpaa vain reunan yli. Huone on ruudun levyinen, jotta kohde näkyy, mutta Wave osuisi siihen myös suoraan seinien läpi.

!WA_Huone  = 256                ; huoneen leveys pikseleinä
!WA_Sade   = 24                 ; säteen reuna on huoneen ulkopuolella, kun keskikohta on enintään näin lähellä (suurin säde 20)
!WA_Aikaa  = 360                ; tasolla 3 kaikki kohteet on osuttava näin monessa ruudussa ensimmäisestä
!WA_Vaaka  = $FFFE              ; WA_Rivit: säde lentää vaakaan
!WA_Valmis = $FFFF              ; ja se on jo käsitelty

WA_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
WA_Rivit     = !TG_TekniikanMuisti+2     ; 5 sanaa: rivi, jolle ammus osuu vasemmassa reunassa, 0 = ei vielä reunalla
WA_Osui      = !TG_TekniikanMuisti+12    ; 5 sanaa: 1 = ammus osui kohteeseen reunan yli
WA_Ehjat     = !TG_TekniikanMuisti+22    ; bitit: ehjät lohkot edellisellä ruudulla
WA_Aika      = !TG_TekniikanMuisti+24    ; ruutuja jäljellä tasolla 3, 0 = ei käynnissä

TG_wraparound:
    %TG_Tekniikka(!Morph, !Wave|!Plasma, 0, 0, 0, WA_Ruutu, WA_Yritys)
    dw .o1, .o2, .o3
  .o1: db "SHOOT DIAGONALLY UP RIGHT",!N_Rivi,"THE SHOT LEAVES THE ROOM",!N_Rivi,"AND COMES BACK ON THE LEFT",0
  .o2: db "SHOOT UP RIGHT WITH ",!N_TahtaaYlos,!N_Rivi,"FROM THE PALE FLOOR",0
  .o3: db "STEP LEFT TO HIT HIGHER",!N_Rivi,"HIT ALL THREE BLOCKS",!N_Rivi,"WITHIN 6 SECONDS",0

; Kohteiden rivit tasoittain. Samat kuin kartassa ja sen tauluissa: bitit 1, 2 ja 4
WA_Tasot: dw .t1, .t2, .t3
  .t1: dw 24, 21, 20, 0
  .t2: dw 21, 0
  .t3: dw 24, 21, 20, 0
WA_Bitit: dw 1, 2, 4

WA_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L TGP_Taulut
    STA.L WA_Aika
    INC
    STA.L WA_Kaynnissa
    JSL TG_PoistaSateet                         ; ennen viivaa ammuttu ei kelpaa
    JSR WA_LueLohkot
    STA.L WA_Ehjat
    RTL

; Palauttaa A = ehjien kohteiden bitit
WA_LueLohkot:
    JSR WA_Taso
    STZ.B DP_Temp12
  .kohde:
    LDA.W $0000,Y
    BEQ .valmis
    PHX
    ASL #5                                      ; rivi * 16 laattaa * 2 tavua
    TAX
    LDA.L LevelData,X
    PLX
    AND.W #$F000
    CMP.W #$C000
    BNE +
    LDA.W WA_Bitit,X
    TSB.B DP_Temp12
+   INX
    INX
    INY
    INY
    BRA .kohde
  .valmis:
    LDA.B DP_Temp12
    RTS

; Palauttaa Y = tason ensimmäinen rivi ja X = 0
WA_Taso:
    JSL TG_TasoX
    LDY.W WA_Tasot,X
    LDX.W #$0000
    RTS

WA_Ruutu:
    LDA.W #$0007
    STA.L TGP_Esilla
    LDA.L WA_Kaynnissa
    BNE +
    RTL
+   LDA.L WA_Aika
    BEQ .sateet
    DEC
    STA.L WA_Aika
    BNE .sateet
    LDA.L TGP_Auki
    BNE .sateet
    LDA.W #$0000
    STA.L TGP_Taulut
    LDA.W #WA_T_Hidas
    JSL TG_VirheTeksti

  .sateet:
    LDX.W #$0008
-   JSR WA_Sade
    DEX
    DEX
    BPL -

    JSR WA_LueLohkot
    PHA
    EOR.W #$FFFF
    AND.L WA_Ehjat
    STA.B DP_Temp14                             ; juuri särkyneet
    PLA
    STA.L WA_Ehjat
    STA.B DP_Temp16
    JSL TG_TasoX
    CPX.W #0*2
    BNE +
    LDA.B DP_Temp16                             ; vapaa taso: valo sammuu, kun lohko palautuu
    EOR.W #$FFFF
    AND.L TGP_Taulut
    STA.L TGP_Taulut
+   LDA.B DP_Temp14
    BEQ .ohi
    JSR WA_Osumat

  .ohi:                                         ; reunan yli lentäneet
    LDX.W #$0008
-   LDA.W SamusProjectile_XPositions,X
    CMP.W #!WA_Huone
    BCC +
    JSR WA_Lensi
+   DEX
    DEX
    BPL -
    RTL

; X = ammus: muistaa rivin, jolle se osuu, kun se on reunan kohdalla
WA_Sade:
    LDA.W SamusProjectile_Types,X
    BEQ .nollaa
    LDA.W SamusProjectile_XPositions,X
    CMP.W #!WA_Huone
    BCS .paluu
    CMP.W #!WA_Huone-!WA_Sade+1
    BCC .nollaa
    LDA.W SamusProjectile_Directions,X
    AND.W #$000F
    CMP.W #$0002
    BEQ .vaaka
    CMP.W #$0007
    BEQ .vaaka
    CMP.W #$0003
    BCC .ylos
    CMP.W #$0008
    BCS .ylos
    LDA.W SamusProjectile_YPositions,X
    ADC.W SamusProjectile_YRadii,X
    DEC
    BRA +
  .ylos:
    LDA.W SamusProjectile_YPositions,X
    SEC
    SBC.W SamusProjectile_YRadii,X
+   LSR #4
    INC                                         ; seuraava rivi
    BRA .muista
  .vaaka:
    LDA.W #!WA_Vaaka
    BRA .muista
  .nollaa:
    LDA.W #$0000
    STA.L WA_Osui,X
  .muista:
    STA.L WA_Rivit,X
  .paluu:
    RTS

; DP_Temp14 = juuri särkyneiden lohkojen bitit
WA_Osumat:
    JSR WA_Taso
  .kohde:
    LDA.W $0000,Y
    BEQ .paluu
    LDA.W WA_Bitit,X
    BIT.B DP_Temp14
    BEQ .seuraava
    LDA.W $0000,Y
    PHX
    PHY
    JSR .osuma
    PLY
    PLX
  .seuraava:
    INX
    INX
    INY
    INY
    BRA .kohde
  .paluu:
    RTS

; A = kohteen rivi, X = bitin paikka. Reunan yli osunut ammus on reunalla samalla rivillä. Säteen koko on voinut jo vaihtua, joten
; rivi saa heittää yhden.
  .osuma:
    INC
    STA.B DP_Temp12
    LDA.W WA_Bitit,X
    STA.B DP_Temp18
    LDX.W #$0008
-   LDA.L WA_Rivit,X
    BEQ +
    EOR.W #$FFFF
    SEC
    ADC.B DP_Temp12
    CMP.W #$0003
    BCC .reunan_yli
+   DEX
    DEX
    BPL -
    LDA.W #WA_T_Suora
    JSL TG_VirheTeksti
    RTS
  .reunan_yli:
    LDA.W #$0001
    STA.L WA_Osui,X
    LDA.L TGP_Taulut
    ORA.B DP_Temp18
    STA.L TGP_Taulut
    PHA
    JSL TG_TasoX
    PLA
    CPX.W #0*2
    BEQ .suoritus
    CMP.W WA_Kaikki,X
    BEQ .kaikki
    LDA.L WA_Aika
    BNE .paluu
    LDA.W #!WA_Aikaa
    STA.L WA_Aika
    RTS
  .kaikki:
    LDA.L TGP_Auki
    BNE .paluu
    LDA.W #$0001
    STA.L TGP_Auki
  .suoritus:
    JSL TG_Suoritus
    RTS

WA_Kaikki: dw 0, 1, 7

; X = ammus, joka on reunan ulkopuolella eikä enää osu mihinkään. Jos se ei osunut kohteeseen, neuvo kertoo lähimmän puuttuvan suunnan.
WA_Lensi:
    LDA.L WA_Rivit,X
    BEQ .paluu
    CMP.W #!WA_Valmis
    BEQ .paluu
    STA.B DP_Temp12
    LDA.W #!WA_Valmis
    STA.L WA_Rivit,X
    LDA.L WA_Osui,X
    ORA.L TGP_Auki
    BNE .paluu
    PHX
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .pois
    LDA.B DP_Temp12
    CMP.W #!WA_Vaaka
    BNE .etsi
    LDA.W #WA_T_Vaaka
    BRA .teksti
  .etsi:
    JSR WA_Taso
    LDA.W #$7FFF
    STA.B DP_Temp14                             ; lähin etäisyys
  .kohde:
    LDA.W $0000,Y
    BEQ .valitse
    LDA.L TGP_Taulut
    AND.W WA_Bitit,X
    BNE .seuraava
    LDA.W $0000,Y
    SEC
    SBC.B DP_Temp12
    STA.B DP_Temp18
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.B DP_Temp14
    BCS .seuraava
    STA.B DP_Temp14
    LDA.B DP_Temp18
    STA.B DP_Temp16                             ; ja sen etumerkki: negatiivinen = kohde on ylempänä
  .seuraava:
    INX
    INX
    INY
    INY
    BRA .kohde
  .valitse:
    LDA.B DP_Temp16
    BEQ .pois                                   ; lohko on vielä rikki
    ASL
    LDA.W #WA_T_Alas
    BCS .teksti
    LDA.W #WA_T_Ylos
  .teksti:
    JSL TG_VirheTeksti
  .pois:
    PLX
  .paluu:
    RTS

WA_T_Suora: db "HIT IT OVER THE RIGHT EDGE",0
WA_T_Vaaka: db "AIM DIAGONALLY",0
WA_T_Alas:  db "TOO LOW   STEP LEFT",0
WA_T_Ylos:  db "TOO HIGH   STEP RIGHT",0
WA_T_Hidas: db "TOO SLOW",0
