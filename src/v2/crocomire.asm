; Vaikeutettu Crocomire. Alkuperäinen taistelu ja kuolinkohtaus säilyvät, mutta voittoa ei kirjata sulamisesta: kun Samus on
; lähdössä, luuranko tulee seinän läpi ja taistelu jatkuu kahden ruudun areenalla (X = $200-$400).
; - Koko luuranko lyö ylhäältä (väistö kyykkyyn) tai alhaalta (väistö hyppäämällä) ja ryntää. Ryntäyksen voi pysäyttää ampumalla.
; - Kun luuranko hajoaa, pää nousee lentoon.

!CR_Kappale = 5
!CR_Aani_Kuolo = $0025                  ; kirjasto 2
!CR_Aani_Murina = $002B
!CR_Aani_Huuto = $0074
!CR_Aani_Luut = $0075
!CR_Aani_Osuma = $0054

!CR_Lattialla = $007A                   ; luurangon Y, kun jalat ovat lattiassa
!CR_Vasen = $0238                       ; luurangon liikkumisalue
!CR_Oikea = $0378
!CR_Edessa = $0024                      ; vartalon etureuna, josta Samus ei pääse ohi
!CR_Lyontimatka = $0088

; Tilat, V2_CR_Tilat
!CR_Seisoo = $00
!CR_Varoittaa = $02
!CR_Iskee = $04
!CR_RyntVaro = $06
!CR_Ryntaa = $08
!CR_Peruuttaa = $0A
!CR_Hajoaa = $0C

V2_CR_Tila       = !V2_PomonMuisti+$00  ; V2_CR_Tilat
V2_CR_Ajastin    = !V2_PomonMuisti+$02
V2_CR_Vaurio     = !V2_PomonMuisti+$04  ; vahinko nykyisen tilan aikana
V2_CR_Toinen     = !V2_PomonMuisti+$06  ; 1: isku on jo sarjan toinen
V2_CR_EdKuolo    = !V2_PomonMuisti+$08  ; kuolinkohtauksen vaihe edellisellä ruudulla

; === Kytkennät ===============================================================
org EnemyHeaders_Crocomire+$12          ; initAI
    dw V2_CR_InitHyppy
org EnemyHeaders_Crocomire+$18          ; mainAI
    dw V2_CR_MainHyppy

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
+   RTL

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
    CMP.W #$003E
    BEQ .odottaa
    CMP.W #$0048
    BNE +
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
warnpc !ROM_V2_CR_85_Loppu+1

; === Pomon omassa pankissa ===================================================
org !ROM_V2_CR_Oma_Alku

V2_CR_InitHyppy:
    JML V2_CR_Init
V2_CR_MainHyppy:
    JML V2_CR_Main

V2_CR_LuurankoAlkaa:
    LDA.W #!CR_Lattialla
    STA.W Enemy_YPosition
    LDA.W #!V2_CR_LuuKunto
    STA.W Enemy_health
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
    LDA.L V2_CR_Tila
    TAX
    CPX.W #!CR_Hajoaa
    BCS +
    PHX
    JSR V2_CR_Seina
    PLX
+   LDA.L V2_CR_Ajastin
    BEQ +
    DEC
    STA.L V2_CR_Ajastin
+   JSR.W (V2_CR_Tilat,X)
    RTL

V2_CR_Tilat:
    dw V2_CR_T_Seisoo, V2_CR_T_Varoittaa, V2_CR_T_Iskee, V2_CR_T_RyntVaro, V2_CR_T_Ryntaa, V2_CR_T_Peruuttaa
    dw V2_CR_T_Hajoaa

; Samus ei pääse vartalon läpi: osuma satuttaa ja työntää oikealle.
; SamusPreviousXPosition jää ennalleen, jotta kamera seuraa työntöä.
V2_CR_Seina:
    LDA.W Enemy_XPosition
    CLC
    ADC.W #!CR_Edessa
    ADC.W SamusXRadius
    CMP.W SamusXPosition
    BCC .paluu
    PHA
    LDA.W SamusInvincibilityTimer
    BNE +
    JSL NormalEnemyTouchAI
+   PLA
    STA.W SamusXPosition
    LDA.W #$0004
    STA.W ExtraSamusXDisplacement
    LDA.W #$FFFF
    STA.W ExtraSamusYDisplacement
  .paluu:
    RTS

; Siirtää luurankoa: A = nopeus (256 = pikseli ruudussa), plus oikealle. Palauttaa C = 1, jos alueen reuna tuli vastaan.
V2_CR_Liiku:
    STA.B DP_Temp12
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
+   CMP.W #!CR_Oikea
    BCC .aseta
    LDA.W #!CR_Oikea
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
    BCC V2_CR_Lyo
    LDA.W #!CR_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    LDA.W #!V2_CR_RyntVaro
    LDX.W #!CR_RyntVaro
    LDY.W #V2_CR_L_RyntVaro
    JMP V2_CR_Vaihda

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
    LDA.W #!V2_CR_Iskunopeus
    JSR V2_CR_Liiku
  .paluu:
    RTS
  .ohi:
    LDA.L V2_CR_Toinen
    BNE V2_CR_Lepoon
    LDA.W Enemy_health
    CMP.W #!V2_CR_LuuRaivo
    BCS V2_CR_Lepoon
    LDA.W #$0001
    STA.L V2_CR_Toinen
    JMP V2_CR_LyoToinen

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
    BRA V2_CR_Lepoon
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

V2_CR_T_Hajoaa:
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
    LDA.W #400
    LDX.W #!CR_Hajoaa
    LDY.W #InstList_CrocomireCorpse_Skeleton_FallsApart_0+$28
    JSR V2_CR_Vaihda
  .paluu:
    RTL
  .kimpoaa:
    JML EnemyShot_Crocomire_SpawnShotExplosion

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
V2_CR_O_Runko:     %CR_Osumakohta(-32, -20, 32, 44)
V2_CR_O_KasiSuora: %CR_Osumakohta(0, -6, 96, 10)
V2_CR_O_KasiYlos:  %CR_Osumakohta(0, -34, 86, -8)
V2_CR_O_KasiAlas:  %CR_Osumakohta(10, 10, 74, 44)
V2_CR_Kosketus:
    JML NormalEnemyTouchAI

print "V2_CR pankki A4 loppuu: ", pc
warnpc !ROM_V2_CR_Oma_Loppu+1
