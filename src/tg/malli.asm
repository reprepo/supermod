; Napit, hidastus ja mallisuoritus.
;
; Nauhassa on pelin oletusasetusten napit. Ne vaihdetaan toistettaessa pelaajan omiin, joten pelaajan asetuksiin ei kosketa.

!TG_MalliAlkuviive   = 40        ; ruutuja ennen ensimmäistä nauhan riviä
!TG_MalliLoppuviive  = 90        ; ja lopusta huoneen alkuun

org MainGameLoop_loop+$03                       ; $82894B: JSL HDMAObjectHandler_HandleMusicQueue
    JSL TG_Silmukka

org GameState_8_MainGameplay+$03                ; $828B47: JSL Determine_Which_Enemies_to_Process
    JSL TG_EnnenRuutua

org GameState_F_Paused_MapAndItemScreens+$06    ; $8290EE: JSL UpdateHeldInput
    JSL TG_TaukoNapit

org TG_PohjanLoppu

; Hidastus: joka toinen ruutu jää väliin. Väliin jääneellä ruudulla painettu nappi siirtyy seuraavalle.
; Mallin napit syötetään jo tässä, koska X-Ray lukee ohjaimen HDMA-objektista ennen pelin omaa ruutua.
TG_Silmukka:
    LDA.L TG_Tila
    BEQ .paluu
    LDA.W GameState
    CMP.W #$0007                                ; kuva kirkastuu, mutta Samus tottelee jo: pelaajan napit siirtäisivät hänet
    BEQ .nauha                                  ; pois mallin alkupaikasta
    CMP.W #$0008
    BNE .paluu
    LDA.L TG_Hidastus
    BEQ .nauha
    LDA.B DP_Controller1New
    PHA
    JSL WaitForNMI
    PLA
    TSB.B DP_Controller1New
    TSB.B DP_Controller1Input
    DEC.W NMI_FrameCounter                      ; vilkkuvat kuvat vaihtuvat pelin eivätkä ruudun tahdissa
    SEP #$20
    DEC.W NMI_8bitFrameCounter
    REP #$20
  .nauha:
    LDA.L TG_Uusi
    ORA.L TG_Siirto
    BNE .paluu
    JSR TG_LueNauha
  .paluu:
    JML HDMAObjectHandler_HandleMusicQueue      ; korvattu käsky

TG_EnnenRuutua:
    LDA.L TG_Tila
    BEQ .paluu
    LDA.L TG_Uusi
    BEQ +
    JSR TG_AlustaHuone
    JSR TG_LueNauha                             ; huoneen ensimmäisellä ruudulla silmukka ei vielä lukenut sitä
+   LDA.L TG_Siirto
    BEQ .paluu
    STZ.B DP_Controller1Input
    STZ.B DP_Controller1New
    STZ.B DP_FakeController1New
  .paluu:
    JML Determine_Which_Enemies_to_Process      ; korvattu käsky

TG_TaukoNapit:
    PHA
    LDA.L TG_Tila
    BEQ +
    JSR TG_LueNauha
    LDA.L TG_MalliPyynto                        ; X tauolla: peli sulkee tauon, kun Startia pidetään pohjassa
    BEQ +
    LDA.W #$1000
    STA.B DP_Controller1Input
    STZ.B DP_Controller1New
+   PLA
    JML UpdateHeldInput                         ; korvattu käsky

TG_AlustaMalli:
    LDA.L TG_Malli
    BEQ .paluu
    LDA.W #$0002
    STA.L TG_Malli
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L $B80000+!TGT_Nauha,X
    STA.L TG_MalliOsoite
    LDA.L $B80000+!TGT_Nauha+1,X
    STA.L TG_MalliOsoite+1
    LDA.W #$0000
    STA.L TG_MalliKesto
    STA.L TG_MalliNapit
    LDA.W #!TG_MalliAlkuviive
    STA.L TG_MalliViive
  .paluu:
    RTL

; Korvaa napit mallin napeilla. Pelaajan painallus lopettaa mallin.
TG_LueNauha:
    LDA.L TG_Malli
    BNE .malli
    LDA.B DP_Controller1Input
    STA.L TG_Napit
    RTS
  .malli:
    LDA.B DP_Controller1New
    BEQ +
    LDA.W #$0000
    STA.L TG_Napit
    LDA.L TG_Huone
    LDX.W #$0000
    JSL TG_Siirry
    LDA.W #$0000
    BRA .aseta
+   LDA.L TG_Malli
    CMP.W #$0003                                ; loppunut: TG_MalliRuutu laskee viiveen
    BEQ .ohjattu
    LDA.L TG_MalliViive
    BEQ .nauha
    DEC
    STA.L TG_MalliViive
    BRA .ohjattu
  .nauha:
    LDA.L TG_MalliOhjaus
    BNE .ohjattu
    LDA.L TG_MalliKesto
    BNE .jatkuu
    LDA.L TG_MalliOsoite
    STA.B DP_Temp12
    LDA.L TG_MalliOsoite+1
    STA.B DP_Temp13
    LDY.W #$0002
    LDA.B [DP_Temp12],Y
    AND.W #$00FF
    BNE .uusiRivi
    STA.L TG_MalliNapit
    LDA.W #$0003                                ; nauha loppui
    STA.L TG_Malli
    BRA .ohjattu
  .uusiRivi:
    STA.L TG_MalliKesto
    LDA.B [DP_Temp12]
    STA.L TG_MalliNapit
    LDA.L TG_MalliOsoite
    CLC
    ADC.W #$0003
    STA.L TG_MalliOsoite
  .jatkuu:
    LDA.L TG_MalliKesto
    DEC
    STA.L TG_MalliKesto
  .ohjattu:
    LDA.L TG_MalliNapit
    LDX.W GameState                             ; tauolla napit ovat kiinteät
    CPX.W #$000F
    BEQ .aseta
    JSR TG_OmiksiNapeiksi
; A = napit
  .aseta:
    PHA
    LDA.L TG_Napit
    EOR.W #$FFFF
    AND 1,S
    STA.B DP_Controller1New
    STA.B DP_FakeController1New
    PLA
    STA.B DP_Controller1Input
    STA.L TG_Napit
    RTS

; A = napit oletusasetuksin -> samat toiminnot pelaajan asetuksin. Suunnat ja Start pysyvät.
TG_OmiksiNapeiksi:
    STA.B DP_Temp12
    AND.W #$1F00
    STA.B DP_Temp14
    LDX.W #(7*2)-2
-   LDA.L TG_OletusNapit,X
    AND.B DP_Temp12
    BEQ +
    LDA.W ShotBinding,X
    TSB.B DP_Temp14
+   DEX
    DEX
    BPL -
    LDA.B DP_Temp14
    RTS

; Samassa järjestyksessä kuin ShotBinding: ampuminen, hyppy, juoksu, peruutus, valinta, tähtäys alas ja ylös.
TG_OletusNapit:
    dw $0040,$0080,$8000,$4000,$2000,$0020,$0010

; Malli on maalissa tai nauha loppui: huone alkaa alusta pelaajalle.
TG_MalliRuutu:
    LDA.L TG_Malli
    CMP.W #$0003
    BNE .paluu
    LDA.L TG_MalliViive
    INC
    STA.L TG_MalliViive
    CMP.W #!TG_MalliLoppuviive
    BCC .paluu
    LDA.L TG_Huone
    LDX.W #$0000
    JSL TG_Siirry
  .paluu:
    RTL

TG_MallinLoppu:
