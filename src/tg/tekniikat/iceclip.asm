; Ice clip: jäätynyt vihollinen päästää Samuksen seinän sisään. X-Ray climbin tasot 6 ja 7.
;
; Kun Samus osuu jäätyneeseen viholliseen, peli siirtää hänet sen reunaan asti eikä tarkista lohkoja. Jos reuna on 1-3 pikseliä
; seinän sisällä, Samus jää seinän sisään ja nousu voi alkaa. Kävellen vain yksi pikseli kelpaa, juosten kolme.
; Tasolla 6 Ripper on valmiiksi jäässä oikeassa kohdassa. Tasolla 7 se liikkuu kolossa edestakaisin, ja pelaaja jäädyttää sen itse.
; Kolo on kiinteä: tyhjän kohdalla Samuksen jalat putoaisivat takaisin kesken nousun. Siksi säde tarvitsee Waven, ja Ripper liikkuu
; täältä eikä omalla nopeudellaan, joka on huoneissa nolla.
; Nousun palaute, kamera ja värit ovat X-Ray climbin omat (XR_Ruutu), joten sen muuttujat (0-13) ovat käytössä täälläkin.

!IC_Pinta    = 128              ; seinän pinta molemmissa huoneissa
!IC_Ylareuna = 20*16            ; ja sen yläreuna
!IC_Leveys   = 3                ; ikkuna pikseleinä
!IC_Raja     = 8                ; Ripper kääntyy, kun sen reuna on näin kaukana pinnasta kumpaankin suuntaan
!IC_Nopeus   = $2000            ; Ripperin nopeus: pikselin kahdeksasosa ruudussa
!IC_Huti     = 45               ; ruutuja, jotka väärässä kohdassa jäätynyt pysyy paikallaan

IC_Jaassa  = !TG_TekniikanMuisti+16      ; 1 = Ripper oli jäässä edellisellä ruudulla
IC_Suunta  = !TG_TekniikanMuisti+18      ; 0 = Ripper liikkuu oikealle, 1 = vasemmalle

TG_iceclip:
    %TG_Tekniikka(!Morph|!Bombs|!XRay, !Wave|!Ice, 0, 0, 0, IC_Ruutu, IC_Yritys)
    dw .o1, .o2
  .o1: db "RUN INTO THE FROZEN RIPPER",!N_Rivi,"IT PULLS YOU INTO THE WALL",!N_Rivi,"THEN CLIMB WITH X-RAY",0
  .o2: db "FREEZE THE RIPPER WHEN IT",!N_Rivi,"IS JUST INSIDE THE WALL",!N_Rivi,"RUN INTO IT AND CLIMB",0

IC_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L TGP_Kiinni
    STA.L IC_Jaassa
    STA.L IC_Suunta
    RTL

IC_Ruutu:
    JSL TG_TasoX
    CPX.W #0
    BNE .liikkuva
    LDA.W Enemy_AI                              ; aina jäässä
    ORA.W #$0004
    STA.W Enemy_AI
    LDA.W #300
    STA.W Enemy_freezeTimer
    BRA .kiinni
  .liikkuva:
    JSR IC_Ripper
  .kiinni:                                      ; Samus on seinän sisällä: oikea reuna pinnan ohi ja jalat yläreunan alapuolella
    LDX.W #$0000
    LDA.W SamusXPosition
    CLC
    ADC.W SamusXRadius
    CMP.W #!IC_Pinta+1
    BCC +
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #!IC_Ylareuna+1
    BCC +
    INX
+   TXA
    STA.L TGP_Kiinni
    PHB
    SEP #$20
    LDA.B #XR_Ruutu>>16
    PHA
    PLB
    REP #$20
    JSL XR_Ruutu
    PLB
    RTL

IC_Ripper:
    LDA.W Enemy_XPosition                       ; reunan paikka: 0 = pinnan tasalla, 1-3 = sopivasti sisällä
    SEC
    SBC.W #!IC_Pinta+8
    TAY
    LDA.W Enemy_freezeTimer
    BEQ .vapaa
    LDA.L IC_Jaassa
    BNE .paluu
    INC
    STA.L IC_Jaassa
    TYA
    DEC
    CMP.W #!IC_Leveys
    BCS .huti
    LDX.W #!IC_Leveys
    JSL TG_Onnistui
    RTS
  .huti:
    LDA.W #!IC_Huti
    STA.W Enemy_freezeTimer
    LDA.W #IC_T_Ulkona
    CPY.W #$8000
    BCS +
    CPY.W #$0001
    BCC +
    LDA.W #IC_T_Syvalla
+   JSL TG_VirheTeksti
  .paluu:
    RTS
  .vapaa:
    LDA.W #$0000
    STA.L IC_Jaassa
    LDA.L IC_Suunta
    BNE .vasemmalle
    LDA.W Enemy_XSubPosition
    CLC
    ADC.W #!IC_Nopeus
    STA.W Enemy_XSubPosition
    BCC .paluu
    INC.W Enemy_XPosition
    CPY.W #!IC_Raja-1
    BNE .paluu
    LDX.W #InstList_Ripper_MovingLeft
    LDA.W #$0001
    BRA .kaanna
  .vasemmalle:
    LDA.W Enemy_XSubPosition
    SEC
    SBC.W #!IC_Nopeus
    STA.W Enemy_XSubPosition
    BCS .paluu
    DEC.W Enemy_XPosition
    CPY.W #-!IC_Raja+1
    BNE .paluu
    LDX.W #InstList_Ripper_MovingRight
    LDA.W #$0000
  .kaanna:
    STA.L IC_Suunta
    STX.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    STZ.W Enemy_loopCounter
    RTS

IC_T_Ulkona:  db "IT STICKS OUT TOO MUCH",0
IC_T_Syvalla: db "IT IS TOO DEEP",0
