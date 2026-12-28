; Vaikeutettu Crocomire. Alkutaistelu on alkuperäinen, ja siihen on lisätty:
; - Rynnäkkö: pomo jähmettyy ja tärisee, sitten se juoksee takaisin menetettyä matkaa. Osuma suuhun pysäyttää sen.
; - Sylki pomppii lattiasta ja katosta. Sen voi ampua.
; - Raivo alkaa, kun silta on lähellä: sylkyjä tulee kaksi peräkkäin.
; Voittoa ei kirjata sulamisesta: kun Samus on lähdössä, luuranko tulee seinän läpi ja taistelu jatkuu kahden ruudun areenalla
; (X = $200-$400).
; - Koko luuranko lyö ylhäältä (väistö kyykkyyn) tai alhaalta (väistö hyppäämällä) ja ryntää. Ryntäyksen voi pysäyttää ampumalla.
; - Kun luuranko hajoaa, pää nousee lentoon.
; - Luuranko ja pää näyttävät sitä hajonneemmilta, mitä vähemmän kuntoa on jäljellä. Osumakohdat eivät muutu.

!CR_Kappale = 5
!CR_Aani_Kuolo = $0025                  ; kirjasto 2
!CR_Aani_Murina = $002B
!CR_Aani_Huuto = $0074
!CR_Aani_Luut = $0075
!CR_Aani_Osuma = $0054
!CR_Aani_Lataus = $0020
!CR_Aani_Laser = $0067

!CR_SilmaX = -14                        ; silmäkuoppa pään keskipisteestä
!CR_SilmaY = -2

!CR_Lattialla = $007A                   ; luurangon Y, kun jalat ovat lattiassa
!CR_Vasen = $0238                       ; luurangon liikkumisalue
!CR_Oikea = $0378
!CR_IskunOikea = $03B0                  ; iskiessään se pääsee pidemmälle, jotta käsi yltää oikealle seinälle asti
!CR_PaanVasen = $0230                   ; pään liikkumisalueen reunat
!CR_PaanOikea = $03D0
!CR_Edessa = $0024                      ; vartalon etureuna, josta Samus ei pääse ohi
!CR_Lyontimatka = $00A0
!CR_IskunRako = $0050
!CR_Nakyvissa = $0010                   ; isku alkaa vasta, kun keskikohta on näin paljon kuvan sisällä

; Tilat, V2_CR_Tilat
!CR_Seisoo = $00
!CR_Varoittaa = $02
!CR_Iskee = $04
!CR_RyntVaro = $06
!CR_Ryntaa = $08
!CR_Peruuttaa = $0A
!CR_Hajoaa = $0C                        ; tästä alkaen Samus pääsee vapaasti ohi
!CR_Makaa = $0E                         ; tästä alkaen on vain pää
!CR_Nousee = $10
!CR_Lentaa = $12
!CR_Tahtaa = $14
!CR_Ampuu = $16
!CR_SyoksyVaro = $18
!CR_Syoksyy = $1A
!CR_Kuolee = $1C

; Pään asento: kiertoa 90 astetta, 180 astetta ja peilaus
!CR_K90 = $0001
!CR_K180 = $0002
!CR_Peili = $0004

!CR_LaattaPaa = $01A0                   ; pään laatat spritetaulukossa
!CR_LaattaKierto = $0160                ; samat käännettyinä vartalon laattojen paikalla
!CR_LaattaOmat = $01E0
!CR_Puskuri = $7E2000                   ; pomon taustakartta, jota ei enää tarvita

V2_CR_Tila       = !V2_PomonMuisti+$00  ; V2_CR_Tilat
V2_CR_Ajastin    = !V2_PomonMuisti+$02
V2_CR_Vaurio     = !V2_PomonMuisti+$04  ; vahinko nykyisen tilan aikana
V2_CR_Toinen     = !V2_PomonMuisti+$06  ; 1: isku on jo sarjan toinen
V2_CR_EdKuolo    = !V2_PomonMuisti+$08  ; kuolinkohtauksen vaihe edellisellä ruudulla
V2_CR_Kaannetty  = !V2_PomonMuisti+$0A  ; montako pään laattaa on käännetty, x 4
V2_CR_Ladattu    = !V2_PomonMuisti+$0C  ; montako tavua on viety näytönohjaimelle
V2_CR_Asento     = !V2_PomonMuisti+$0E  ; pään asento
V2_CR_KohdeX     = !V2_PomonMuisti+$10  ; paikka, johon pää lentää
V2_CR_KohdeY     = !V2_PomonMuisti+$12
V2_CR_NopeusX    = !V2_PomonMuisti+$14  ; 256 = pikseli ruudussa
V2_CR_NopeusY    = !V2_PomonMuisti+$16
V2_CR_Vuoro      = !V2_PomonMuisti+$18  ; joka kolmas hyökkäys on syöksy
V2_CR_LaserX     = !V2_PomonMuisti+$1A  ; laserin kärki, 16 = pikseli
V2_CR_LaserY     = !V2_PomonMuisti+$1C
V2_CR_LaserDX    = !V2_PomonMuisti+$1E  ; suunta: neljän pikselin askel
V2_CR_LaserDY    = !V2_PomonMuisti+$20
V2_CR_LaserPituus = !V2_PomonMuisti+$22 ; 0 = ei laseria
V2_CR_Rynnakko   = !V2_PomonMuisti+$24  ; ruutuja rynnäkön ennakkomerkin alkuun, sitten negatiivisena sen vaihe
V2_CR_EdToiminto = !V2_PomonMuisti+$26  ; alkutaistelun toiminto edellisellä ruudulla
V2_CR_Sylky      = !V2_PomonMuisti+$28  ; 1: toinen sylky on jo menossa
V2_CR_LuuVaihe   = !V2_PomonMuisti+$2A  ; luurangon ulkonäkö: 0 = ehjä, 1-3 = halkeamat, 4 = pää käännetty, 5-6 = pään lisähalkeamat
V2_CR_LuuLista   = !V2_PomonMuisti+$2C  ; vaiheen seuraava laatta listalla, 0 = kaikki on piirretty
V2_CR_SiruAika   = !V2_PomonMuisti+$2E  ; ruutuja, jotka sirut vielä näkyvät

; === Kytkennät ===============================================================
org EnemyHeaders_Crocomire+$12          ; initAI
    dw V2_CR_InitHyppy
org EnemyHeaders_Crocomire+$18          ; mainAI
    dw V2_CR_MainHyppy
org EnemyHeaders_Crocomire+$20          ; aika on pysähdyksissä. Alkuperäisellä pomolla ei ole tätä
    dw V2_CR_AikaSeisHyppy

org CrocomireHurtFlashHandling_palette  ; LDX.W #$000E
    JMP.W V2_CR_Palautus
org PreInstruction_EnemyProjectile_CrocomiresProjectile_Fired+$03       ; BCS .delete : JSR Move_Vertically : BCC .return
    JMP.W V2_CR_SylkyLiikkuu

; === Pomppiva sylky ==========================================================
org !ROM_V2_CR_86_Alku

; C = osuiko sylky sivusuunnassa. Pomppimaton sylky liikkuu kuten alkuperäinen. EnemyProjectile_Var1 = pomppuja.
V2_CR_SylkyLiikkuu:
    BCS .pois
    LDA.L BR_Vaikea
    BEQ .liiku
    LDA.W EnemyProjectile_Var1,X
    BEQ .liiku
    LDA.W EnemyProjectile_YVelocity,X   ; ensimmäisen pompun jälkeen painovoima vetää
    CLC
    ADC.W #!V2_CR_SylkyPaino
    STA.W EnemyProjectile_YVelocity,X
  .liiku:
    JSR.W Move_EnemyProjectile_Vertically
    BCC .paluu
    LDA.L BR_Vaikea
    BEQ .pois
    INC.W EnemyProjectile_Var1,X
    LDA.W EnemyProjectile_Var1,X
    CMP.W #!V2_CR_SylkyPomput+1
    BCS .pois
    LDA.W EnemyProjectile_YVelocity,X
    BMI .katosta
    LDA.W #-!V2_CR_SylkyPomppu
    BRA +
  .katosta:
    LDA.W #$0080
+   STA.W EnemyProjectile_YVelocity,X
  .paluu:
    RTS
  .pois:
    STZ.W EnemyProjectile_ID,X
    RTS
warnpc !ROM_V2_CR_86_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_CR_85_Alku

V2_CR_Init:
    JSL InitAI_Crocomire
    LDA.L BR_Vaikea
    BEQ +
    LDA.W Crocomire_deathSequenceIndex
    BNE +
    JSL V2_NollaaPomo
    LDA.W #1<<7
    STA.L V2_Kirkkaat
    LDA.W #!V2_CR_Valo
    LDY.W #!V2_CR_RaivoValo
    JSL V2_ValoAlusta
    LDA.W #$0001
    STA.L V2_Vaihe
    LDA.W #!V2_CR_RynnakkoVali
    STA.L V2_CR_Rynnakko
+   RTL

; Devmoden START IN RAGE: taistelu alkaa luurangosta. Kutsutaan kerran taistelun alussa. Sulaminen ohitetaan, ja alkuperäinen
; koodi jatkaa kohdasta, jossa pomo on vajonnut happoon. Luuranko tulee seinän läpi, kun Samus menee vasemmalle.
V2_CR_SuoraanLuurankoon:
    LDA.W #$0002                        ; raivo on alkanut: devmode ei enää laske kuntoa
    STA.L V2_Vaihe
    LDA.W #$003A
    STA.W Crocomire_deathSequenceIndex
    LDA.W #$0240                        ; vain hetki happojoessa
    STA.W Enemy_XPosition
    LDA.W #$0118
    STA.W Enemy_YPosition
    LDA.W Enemy_properties
    ORA.W #$0C00                        ; aineeton, ja liikkuu myös kuvan ulkopuolella
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40          ; kieli piiloon
    ORA.W #$0500
    STA.W Enemy_properties+$40
    LDA.W #$0010
    STA.W Enemy_YHitboxRadius
    LDA.W #InstList_Crocomire_Melting2_TopRow   ; kuten sulaneella: vanha lista piirtäisi vartalon takaisin taustalle
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    RTL

; X = 0, DB = $A4
V2_CR_Main:
    LDA.L BR_Vaikea
    BNE +
  .alkuperainen:
    JML MainAI_Crocomire
+   LDA.L V2_Vaihe
    BEQ .alkuperainen                   ; pomo oli kuollut jo huoneeseen tultaessa
    JSL V2_ValoRuutu
    LDA.W Crocomire_deathSequenceIndex
    BNE +
    JSR V2_CR_Alkutaistelu
    LDA.W #$0000
+   CMP.W #$003E
    BEQ .odottaa
    CMP.W #$0048
    BNE +
    JSL V2_CR_KaannaLaatta
    JSL V2_CR_Halkeile
    JML V2_CR_Luuranko
