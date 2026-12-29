; Napit, hidastus ja mallisuoritus.
;
; Nauhassa on pelin oletusasetusten napit. Ne vaihdetaan toistettaessa pelaajan omiin, joten pelaajan asetuksiin ei kosketa.

!TG_MalliAlkuviive   = 40        ; ruutuja ennen ensimmäistä nauhan riviä
!TG_MalliLoppuviive  = 90        ; ja lopusta huoneen alkuun
!TG_MalliSiemen      = $1234     ; satunnaisluku mallin alussa: pomot ja viholliset liikkuvat aina samoin, koska nauha on sokea

org MainGameLoop_loop+$03                       ; $82894B: JSL HDMAObjectHandler_HandleMusicQueue
    JSL TG_Silmukka

org GameState_F_Paused_MapAndItemScreens+$06    ; $8290EE: JSL UpdateHeldInput
    JSL TG_TaukoNapit

org TG_PohjanLoppu

; Joka ruudun alussa ennen pelin omaa ruutua. Tämä on myös taistelujen ruuduissa, joten muissa tiloissa ei tehdä mitään muuta.
; Napit syötetään jo tässä, koska X-Ray lukee ohjaimen HDMA-objektista.
TG_Silmukka:
    LDA.L TG_Tila
    BNE .harjoitus
  .paluu:
    JML HDMAObjectHandler_HandleMusicQueue      ; korvattu käsky
  .harjoitus:
    LDA.W GameState
    CMP.W #$0007                                ; kuva kirkastuu, mutta Samus tottelee jo: pelaajan napit siirtäisivät hänet
    BEQ .ruutu                                  ; pois mallin alkupaikasta
    CMP.W #$000C                                ; tauko alkaa tai päättyy: peli kulkee vielä kuvan himmetessä ja kirkastuessa
    BEQ .himmenee
    CMP.W #$0012
    BEQ .himmenee
    CMP.W #$001B                                ; automaattinen varatankki: R-Mode/G-Mode-nauha ohjaa X-Rayta täytön aikana
    BEQ .himmenee
    CMP.W #$0008
    BNE .muuTila
    LDA.L TG_Hidastus                           ; joka toinen ruutu jää väliin. Sillä painettu nappi siirtyy seuraavalle
    BEQ .ruutu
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
    BRA .ruutu
  .muuTila:
    CMP.W #$000D                                ; mallin oma tauko latautuu: nauha seisoo, mutta pelaajan nappi lopettaa mallin
    BCC .paluu
    CMP.W #$000F                                ; tauolla napit lukee TG_TaukoNapit
    BEQ .paluu
    CMP.W #$0012
    BCS .paluu
    LDA.B DP_Controller1New
    BEQ .paluu
  .himmenee:                                    ; vain käynnissä oleva nauha jatkuu, uutta ei aloiteta
    LDA.L TG_Siirto
    ORA.L TG_MalliPyynto
    BNE .paluu
    LDA.L TG_Malli
    CMP.W #$0002
    BNE .paluu
    JSR TG_LueNauha
    BRA .paluu
  .ruutu:
    LDA.L TG_Uusi
    BEQ +
    JSR TG_AlustaHuone
+   LDA.L TG_Siirto
    ORA.L TG_MalliPyynto                        ; Start avaisi tauon uudestaan ennen mallia, eikä se enää sulkeutuisi
    BNE .siirtyy
    JSR TG_LueNauha
    JML HDMAObjectHandler_HandleMusicQueue
  .siirtyy:
    STZ.B DP_Controller1Input
    STZ.B DP_Controller1New
    STZ.B DP_FakeController1New
    JML HDMAObjectHandler_HandleMusicQueue

TG_TaukoNapit:
    PHA
    LDA.L TG_Tila
    BEQ +
    JSR TG_LueNauha
    LDA.L TG_MalliPyynto                        ; X tauolla: peli sulkee tauon, kun Startia pidetään pohjassa
    ORA.L TG_Siirto                             ; tai pelaaja lopetti tauolla käyvän mallin
    BEQ +
    LDA.W #$1000
    STA.B DP_Controller1Input
    STZ.B DP_Controller1New
    STZ.W Input_TimedHeldInput                  ; kelpaa uudeksi painallukseksi, vaikka edellinenkin tauko suljettiin Startilla
+   PLA
    JML UpdateHeldInput                         ; korvattu käsky

TG_AlustaMalli:
    LDA.L TG_Malli
    BNE .malli
    LDA.L TG_MalliArpa
    BEQ .paluu
    STA.W RandomNumberSeed                      ; pelaajan yritys mallin jälkeen on taas satunnainen
    LDA.W #$0000
    STA.L TG_MalliArpa
  .paluu:
    RTL
  .malli:
    LDA.W #$0002
    STA.L TG_Malli
    LDA.L TG_MalliArpa
    BNE +
    LDA.W RandomNumberSeed
    STA.L TG_MalliArpa
+   LDA.W #!TG_MalliSiemen
    STA.W RandomNumberSeed
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Nauha,X
    STA.L TG_MalliOsoite
    LDA.L !TG_TiedotPankki+!TGT_Nauha+1,X
    STA.L TG_MalliOsoite+1
    LDA.W #$0000
    STA.L TG_MalliKesto
    STA.L TG_MalliNapit
    LDA.W #!TG_MalliAlkuviive
    STA.L TG_MalliViive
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
    LDX.W #$0000
    JSL TG_Uudestaan
    LDA.W #$0000
    BRA .aseta
+   LDA.L TG_Malli
    CMP.W #$0003                                ; loppunut: TG_MalliRuutu laskee viiveen
    BEQ .ohjattu
    LDA.L TG_MalliViive
    BEQ .nauha
    DEC
    STA.L TG_MalliViive
    BNE .ohjattu
    LDA.W #!TG_MalliSiemen                      ; huoneen alun kesto vaihtelee ruudun tai kaksi
    STA.W RandomNumberSeed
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
    LDX.W #$0000
    JSL TG_Uudestaan
  .paluu:
    RTL

TG_MallinLoppu:
