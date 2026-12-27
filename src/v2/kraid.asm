; Vaikeutettu Kraid.
; - Nousee lattiasta pimeässä. Valo palaa karjaisuun. Liikkeet, kynnet ja sylky ovat kuten tavallisena.
; - Kun Kraid on täysikokoinen, tasanne ei kestä Samuksen painoa: se tärisee, hajoaa ja palaa kahdeksan sekunnin päästä.
; - Raivossa karjunta pudottaa katosta kiviä. Pöly näyttää paikat ennalta, ja kiven voi ampua.

!KR_Kappale = 5
!KR_Kirkkaat = (1<<5)|(1<<7)            ; piikit ja Kraid
!KR_Tasanteet = $0040                   ; paletin 4 kohta taulukossa V2_Varit
!KR_Aani_Kivi = $001E                   ; pomon oma ääni, kirjasto 3
!KR_TasanteenYla = $0120                ; tasanteet ovat lohkorivillä 18
!KR_TasanneVasen = 7                    ; ja niiden vasemmat lohkot näissä sarakkeissa
!KR_TasanneOikea = 14
; Täristessä tasanne vuorottelee kahta kuvaa, joista toinen on siirretty alas. Siirretty kuva lasketaan VRAMista luetuista
; laatoista. Laattoja on vain kolme, sillä näitä enempää ei ole vapaana: $200-$2FF on täällä HUDin ja muut ovat Kraidin eri
; asentojen tai huoneen (testi TarinanLaatat käy ne läpi). Alkaen laatasta $280 kirjoitettu kuva jäisi seuraaviin huoneisiin.
; Tauko lataa huoneen omat laatat takaisin, joten kuva tehdään sen jälkeen uudelleen.
!KR_TarinaLohko = $0146
!KR_TarinaYlaV = $0145
!KR_TarinaYlaO = $0147
!KR_TarinaAla  = $0153                 ; sama vasemmalla ja oikealla
!KR_TarinaSiirto = 2*2                  ; kaksi pikseliriviä
V2_KR_Luettu       = $7E7A00            ; laatat $34B-$35C, $240 tavua
V2_KR_Siirretty    = $7E7C40            ; neljä laattaa, $80 tavua

V2_KR_Edellinen    = !V2_PomonMuisti+$00    ; pomon toiminto viime ruudulla
V2_KR_Iso          = !V2_PomonMuisti+$02    ; 1 = toinen vaihe, Kraid on täysikokoinen
V2_KR_Kivia        = !V2_PomonMuisti+$04    ; vielä irtoavia kiviä
V2_KR_KiviAjastin  = !V2_PomonMuisti+$06
V2_KR_TasanneAika  = !V2_PomonMuisti+$08    ; ruutuja, jotka Samus on seissyt tasanteella
V2_KR_Kuva         = !V2_PomonMuisti+$0A    ; 0 = siirrettyä kuvaa ei ole, 1 = laatat luetaan, 2 = valmis
V2_KR_Laskuri      = !V2_PomonMuisti+$0C    ; NMI_FrameCounter edellisellä ruudulla

; === Kytkennät ===============================================================
org EnemyHeaders_Kraid+$12              ; initAI
    dw V2_KR_Init
org EnemyHeaders_Kraid+$18              ; mainAI
    dw V2_KR_Main

; === Pomon omassa pankissa ===================================================
org !ROM_V2_KR_Oma_Alku

V2_KR_Init:
    JML V2_KR_Alusta
V2_KR_Main:
    JSL V2_KR_Ruutu
    JMP.W MainAI_Kraid
warnpc !ROM_V2_KR_Oma_Loppu+1

macro KR_SiirraAlas(kohta)
    LDA.W #$0000
    STA.L V2_KR_Siirretty+<kohta>
    STA.L V2_KR_Siirretty+<kohta>+2
    LDX.W #$000E-!KR_TarinaSiirto
?a: LDA.L V2_KR_Luettu+<kohta>,X
    STA.L V2_KR_Siirretty+<kohta>+!KR_TarinaSiirto,X
    LDA.L V2_KR_Luettu+$0200+<kohta>,X
    STA.L V2_KR_Siirretty+$0040+<kohta>+!KR_TarinaSiirto,X
    DEX
    DEX
    BPL ?a
    LDA.L V2_KR_Luettu+<kohta>+$0010-!KR_TarinaSiirto
    STA.L V2_KR_Siirretty+$0040+<kohta>
    LDA.L V2_KR_Luettu+<kohta>+$0012-!KR_TarinaSiirto
    STA.L V2_KR_Siirretty+$0042+<kohta>
endmacro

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
    JSR V2_KR_SyljenVahinko
    JSR V2_KR_Tasanteet
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    JSR V2_KR_Karjunta
    JSR V2_KR_PudotaKivet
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
    LDA.L Kraid_thinkingTimer           ; alkuperäinen Kraid karjuu vasta, kun sitä ampuu päähän, ja suu aukeaa sekunnin viiveellä.
    BNE +                               ; Siinä ajassa tasanne hajoaa, joten täällä se karjuu myös itse
    LDA.W #!V2_KR_KarjuntaVali
    STA.L Kraid_thinkingTimer
+    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .raivossa
    LDA.W Enemy_health
    CMP.W #!V2_KR_RaivoRaja
    BCS .paluu
    LDA.W #!V2_KR_RaivonHiljaisuus
    LDY.W #!KR_Kappale
    JSL V2_AloitaRaivo
    LDX.W #$001E                        ; tasanteet ja seinät himmenevät jo nyt eivätkä käy mustina: ne ovat Kraidin edessä,
-   LDA.L V2_Varit+!V2_Valo_Koko+!KR_Tasanteet,X    ; ja musta tasanne näyttäisi aukolta sen vatsassa
    STA.L Palettes+$40+!KR_Tasanteet,X
    DEX
    DEX
    BPL -
    LDA.W #!V2_KR_RaivonHiljaisuus
    STA.L Kraid_thinkingTimer           ; ja karjaisee, kun valo palaa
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

; Raivo: karjunta irrottaa katosta kiviä.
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

V2_KR_SyljenVahinko:
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    CMP.W #EnemyProjectile_KraidRockSpit
    BNE +
    LDA.W #$8000|!V2_KR_SylkyVahinko
    STA.W EnemyProjectile_Properties,X
+   DEX
    DEX
    BPL -
    RTS

V2_KR_PudotaKivet:
    LDY.W #$0000                        ; kaikki ammukset, myös räjähdykset ja pudotetut tavarat
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    INY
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
    ADC.W #$0038                        ; seinän sisään osuva siirtyy oikealle, jotta kivet eivät putoa samaan kohtaan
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

; Tasanne hajoaa, kun Samus seisoo sillä. Tasanteet syntyvät vasta, kun Kraid kasvaa: sitä ennen ne ovat kattoa.
V2_KR_Tasanteet:
    LDA.L V2_KR_Iso
    BNE +
    RTS
+   LDA.L V2_KR_Laskuri
    STA.B DP_Temp12
    LDA.W NMI_FrameCounter
    STA.L V2_KR_Laskuri
    SEC
    SBC.B DP_Temp12
    CMP.W #$0010
    BCC +
    LDA.W #$0000                        ; tauko päättyi
    STA.L V2_KR_Kuva
+   LDA.L V2_KR_Kuva
    CMP.W #$0002
    BEQ +
    JMP V2_KR_TeeKuva
+   LDA.L V2_Pimea                      ; varoitus ei näkyisi pimeässä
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
    LDA.W #V2_PLM_KraidinVasen
    CPY.W #18*32+!KR_TasanneVasen
    BEQ +
    LDA.W #V2_PLM_KraidinOikea
+   LDX.W #$004E                        ; tämä tasanne on jo hajoamassa
-   CMP.W PLM_IDs,X
    BEQ .paluu
    DEX
    DEX
    BPL -
    STY.W CurrentBlockIndex
    JSL Spawn_PLM_to_CurrentBlockIndex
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

; Siirretty kuva tasanteesta: ensin laatat VRAMista, seuraavalla ruudulla lasku ja lähetys
V2_KR_TeeKuva:
    CMP.W #$0001
    BEQ .laske
    LDA.W #$0001
    STA.L V2_KR_Kuva
    LDX.W VRAMReadStack
    LDA.W #$34B0
    STA.W VRAMRead_src,X
    LDA.W #$3981
    STA.W VRAMRead_control,X
    LDA.W #V2_KR_Luettu
    STA.W VRAMRead_dest,X
    LDA.W #V2_KR_Luettu>>16
    STA.W VRAMRead_dest+2,X
    LDA.W #$0240
    STA.W VRAMRead_size,X
    TXA
    CLC
    ADC.W #$0009
    STA.W VRAMReadStack
    RTS
  .laske:
    LDA.W #$0002
    STA.L V2_KR_Kuva
    %KR_SiirraAlas($00)                 ; vasen laattapari, bittitasot 0-1 ja 2-3
    %KR_SiirraAlas($10)
    %KR_SiirraAlas($20)                 ; oikea
    %KR_SiirraAlas($30)
    LDX.W #$0006
-   LDA.L .lohko,X
    STA.L TileTable+(!KR_TarinaLohko*8),X
    DEX
    DEX
    BPL -
    PHB
    PHK
    PLB
    LDX.W VRAMWriteStack
    LDY.W #$0000
-   LDA.W #$0020
    STA.B VRAMWrite_size,X
    TYA                                 ; Y = 2 * laatta
    ASL #4
    CLC
    ADC.W #V2_KR_Siirretty
    STA.B VRAMWrite_src,X
    LDA.W #V2_KR_Siirretty>>8
    STA.B VRAMWrite_src+1,X
    LDA.W .kohteet,Y
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    TAX
    INY
    INY
    CPY.W #$0006
    BNE -
    STX.W VRAMWriteStack
    PLB
    RTS
  .kohteet:
    dw !KR_TarinaYlaV<<4, !KR_TarinaYlaO<<4, !KR_TarinaAla<<4
  .lohko:
    dw $3000|!KR_TarinaYlaV,$3000|!KR_TarinaYlaO,$3000|!KR_TarinaAla,$3000|!KR_TarinaAla

; C = 1, jos Samus tai lentävä kynsi on palaavan tasanteen kohdalla. X = PLM, säilyy. Rajoissa on varaa yhden ruudun liikkeelle.
V2_KR_OnkoTiella:
    PHX
    LDA.W PLM_IDs,X
    CMP.W #V2_PLM_KraidinVasen
    BEQ +
    LDA.W #!KR_TasanneOikea*16+24
    BRA ++
+   LDA.W #!KR_TasanneVasen*16+24
++  STA.B DP_Temp12                     ; tasanteen keskikohta
    SEC
    SBC.W SamusXPosition
    JSR V2_KR_Itseisarvo
    CMP.W #24+5+16
    BCS .kynnet
    LDA.W SamusYPosition
    SEC
    SBC.W #!KR_TasanteenYla+8
    JSR V2_KR_Itseisarvo
    SEC
    SBC.W SamusYRadius
    BMI .tiella
    CMP.W #8+10
    BCC .tiella
  .kynnet:
    LDX.W #$0180
-   LDA.W Kraid_function,X
    CMP.W #Function_KraidNail_Fire
    BNE +
    LDA.W Enemy_XPosition,X
    SEC
    SBC.B DP_Temp12
    JSR V2_KR_Itseisarvo
    CMP.W #24+16
    BCS +
    LDA.W Enemy_YPosition,X
    SEC
    SBC.W #!KR_TasanteenYla+8
    JSR V2_KR_Itseisarvo
    CMP.W #8+16
    BCC .tiella
+   TXA
    CLC
    ADC.W #$0040
    TAX
    CPX.W #$0200
    BCC -
    PLX
    CLC
    RTL
  .tiella:
    PLX
    SEC
    RTL

V2_KR_Itseisarvo:
    BPL +
    EOR.W #$FFFF
    INC
+   RTS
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
    dw $0003,V2_PLM_KR_Tarina
    dw $0003,V2_PLM_KR_Ehja
    dw Instruction_PLM_DecrementTimer_GotoYIfNonZero, .varoitus
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw $0004,V2_PLM_KR_Muru1
    dw $0004,V2_PLM_KR_Muru2
    dw !V2_KR_TasannePoissa-20,V2_PLM_KR_Tyhja
  .odota:
    dw $0004,V2_PLM_KR_Tyhja
    dw V2_PLM_KR_JosTiella, .odota
    dw $0008,V2_PLM_KR_Muru2
    dw $0008,V2_PLM_KR_Muru1
    dw V2_PLM_KR_JosTiella, .odota      ; juuri ennen kuin tasanne on taas kiinteä
    dw $0001,V2_PLM_KR_Ehja
    dw Instruction_PLM_Delete

; Siirtyy osoitteeseen Y, jos joku on tiellä: tasanne ei saa ilmestyä Samuksen päälle
V2_PLM_KR_JosTiella:
    JSL V2_KR_OnkoTiella
    BCC .vapaa
    LDA.W $0000,Y
    TAY
    RTS
  .vapaa:
    INY
    INY
    RTS

V2_PLM_KR_Ehja:   dw $0003,$8109,$8109,$8109,$0000
V2_PLM_KR_Tarina: dw $0003,$8000|!KR_TarinaLohko,$8000|!KR_TarinaLohko,$8000|!KR_TarinaLohko,$0000
V2_PLM_KR_Muru1:  dw $0003,$0181,$0181,$0181,$0000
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
    INC                                 ; kuva tulee vasta, kun kivi putoaa. Siihen asti näkyy vain pöly
    STA.W EnemyProjectile_InstructionTimers,Y
    LDA.W #$2000                        ; eikä kiveen osu
    STA.W EnemyProjectile_Properties,Y
    LDA.W #$0600
    STA.W EnemyProjectile_GraphicsIndices,Y
    PHX
    PHY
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
    BNE +
    LDA.W #$8000|!V2_KR_KiviVahinko
    STA.W EnemyProjectile_Properties,X
    BRA .valmis
+   AND.W #$000F
    CMP.W #$000C                        ; pölyä 16 ruudun välein, ensimmäinen heti
    BNE .valmis
    JSR V2_KraidinKivi_Poly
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
