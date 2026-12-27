; Vaikeutettu Mother Brain. Alkuperäiset hyökkäykset säilyvät, ja niiden väliin tulee kaksi uutta (V2_MB_Valitse).
; - Lasissa: huone on hämärä, ja se sammuu hetkeksi joka osumasta. Pomo nousee lattiasta pimeässä.
; - Rengasviuhka: suu vapisee ja huone sammuu. Ensimmäinen viuhka jättää aukon Samuksen kohdalle, toinen tähtää häneen.
; - Pyyhkäisevä säde: himmeä pisteviiva näyttää, kummasta reunasta säde lähtee. Toinen puoli huoneesta on turvassa.
; - Lattia aukeaa Samuksen alta samaan happoon, joka nousee lattiasta lasivaiheessa. Lohkot hehkuvat ennen sitä. Ne pysyvät
;   kiinteinä, joten aukkoon ei voi jäädä jumiin.
; - Raivossa huone pimenee, pommi lähtee renkaiden kanssa, säde palaa toiselta puolelta ja lattia aukeaa kahdesta kohdasta.
; - Kolmannessa vaiheessa on uutta vain rengasviuhka.

!MB_Kappale = 5
!MB_Kirkkaat = (1<<4)|(1<<5)            ; pomon vartalo ja huoneen lattia happoineen
!MB_LattiaRivi = 13
!MB_LattiaVasen = 5
!MB_LattiaOikea = 14
!MB_Happo = $0321                       ; lohkot 320 (hehku) ja 321 (happo) saavat V2_MB_Alusta:ssa uuden kuvan. Huone ei käytä niitä
!MB_HapponLaatta = $0064                ; niiden neljä laattaa: 2 hehkulle ja 2 hapolle
!MB_HapponKuvia = 5
!MB_HapponTahti = 10                    ; ruutuja kuvaa kohti, kuten huoneen omassa hapossa
!MB_LattianPinta = $00D8                ; tällä korkeudella ovat jalat, kun Samus seisoo lattialla
!MB_Paloja = 8                          ; säteen palat
!MB_SadeY = $00D4                       ; säteen pää lattialla
!MB_PaanKunto = Enemy_health+$40

V2_MB_Funktio    = !V2_PomonMuisti+$00  ; toiminto edellisellä ruudulla
V2_MB_Nousu      = !V2_PomonMuisti+$02  ; 1 = pomo nousee pimeässä
V2_MB_Kesken     = !V2_PomonMuisti+$04  ; viuhkan ruutuja enintään jäljellä, 0 = valmis
V2_MB_Lattia     = !V2_PomonMuisti+$06  ; ruutuja seuraavaan aukkoon
V2_MB_LattiaAuki = !V2_PomonMuisti+$08  ; ruutuja, jotka lattia vielä varoittaa tai on auki
V2_MB_SadeVaihe  = !V2_PomonMuisti+$0A  ; 0 = perääntyy, 1 = ampuu
V2_MB_SadePaalla = !V2_PomonMuisti+$0C  ; 0 = ei, 1 = varoittaa, 2 = polttaa
V2_MB_SadeAika   = !V2_PomonMuisti+$0E
V2_MB_SadeKohde  = !V2_PomonMuisti+$10  ; säteen pää lattialla, 1/16 pikseliä
V2_MB_SadeNopeus = !V2_PomonMuisti+$12
V2_MB_SadeKerrat = !V2_PomonMuisti+$14  ; pyyhkäisyjä jäljellä
V2_MB_SadePuoli  = !V2_PomonMuisti+$16  ; 0 = vasen, 1 = oikea
V2_MB_SadeAlkuX  = !V2_PomonMuisti+$18
V2_MB_SadeAlkuY  = !V2_PomonMuisti+$1A
V2_MB_Ohi        = !V2_PomonMuisti+$1C  ; 1 = toinen vaihe on voitettu. Välikohtauksessa peli palaa samaan muotoon täydellä kunnolla
V2_MB_SadeLuotu  = !V2_PomonMuisti+$1E  ; seuraava luotava pala * 2
V2_MB_SadeX      = !V2_PomonMuisti+$20  ; palojen paikat, 8 + 8
V2_MB_SadeYt     = !V2_PomonMuisti+$30
V2_MB_Jono       = !V2_PomonMuisti+$40  ; aukeavien lohkojen sarakkeet + 1, 0 = tyhjä paikka. Yksi lohko ruudussa
V2_MB_KuvaAika   = !V2_PomonMuisti+$4C  ; ruutuja hapon seuraavaan kuvaan
V2_MB_Kuva       = !V2_PomonMuisti+$4E  ; hapon kuva: kohta taulukossa V2_MB_HapponLaatat

; === Kytkennät ===============================================================
org EnemyHeaders_MotherBrainBody+$12    ; initAI
    dw V2_MB_Init
org EnemyHeaders_MotherBrainBody+$18    ; mainAI
    dw V2_MB_Main
org EnemyHeaders_MotherBrainBody+$1C    ; hurtAI
    dw V2_MB_Main
org Function_MotherBrainBody_Phase2_Thinking_standing       ; LDA.W Enemy[1].health : CMP.W #$1194
    JMP.W V2_MB_Ajattele
    NOP #3
org Function_MBBody_Phase3_Fighting_Main_lessThan80-3       ; LDY.W #InstList_MotherBrainHead_AttackingSamus_4OnionRings_Phase3
    JSR.W V2_MB_Vaihe3Renkaat

; Ennen vauvametroidia pomo ampuu, kunnes Samuksen energia on vähissä, ja arvioi joka ruudulla osuman vahingon samalla
; rutiinilla kuin oikeat osumat. V2:ssa vain ruudun ensimmäinen osuma sattuu, joten arvio ei saa viedä sen paikkaa.
org Function_MBBody_Phase2_FinishSamusOff_GetSamusToLowEnergy+$03   ; JSL.L Suit_Damage_Division
    JSL V2_MB_ArvioiVahinko
org Function_MBBody_Phase2_FinishSamusOff_GetSamusToLowEnergy+$1F
    JSL V2_MB_ArvioiVahinko

; === Pomon omassa pankissa ===================================================
org !ROM_V2_MB_Oma_Alku

V2_MB_Init:
    JSL InitAI_MotherBrainBody
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_MB_Alusta
+   RTL

V2_MB_Main:
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_MB_Ruutu
+   JMP.W MainAI_HurtAI_MotherBrainBody

V2_MB_Ajattele:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    JSL V2_MB_Valitse                   ; A = 0 tai uusi toiminto
    CMP.W #$0000
    BEQ .tavallinen
    STA.W MotherBrainBody_function
    CMP.W #V2_MB_F_Viuhka
    BNE .paluu
    LDA.W #V2_MB_L_Viuhka2
    JSR.W SetMotherBrainHeadInstList
  .paluu:
    RTS
  .tavallinen:
    LDA.W !MB_PaanKunto
    CMP.W #$1194
    JMP.W Function_MotherBrainBody_Phase2_Thinking_standing+$06

; Palauttaa Y = pään käskylista
V2_MB_Vaihe3Renkaat:
    LDY.W #InstList_MotherBrainHead_AttackingSamus_4OnionRings_Phase3
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #!V2_MB_ViuhkaEnintaan
    STA.L V2_MB_Kesken
    LDY.W #V2_MB_L_Viuhka3
+   RTS

; --- Arvot muuttujalle MotherBrainBody_function ------------------------------
V2_MB_F_Viuhka:
    LDA.L V2_MB_Kesken
    BNE V2_MB_Paluu
V2_MB_Loppu:
    LDA.W #$0001
    STA.L MotherBrainBody_enableNeckMovementFlag
    LDA.W #Function_MotherBrainBody_Phase2_Thinking
    STA.W MotherBrainBody_function
V2_MB_Paluu:
    RTS

V2_MB_F_Sade:
    LDA.L V2_MB_SadeVaihe
    BNE .ampuu
    LDY.W #$0008                        ; perääntyy samaan paikkaan kuin omaan säteeseensä
    LDA.W #$0028
    JSR.W MakeMotherBrainWalkBackwards
    BCC V2_MB_Paluu
    LDA.W #V2_MB_L_Suu
    JSR.W SetMotherBrainHeadInstList
    JSL V2_MB_AloitaSade
    RTS
  .ampuu:
    JSL V2_MB_SadeRuutu
    BCC V2_MB_Paluu
    LDA.W #InstList_MotherBrainHead_Neutral_Phase2_0
    JSR.W SetMotherBrainHeadInstList
    BRA V2_MB_Loppu

; --- Pään käskylistat --------------------------------------------------------
macro V2_MB_Viuhka(kiinni, raollaan, auki, lepo)
    dw Instruction_MotherBrainHead_DisableNeckMovement
    dw V2_MB_I_Merkki
    dw $0006,<kiinni>,$0006,<raollaan>,$0006,<kiinni>,$0006,<raollaan>
    dw $0006,<kiinni>,$0006,<raollaan>,$0006,<kiinni>,$0006,<raollaan>
    dw Instruction_MotherBrainHead_QueueSoundX_Lib2_Max6,$006F
    dw $0008,<auki>
    dw V2_MB_I_Viuhka,$0000
    dw Instruction_MotherBrainHead_QueueSoundX_Lib3_Max6,$0017
    dw !V2_MB_ViuhkaVali,<auki>
    dw V2_MB_I_Viuhka,$0002
    dw Instruction_MotherBrainHead_QueueSoundX_Lib3_Max6,$0017
    dw !V2_MB_ViuhkaVali,<auki>
    dw $0004,<raollaan>
    dw $0010,<kiinni>
    dw V2_MB_I_Valmis
    dw Instruction_MotherBrainHead_EnableNeckMovement_GotoX
    dw <lepo>
endmacro

V2_MB_L_Viuhka2:
    %V2_MB_Viuhka(Spritemaps_MotherBrain_2, Spritemaps_MotherBrain_3, Spritemaps_MotherBrain_4, InstList_MotherBrainHead_Neutral_Phase2_0)
V2_MB_L_Viuhka3:
    %V2_MB_Viuhka(Spritemaps_MotherBrain_8, Spritemaps_MotherBrain_9, Spritemaps_MotherBrain_A, InstList_MotherBrainHead_Neutral_Phase3_0)
V2_MB_L_Suu:
    dw Instruction_MotherBrainHead_DisableNeckMovement
    dw $0008,Spritemaps_MotherBrain_3
  .auki:
    dw $0040,Spritemaps_MotherBrain_4
    dw Instruction_MotherBrain_GotoX
    dw .auki

; X = käskylistan seuraava sana, säilyy
V2_MB_I_Merkki:
    PHX
    PHY
    LDA.W #!V2_MB_ViuhkaPimeys
    JSL V2_ValoPois
    PLY
    PLX
    RTS
V2_MB_I_Viuhka:
    PHY
    LDA.W $0000,X
    INX
    INX
    PHX
    JSL V2_MB_Viuhka
    PLX
    PLY
    RTS
V2_MB_I_Valmis:
    LDA.W #$0000
    STA.L V2_MB_Kesken
    RTS
warnpc !ROM_V2_MB_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_MB_85_Alku

V2_MB_Alusta:
    JSL V2_NollaaPomo
    LDA.W #!MB_Kirkkaat
    STA.L V2_Kirkkaat
    LDA.W #!V2_MB_Valo
    LDY.W #!V2_MB_RaivoValo
    JSL V2_ValoAlusta
    LDX.W #$000E
-   LDA.L .lohkot,X
    STA.L TileTable+((!MB_Happo-1)*8),X
    DEX
    DEX
    BPL -
    RTL
  .lohkot:                              ; ylempi puolikas on tyhjä. Paletti 0: huoneen happo käyttää samoja värejä, eivätkä ne himmene
    dw $0338,$0338,$2000|!MB_HapponLaatta,$2001|!MB_HapponLaatta
    dw $0338,$0338,$2002|!MB_HapponLaatta,$2003|!MB_HapponLaatta

V2_MB_ArvioiVahinko:
    JSL Suit_Damage_Division
    PHA
    LDA.L BR_Vaikea
    BEQ +
    LDA.W NMI_FrameCounter
    DEC
    STA.L V2_OsumaRuutu
+   PLA
    RTL

; Joka ruudulla ennen pomon omaa toimintoa.
V2_MB_Ruutu:
    JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    BEQ .esittely
    CMP.W #$0003
    BNE .taistelu
  .paluu:
    RTL

  .esittely:
    LDA.L MotherBrainBody_form
    BNE .lasiRikki
    LDA.L V2_Pimea
    BNE .paluu
    LDA.W Enemy_flashTimer+$40
    CMP.W #!V2_MB_OsumaVilkku
    BCC .paluu
    LDA.W #!V2_MB_OsumaPimeys
    JSL V2_ValoPois
    RTL
  .lasiRikki:
    CMP.W #$0002
    BCS .herasi
    LDA.L V2_MB_Nousu
    BNE .paluu
    LDA.W MotherBrainBody_function
    CMP.W #Function_MotherBrainBody_FakeDeath_Ascent_PauseForSuspense
    BNE .paluu
    LDA.W #$0001
    STA.L V2_MB_Nousu
    LDX.W #$00BE                        ; peli on vaihtanut huoneen värejä: laske himmennys uudestaan
-   LDA.L Palettes+$40,X
    STA.L TargetPalettes_BGP2,X
    DEX
    DEX
    BPL -
    LDA.W #!V2_MB_Valo
    LDY.W #!V2_MB_RaivoValo
    JSL V2_ValoAlusta
    LDA.W #$7FFF
    JSL V2_ValoPois
    RTL
  .herasi:
    LDA.W #$0001
    STA.L V2_Vaihe
    LDA.W #!V2_MB_Kunto
    STA.W !MB_PaanKunto
    LDA.W #!V2_MB_LattiaAlku
    STA.L V2_MB_Lattia
    JSL V2_ValoPaalle
    RTL

  .taistelu:
    LDA.L V2_MB_LattiaAuki              ; myös toisen vaiheen loputtua: viimeinen aukko sulkeutuu vasta sen jälkeen
    BEQ +
    DEC
    STA.L V2_MB_LattiaAuki
    JSR V2_MB_HapponKuva
+   LDA.L V2_MB_Kesken
    BEQ +
    DEC
    STA.L V2_MB_Kesken
+   LDA.L MotherBrainBody_form
    CMP.W #$0004
    BEQ .kolmas
    CMP.W #$0002
    BNE .paluu2
    LDA.L V2_MB_Ohi
    BNE .paluu2
    LDA.W !MB_PaanKunto
    BEQ .voitettu
    LDA.W MotherBrainBody_function
    CMP.L V2_MB_Funktio
    BEQ .sama
    STA.L V2_MB_Funktio
    CMP.W #Function_MotherBrainBody_Phase2_TryAttack
    BEQ +
    CMP.W #Function_MotherBrainBody_Phase2_FiringDeathBeam
    BNE .sama
+   LDA.L V2_Askeleet                   ; alkuperäisiä hyökkäyksiä edellisen uuden jälkeen
    INC
    STA.L V2_Askeleet
  .sama:
    LDA.L V2_Vaihe
    CMP.W #$0001
    BNE +
    LDA.W !MB_PaanKunto
    CMP.W #!V2_MB_RaivoRaja
    BCS +
    LDA.W #!V2_MB_RaivonHiljaisuus
    LDY.W #!MB_Kappale
    JSL V2_AloitaRaivo
    LDA.W #$0009                        ; raivo alkaa omalla hyökkäyksellä
    STA.L V2_Askeleet
+   JSR V2_MB_LattiaRuutu
  .paluu2:
    RTL
  .voitettu:
    LDA.W #$0001
    STA.L V2_MB_Ohi
    RTL

  .kolmas:
    LDA.W !MB_PaanKunto
    BEQ .kuoli
    LDA.L MotherBrainBody_disableAttacks    ; Hyper Beamin osuma keskeyttää viuhkan
    BNE .keskeytyi
    LDA.L V2_MB_Kesken
    BEQ .paluu2
    LDA.W MotherBrainBody_function
    CMP.W #Function_MBBody_Phase3_Fighting_AttackCooldown
    BNE .paluu2
    LDA.W #$0002                        ; seuraava hyökkäys odottaa viuhkan loppuun
    STA.W MotherBrainBody_functionTimer
    RTL
  .keskeytyi:
    LDA.W #$0000
    STA.L V2_MB_Kesken
    RTL
  .kuoli:
    JSL V2_PomoKuoli
    RTL

; Palauttaa A = uusi toiminto tai 0. Pomo seisoo ja miettii seuraavaa hyökkäystä.
V2_MB_Valitse:
    LDA.L V2_Vaihe
    BEQ .ei
    CMP.W #$0003
    BCS .ei
    EOR.W #$0003                        ; taistelussa 2 ja raivossa 1 alkuperäistä hyökkäystä välissä
    CMP.L V2_Askeleet
    BEQ +
    BCS .ei
+   LDA.W #$0000
    STA.L V2_Askeleet
    LDA.L V2_Hyokkays
    EOR.W #$0001
    STA.L V2_Hyokkays
    BEQ .viuhka
    LDA.L V2_MB_LattiaAuki              ; säteen väistämiseen tarvitaan ehjä lattia
    BNE .viuhka
    LDA.W #$0000
    STA.L V2_MB_SadeVaihe
    LDA.W #V2_MB_F_Sade
    RTL
  .viuhka:
    LDA.W #!V2_MB_ViuhkaEnintaan
    STA.L V2_MB_Kesken
    LDA.W #V2_MB_F_Viuhka
    RTL
  .ei:
    LDA.W #$0000
    RTL

; --- Rengasviuhka ------------------------------------------------------------
; A = 0: aukko Samuksen kohdalla, 2: keskimmäinen rengas tähtää Samukseen
V2_MB_Viuhka:
    PHA
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition+$40
    SBC.W #$000A
    STA.B DP_Temp12
    LDA.W SamusYPosition
    SEC
    SBC.W Enemy_YPosition+$40
    SBC.W #$0010
    STA.B DP_Temp14
    JSL CalculateAngleOf_12_14_Offset
    SEC
    SBC.W #$0080
    EOR.W #$FFFF
    INC
    STA.B DP_Temp16                     ; 0 = alas, $40 = oikealle
    PLX
    LDA.L .viuhkat,X
    TAX
  .rengas:
    LDA.L V2_MB_ViuhkaKulmat&$FF0000,X
    CMP.W #$7FFF
    BEQ .pommi
    CLC
    ADC.B DP_Temp16
    AND.W #$00FF
    CMP.W #!V2_MB_ViuhkaYlin
    BCS .ohi
    PHX
    LDY.W DP_Temp16
    PHY
    LDY.W #EnemyProjectile_MotherBrainOnionRings
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
    PLA
    STA.B DP_Temp16
    PLX
  .ohi:
    INX
    INX
    BRA .rengas
  .pommi:
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .valmis
    LDA.L MotherBrainBody_bombCounter
    BNE .valmis
    LDA.W #$0001
    LDY.W #EnemyProjectile_MotherBrainBomb
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
  .valmis:
    RTL
  .viuhkat:
    dw V2_MB_ViuhkaKulmat, V2_MB_ViuhkaKulmat_tahtaava
V2_MB_ViuhkaKulmat:
    dw -(!V2_MB_ViuhkaKulma*3), -!V2_MB_ViuhkaKulma, !V2_MB_ViuhkaKulma, !V2_MB_ViuhkaKulma*3, $7FFF
  .tahtaava:
    dw -(!V2_MB_ViuhkaKulma*2), 0, !V2_MB_ViuhkaKulma*2, $7FFF

; --- Pyyhkäisevä säde ---------------------------------------------------------
V2_MB_AloitaSade:
    LDA.W #$0001
    STA.L V2_MB_SadeVaihe
    LDY.W #$0001
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    INY
+   TYA
    STA.L V2_MB_SadeKerrat
    LDA.W Enemy_XPosition+$40
    CLC
    ADC.W #$0010
    STA.L V2_MB_SadeAlkuX
    LDA.W Enemy_YPosition+$40
    CLC
    ADC.W #$0008
    STA.L V2_MB_SadeAlkuY
    LDA.W #$0000                        ; säde lähtee siltä puolelta, jolla Samus on
    LDY.W SamusXPosition
    CPY.W #!V2_MB_SadeKeski
    BCC +
    INC
+   STA.L V2_MB_SadePuoli

V2_MB_SadeVaroita:
    LDA.W #!V2_MB_SadeVaroitus
    STA.L V2_MB_SadeAika
    JSL V2_ValoPois
    LDA.W #$0063
    JSL QueueSound_Lib2_Max6
    LDA.L V2_MB_SadePuoli
    ASL
    TAX
    LDA.L .alku,X
    STA.L V2_MB_SadeKohde
    LDA.L .nopeus,X
    STA.L V2_MB_SadeNopeus
    LDA.W #$0001
    STA.L V2_MB_SadePaalla
    LDA.W #$0000
    STA.L V2_MB_SadeLuotu
    JSR V2_MB_LaskeSade
    RTL
  .alku:
    dw !V2_MB_SadeVasenAlku*16, !V2_MB_SadeOikeaAlku*16
  .nopeus:
    dw (!V2_MB_SadeVasenLoppu-!V2_MB_SadeVasenAlku)*16/!V2_MB_SadeKesto
    dw -((!V2_MB_SadeOikeaAlku-!V2_MB_SadeOikeaLoppu)*16/!V2_MB_SadeKesto)

; Palauttaa C = 1, kun viimeinen pyyhkäisy on ohi.
V2_MB_SadeRuutu:
    LDA.L V2_MB_SadeLuotu               ; kaikki palat kerralla hidastaisivat peliä
    CMP.W #!MB_Paloja*2
    BCS +
    PHA
    INC
    INC
    STA.L V2_MB_SadeLuotu
    PLA
    LDY.W #V2_MB_Ammus_Sade
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
+
    LDA.L V2_MB_SadeAika
    DEC
    STA.L V2_MB_SadeAika
    BEQ .vaihtuu
    LDA.L V2_MB_SadePaalla
    CMP.W #$0002
    BNE .kesken
    LDA.L V2_MB_SadeKohde
    CLC
    ADC.L V2_MB_SadeNopeus
    STA.L V2_MB_SadeKohde
    JSR V2_MB_LaskeSade
  .kesken:
    CLC
    RTL
  .vaihtuu:
    LDA.L V2_MB_SadePaalla
    BEQ .tauko
    CMP.W #$0002
    BEQ .loppui
    INC
    STA.L V2_MB_SadePaalla
    LDA.W #!V2_MB_SadeKesto
    STA.L V2_MB_SadeAika
    STA.W EarthquakeTimer
    LDA.W #$0005
    STA.W EarthquakeType
    LDA.W #$0071
    JSL QueueSound_Lib2_Max6
    CLC
    RTL
  .loppui:
    LDA.W #$0000                        ; palat poistavat itsensä
    STA.L V2_MB_SadePaalla
    LDA.W #!V2_MB_SadeTauko
    STA.L V2_MB_SadeAika
    CLC
    RTL
  .tauko:
    LDA.L V2_MB_SadeKerrat
    DEC
    STA.L V2_MB_SadeKerrat
    BEQ .valmis
    LDA.L V2_MB_SadePuoli
    EOR.W #$0001
    STA.L V2_MB_SadePuoli
    JSL V2_MB_SadeVaroita
    CLC
    RTL
  .valmis:
    SEC
    RTL

; Palojen paikat tasavälein suusta lattialle. Seinän takana olevat siirretään pois kuvasta.
V2_MB_LaskeSade:
    LDA.L V2_MB_SadeAlkuX
    ASL #4
    STA.B DP_Temp12
    LDA.L V2_MB_SadeKohde
    SEC
    SBC.B DP_Temp12
    JSR .kahdeksasosa
    STA.B DP_Temp16                     ; askel vaakaan
    LDA.L V2_MB_SadeAlkuY
    ASL #4
    STA.B DP_Temp14
    LDA.W #!MB_SadeY*16
    SEC
    SBC.B DP_Temp14
    JSR .kahdeksasosa
    STA.B DP_Temp18                     ; ja alas
    LDX.W #$0000
  .pala:
    LDA.B DP_Temp14
    CLC
    ADC.B DP_Temp18
    STA.B DP_Temp14
    LSR #4
    STA.L V2_MB_SadeYt,X
    LDA.B DP_Temp12
    CLC
    ADC.B DP_Temp16
    STA.B DP_Temp12
    LSR #4
    CMP.W #!V2_MB_SadeSeina
    BCC +
    LDA.W #$0200
+   STA.L V2_MB_SadeX,X
    INX
    INX
    CPX.W #!MB_Paloja*2
    BNE .pala
    RTS
  .kahdeksasosa:
    CMP.W #$8000
    ROR
    CMP.W #$8000
    ROR
    CMP.W #$8000
    ROR
    RTS

; --- Lattia ------------------------------------------------------------------
V2_MB_LattiaRuutu:
    JSR .happo
    LDX.W #$000A                        ; jos kaikki lohkot vaihtaisivat kuvaa samalla ruudulla, peli hidastuisi
-   LDA.L V2_MB_Jono,X
    BNE .lohko
    DEX
    DEX
    BPL -
  .ajastimet:
    LDA.L V2_MB_Lattia
    BEQ .nyt
    DEC
    STA.L V2_MB_Lattia
    RTS
  .nyt:
    LDA.W MotherBrainBody_function
    CMP.W #V2_MB_F_Sade
    BEQ .paluu
    LDY.W #!V2_MB_LattiaVali
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDY.W #!V2_MB_RaivoLattiaVali
+   TYA
    STA.L V2_MB_Lattia
    LDA.W #!V2_MB_LattiaVaroitus*8+(!V2_MB_LattiaKesto*10)+8
    STA.L V2_MB_LattiaAuki
    LDA.W SamusXPosition
    LSR #4
    DEC
    JSR .rajaa
    TAY
    LDX.W #$0000
    JSR .avaa
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .paluu
    TYA
    CMP.W #!MB_LattiaVasen+4
    BCS +
    ADC.W #!V2_MB_ToinenAukko
    BRA ++
+   SBC.W #!V2_MB_ToinenAukko
++  JSR .rajaa
    LDX.W #$0006
  .avaa:                                ; A = vasen sarake, kolme lohkoa. X = paikka jonossa
    INC
    STA.L V2_MB_Jono,X
    INC
    STA.L V2_MB_Jono+2,X
    INC
    STA.L V2_MB_Jono+4,X
  .paluu:
    RTS
  .lohko:
    CLC
    ADC.W #!MB_LattiaRivi*64-1
    STA.W CurrentBlockIndex
    LDA.W #$0000
    STA.L V2_MB_Jono,X
    LDA.W #V2_MB_PLM_Aukko
    JSL Spawn_PLM_to_CurrentBlockIndex
    JMP .ajastimet
  .rajaa:
    BMI +
    CMP.W #!MB_LattiaVasen
    BCS ++
+   LDA.W #!MB_LattiaVasen
++  CMP.W #!MB_LattiaOikea-1
    BCC +
    LDA.W #!MB_LattiaOikea-2
+   RTS

  .happo:                               ; happo polttaa, kun jalat ovat auenneen lohkon päällä
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #!MB_LattianPinta
    BCC .paluu
    LDA.W SamusXPosition
    LSR #4
    CLC
    ADC.W #!MB_LattiaRivi*64
    AND.W #$03FF
    ASL
    TAX
    LDA.L LevelData,X
    AND.W #$03FF
    CMP.W #!MB_Happo
    BNE .paluu
    LDA.W PeriodicDamage
    CLC
    ADC.W #!V2_MB_HaponVahinko
    STA.W PeriodicDamage
    RTS

; Vie hapon liikkuvan kuvan näyttömuistiin. Joka ruudulla, koska tauko palauttaa huoneen omat laatat.
V2_MB_HapponKuva:
    LDA.L V2_MB_KuvaAika
    BNE +
    LDA.L V2_MB_Kuva
    CLC
    ADC.W #$0080
    CMP.W #!MB_HapponKuvia*$80
    BCC ++
    LDA.W #$0000
++  STA.L V2_MB_Kuva
    LDA.W #!MB_HapponTahti
+   DEC
    STA.L V2_MB_KuvaAika
    LDX.W VRAMWriteStack
    LDA.W #$0080
    STA.B VRAMWrite_size,X
    LDA.L V2_MB_Kuva
    CLC
    ADC.W #V2_MB_HapponLaatat
    STA.B VRAMWrite_src,X
    LDA.W #V2_MB_HapponLaatat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W #!MB_HapponLaatta*16
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    RTS

; Huoneen oman hapon kaksi pintalaattaa pelistä luettuna. Kuva on pikselin alempana, joten pinta jää juuri lattian alapuolelle.
; Hehkussa jokainen väri on askeleen tummempi (1 -> 2 -> 3).
macro V2_MB_Pintalaatta(lahde, hehku)
    dw $0000
    !i = 0
    while !i < 14
        if <hehku>
            db read1(<lahde>+!i+1),read1(<lahde>+!i)|read1(<lahde>+!i+1)
        else
            dw read2(<lahde>+!i)
        endif
        !i #= !i+2
    endif
    dw 0,0,0,0,0,0,0,0
endmacro
V2_MB_HapponLaatat:
!k = 0
while !k < !MB_HapponKuvia
    %V2_MB_Pintalaatta(AnimatedTiles_Acid_0+(!k*$40), 1)
    %V2_MB_Pintalaatta(AnimatedTiles_Acid_0+(!k*$40)+$10, 1)
    %V2_MB_Pintalaatta(AnimatedTiles_Acid_0+(!k*$40), 0)
    %V2_MB_Pintalaatta(AnimatedTiles_Acid_0+(!k*$40)+$10, 0)
    !k #= !k+1
endif
warnpc !ROM_V2_MB_85_Loppu+1

; === Lattian lohko ===========================================================
; Lohkon tyyppi ei muutu, joten sen päällä voi aina kävellä. Vain kuva vaihtuu.
org !ROM_V2_MB_84_Alku

V2_MB_PLM_Aukko:
    dw V2_MB_PLM_Alku, V2_MB_PLM_Lista

V2_MB_PLM_Alku:                         ; Y = PLM
    LDX.W PLM_BlockIndices,Y
    LDA.L LevelData,X
    STA.W PLM_Vars,Y
    AND.W #$03FF
    CMP.W #!MB_Happo-1                  ; toinen aukko on vielä auki
    BEQ .pois
    CMP.W #!MB_Happo
    BNE .paluu
  .pois:
    LDA.W #$0000
    STA.W PLM_IDs,Y
  .paluu:
    RTS

V2_MB_PLM_Lista:
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw Instruction_PLM_TimerEqualsY_8Bit : db !V2_MB_LattiaVaroitus
  .varoitus:
    dw $0004,V2_MB_Kuva_Hehku
    dw $0004,V2_MB_Kuva_Ehja
    dw Instruction_PLM_DecrementTimer_GotoYIfNonZero, .varoitus
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw $0004,V2_MB_Kuva_Hehku
    dw Instruction_PLM_TimerEqualsY_8Bit : db !V2_MB_LattiaKesto
  .auki:
    dw $000A,V2_MB_Kuva_Happo
    dw Instruction_PLM_DecrementTimer_GotoYIfNonZero, .auki
    dw $0004,V2_MB_Kuva_Hehku
    dw Instruction_PLM_DrawPLMBlock
    dw Instruction_PLM_Delete

V2_MB_Kuva_Ehja:   dw $0001,$1339,$0000
V2_MB_Kuva_Hehku:  dw $0001,$1000|(!MB_Happo-1),$0000
V2_MB_Kuva_Happo:  dw $0001,$1000|!MB_Happo,$0000
warnpc !ROM_V2_MB_84_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_MB_86_Alku

V2_MB_Ammus_Sade:
    dw V2_MB_SadeAlku, V2_MB_SadeLiike, V2_MB_SadeVaroitusLista
    db 6, 6
    dw $7000, $0000, InstList_EnemyProjectile_Delete

; Y = ammus. EnemyProjectile_InitParam0 = palan numero * 2
V2_MB_SadeAlku:
    LDA.W EnemyProjectile_InitParam0
    STA.W EnemyProjectile_Var0,Y
    LDA.W #$0000
    STA.W EnemyProjectile_Var1,Y
    LDA.W #$0400
    STA.W EnemyProjectile_GraphicsIndices,Y
    TYX
    BRA V2_MB_SadePaikka

; X = ammus
V2_MB_SadeLiike:
    LDA.L V2_MB_SadePaalla
    BNE +
    STZ.W EnemyProjectile_ID,X
    RTS
+   CMP.W #$0002
    BNE V2_MB_SadePaikka
    LDA.W EnemyProjectile_Var1,X
    BNE V2_MB_SadePaikka
    INC.W EnemyProjectile_Var1,X        ; varoitus vaihtuu säteeksi
    LDA.W #$5000|!V2_MB_SateenVahinko
    STA.W EnemyProjectile_Properties,X
    LDA.W #V2_MB_SadeLista
    STA.W EnemyProjectile_InstListPointers,X
    LDA.W #$0001
    STA.W EnemyProjectile_InstructionTimers,X
V2_MB_SadePaikka:
    PHX
    LDA.W EnemyProjectile_Var0,X
    TAX
    LDA.L V2_MB_SadeYt,X
    TAY
    LDA.L V2_MB_SadeX,X
    PLX
    STA.W EnemyProjectile_XPositions,X
    TYA
    STA.W EnemyProjectile_YPositions,X
    RTS

V2_MB_SadeVaroitusLista:
    dw $0003,EnemyProjSpritemaps_MotherBrainsRedBeam_0
    dw $0003,EnemyProjSpritemaps_Blank_Default
    dw Instruction_EnemyProjectile_GotoY, V2_MB_SadeVaroitusLista
V2_MB_SadeLista:
    dw $0002,EnemyProjSpritemaps_MotherBrainsRedBeam_1
    dw $0002,EnemyProjSpritemaps_MotherBrainsRedBeam_2
    dw $0002,EnemyProjSpritemaps_MotherBrainsRedBeam_3
    dw $0002,EnemyProjSpritemaps_MotherBrainsRedBeam_4
    dw Instruction_EnemyProjectile_GotoY, V2_MB_SadeLista
warnpc !ROM_V2_MB_86_Loppu+1
