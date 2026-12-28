; tila 1280
; Mochtroid clip: Mochtroid tarttuu kyykyssä olevaan Samukseen 3 laatan käytävässä (48 px) ja jäädytetään 4 jääsädelaukauksella.
; Sen yläreuna on silloin 20 px katon alla (tasan ainoa toimiva rako). Kulmanapilla tähdätystä kyykystä hypätään (ei +10 px
; neutraalin kyykyn nostoa) ja painetaan alas 1-3 ruudun kuluttua hypyn ollessa pohjassa >= 7 ruutua: Samus laskeutuu kyykyssä
; Mochtroidin päälle. Ylös-painallus (tai eteen kävely) nostaa pään katon sisään, ja >= 10 ruudun hyppy vie katon läpi.
;
; Pelin oma bugi ($A3:A93C): SetMochtroidInstList ei aseta Enemy_instListia uudelleen, kun vihollinen palautetaan, jos
; Mochtroid_movingForwardXSpeed ($7E:7802) on jo sama. MC_Yritys alustaa molemmat jokaisen yrityksen alussa.

!MC_Katto12  = 10*16            ; tasojen 1-2 katon alapinta
!MC_Katto3A  = 26*16            ; tason 3 alemman katon alapinta
!MC_Katto3B  = 22*16            ; tason 3 ylemmän katon alapinta
!MC_Huti     = 45               ; ruutuja, jotka väärällä korkeudella jäätynyt pysyy paikallaan
!MC_Poissa   = $0500            ; Enemy_properties: näkymätön, eikä siihen voi osua

MC_Jaassa    = !TG_TekniikanMuisti+0    ; bit 0 = slotti 0 oli jäässä, bit 1 = slotti 1
MC_Kuollut   = !TG_TekniikanMuisti+2    ; bit 0/1 = kuolema ilmoitettu
MC_Lattialla = !TG_TekniikanMuisti+4    ; 1 = Samus oli lattialla jäätyneen Mochtroidin kohdalla
MC_Paalla    = !TG_TekniikanMuisti+6    ; 1 = Samus oli jäätyneen Mochtroidin päällä
MC_Asento    = !TG_TekniikanMuisti+8    ; Pose edellisellä ruudulla
MC_Sade      = !TG_TekniikanMuisti+10   ; SamusYRadius edellisellä ruudulla
MC_Hyppy     = !TG_TekniikanMuisti+12   ; 0 = ei hyppyä lattialla, 1.. = ruutuja hypyn alusta
MC_AlasOsui  = !TG_TekniikanMuisti+14   ; 1 = alas painettu tämän hypyn aikana
MC_Klippi    = !TG_TekniikanMuisti+16   ; 0 = ei, muuten katon yläpinta (Y), jonka läpi hypätään
MC_Katto     = !TG_TekniikanMuisti+18   ; aktiivisen kerroksen katon alapinta
MC_Slotti    = !TG_TekniikanMuisti+20   ; aktiivisen Mochtroidin indeksi (0 tai $40)

TG_mochtroidclip:
    %TG_Tekniikka(!Morph, !Ice, 0, 0, 0, MC_Ruutu, MC_Yritys)
    dw .o1, .o2, .o3
  .o1: db "CROUCH, HOLD ",!N_TahtaaYlos," AND FREEZE",!N_Rivi,"JUMP, THEN QUICKLY PRESS ",!N_Alas,!N_Rivi,"STAND UP AND JUMP",0
  .o2: db "AIM IN CROUCH, FREEZE IT",!N_Rivi,"JUMP, TAP ",!N_Alas," TO LAND ON IT",!N_Rivi,"STAND UP AND JUMP THROUGH",0
  .o3: db "TWO CEILINGS IN A ROW",!N_Rivi,"FREEZE EACH MOCHTROID",!N_Rivi,"AND CLIP THROUGH BOTH",0

