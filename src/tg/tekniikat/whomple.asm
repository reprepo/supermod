; tila 768
; Whomple jump: Samus ottaa pitkän vauhdin, hyppää voltissa reunalta ja jatkaa Space Jumpilla koko matkan koskematta pilareihin.
; Voltissa juoksuvauhti säilyy, mutta laskeutuminen ja seinä vievät sen.
;
; Space Jump lähtee vain, kun hyppynappi painetaan pudotessa ja nopeus on 2,5-5 pikseliä ruudussa: noin 23 ruutua hypyn huipusta
; alkaen. Hyppynapin pito määrää korkeuden.

!WH_Reuna  = 496                ; juoksuradan pää pikseleinä, sama joka tasolla
!WH_Vauhti = 3                  ; pienin kelpaava lisävauhti. Koko radalta saa 5, puolelta 3

WH_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
WH_Tila      = !TG_TekniikanMuisti+2     ; 0 = radalla, 1 = ilmassa, 2 = palaute on annettu
WH_Voltti    = !TG_TekniikanMuisti+4     ; 1 = lento alkoi hypystä
WH_VauhtiOli = !TG_TekniikanMuisti+6     ; 1 = lisävauhti oli riittävä lennon aikana

TG_whomple:
    %TG_Tekniikka(!Speed|!SpaceJump|!HiJump, 0, 0, 0, 0, WH_Ruutu, WH_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "RUN ",!N_Juoksu," AND JUMP AT THE EDGE",!N_Rivi,"PRESS ",!N_Hyppy," AS YOU FALL",!N_Rivi,"TO JUMP AGAIN IN THE AIR",0
  .o2: db "FLY ACROSS THE WHOLE PIT",!N_Rivi,"KEEP YOUR SPEED",!N_Rivi,"AND DO NOT LAND",0
  .o3: db "THE CEILING IS LOW",!N_Rivi,"TAP ",!N_Hyppy," FOR SMALL JUMPS",0
  .o4: db "THE GATES GO UP AND DOWN",!N_Rivi,"HOLD ",!N_Hyppy," TO CLIMB",!N_Rivi,"WAIT TO SINK",0

WH_Maalit: dw 1424, 1424, 1424, 2064     ; kaukaisemman tasanteen vasen reuna tasoittain

WH_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L WH_Tila
    STA.L WH_Voltti
    STA.L WH_VauhtiOli
    INC
    STA.L WH_Kaynnissa
  .paluu:
    RTL

WH_Ruutu:
    LDA.L WH_Kaynnissa
    BEQ WH_Yritys_paluu
    LDA.W MovementType
    AND.W #$00FF
    TAY                                         ; Y = liike
    LDX.W SamusXPosition                        ; X = paikka
    LDA.W SamusYDirection
    BNE .ilmassa
    CPY.W #$0003
    BEQ .ilmassa
    CPX.W #!WH_Reuna                            ; maassa
    BCS .laskeutui
    LDA.W #$0000                                ; radalla: uusi yritys
    STA.L WH_Tila
    STA.L WH_Voltti
    STA.L WH_VauhtiOli
    RTL
  .laskeutui:
    LDA.L WH_Tila
    DEC
    BNE .paluu
    LDA.L WH_Voltti
    BNE +
  .hyppaa:
    LDA.W #WH_T_Hyppaa
    BRA .virhe
+   TXA
    CLC
    ADC.W #8                                    ; Samuksen oikea reuna on jo maalitasanteella (x >= maali - 8)
    PHA
    JSL TG_TasoX
    PLA
    CMP.W WH_Maalit,X
    BCC +
    LDA.W SamusYPosition
    CMP.W #192                                  ; maalitasanteella (rivi 12 = 192, kuopassa alempana)
    BCS +
    JMP .onnistui
+   LDA.W #WH_T_Laskeutui
  .virhe:
    JSL TG_VirheTeksti
  .valmis:
    LDA.W #$0002
    STA.L WH_Tila
  .paluu:
    RTL

  .ilmassa:
    LDA.L WH_Tila
    CMP.W #$0002
    BEQ .paluu
    LDA.W #$0001
    STA.L WH_Tila
    CPY.W #$0003
    BNE +
    STA.L WH_Voltti
    LDA.W SamusXExtraRunSpeed
    CMP.W #!WH_Vauhti
    BCC +
    LDA.W #$0001
    STA.L WH_VauhtiOli
+   CPX.W #!WH_Reuna
    BCC .paluu
    CPY.W #$0003                                ; voltti koko matkan: juosten reunan yli tai shinesparkilla ei kelpaa
    BEQ .voltissa
    LDA.L WH_Voltti
    BEQ .hyppaa
    LDA.W #WH_T_Pyori
    BRA .virhe
  .voltissa:
    LDA.W SamusXExtraRunSpeed
    CMP.W #!WH_Vauhti
    BCS .vauhdissa
    LDA.W PoseXDirection                        ; vastakkaisen suunnan painallus ilmassa nollaa lisävauhdin
    AND.W #$00FF
    CMP.W #$0004
    BNE +
    LDA.W #WH_T_Suunta
    BRA .virhe
+   LDA.L WH_VauhtiOli                          ; vauhtia ei ollut jo reunalla, tai se katosi matkalla seinään
    BNE +
    LDA.W #WH_T_Hidas
    BRA .virhe
+   LDA.W #WH_T_Osui
    BRA .virhe
  .vauhdissa:
    TXA
    PHA
    JSL TG_TasoX
    PLA
    CMP.W WH_Maalit,X
    BCC .paluu
  .onnistui:
    CPX.W #0*2
    BEQ +
    LDA.W #$0001
    STA.L TGP_Auki
+   JSL TG_Suoritus
    JMP .valmis

WH_T_Hyppaa:    db "JUMP AT THE EDGE",0
WH_T_Laskeutui: db "DO NOT LAND ON THE WAY",0
WH_T_Pyori:     db "KEEP SPINNING",0
WH_T_Hidas:     db "RUN FROM THE DOOR",0
WH_T_Osui:      db "YOU HIT A WALL",0
WH_T_Suunta:    db "KEEP HOLDING ",!N_Oikea,0
