; Vaikeutettu Bomb Torizo. Lattialla se taistelee kuten tavallisesti, mutta välillä se siirtyy kattoon (V2_BT_KattoRuutu):
; - Pomo kyyristyy ja huutaa, ja katosta varisee pölyä. Sitten se hyppää kattoon, kiipeää siellä pää alaspäin ja tiputtaa pommeja.
; - Riittävä määrä osumia pudottaa sen, ja se on hetken tainnoksissa. Muuten se laskeutuu itse.
; - Raivossa se kiipeää Samuksen päälle, pudottautuu ja juoksee päin. Juoksun ali pääsee pallona.
; Pudotuskohdan näkee aina ennalta katosta varisevasta pölystä.

!BT_Kappale = 5                         ; taistelumusiikki
!BT_Aani_Huuto = $0027                  ; pomon oma huuto, kirjasto 2
!BT_Aani_Rysays = $0024                 ; superohjuksen räjähdys, kirjasto 2
!BT_KattoY = $0034                      ; katon alapinta on $30

V2_BT_Tila    = !V2_PomonMuisti+$00     ; kattoliikkeen vaihe, alla
V2_BT_Ajastin = !V2_PomonMuisti+$02
V2_BT_Kunto   = !V2_PomonMuisti+$04     ; kunto, kun pomo tarttui kattoon
V2_BT_Pommiin = !V2_PomonMuisti+$06     ; ruutuja seuraavaan pommiin
V2_BT_Tainnos = !V2_PomonMuisti+$08     ; 1 = osumat pudottivat
V2_BT_Odotus  = !V2_PomonMuisti+$0A     ; ruutuja edellisestä kattoliikkeestä

!BT_Varoitus = 0
!BT_Nousu = 1
!BT_Kiipeily = 2
!BT_Irtoaa = 3
!BT_Putoaa = 4
!BT_Maassa = 5
!BT_JuoksuVaroitus = 6
!BT_Juoksu = 7
!BT_Seina = 8

; === Kytkennät ===============================================================
org EnemyHeaders_BombTorizo+$18         ; mainAI
    dw V2_BT_Main
org EnemyHeaders_BombTorizo+$1C         ; hurtAI: osuma ei pysäytä kattoliikettä eikä valoa
    dw V2_BT_Hurt

org InitAI_Torizo_GTCode-$05            ; alustuksen loppu: JSL Spawn_BombTorizoHaze
    JSL V2_BT_Alusta

org Function_Torizo_WakeWhenBombTorizoChozoFinishesCrumbling+$1A    ; patsas on murentunut: LDA song1 : JSL QueueMusic
    JSL V2_BT_Heraa
    NOP #3

org Instruction_Torizo_StartFightMusic_BombTorizoBellyPaletteFX     ; LDA song0 : JSL QueueMusic
    JSL V2_BT_Taistelu
    NOP #3

org Function_Torizo_NormalMovement+$08  ; LDA.W Enemy.health,X : CMP.W #$015E
    JSL V2_BT_VertaaVatsa
    NOP #2
org Function_Torizo_NormalMovement_notLowHealth+$05     ; LDA.W Enemy.health,X : CMP.W #$0064
    JSL V2_BT_VertaaPaa
    NOP #2

org Instruction_Torizo_MarkBTGutBlownUp_Spawn6BTDroolProjectiles+$09    ; PHX : PHY : LDY.W #...
    JMP.W V2_BT_RaivoAlkaa
    NOP #2
BT_KuolaaKuusi:

org Instruction_Torizo_SpawnLowHealthInitialDroolIfHealthIsLow      ; jokaisen askeleen alussa: LDA.W Enemy.health,X
    JMP.W V2_BT_Askel

org Instruction_Torizo_CallY_OrY2_ForBombTorizoAttack   ; takahypyn jälkeen: TYA : INC #4
    JMP.W V2_BT_Hyokkays
    NOP #2

; === Pomon omassa pankissa ===================================================
org !ROM_V2_BT_Oma_Alku

; Golden Torizon huoneessa on vaikeutettuna toinen Bomb Torizo, jonka koodi on tiedostossa golden_torizo.asm.
V2_BT_Hurt:
    LDA.W AreaIndex
    BEQ +
    JMP.W V2_GT_BombHurt
+
    JSL HurtAI_BombTorizo
    LDA.L BR_Vaikea
    BEQ .paluu
    LDA.W Torizo_function,X
    CMP.W #V2_BT_Katossa
    BEQ V2_BT_Main
    JSL V2_BT_Ruutu
  .paluu:
    RTL

V2_BT_Main:
    LDA.W AreaIndex
    BEQ +
    JMP.W V2_GT_BombMain
+
    LDX.W EnemyIndex
    JSR.W (Torizo_function,X)
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_BT_Ruutu
+   RTL

V2_BT_Katossa:                          ; Torizo_function koko kattoliikkeen ajan
    JSL V2_BT_KattoRuutu
    RTS

V2_BT_RaivoAlkaa:
    LDA.L BR_Vaikea
    BNE .vaikea
    PHX
    PHY
    LDY.W #EnemyProjectile_BombTorizoContinuousDrool
    JMP.W BT_KuolaaKuusi
  .vaikea:                              ; kuola veisi kuusi ammuspaikkaa taistelun loppuun asti
    JSL V2_BT_Raivo
    RTL

; Käsky jokaisen askeleen alussa. Y = seuraava käsky.
V2_BT_Askel:
    LDA.L BR_Vaikea
    BNE .vaikea
    LDA.W Enemy_health,X
    CMP.W #$015E
    BCS .paluu
    JMP.W Instruction_Torizo_SpawnLowHealthInitialDroolIfHealthIsLow+$08
  .vaikea:
    LDA.W AreaIndex                     ; Golden Torizon huoneessa ei kiivetä kattoon
    BNE .paluu
    JSL V2_BT_AloitaKatto               ; C = 1: kattoliike alkoi, ja sen käskylista on asetettu
    BCC .paluu
  .kattoon:
    LDA.W #V2_BT_Katossa
    STA.W Torizo_function,X
    LDY.W Enemy_instList,X
  .paluu:
    RTL

; Käsky takahypyn jälkeen, ennen palloja tai ääniaaltoja, jotka kestävät jopa 11 sekuntia. Y = seuraava käsky.
V2_BT_Hyokkays:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W AreaIndex
    BNE .kaksiTorizoa
    JSL V2_BT_AloitaKatto
    BCS V2_BT_Askel_kattoon
  .tavallinen:
    TYA
    INC #4
    JMP.W Instruction_Torizo_CallY_OrY2_ForBombTorizoAttack+$05
  .kaksiTorizoa:                        ; vain toinen ampuu kerrallaan
    JSR.W V2_GT_SaaAmpua
    BCS .tavallinen
    JMP.W V2_GT_OhitaKaksi

; Kattokuvat. Peli piirtää kuvasta vain tyhjän ja tutkii osumat käännetystä laatikosta. V2_BT_Piirra lukee viimeisen sanan
; ja piirtää sen osoittaman alkuperäisen kuvan ylösalaisin.
V2_BT_Tyhja:
    dw $0000
; Leveämpi kuin lattialla: ohjus lähtee hitaasti, ja pomo ehtisi muuten alta ammutun ohjuksen ohi.
V2_BT_RajatLeft:
    dw $0001, -20, -21, 14, 39, EnemyTouch_Torizo, EnemyShot_Torizo_Normal
V2_BT_RajatRight:
    dw $0001, -14, -21, 20, 39, EnemyTouch_Torizo, EnemyShot_Torizo_Normal

macro V2_BT_Kuva(nimi, suunta, kuva)
V2_BT_Kuva_<nimi>:
    dw $0001, $0000, $0000, V2_BT_Tyhja, V2_BT_Rajat<suunta>, <kuva>
endmacro
macro V2_BT_Kuvat(suunta)
    %V2_BT_Kuva(<suunta>Riippuu, <suunta>, ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_0)
    %V2_BT_Kuva(<suunta>R1, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_RightLegMoving_1)
    %V2_BT_Kuva(<suunta>R2, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_RightLegMoving_2)
    %V2_BT_Kuva(<suunta>R3, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_RightLegMoving_3)
    %V2_BT_Kuva(<suunta>R4, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_RightLegMoving_4)
    %V2_BT_Kuva(<suunta>L1, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_LeftLegMoving_1)
    %V2_BT_Kuva(<suunta>L2, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_LeftLegMoving_2)
    %V2_BT_Kuva(<suunta>L3, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_LeftLegMoving_3)
    %V2_BT_Kuva(<suunta>L4, <suunta>, ExtendedSpritemaps_Torizo_Walking<suunta>_LeftLegMoving_4)
endmacro
V2_BT_KattoKuvat:
    %V2_BT_Kuvat(Left)
    %V2_BT_Kuvat(Right)
V2_BT_KattoKuvatLoppu:

; Käskylistat ovat vain kuvia ja ääniä. Vaihe vaihtuu rutiinissa V2_BT_KattoRuutu.
macro V2_BT_Listat(suunta, jalka1, jalka2)
V2_BT_Lista_<suunta>Kyyry:
    dw $0001,ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_0
    dw Instruction_Common_Sleep
V2_BT_Lista_<suunta>Nousu:
    dw $0004,ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_1
    dw $0004,ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_2
V2_BT_Lista_<suunta>Riippuu:
    dw $0001,V2_BT_Kuva_<suunta>Riippuu
    dw Instruction_Common_Sleep
V2_BT_Lista_<suunta>Kiipeily:
    dw Instruction_Torizo_PlayTorizoFootstepsSFX
    dw $0006,V2_BT_Kuva_<suunta>R1
    dw $0006,V2_BT_Kuva_<suunta>R2
    dw $0006,V2_BT_Kuva_<suunta>R3
    dw $0006,V2_BT_Kuva_<suunta>R4
    dw Instruction_Torizo_PlayTorizoFootstepsSFX
    dw $0006,V2_BT_Kuva_<suunta>L1
    dw $0006,V2_BT_Kuva_<suunta>L2
    dw $0006,V2_BT_Kuva_<suunta>L3
    dw $0006,V2_BT_Kuva_<suunta>L4
    dw Instruction_Common_GotoY, V2_BT_Lista_<suunta>Kiipeily
V2_BT_Lista_<suunta>Putoaa:
    dw $0008,V2_BT_Kuva_<suunta>Riippuu
    dw $0001,ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_1
    dw Instruction_Common_Sleep
V2_BT_Lista_<suunta>Maassa:
    dw Instruction_Torizo_PlayTorizoFootstepsSFX
    dw Instruction_Torizo_SpawnTorizoLandingDustClouds
    dw Instruction_Common_GotoY, V2_BT_Lista_<suunta>Kyyry
V2_BT_Lista_<suunta>Juoksu:
    dw Instruction_Torizo_PlayTorizoFootstepsSFX
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka1>LegMoving_1
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka1>LegMoving_2
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka1>LegMoving_3
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka1>LegMoving_4
    dw Instruction_Torizo_PlayTorizoFootstepsSFX
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka2>LegMoving_1
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka2>LegMoving_2
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka2>LegMoving_3
    dw $0003,ExtendedSpritemaps_Torizo_Walking<suunta>_<jalka2>LegMoving_4
    dw Instruction_Common_GotoY, V2_BT_Lista_<suunta>Juoksu
endmacro
    %V2_BT_Listat(Left, Right, Left)
    %V2_BT_Listat(Right, Left, Right)
warnpc !ROM_V2_BT_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_BT_85_Alku

; Pomon alustus, juuri ennen kuin huone kirkastuu. X = vihollinen.
V2_BT_Alusta:
    LDA.L BR_Vaikea
    BNE .vaikea
    JML Spawn_BombTorizoHaze
  .vaikea:                              ; ei usvaa: musta jää mustaksi
    LDX.W EnemyIndex
    LDA.W #!V2_BT_Kunto
    STA.W Enemy_health,X
    JSL V2_NollaaPomo
    LDA.W #!V2_BT_Valo
    LDY.W #!V2_BT_RaivoValo
    JSL V2_ValoAlusta
    LDA.W #V2_BT_Piirra                 ; huoneen vaihto poistaa tämän
    STA.W EnemyGraphicsDrawnHook
    LDA.W #V2_BT_Piirra>>16
    STA.W EnemyGraphicsDrawnHook+2
    RTL

; Patsas on murentunut. Huone sammuu, ja pimeässä näkyy vain pomo, jonka silmät aukeavat.
V2_BT_Heraa:
    LDA.L BR_Vaikea
    BNE .vaikea
    LDA.L TorizoMusicTracks_song1
    JML QueueMusicDataOrTrack_8FrameDelay
  .vaikea:
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$0000
    JML QueueMusicDataOrTrack_8FrameDelay

V2_BT_Taistelu:
    LDA.L BR_Vaikea
    BEQ .musiikki
    LDA.W #$0001
    STA.L V2_Vaihe
    LDA.W #!V2_BT_KattoVali-!V2_BT_EnsimmainenKatto
    STA.L V2_BT_Odotus
    JSL V2_ValoPaalle
    JSR V2_BT_Huuto
  .musiikki:
    LDA.L TorizoMusicTracks_song0
    JML QueueMusicDataOrTrack_8FrameDelay

V2_BT_Huuto:
    LDA.W #!BT_Aani_Huuto
    JSL QueueSound_Lib2_Max6
    RTS

V2_BT_VertaaVatsa:
    LDA.L BR_Vaikea
    BNE .vaikea
    LDA.W Enemy_health,X
    CMP.W #$015E
    RTL
  .vaikea:
    LDA.W AreaIndex
    BNE V2_BT_EiHajoa
    LDA.W Enemy_health,X
    CMP.W #!V2_BT_RaivoRaja
    RTL
V2_BT_EiHajoa:                          ; Golden Torizon huoneessa: laatat ovat molempien yhteiset
    SEC
    RTL

V2_BT_VertaaPaa:
    LDA.L BR_Vaikea
    BNE .vaikea
    LDA.W Enemy_health,X
    CMP.W #$0064
    RTL
  .vaikea:
    LDA.W AreaIndex
    BNE V2_BT_EiHajoa
    LDA.W Enemy_health,X
    CMP.W #!V2_BT_PaaRaja
    RTL

; Vatsa hajosi: musiikki vaikenee ja huone on musta, sitten palaa himmeämpi valo.
V2_BT_Raivo:
    PHX
    PHY
    LDA.W #!V2_BT_RaivonHiljaisuus
    LDY.W #!BT_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!V2_BT_KattoValiRaivossa     ; raivo alkaa katosta
    STA.L V2_BT_Odotus
    JSR V2_BT_Huuto
    PLY
    PLX
    RTL

; Joka ruudulla.
V2_BT_Ruutu:
    JSL V2_ValoRuutu
    LDX.W EnemyIndex
    LDA.L V2_Vaihe
    BEQ .valmis
    CMP.W #$0003
    BEQ .valmis
    LDA.W Enemy_health,X
    BEQ .kuoli
    LDA.L V2_BT_Odotus
    INC
    STA.L V2_BT_Odotus
  .valmis:
    RTL
  .kuoli:
    LDA.W #$0000
    STA.L V2_Hiljaisuus                 ; peli vaihtaa kappaleen itse
    JSL V2_PomoKuoli
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTL

; Askeleen alussa tai takahypyn jälkeen: onko aika nousta kattoon? C = 1: kyllä, ja vaihe ja käskylista on asetettu. X ja Y säilyvät.
V2_BT_AloitaKatto:
    PHY
    LDY.W #!V2_BT_KattoVali
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDY.W #!V2_BT_KattoValiRaivossa
+   STY.B DP_Temp12
    LDA.L V2_BT_Odotus
    CMP.B DP_Temp12
    BCC .paluu
    LDA.W #$0000
    STA.L V2_BT_Tainnos
    JSR V2_BT_Huuto2
    LDA.W #!BT_Varoitus
    JSR V2_BT_Siirry
    SEC
  .paluu:
    PLY
    RTL

V2_BT_Huuto2:                           ; X säilyy
    PHX
    JSR V2_BT_Huuto
    PLX
    RTS

; Vaihe A alkaa: ajastin ja käskylista pomon suunnan mukaan. X = vihollinen, säilyy.
V2_BT_Siirry:
    PHX
    STA.L V2_BT_Tila
    ASL
    TAX
    LDA.L .ajat,X
    STA.L V2_BT_Ajastin
    TXA
    ASL
    PLX
    TAY
    LDA.W Torizo_graphicalProperties,X
    BPL +
    INY
    INY
+   PHX
    TYX
    LDA.L .listat,X
    PLX
    STA.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
    RTS
  .ajat:
    dw !V2_BT_KattoVaroitus, 0, !V2_BT_KattoAika, !V2_BT_PudotusVaroitus, 0
    dw !V2_BT_LaskuTauko, !V2_BT_RyntaysVaroitus, 0, !V2_BT_SeinaTauko
  .listat:
    dw V2_BT_Lista_LeftKyyry, V2_BT_Lista_RightKyyry
    dw V2_BT_Lista_LeftNousu, V2_BT_Lista_RightNousu
    dw V2_BT_Lista_LeftKiipeily, V2_BT_Lista_RightKiipeily
    dw V2_BT_Lista_LeftRiippuu, V2_BT_Lista_RightRiippuu
    dw V2_BT_Lista_LeftPutoaa, V2_BT_Lista_RightPutoaa
    dw V2_BT_Lista_LeftMaassa, V2_BT_Lista_RightMaassa
    dw V2_BT_Lista_LeftKyyry, V2_BT_Lista_RightKyyry
    dw V2_BT_Lista_LeftJuoksu, V2_BT_Lista_RightJuoksu
    dw V2_BT_Lista_LeftMaassa, V2_BT_Lista_RightMaassa

; Kattoliikkeen yksi ruutu. X = vihollinen.
V2_BT_KattoRuutu:
    PHX
    LDA.L V2_BT_Tila
    ASL
    TAX
    LDA.L .vaiheet,X
    PLX
    STA.B DP_Temp12
    PEA.W .paluu-1
    JMP.W (DP_Temp12)
  .paluu:
    RTL
  .vaiheet:
    dw V2_BT_T_Varoitus, V2_BT_T_Nousu, V2_BT_T_Kiipeily, V2_BT_T_Irtoaa, V2_BT_T_Putoaa
    dw V2_BT_T_Maassa, V2_BT_T_JuoksuVaroitus, V2_BT_T_Juoksu, V2_BT_T_Maassa

; Ajastin kuluu. Z = 1: aika loppui
V2_BT_Aika:
    LDA.L V2_BT_Ajastin
    DEC
    STA.L V2_BT_Ajastin
    RTS

V2_BT_T_Varoitus:
    JSR V2_BT_Poly
    JSR V2_BT_Aika
    BNE .paluu
    LDA.W #!BT_Nousu
    JSR V2_BT_Siirry
  .paluu:
    RTS

V2_BT_T_Nousu:
    LDA.W #-!V2_BT_NousuNopeus
    JSR V2_BT_LiikuPystyyn
    BCC .paluu
    JSR V2_BT_Tarahdys
    LDA.W Enemy_health,X
    STA.L V2_BT_Kunto
    LDA.W #!V2_BT_PommiVali
    STA.L V2_BT_Pommiin
    JSR V2_BT_KohtiSamusta
    LDA.W #!BT_Kiipeily
    JSR V2_BT_Siirry
  .paluu:
    RTS

V2_BT_T_Kiipeily:
    LDA.L V2_BT_Kunto                   ; riittävä määrä osumia pudottaa
    SEC
    SBC.W Enemy_health,X
    CMP.W #!V2_BT_PudottavaVahinko
    BCC +
    LDA.W #$0001
    STA.L V2_BT_Tainnos
    BRA V2_BT_Pudota
+   JSR V2_BT_Aika
    BEQ .irti
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .raivo
    LDA.W #!V2_BT_KiipeilyNopeus
    JSR V2_BT_LiikuEteen
    BCC .pommi
    LDA.W Torizo_graphicalProperties,X  ; seinä: takaisin
    EOR.W #$8000
    STA.W Torizo_graphicalProperties,X
    JSR V2_BT_VaihdaLista
    BRA .pommi
  .raivo:                               ; Samuksen päälle ja siitä alas
    LDA.L V2_BT_Ajastin
    CMP.W #!V2_BT_KattoAika-!V2_BT_RaivoKattoAika
    BCS +
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    CLC
    ADC.W #$0006
    CMP.W #$000C
    BCC .irti
+   JSR V2_BT_KaannyKohti
    LDA.W #!V2_BT_KiipeilyRaivossa
    JSR V2_BT_LiikuEteen
    BCC .pommi
    LDA.L V2_BT_Ajastin                 ; Samus on nurkassa
    CMP.W #!V2_BT_KattoAika-!V2_BT_RaivoKattoAika
    BCC .irti
    BRA .pommi
  .pommi:
    LDA.L V2_BT_Pommiin
    DEC
    STA.L V2_BT_Pommiin
    BNE .paluu
    LDA.W #!V2_BT_PommiVali
    STA.L V2_BT_Pommiin
    PHX
    LDY.W #V2_Ammus_Pommi
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    PLX
  .paluu:
    RTS
  .irti:
    LDA.W #!BT_Irtoaa
    JMP.W V2_BT_Siirry

V2_BT_T_Irtoaa:
    JSR V2_BT_Poly
    JSR V2_BT_Aika
    BEQ V2_BT_Pudota
    RTS

V2_BT_Pudota:
    LDA.W #$0100
    STA.W Torizo_YVelocity,X
    LDA.W #!BT_Putoaa
    JMP.W V2_BT_Siirry

V2_BT_T_Putoaa:
    LDA.W Torizo_YVelocity,X
    JSR V2_BT_LiikuPystyyn
    BCS .maassa
    LDA.W Torizo_YVelocity,X
    ADC.W #!V2_BT_PudotusPainovoima
    CMP.W #!V2_BT_PudotusNopein
    BCC +
    LDA.W #!V2_BT_PudotusNopein
+   STA.W Torizo_YVelocity,X
    RTS
  .maassa:
    JSR V2_BT_Tarahdys
    JSR V2_BT_KohtiSamusta
    LDA.L V2_BT_Tainnos
    BNE .tainnoksissa
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .kavelemaan
    LDA.W #!V2_BT_RyntaysVaroitus+30    ; juoksun alku sytyttää valon jo aiemmin
    PHX
    JSL V2_ValoPois
    PLX
    JSR V2_BT_Huuto2
    LDA.W #!BT_JuoksuVaroitus
    JMP.W V2_BT_Siirry
  .tainnoksissa:
    LDA.W #!BT_Maassa
    JSR V2_BT_Siirry
    LDA.W #!V2_BT_TainnosAika
    STA.L V2_BT_Ajastin
    RTS
  .kavelemaan:
    LDA.W #!BT_Maassa
    JMP.W V2_BT_Siirry

V2_BT_T_JuoksuVaroitus:
    JSR V2_BT_Aika
    BNE .paluu
    JSL V2_ValoPaalle
    LDX.W EnemyIndex
    LDA.W #!BT_Juoksu
    JSR V2_BT_Siirry
  .paluu:
    RTS

V2_BT_T_Juoksu:
    LDA.W #!V2_BT_RyntaysNopeus
    JSR V2_BT_LiikuEteen
    BCC .paluu
    JSR V2_BT_Tarahdys
    LDA.W #!BT_Seina
    JSR V2_BT_Siirry
  .paluu:
    RTS

; Lattialla paikallaan. Lopuksi tavallinen taistelu jatkuu kävelystä.
V2_BT_T_Maassa:
    JSR V2_BT_Aika
    BNE .paluu
    JSR V2_BT_KohtiSamusta
    LDA.W #Function_Torizo_NormalMovement
    STA.W Torizo_function,X
    LDA.W #Function_Torizo_Movement_Walking
    STA.W Torizo_movementFunction,X
    STZ.W Torizo_XVelocity,X
    LDA.W #$0100
    STA.W Torizo_YVelocity,X
    LDA.W #$0000
    STA.L Torizo_turnAroundTimer,X
    STA.L V2_BT_Odotus
    LDA.W Torizo_graphicalProperties,X
    ASL                                 ; C = oikealle
    LDA.W #$0000
    ROL
    BIT.W Torizo_behavioralProperties,X
    BVC +
    ORA.W #$0002                        ; pää on poissa
+   ASL
    PHX
    TAX
    LDA.L .kavely,X
    PLX
    STA.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
  .paluu:
    RTS
  .kavely:
    dw InstList_Torizo_FacingLeft_Walking_LeftLegMoving, InstList_Torizo_FacingRight_Walking_RightLegMoving
    dw InstList_Torizo_FacingLeft_Faceless_Walking_LeftLegMoving, InstList_Torizo_FacingRight_Faceless_Walking_RightLegMoving

; Suunta Samusta kohti.
V2_BT_KohtiSamusta:
    LDA.W Enemy_XPosition,X
    CMP.W SamusXPosition                ; C = 1: Samus on vasemmalla
    LDA.W Torizo_graphicalProperties,X
    AND.W #$1FFF
    BCS +
    ORA.W #$8000
+   STA.W Torizo_graphicalProperties,X
    RTS

; Sama, ja kiipeilyn kuva vaihtuu, jos suunta muuttui.
V2_BT_KaannyKohti:
    LDA.W Torizo_graphicalProperties,X
    PHA
    JSR V2_BT_KohtiSamusta
    PLA
    EOR.W Torizo_graphicalProperties,X
    BPL +
V2_BT_VaihdaLista:
    LDY.W #V2_BT_Lista_LeftKiipeily
    LDA.W Torizo_graphicalProperties,X
    BPL ++
    LDY.W #V2_BT_Lista_RightKiipeily
++  TYA
    STA.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
+   RTS

; A = nopeus eteenpäin. C = 1: seinä
V2_BT_LiikuEteen:
    LDY.W Torizo_graphicalProperties,X
    BMI +
    EOR.W #$FFFF
    INC
+   JSR V2_BT_Matka
    JSL MoveEnemyRightBy_14_12_IgnoreSlopes
    RTS

; A = nopeus alaspäin. C = 1: lattia tai katto
V2_BT_LiikuPystyyn:
    JSR V2_BT_Matka
    JSL MoveEnemyDownBy_14_12
    RTS

V2_BT_Matka:                            ; $14.$12 = A / 256
    STZ.B DP_Temp12
    STZ.B DP_Temp14
    CMP.W #$8000
    BCC +
    DEC.B DP_Temp14
+   STA.B DP_Temp13
    RTS

V2_BT_Tarahdys:
    LDA.W #$0004
    STA.W EarthquakeType
    LDA.W #$0020
    STA.W EarthquakeTimer
    PHX
    LDA.W #!BT_Aani_Rysays
    JSL QueueSound_Lib2_Max6
    PLX
    RTS

; Katosta varisee pölyä pomon kohdalla.
V2_BT_Poly:
    LDA.W NMI_FrameCounter
    AND.W #$0001
    BNE .paluu
    PHX
    LDY.W #V2_Ammus_Poly
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
    PLX
  .paluu:
    RTS

; EnemyGraphicsDrawnHook: kutsutaan joka ruudulla, kun kaikki on piirretty. Kattokuvan sisältö ylösalaisin.
V2_BT_Piirra:
    PEA.W $AAAA                         ; kutsuja palauttaa pankin
    PLB
    PLB
    LDA.W Enemy_ID
    CMP.W #EnemyHeaders_BombTorizo
    BNE .paluu
    LDA.W Enemy_properties
    BIT.W #$0300                        ; näkymätön tai poistettu
    BNE .paluu
    LDX.W Enemy_spritemap
    CPX.W #V2_BT_KattoKuvat
    BCC .paluu
    CPX.W #V2_BT_KattoKuvatLoppu
    BCS .paluu
    LDY.W $000A,X
    LDA.W $0000,Y
    STA.B DP_Temp1A                     ; kuvan osia
    INY
    INY
    LDX.W OAMStack
  .osa:
    LDA.W Enemy_XPosition
    SEC
    SBC.W Layer1XPosition
    CLC
    ADC.W $0000,Y
    STA.B DP_Temp14
    LDA.W Enemy_YPosition
    SEC
    SBC.W Layer1YPosition
    SEC
    SBC.W $0002,Y
    STA.B DP_Temp12
    PHY
    LDA.W $0004,Y
    TAY
    LDA.W $0000,Y
    BEQ .osaValmis
    STA.B DP_Temp18                     ; spritejä
    INY
    INY
  .sprite:
    CPX.W #$0200
    BCS .taynna
    JSR V2_BT_PiirraSprite
    INX #4
    INY #5
    DEC.B DP_Temp18
    BNE .sprite
  .osaValmis:
    PLA
    CLC
    ADC.W #$0008
    TAY
    DEC.B DP_Temp1A
    BNE .osa
    STX.W OAMStack
  .paluu:
    RTL
  .taynna:
    PLA
    LDA.W #$01FC
    STA.W OAMStack
    RTL

; X = paikka OAM:ssa, Y = sprite: X-siirto (9 bittiä, $8000 = iso), Y-siirto (tavu), laatta ja ominaisuudet.
V2_BT_PiirraSprite:
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp16
    LDA.W $0000,Y
    CLC
    ADC.B DP_Temp14
    STA.W OAMLow,X
    BIT.W #$0100
    BEQ +
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp16)
+   LDA.W $0002,Y
    AND.W #$00FF
    CMP.W #$0080
    BCC +
    ORA.W #$FF00
+   EOR.W #$FFFF                        ; -y - koko = ~y + 1 - koko
    SEC
    ADC.B DP_Temp12
    SEC
    SBC.W #$0008
    PHA
    LDA.W $0000,Y
    BPL .pieni
    LDA.B (DP_Temp16)
    ORA.L MapOfOAMIndex_sizeBit,X
    STA.B (DP_Temp16)
    PLA
    SEC
    SBC.W #$0008
    BRA +
  .pieni:
    PLA
+   CMP.W #$00E0                        ; kuvan ylä- tai alapuolella
    BCC +
    CMP.W #$FFF1
    BCS +
    LDA.W #$00F0
+   SEP #$20
    STA.W OAMLow+1,X
    REP #$20
    LDA.W $0003,Y
    EOR.W #$8000
    STA.W OAMLow+2,X
    RTS
warnpc !ROM_V2_BT_85_Loppu+1

; === Lattian lohko ===========================================================
; Vain Golden Torizo käyttää tätä.
org !ROM_V2_BT_84_Alku

V2_PLM_Lista:
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw Instruction_PLM_TimerEqualsY_8Bit : db !V2_BT_LohkonVaroitus
  .varoitus:
    dw $0006,V2_PLM_Kuva_Tarina1
    dw $0006,V2_PLM_Kuva_Tarina2
    dw Instruction_PLM_DecrementTimer_GotoYIfNonZero, .varoitus
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1 : db $0A
    dw $0004,V2_PLM_Kuva_Muru1
    dw $0004,V2_PLM_Kuva_Muru2
    dw !V2_BT_PiikkienAika,V2_PLM_Kuva_Piikki
    dw $0006,V2_PLM_Kuva_Muru2
    dw $0006,V2_PLM_Kuva_Muru1
    dw Instruction_PLM_DrawPLMBlock
    dw Instruction_PLM_Delete

V2_PLM_Kuva_Tarina1: dw $0001,$8052,$0000
V2_PLM_Kuva_Tarina2: dw $0001,$8C52,$0000
V2_PLM_Kuva_Muru1:   dw $0001,$8053,$0000
V2_PLM_Kuva_Muru2:   dw $0001,$8054,$0000
V2_PLM_Kuva_Piikki:  dw $0001,$A056,$0000
warnpc !ROM_V2_BT_84_Loppu+1

; === Ammukset ================================================================
; Ominaisuudet: $8000 = ammuttavissa, $4000 = ei katoa osumasta, $2000 = ei osu Samukseen, alimmat 12 bittiä = vahinko.
org !ROM_V2_BT_86_Alku

V2_Ammus_Pommi:
    dw V2_Pommi_Alku, V2_Pommi_Kadessa, V2_Pommi_Lista
    db 6, 6
    dw $9008, $0000, InstList_EnemyProjectile_Shot_TorizoChozoOrbs
V2_Ammus_Poly:
    dw V2_Poly_Alku, V2_Poly_Liike, V2_Poly_Lista
    db 0, 0
    dw $3000, $0000, InstList_EnemyProjectile_Delete

; Y = ammus
V2_Pommi_Alku:
    LDA.W #!V2_BT_PommiKadessa
    STA.W EnemyProjectile_Var0,Y
    TYX
V2_Pommi_Paikka:                        ; X = ammus. Pomon alaspäin roikkuvan pään alla
    LDY.W EnemyIndex
    LDA.W Torizo_graphicalProperties,Y
    ASL
    LDA.W Enemy_XPosition,Y
    BCC +
    ADC.W #2*!V2_BT_PaaSiirto-1