MC_T_Tahtaa:  db "AIM WITH ",!N_TahtaaYlos," IN CROUCH",0
MC_T_Alas:    db "PRESS ",!N_Alas," AFTER JUMP",0
MC_T_Pohjaan: db "HOLD JUMP LONGER",0
MC_T_Nouse:   db "STAND UP FIRST",0
MC_T_Korkea:  db "FREEZE WHILE CROUCHED",0
MC_T_Matala:  db "TOO LOW",0
MC_T_Tapoit:  db "TOO MANY SHOTS",0
MC_T_Lapi:    db "THROUGH THE CEILING",0

MC_Yritys:
    LDA.W #$0000
    LDX.W #20
-   STA.L MC_Jaassa,X
    DEX
    DEX
    BPL -
    ; Korjaa pelin Mochtroid-palautusbugi molemmille sloteille
    LDX.W #$0000
  .korjaa:
    LDA.W Enemy_ID,X
    CMP.W #EnemyHeaders_Mochtroid
    BNE .seuraava
    LDA.W #InstList_Mochtroid_NotTouchingSamus
    STA.W Enemy_instList,X
    STA.L Mochtroid_movingForwardXSpeed,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
    STZ.W Enemy_loopCounter,X
    LDA.W #$0000
    STA.L Mochtroid_damageTimer,X
  .seuraava:
    TXA
    CLC
    ADC.W #$0040
    TAX
    CMP.W #$0080
    BCC .korjaa
    RTL

MC_Ruutu:
    LDA.L TG_Paluulla
    BEQ .peli
    LDX.W #$0000
  .piilota:
    LDA.W Enemy_ID,X
    CMP.W #EnemyHeaders_Mochtroid
    BNE +
    LDA.W #!MC_Poissa
    STA.W Enemy_properties,X
+   TXA
    CLC
    ADC.W #$0040
    TAX
    CMP.W #$0080
    BCC .piilota
    RTL

  .peli:
    ; Valitse aktiivinen kerros (tasolla 3 kaksi kerrosta)
    JSL TG_TasoX
    CPX.W #2*2
    BNE .taso12
    LDA.W SamusYPosition
    CMP.W #!MC_Katto3A-16
    BCC .kerros2
    LDA.W #!MC_Katto3A
    LDX.W #$0000
    BRA .tallennaKerros
  .kerros2:
    LDA.W #!MC_Katto3B
    LDX.W #$0040
    BRA .tallennaKerros
  .taso12:
    LDA.W #!MC_Katto12
    LDX.W #$0000
  .tallennaKerros:
    STA.L MC_Katto
    TXA
    STA.L MC_Slotti

    JSR MC_TarkistaVihollinen
    JSR MC_SeuraaKlippi
    JSR MC_SeuraaHyppy
    JSR MC_PaivitaTila
    RTL

; Tarkista aktiivisen Mochtroidin jäätymiskorkeus ja mahdollinen tappaminen
MC_TarkistaVihollinen:
    LDA.L MC_Slotti
    TAX
    LDY.W #$0001
    BEQ +
    INY                                         ; Y = 1 (slotti 0) tai 2 (slotti $40)
+   LDA.W Enemy_ID,X
    CMP.W #EnemyHeaders_Mochtroid
    BNE .kuoli
    ; Kuoliko Mochtroid?
    LDA.W Enemy_health,X
    BEQ .kuoli
    LDA.W Enemy_properties,X
    BIT.W #$0200
    BNE .kuoli
    ; Tarkista jäätyminen
    LDA.W Enemy_freezeTimer,X
    BEQ .eiJaassa
    TYA
    AND.L MC_Jaassa
    BNE .rts
    TYA
    ORA.L MC_Jaassa
    STA.L MC_Jaassa
    ; Oikea Y on MC_Katto + 32 (rako 20 px)
    LDA.L MC_Katto
    CLC
    ADC.W #32
    CMP.W Enemy_YPosition,X
    BEQ .rts
    ; Väärä korkeus: sulaa nopeasti ja kerro syy
    LDA.W #!MC_Huti
    STA.W Enemy_freezeTimer,X
    LDA.L MC_Katto
    CLC
    ADC.W #32
    CMP.W Enemy_YPosition,X
    BCS .liianKorkea
    LDA.W #MC_T_Matala
    BRA .virhe
  .liianKorkea:
    LDA.W #MC_T_Korkea
  .virhe:
    JSL TG_VirheTeksti
  .rts:
    RTS
  .eiJaassa:
    TYA
    EOR.W #$FFFF
    AND.L MC_Jaassa
    STA.L MC_Jaassa
    RTS
  .kuoli:
    TYA
    AND.L MC_Kuollut
    BNE .rts
    TYA
    ORA.L MC_Kuollut
    STA.L MC_Kuollut
    LDA.W #MC_T_Tapoit
    JSL TG_VirheTeksti
    RTS

; Seuraa loppuhyppyä jäätyneen Mochtroidin päältä katon läpi
MC_SeuraaKlippi:
    LDA.L MC_Klippi
    BNE .kesken
    LDA.L MC_Paalla
    BEQ .rts
    ; Painoiko hyppyä vielä kyykyssä Mochtroidin päällä?
    LDA.W SamusYRadius
    CMP.W #16
    BNE .seisten
    LDA.B DP_Controller1New
    BIT.W JumpBinding
    BEQ .rts
    LDA.W #MC_T_Nouse
    JSL TG_VirheTeksti
    RTS
  .seisten:
    LDA.W SamusYDirection
    CMP.W #$0001
    BNE .rts
    ; Aloita klipin seuranta: talleta tämän katon yläpinta (MC_Katto - 16)
    LDA.L MC_Katto
    SEC
    SBC.W #16
    STA.L MC_Klippi
  .kesken:
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    DEC                                         ; <= MC_Klippi -> < MC_Klippi+1
    CMP.L MC_Klippi
    BCS .eiViela
    LDA.W #$0000
    STA.L MC_Klippi
    JSL TG_Suoritus
    LDA.W #MC_T_Lapi
    JSL TG_Palaute
    RTS
  .eiViela:
    LDA.W SamusYDirection
    CMP.W #$0001
    BEQ .rts
    LDA.W #$0000
    STA.L MC_Klippi
    LDA.W #MC_T_Pohjaan
    JSL TG_VirheTeksti
  .rts:
    RTS

; Seuraa hyppyä lattialla jäätyneen Mochtroidin kohdalta ja alas-painalluksen ikkunaa (1-3 ruutua)
MC_SeuraaHyppy:
    LDA.L MC_Hyppy
    BNE .ilmassa
    LDA.L MC_Lattialla
    BEQ .rts0
    ; Painoiko alas ja hypyn samalla ruudulla (meni palloksi)?
    LDA.W SamusYRadius
    CMP.W #7
    BNE .eiPallo
    LDA.B DP_Controller1New
    BIT.W JumpBinding
    BEQ .rts0
    LDA.W #$FFFF                                ; -1 = EARLY
    LDX.W #$0003
    JSL TG_Ohi
    RTS
  .eiPallo:
    LDA.W SamusYDirection
    CMP.W #$0001
    BNE .rts0
    ; Hyppy alkoi lattialla jäätyneen Mochtroidin kohdalla: neutraali kyykky ($27/$28) nostaa +10 px eikä toimi
    LDA.L MC_Asento
    SEC
    SBC.W #$0027
    CMP.W #$0002
    BCS .tahtasi
    LDA.W #MC_T_Tahtaa
    JSL TG_VirheTeksti
    RTS
  .tahtasi:
    LDA.W #$0001
    STA.L MC_Hyppy
    LDA.W #$0000
    STA.L MC_AlasOsui
  .rts0:
    RTS

  .ilmassa:
    ; Tarkista uusi alas-painallus (ikkuna: MC_Hyppy = 1, 2, 3 -> A = 0, 1, 2; leveys = 3)
    LDA.L MC_AlasOsui
    BNE .tarkistaLasku
    LDA.B DP_Controller1New
    BIT.W #$0400
    BEQ .tarkistaLasku
    LDA.L MC_Hyppy
    DEC
    LDX.W #$0003
    CMP.W #$0003
    BCS .myohassa
    LDA.W #$0001
    STA.L MC_AlasOsui
    LDA.L MC_Hyppy
    DEC
    JSL TG_Ajoitus
    BRA .tarkistaLasku
  .myohassa:
    PHA
    LDA.W #$0002
    STA.L MC_AlasOsui
    PLA
    JSL TG_Ohi
    BRA .tarkistaLasku

  .tarkistaLasku:
    JSR MC_OnkoPaalla
    BNE .paallaLasku
    LDA.W SamusYDirection
    BEQ .laskeutui
    LDA.L MC_Hyppy
    CMP.W #30
    BCS .rts
    INC
    STA.L MC_Hyppy
    RTS

  .paallaLasku:
    LDA.W #$0000
    STA.L MC_Hyppy
    RTS

  .laskeutui:
    LDA.W #$0000
    STA.L MC_Hyppy
    ; Jos pääsi Mochtroidin päälle, ei virhettä!
    JSR MC_OnkoPaalla
    BNE .rts
    ; Jos ajoitus oli jo kerrottu (esim. myöhässä tai osui mutta hyppy lyhyt)
    LDA.L MC_AlasOsui
    BEQ .eiPainanut
    CMP.W #$0002
    BEQ .rts
    ; Jos alas osui ikkunaan mutta ei päässyt päälle -> hyppy liian lyhyt
    LDA.W #MC_T_Pohjaan
    JSL TG_VirheTeksti
    RTS
  .eiPainanut:
    LDA.W #MC_T_Alas
    JSL TG_VirheTeksti
  .rts:
    RTS

; Palauttaa A = 1 (Z=0), jos Samus on aktiivisen jäätyneen Mochtroidin päällä
MC_OnkoPaalla:
    LDA.L MC_Slotti
    TAX
    LDA.W Enemy_freezeTimer,X
    BEQ .ei
    LDA.W SamusYDirection
    CMP.W #$0001
    BEQ .ei
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CLC
    ADC.W #12
    CMP.W Enemy_YPosition,X
    BNE .ei
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    CLC
    ADC.W #18
    CMP.W #36
    BCS .ei
    LDA.W #$0001
    RTS
  .ei:
    LDA.W #$0000
    RTS

; Päivitä seuraavaa ruutua varten: MC_Paalla, MC_Lattialla, MC_Asento, MC_Sade
MC_PaivitaTila:
    JSR MC_OnkoPaalla
    STA.L MC_Paalla
    ; Onko lattialla jäätyneen, oikealla korkeudella olevan Mochtroidin kohdalla?
    LDA.W #$0000
    STA.L MC_Lattialla
    LDA.L MC_Slotti
    TAX
    LDA.W Enemy_freezeTimer,X
    BEQ .loppu
    LDA.L MC_Katto
    CLC
    ADC.W #32
    CMP.W Enemy_YPosition,X
    BNE .loppu
    LDA.W SamusYDirection
    BNE .loppu
    ; Jalat lattialla: SamusY + SamusYRadius == MC_Katto + 48
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    SEC
    SBC.L MC_Katto
    CMP.W #48
    BNE .loppu
    ; X lähellä Mochtroidia
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    CLC
    ADC.W #14
    CMP.W #28
    BCS .loppu
    LDA.W #$0001
    STA.L MC_Lattialla
  .loppu:
    LDA.W Pose
    STA.L MC_Asento
    LDA.W SamusYRadius
    STA.L MC_Sade
    RTS
