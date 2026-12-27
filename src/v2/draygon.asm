; Vaikeutettu Draygon.
; - Alkutanssi on hiljainen: huone on ensin musta ja sitten himmeä. Tykit odottavat taistelua. Syöksyt ja limahyökkäys ovat nopeampia.
; - Uusi hyökkäys: syöksy suoraan alas. Huone sammuu, ja kuplat näyttävät paikan, johon Draygon putoaa. Kun paikka on
;   lukittu, pohja pöllyää sen kohdalla.
; - Lattialle osunut lima jää esteeksi, joka hidastaa. Sen voi ampua pois.
; - Tykit ampuvat yhtä aikaa vasemmalta ja oikealta, myös heti tömähdyksen jälkeen. Pöly varoittaa laukauksesta, ja rikottu tykki korjautuu. Vasen ylätykki pysyy aina rikki, joten Draygonin
;   voi aina polttaa Grapplella ilman ammuksia.
; - Raivossa huone pimenee, katosta sataa limaa ja syöksyjä tulee kaksi peräkkäin.

!DR_Kappale = 5
!DR_Karjunta = $0073                    ; pomon oma ääni, kirjasto 2
!DR_LimaAani = $004C
!DR_Kirkkaat = 1<<5                     ; Draygon itse
!DR_LimanLattia = $01C8                 ; lattialla makaavan liman korkeus
!DR_LattiaVasen = $0048
!DR_LattiaOikea = $01A8
!DR_SyoksynVasen = $0068                ; syöksyn paikan rajat
!DR_SyoksynOikea = $0190
!DR_SyoksynPohja = $0188
!DR_PolynLeveys = $001C
!DR_Tykkeja = 3

V2_DR_Ajastin    = !V2_PomonMuisti+$00  ; syöksyn vaiheen ruudut
V2_DR_Nopeus     = !V2_PomonMuisti+$02  ; putoamisen nopeus, 1/256 pikseliä
V2_DR_Osa        = !V2_PomonMuisti+$04  ; putoamisen alipikselit
V2_DR_Tuli       = !V2_PomonMuisti+$06  ; ruutuja seuraavaan ristituleen
V2_DR_Sade       = !V2_PomonMuisti+$08  ; ruutuja seuraavaan limasateeseen
V2_DR_Pisaroita  = !V2_PomonMuisti+$0A  ; tästä sateesta vielä tulematta
V2_DR_Vuoro      = !V2_PomonMuisti+$0C  ; ristitulen oikea tykki * 2
V2_DR_Toinen     = !V2_PomonMuisti+$16  ; 1 = raivon syöksyparin toinen syöksy on menossa
V2_DR_Rikki      = !V2_PomonMuisti+$10  ; 3 sanaa: ruutuja, jotka tykki on ollut rikki

; === Kytkennät ===============================================================
org EnemyHeaders_DraygonBody+$12        ; initAI
    dw V2_DR_Init
org EnemyHeaders_DraygonBody+$18        ; mainAI
    dw V2_DR_Main
org HandleFiringWallTurret              ; LDA.W NMI_FrameCounter : AND.W #$003F
    JMP.W V2_DR_Tykit
org InstList_DraygonBody_FacingLeft_FireGoop+$0C        ; dw Instruction_Draygon_SpawnGoop_Leftwards
    dw V2_DR_KaskyLimaVasemmalle
org InstList_DraygonBody_FacingRight_FireGoop+$0C       ; dw Instruction_Draygon_SpawnGoop_Rightwards
    dw V2_DR_KaskyLimaOikealle
org EnemyProjectile_DraygonGoop+$02     ; preInst
    dw V2_DR_Lima

; === Pomon omassa pankissa ===================================================
org !ROM_V2_DR_Oma_Alku

V2_DR_Init:
    JSL InitAI_DraygonBody
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_DR_Alusta
+   RTL

V2_DR_Main:
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_DR_Ruutu
+   JML MainAI_DraygonBody

V2_DR_Tykit:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    JSL V2_DR_Ristituli
    RTS
  .tavallinen:
    LDA.W NMI_FrameCounter
    AND.W #$003F
    JMP.W HandleFiringWallTurret+$06

V2_DR_KaskyLimaVasemmalle:
    JSL V2_DR_MahtuukoLima
    BCS +
    JML Instruction_Draygon_SpawnGoop_Leftwards
+   RTL
V2_DR_KaskyLimaOikealle:
    JSL V2_DR_MahtuukoLima
    BCS +
    JML Instruction_Draygon_SpawnGoop_Rightwards
+   RTL

; Syöksyn vaiheet: arvoja muuttujalle DraygonBody_function
V2_DR_F_Varoitus:
    JSL V2_DR_Varoitus
    RTS
V2_DR_F_Putoaa:
    JSL V2_DR_Putoaa
    RTS
V2_DR_F_Pohjalla:
    JSL V2_DR_Pohjalla
    RTS
V2_DR_F_Nousee:
    JSL V2_DR_Nousee
    RTS
warnpc !ROM_V2_DR_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_DR_85_Alku

V2_DR_Alusta:
    JSL V2_NollaaPomo
    LDA.W #!V2_DR_Kunto
    STA.W Enemy_health
    LDA.W #!DR_Kirkkaat
    STA.L V2_Kirkkaat
    LDA.W #!V2_DR_TuliVali
    STA.L V2_DR_Tuli
    LDA.W #$0004
    STA.L V2_DR_Vuoro
    LDA.W #!V2_DR_Valo
    LDY.W #!V2_DR_RaivoValo
    JSL V2_ValoAlusta
    RTL

; Joka ruudulla ennen pomon omaa toimintoa.
V2_DR_Ruutu:
    JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .paluu
    LDA.W Enemy_health
    BEQ .kuoli
    JSR V2_DR_KorjaaTykit
    JSR V2_DR_HarvennaLimat
    LDA.L V2_Vaihe
    BNE .taistelu
    LDA.W DraygonBody_function
    CMP.W #Function_DraygonBody_SwoopRight_Setup
    BEQ .alkaa
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_DR_PimeysAlku
    BNE .paluu
    LDA.W #$0001                        ; mustan jälkeen tanssi näkyy raivon himmeässä valossa
    STA.L V2_ValoTaso
    LDA.W #!V2_DR_PimeysKesto
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!DR_Kappale
    JSL V2_Hiljenna
  .paluu:
    RTL
  .kuoli:
    JSL V2_PomoKuoli
    RTL
  .alkaa:
    LDA.W #$0000
    STA.L V2_Askeleet
    STA.L V2_ValoTaso
    INC
    STA.L V2_Vaihe
    STA.L V2_Hiljaisuus                 ; musiikki alkaa seuraavalla ruudulla
    JSL V2_ValoPaalle
    LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
  .taistelu:
    LDA.L DraygonBody_swoopYAcceleration
    CMP.W #!V2_DR_SyoksyKiihtyvyys
    BCS +
    LDA.W #!V2_DR_SyoksyKiihtyvyys
    STA.L DraygonBody_swoopYAcceleration
+   LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .raivossa
    LDA.W Enemy_health
    CMP.W #!V2_DR_RaivoRaja
    BCS .hyokkays
    LDA.W #!V2_DR_RaivonHiljaisuus
    LDY.W #!DR_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
    LDA.W #!V2_DR_RaivonHiljaisuus
    STA.L V2_DR_Sade
  .raivossa:
    JSR V2_DR_Limasade
  .hyokkays:
    LDA.W DraygonBody_function
    CMP.W #Function_DraygonBody_GoopRight_MoveUntilSamusInRange
    BEQ .limaliike
    CMP.W #Function_DraygonBody_GoopLeft_MoveUntilSamusInRange
    BNE +
  .limaliike:
    LDA.W #!V2_DR_LimaNopeus
    STA.W DraygonBody_XSubSpeed
    RTL
+   CMP.W #Function_DraygonBody_SwoopRight_Setup
    BEQ .valinta
    CMP.W #Function_DraygonBody_SwoopLeft_Setup
    BEQ .valinta
    CMP.W #Function_DraygonBody_GoopRight_Setup
    BEQ .valinta
    CMP.W #Function_DraygonBody_GoopLeft_Setup
    BNE .valmis
  .valinta:                             ; Draygon on kuvan ulkopuolella: syöksy suoraan alas vai pelin oma hyökkäys
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_DR_SyoksyVarma
    BCS .syoksy
    CMP.W #!V2_DR_SyoksyAikaisin
    BCC .valmis
    JSL GenerateRandomNumber
    AND.W #$0010
    BEQ .valmis
  .syoksy:
    JSR V2_DR_AloitaSyoksy
  .valmis:
    RTL

; --- Syöksy suoraan alas ------------------------------------------------------
V2_DR_AloitaSyoksy:
    LDA.W #$0000
    STA.L V2_Askeleet
    STA.L V2_DR_Osa
    LDA.W #V2_DR_F_Varoitus
    STA.W DraygonBody_function
    LDA.W #!V2_DR_SyoksyVaroitus
    LDY.W #!V2_DR_SyoksyVaroitus+50     ; valo palaa viimeistään tömähdyksessä
    PHA
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    PLA
    LDA.W #!V2_DR_RaivoVaroitus
    LDY.W #!V2_DR_RaivoVaroitus+50
    PHA
+   PLA
    STA.L V2_DR_Ajastin
    TYA
    CMP.L V2_Pimea
    BCC +
    JSL V2_ValoPois
+   LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
    LDY.W #InstList_DraygonBody_FacingLeft_Reset
    LDX.W #$0000
    LDA.W SamusXPosition
    CMP.W #$0100
    BCS +
    LDY.W #InstList_DraygonBody_FacingRight_Reset
    INX
+   STY.W Enemy_instList
    TXA
    STA.L DraygonBody_facingDirection
    LDA.W #$0001
    STA.W Enemy_instTimer
    JSR V2_DR_SamuksenYlle
    RTS

V2_DR_SamuksenYlle:
    LDA.W SamusXPosition
    CMP.W #!DR_SyoksynVasen
    BCS +
    LDA.W #!DR_SyoksynVasen
+   CMP.W #!DR_SyoksynOikea
    BCC +
    LDA.W #!DR_SyoksynOikea
+   STA.W Enemy_XPosition
    LDA.L DraygonBody_resetYPosition
    STA.W Enemy_YPosition
    RTS

V2_DR_Varoitus:
    LDA.L V2_DR_Ajastin
    DEC
    STA.L V2_DR_Ajastin
    BEQ .putoaa
    PHA
    CMP.W #!V2_DR_SyoksyLukko
    BCC +
    JSR V2_DR_SamuksenYlle
    BRA ++
+   JSR V2_DR_Polyta
++  PLA
    BIT.W #$0003
    BNE .paluu
    JSL GenerateRandomNumber            ; kuplia putoamisen kohdalla
    AND.W #$003F
    SEC
    SBC.W #$0020
    CLC
    ADC.W Enemy_XPosition
    STA.B DP_Temp12
    LDA.W RandomNumberSeed
    XBA
    AND.W #$007F
    CLC
    ADC.W #$0030
    ADC.W Layer1YPosition
    STA.B DP_Temp14
    LDA.W #$0018
    STA.B DP_Temp16
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
  .paluu:
    RTL
  .putoaa:
    LDA.W #V2_DR_F_Putoaa
    STA.W DraygonBody_function
    LDA.W #!V2_DR_PutoamisAlku
    STA.L V2_DR_Nopeus
    LDA.W #!DR_Karjunta
    JSL QueueSound_Lib2_Max6
    RTL

; Paikka on lukittu: pohja pöllyää kirkkaana laskeutumiskohdan kummaltakin puolelta.
V2_DR_Polyta:
    LDA.W NMI_FrameCounter
    BIT.W #$0003
    BNE .paluu
    BIT.W #$0004
    BEQ +
    LDA.W #!DR_PolynLeveys
    BRA ++
+   LDA.W #-!DR_PolynLeveys
++  CLC
    ADC.W Enemy_XPosition
    STA.B DP_Temp12
    JSL GenerateRandomNumber            ; pilvet eivät kasaudu samaan kohtaan
    AND.W #$001F
    CLC
    ADC.B DP_Temp12
    SEC
    SBC.W #$0010
    STA.B DP_Temp12
    LDA.W RandomNumberSeed
    XBA
    AND.W #$000F
    CLC
    ADC.W #!DR_SyoksynPohja+$28
    STA.B DP_Temp14
    LDA.W #$0015                        ; iso pölypilvi
    STA.B DP_Temp16
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
  .paluu:
    RTS

V2_DR_Putoaa:
    JSR V2_DR_Polyta
    LDA.L V2_DR_Nopeus
    CLC
    ADC.W #!V2_DR_PutoamisKiihtyvyys
    CMP.W #!V2_DR_PutoamisNopein
    BCC +
    LDA.W #!V2_DR_PutoamisNopein
+   STA.L V2_DR_Nopeus
    CLC
    ADC.L V2_DR_Osa
    PHA
    AND.W #$00FF
    STA.L V2_DR_Osa
    PLA
    XBA
    AND.W #$00FF
    CLC
    ADC.W Enemy_YPosition
    STA.W Enemy_YPosition
    BMI .paluu
    CMP.W #!DR_SyoksynPohja
    BCC .paluu
    LDA.W #!DR_SyoksynPohja
    STA.W Enemy_YPosition
    LDA.W #V2_DR_F_Pohjalla
    STA.W DraygonBody_function
    LDA.W #!V2_DR_PohjallaAika
    STA.L V2_DR_Ajastin
    LDA.W #!V2_DR_TuliTomahdys          ; tykit ampuvat, kun pelaaja pääsee ampumaan pohjalla olevaa Draygonia
    STA.L V2_DR_Tuli
    LDA.W #$0018
    STA.W EarthquakeTimer
    LDA.W #$0014                        ; pystysuora tärinä
    STA.W EarthquakeType
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDA.L V2_Hiljaisuus                 ; raivon alun pimeys jatkuu
    BNE ++
+   JSL V2_ValoPaalle
++  LDX.W #$0006
-   PHX
    JSR V2_DR_LaskeAmmukset
    CPY.W #!V2_DR_AmmuksiaEnintaan-2    ; kummallekin tykille jää tilaa ampua heti roiskeen jälkeen
    BCS +
    LDA.L .kulmat,X
    LDY.W #!V2_DR_RoiskeNopeus
    LDX.W Enemy_XPosition
    STX.B DP_Temp12
    LDX.W #!DR_SyoksynPohja+$20
    STX.B DP_Temp14
    JSR V2_DR_UusiLima
+   PLX
    DEX
    DEX
    BPL -
    LDA.W #!DR_LimaAani
    JSL QueueSound_Lib2_Max6
  .paluu:
    RTL
  .kulmat:                              ; 0 = oikealle, $40 = ylös, $80 = vasemmalle
    dw $0010, $0024, $005C, $0070

V2_DR_Pohjalla:
    JSL V2_DR_Ristituli
    LDA.L V2_DR_Ajastin
    DEC
    STA.L V2_DR_Ajastin
    BNE +
    LDA.W #V2_DR_F_Nousee
    STA.W DraygonBody_function
+   RTL

V2_DR_Nousee:
    JSL V2_DR_Ristituli
    LDA.W Enemy_YPosition
    SEC
    SBC.W #!V2_DR_Nousu
    STA.W Enemy_YPosition
    BPL .paluu
    CMP.W #-$0050                       ; kokonaan pois kuvasta
    BCS .paluu
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .poistuu
    LDA.L V2_DR_Toinen
    EOR.W #$0001
    STA.L V2_DR_Toinen
    BEQ .poistuu
    JSR V2_DR_AloitaSyoksy
    RTL
  .poistuu:
    STZ.W DraygonBody_swoopYPositionIndex
    LDA.L DraygonBody_leftSideResetXPosition
    STA.W Enemy_XPosition
    LDA.L DraygonBody_resetYPosition
    STA.W Enemy_YPosition
    LDY.W #Function_DraygonBody_SwoopRight_Setup
    JSL GenerateRandomNumber
    AND.W #$0020
    BEQ +
    LDY.W #Function_DraygonBody_GoopRight_Setup
+   STY.W DraygonBody_function
  .paluu:
    RTL

; --- Lima ja sade ------------------------------------------------------------
; A = kulma, Y = nopeus, DP_Temp12 ja DP_Temp14 = paikka
V2_DR_UusiLima:
    STA.W EnemyProjectile_InitParam1
    TYA
    LDY.W #EnemyProjectile_DraygonGoop
    LDX.W EnemyIndex
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    RTS

V2_DR_Limasade:
    LDA.W Enemy_properties
    BIT.W #$0400                        ; Draygon jahtaa tai pitää Samusta otteessa: sade odottaa
    BNE .paluu
    LDA.W DraygonBody_function          ; syöksyssä sade veisi tykkien ammuspaikat
    CMP.W #V2_DR_F_Varoitus
    BEQ .paluu
    CMP.W #V2_DR_F_Putoaa
    BEQ .paluu
    CMP.W #V2_DR_F_Pohjalla
    BEQ .paluu
    LDA.L V2_DR_Sade
    DEC
    STA.L V2_DR_Sade
    BNE .paluu
    LDA.L V2_DR_Pisaroita
    BNE .pisara
    LDA.W #!V2_DR_Pisaroita             ; uusi sade alkaa
  .pisara:
    DEC
    STA.L V2_DR_Pisaroita
    BNE +
    LDA.W #!V2_DR_SadeVali
    BRA ++
+   LDA.W #!V2_DR_PisaraVali
++  STA.L V2_DR_Sade
    JSR V2_DR_LaskeAmmukset
    BCS .paluu
    JSL GenerateRandomNumber
    AND.W #$00FF
    CLC
    ADC.W Layer1XPosition
    CMP.W #!DR_LattiaVasen
    BCC .paluu
    CMP.W #!DR_LattiaOikea
    BCS .paluu
    STA.B DP_Temp12
    LDA.W Layer1YPosition
    CLC
    ADC.W #$0028                        ; HUDin alle
    STA.B DP_Temp14
    LDY.W #EnemyProjectile_V2Pisara
    LDX.W EnemyIndex
    LDA.W #$00C0
    STA.W EnemyProjectile_InitParam1
    LDA.W #!V2_DR_PisaraNopeus
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
  .paluu:
    RTS

; Palauttaa C = 1, jos ammuksia on jo enimmäismäärä: enemmästä peli hidastuisi. X säilyy, Y = ammuksia yhteensä.
V2_DR_LaskeAmmukset:
    PHX
    LDX.W #$0022
    LDY.W #$0000
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    INY
+   DEX
    DEX
    BPL -
    PLX
    CPY.W #!V2_DR_AmmuksiaEnintaan
    RTS

; Draygon sylkee limaa: C = 1, jos se jätetään väliin. X ja Y säilyvät.
V2_DR_MahtuukoLima:
    LDA.L BR_Vaikea
    CLC
    BEQ +
    PHY
    JSR V2_DR_LaskeAmmukset
    PLY
+   RTL

; Kun ammuksia on liikaa, yksi lattialla makaava lima häviää.
V2_DR_HarvennaLimat:
    LDA.W NMI_FrameCounter
    AND.W #$0003
    BNE .paluu
    JSR V2_DR_LaskeAmmukset
    BCC .paluu
    BEQ .paluu
    LDX.W #$0022                        ; X = ammus
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    LDA.W EnemyProjectile_PreInstructions,X
    CMP.W #V2_DR_LimaMakaa
    BEQ .loytyi
+   DEX
    DEX
    BPL -
  .paluu:
    RTS
  .loytyi:
    LDA.W #$0001
    STA.W EnemyProjectile_Var0,X
    RTS

; --- Tykit -------------------------------------------------------------------
; Pelin oma toiminto kutsuu tätä joka ruudulla hyökkäysten aikana. Vasen ja yksi oikea tykki ampuvat yhtä aikaa.
V2_DR_Ristituli:
    LDA.L V2_Pimea                      ; pimeässä ei näe, mistä tykit ampuvat: ne odottavat valoa ja vielä hetken
    BNE .odottaa
    LDA.L V2_Vaihe                      ; alkutanssin himmeässä valossa ne ovat myös hiljaa
    BNE +
    LDA.L V2_Askeleet
    CMP.W #!V2_DR_PimeysAlku
    BCC +
  .odottaa:
    LDA.L V2_DR_Tuli
    CMP.W #!V2_DR_TuliValossa
    BCS .paluu
    LDA.W #!V2_DR_TuliValossa
    STA.L V2_DR_Tuli
    RTL
+   LDA.L V2_DR_Tuli
    DEC
    STA.L V2_DR_Tuli
    BEQ .ampuu
    CMP.W #!V2_DR_TuliVaroitus
    BNE .paluu
    LDA.L V2_DR_Vuoro                   ; pöly paljastaa seuraavat tykit
    EOR.W #$0006
    TAX
    JSR V2_DR_TykinPoly
    LDX.W #$0000
    JSR V2_DR_TykinPoly
    RTL
  .ampuu:
    LDY.W #!V2_DR_TuliVali
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDY.W #!V2_DR_RaivoTuliVali
+   TYA
    STA.L V2_DR_Tuli
    LDA.L V2_DR_Vuoro
    EOR.W #$0006                        ; oikealla ylätykki (2) ja alatykki (4) vuorotellen
    STA.L V2_DR_Vuoro
    TAX
-   LDA.L DraygonBody_turret1DestroyedFlag+$04,X
    BNE .rikki                          ; ammusraja ei koske tykkejä: pöly on jo varoittanut laukauksesta
    PHX
    JSR V2_DR_TykinPaikka
    LDY.W #EnemyProjectile_DraygonWallTurret
    LDA.W #$0003
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    PLX
  .rikki:
    TXA
    BEQ .paluu
    LDX.W #$0000                        ; ja sitten vasen tykki
    BRA -
  .paluu:
    RTL

; X = tykki * 2. Säilyy.
V2_DR_TykinPaikka:
    LDA.L .x,X
    STA.B DP_Temp12
    LDA.L .y,X
    STA.B DP_Temp14
    RTS
  .x:
    dw $0034, $01CC, $01CC
  .y:
    dw $012F, $0101, $015E

; X = tykki * 2. Säilyy. Rikottu tykki ei ammu eikä pöllyä.
V2_DR_TykinPoly:
    LDA.L DraygonBody_turret1DestroyedFlag+$04,X
    BEQ V2_DR_Polya
    RTS
V2_DR_Polya:
    PHX
    JSR V2_DR_TykinPaikka
    LDA.W #$0015
    STA.B DP_Temp16
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
    PLX
    RTS

V2_DR_KorjaaTykit:
    LDX.W #(!DR_Tykkeja-1)*2
  .tykki:
    LDA.L DraygonBody_turret1DestroyedFlag+$04,X
    BNE .rikki
    STA.L V2_DR_Rikki,X
    BRA .seuraava
  .rikki:
    LDA.L V2_DR_Rikki,X
    INC
    CMP.W #!V2_DR_KorjausAika
    BCS .korjaa
    STA.L V2_DR_Rikki,X
    CMP.W #!V2_DR_KorjausAika-!V2_DR_KorjausVaroitus
    BCC .seuraava
    BIT.W #$000F
    BNE .seuraava
    JSR V2_DR_Polya                     ; varoitus
    BRA .seuraava
  .korjaa:
    LDA.W GrappleBeam_Function          ; Grapple voi olla kiinni tykissä: odota, että se irtoaa
    CMP.W #GrappleBeamFunction_Inactive
    BNE .seuraava
    LDA.W #$0000
    STA.L V2_DR_Rikki,X
    PHX
    JSL V2_DR_KorjaaTykki
    PLX
  .seuraava:
    DEX
    DEX
    BPL .tykki
    RTS
warnpc !ROM_V2_DR_85_Loppu+1

; === Tykkien PLM:t ===========================================================
org !ROM_V2_DR_84_Alku

; X = tykki * 2. Palauttaa rikotun tykin samaan tilaan kuin huoneeseen tultaessa.
V2_DR_KorjaaTykki:
    PHB
    PHK
    PLB
    TXA
    CLC
    ADC.W #DraygonBody_turret1DestroyedFlag+$04
    LDY.W #$004E