+   SEC
    SBC.W #!V2_BT_PaaSiirto
    STA.W EnemyProjectile_XPositions,X
    LDA.W Enemy_YPosition,Y
    CLC
    ADC.W #$0030
    STA.W EnemyProjectile_YPositions,X
    RTS

; X = ammus. Pommi näkyy hetken pomon kädessä ennen kuin se putoaa.
V2_Pommi_Kadessa:
    DEC.W EnemyProjectile_Var0,X
    BNE V2_Pommi_Paikka
    LDA.W #V2_Pommi_Putoaa
    STA.W EnemyProjectile_PreInstructions,X
    STZ.W EnemyProjectile_XVelocity,X
    STZ.W EnemyProjectile_YVelocity,X
    RTS

V2_Pommi_Putoaa:
    JSR.W Move_EnemyProjectile_Vertically
    BCS .rajahda
    LDA.W EnemyProjectile_YVelocity,X
    CLC
    ADC.W #!V2_BT_PommiPainovoima
    STA.W EnemyProjectile_YVelocity,X
    RTS
  .rajahda:
    LDA.W #!V2_BT_RajahdysSade*$0101
    STA.W EnemyProjectile_Radii,X
    LDA.W #InstList_EnemyProjectile_TorizoChozoOrbs_BreakOnFloor
V2_AsetaLista:                          ; myös Golden Torizo
    STA.W EnemyProjectile_InstListPointers,X
    LDA.W #$0001
    STA.W EnemyProjectile_InstructionTimers,X
    RTS

V2_Pommi_Lista:
    dw $0055,EnemyProjSpritemaps_TorizoChozoOrbs_0
    dw Instruction_EnemyProjectile_GotoY, V2_Pommi_Lista

V2_Poly_Alku:
    LDX.W EnemyIndex
    LDA.W RandomNumberSeed
    XBA
    AND.W #$001F
    SEC
    SBC.W #$0010
    CLC
    ADC.W Enemy_XPosition,X
    STA.W EnemyProjectile_XPositions,Y
    LDA.W #!BT_KattoY
    STA.W EnemyProjectile_YPositions,Y
    LDA.W #$0000
    STA.W EnemyProjectile_YVelocity,Y
    RTS

V2_Poly_Liike:
    LDA.W EnemyProjectile_YVelocity,X
    CLC
    ADC.W #$0010
    STA.W EnemyProjectile_YVelocity,X
    JMP.W Move_EnemyProjectile_Vertically

V2_Poly_Lista:
    dw $0008,EnemyProjSpritemaps_TorizoLandingDustCloud_Right_1
    dw $0008,EnemyProjSpritemaps_TorizoLandingDustCloud_Right_0
    dw $0008,EnemyProjSpritemaps_TorizoLandingDustCloud_Right_2
    dw $0008,EnemyProjSpritemaps_TorizoLandingDustCloud_Right_3
    dw Instruction_EnemyProjectile_Delete

; Vain Golden Torizo käyttää tätä.
; Paineaalto lattiaa pitkin. EnemyProjectile_InitParam0: 0 = vasemmalle, 1 = oikealle
V2_Aalto_Alku:
    LDX.W EnemyIndex
    LDA.W Enemy_YPosition,X
    CLC
    ADC.W #$0028
    STA.W EnemyProjectile_YPositions,Y
    LDA.W Enemy_XPosition,X
    STA.W EnemyProjectile_XPositions,Y
    LDA.W #!V2_BT_AaltoAlku
    LDX.W EnemyProjectile_InitParam0
    BNE +
    LDA.W #-!V2_BT_AaltoAlku
+   STA.W EnemyProjectile_XVelocity,Y
    RTS

V2_Aalto_Liike:
    JSR.W Move_EnemyProjectile_Horizontally
    BCC +
    STZ.W EnemyProjectile_ID,X
    RTS
+   LDA.W EnemyProjectile_XVelocity,X
    BMI .vasen
    CMP.W #!V2_BT_AaltoNopein
    BCS .paluu
    ADC.W #!V2_BT_AaltoKiihtyvyys
    BRA .aseta
  .vasen:
    CMP.W #-!V2_BT_AaltoNopein
    BCC .paluu
    SBC.W #!V2_BT_AaltoKiihtyvyys
  .aseta:
    STA.W EnemyProjectile_XVelocity,X
  .paluu:
    RTS

V2_Aalto_Lista:
    dw $0003,EnemyProjSpritemaps_TorizoChozoOrbs_GoldenTorizoEyeBeam_0
    dw $0003,EnemyProjSpritemaps_TorizoChozoOrbs_GoldenTorizoEyeBeam_1
    dw $0003,EnemyProjSpritemaps_TorizoChozoOrbs_GoldenTorizoEyeBeam_2
    dw Instruction_EnemyProjectile_GotoY, V2_Aalto_Lista
warnpc !ROM_V2_BT_86_Loppu+1
