; Gate glitch: portti avataan väärältä puolelta. Nappi on portin toisella puolella, ja ammus on saatava siihen portin läpi.
;
; Kun Samus on aivan portissa kiinni, ammus syntyy portin sisään, ja vinosti tähdätty osuu napin lohkoon.
;   Sininen portti, säde       noin kolme ruutua juuri ennen kuin Samus osuu porttiin, tähtäys ylös tai alas
;   Vihreä portti, superohjus  vain se yksi ruutu, jolla Samus osuu porttiin, ja tähtäys ylös: ohjus saa lisää vauhtia liikkeestä.
;                              Pieni hyppy 2-5 pikselin päästä onnistuu aina, muualta vauhti voi olla liian pieni
;
; Vihreä onnistuu vain, kun nappi on vasemmalla ja Samus oikealla. Siksi kaikki portit avataan oikealta.
; Tasolla 1 portti sulkeutuu itse, kun Samus menee kauemmas. Muilla tasoilla lähtöviiva sulkee portit.

!GG_EkaHuone  = 8*5             ; tekniikan numero * tasoja
!GG_Kosketus  = 21              ; Samuksen x, kun hän on kiinni portissa, portin vasemmasta reunasta
!GG_Lahella   = 48              ; kauempaa ammuttu ei ole yritys
!GG_Kaukana   = 56              ; portin saa sulkea, kun Samus on näin kaukana sen keskeltä
!GG_Odotus    = 16              ; ruutuja, jotka ammuksen osumaa tai kosketusta odotetaan
!GG_Superit   = 10

; Sininen: ikkuna pikseleinä kosketuksesta. Korkeudet ovat Samuksen y portin yläreunasta. Mitattu pelissä hyppäämällä porttia kohti.
!GG_Leveys    = 4
!GG_YlosAlku  = 10
!GG_AlasAlku  = 5
!GG_YlosYla   = 24
!GG_YlosAla   = 36
!GG_AlasYla   = 1
!GG_AlasAla   = 16
!GG_VihreaYla = 28
!GG_VihreaAla = 51

GG_Portti  = !TG_TekniikanMuisti+0       ; lähimmän portin PLM
GG_Etaisyys = !TG_TekniikanMuisti+2      ; |Samuksen x - portin keskikohta|
GG_Raja    = !TG_TekniikanMuisti+4       ; Samuksen etäisyys kosketuksesta, negatiivinen = ei oikealla puolella
GG_EdRaja  = !TG_TekniikanMuisti+6       ; sama edellisellä ruudulla
GG_Kiinni  = !TG_TekniikanMuisti+8       ; 1 = portti oli kiinni edellisellä ruudulla
GG_Sulje   = !TG_TekniikanMuisti+10      ; 1 = lähtöviiva pyysi sulkemaan portit
GG_Ampui   = !TG_TekniikanMuisti+12      ; TG_Ruudut, jolla ammuttiin
GG_Osui    = !TG_TekniikanMuisti+14      ; TG_Ruudut, jolla Samus osui porttiin
GG_Kesken  = !TG_TekniikanMuisti+16      ; ruutuja, jotka yritystä vielä odotetaan, 0 = ei yritystä
GG_Auki    = !TG_TekniikanMuisti+18      ; muu kuin 0 = jokin portti on auki tai liikkuu
GG_Matka   = !TG_TekniikanMuisti+20      ; GG_Raja ammuttaessa
GG_Korkeus = !TG_TekniikanMuisti+22      ; Samuksen y portin yläreunasta ammuttaessa
GG_Tahtays = !TG_TekniikanMuisti+24      ; tähtäysnapit ammuttaessa

TG_gateglitch:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, !GG_Superit, 0, GG_Ruutu, GG_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "SHOOT THE BUTTON. PASS.",!N_Rivi,"HOLD ",!N_TahtaaYlos," JUMP BACK. SHOOT",!N_Rivi,"AT THE TOUCH",0
  .o2: db "JUMP INTO THE GATE",!N_Rivi,"HOLD ",!N_TahtaaYlos," AND SHOOT JUST",!N_Rivi,"BEFORE YOU TOUCH IT",0
  .o3: db "GREEN NEEDS SUPER MISSILES",!N_Rivi,"STAND CLOSE, MAKE A HOP",!N_Rivi,"HOLD ",!N_TahtaaYlos," SHOOT AT THE TOUCH",0
  .o4: db "ONE JUMP OVER THE SPIKES",!N_Rivi,"SHOOT AS YOU TOUCH IT",0
  .o5: db "A BLUE GATE",!N_Rivi,"AND THEN A GREEN ONE",0