+   JSL MainAI_Crocomire
    LDA.W Crocomire_deathSequenceIndex
    CMP.L V2_CR_EdKuolo
    BEQ .paluu
    STA.L V2_CR_EdKuolo
    CMP.W #$0058
    BEQ .hiljaista
    CMP.W #$0044
    BEQ .seinaHajosi
    CMP.W #$0048
    BNE .paluu
    JML V2_CR_LuurankoAlkaa

  .hiljaista:                           ; pomo suli, mutta voittoa ei tule
    LDA.W #$7FFF
    LDY.W #!CR_Kappale
    JSL V2_Hiljenna
    RTL

  .seinaHajosi:
    LDA.W #$0001
    STA.L V2_ValoTaso
    JSL V2_ValoPaalle
    LDA.W #$0001
    LDY.W #!CR_Kappale
    JSL V2_Hiljenna
  .paluu:
    RTL

; Samus on lähdössä joko vasemmalle tai kattoluukusta. Alkuperäisen vaiheen $3E tilalla, mutta areena on kahden ruudun levyinen.
  .odottaa:
    LDA.W SamusXPosition
    CMP.W #$0280
    BCC .tulee
    CMP.W #$0350
    BCC .paluu
    CMP.W #$03B0
    BCS .paluu
    LDA.W SamusYPosition
    CMP.W #$0070
    BCS .paluu
  .tulee:
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$0101
    STA.L Scrolls+2
    LDA.W #$0100
    STA.L Scrolls+4
    JSL Spawn_Hardcoded_PLM
    db $40, $03
    dw PLMEntries_createCrocomireInvisibleWall
    LDA.W Enemy_properties
    AND.W #$7FFF
    ORA.W #$0C00                        ; aineeton, ja liikkuu myös kuvan ulkopuolella
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40
    ORA.W #$0500
    STA.W Enemy_properties+$40
    LDA.W #$0004
    STA.W Crocomire_rumbleIndex
    STZ.W Crocomire_rumblingYOffset
    LDA.W #$000A
    STA.W Crocomire_timer102E
    LDA.W #$0001
    STA.W Crocomire_rumblingYOffsetDelta
    STZ.W Crocomire_fightFlags
    LDA.W #$0038
    STA.W Enemy_YHitboxRadius
    LDA.W #$0040
    STA.W Crocomire_deathSequenceIndex
    STA.L V2_CR_EdKuolo
    RTL


; --- Alkutaistelu ----------------------------------------------------------------
!CR_Eteen = $0006                       ; Crocomire_fightFunctionIndex
!CR_Sylkee = $0008

V2_CR_Alkutaistelu:
    LDA.L V2_Vaihe
    DEC
    BNE +
    JSR V2_CR_RaivoonkoNyt
    BRA ++
+   JSR V2_CR_ToinenSylky
++
    LDA.L V2_CR_Rynnakko
    BMI .kesken
    LDA.W Crocomire_fightFunctionIndex
    CMP.W #!CR_Eteen
    BNE .paluu
    LDA.L V2_CR_Rynnakko
    BEQ +
    DEC
    STA.L V2_CR_Rynnakko
    RTS
+   LDA.W Enemy_XPosition               ; Samukselle jää aina tilaa perääntyä
    CMP.W #!V2_CR_RynnakkoRaja
    BCC .paluu
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    LDA.W #-!V2_CR_RynnakkoVaro-!V2_CR_RynnakkoAika
    STA.L V2_CR_Rynnakko
  .paluu:
    RTS
  .kesken:
    INC
    STA.L V2_CR_Rynnakko
    BEQ .loppu
    CMP.W #-!V2_CR_RynnakkoAika
    BCS .juoksee
    INC.W Enemy_instTimer               ; seisoo ja tärisee
    LSR
    BCS +
    INC.W Enemy_XPosition
    INC.W Enemy_XPosition
+   DEC.W Enemy_XPosition
    LDA.W #$0001
    STA.W EarthquakeType
    LDA.W #$0004
    STA.W EarthquakeTimer
    RTS
  .juoksee:
    LDA.W Crocomire_fightFunctionIndex  ; osuma tai seinän läheisyys lopettaa rynnäkön
    CMP.W #!CR_Eteen
    BEQ +
    CMP.W #!CR_Sylkee                   ; satunnainen sylky ei
    BNE .loppu
    LDA.W #!CR_Eteen
    STA.W Crocomire_fightFunctionIndex
    LDA.W #InstList_Crocomire_StepForward+$02
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
+
    DEC.W Enemy_XPosition
    LDA.W Enemy_instTimer
    CMP.W #$0003
    BCC .paluu
    LDA.W #$0002
    STA.W Enemy_instTimer
    RTS
  .loppu:
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ +
    LDA.W #!V2_CR_RynnakkoVali
    BRA ++
+   LDA.W #!V2_CR_RynnakkoRaivo
++  STA.L V2_CR_Rynnakko
    RTS

V2_CR_RaivoonkoNyt:
    LDA.W Enemy_XPosition
    CMP.W #!V2_CR_RaivoRaja
    BCC .paluu
    LDA.W #!V2_CR_RaivonHiljaisuus
    LDY.W #!CR_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
  .paluu:
    RTS

; Raivossa jokaista sylkyä seuraa heti toinen, jos pomoon ei osuta.
V2_CR_ToinenSylky:
    LDA.W Crocomire_fightFunctionIndex
    CMP.L V2_CR_EdToiminto
    BEQ .paluu
    TAX
    LDA.L V2_CR_EdToiminto
    TAY
    TXA
    STA.L V2_CR_EdToiminto
    CPY.W #!CR_Sylkee
    BNE .paluu
    CMP.W #!CR_Eteen
    BNE .nollaa
    LDA.L V2_CR_Sylky
    BNE .nollaa
    INC
    STA.L V2_CR_Sylky
    LDA.W #!CR_Sylkee
    STA.W Crocomire_fightFunctionIndex
    STA.L V2_CR_EdToiminto
    STZ.W Crocomire_projectileCounter
    LDA.W #InstList_Crocomire_ProjectileAttack_0
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    RTS
  .nollaa:
    LDA.W #$0000
    STA.L V2_CR_Sylky
  .paluu:
    RTS

print "V2_CR pankki 85 loppuu: ", pc
warnpc !ROM_V2_CR_85_Loppu+1

; === Lentävä pää =============================================================
org !ROM_V2_CR_89_Alku

; Piirtää pään suoraan spriteiksi annetussa asennossa. Osat luetaan pelin omasta kuviosta ja kierretään keskipisteen ympäri.
V2_CR_PiirraPaa:
    PHB
    PEA.W $A4A4
    PLB
    PLB
    LDY.W #16*5
  .osa:
    LDA.W Spritemap_CrocomireCorpse_0+$02,Y
    PHA
    ASL                                 ; C = koko
    LDA.W #$0008
    BCC +
    ASL
+   STA.B DP_Temp1E                     ; osan leveys
    PLA
    AND.W #$01FF
    CMP.W #$0100
    BCC +
    ORA.W #$FE00
+   STA.B DP_Temp12                     ; x
    LDA.W Spritemap_CrocomireCorpse_0+$04,Y
    AND.W #$00FF
    CMP.W #$0080
    BCC +
    ORA.W #$FF00
+   STA.B DP_Temp14                     ; y
    LDA.W Spritemap_CrocomireCorpse_0+$05,Y
    STA.B DP_Temp16                     ; laatta ja kääntö sivusuunnassa ($4000)
    LDA.L V2_CR_Asento
    BIT.W #!CR_K90
    BEQ .ei90
    LDA.B DP_Temp16
    SEC
    SBC.W #!CR_LaattaPaa-!CR_LaattaKierto
    EOR.W #$C000
    STA.B DP_Temp16
    LDX.B DP_Temp12
    LDA.B DP_Temp14
    JSR .vasta
    STA.B DP_Temp12
    STX.B DP_Temp14
  .ei90:
    LDA.L V2_CR_Asento
    BIT.W #!CR_K180
    BEQ .ei180
    LDA.B DP_Temp12
    JSR .vasta
    STA.B DP_Temp12
    LDA.B DP_Temp14
    JSR .vasta
    STA.B DP_Temp14
    LDA.B DP_Temp16
    EOR.W #$C000
    STA.B DP_Temp16
    LDA.L V2_CR_Asento
  .ei180:
    BIT.W #!CR_Peili
    BEQ .eiPeilia
    LDA.B DP_Temp12
    JSR .vasta
    STA.B DP_Temp12
    LDA.B DP_Temp16
    EOR.W #$4000
    STA.B DP_Temp16
  .eiPeilia:
    LDA.W Enemy_flashTimer
    BIT.W #$0002
    BEQ +
    LDA.B DP_Temp16                     ; osuma välkkyy
    AND.W #$F1FF
    STA.B DP_Temp16
+   LDA.B DP_Temp12
    CLC
    ADC.W Enemy_XPosition
    STA.B DP_Temp12
    LDA.B DP_Temp14
    CLC
    ADC.W Enemy_YPosition
    STA.B DP_Temp14
    JSR V2_CR_Sprite
    TYA
    SEC
    SBC.W #$0005
    TAY
    BMI +
    JMP .osa
+
    PLB
    RTS
  .vasta:                               ; A = -A - leveys
    CLC
    ADC.B DP_Temp1E
    EOR.W #$FFFF
    INC
    RTS

; Lisää spriten: $12, $14 = paikka huoneessa (vasen yläkulma), $16 = laatta ja ominaisuudet, $1E = leveys 8 tai 16. Y säilyy.
V2_CR_Sprite:
    LDX.W OAMStack
    CPX.W #$0200
    BCS .paluu
    LDA.B DP_Temp14
    SEC
    SBC.W Layer1YPosition
    CMP.W #$00E0
    BCS .paluu
    STA.B DP_Temp1A
    LDA.B DP_Temp12
    SEC
    SBC.W Layer1XPosition
    CMP.W #$0100
    BCC +
    CMP.W #$FFF1
    BCC .paluu
+   AND.W #$01FF
    STA.B DP_Temp18
    SEP #$20
    STA.W OAMLow,X
    LDA.B DP_Temp1A
    STA.W OAMLow+1,X
    REP #$20
    LDA.B DP_Temp16
    STA.W OAMLow+2,X
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp1A
    LDA.B DP_Temp18
    BIT.W #$0100
    BEQ +
    LDA.B (DP_Temp1A)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp1A)
+   LDA.B DP_Temp1E
    CMP.W #$0010
    BNE +
    LDA.B (DP_Temp1A)
    ORA.L MapOfOAMIndex_sizeBit,X
    STA.B (DP_Temp1A)
+   INX #4
    STX.W OAMStack
  .paluu:
    RTS

; --- Laser ---------------------------------------------------------------------
; Silmän paikka: asento on tähdätessä perusasento tai sen peilikuva.
V2_CR_Silma:
    LDA.L V2_CR_Asento
    BIT.W #!CR_Peili
    BNE +
    LDA.W #!CR_SilmaX
    BRA ++
+   LDA.W #-!CR_SilmaX
++  CLC
    ADC.W Enemy_XPosition
    ASL #4
    STA.L V2_CR_LaserX
    LDA.W Enemy_YPosition
    CLC
    ADC.W #!CR_SilmaY
    ASL #4
    STA.L V2_CR_LaserY
    RTS

