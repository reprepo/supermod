; tila 960
; Ceiling clip: Samus hyppää jäätyneen vihollisen päältä yhden laatan paksuisen katon läpi (crouch jump clip, Puyo clip, forced stand).
;
; Peli tutkii ylöspäin liikkuessa vain rivin, jolle Samuksen pää siirtyy, eikä matkaa välissä. Jos pää on jo niin syvällä katossa, että
; seuraava siirto vie sen lohkon yläpuolelle, mikään ei pysäytä häntä. Mitattu pelissä ilman Hi-Jumpia. Rako = vihollisen yläreunasta
; katon alapintaan:
; - Kyykkyhyppy: hyppy kyykystä nostaa Samusta ensin 10 pikseliä ilman törmäystarkistusta ($91:FC8A). Rako 35-36. Toimii vain, jos
;   kyykyssä ei tähdätä ylös eikä alas, koska nosto katsoo edellistä asentoa ($27 tai $28).
; - Pakotettu nousu: X-Ray loppuu kesken kyykyssä tehdyn käännöksen, ja peli nostaa Samuksen seisomaan tarkistamatta kattoa
;   (Set_NonXray_SamusPose). Rako 20-28, mutta pallosta pääsee kyykkyyn vasta, kun rako on vähintään 23.
; Laattojen päältä kumpikaan ei onnistu, koska rako on silloin 32, 48 tai 64. Siksi tarvitaan vihollinen.

!CC_Katto    = 9*16             ; katon alapinta kaikissa huoneissa, ja sen päällä oleva lattia laattaa ylempänä
!CC_Rako     = 35               ; pienin sopiva rako kyykkyhypylle
!CC_Leveys   = 2                ; ikkuna pikseleinä
!CC_Ylin     = !CC_Katto+30+4   ; Ripper liikkuu tällä välillä
!CC_Alin     = !CC_Katto+44+4
!CC_Nopeus   = $2000            ; pikselin kahdeksasosa ruudussa
!CC_Huti     = 45               ; ruutuja, jotka väärälle korkeudelle jäätynyt pysyy paikallaan
!CC_Poissa   = $0500            ; Enemy_properties: näkymätön, eikä siihen voi osua

CC_Jaassa  = !TG_TekniikanMuisti+0      ; 1 = Ripper oli jäässä edellisellä ruudulla
CC_Suunta  = !TG_TekniikanMuisti+2      ; 0 = Ripper liikkuu ylös, 1 = alas
CC_Paalla  = !TG_TekniikanMuisti+4      ; 1 = Samus oli edellisellä ruudulla sen päällä
CC_Asento  = !TG_TekniikanMuisti+6      ; Pose edellisellä ruudulla
CC_Hyppy   = !TG_TekniikanMuisti+8      ; hyppy sen päältä on kesken: virheen syy, 1 = syytä ei kerrota
CC_Vaara   = !TG_TekniikanMuisti+10     ; 1 = Ripper jäätyi väärälle korkeudelle
CC_Sade    = !TG_TekniikanMuisti+14     ; SamusYRadius edellisellä ruudulla: 16 = kyykky
CC_Xray    = !TG_TekniikanMuisti+12     ; ruutuja, jotka X-Rayn tulosta vielä odotetaan

TG_ceilingclip:
    %TG_Tekniikka(!Morph, !Ice, 0, 0, 0, CC_Ruutu, CC_Yritys)
    dw .o1, .o2, .o3
  .o1: db "SPIN JUMP ON THE RIPPER",!N_Rivi,"PRESS ",!N_Alas," TO CROUCH",!N_Rivi,"THEN HOLD JUMP ",!N_Hyppy,0
  .o2: db "FREEZE IT WHEN ITS TOP IS",!N_Rivi,"JUST OVER TWO BLOCKS",!N_Rivi,"BELOW THE CEILING",0
  .o3: db "ROLL ON RIPPER, UNMORPH",!N_Rivi,"SELECT X-RAY, HOLD ",!N_Juoksu,!N_Rivi,"TURN AS YOU LET GO. JUMP",0
CC_T_Suoraan: db "JUMP STRAIGHT UP",0
CC_T_Kyykky:  db "CROUCH FIRST",0
CC_T_Tahtays: db "DO NOT AIM IN THE CROUCH",0
CC_T_Pohjaan: db "HOLD JUMP LONGER",0
CC_T_Seiso:   db "STAND UP WITH X-RAY FIRST",0
CC_T_Kaanny:  db "TURN AS YOU LET GO",0
CC_T_Valitse: db "SELECT X-RAY",0
CC_T_Matala:  db "TOO LOW",0
CC_T_Korkea:  db "TOO HIGH",0
CC_T_Lapi:    db "THROUGH THE CEILING",0

CC_Yritys:
    LDA.W #$0000
    LDX.W #14
-   STA.L CC_Jaassa,X
    DEX
    DEX
    BPL -
    RTL

CC_Ruutu:
    LDA.L TG_Paluulla
    BEQ +
    LDA.W #!CC_Poissa                           ; maaliovelta pääsee takaisin ilman vihollista
    STA.W Enemy_properties
    RTL
+   LDA.W TimeIsFrozenFlag
    BEQ +
    JSL XR_Himmenna
    LDA.W #6
    STA.L CC_Xray
    RTL
+   JSL TG_TasoX
    CPX.W #1*2
    BNE .jaassa
    JSR CC_Ripper
    BRA +
  .jaassa:
    LDA.W Enemy_AI
    ORA.W #$0004
    STA.W Enemy_AI
    LDA.W #300
    STA.W Enemy_freezeTimer
+   JSR CC_Seuraa
    JSR CC_XrayNeuvo

; Onko Samus vihollisen päällä. Näitä katsotaan seuraavalla ruudulla.
    LDX.W #$0000
    LDA.W SamusYDirection
    BNE +
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CLC
    ADC.W #4
    CMP.W Enemy_YPosition
    BNE +
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition
    CLC
    ADC.W #8+5
    CMP.W #2*(8+5)
    BCS +
    INX
+   TXA
    STA.L CC_Paalla
    LDA.W Pose
    STA.L CC_Asento
    LDA.W SamusYRadius
    STA.L CC_Sade
    RTL

; Hyppy vihollisen päältä: läpi katosta vai ei, ja miksi ei
CC_Seuraa:
    LDA.L CC_Hyppy
    BNE .kesken
    LDA.L CC_Paalla
    BEQ .paluu
    LDA.W SamusYDirection
    CMP.W #$0001
    BNE .paluu
    LDY.W #CC_T_Suoraan
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0003
    BEQ .syy
    JSL TG_TasoX
    CPX.W #2*2
    BNE +
    LDY.W #CC_T_Pohjaan
    BRA .syy
+   LDY.W #$0001
    LDA.L CC_Vaara
    BNE .syy                                    ; korkeudesta on jo kerrottu
    LDY.W #CC_T_Kyykky
    LDA.L CC_Sade
    CMP.W #16
    BNE .syy
    LDY.W #CC_T_Pohjaan
    LDA.L CC_Asento
    SEC
    SBC.W #$0027
    CMP.W #$0002
    BCC .syy
    LDY.W #CC_T_Tahtays
  .syy:
    TYA
    STA.L CC_Hyppy
  .kesken:
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #!CC_Katto-16+1
    BCS +
    JSR .loppu
    JSL TG_Suoritus
    LDA.W #CC_T_Lapi
    JSL TG_Palaute
  .paluu:
    RTS
+   LDA.W SamusYDirection
    CMP.W #$0001
    BEQ .rts
    LDA.L CC_Hyppy
    PHA
    JSR .loppu
    PLA
    CMP.W #$0001
    BEQ .rts
    JSL TG_VirheTeksti
  .rts:
    RTS
  .loppu:
    LDA.W #$0000
    STA.L CC_Hyppy
    RTS

; X-Ray kyykyssä ilman käännöstä ei nosta Samusta
CC_XrayNeuvo:
    LDA.L CC_Paalla
    BEQ .rts
    LDA.W SamusYRadius
    CMP.W #16
    BNE .unohda
    LDA.L CC_Xray
    BEQ .valinta
    DEC
    STA.L CC_Xray
    BNE .rts
    LDA.W #CC_T_Kaanny
    JSL TG_VirheTeksti
  .rts:
    RTS
  .valinta:
    JSL TG_TasoX
    CPX.W #2*2
    BNE .rts
    LDA.B DP_Controller1New
    BIT.W JumpBinding
    BEQ +
    LDA.W #CC_T_Seiso
    JSL TG_VirheTeksti
    RTS
+   AND.W DashBinding
    BEQ .rts
    LDA.W SelectedHUDItem
    CMP.W #!XR_Valittu
    BEQ .rts
    LDA.W #CC_T_Valitse
    JSL TG_Palaute
    RTS
  .unohda:
    LDA.W #$0000
    STA.L CC_Xray
    RTS

; Tason 2 Ripper: liikkuu ylös ja alas, kunnes pelaaja jäädyttää sen
CC_Ripper:
    LDA.W Enemy_freezeTimer
    BEQ .vapaa
    LDA.L CC_Jaassa
    BNE .rts
    INC
    STA.L CC_Jaassa
    LDA.W Enemy_YPosition
    SEC
    SBC.W #!CC_Katto+4+!CC_Rako
    CMP.W #!CC_Leveys
    BCS .huti
    LDX.W #!CC_Leveys
    JSL TG_Ajoitus
  .rts:
    RTS
  .huti:
    TAX
    LDA.W #!CC_Huti
    STA.W Enemy_freezeTimer
    LDA.W #$0001
    STA.L CC_Vaara
    LDA.W #CC_T_Korkea
    CPX.W #$8000
    BCS +
    LDA.W #CC_T_Matala
+   JSL TG_VirheTeksti
    RTS
  .vapaa:
    LDA.W #$0000
    STA.L CC_Jaassa
    STA.L CC_Vaara
    LDA.L CC_Suunta
    BNE .alas
    LDA.W Enemy_YSubPosition
    SEC
    SBC.W #!CC_Nopeus
    STA.W Enemy_YSubPosition
    LDA.W Enemy_YPosition
    SBC.W #$0000
    STA.W Enemy_YPosition
    CMP.W #!CC_Ylin
    BCS .rts
    BRA .kaanna
  .alas:
    LDA.W Enemy_YSubPosition
    CLC
    ADC.W #!CC_Nopeus
    STA.W Enemy_YSubPosition
    LDA.W Enemy_YPosition
    ADC.W #$0000
    STA.W Enemy_YPosition
    CMP.W #!CC_Alin
    BCC .rts
  .kaanna:
    LDA.L CC_Suunta
    EOR.W #$0001
    STA.L CC_Suunta
    RTS