GG_Yritys:
    LDA.W #$0000
    STA.L GG_Kesken
    INC
    STA.L GG_Sulje
    RTL

GG_Ruutu:
    LDA.W SuperMissiles                         ; superohjukset eivät lopu
    CMP.W #$0003
    BCS +
    LDA.W #!GG_Superit
    STA.W SuperMissiles
+   JSR GG_KayPortit
    JSR GG_Seuraa
    LDA.L GG_Raja
    STA.L GG_EdRaja
    RTL

; X = portin PLM. Palauttaa Y = Samuksen x portin vasemmasta reunasta ja A = etäisyys portin keskeltä.
GG_Vali:
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    ASL #4
    STA.B DP_Temp12
    LDA.W SamusXPosition
    SEC
    SBC.B DP_Temp12
    TAY
    SBC.W #8
    BPL +
    EOR.W #$FFFF
    INC
+   RTS

; Asettaa GG_Portti, GG_Etaisyys ja GG_Raja lähimmän portin mukaan ja sulkee auki olevat portit, jos niin on pyydetty.
; Portti sulkeutuu, kun sen PLM laukaistaan uudestaan. PLM:n oma esikäsky kertoo, onko portti auki ja paikallaan.
GG_KayPortit:
    LDA.W #$7FFF
    STA.L GG_Etaisyys
    LDA.W #$0000
    STA.L GG_Auki
    LDX.W #$004E
  .silmukka:
    LDA.W PLM_IDs,X
    CMP.W #PLMEntries_downwardsClosedGate
    BNE .seuraava
    JSR GG_Vali
    PHA
    CMP.L GG_Etaisyys
    BCS +
    STA.L GG_Etaisyys
    TXA
    STA.L GG_Portti
    TYA
    SEC
    SBC.W #!GG_Kosketus
    STA.L GG_Raja
+   PLY
    LDA.W PLM_PreInstructions,X
    CMP.W #PreInst_PLM_WakePLMIfTriggeredOrSamusWithin4BlockColumnBelow
    BNE +
    JSL TGP_PortinYlaosa
    BRA .seuraava
+   STA.L GG_Auki
    CMP.W #PreInstruction_PLM_WakePLMIfTriggered
    BNE .seuraava
    CPY.W #!GG_Kaukana
    BCC .seuraava
    LDA.L GG_Sulje
    STA.W PLM_Timers,X
  .seuraava:
    DEX
    DEX
    BPL .silmukka
    LDA.L TG_Huone
    CMP.W #!GG_EkaHuone
    BEQ .paluu
    LDA.L GG_Auki                               ; pyyntö on täytetty, kun kaikki ovat kiinni
    BNE .paluu
    STA.L GG_Sulje
  .paluu:
    RTS

GG_Seuraa:
    LDA.L GG_Kiinni                             ; säde avaa portin jo samalla ruudulla, joten laukaus kirjataan ensin
    BEQ +
    LDA.L GG_Kesken
    BNE +
    JSR GG_Laukaus
+   LDY.W #$0000
    LDA.L GG_Portti
    TAX
    LDA.W PLM_PreInstructions,X
    CMP.W #PreInst_PLM_WakePLMIfTriggeredOrSamusWithin4BlockColumnBelow
    BNE +
    INY
+   LDA.L GG_Kiinni
    STA.B DP_Temp14
    TYA
    STA.L GG_Kiinni
    BNE .kiinni
    LDA.L GG_Kesken
    BEQ .paluu
    LDA.W #$0000
    STA.L GG_Kesken
    LDA.B DP_Temp14                             ; portti alkoi juuri aueta
    BEQ .paluu
    JSR GG_Kohta
    BPL +
    LDA.W #$0000
+   STX.B DP_Temp12
    CMP.B DP_Temp12
    BCC +
    TXA
    DEC
+   JSL TG_Onnistui
  .paluu:
    RTS

  .kiinni:
    LDA.L GG_Raja                               ; kosketus: liikkui tällä ruudulla porttiin kiinni
    BNE +
    LDA.L GG_EdRaja
    BEQ +
    LDA.L TG_Ruudut
    STA.L GG_Osui
+   LDA.L GG_Kesken
    BEQ .paluu
    DEC
    STA.L GG_Kesken
    BNE .paluu

; Portti ei auennut
    JSR GG_Neuvo
    BEQ +
    PHA
    JSL TG_Virhe
    PLA
    JSL TG_Palaute
    RTS
+   JSR GG_Kohta
    JSL TG_Ohi
    RTS