-   CMP.W PLM_Vars,Y
    BNE +
    LDX.W PLM_IDs,Y
    CPX.W #PLMEntries_DraygonCannonWithShieldFacingRight
    BEQ .oikealle
    CPX.W #PLMEntries_DraygonCannonWithShieldFacingLeft
    BEQ .vasemmalle
+   DEY
    DEY
    BPL -
    PLB
    RTL
  .oikealle:
    LDX.W #InstList_PLM_DraygonCannonWithShieldFacingRight_0
    BRA +
  .vasemmalle:
    LDX.W #InstList_PLM_DraygonCannonWithShieldFacingLeft_0
+   PHX
    STA.W PLM_RoomArgs,Y
    TAX
    LDA.W #$0000
    STA.L LowRAM,X
    JSR.W Setup_DraygonCannonWithShieldFacingRight
    PLA
    STA.W PLM_InstListPointers,Y
    TYX
    STZ.W PLM_Timers,X
    LDA.W #$0001
    STA.L PLMExtra_InstructionTimers,X
    PLB
    RTL
warnpc !ROM_V2_DR_84_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_DR_86_Alku

; Limasateen pisara: kuten Draygonin lima, mutta roikkuu ensin paikallaan.
EnemyProjectile_V2Pisara:
    dw InitAI_EnemyProjectile_DraygonGoop, V2_DR_Pisara, InstList_EnemyProjectile_DraygonGoop
    db 8, 8
    dw $D000, InstList_EnemyProjectile_DraygonGoop_Touch, InstList_EnemyProjectile_DraygonGoop_Shot

V2_DR_Pisara:
    INC.W EnemyProjectile_Var0,X        ; suoraan alas putoavan alipikselinopeus on 0, joten kenttä on vapaa
    LDA.W EnemyProjectile_Var0,X
    CMP.W #!V2_DR_PisaraOdottaa
    BCC +
    STZ.W EnemyProjectile_Var0,X
    LDA.W #V2_DR_Lima
    STA.W EnemyProjectile_PreInstructions,X
+   RTS

V2_DR_Lima:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W EnemyProjectile_YPositions,X
    CMP.W #!DR_LimanLattia
    BMI .tavallinen
    LDA.W EnemyProjectile_XPositions,X
    CMP.W #!DR_LattiaVasen
    BMI .tavallinen
    CMP.W #!DR_LattiaOikea
    BPL .tavallinen
    LDY.W #$0022                        ; montako limaa jo makaa lattialla
    STZ.B DP_Temp12
-   LDA.W EnemyProjectile_ID,Y
    BEQ +
    LDA.W EnemyProjectile_PreInstructions,Y
    CMP.W #V2_DR_LimaMakaa
    BNE +
    INC.B DP_Temp12
+   DEY
    DEY
    BPL -
    LDA.B DP_Temp12
    CMP.W #!V2_DR_LattiaLimoja
    BCS .pois
    LDA.W #!DR_LimanLattia
    STA.W EnemyProjectile_YPositions,X
    LDA.W #!V2_DR_LimanAika
    STA.W EnemyProjectile_Var0,X
    LDA.W #V2_DR_LimaMakaa
    STA.W EnemyProjectile_PreInstructions,X
    RTS
  .pois:
    STZ.W EnemyProjectile_ID,X
    RTS
  .tavallinen:
    JMP.W PreInstruction_EnemyProjectile_DraygonGoop

V2_DR_LimaMakaa:
    LDA.L V2_Vaihe
    CMP.W #$0003                        ; Draygon kuoli
    BEQ .pois
    DEC.W EnemyProjectile_Var0,X
    BEQ .pois
    JSR.W Delete_EnemyProjectile_IfPowerBombed
    JMP.W PreInstruction_EnemyProjectile_DraygonGoop+$06    ; osuma Samukseen ilman liikettä
  .pois:
    STZ.W EnemyProjectile_ID,X
    RTS
warnpc !ROM_V2_DR_86_Loppu+1