; Suunta silmästä Samukseen, neljän pikselin askelina.
V2_CR_Tahtaa:
    JSR V2_CR_Silma
    LSR #4
    STA.B DP_Temp14
    LDA.W SamusYPosition
    SEC
    SBC.B DP_Temp14
    STA.B DP_Temp14
    LDA.L V2_CR_LaserX
    LSR #4
    STA.B DP_Temp12
    LDA.W SamusXPosition
    SEC
    SBC.B DP_Temp12
    STA.B DP_Temp12
    JSL CalculateAngleOf_12_14_Offset
    AND.W #$00FF
    ASL
    TAX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    JSR .neljasosa
    STA.L V2_CR_LaserDX
    LDA.L SineCosineTables_NegativeCosine_SignExtended,X
    JSR .neljasosa
    STA.L V2_CR_LaserDY
    RTS
  .neljasosa:
    CMP.W #$8000
    ROR
    CMP.W #$8000
    ROR
    RTS

; Piirtää laatan A kohtaan $20, $22 (16 = pikseli), jos se on areenalla. Palauttaa C = 1, jos se on ulkopuolella.
V2_CR_LaserPala:
    STA.B DP_Temp16
    LDA.W #$0008
    STA.B DP_Temp1E
    LDA.B DP_Temp22
    LSR #4
    CMP.W #$0030
    BCC .ulkona
    CMP.W #$00B2
    BCS .ulkona
    SBC.W #$0003                        ; C = 0: vähentää neljä
    STA.B DP_Temp14
    LDA.B DP_Temp20
    LSR #4
    CMP.W #$0204
    BCC .ulkona
    CMP.W #$03FC
    BCS .ulkona
    SBC.W #$0003
    STA.B DP_Temp12
    JSR V2_CR_Sprite
    CLC
    RTS
  .ulkona:
    SEC
    RTS

; Tähtäysviiva: pisteitä 24 pikselin välein, vilkkuu.
V2_CR_PiirraTahtays:
    LDA.L V2_CR_LaserX
    STA.B DP_Temp20
    LDA.L V2_CR_LaserY
    STA.B DP_Temp22
    LDY.W #$0010
  .piste:
    LDA.L V2_CR_LaserDX
    ASL
    CLC
    ADC.L V2_CR_LaserDX
    ASL
    CLC
    ADC.B DP_Temp20
    STA.B DP_Temp20
    LDA.L V2_CR_LaserDY
    ASL
    CLC
    ADC.L V2_CR_LaserDY
    ASL
    CLC
    ADC.B DP_Temp22
    STA.B DP_Temp22
    LDA.W #$2200|(!CR_LaattaOmat+2)
    JSR V2_CR_LaserPala
    BCS .paluu
    DEY
    BNE .piste
  .paluu:
    RTS

; Silmän leimahdus: neljä peilattua neljännestä.
V2_CR_PiirraSilma:
    LDA.W #$0008
    STA.B DP_Temp1E
    LDY.W #$0006
-   LDA.L V2_CR_LaserX
    LSR #4
    CLC
    ADC.W .x,Y
    STA.B DP_Temp12
    LDA.L V2_CR_LaserY
    LSR #4
    CLC
    ADC.W .y,Y
    STA.B DP_Temp14
    LDA.W .laatta,Y
    STA.B DP_Temp16
    JSR V2_CR_Sprite
    DEY
    DEY
    BPL -
    RTS
  .x:
    dw -8, 0, -8, 0
  .y:
    dw -8, -8, 0, 0
  .laatta:
    dw $2200|(!CR_LaattaOmat+1), $6200|(!CR_LaattaOmat+1), $A200|(!CR_LaattaOmat+1), $E200|(!CR_LaattaOmat+1)

; Laser etenee kaksi askelta ruudussa ja venyy täyteen pituuteensa.
V2_CR_Laser:
    LDA.L V2_CR_LaserPituus
    BEQ V2_CR_PiirraLaser_paluu
    LDY.W #!V2_CR_LaserAskelia
  .askel:
    LDA.L V2_CR_LaserX
    CLC
    ADC.L V2_CR_LaserDX
    STA.L V2_CR_LaserX
    LDA.L V2_CR_LaserY
    CLC
    ADC.L V2_CR_LaserDY
    STA.L V2_CR_LaserY
    LDA.L V2_CR_LaserPituus
    CMP.W #!V2_CR_LaserPituus
    BCS +
    INC
    STA.L V2_CR_LaserPituus
+   DEY
    BNE .askel
; Piirretään kärjestä taaksepäin.
V2_CR_PiirraLaser:
    LDA.L V2_CR_LaserPituus
    BEQ .paluu
    LDA.L V2_CR_LaserX
    STA.B DP_Temp20
    LDA.L V2_CR_LaserY
    STA.B DP_Temp22
    LDA.L V2_CR_LaserPituus
    TAY
    STZ.B DP_Temp24                     ; näkyviä paloja
  .pala:
    LDA.W #$2200|!CR_LaattaOmat
    JSR V2_CR_LaserPala
    BCS .ulkona
    INC.B DP_Temp24
    JSR V2_CR_LaserOsuuko
  .ulkona:
    LDA.B DP_Temp20
    SEC
    SBC.L V2_CR_LaserDX
    STA.B DP_Temp20
    LDA.B DP_Temp22
    SEC
    SBC.L V2_CR_LaserDY
    STA.B DP_Temp22
    DEY
    BNE .pala
    LDA.B DP_Temp24
    BNE .paluu
    LDA.W #$0000                        ; koko säde on mennyt seinään
    STA.L V2_CR_LaserPituus
  .paluu:
    RTS

; Osuuko laserin pala ($20, $22) Samukseen?
V2_CR_LaserOsuuko:
    LDA.W SamusInvincibilityTimer
    ORA.W TimeIsFrozenFlag
    BNE .paluu
    LDA.B DP_Temp20
    LSR #4
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W SamusXRadius
    BCS .paluu
    LDA.B DP_Temp22
    LSR #4
    SEC
    SBC.W SamusYPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W SamusYRadius
    BCS .paluu
    PHY
    LDY.W #$0000
    LDA.L V2_CR_LaserDX
    BMI +
    INY                                 ; säde kulkee oikealle
+   LDA.W #!V2_CR_LaserVahinko
    JSL V2_SatutaSamusta
    PLY
  .paluu:
    RTS

; Varatankki täyttyy tai X-Ray on käytössä: pomon oma rutiini ei kulje, mutta itse piirretty pää, tähtäys ja laser näkyvät.
V2_CR_AikaSeis:
    LDA.L BR_Vaikea
    BEQ .paluu
    LDA.L V2_CR_Tila
    CMP.W #!CR_Makaa
    BCC .paluu
    LDA.W Crocomire_deathSequenceIndex
    CMP.W #$0048
    BNE .paluu
    PHB
    PHK
    PLB
    LDA.L V2_CR_Tila
    CMP.W #!CR_Tahtaa
    BNE +
    LDA.L V2_CR_Ajastin
    CMP.W #!V2_CR_TahtaysLukko
    BCC .viiva
    BIT.W #$0004
    BEQ +
  .viiva:
    JSR V2_CR_PiirraSilma
    JSR V2_CR_PiirraTahtays
+   JSR V2_CR_PiirraLaser
    JSR V2_CR_PiirraPaa
    PLB
  .paluu:
    RTL

; --- Pään toiminta ---------------------------------------------------------------
; Kutsutaan joka ruudulla, kun tila on vähintään !CR_Hajoaa. Ajastin on jo vähennetty.
V2_CR_PaaRuutu:
    PHB
    PHK
    PLB
    LDA.L V2_CR_Tila
    SEC
    SBC.W #!CR_Hajoaa
    TAX
    JSR.W (.tilat,X)
    LDA.L V2_CR_Tila
    CMP.W #!CR_Makaa
    BCC .paluu
    LDA.W Crocomire_deathSequenceIndex  ; kuoleman jälkeen pään piirtää alkuperäinen koodi
    CMP.W #$0048
    BNE .paluu
    JSR V2_CR_Laser
    JSR V2_CR_PiirraPaa
  .paluu:
    PLB
    RTL
  .tilat:
    dw V2_CR_T_Hajoaa, V2_CR_T_Makaa, V2_CR_T_Nousee, V2_CR_T_Lentaa, V2_CR_T_Tahtaa, V2_CR_T_Ampuu, V2_CR_T_SyoksyVaro
    dw V2_CR_T_Syoksyy, V2_CR_T_Kuolee

; A = ajastin, X = tila
V2_CR_PaaTila:
    STA.L V2_CR_Ajastin
    TXA
    STA.L V2_CR_Tila
    RTS

V2_CR_T_Hajoaa:
    LDA.W Enemy_instList
    CMP.W #InstList_CrocomireCorpse_Skeleton_1
    BCC .paluu
    LDA.W Enemy_XPosition               ; hajonnut luuranko päättyy pelkkään päähän, joka on tässä kohdassa
    CLC
    ADC.W #$0040
    STA.W Enemy_XPosition
    LDA.W Enemy_YPosition
    CLC
    ADC.W #$0015
    STA.W Enemy_YPosition
    LDA.W #V2_CR_L_Paa
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
    LDX.W #$001E
-   LDA.W .varit,X
    STA.L Palettes_SpriteP1,X
    DEX
    DEX
    BPL -
    LDA.W #$0000
    STA.L V2_CR_Asento
    STA.L V2_CR_NopeusX
    STA.L V2_CR_NopeusY
    JSR V2_CR_Pudotukset
    LDA.W #!V2_CR_Hiljaisuus-40
    JSL V2_ValoPois
    LDA.W #!V2_CR_Hiljaisuus
    LDY.W #!CR_Kappale
    JSL V2_Hiljenna
    LDA.W #!V2_CR_Hiljaisuus
    LDX.W #!CR_Makaa
    JMP V2_CR_PaaTila
  .paluu:
    LDA.W Enemy_XPosition               ; pää ei saa jäädä alueensa ulkopuolelle
    CMP.W #!CR_PaanOikea-$40+1
    BCC +
    DEC.W Enemy_XPosition
+   RTS
  .varit:                               ; laser
    dw $0000, $7FFF, $3BFF, $0D7F, $0000, $0000, $0000, $0000
    dw $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000

; Luurangosta jää tarvikkeita päätä vastaan.
V2_CR_Pudotukset:
    LDY.W #!V2_CR_Pudotuksia
-   PHY
    JSL GenerateRandomNumber
    AND.W #$007F
    CLC
    ADC.W Enemy_XPosition
    SEC
    SBC.W #$0070
    STA.B DP_Temp12
    LDA.W RandomNumberSeed
    XBA
    AND.W #$001F
    CLC
    ADC.W #$0080
    STA.B DP_Temp14
    LDA.W #EnemyHeaders_Crocomire
    JSL Spawn_Enemy_Drops
    PLY
    DEY
    BNE -
    RTS

; Hiljaisuus. Lopussa pää nytkähtelee.
V2_CR_T_Makaa:
    JSL V2_CR_LataaLaatat
    LDA.L V2_CR_Ajastin
    BEQ .ylos
    CMP.W #40
    BCS .paluu
    LSR
    BCS .paluu
    LSR
    BCS +
    INC.W Enemy_XPosition
    BRA .paluu
+   DEC.W Enemy_XPosition
  .paluu:
    RTS
  .ylos:
    LDA.W #!V2_CR_PaaKunto
    STA.W Enemy_health
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    LDA.W #64
    LDX.W #!CR_Nousee
    JMP V2_CR_PaaTila

V2_CR_T_Nousee:
    DEC.W Enemy_YPosition
    LDY.W #$0007
    JSR V2_CR_Pyorita
    LDA.L V2_CR_Ajastin
    BNE V2_CR_T_Makaa_paluu
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
V2_CR_AlaLentaa:
    JSL GenerateRandomNumber            ; Samuksen viereen, puoli arvotaan
    AND.W #$001F
    CLC
    ADC.W #$0048
    STA.L V2_CR_KohdeY
    LDA.W RandomNumberSeed
    BIT.W #$0010                        ; alin bitti vuorottelee
    BEQ .vasemmalle
    LDA.W SamusXPosition
    CLC
    ADC.W #!V2_CR_PaaVieressa
    CMP.W #!CR_PaanOikea
    BCC .aseta
  .vasemmalle:
    LDA.W SamusXPosition
    SEC
    SBC.W #!V2_CR_PaaVieressa
    CMP.W #!CR_PaanVasen
    BCS .aseta
    LDA.W SamusXPosition
    CLC
    ADC.W #!V2_CR_PaaVieressa
  .aseta:
    STA.L V2_CR_KohdeX
    JSR V2_CR_KohdeKuvaan
    LDA.W #!V2_CR_LentoAika
    LDX.W #!CR_Lentaa
    JMP V2_CR_PaaTila

; Pää ei jää lentäessään kuvan ulkopuolelle.
V2_CR_KohdeKuvaan:
    LDA.W Layer1XPosition
    CLC
    ADC.W #$0034
    CMP.L V2_CR_KohdeX
    BCS +
    ADC.W #$0098
    CMP.L V2_CR_KohdeX
    BCS ++
+   STA.L V2_CR_KohdeX
++  RTS

; Vaihtaa asentoa joka (Y+1). ruutu, Y = 1, 3, 7... Suunta on lentosuunta.
V2_CR_Pyorita:
    TYA
    AND.W NMI_FrameCounter
    BNE .paluu
    LDA.L V2_CR_Asento
    AND.W #$0003
    TAX
    LDA.L V2_CR_NopeusX
    BMI +
    INX #2
+   DEX
    TXA
    AND.W #$0003
    STA.L V2_CR_Asento
  .paluu:
    RTS

; Kiihdyttää kohti kohdetta ja liikkuu.
V2_CR_T_Lentaa:
    LDY.W #$0003
    JSR V2_CR_Pyorita
    JSR V2_CR_KohdeKuvaan
    LDA.L V2_CR_KohdeX
    CMP.W Enemy_XPosition
    LDA.L V2_CR_NopeusX
    JSR .kiihdyta
    STA.L V2_CR_NopeusX
    LDA.L V2_CR_KohdeY
    CMP.W Enemy_YPosition
    LDA.L V2_CR_NopeusY
    JSR .kiihdyta
    STA.L V2_CR_NopeusY
    JSR V2_CR_LiikutaPaata
    LDA.L V2_CR_Ajastin
    BNE .paluu
    LDA.W Enemy_XPosition               ; hyökkää vain, kun pää on kokonaan kuvassa
    SEC
    SBC.W Layer1XPosition
    CMP.W #$002C
    BCC .paluu
    CMP.W #$00D5
    BCS .paluu
    LDA.L V2_CR_Vuoro
    INC
    CMP.W #$0003
    BCC +
    LDA.W #$0000
+   STA.L V2_CR_Vuoro
    BEQ .syoksy
    LDA.W #!V2_CR_TahtaysAika
    LDX.W #!CR_Tahtaa
    JMP V2_CR_PaaTila
  .syoksy:
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    LDA.W #!V2_CR_SyoksyVaro
    LDX.W #!CR_SyoksyVaro
    JMP V2_CR_PaaTila
  .paluu:
    RTS
  .kiihdyta:                            ; C = 1: kohde on suuremmassa koordinaatissa. Väärään suuntaan jarruttaa tuplasti
    BCC .taakse
    ADC.W #!V2_CR_PaaKiihtyvyys-1
    BMI .jarruta
    CMP.W #!V2_CR_PaaNopein
    BCC +
    LDA.W #!V2_CR_PaaNopein
+   RTS
  .jarruta:
    CLC
    ADC.W #!V2_CR_PaaKiihtyvyys
    RTS
  .taakse:
    SBC.W #!V2_CR_PaaKiihtyvyys-1
    BPL .jarrutaTaakse
    CMP.W #-!V2_CR_PaaNopein
    BCS +
    LDA.W #-!V2_CR_PaaNopein
+   RTS
  .jarrutaTaakse:
    SEC
    SBC.W #!V2_CR_PaaKiihtyvyys
    RTS

; Liikuttaa päätä. Palauttaa C = 1, jos areenan reuna tuli vastaan.
V2_CR_LiikutaPaata:
    LDA.L V2_CR_NopeusX
    STA.B DP_Temp12
    LDX.W #$0000
    JSR .akseli
    CMP.W #!CR_PaanVasen
    BCS +
    LDA.W #!CR_PaanVasen
    INC.B DP_Temp14
+   CMP.W #!CR_PaanOikea
    BCC +
    LDA.W #!CR_PaanOikea
    INC.B DP_Temp14
+   STA.W Enemy_XPosition
    LDA.B DP_Temp14
    PHA
    LDA.L V2_CR_NopeusY
    STA.B DP_Temp12
    LDX.W #$0004
    JSR .akseli
    CMP.W #$0040
    BCS +
    LDA.W #$0040
    INC.B DP_Temp14
+   CMP.W #$0094
    BCC +
    LDA.W #$0094
    INC.B DP_Temp14
+   STA.W Enemy_YPosition
    PLA
    CLC
    ADC.B DP_Temp14
    CMP.W #$0001
    RTS
  .akseli:                              ; X = 0 tai 4 (x- tai y-akseli). Palauttaa uuden paikan
    STZ.B DP_Temp14
    XBA
    AND.W #$FF00
    CLC
    ADC.W Enemy_XSubPosition,X
    STA.W Enemy_XSubPosition,X
    PHP
    LDA.B DP_Temp12
    XBA
    AND.W #$00FF
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   PLP
    ADC.W Enemy_XPosition,X
    RTS

; Pää pysähtyy, silmä syttyy ja katkoviiva näyttää suunnan. Suunta lukittuu ennen laukausta.
V2_CR_T_Tahtaa:
    LDA.L V2_CR_NopeusX
    JSR .puolita
    STA.L V2_CR_NopeusX
    LDA.L V2_CR_NopeusY
    JSR .puolita
    STA.L V2_CR_NopeusY
    JSR V2_CR_LiikutaPaata
    LDA.L V2_CR_Ajastin
    BEQ .laukaus
    CMP.W #!V2_CR_TahtaysLukko
    BCC .piirra                         ; suunta on lukossa: viiva palaa koko ajan
    LDX.W #$0000                        ; katse Samukseen
    LDA.W SamusXPosition
    CMP.W Enemy_XPosition
    BCS +
    LDX.W #!CR_Peili
+   TXA
    STA.L V2_CR_Asento
    JSR V2_CR_Tahtaa
    LDA.L V2_CR_Ajastin
    CMP.W #!V2_CR_TahtaysAika-2
    BNE +
    LDA.W #!CR_Aani_Lataus
    JSL QueueSound_Lib2_Max6
+   LDA.L V2_CR_Ajastin
    BIT.W #$0004
    BEQ .paluu
  .piirra:
    JSR V2_CR_PiirraSilma
    JMP V2_CR_PiirraTahtays
  .paluu:
    RTS
  .puolita:
    CMP.W #$8000
    ROR
    BPL +
    CMP.W #$FFFF
    BNE +
    INC
+   RTS
  .laukaus:
    JSR V2_CR_Silma
    LDA.W #$0001
    STA.L V2_CR_LaserPituus
    LDA.W #!CR_Aani_Laser
    JSL QueueSound_Lib2_Max6
    LDA.W #24
    LDX.W #!CR_Ampuu
    JMP V2_CR_PaaTila

V2_CR_T_Ampuu:
    LDA.L V2_CR_Ajastin
    BNE .paluu
    LDA.L V2_CR_LaserPituus
    BNE .paluu
    LDA.L V2_CR_Toinen                  ; vähissä voimissa kaksi laukausta peräkkäin
    BNE .lentoon
    LDA.W Enemy_health
    CMP.W #!V2_CR_PaaRaivo
    BCS .lentoon
    LDA.W #$0001
    STA.L V2_CR_Toinen
    LDA.W #!V2_CR_TahtaysToinen
    LDX.W #!CR_Tahtaa
    JMP V2_CR_PaaTila
  .lentoon:
    LDA.W #$0000
    STA.L V2_CR_Toinen
    JMP V2_CR_AlaLentaa
  .paluu:
    RTS

; Pää nousee ylös nopeasti pyörien ja syöksyy sitten siihen, missä Samus oli. Ylhäältä alkavan syöksyn ehtii aina väistää.
V2_CR_T_SyoksyVaro:
    LDA.W Enemy_YPosition
    CMP.W #$0051
    BCC +
    SBC.W #$0002
    STA.W Enemy_YPosition
+
    LDY.W #$0001
    JSR V2_CR_Pyorita
    LDA.L V2_CR_Ajastin
    BEQ .lahtee
    CMP.W #!V2_CR_SyoksyLukko
    BNE .paluu
    JSR V2_CR_Tahtaa                    ; kohde lukittuu ennen lähtöä
    LDA.L V2_CR_LaserDX                 ; 64 = neljä pikseliä
    JSR .nopeus
    STA.L V2_CR_NopeusX
    LDA.L V2_CR_LaserDY
    JSR .nopeus
    STA.L V2_CR_NopeusY
    RTS
  .lahtee:
    LDA.W #80
    LDX.W #!CR_Syoksyy
    JMP V2_CR_PaaTila
  .nopeus:
    ASL #!V2_CR_SyoksyNopeus
  .paluu:
    RTS

V2_CR_T_Syoksyy:
    LDY.W #$0001
    JSR V2_CR_Pyorita
    JSR V2_CR_LiikutaPaata
    BCS .osui
    LDA.L V2_CR_Ajastin
    BNE V2_CR_T_SyoksyVaro_paluu
  .lentoon:
    JMP V2_CR_AlaLentaa
  .osui:
    LDA.W #$0014
    STA.W EarthquakeType
    LDA.W #$0010
    STA.W EarthquakeTimer
    LDA.W #!CR_Aani_Kuolo
    JSL QueueSound_Lib2_Max6
    LDA.W #$0000
    STA.L V2_CR_NopeusX
    STA.L V2_CR_NopeusY
    BRA .lentoon

; Pää räjähtelee, putoaa ja jää lattialle. Vasta nyt voitto kirjataan (alkuperäiset vaiheet $4A-$50).
V2_CR_T_Kuolee:
    LDA.L V2_CR_Ajastin
    BEQ .loppu
    AND.W #$0007
    BNE +
    JSR .rajahdys
+   LDA.L V2_CR_Ajastin
    CMP.W #40
    BCS .paluu
    LDA.W Enemy_YPosition
    CMP.W #$008F
    BCS .paluu
    ADC.W #$0003
    STA.W Enemy_YPosition
  .paluu:
    RTS
  .loppu:
    LDA.W #$008F
    STA.W Enemy_YPosition
    LDA.W #InstList_CrocomireCorpse_Skeleton_Dead
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    LDA.W #$0101
    STA.L Scrolls+4
    JSL Spawn_Hardcoded_PLM
    db $40, $03
    dw PLMEntries_clearCrocomireInvisibleWall
    LDA.W #!CR_Aani_Kuolo
    JSL QueueSound_Lib2_Max6
    LDA.W #$004A
    STA.W Crocomire_deathSequenceIndex
    RTS
  .rajahdys:
    JSL GenerateRandomNumber
    AND.W #$003F
    CLC
    ADC.W Enemy_XPosition
    SEC
    SBC.W #$0020
    STA.B DP_Temp12
    LDA.W RandomNumberSeed
    XBA
    AND.W #$001F
    CLC
    ADC.W Enemy_YPosition
    SEC
    SBC.W #$0010
    STA.B DP_Temp14
    LDA.W #$001D
    LDY.W #EnemyProjectile_MiscDust
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
    LDA.W #!CR_Aani_Kuolo
    JSL QueueSound_Lib2_Max6
    RTS

; Kunto loppui: luuranko hajoaa tai pää kuolee.
V2_CR_KuntoLoppui:
    LDA.L V2_CR_Tila
    CMP.W #!CR_Hajoaa
    BCS .paa
    LDA.W #$0014
    STA.W EarthquakeType
    LDA.W #$0030
    STA.W EarthquakeTimer
    LDA.W #InstList_CrocomireCorpse_Skeleton_FallsApart_0+$28
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    LDA.W #$0000
    LDX.W #!CR_Hajoaa
    JSR V2_CR_PaaTila
    RTL
  .paa:
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
    LDA.W #$0000
    STA.L V2_CR_LaserPituus
    JSL V2_PomoKuoli
    LDA.W #90
    LDX.W #!CR_Kuolee
    JSR V2_CR_PaaTila
    RTL
macro CR_Valkaise()
    LDA.W OAMLow+3+!CR_Sprite,X
    AND.B #$0E
    CMP.B #7<<1
    BEQ ?valkoinen
    CMP.B #1<<1
    BNE ?ohi
?valkoinen:
    LDA.W OAMLow+3+!CR_Sprite,X
    AND.B #$F1
    STA.W OAMLow+3+!CR_Sprite,X
?ohi:
    !CR_Sprite #= !CR_Sprite+4
endmacro

; Luurangon osuma välähtää kuten muilla pomoilla: joka toinen ruutupari paletilla 0. Peli tekisi sen itse, mutta luurangon osiin
; paletti (1 ja 7) on kirjoitettu kiinteästi, joten se vaihdetaan vasta valmiista spriteistä. Taistelussa näitä kahta palettia
; käyttää vain luuranko. Värejä ei muuteta, joten mitään ei tarvitse palauttaa.
; EnemyGraphicsDrawnHook: kutsutaan joka ruudulla, kun kaikki on piirretty. Huoneen vaihto poistaa sen.
V2_CR_Valahdys:
    LDA.W Enemy_flashTimer
    BEQ .paluu
    LDA.W NumberOfTimesMainEnemyRoutineExecuted
    BIT.W #$0002
    BEQ .paluu
    LDA.L V2_CR_Tila                    ; pää piirtää välähdyksensä itse
    CMP.W #!CR_Hajoaa
    BCS .paluu
    LDX.W #$0000
  .nelja:                               ; auki kirjoitettuna, koska spritejä on noin 70 ja ruudussa on vähän aikaa jäljellä
    SEP #$20
!CR_Sprite = 0
rep 4 : %CR_Valkaise()
    REP #$21
    TXA
    ADC.W #4*4
    TAX
    CPX.W OAMStack
    BCC .nelja
  .paluu:
    RTL
print "V2_CR pankki 89 loppuu: ", pc
warnpc !ROM_V2_CR_89_Loppu+1

; Kääntää laatan myötäpäivään taso kerrallaan. X = laatan paikka lähteessä ja Y = puskurissa tavuina. Päättyy RTS:ään.
macro CR_KaannaLaatta(lahde)
    PHB
    PEA.W !CR_Puskuri>>8&$FF00|(!CR_Puskuri>>16)
    PLB
    PLB
    LDA.W #$0004
    STA.B DP_Temp1C
?taso:
    SEP #$20
    !i = 0
    while !i < 8
        LDA.L <lahde>+(!i*2),X
        STA.B DP_Temp12+!i
        !i #= !i+1
    endif
    LDA.B #$08
    STA.B DP_Temp1E
    PHY
?rivi:
    !i = 7
    while !i >= 0
        ASL.B DP_Temp12+!i
        ROL
        !i #= !i-1
    endif
    STA.W !CR_Puskuri&$FFFF,Y
    INY
    INY
    DEC.B DP_Temp1E
    BNE ?rivi
    PLY
    REP #$20
    INX
    INY
    LDA.B DP_Temp1C
    CMP.W #$0003
    BNE ?ohi
    TXA                                 ; tasot 2 ja 3 ovat 16 tavun päässä
    CLC
    ADC.W #$000E
    TAX
    TYA
    CLC
    ADC.W #$000E
    TAY
?ohi:
    DEC.B DP_Temp1C
    BNE ?taso
    PLB
    RTS
endmacro

; Laatan rivi: maski A = musta halkeama (väri 15), B = tumma reuna (väri 11), molemmat = pala puuttuu (väri 0). Läpinäkyvään
; kohtaan ei piirretä mitään. X = laatan paikka tiedostossa Tiles_Crocomire, Y = paikka puskurissa. DB = $7E
macro CR_HalkaiseRivi(rivi)
    LDA.W !CR_Maski+(<rivi>*2)
    BNE ?halki
    LDA.L Tiles_Crocomire+(<rivi>*2),X
    STA.W !CR_Haljennut+(<rivi>*2),Y
    LDA.L Tiles_Crocomire+(<rivi>*2)+$10,X
    STA.W !CR_Haljennut+(<rivi>*2)+$10,Y
    BRA ?valmis
?halki:
    SEP #$20
    LDA.L Tiles_Crocomire+(<rivi>*2),X
    ORA.L Tiles_Crocomire+(<rivi>*2)+1,X
    ORA.L Tiles_Crocomire+(<rivi>*2)+$10,X
    ORA.L Tiles_Crocomire+(<rivi>*2)+$11,X
    STA.B DP_Temp12                     ; luuta
    AND.W !CR_Maski+(<rivi>*2)
    STA.B DP_Temp13
    LDA.B DP_Temp12
    AND.W !CR_Maski+(<rivi>*2)+1
    STA.B DP_Temp14
    ORA.B DP_Temp13
    EOR.B #$FF
    STA.B DP_Temp15                     ; ennallaan
    LDA.B DP_Temp13
    EOR.B DP_Temp14
    STA.B DP_Temp16                     ; tasot 0, 1 ja 3
    AND.B DP_Temp13
    STA.B DP_Temp17                     ; taso 2: vain musta
    LDA.L Tiles_Crocomire+(<rivi>*2),X
    AND.B DP_Temp15
    ORA.B DP_Temp16
    STA.W !CR_Haljennut+(<rivi>*2),Y
    LDA.L Tiles_Crocomire+(<rivi>*2)+1,X
    AND.B DP_Temp15
    ORA.B DP_Temp16
    STA.W !CR_Haljennut+(<rivi>*2)+1,Y
    LDA.L Tiles_Crocomire+(<rivi>*2)+$10,X
    AND.B DP_Temp15
    ORA.B DP_Temp17
    STA.W !CR_Haljennut+(<rivi>*2)+$10,Y
    LDA.L Tiles_Crocomire+(<rivi>*2)+$11,X
    AND.B DP_Temp15
    ORA.B DP_Temp16
    STA.W !CR_Haljennut+(<rivi>*2)+$11,Y
    REP #$20
?valmis:
endmacro

; === Luurangon halkeamat =====================================================
; Kun kunto alittaa rajan, luurangon laatat piirretään uudestaan muutama ruudussa: pelin alkuperäinen laatta luetaan ROMista,
; siihen lisätään oma maski (tyokalut/luuranko.py) ja tulos viedään näytönohjaimelle. Maskit ovat kertyviä, joten jokainen
; laatta on aina ehjä kuva, eikä mikään vilku. Kun laatat vaihtuvat, kaikki asennot ja hajoaminen muuttuvat samalla.
org !ROM_V2_CR_Luu_Alku

!CR_Maski = $7E2900                     ; vuorossa olevan laatan maski, 16 tavua. Käännetty pää on $7E2000-27FF
!CR_Haljennut = $7E2910                 ; valmiit laatat, 32 tavua kukin
!CR_Kierretty = $0A00                   ; ja käännetty laatta, paikka !CR_Puskurissa
!CR_Laattoja = 3                        ; laattoja ruudussa. Käännettäviä vain yksi, koska niissä on kaksinkertainen työ
!CR_KaantoVaihe = 4                     ; pää näyttää tässä samalta kuin edellisessä: vain käännetyt laatat vaihtuvat

!CR_Siruja = 6
!CR_SiruX = $7E2A40                     ; 16 = pikseli, kuten laserissa
!CR_SiruY = $7E2A50
!CR_SiruDX = $7E2A60
!CR_SiruDY = $7E2A70
!CR_SiruKesto = 48
!CR_SiruPaino = 5
!CR_SiruLattia = $00B0*16
!CR_LaattaSirut = $01CC                 ; neljä sirun kuvaa. Luurangon ja pään aikana mikään muu ei käytä näitä
!CR_Aani_Murtuu = $0075

; Joka ruudulla luurangon ja pään aikana.
V2_CR_Halkeile:
    PHB
    PHX
    PHK
    PLB
    JSR V2_CR_Sirut
    LDA.L V2_CR_LuuLista
    BNE .piirra
    JSR .tavoite
    CMP.L V2_CR_LuuVaihe
    BEQ .paluu
    BCC .paluu                          ; kunto ei kasva takaisin
    STA.B DP_Temp12
    LDA.L V2_CR_LuuVaihe                ; vaihe kerrallaan: jokaisen vaiheen listassa ovat vain siinä muuttuvat laatat
    INC
    STA.L V2_CR_LuuVaihe
    CMP.W #!CR_KaantoVaihe
    BEQ +
    CMP.B DP_Temp12                     ; sirut ja ääni vain kerran, vaikka osuma vie monen rajan yli
    BNE +
    JSR V2_CR_SirutLentoon
+   LDA.L V2_CR_LuuVaihe
    ASL
    TAX
    LDA.W .listat-2,X
    STA.L V2_CR_LuuLista
  .piirra:
    LDX.W #$0000
    LDA.L V2_CR_LuuVaihe
    CMP.W #!CR_KaantoVaihe
    BCS .viimeinen
-   PHX
    JSR V2_CR_PiirraLaatta
    PLX
    BCS .paluu
    TXA
    CLC
    ADC.W #$0020
    TAX
    CPX.W #(!CR_Laattoja-1)*$20
    BCC -
  .viimeinen:
    JSR V2_CR_PiirraLaatta
  .paluu:
    PLX
    PLB
    RTL
  .listat:
    dw V2_CR_Lista1, V2_CR_Lista2, V2_CR_Lista3, V2_CR_Lista4, V2_CR_Lista5, V2_CR_Lista6

; Palauttaa A:ssa vaiheen, joka vastaa kuntoa.
  .tavoite:
    LDA.L V2_CR_Tila
    CMP.W #!CR_Hajoaa
    BCS .hajonnut
    LDA.W Enemy_health
    LDX.W #$0000
    CMP.W #!V2_CR_LuuHalki1+1
    BCS +
    INX
    CMP.W #!V2_CR_LuuHalki2+1
    BCS +
    INX
    CMP.W #!V2_CR_LuuHalki3+1
    BCS +
    INX
+   TXA
    RTS
  .hajonnut:
    LDX.W #$0003
    LDA.L V2_CR_Ladattu                 ; pään käännetyt laatat ovat paikoillaan
    CMP.W #$0A00
    BCC +
    INX
    LDA.L V2_CR_Tila
    CMP.W #!CR_Nousee
    BCC +
    LDA.W Enemy_health
    CMP.W #!V2_CR_PaaHalki1+1
    BCS +
    INX
    CMP.W #!V2_CR_PaaHalki2+1
    BCS +
    INX
+   TXA
    RTS

; Piirtää listan seuraavan laatan. X = paikka puskurissa !CR_Haljennut. Palauttaa C = 1, jos lista loppui.
V2_CR_PiirraLaatta:
    LDA.L V2_CR_LuuLista
    TAY
    LDA.W $0000,Y
    CMP.W #$FFFF
    BNE +
    LDA.W #$0000
    STA.L V2_CR_LuuLista
    SEC
    RTS
+   PHY
    PHA
    PHX
    !i = 0
    while !i < 16
        LDA.W $0006+!i,Y
        STA.L !CR_Maski+!i
        !i #= !i+2
    endif
    PLY
    PLX
    PHY
    PEA.W !CR_Maski>>8&$FF00|(!CR_Maski>>16)
    PLB
    PLB
    !i = 0
    while !i < 8
        %CR_HalkaiseRivi(!i)
        !i #= !i+1
    endif
    PLX
    PLY
    PHK
    PLB
    TXA                                 ; valmis laatta näytönohjaimelle
    CLC
    ADC.W #!CR_Haljennut
    STA.B DP_Temp12
    LDA.W $0002,Y
    JSR .vie
    LDA.W $0004,Y
    BEQ .valmis
    PHA
    PHY
    LDX.W #$0000                        ; käännettävä laatta on aina ruudun ainoa
    LDY.W #!CR_Kierretty
    JSR .kaanna
    LDA.W #!CR_Puskuri+!CR_Kierretty
    STA.B DP_Temp12
    PLY
    PLA
    JSR .vie
  .valmis:
    TYA
    CLC
    ADC.W #$0016
    STA.L V2_CR_LuuLista
    CLC
    RTS

; $12 = laatta pankissa $7E, A = paikka näytönohjaimella
  .vie:
    PHA
    LDX.W VRAMWriteStack
    LDA.W #$0020
    STA.B VRAMWrite_size,X
    LDA.B DP_Temp12
    STA.B VRAMWrite_src,X
    LDA.W #$007E
    STA.B VRAMWrite_src+2,X
    PLA                                 ; viimeisenä, koska pankin ylempi tavu menee tämän päälle
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    RTS

  .kaanna:
    %CR_KaannaLaatta(!CR_Haljennut)

; --- Sirut -----------------------------------------------------------------------
; Vaiheen vaihtuessa luusta lentää muutama siru. Ne eivät satuta, ja lattialle pudottuaan ne jäävät hetkeksi makaamaan.
V2_CR_SirutLentoon:
    LDA.W #!CR_Aani_Murtuu
    JSL QueueSound_Lib2_Max6
    LDX.W VRAMWriteStack                ; sirujen kuvat: samassa paikassa on alkutaistelun aikana pomon omia laattoja
    LDA.W #.kuvatLoppu-.kuvat
    STA.B VRAMWrite_size,X
    LDA.W #.kuvat
    STA.B VRAMWrite_src,X
    LDA.W #.kuvat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W #$6000+(!CR_LaattaSirut*$10)
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    LDA.W #!CR_SiruKesto
    STA.L V2_CR_SiruAika
    LDX.W #!CR_Siruja*2-2
-   LDY.W #$0000                        ; pään sirut lähtevät keskempää
    LDA.L V2_CR_Tila
    CMP.W #!CR_Hajoaa
    BCC +
    LDY.W #!CR_Siruja*2
+   STY.B DP_Temp12
    TXA
    CLC
    ADC.B DP_Temp12
    TAY
    LDA.W .x,Y
    CLC
    ADC.W Enemy_XPosition
    ASL #4
    STA.L !CR_SiruX,X
    LDA.W .y,Y
    CLC
    ADC.W Enemy_YPosition
    ASL #4
    STA.L !CR_SiruY,X
    JSL GenerateRandomNumber
    AND.W #$000F
    SEC
    SBC.W #$0008
    CLC
    ADC.W .dx,X
    STA.L !CR_SiruDX,X
    LDA.W RandomNumberSeed
    XBA
    AND.W #$000F
    CLC
    ADC.W .dy,X
    STA.L !CR_SiruDY,X
    DEX
    DEX
    BPL -
    RTS
  .x:                                   ; luurangosta ja päästä
    dw -30, 14, 24, 8, -36, 30
    dw -30, -16, 0, 12, 24, -8
  .y:
    dw -52, -58, -4, 12, 30, 24
    dw -6, -14, -18, 8, -22, 18
  .dx:
    dw -20, 10, 26, 18, -26, 30
  .dy:
    dw -52, -64, -44, -56, -48, -60
  .kuvat:                               ; oma piirros luurangon väreillä: 8 = vaalea, 9 = keski, 10 = tumma, 11 = reuna
    dw $3838, $4C4C, $868A, $838D, $87D9, $4E72, $3C34, $0000, $3800, $7C00, $FE00, $FF00, $FF00, $7E00, $3C00, $0000
    dw $0303, $0D0D, $1113, $2226, $445C, $98A8, $F0D0, $0000, $0300, $0F00, $1F00, $3E00, $7C00, $F800, $F000, $0000
    dw $0000, $7070, $8C9C, $869A, $6E72, $1C1C, $0000, $0000, $0000, $7000, $FC00, $FE00, $7E00, $1C00, $0000, $0000
    dw $0000, $0000, $3030, $4858, $5868, $3030, $0000, $0000, $0000, $0000, $3000, $7800, $7800, $3000, $0000, $0000
  .kuvatLoppu:

V2_CR_Sirut:
    LDA.L V2_CR_SiruAika
    BEQ .paluu
    DEC
    STA.L V2_CR_SiruAika
    CMP.W #$0010                        ; lopuksi vilkkuen pois
    BCS +
    BIT.W #$0002
    BNE .paluu
+   LDA.W #$0008
    STA.B DP_Temp1E
    LDY.W #!CR_Siruja*2-2
  .siru:
    TYX
    LDA.L !CR_SiruY,X
    CMP.W #!CR_SiruLattia
    BCS .piirra                         ; makaa lattialla
    LDA.L !CR_SiruDY,X
    CLC
    ADC.W #!CR_SiruPaino
    STA.L !CR_SiruDY,X
    CLC
    ADC.L !CR_SiruY,X
    BPL +
    LDA.W #$0000
+   STA.L !CR_SiruY,X
    LDA.L !CR_SiruDX,X
    CLC
    ADC.L !CR_SiruX,X
    STA.L !CR_SiruX,X
  .piirra:
    LDA.L !CR_SiruY,X
    LSR #4
    STA.B DP_Temp14
    LDA.L !CR_SiruX,X
    LSR #4
    STA.B DP_Temp12
    TYA
    LSR
    AND.W #$0003
    ORA.W #$2E00|!CR_LaattaSirut
    STA.B DP_Temp16
    JSR V2_CR_Sprite
    DEY
    DEY
    BPL .siru
  .paluu:
    RTS

V2_CR_Lista1:
incbin "luuranko1.bin"
V2_CR_Lista2:
incbin "luuranko2.bin"
V2_CR_Lista3:
incbin "luuranko3.bin"
V2_CR_Lista4:
incbin "luuranko4.bin"
V2_CR_Lista5:
incbin "luuranko5.bin"
V2_CR_Lista6:
incbin "luuranko6.bin"
print "V2_CR halkeamat loppuu: ", pc
warnpc !ROM_V2_CR_Luu_Loppu+1

; === Pomon omassa pankissa ===================================================
org !ROM_V2_CR_Oma_Alku

V2_CR_InitHyppy:
    JML V2_CR_Init
V2_CR_AikaSeisHyppy:
    JML V2_CR_AikaSeis
V2_CR_MainHyppy:
    JML V2_CR_Main

; Alkuperäinen kopioi pomon paletin joka ruudulla. Vaikeutettuna se kopioidaan vain välähdyksen jälkeen, ja säästynyt aika
; riittää uusille toiminnoille: taistelu on jo alkuperäisenä nopeuden rajoilla.
V2_CR_Palautus:
    LDA.L BR_Vaikea
    BEQ +
    LDA.L Palettes_BG12P7+$04
    CMP.W Palette_Crocomire_BG12+$04
    BEQ ++
+   LDX.W #$000E
    JMP.W CrocomireHurtFlashHandling_palette+$03
++  RTS

V2_CR_LuurankoAlkaa:
    LDA.W #!CR_Lattialla
    STA.W Enemy_YPosition
    LDA.W #!V2_CR_LuuKunto
    STA.W Enemy_health
    LDA.W #V2_CR_Valahdys
    STA.W EnemyGraphicsDrawnHook
    LDA.W #V2_CR_Valahdys>>16
    STA.W EnemyGraphicsDrawnHook+2
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
    LDA.W #$0014
    STA.W EarthquakeType
    LDA.W #$0020
    STA.W EarthquakeTimer
    LDA.W #30
    LDX.W #!CR_Seisoo
    LDY.W #V2_CR_L_Seisoo
    JSR V2_CR_Vaihda
    RTL

; A = ajastin, X = tila, Y = käskylista
V2_CR_Vaihda:
    STA.L V2_CR_Ajastin
    TXA
    STA.L V2_CR_Tila
    LDA.W #$0000
    STA.L V2_CR_Vaurio
V2_CR_Lista:
    TYA
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    RTS

; Joka ruudulla luurangon ja pään aikana. Ajastin pienenee ennen tilan rutiinia.
V2_CR_Luuranko:
    LDA.L V2_CR_Ajastin
    BEQ +
    DEC
    STA.L V2_CR_Ajastin
+   LDA.L V2_CR_Tila
    CMP.W #!CR_Hajoaa
    BCC +
    JML V2_CR_PaaRuutu
+   PHA
    JSR V2_CR_Seina
    PLX
    JSR.W (V2_CR_Tilat,X)
    RTL

V2_CR_Tilat:
    dw V2_CR_T_Seisoo, V2_CR_T_Varoittaa, V2_CR_T_Iskee, V2_CR_T_RyntVaro, V2_CR_T_Ryntaa, V2_CR_T_Peruuttaa

; Samus ei pääse vartalon läpi: osuma satuttaa ja työntää oikealle.
; SamusPreviousXPosition jää ennalleen, jotta kamera seuraa työntöä.
V2_CR_Seina:
    LDA.W Enemy_XPosition
    CLC
    ADC.W #!CR_Edessa
    ADC.W SamusXRadius
    CMP.W SamusXPosition
    BCC .paluu
    BEQ .paluu
    STA.W SamusXPosition                ; ennen osumaa: heitto suuntautuu sen mukaan, kummalla puolella keskikohtaa Samus on
    LDA.W ContactDamageIndex            ; vauhti loppuu kuin seinään: muuten Samus olisi haavoittumaton, ja spark veisi kaiken energian
    CMP.W #$0002
    BEQ .spark
    CMP.W #$0001
    BNE +
    JSL Cancel_SpeedBoosting
    STZ.W SamusXExtraRunSpeed
    STZ.W SamusXExtraRunSubSpeed
    STZ.W ContactDamageIndex
+   LDA.W SamusInvincibilityTimer
    BNE .paluu                          ; työntö vain osumasta: jatkuvana se jättäisi Samuksen ilmaan
    JSL NormalEnemyTouchAI_NoDeathCheck_External
    LDA.W SamusInvincibilityTimer       ; ladattu hyppy: osuma ei vahingoita eikä anna suoja-aikaa
    BEQ .paluu
    LDA.W #$0004
    STA.W ExtraSamusXDisplacement
    LDA.W #$FFFF
    STA.W ExtraSamusYDisplacement
    RTS

  .spark:
    STZ.W ContactDamageIndex
    LDA.W #$0060                        ; ei osumaa kesken törmäyksen
    STA.W SamusInvincibilityTimer
    PHK                                 ; pankin $90 aliohjelma: sen RTS palaa RTL-käskyyn, joka palaa tänne
    PEA.W .paluu-1
    PEA.W RTL_90E8CD-1
    JML EndShinesparkIfCollisionDetectedOrLowEnergy_endShinespark
  .paluu:
    RTS

; Siirtää luurankoa: A = nopeus (256 = pikseli ruudussa), plus oikealle. Palauttaa C = 1, jos alueen reuna tuli vastaan.
; Oikea reuna on voimassa vain oikealle mennessä: isku voi viedä luurangon sen yli, ja sieltä pitää päästä perääntymään.
V2_CR_Liiku:
    LDY.W #!CR_Oikea
V2_CR_LiikuRajaan:                      ; Y = oikea reuna
    STA.B DP_Temp12
    STY.B DP_Temp14
    XBA
    AND.W #$FF00
    CLC
    ADC.W Enemy_XSubPosition
    STA.W Enemy_XSubPosition
    PHP
    LDA.B DP_Temp12
    XBA
    AND.W #$00FF
    BIT.W #$0080
    BEQ +
    ORA.W #$FF00
+   PLP
    ADC.W Enemy_XPosition
    CMP.W #!CR_Vasen
    BCS +
    LDA.W #!CR_Vasen
    BRA .reuna
+   BIT.B DP_Temp12
    BMI .aseta
    CMP.B DP_Temp14
    BCC .aseta
    LDA.B DP_Temp14
  .reuna:
    STA.W Enemy_XPosition
    SEC
    RTS
  .aseta:
    STA.W Enemy_XPosition
    CLC
    RTS

; Lähestyy hitaasti ja valitsee hyökkäyksen.
V2_CR_T_Seisoo:
    LDA.L V2_CR_Ajastin
    BEQ .valitse
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition
    CMP.W #!CR_Lyontimatka-$20
    BCC +
    LDA.W #!V2_CR_Kavely
    JSR V2_CR_Liiku
+   RTS
  .valitse:
    LDA.W #$0000
    STA.L V2_CR_Toinen
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition
    CMP.W #!CR_Lyontimatka
    BCS .ryntaa
    JSR V2_CR_Nakyyko
    BCS V2_CR_Lyo
    LDA.W #!V2_CR_Kavely*2              ; ajastin on nollassa, joten valinta tehdään uudestaan joka ruudulla
    JMP V2_CR_Liiku
  .ryntaa:
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    LDA.W #!V2_CR_RyntVaro
    LDX.W #!CR_RyntVaro
    LDY.W #V2_CR_L_RyntVaro
    JMP V2_CR_Vaihda

; C = 1, jos luurangosta näkyy niin paljon, että ylä- ja alaiskun erottaa. Samuksen kääntyessä kamera jää paikalleen, ja
; luuranko voi olla iskun päässä mutta kuvan vasemman reunan takana.
V2_CR_Nakyyko:
    LDA.W Enemy_XPosition
    SEC
    SBC.W #!CR_Nakyvissa
    CMP.W Layer1XPosition
    RTS

; Ylä- tai alaisku. Sarjan toinen isku on aina toista lajia.
V2_CR_Lyo:
    JSL GenerateRandomNumber
    AND.W #$0010                        ; alin bitti vuorottelee
    BRA +
V2_CR_LyoToinen:
    LDA.W Enemy_instList
    CMP.W #V2_CR_L_AlaIsku
    BCC .ala
    LDA.W #$0000
    BRA +
  .ala:
    LDA.W #$0010
+   LDY.W #V2_CR_L_YlaVaro
    TAX
    BEQ +
    LDY.W #V2_CR_L_AlaVaro
+   LDA.W #!CR_Aani_Murina
    JSL QueueSound_Lib2_Max6
    LDA.L V2_CR_Toinen
    BEQ +
    LDA.W #!V2_CR_ToinenVaro
    BRA ++
+   LDA.W #!V2_CR_IskuVaro
++  LDX.W #!CR_Varoittaa
    JMP V2_CR_Vaihda

V2_CR_T_Varoittaa:
    LDA.L V2_CR_Ajastin
    BNE .paluu
    LDY.W #V2_CR_L_YlaIsku
    LDA.W Enemy_instList
    CMP.W #V2_CR_L_AlaVaro
    BCC +
    LDY.W #V2_CR_L_AlaIsku
+   LDA.W #!CR_Aani_Luut
    JSL QueueSound_Lib2_Max6
    LDA.W #26
    LDX.W #!CR_Iskee
    JMP V2_CR_Vaihda
  .paluu:
    RTS

V2_CR_T_Iskee:
    LDA.L V2_CR_Ajastin
    BEQ .ohi
    CMP.W #26-11                        ; syöksähdys kestää kymmenen ruutua
    BCC .paluu
    LDA.W SamusXPosition                ; vain käsi yltää: vartalo pysähtyy, jotta iskun ali tai yli pääsee myös läheltä
    SEC
    SBC.W Enemy_XPosition
    CMP.W #!CR_IskunRako
    BCC .paluu
    LDA.W #!V2_CR_Iskunopeus
    LDY.W #!CR_IskunOikea
    JSR V2_CR_LiikuRajaan
  .paluu:
    RTS
  .ohi:
    LDA.L V2_CR_Toinen
    BNE V2_CR_Lepoon
    LDA.W Enemy_health
    CMP.W #!V2_CR_LuuRaivo
    BCS V2_CR_Lepoon
    JSR V2_CR_Nakyyko
    BCC .piilossa
    LDA.W #$0001
    STA.L V2_CR_Toinen
    JMP V2_CR_LyoToinen
  .piilossa:                            ; sarja katkeaa, ja seuraava hyökkäys valitaan heti
    LDA.W #$0000
    LDX.W #!CR_Seisoo
    LDY.W #V2_CR_L_Seisoo
    JMP V2_CR_Vaihda

V2_CR_Lepoon:
    LDA.W Enemy_XPosition
    CMP.W #$02E0
    BCC +
    LDA.W #120                          ; perääntyy, jotta Samus ei jää nurkkaan
    LDX.W #!CR_Peruuttaa
    BRA ++
+   LDA.W #!V2_CR_KavelyAika
    LDX.W #!CR_Seisoo
++  LDY.W #V2_CR_L_Seisoo
    JMP V2_CR_Vaihda

V2_CR_T_RyntVaro:
    LDA.L V2_CR_Ajastin
    BEQ .rynnakkoon
    AND.W #$0007                        ; luuranko tärisee paikallaan
    BNE .paluu
    LDA.W #$0001
    STA.W EarthquakeType
    LDA.W #$0006
    STA.W EarthquakeTimer
  .paluu:
    RTS
  .rynnakkoon:
    LDA.W #240
    LDX.W #!CR_Ryntaa
    LDY.W #V2_CR_L_Ryntaa
    JMP V2_CR_Vaihda

V2_CR_T_Ryntaa:
    LDA.L V2_CR_Vaurio
    CMP.W #!V2_CR_RyntTorju
    BCS .torjuttu
    LDA.L V2_CR_Ajastin
    AND.W #$000F
    BNE +
    LDA.W #!CR_Aani_Murina
    JSL QueueSound_Lib2_Max6
+   LDA.W #!V2_CR_Ryntays
    JSR V2_CR_Liiku
    BCS .perilla
    LDA.L V2_CR_Ajastin
    BEQ V2_CR_Lepoon
    RTS
  .perilla:
    LDA.W #$0014
    STA.W EarthquakeType
    LDA.W #$0018
    STA.W EarthquakeTimer
    LDA.W #!CR_Aani_Kuolo
    JSL QueueSound_Lib2_Max6
    LDA.W SamusXPosition                ; ryntäys ei yllä nurkkaan, joten sinne isketään perään
    SEC
    SBC.W Enemy_XPosition
    CMP.W #!CR_Lyontimatka
    BCC +
    JMP V2_CR_Lepoon
+   LDA.W #$0000
    STA.L V2_CR_Toinen
    JMP V2_CR_Lyo
  .torjuttu:
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    LDA.W #60
    LDX.W #!CR_Peruuttaa
    LDY.W #V2_CR_L_Seisoo
    JMP V2_CR_Vaihda

V2_CR_T_Peruuttaa:
    LDA.W #-!V2_CR_Peruutus
    JSR V2_CR_Liiku
    BCS +
    LDA.L V2_CR_Ajastin
    BNE .paluu
+   LDA.W #!V2_CR_KavelyAika
    LDX.W #!CR_Seisoo
    LDY.W #V2_CR_L_Seisoo
    JMP V2_CR_Vaihda
  .paluu:
    RTS

