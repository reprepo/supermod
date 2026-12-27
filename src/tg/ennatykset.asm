; Ennätysten tallennus. Lohko on tallennuspaikkojen jälkeen vapaassa muistissa, eikä pelin tallennuksiin kosketa.
; Rikkinäinen tai puuttuva lohko tarkoittaa, ettei ennätyksiä ole.

!TGE_SRAM     = $701400
!TGE_Tunniste = !TGE_SRAM       ; "TG" ja muodon versio
!TGE_Versio   = !TGE_SRAM+2
!TGE_Summa    = !TGE_SRAM+4
!TGE_Data     = !TGE_SRAM+8     ; 60 sanaa kuten TG_Ennatykset

org TG_NaytonLoppu

TG_LueEnnatykset:
    LDA.L !TGE_Tunniste
    CMP.W #$4754
    BNE .tyhja
    LDA.L !TGE_Versio
    CMP.W #$0001
    BNE .tyhja
    LDX.W #(!TG_Huoneita*2)-2
-   LDA.L !TGE_Data,X
    STA.L TG_Ennatykset,X
    DEX
    DEX
    BPL -
    JSR TG_LaskeSumma
    CMP.L !TGE_Summa
    BNE .tyhja
    RTL
  .tyhja:
    LDX.W #(!TG_Huoneita*2)-2
    LDA.W #$0000
-   STA.L TG_Ennatykset,X
    DEX
    DEX
    BPL -
    RTL

TG_TallennaEnnatykset:
    LDX.W #(!TG_Huoneita*2)-2
-   LDA.L TG_Ennatykset,X
    STA.L !TGE_Data,X
    DEX
    DEX
    BPL -
    JSR TG_LaskeSumma
    STA.L !TGE_Summa
    LDA.W #$4754
    STA.L !TGE_Tunniste
    LDA.W #$0001
    STA.L !TGE_Versio
    RTS

; Järjestyksestä riippuva summa: kahden ennätyksen vaihtuminen keskenäänkin huomataan.
TG_LaskeSumma:
    LDX.W #(!TG_Huoneita*2)-2
    LDA.W #$5A17
-   ASL
    ADC.W #$0000
    EOR.L TG_Ennatykset,X
    DEX
    DEX
    BPL -
    RTS

; Palauttaa Z = 0, kun käytössä on jotain, minkä kanssa ennätystä ei saa.
TG_OnkoApuja:
    LDA.L TG_OmatVarusteet
    ORA.L TG_Hidastus
    ORA.L TG_Malli
    RTS

; A = aika. Palauttaa C = 1, kun se on uusi ennätys.
TG_TarkistaAika:
    PHA
    LDA.L TG_EiEnnatysta
    BNE .ei
    LDA.L TG_Huone
    ASL
    TAX
    LDA.L TG_Ennatykset,X
    BEQ .uusi
    CMP 1,S
    BCC .ei
    BEQ .ei
  .uusi:
    PLA
    STA.L TG_Ennatykset,X
    JSR TG_TallennaEnnatykset
    SEC
    RTL
  .ei:
    PLA
    CLC
    RTL

; A = putken pituus tasolla 1.
TG_TarkistaPutki:
    PHA
    LDA.L TG_Huone
    ASL
    TAX
    PLA
    CMP.L TG_Ennatykset,X
    BEQ .paluu
    BCC .paluu
    STA.L TG_Ennatykset,X
    JSR TG_TallennaEnnatykset
  .paluu:
    RTL

TG_EnnatystenLoppu:
