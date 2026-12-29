; Ennätysten tallennus. Lohkot ovat tallennuspaikkojen jälkeen vapaassa muistissa, eikä pelin tallennuksiin kosketa.
; Rikkinäinen tai puuttuva lohko tarkoittaa, ettei sen ennätyksiä ole.
;
; Lohko 1 on sama kuin versiossa, jossa oli 12 tekniikkaa, ja lohko 2 kuin versiossa, jossa oli tilaa 36:lle. Siksi vanhojen versioiden
; ennätykset säilyvät. Uudemmat tekniikat ovat lohkossa 3.
; Lohkon alussa on "TG", muodon versio, summa ja tyhjä sana.

!TGE_Lohko1 = $701400           ; tekniikat 0-11: 60 sanaa
!TGE_Lohko2 = $701480           ; tekniikat 12-35: 120 sanaa
!TGE_Lohko3 = $701580           ; tekniikat 36-111: 380 sanaa, loppuu $70187F
!TGE_Raja   = 60                ; lohkon 2 ensimmäinen huone
!TGE_Raja3  = 180               ; ja lohkon 3

org TG_NaytonLoppu

; Aliohjelmat yhdelle lohkolle: huoneet <eka> - <eka>+<maara>-1.
macro TGE_Lohko(nro, osoite, versio, eka, maara)
TGE_Lue<nro>:
    LDA.L <osoite>
    CMP.W #$4754
    BNE .tyhja
    LDA.L <osoite>+2
    CMP.W #<versio>
    BNE .tyhja
    LDX.W #((<maara>)*2)-2
-   LDA.L <osoite>+8,X
    STA.L TG_Ennatykset+((<eka>)*2),X
    DEX
    DEX
    BPL -
    JSR TGE_Summa<nro>
    CMP.L <osoite>+4
    BEQ .paluu
  .tyhja:
    LDX.W #((<maara>)*2)-2
    LDA.W #$0000
-   STA.L TG_Ennatykset+((<eka>)*2),X
    DEX
    DEX
    BPL -
  .paluu:
    RTS

TGE_Tallenna<nro>:
    LDX.W #((<maara>)*2)-2
-   LDA.L TG_Ennatykset+((<eka>)*2),X
    STA.L <osoite>+8,X
    DEX
    DEX
    BPL -
    JSR TGE_Summa<nro>
    STA.L <osoite>+4
    LDA.W #$4754
    STA.L <osoite>
    LDA.W #<versio>
    STA.L <osoite>+2
    RTS

; Järjestyksestä riippuva summa: kahden ennätyksen vaihtuminen keskenäänkin huomataan.
TGE_Summa<nro>:
    LDX.W #((<maara>)*2)-2
    LDA.W #$5A17
-   ASL
    ADC.W #$0000
    EOR.L TG_Ennatykset+((<eka>)*2),X
    DEX
    DEX
    BPL -
    RTS
endmacro

%TGE_Lohko(1, !TGE_Lohko1, 1, 0, !TGE_Raja)
%TGE_Lohko(2, !TGE_Lohko2, 2, !TGE_Raja, !TGE_Raja3-!TGE_Raja)
%TGE_Lohko(3, !TGE_Lohko3, 3, !TGE_Raja3, !TG_Huoneita-!TGE_Raja3)

TG_LueEnnatykset:
    JSR TGE_Lue1
    JSR TGE_Lue2
    JSR TGE_Lue3
    RTL

; Vain lohko, jossa huoneen ennätys on.
TG_TallennaEnnatykset:
    LDA.L TG_Huone
    CMP.W #!TGE_Raja
    BCS +
    JMP TGE_Tallenna1
+   CMP.W #!TGE_Raja3
    BCS +
    JMP TGE_Tallenna2
+   JMP TGE_Tallenna3

; Palauttaa Z = 0, kun käytössä on jotain, minkä kanssa ennätystä ei saa.
TG_OnkoApuja:
    LDA.L TG_OmatVarusteet
    ORA.L TG_Hidastus
    ORA.L TG_Malli
    ORA.L Dev_TGLoput
    RTS

; A = aika. Palauttaa C = 1, kun se on uusi ennätys.
TG_TarkistaAika:
    PHA
    LDA.L TG_EiEnnatysta
    ORA.L TG_Malli                              ; malli voi käydä kesken lopputason suorituksen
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
    JSL Haamu_Tallenna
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
