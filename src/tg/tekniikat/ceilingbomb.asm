; Ceiling bomb jump: pallo pysyy katon alla pommien varassa ja etenee hitaasti sivulle.
;
; Mitattu pelissä:
; - Osuma kattoon katkaisee nousun, joten seuraava pommi voi työntää heti uudestaan.
; - Pommi räjähtää 52 ruutua laskemisesta ja osuu, kun pallo on korkeudeltaan alle 11 pikselin päässä siitä. Kun ilmassa on kolme
;   pommia ja uusi lasketaan 17-18 ruudun välein, pallo putoaa työntöjen välissä vain 8-9 pikseliä ja jokainen osuu.
; - Pommin jäähy on 16 ruutua. Peli hylkää sen aikana painetun pommin, ja silloin väli venyy kaksinkertaiseksi: siksi EARLY.
; - Yksittäinen väli saa olla 16-20 ruutua, jos muut ovat tahdissa. Tasainen 19 putoaa usein: keskivälin on
;   oltava 17-18.
; - Työntö vie pommista poispäin. Pallo etenee, kun se on 1-3 pikseliä seuraavaksi räjähtävän pommin oikealla puolella.
;
; Rytmin saa etsiä laatan korkuisessa tunnelissa, jonka lattia sitten loppuu. Portti aukeaa, kun pallo on tullut raon yli katon alla
; ja saanut matkalla tarpeeksi työntöjä. Kuoppaan pudonnut aloittaa alusta. Tasolla 1 putki kasvaa jo tunnelissa, joten muutama
; pommi oikeassa tahdissa riittää onnistumiseen, eikä pudota tarvitse.

!CL_Alku    = 17                         ; ikkuna ruutuina edellisestä pommista
!CL_Leveys  = 2                          ; tasainen 19 putoaa usein, joten se on jo myöhässä
!CL_Tauko   = 45                         ; tätä pidempi väli aloittaa rytmin alusta
!CL_Tuore   = 100                        ; näin vanha virhe on vielä putoamisen syy
!CL_Reuna   = 14*16                      ; tunnelin lattia loppuu
!CL_Katossa = 11*16+7                    ; pallon korkeus kattoa vasten
!CL_Pudonnut = 32                        ; näin kaukana katosta ketju on poikki. Kuopan pohjalla seisova Samus on 36 pikselin päässä
!CL_Tahti   = 5                          ; näin monesta oikeasta välistä alkaen tasolla 1 neuvotaan raolle
!CL_Viive   = 50                         ; ruutuja putoamisesta uuteen yritykseen: neuvon ehtii nähdä

CL_Edellinen = !TG_TekniikanMuisti+0     ; TG_Ruudut viimeisimmällä pommilla, 0 = ei pommeja
CL_EdAjat    = !TG_TekniikanMuisti+2     ; pommien laskurit edellisellä ruudulla, 5 pommia
CL_Tyontoja  = !TG_TekniikanMuisti+12    ; työntöjä raon kohdalla
CL_EdSuunta  = !TG_TekniikanMuisti+14    ; BombJumpDirection edellisellä ruudulla
CL_Matkalla  = !TG_TekniikanMuisti+16    ; 1 = pallo lähti tunnelista ja on pysynyt katon alla
CL_Putoaa    = !TG_TekniikanMuisti+18    ; ruutuja uuteen yritykseen, 0 = ei pudonnut
CL_Syy       = !TG_TekniikanMuisti+20    ; viimeisin rytmivirhe: teksti
CL_SyyRuutu  = !TG_TekniikanMuisti+22    ; ja sen TG_Ruudut

TG_ceilingbomb:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, CL_Ruutu, CL_Yritys)
    dw .o1, .o2, .o3, 0, 0
  .o1: db "IN THE TUNNEL LAY A BOMB",!N_Rivi,!N_Ammu," 3 TIMES A SECOND THEN",!N_Rivi,"TAP ",!N_Oikea," TO GO OVER THE PIT",0
  .o2: db "STAY CALM: ONE SHORT TAP",!N_Rivi,"OF ",!N_Oikea," ONLY WHEN THE BALL",!N_Rivi,"IS NOT AHEAD OF THE BOMBS",0
  .o3: db "SHORT TAPS OF ",!N_Oikea," ONLY",!N_Rivi,"TOO FAR FROM THE BOMBS",!N_Rivi,"AND THE BALL DROPS",0
CL_Aikaisin: db "TOO EARLY: NO BOMB CAME",0
CL_Myohaan:  db "BOMB TOO LATE",0
CL_Alussa:   db "BOMB 3 TIMES A SECOND",0
CL_Kaukana:  db "STAY CLOSER TO THE BOMBS",0
CL_Lisaa:    db "MORE BOMBS AT THE CEILING",0
CL_Raolle:   db "GOOD RHYTHM: NOW GO RIGHT",0

; Raon toinen reuna ja työntöjä, jotka avaavat portin. Tasolla 1 ei ole porttia
CL_Rako:
    dw $7FFF, 0
    dw 17*16, 8
    dw 24*16, 16

CL_Yritys:
    LDA.W #$0000
    STA.L CL_Edellinen
    STA.L CL_Tyontoja
    STA.L CL_Matkalla
    STA.L CL_Putoaa
    STA.L CL_Syy
    STA.L TGP_Auki
    RTL

CL_Ruutu:
    LDA.L CL_Putoaa
    BEQ +
    DEC
    STA.L CL_Putoaa
    BNE .paluu
    LDX.W #$0000
    JML TG_Uudestaan
  .paluu:
    RTL
+   LDA.L TG_Paluulla
    BNE .paluu
    JSR CL_Pommit
    JSR CL_Tyonnot
    LDA.W SamusYPosition
    CMP.W #!CL_Katossa+!CL_Pudonnut
    LDA.W SamusXPosition
    BCS .alhaalla
    CMP.W #!CL_Reuna
    BCS .raolla
    LDA.W #$0001                                ; tunnelissa tai lähtöalueella
    STA.L CL_Matkalla
    DEC
    STA.L CL_Tyontoja
    RTL

  .raolla:
    JSR CL_Raja
    LDA.W SamusXPosition
    CMP.W CL_Rako,X
    BCC .paluu
    LDA.L CL_Matkalla
    BEQ .vajaa
    LDA.L CL_Tyontoja
    CMP.W CL_Rako+2,X
    BCC .vajaa
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .vajaa:
    LDA.L TGP_Auki
    BNE .paluu
    LDA.W SamusYDirection
    BNE .paluu
    LDA.W #CL_Lisaa
    BRA .alusta

  .alhaalla:
    CMP.W #!CL_Reuna
    BCC .paluu
    JSR CL_Raja
    LDA.W SamusXPosition
    CMP.W CL_Rako,X                             ; toisen puolen lattia on tätä ylempänä, joten tämä on varmuuden vuoksi
    BCS .paluu
    JSR CL_Miksi
  .alusta:
    JSL TG_VirheTeksti
    LDA.W #!CL_Viive
    STA.L CL_Putoaa
    RTL

; X = tason rivi taulukossa CL_Rako
CL_Raja:
    JSL TG_TasoX
    TXA
    ASL
    TAX
    RTS

; A = teksti: miksi pallo putosi
CL_Miksi:
    LDA.L CL_Edellinen
    BEQ .alussa
    LDA.L TG_Ruudut
    SEC
    SBC.L CL_Edellinen
    CMP.W #!CL_Tuore
    BCS .alussa
    LDA.L CL_Syy
    BEQ .kaukana
    LDA.L TG_Ruudut
    SEC
    SBC.L CL_SyyRuutu
    CMP.W #!CL_Tuore
    BCS .kaukana
    LDA.L CL_Syy
    RTS
  .kaukana:
    LDA.W #CL_Kaukana
    RTS
  .alussa:
    LDA.W #CL_Alussa
    RTS

; Raon kohdalla saadut työnnöt
CL_Tyonnot:
    LDA.L CL_EdSuunta
    TAY
    LDA.W BombJumpDirection
    AND.W #$00FF
    STA.L CL_EdSuunta
    BEQ .paluu
    CPY.W #$0000
    BNE .paluu
    LDA.W SamusXPosition
    CMP.W #!CL_Reuna
    BCC .paluu
    LDA.L CL_Tyontoja
    INC
    STA.L CL_Tyontoja
  .paluu:
    RTS

; Uuden pommin väli edelliseen, tai painallus, jonka jäähy hylkäsi
CL_Pommit:
    LDY.W #$0000                                ; 1 = pommi laskettiin tällä ruudulla
    LDX.W #$0008
  .seuraava:
    LDA.W SamusProjectile_BombTimers,X
    CMP.L CL_EdAjat,X
    BCC +
    BEQ +
    INY
+   STA.L CL_EdAjat,X
    DEX
    DEX
    BPL .seuraava
    LDA.L CL_Edellinen
    BEQ .ensimmainen
    LDA.L TG_Ruudut
    SEC
    SBC.L CL_Edellinen
    CMP.W #!CL_Tauko
    BCC .rytmissa
  .ensimmainen:
    CPY.W #$0000
    BEQ .paluu
    LDA.L TG_Ruudut
    STA.L CL_Edellinen
  .paluu:
    RTS

  .rytmissa:
    SBC.W #!CL_Alku-1                           ; C = 0
    CPY.W #$0000
    BEQ .hylatty
    PHA
    LDA.L TG_Ruudut
    STA.L CL_Edellinen
    PLA
    CMP.W #!CL_Leveys
    BCC .hyva
    CMP.W #$8000                                ; ruutua ennen ikkunaa laskettu pommi tuli kyllä
    BCS .ohi
    LDY.W #CL_Myohaan
    TAX                                         ; jäähyn hylkäämä painallus tämän välin aikana on myöhästymisen syy
    LDA.L CL_Syy
    CMP.W #CL_Aikaisin
    BNE +
    TXA
    CLC
    ADC.W #!CL_Alku
    CLC
    ADC.L CL_SyyRuutu
    CMP.L CL_Edellinen
    BCC +
    LDY.W #CL_Aikaisin
+   TXA
  .virhe:
    PHA
    TYA
    STA.L CL_Syy
    LDA.L TG_Ruudut
    STA.L CL_SyyRuutu
    PLA
  .ohi:
    LDX.W #!CL_Leveys
    JSL TG_Ohi
    RTS
  .hylatty:
    PHA
    LDA.B DP_Controller1New
    BIT.W ShotBinding
    BEQ .eiPainettu
    PLA
    BPL .eiVirhe
    LDY.W #CL_Aikaisin
    BRA .virhe
  .eiPainettu:
    PLA
  .eiVirhe:
    RTS
  .hyva:
    PHA
    LDA.W SamusXPosition
    CMP.W #!CL_Reuna
    BCS .laske
    JSL TG_TasoX
    TXA
    BNE .tunnelissa
    PLA
    LDX.W #!CL_Leveys
    JSL TG_Onnistui
    LDA.L TG_Putki
    CMP.W #!CL_Tahti
    BCC +
    LDA.W #CL_Raolle
    JSL TG_Palaute
+   RTS
  .laske:
    PLA
    LDX.W #!CL_Leveys
    JSL TG_Onnistui
    RTS
  .tunnelissa:
    PLA
    LDX.W #!CL_Leveys
    JSL TG_Ajoitus
    RTS
