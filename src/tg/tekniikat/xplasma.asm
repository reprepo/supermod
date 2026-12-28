; tila 1152
; X-Plasma (microwave): Plasma lävistää vihollisen, mutta osuman jälkeen vihollinen on 16 ruutua suojassa, ja säde ehtii lentää ohi.
; X-Ray pysäyttää säteen ja vihollisen, mutta suoja-aika kuluu silti. Kun X-Ray loppuu, sama säde osuu heti uudestaan. Osumia tulee
; siis yksi jokaisesta X-Rayn painalluksesta, kunnes säde on ohi. Aika X-Rayn aikana ei anna osumia.
;
; Vihollinen paranee, kun laukaus on poissa, joten se on kaadettava yhdellä laukauksella. Ilman X-Rayta osumia tulee yksi.

!XP_Vahinko   = 150             ; lataamaton Plasma
!XP_Kestava   = 9000            ; vapaan tason vihollinen ei kuole
!XP_Vihollisia = 2              ; enintään huoneessa
!XP_Valittu   = 5               ; X-Rayn numero HUDissa
!XP_Hyppy     = 32              ; säde ei ehdi näin pitkälle yhdessä ruudussa

XP_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
XP_Laukaus   = !TG_TekniikanMuisti+2     ; 1 = laukaus lentää, 2 = toinen ammuttiin ennen kuin ensimmäinen katosi: ei kelpaa
XP_Xray      = !TG_TekniikanMuisti+4     ; 1 = X-Ray oli päällä laukauksen aikana
XP_Elossa    = !TG_TekniikanMuisti+6     ; elossa olevat viholliset, kun laukaus lähti
XP_EdX       = !TG_TekniikanMuisti+8     ; säteen paikka edellisellä ruudulla
XP_EdY       = !TG_TekniikanMuisti+10
XP_Vahinko   = !TG_TekniikanMuisti+12    ; suurin raakavahinko (erottaa <150 osuman ohi menneestä)

TG_xplasma:
    %TG_Tekniikka(!Morph|!XRay, !Plasma, 0, 0, 0, XP_Ruutu, XP_Yritys)
    dw .o1, .o2, .o3
  .o1: db "SELECT X-RAY AND SHOOT",!N_Rivi,"TAP ",!N_Juoksu," AS THE SHOT HITS",!N_Rivi,"EACH TAP ADDS A HIT",0
  .o2: db "TAP X-RAY WITH ",!N_Juoksu,!N_Rivi,"KILL IT WITH ONE SHOT",!N_Rivi,"IT TAKES THREE HITS",0
  .o3: db "ONE SHOT FOR EACH",!N_Rivi,"THE FIRST TAKES FOUR HITS",!N_Rivi,"THE SECOND MOVES ABOVE",0

; Vihollisten kunto tasoittain, 0 = ei vihollista
XP_Kunnot:
    dw !XP_Kestava, 0
    dw 3*!XP_Vahinko, 0
    dw 4*!XP_Vahinko, 3*!XP_Vahinko

XP_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L XP_Laukaus
    INC
    STA.L XP_Kaynnissa
    JSL TG_PoistaSateet                         ; ennen viivaa ammuttu ei kelpaa
    LDA.W #$FFFF                                ; runko palautti viholliset juuri
    JSR XP_ParannaSisa
    JSR XP_Laske
    STA.L XP_Elossa
    RTL

XP_Alku:                                        ; ennen lähtöviivaa kukaan ei kuole
    LDA.W #$FFFF
; A = $FFFF: kaikki viholliset täyteen kuntoon, 0 = vain elossa olevat. Loppuu käskyyn RTL.
XP_Paranna:
    JSR XP_ParannaSisa
    RTL

XP_ParannaSisa:
    STA.B DP_Temp12
    JSR XP_Taso
-   LDA.W $0000,Y
    BEQ +
    LDA.W Enemy_health,X
    ORA.B DP_Temp12
    BEQ +
    LDA.W $0000,Y
    STA.W Enemy_health,X
+   JSR XP_Seuraava
    BCC -
    RTS

; Y = tason ensimmäisen vihollisen kunto taulukossa, X = vihollinen
XP_Taso:
    JSL TG_TasoX
    TXA
    ASL
    CLC
    ADC.W #XP_Kunnot
    TAY
    LDX.W #$0000
    RTS

XP_Seuraava:                                    ; C = 1, kun viholliset loppuivat
    INY
    INY
    TXA
    CLC
    ADC.W #$0040
    TAX
    CMP.W #!XP_Vihollisia*$40
    RTS

; Palauttaa A = elossa olevia vihollisia ja DP_Temp14 = eniten osumia saaneen osumat
XP_Laske:
    STZ.B DP_Temp12
    STZ.B DP_Temp14
    JSR XP_Taso
-   LDA.W $0000,Y
    BEQ .seuraava
    LDA.W Enemy_health,X
    BEQ .seuraava
    INC.B DP_Temp12
    LDA.W $0000,Y
    SEC
    SBC.W Enemy_health,X
    CMP.B DP_Temp14
    BCC .seuraava
    STA.B DP_Temp14
  .seuraava:
    JSR XP_Seuraava
    BCC -
    LDA.B DP_Temp14                             ; vahinko talteen ennen jakoa, ja sitten osumiksi
    STA.L XP_Vahinko
    LDX.W #$0000
-   SEC
    SBC.W #!XP_Vahinko
    BCC +
    INX
    BRA -
+   STX.B DP_Temp14
    LDA.B DP_Temp12
    RTS

XP_Ruutu:
    LDA.W TimeIsFrozenFlag
    BEQ +
    JSL XR_Himmenna
    LDA.W #$0001
    STA.L XP_Xray
+   LDA.L XP_Kaynnissa
    BNE +
    JMP XP_Alku
+   LDX.W #$0008                                ; laukauksia ilmassa
    LDY.W #$0000
-   LDA.W SamusProjectile_Types,X
    BEQ +
    STX.B DP_Temp16
    INY
+   DEX
    DEX
    BPL -
    PHY
    JSR XP_Laske
    PLY
    CMP.L XP_Elossa
    BCS +
    JMP .kuoli
+   CPY.W #$0000
    BNE +
    JMP .poissa
+   JSR XP_Hyppasi
    LDA.L XP_Laukaus
    BEQ .uusi
    BCC .lentaa
    CPY.W #$0002
    BCS .lentaa
    JMP .poissa                                 ; edellinen katosi samalla ruudulla, jolla seuraava lähti: uusi alkaa ensi ruudulla
  .uusi:
    INC
    STA.L XP_Laukaus
    LDA.W TimeIsFrozenFlag
    STA.L XP_Xray
  .lentaa:
    JSR XP_Neuvo
    CPY.W #$0002
    BCC +
    LDA.W #$0002                                ; monta peräkkäistä laukausta kaataisi vihollisen ilman X-Rayta
    STA.L XP_Laukaus
+   LDA.L XP_Laukaus
    CMP.W #$0002
    BNE +
    LDA.W #$0000
    JMP XP_Paranna
+   RTL

  .kuoli:                                       ; A = elossa olevia nyt (< XP_Elossa), Y = laukauksia ilmassa
    PHA
    LDA.L XP_Laukaus
    DEC
    BNE .vaaraTappo
    CPY.W #$0002
    BCS .vaaraTappo
    LDA.L XP_Xray
    BEQ .vaaraTappo
    LDA.W EquippedBeams
    BIT.W #!Plasma
    BEQ .vaaraTappo
    PLA
    STA.L XP_Elossa
    BNE +
    LDA.W #$0001
    STA.L TGP_Auki
+   LDA.W #$0000
    STA.L XP_Laukaus
    JSL TG_PoistaSateet                         ; seuraavaa vihollista saa ampua heti
    JMP .onnistui

  .vaaraTappo:                                  ; vihollinen kaatui ilman X-Plasmaa (esim. Charge+Plasma tai Screw Attack)
    PLA
    LDA.W #$0000
    STA.L XP_Laukaus
    JSL TG_PoistaSateet
    JSR XP_PalautaKuolleet
    LDA.W #$FFFF
    JSR XP_ParannaSisa
    JSR XP_Laske
    STA.L XP_Elossa
    LDA.W EquippedBeams
    BIT.W #!Plasma
    BNE +
    JMP .eiPlasmaa
+   JMP .ilman

  .poissa:
    LDA.L XP_Laukaus
    BEQ .paluu
    PHA
    LDA.W #$0000
    STA.L XP_Laukaus
    JSR XP_Laske
    PLA
    DEC
    BNE .monta
    LDA.L XP_Vahinko
    BEQ .paluu                                  ; laukaus ei osunut lainkaan
    LDA.W EquippedBeams
    BIT.W #!Plasma
    BEQ .eiPlasmaa
    LDA.B DP_Temp14
    BEQ .paranna
    LDA.L XP_Xray
    BEQ .ilman
    JSL TG_TasoX
    CPX.W #0*2
    BNE .vajaa
    LDA.B DP_Temp14
    CMP.W #$0002
    BCC .ilman
    CMP.W #$0009
    BCC +
    LDA.W #$0009
+   ASL
    TAX
    LDA.W XP_Osumat-4,X
    JSL TG_Palaute
  .onnistui:
    JSL TG_Suoritus
    BRA .paranna
  .monta:
    LDA.W #XP_T_Yksi
    BRA .virhe
  .ilman:
    LDA.W #XP_T_Xray
    BRA .virhe
  .eiPlasmaa:
    LDA.W #XP_T_Plasma
    BRA .virhe
  .vajaa:
    LDA.B DP_Temp14                             ; tasolla vaaditaan enintään neljä osumaa
    ASL
    TAX
    LDA.W XP_Vajaat-2,X
  .virhe:
    JSL TG_VirheTeksti
  .paranna:
    LDA.W #$0000
    JMP XP_Paranna
  .paluu:
    RTL

; DP_Temp16 = säteen indeksi. C = 1, kun se on muualla kuin edellisellä ruudulla lentänyt: se on uusi. Y säilyy.
XP_Hyppasi:
    LDX.B DP_Temp16
    LDA.W SamusProjectile_XPositions,X
    SEC
    SBC.L XP_EdX
    CLC
    ADC.W #!XP_Hyppy
    CMP.W #2*!XP_Hyppy
    BCS +
    LDA.W SamusProjectile_YPositions,X
    SEC
    SBC.L XP_EdY
    CLC
    ADC.W #!XP_Hyppy
    CMP.W #2*!XP_Hyppy
+   LDA.W SamusProjectile_XPositions,X
    STA.L XP_EdX
    LDA.W SamusProjectile_YPositions,X
    STA.L XP_EdY
    RTS

; Palauttaa ilman X-Plasmaa tapetut viholliset alkuarvoihin, ettei huone jumitu.
XP_PalautaKuolleet:
    LDA.W EnemyIndex
    PHA
    LDY.W #$0000
    LDX.W EnemyPopulationPointer
-   LDA.L EnemyPopulations_ID,X
    CMP.W #$FFFF
    BEQ +
    LDA.W Enemy_health,Y
    BNE .seuraava
    TYA
    PHK
    PEA.W .seuraava-1
    PEA.W Disable_Enemy_Projectiles-2
    JML Respawn_Enemy
  .seuraava:
    TYA
    CLC
    ADC.W #$0040
    TAY
    TXA
    CLC
    ADC.W #$0010
    TAX
    BRA -
+   PLA
    STA.W EnemyIndex
    RTS

; Juoksunappi laukauksen aikana: pelaaja yritti X-Rayta. Y säilyy.
XP_Neuvo:
    LDA.B DP_Controller1New
    AND.W DashBinding
    BEQ +
    LDA.W SelectedHUDItem
    CMP.W #!XP_Valittu
    BEQ +
    PHY
    LDA.W #XP_T_Valitse
    JSL TG_Palaute
    PLY
+   RTS

XP_Osumat:   dw .o2, .o3, .o4, .o5, .o6, .o7, .o8, .o9
  .o2: db "2 HITS",0
  .o3: db "3 HITS",0
  .o4: db "4 HITS",0
  .o5: db "5 HITS",0
  .o6: db "6 HITS",0
  .o7: db "7 HITS",0
  .o8: db "8 HITS",0
  .o9: db "9 HITS OR MORE",0
XP_Vajaat:   dw .o1, .o2, .o3
  .o1: db "1 HIT. TAP FASTER",0
  .o2: db "2 HITS. TAP FASTER",0
  .o3: db "3 HITS. TAP FASTER",0
XP_T_Yksi:    db "ONE SHOT AT A TIME",0
XP_T_Xray:    db "TAP X-RAY DURING THE HIT",0
XP_T_Valitse: db "SELECT X-RAY",0
XP_T_Plasma:  db "EQUIP PLASMA",0

; Pelin Ripper II:n värit, mutta tavallisen Ripperin rutiinit: se lentää suoraan ja kääntyy seinästä. Plasma tehoaa täysin.
pushpc
org !ROM_TG_A0_Alku+$C0                         ; lohkon viimeinen paikka
EnemyHeaders_XplasmaRipper:
    dw $0400, Palette_Ripper2, 3*!XP_Vahinko, 5, 8, 8
    db InitAI_Ripper>>16, 0
    dw $003E, 0, InitAI_Ripper, 1, 0, MainAI_Ripper
    dw Common_GrappleAI_CancelGrappleBeam, RTL_A2804C, Common_NormalEnemyFrozenAI, 0
    dw 0 : dd 0 : dw 0, InstList_Ripper_MovingRight : dd 0
    dw Common_NormalEnemyTouchAI, Common_NormalEnemyShotAI, SpritemapPointers_Ripper
    dl Tiles_Ripper : db 5
    dw EnemyDropChances_Ripper, EnemyVulnerabilities_Default, EnemyName_GRipper_Ripper2
warnpc !ROM_TG_A0_Loppu+1
pullpc
