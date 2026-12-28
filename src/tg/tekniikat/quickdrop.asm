; tila 768
; Quick drop: Samus kääntyy ilmassa juuri ennen kuin osuu murenevaan lohkoon. Käännös kestää kuusi ruutua, joten hän ei ehdi
; laskeutua ennen kuin lohko murenee, ja putoaminen jatkuu täydellä vauhdilla.
;
; Kuilu on laatan levyinen: jos Samus osuisi kahteen lohkoon, ne murenisivat eri aikaan ja ikkuna kapenisi.

!QD_Ikkuna = 3                  ; kelpaavat painallukset: 3, 2 ja 1 ruutua ennen osumaa (mitattu, sama kaikilta korkeuksilta)
!QD_Viive  = 2                  ; käännöksen alusta osuman huomaamiseen kuluu näin monta ruutua enemmän
!QD_KuiluX = 224                ; kuilun vasen reuna pikseleinä

QD_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
QD_EdY       = !TG_TekniikanMuisti+2
QD_EdLiike   = !TG_TekniikanMuisti+4
QD_Ika       = !TG_TekniikanMuisti+6     ; ruutuja viimeisen käännöksen alusta, enintään 99
QD_Tila      = !TG_TekniikanMuisti+8     ; 0 = ilmassa, 1 = lohkolla kääntyen, 2 = laskeutui, 3 = palaute on annettu
QD_Kesto     = !TG_TekniikanMuisti+10    ; ruutuja osumasta
QD_Osuma     = !TG_TekniikanMuisti+12    ; QD_Ika osuman hetkellä
QD_IlmaLiike = !TG_TekniikanMuisti+16    ; viimeinen MovementType ennen osumaa
QD_Tehty     = !TG_TekniikanMuisti+14    ; onnistuneet lohkot samassa pudotuksessa

TG_quickdrop:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, QD_Ruutu, QD_Yritys)
    dw .o1, .o2, .o3
  .o1: db "WALK INTO THE SHAFT",!N_Rivi,"PRESS ",!N_Vasen," JUST BEFORE YOU HIT",!N_Rivi,"THE BLOCK TO KEEP FALLING",0
  .o2: db "FALL THROUGH THE BLOCK",!N_Rivi,"WITHOUT LANDING ON IT",0
  .o3: db "TWO BLOCKS IN ONE FALL",!N_Rivi,"PRESS ",!N_Vasen," AT THE FIRST ONE",!N_Rivi,"AND ",!N_Oikea," AT THE SECOND ONE",0

; Lohkojen rivit * 16 tasoittain ja lohkojen määrä. Vapaalla tasolla ei ole pylvästä
QD_Lohkot: dw .t1, .t1, .t3
  .t1: dw 272, 0
  .t3: dw 272, 384, 0
QD_Maara:  dw 99, 1, 2

QD_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L QD_Tila
    STA.L QD_Tehty
    INC
    STA.L QD_Kaynnissa
    LDA.W #99
    STA.L QD_Ika
    RTL

QD_Ruutu:
    LDA.L QD_Kaynnissa
    BNE +
    RTL
+   LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0017                                ; $17 = kääntyy hypyssä, $18 = kääntyy pudotessaan
    BCC .vanhenee
    CMP.W #$0019
    BCS .vanhenee
    CMP.L QD_EdLiike
    BEQ .vanhenee
    LDA.W #$0000
    BRA +
  .vanhenee:
    LDA.L QD_Ika
    INC
    CMP.W #100
    BCC +
    DEC
+   STA.L QD_Ika

    LDA.L QD_Tila
    ASL
    TAX
    JSR (.tilat,X)
    LDA.W SamusYPosition
    STA.L QD_EdY
    LDA.W MovementType
    AND.W #$00FF
    STA.L QD_EdLiike
    TAX
    LDA.L QD_Tila
    BNE +
    CPX.W #$0002                                ; 0 ja 1 = seisoo tai juoksee
    BCC .seisoo
    TXA
    STA.L QD_IlmaLiike
+   RTL
  .seisoo:                                      ; pudotus päättyi: seuraavassa lohkot lasketaan alusta
    LDA.W #$0000
    STA.L QD_Tehty
    RTL

  .tilat: dw .ilmassa, .lohkolla, .laskeutui, .valmis

  .ilmassa:
    LDA.W SamusYPosition
    CMP.L QD_EdY
    BNE .paluu
    JSR QD_Lohkolla
    BCC .paluu
    LDA.W #$0000
    STA.L QD_Kesto
    LDA.L QD_Ika
    STA.L QD_Osuma
    SEC                                         ; vain ikkunassa alkanut käännös kelpaa. Lohkolta pääsee alas myös seisten,
    SBC.W #!QD_Viive                            ; kyykyssä, pallona ja uudella hypyllä, joten Samuksen liike ei todista mitään
    CMP.W #!QD_Ikkuna
    LDA.W #$0001
    BCC +
    LDA.W #$0000
    STA.L QD_Tehty
    LDA.W #$0002
+   STA.L QD_Tila
  .paluu:
    RTS

  .lohkolla:
    LDA.W SamusYPosition
    SEC
    SBC.L QD_EdY
    CMP.W #$0003
    BMI .paluu
    LDA.W #$0003
    STA.L QD_Tila
    JSL TG_TasoX
    LDA.L QD_Tehty
    INC
    STA.L QD_Tehty
    CMP.W QD_Maara,X
    BCC +
    LDA.W #$0001
    STA.L TGP_Auki
+   LDA.W #!QD_Ikkuna+!QD_Viive-1
    SEC
    SBC.L QD_Osuma
    LDX.W #!QD_Ikkuna
    JSL TG_Onnistui
    RTS

  .laskeutui:
    LDA.L QD_Kesto
    INC
    STA.L QD_Kesto
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$000E
    BEQ .myohassa
    LDA.W SamusYPosition
    CMP.L QD_EdY
    BEQ .odota
    JSR QD_Lohkolla                             ; laskeutuminen nostaa Samusta kaksi pikseliä
    BCS .odota
    LDA.W #$0003
    STA.L QD_Tila
    LDA.L QD_Osuma
    CMP.W #20
    BCS .eikaantynyt
    LDA.W #!QD_Ikkuna+!QD_Viive-1
    SEC
    SBC.L QD_Osuma
    BRA .ohi
  .eikaantynyt:
    LDX.W #QD_T_Kaanny
    LDA.L QD_IlmaLiike
    CMP.W #$0003                                ; voltissa suunnan vaihto ei ole käännös
    BNE +
    LDX.W #QD_T_Kavele
+   TXA
    JSL TG_VirheTeksti
  .odota:
    RTS
  .myohassa:
    LDA.W #$0003
    STA.L QD_Tila
    LDA.L QD_Kesto
    CLC
    ADC.W #!QD_Ikkuna-1
  .ohi:
    LDX.W #!QD_Ikkuna
    JSL TG_Ohi
    RTS

  .valmis:                                      ; uusi lohko vasta, kun edellinen on jäänyt taakse
    JSR QD_Lohkolla
    BCS +
    LDA.W #$0000
    STA.L QD_Tila
+   RTS

; C = 1, kun Samuksen jalat ovat kuilussa olevan lohkon päällä
QD_Lohkolla:
    LDA.W SamusXPosition
    SEC
    SBC.W #!QD_KuiluX
    CMP.W #$0010
    BCS .ei
    JSL TG_TasoX
    LDA.W QD_Lohkot,X
    TAX
  .seuraava:
    LDA.W $0000,X
    BEQ .ei
    INX #2
    SEC
    SBC.W SamusYPosition
    CMP.W #16
    BCC .seuraava
    CMP.W #25
    BCS .seuraava
    SEC
    RTS
  .ei:
    CLC
    RTS

QD_T_Kaanny: db "TURN BEFORE YOU LAND",0
QD_T_Kavele: db "WALK IN WITHOUT JUMPING",0
