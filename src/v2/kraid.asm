; Vaikeutettu Kraid.
; - Nousee lattiasta pimeässä. Valo palaa karjaisuun.
; - Kynsi vilkkuu ennen lähtöä, kimpoaa seinästä ja tähtää jokaisen kimmokkeen jälkeen Samukseen.
; - Karjunta irrottaa katosta kiviä. Kivi tärisee katonrajassa ennen putoamista, ja sen voi ampua.
; - Raivossa huone tömisee aalloittain ja pudottaa kiviä koko ajan, ja tasanne murenee, kun sillä seisoo. Tasanteet palaavat,
;   ja vasen reuna kestää aina.

!KR_Kappale = 5
!KR_Kirkkaat = (1<<5)|(1<<7)            ; piikit ja Kraid
!KR_Aani_Kynsi = $001F                  ; pomon oma ääni, kirjasto 3
!KR_Aani_Kivi = $001E
!KR_TasanteenYla = $0120                ; tasanteet ovat lohkorivillä 18
!KR_TasanneVasen = 7                    ; ja niiden vasemmat lohkot näissä sarakkeissa
!KR_TasanneOikea = 14

V2_KR_Edellinen    = !V2_PomonMuisti+$00    ; pomon toiminto viime ruudulla
V2_KR_Iso          = !V2_PomonMuisti+$02    ; 1 = toinen vaihe, Kraid on täysikokoinen
V2_KR_Kivia        = !V2_PomonMuisti+$04    ; vielä irtoavia kiviä
V2_KR_KiviAjastin  = !V2_PomonMuisti+$06
V2_KR_TomistysAjastin = !V2_PomonMuisti+$08
V2_KR_TasanneAika  = !V2_PomonMuisti+$0A    ; ruutuja, jotka Samus on seissyt tasanteella
; Kynnet ovat vihollispaikoissa 6 ja 7. X = EnemyIndex eli $180 tai $1C0
V2_KR_KynsiTila    = !V2_PomonMuisti+$10-$180   ; 0 = ei ilmassa, 1 = lentää, muuten ruutuja lähtöön
V2_KR_KynsiX       = !V2_PomonMuisti+$12-$180   ; nopeus, 1/256 pikseliä
V2_KR_KynsiY       = !V2_PomonMuisti+$14-$180
V2_KR_KynsiKimmot  = !V2_PomonMuisti+$16-$180

; === Kytkennät ===============================================================
org EnemyHeaders_Kraid+$12              ; initAI
    dw V2_KR_Init
org EnemyHeaders_Kraid+$18              ; mainAI
    dw V2_KR_Main
org EnemyHeaders_KraidNail+$18
    dw V2_KR_Kynsi
org EnemyHeaders_KraidNailBad+$18
    dw V2_KR_KynsiToinen

; === Pomon omassa pankissa ===================================================
org !ROM_V2_KR_Oma_Alku

V2_KR_Init:
    JML V2_KR_Alusta
V2_KR_Main:
    JSL V2_KR_Ruutu
    JMP.W MainAI_Kraid
V2_KR_Kynsi:
    JSL V2_KR_KynsiRuutu                ; C = tavallinen toiminta
    BCC +
    JMP.W MainAI_KraidNail
V2_KR_KynsiToinen:
    JSL V2_KR_KynsiRuutu
    BCC +
    JMP.W MainAI_KraidNailBad
+   RTL
warnpc !ROM_V2_KR_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_KR_85_Alku

V2_KR_Alusta:
    LDA.L BR_Vaikea
    BNE .vaikea
    JSL InitAI_Kraid
    RTL
  .vaikea:
    LDA.W #!V2_KR_Kunto                 ; ennen alkuperäistä: se laskee tästä vaiheiden rajat
    STA.W Enemy_health
    JSL InitAI_Kraid
    JSL V2_NollaaPomo
    LDA.W #!KR_Kirkkaat
    STA.L V2_Kirkkaat
    LDA.W #!V2_KR_Valo
    LDY.W #!V2_KR_RaivoValo
    JSL V2_ValoAlusta
    RTL

; Joka ruudulla ennen pomon omaa tekoälyä
V2_KR_Ruutu:
    LDA.L BR_Vaikea
    BEQ .paluu
    JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
    LDA.W Enemy_health
    BEQ .kuoli
    BMI .kuoli
    LDA.L V2_Vaihe
    BNE .taistelu
    JMP V2_KR_Nousu
  .kuoli:
    JSL V2_PomoKuoli
  .paluu:
    RTL
  .taistelu:
    JSR V2_KR_SeuraaVaihetta
    JSR V2_KR_Karjunta
    JSR V2_KR_PudotaKivet
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    JSR V2_KR_Tomistys
    JSR V2_KR_Tasanteet
+   LDA.W Kraid_function
    STA.L V2_KR_Edellinen
    RTL

; Kraid ei ole vielä noussut lattiasta: huone sammuu, ja valo palaa karjaisuun.
V2_KR_Nousu:
    LDA.W Kraid_function
    CMP.W #Function_Kraid_MainLoop_Thinking
    BEQ .noussut
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_KR_PimeysAlku
    BNE .paluu
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!KR_Kappale
    JSL V2_Hiljenna                     ; peli aloittaa musiikin itse, kun lattia alkaa täristä
  .paluu:
    RTL
  .noussut:
    LDA.W #$0000
    STA.L V2_Hiljaisuus
    INC
    STA.L V2_Vaihe
    STA.L Kraid_thinkingTimer           ; karjaisee heti
    JSL V2_ValoPaalle
    RTL

V2_KR_SeuraaVaihetta:
    LDA.L V2_KR_Iso
    BNE .iso
    LDA.W Kraid_function
    CMP.W #Function_Kraid_ProcessKraidInstruction   ; Kraid alkaa kasvaa
    BNE +
    LDA.W Kraid_instructionTimer        ; suu ei jää auki: alkuperäisessä pelissä Kraidin voi kaataa tähän
    CMP.W #$000B
    BCC .paluu
    LDA.W #$000A
    STA.W Kraid_instructionTimer
  .paluu:
    RTS
+   CMP.W #Function_Kraid_KraidGetsBig_FadeInRoomBackground
    BNE .paluu
    LDA.W #$0001
    STA.L V2_KR_Iso
    LDX.W #$001E                        ; takaseinä ilmestyy vasta nyt: laske sen himmennetyt värit
-   LDA.L TargetPalettes_BGP2+$80,X
    LSR
    AND.W #$3DEF
    STA.L V2_Varit+$80,X
    STA.L TargetPalettes_BGP2+$80,X
    LSR
    AND.W #$3DEF
    STA.L V2_Varit+!V2_Valo_Koko+$80,X
    DEX
    DEX
    BPL -
    RTS
  .iso:
    LDA.W Kraid_function
    CMP.W #Function_Kraid_MainLoop_Thinking
    BNE .paluu
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .raivossa
    LDA.W Enemy_health
    CMP.W #!V2_KR_RaivoRaja
    BCS .paluu
    LDA.W #!V2_KR_RaivonHiljaisuus
    LDY.W #!KR_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!V2_KR_RaivonHiljaisuus
    STA.L V2_KR_TomistysAjastin
    STA.L Kraid_thinkingTimer           ; ja karjaisee, kun valo palaa
    LDA.W #$0000
    STA.L V2_KR_Kivia
    RTS
  .raivossa:
    LDA.L V2_Pimea
    BNE .paluu
    LDA.L Kraid_thinkingTimer           ; raivossa karjuu ja kävelee tiheämmin
    CMP.W #$0003
    BCC +
    DEC
    STA.L Kraid_thinkingTimer
+   LDA.W Kraid_function+$140
    CMP.W #Function_KraidFoot_Phase2_Thinking
    BNE +
    LDA.L Kraid_nextFunction+$140
    CMP.W #$0003
    BCC +
    DEC
    STA.L Kraid_nextFunction+$140
+   RTS

; Karjunta alkaa: katosta irtoaa kiviä.
V2_KR_Karjunta:
    LDA.W Kraid_function
    CMP.W #Function_KraidMainLoop_AttackingWithMouthOpen
    BNE .paluu
    CMP.L V2_KR_Edellinen
    BEQ .paluu
    LDA.W #!V2_KR_KarjunnanKivet
    STA.L V2_KR_Kivia
    LDA.W #!V2_KR_KiviVali
    STA.L V2_KR_KiviAjastin
  .paluu:
    RTS

; Raivo: huone tömisee aalloittain
V2_KR_Tomistys:
    LDA.L V2_KR_TomistysAjastin
    DEC
    STA.L V2_KR_TomistysAjastin
    BNE .paluu
    LDA.W #!V2_KR_TomistysVali
    STA.L V2_KR_TomistysAjastin
    LDA.W #$0001                        ; tausta pystyyn yhden pikselin
    STA.W EarthquakeType
    LDA.W #!V2_KR_TomistysKesto
    STA.W EarthquakeTimer
    LDA.L V2_KR_Kivia
    BNE .paluu
    LDA.W #!V2_KR_TomistysKivia
    STA.L V2_KR_Kivia
    LDA.W #$0001
    STA.L V2_KR_KiviAjastin
  .paluu:
    RTS

V2_KR_PudotaKivet:
    LDY.W #$0000                        ; kaikki ammukset, myös räjähdykset ja pudotetut tavarat
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    INY
    CMP.W #EnemyProjectile_KraidRockSpit
    BNE +
    LDA.W #$8000|!V2_KR_SylkyVahinko
    STA.W EnemyProjectile_Properties,X
+   DEX
    DEX
    BPL -
    LDA.L V2_KR_Kivia
    BEQ .paluu
    LDA.L V2_KR_KiviAjastin
    DEC
    STA.L V2_KR_KiviAjastin
    BNE .paluu
    LDA.W #!V2_KR_KiviVali
    STA.L V2_KR_KiviAjastin
    LDA.L V2_KR_Kivia
    DEC
    STA.L V2_KR_Kivia
    CPY.W #!V2_KR_AmmuksiaEnintaan
    BCS .paluu
    LSR                                 ; joka toinen Samuksen kohdalle, muut lähelle
    LDA.W SamusXPosition
    BCC .rajaa
    JSL GenerateRandomNumber
    LSR
    AND.W #$007F
    CLC
    ADC.W SamusXPosition
    SEC
    SBC.W #$0040
    BPL .rajaa
    LDA.W #$0000
  .rajaa:
    CMP.W #$0038
    BCS +
    LDA.W #$0038
+   STA.B DP_Temp12
    LDA.W Enemy_XPosition               ; ei Kraidin selän taakse
    SEC
    SBC.W #$0018
    CMP.B DP_Temp12
    BCC +
    LDA.B DP_Temp12
+   LDY.W #V2_Ammus_KraidinKivi
    LDX.W EnemyIndex
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
  .paluu:
    RTS

; Raivo: tasanne murenee, kun Samus seisoo sillä. Yksi kerrallaan.
V2_KR_Tasanteet:
    LDA.L V2_Pimea                      ; varoitus ei näkyisi pimeässä
    BNE .eiPaalla
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #!KR_TasanteenYla-1
    BCC .eiPaalla
    CMP.W #!KR_TasanteenYla+2
    BCS .eiPaalla
    LDY.W #18*32+!KR_TasanneVasen
    LDA.W SamusXPosition
    CMP.W #!KR_TasanneVasen*16-6
    BCC .eiPaalla
    CMP.W #(!KR_TasanneVasen+3)*16+6
    BCC .paalla
    LDY.W #18*32+!KR_TasanneOikea
    CMP.W #!KR_TasanneOikea*16-6
    BCC .eiPaalla
    CMP.W #(!KR_TasanneOikea+3)*16+6
    BCC .paalla
  .eiPaalla:
    LDA.W #$0000
    STA.L V2_KR_TasanneAika
    RTS
  .paalla:
    LDA.L V2_KR_TasanneAika
    INC
    STA.L V2_KR_TasanneAika
    CMP.W #!V2_KR_TasanneKestaa
    BCC .paluu
    LDX.W #$004E
-   LDA.W PLM_IDs,X
    CMP.W #V2_PLM_KraidinVasen
    BEQ .paluu
    CMP.W #V2_PLM_KraidinOikea
    BEQ .paluu
    DEX
    DEX
    BPL -
    STY.W CurrentBlockIndex
    LDA.W #V2_PLM_KraidinVasen
    CPY.W #18*32+!KR_TasanneVasen
    BEQ +
    LDA.W #V2_PLM_KraidinOikea
+   JSL Spawn_PLM_to_CurrentBlockIndex
    LDA.W SamusXPosition                ; pöly Samuksen jalkojen alta näkyy himmeässäkin huoneessa
    STA.B DP_Temp12
    LDA.W #!KR_TasanteenYla+$0C
    STA.B DP_Temp14
    LDA.W #$0015
    STA.B DP_Temp16
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
    BRA .eiPaalla
  .paluu:
    RTS

; === Kynsi ===================================================================
; Palauttaa C = 1, jos kynsi toimii kuten tavallisesti. X = EnemyIndex koko ajan.
V2_KR_KynsiRuutu:
    LDX.W EnemyIndex
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W Enemy_health
    BEQ .tavallinen
    LDA.L V2_KR_Iso                     ; ensimmäisessä vaiheessa kynnet ovat lattian alla
    BEQ .tavallinen
    LDA.W Kraid_function,X
    CMP.W #Function_KraidNail_Fire
    BEQ .oma
    LDA.W #$0000
    STA.L V2_KR_KynsiTila,X
  .tavallinen:
    SEC
    RTL
  .oma:
    LDA.L V2_KR_KynsiTila,X
    BEQ .uusi
    CMP.W #$0001
    BEQ .lentaa
    DEC                                 ; odottaa ja vilkkuu
    STA.L V2_KR_KynsiTila,X
    CMP.W #$0001
    BEQ .lahtee
    AND.W #$0004
    BEQ +                               ; paletti 0: valkoinen kuten osumassa
  .vari:
    LDA.W #$0E00
+   STA.W Enemy_palette,X
    CLC
    RTL
  .uusi:
    LDA.W #!V2_KR_KynnenVaroitus
    STA.L V2_KR_KynsiTila,X
    LDA.W #$0000
    STA.L V2_KR_KynsiKimmot,X
    LDA.W Enemy_XPosition,X             ; seinästä tuleva lähtee oikealle, muut vasemmalle
    CMP.W #$0060
    LDA.W #!V2_KR_KynnenNopeus
    BCC +
    LDA.W #-!V2_KR_KynnenNopeus
+   STA.L V2_KR_KynsiX,X
    CLC
    RTL
  .lahtee:
    JSR V2_KR_Tahtaa
    LDA.W #!KR_Aani_Kynsi
    JSL QueueSound_Lib3_Max6
    LDX.W EnemyIndex
    BRA .vari
  .lentaa:
    LDA.L V2_KR_KynsiX,X
    JSR V2_KR_Nopeus
    JSL MoveEnemyRightBy_14_12_IgnoreSlopes
    LDX.W EnemyIndex
    BCS .kimpoaa
    JSR V2_KR_OsuukoKraidiin
    BCS .kimpoaa
    LDA.L V2_KR_KynsiY,X
    JSR V2_KR_Nopeus
    JSL MoveEnemyDownBy_14_12
    LDX.W EnemyIndex
    BCC +
    LDA.L V2_KR_KynsiY,X
    EOR.W #$FFFF
    INC
    STA.L V2_KR_KynsiY,X
+   CLC
    RTL
  .kimpoaa:
    LDA.L V2_KR_KynsiX,X
    EOR.W #$FFFF
    INC
    STA.L V2_KR_KynsiX,X
    LDA.L V2_KR_KynsiKimmot,X
    INC
    STA.L V2_KR_KynsiKimmot,X
    CMP.W #!V2_KR_KynnenKimmot
    BCS .katoaa
    LDA.W #!V2_KR_KimmonTauko
    STA.L V2_KR_KynsiTila,X
    CLC
    RTL
  .katoaa:                              ; uusi kynsi kasvaa hetken päästä
    LDA.W Enemy_properties,X
    ORA.W #$0500
    STA.W Enemy_properties,X
    LDA.W #!V2_KR_KynnenVali
    STA.W Kraid_functionTimer,X
    LDA.W #Function_KraidNail_Initialize
    STA.L Kraid_nextFunction,X
    LDA.W #Function_Kraid_HandleFunctionTimer
    STA.W Kraid_function,X
    CLC
    RTL

; A = nopeus 1/256 pikseliä -> DP_Temp14.DP_Temp12
V2_KR_Nopeus:
    PHA
    AND.W #$00FF
    XBA
    STA.B DP_Temp12
    PLA
    XBA
    AND.W #$00FF
    CMP.W #$0080
    BCC +
    ORA.W #$FF00
+   STA.B DP_Temp14
    RTS

; Pystynopeus niin, että kynsi osuu Samuksen kohdalle: matka alas * 512 / matka sivulle, enintään KynnenNopeus
V2_KR_Tahtaa:
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #$0010
    BCS +
    LDA.W #$0010
+   LSR
    CMP.W #$0100
    BCC +
    LDA.W #$00FF
+   STA.B DP_Temp12
    LDA.W SamusYPosition
    SEC
    SBC.W Enemy_YPosition,X
    STA.B DP_Temp14
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #$0100
    BCC +
    LDA.W #$00FF
+   XBA
    STA.L $004204
    SEP #$20
    LDA.B DP_Temp12
    STA.L $004206
    REP #$20
    PHA
    PLA
    PHA
    PLA
    NOP
    LDA.L $004214
    CMP.W #!V2_KR_KynnenNopeus
    BCC +
    LDA.W #!V2_KR_KynnenNopeus
+   LDY.B DP_Temp14
    BPL +
    EOR.W #$FFFF
    INC
+   STA.L V2_KR_KynsiY,X
    RTS

; C = 1, jos oikealle lentävä kynsi osuu Kraidin vatsaan. Rajat ovat alkuperäisen kynnen taulukosta.
V2_KR_OsuukoKraidiin:
    LDA.L V2_KR_KynsiX,X
    BMI .ei
    LDY.W #$0000
-   LDA.W Enemy_YPosition
    CLC
    ADC.W Function_KraidNail_Fire_topBoundaryOffset,Y
    CMP.W Enemy_YPosition,X
    BMI +
    INY #4
    CPY.W #$000C
    BNE -
+   LDA.W Enemy_XPosition
    CLC
    ADC.W Function_KraidNail_Fire_leftBoundaryOffset,Y
    STA.B DP_Temp12
    LDA.W Enemy_XPosition,X
    CLC
    ADC.W Enemy_XHitboxRadius,X
    CMP.B DP_Temp12
    BMI .ei
    SEC
    RTS
  .ei:
    CLC
    RTS
warnpc !ROM_V2_KR_85_Loppu+1

; === Tasanteet ===============================================================
org !ROM_V2_KR_84_Alku

V2_PLM_KraidinVasen:
    dw RTS_848C8E, V2_PLM_KraidinLista
V2_PLM_KraidinOikea:
    dw RTS_848C8E, V2_PLM_KraidinLista

; Tyhjän tilan lohkot vuorottelevat: vasen tasanne on parittomassa, oikea parillisessa sarakkeessa, mutta ero ei näy
V2_PLM_KraidinLista:
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw Instruction_PLM_TimerEqualsY_8Bit : db !V2_KR_TasanteenVaroitus
  .varoitus:
    dw $0006,V2_PLM_KR_Murtuu
    dw $0006,V2_PLM_KR_Ehja
    dw Instruction_PLM_DecrementTimer_GotoYIfNonZero, .varoitus
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw $0004,V2_PLM_KR_Muru1
    dw $0004,V2_PLM_KR_Muru2
    dw !V2_KR_TasannePoissa,V2_PLM_KR_Tyhja
  .odota:
    dw $0004,V2_PLM_KR_Tyhja
    dw V2_PLM_KR_SamusTiella, .odota
    dw $0006,V2_PLM_KR_Muru2
    dw $0001,V2_PLM_KR_Ehja
    dw Instruction_PLM_Delete

; Siirtyy osoitteeseen Y, jos Samus on tasanteen korkeudella: tasanne ei saa ilmestyä Samuksen päälle
V2_PLM_KR_SamusTiella:
    LDA.W SamusYPosition
    CMP.W #!KR_TasanteenYla-$20
    BCC .vapaa
    CMP.W #!KR_TasanteenYla+$30
    BCS .vapaa
    LDA.W $0000,Y
    TAY
    RTS
  .vapaa:
    INY
    INY
    RTS

V2_PLM_KR_Ehja:   dw $0003,$8109,$8109,$8109,$0000
V2_PLM_KR_Murtuu: dw $0003,$8180,$8180,$8180,$0000
V2_PLM_KR_Muru1:  dw $0003,$8181,$8181,$8181,$0000
V2_PLM_KR_Muru2:  dw $0003,$0182,$0182,$0182,$0000
V2_PLM_KR_Tyhja:  dw $0003,$0131,$0130,$0131,$0000
warnpc !ROM_V2_KR_84_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_KR_86_Alku

V2_Ammus_KraidinKivi:
    dw V2_KraidinKivi_Alku, V2_KraidinKivi_Liike, InstList_EnemyProjectile_KraidRocks_KagoBug
    db 5, 5
    dw $8000|!V2_KR_KiviVahinko, $0000, InstList_EnemyProjectile_Shot_KraidRockSpit

; Y = ammus, EnemyProjectile_InitParam0 = X-paikka
V2_KraidinKivi_Alku:
    LDA.W EnemyProjectile_InitParam0
    STA.W EnemyProjectile_XPositions,Y
    LDA.W Layer1YPosition               ; HUDin alle, mutta ei katon sisään
    CLC
    ADC.W #$0028
    STA.B DP_Temp12
    LDA.L V2_KR_Iso
    BEQ .matala
    LDA.W #$0098
    BRA +
  .matala:
    LDA.W #$0138
+   CMP.B DP_Temp12
    BCS +
    LDA.B DP_Temp12
+   STA.W EnemyProjectile_YPositions,Y
    LDA.W #$0000
    STA.W EnemyProjectile_XSubPositions,Y
    STA.W EnemyProjectile_YSubPositions,Y
    STA.W EnemyProjectile_XVelocity,Y
    STA.W EnemyProjectile_YVelocity,Y
    LDA.W #!V2_KR_KivenVaroitus
    STA.W EnemyProjectile_Var0,Y
    LDA.W #$0600
    STA.W EnemyProjectile_GraphicsIndices,Y
    PHX
    PHY
    TYX
    JSR V2_KraidinKivi_Poly
    LDA.W #!KR_Aani_Kivi
    JSL QueueSound_Lib3_Max6
    PLY
    PLX
    RTS

V2_KraidinKivi_Liike:                   ; X = ammus
    PHP
    REP #$30
    LDA.W Enemy_health                  ; Kraid kuoli
    BEQ .pois
    LDA.W EnemyProjectile_Var0,X
    BEQ .putoaa
    DEC
    STA.W EnemyProjectile_Var0,X
    LSR                                 ; tärisee pikselin kahden ruudun välein
    BCS .valmis
    LSR
    LDA.W EnemyProjectile_XPositions,X
    BCS +
    INC
    BRA ++
+   DEC
++  STA.W EnemyProjectile_XPositions,X
  .valmis:
    PLP
    RTS
  .putoaa:
    JSR.W Move_EnemyProjectile_Vertically
    BCS .osui
    LDA.W EnemyProjectile_YVelocity,X
    CLC
    ADC.W #!V2_KR_KivenPainovoima
    CMP.W #!V2_KR_KivenNopein
    BCC +
    LDA.W #!V2_KR_KivenNopein
+   STA.W EnemyProjectile_YVelocity,X
    PLP
    RTS
  .osui:
    JSR V2_KraidinKivi_Poly
  .pois:
    STZ.W EnemyProjectile_ID,X
    PLP
    RTS

V2_KraidinKivi_Poly:                    ; X = ammus, säilyy
    PHX
    LDA.W EnemyProjectile_XPositions,X
    STA.B DP_Temp12
    LDA.W EnemyProjectile_YPositions,X
    STA.B DP_Temp14
    LDA.W #$0015
    STA.B DP_Temp16
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
    PLX
    RTS
warnpc !ROM_V2_KR_86_Loppu+1