GG_Laukaus:
    LDA.B DP_Controller1New
    AND.W ShotBinding
    BEQ .paluu
    LDA.L GG_Raja
    CMP.W #!GG_Lahella                          ; myös väärä puoli
    BCS .paluu
    STA.L GG_Matka
    LDA.L GG_Portti
    TAX
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_YBlock
    ASL #4
    STA.B DP_Temp12
    LDA.W SamusYPosition
    SEC
    SBC.B DP_Temp12
    STA.L GG_Korkeus
    CLC
    ADC.W #32
    CMP.W #112                                  ; portin ylä- tai alapuolella ei yritetä
    BCS .paluu
    LDA.L TG_Ruudut
    STA.L GG_Ampui
    LDA.B DP_Controller1Input
    STA.L GG_Tahtays
    JSR GG_OnkoVihrea
    BCC +
    LDA.W SelectedHUDItem
    CMP.W #$0002
    BEQ +
    LDA.W #GG_T_Super
    JSL TG_Palaute
    RTS
+   LDA.W #!GG_Odotus
    STA.L GG_Kesken
  .paluu:
    RTS

; Palauttaa A = kohta ikkunassa ja X = ikkunan leveys, lippu N kohdan mukaan.
GG_Kohta:
    JSR GG_OnkoVihrea
    BCC .sininen
    LDX.W #$0001
    LDA.L GG_Ampui                              ; vihreä: ruutuja kosketuksesta. Laukaus lähtee ennen Samuksen liikettä
    SEC
    SBC.L GG_Osui
    DEC
    BMI .valmis
    CMP.W #!GG_Odotus
    BCC .valmis
    LDA.L GG_Matka
    BNE +
    LDA.W #!GG_Odotus                           ; seisoo portissa kiinni: kosketuksesta on jo kauan
    BRA .valmis
+   LDA.W #-!GG_Odotus                          ; ei koskettanut lainkaan
    BRA .valmis
  .sininen:
    LDX.W #!GG_Leveys
    LDY.W #!GG_YlosAlku
    LDA.L GG_Tahtays
    AND.W AimUpBinding
    BNE +
    LDY.W #!GG_AlasAlku
+   TYA
    SEC
    SBC.L GG_Matka
  .valmis:
    CMP.W #$0000
    RTS

; Miksi oikealla hetkellä ammuttu ei avannut porttia. Palauttaa A = teksti, tai 0 ja Z, jos vika oli ajoituksessa.
GG_Neuvo:
    JSR GG_OnkoVihrea
    BCC .sininen
    LDY.W #GG_T_Vinosti
    LDA.L GG_Tahtays
    AND.W AimUpBinding
    BEQ .teksti
    LDY.W #!GG_VihreaYla
    LDX.W #!GG_VihreaAla
    BRA .korkeus
  .sininen:
    LDY.W #!GG_YlosYla
    LDX.W #!GG_YlosAla
    LDA.L GG_Tahtays
    AND.W AimUpBinding
    BNE .korkeus
    LDY.W #!GG_AlasYla
    LDX.W #!GG_AlasAla
    LDA.L GG_Tahtays
    AND.W AimDownBinding
    BNE .korkeus
    LDY.W #GG_T_Vinosti
    BRA .teksti
  .korkeus:
    STY.B DP_Temp14
    STX.B DP_Temp16
    JSR GG_Kohta                                ; ajoitus kerrotaan ensin
    BMI .ajoitus
    STX.B DP_Temp12
    CMP.B DP_Temp12
    BCS .ajoitus
    LDY.W #GG_T_Alempaa
    LDA.L GG_Korkeus
    BMI .teksti
    CMP.B DP_Temp14
    BCC .teksti
    LDY.W #GG_T_Ylempaa
    LDA.B DP_Temp16
    CMP.L GG_Korkeus
    BCC .teksti
    LDY.W #GG_T_Melkein
  .teksti:
    TYA
    RTS
  .ajoitus:
    LDA.W #$0000
    RTS

; C = 1, jos lähimmän portin nappi on vihreä. Nappi on lohko portin yläosan vasemmalla puolella, ja sen BTS kertoo värin.
!GG_VihreaNappi = $4A
GG_OnkoVihrea:
    LDA.L GG_Portti
    TAX
    LDA.W PLM_BlockIndices,X
    LSR
    DEC
    TAX
    LDA.L BTS,X
    AND.W #$00FF
    CMP.W #!GG_VihreaNappi
    RTS

GG_T_Vinosti: db "AIM AT AN ANGLE",0
GG_T_Alempaa: db "TOO HIGH, TRY LOWER",0
GG_T_Ylempaa: db "TOO LOW, TRY HIGHER",0
GG_T_Melkein: db "TOO SLOW AT THE GATE",0
GG_T_Super:   db "USE A SUPER MISSILE",0