; Osuma mihin tahansa luurangon tai pään kohtaan. Ohjus, superohjus ja ladattu säde tehoavat.
V2_CR_Osuma:
    LDA.W CollisionIndex
    ASL
    TAX
    LDA.W SamusProjectile_Types,X
    BIT.W #$0F00
    BNE .ammus
    BIT.W #$0010
    BEQ .kimpoaa
    BRA .vahinko
  .ammus:
    AND.W #$0F00
    CMP.W #$0300
    BCS .kimpoaa
  .vahinko:
    LDA.W SamusProjectile_Damages,X
    CLC
    ADC.L V2_CR_Vaurio
    STA.L V2_CR_Vaurio
    LDA.W Enemy_health
    SEC
    SBC.W SamusProjectile_Damages,X
    BEQ +
    BCS ++
+   LDA.W #$0000
++  STA.W Enemy_health
    LDA.W #$000C
    STA.W Enemy_flashTimer
    LDA.W SamusProjectile_Types,X
    BIT.W #$0008
    BEQ +
    LDA.W #$0010                        ; läpäisevä säde osuu vain kerran
    STA.W Enemy_invincibilityTimer
+   LDA.W #!CR_Aani_Osuma
    JSL QueueSound_Lib2_Max6
    LDA.W Enemy_health
    BNE .paluu
    JML V2_CR_KuntoLoppui
  .paluu:
    RTL
  .kimpoaa:
    JML EnemyShot_Crocomire_SpawnShotExplosion

; Pää piirretään itse (V2_CR_PiirraPaa), joten tässä on vain osumakohta.
V2_CR_L_Paa:
    dw $7FFF, V2_CR_K_Paa
    dw Instruction_Common_Sleep
V2_CR_K_Paa:
    dw $0001, $0000, $0000, V2_CR_K_Tyhja, V2_CR_O_PelkkaPaa
V2_CR_K_Tyhja:
    dw $0000

; --- Käskylistat. Järjestys on tärkeä: alaiskut ovat viimeisinä (V2_CR_T_Varoittaa vertaa osoitteita).
V2_CR_L_Seisoo:
    dw $000C, V2_CR_K_Seisoo0
    dw $000A, V2_CR_K_Seisoo1
    dw $000C, V2_CR_K_Seisoo2
    dw $000A, V2_CR_K_Seisoo1
    dw Instruction_Common_GotoY, V2_CR_L_Seisoo
V2_CR_L_RyntVaro:
    dw $0002, V2_CR_K_Rynt0
    dw $0002, V2_CR_K_Rynt1
    dw Instruction_Common_GotoY, V2_CR_L_RyntVaro
V2_CR_L_Ryntaa:
    dw $0005, V2_CR_K_Rynt0
    dw Instruction_Crocomire_SpawnBigDustCloudProjectile_0
    dw $0005, V2_CR_K_Rynt1
    dw $0005, V2_CR_K_Rynt2
    dw Instruction_Crocomire_SpawnBigDustCloudProjectile_0
    dw $0005, V2_CR_K_Rynt1
    dw Instruction_Common_GotoY, V2_CR_L_Ryntaa
V2_CR_L_YlaVaro:
    dw $0004, V2_CR_K_YlaVaro0
    dw $7FFF, V2_CR_K_YlaVaro1
V2_CR_L_YlaIsku:
    dw $7FFF, V2_CR_K_YlaIsku
V2_CR_L_AlaVaro:
    dw $0004, V2_CR_K_AlaVaro0
    dw $7FFF, V2_CR_K_AlaVaro1
V2_CR_L_AlaIsku:
    dw $7FFF, V2_CR_K_AlaIsku

; --- Asennot pelin omista osista: käsi, pää, selkäranka, kylkiluut ja häntä. Osan paikka on suhteessa luurangon keskikohtaan.
macro CR_Asento(kasi, kx, ky, kosuma, px, py, rx, ry, hx)
    dw $0005
    dw <kx>, <ky>, Spritemap_CrocomireCorpse_<kasi>, <kosuma>
    dw <px>, <py>, Spritemap_CrocomireCorpse_0, V2_CR_O_Paa
    dw -25, <ry>-10, Spritemap_CrocomireCorpse_3, Hitbox_CrocomireCorspe_Empty
    dw <rx>, <ry>, Spritemap_CrocomireCorpse_1, V2_CR_O_Runko
    dw <hx>, $0014, Spritemap_CrocomireCorpse_2, Hitbox_CrocomireCorspe_Empty
endmacro
V2_CR_K_Seisoo0: %CR_Asento(10, -12, 7, V2_CR_O_KasiAlas, 2, -48, -1, 4, -33)
V2_CR_K_Seisoo1: %CR_Asento(10, -12, 6, V2_CR_O_KasiAlas, 2, -46, -1, 5, -34)
V2_CR_K_Seisoo2: %CR_Asento(10, -11, 4, V2_CR_O_KasiAlas, 3, -44, -1, 6, -35)
V2_CR_K_Rynt0:   %CR_Asento(12, -4, -1, V2_CR_O_KasiYlos, 8, -46, 1, 4, -36)
V2_CR_K_Rynt1:   %CR_Asento(12, -2, 1, V2_CR_O_KasiYlos, 11, -44, 3, 5, -34)
V2_CR_K_Rynt2:   %CR_Asento(12, 0, 3, V2_CR_O_KasiYlos, 14, -42, 4, 6, -32)
V2_CR_K_YlaVaro0: %CR_Asento(15, -16, 0, Hitbox_CrocomireCorspe_Empty, -4, -48, -1, 4, -31)
V2_CR_K_YlaVaro1: %CR_Asento(12, -20, -12, V2_CR_O_KasiYlos, -8, -48, -3, 4, -30)
V2_CR_K_YlaIsku: %CR_Asento(13, -12, 4, V2_CR_O_KasiSuora, 12, -46, 2, 4, -36)
V2_CR_K_AlaVaro0: %CR_Asento(14, -16, 12, Hitbox_CrocomireCorspe_Empty, 4, -42, 0, 7, -36)
V2_CR_K_AlaVaro1: %CR_Asento(14, -24, 18, Hitbox_CrocomireCorspe_Empty, 8, -36, 1, 10, -38)
V2_CR_K_AlaIsku: %CR_Asento(13, -14, 34, V2_CR_O_KasiSuora, 18, -36, 6, 13, -38)

; Osumakohdat: vasen, ylä, oikea, ala, kosketus, laukaus
macro CR_Osumakohta(x0, y0, x1, y1)
    dw $0001, <x0>, <y0>, <x1>, <y1>, V2_CR_Kosketus, V2_CR_Osuma
endmacro
V2_CR_O_Paa:       %CR_Osumakohta(-42, -26, 30, 28)
V2_CR_O_PelkkaPaa: %CR_Osumakohta(-30, -26, 30, 26)
V2_CR_O_Runko:     %CR_Osumakohta(-32, -20, 32, 44)
V2_CR_O_KasiSuora: %CR_Osumakohta(0, -6, 96, 10)
V2_CR_O_KasiYlos:  %CR_Osumakohta(0, -34, 86, -8)
V2_CR_O_KasiAlas:  %CR_Osumakohta(10, 10, 74, 44)
V2_CR_Kosketus:
    JML NormalEnemyTouchAI_NoDeathCheck_External

; --- Pään kääntäminen ---------------------------------------------------------
; Pään laatat käännetään 90 astetta pelin aikana, yksi ruudussa. Näin patchissa ei ole pelin grafiikkaa, ja peli ei hidastu.
; Laskuri: osa * 4 + laatan numero 16x16-osassa.
V2_CR_KaannaLaatta:
    LDA.L V2_CR_Kaannetty
    CMP.W #17*4
    BCS .paluu
    PHX
    LSR #2
    STA.B DP_Temp12
    ASL #2
    ADC.B DP_Temp12
    TAX                                 ; osa * 5
    LDA.L V2_CR_Kaannetty
    AND.W #$0003
    TAY
    LDA.L V2_CR_Kaannetty
    INC
    STA.L V2_CR_Kaannetty
    LDA.W Spritemap_CrocomireCorpse_0+$02,X
    BMI .iso
    CPY.W #$0000
    BNE .valmis                         ; 8x8-osassa on vain yksi laatta
    LDY.W #$0004
  .iso:
    LDA.W Spritemap_CrocomireCorpse_0+$05,X
    AND.W #$01FF
    SEC
    SBC.W #!CR_LaattaPaa
    PHA
    TYA
    ASL
    TAY
    LDA.B $01,S
    CLC
    ADC.W .lahde,Y
    ASL #5
    TAX
    PLA
    CLC
    ADC.W .kohde,Y
    ASL #5
    TAY
    JSR .kaanna
  .valmis:
    PLX
  .paluu:
    RTL
  .lahde:                               ; 16x16-osan laatat kiertyvät: alavasen tulee ylävasemmaksi
    dw $0010, $0000, $0011, $0001, $0000
  .kohde:
    dw $0000, $0001, $0010, $0011, $0000

; X = lähdelaatan ja Y = kohdelaatan alku tavuina.
  .kaanna:
    %CR_KaannaLaatta(Tiles_Crocomire+$1A00)

; Vie käännetyt laatat ja omat laatat VRAMiin pala kerrallaan, kun vartaloa ei enää piirretä.
V2_CR_LataaLaatat:
    LDA.L V2_CR_LuuVaihe                ; ensin luurangon viimeiset halkeamat: ne menisivät samaan paikkaan
    CMP.W #$0003
    BCC .paluu
    LDA.L V2_CR_LuuLista
    BNE .paluu
    LDA.L V2_CR_Ladattu
    CMP.W #$0A00
    BCS .paluu
    TAY
    CLC
    ADC.W #$0200
    STA.L V2_CR_Ladattu
    LDX.W VRAMWriteStack
    LDA.W #$0200
    STA.B VRAMWrite_size,X
    TYA
    CLC
    ADC.W #!CR_Puskuri
    STA.B VRAMWrite_src,X
    LDA.W #!CR_Puskuri>>16
    STA.B VRAMWrite_src+2,X
    TYA
    LSR
    CLC
    ADC.W #$6000+(!CR_LaattaKierto*$10)
    STA.B VRAMWrite_dest,X
    CPY.W #$0800
    BNE +
    LDA.W #.omatLoppu-.omat
    STA.B VRAMWrite_size,X
    LDA.W #.omat
    STA.B VRAMWrite_src,X
    LDA.W #.omat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W #$6000+(!CR_LaattaOmat*$10)
    STA.B VRAMWrite_dest,X
+   TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
  .paluu:
    RTL
  .omat:                                ; värit 1 = ydin, 2 = keski, 3 = reuna
    ; laserin pala
    dw $3C3C, $427E, $99E7, $BDC3, $BDC3, $99E7, $427E, $3C3C, 0, 0, 0, 0, 0, 0, 0, 0
    ; silmän leimahdus, vasen yläneljännes
    dw $0101, $0101, $0203, $0207, $041F, $1B3C, $6F70, $FFC0, 0, 0, 0, 0, 0, 0, 0, 0
    ; tähtäyspiste
    dw $0000, $0000, $1818, $243C, $243C, $1818, $0000, $0000, 0, 0, 0, 0, 0, 0, 0, 0
  .omatLoppu:

print "V2_CR pankki A4 loppuu: ", pc
warnpc !ROM_V2_CR_Oma_Loppu+1
