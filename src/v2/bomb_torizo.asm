; Vaikeutettu Bomb Torizo.
; - Askelten välissä pomo valitsee itse hyökkäyksen: pallot, kaaret, hyppy tai raivossa ryntäys (V2_BT_Valitse).
; - Pallot kimpoavat seinistä ja jäävät lattialle miinoiksi.
; - Jokainen alastulo lähettää paineaallon kumpaankin suuntaan ja murentaa lattian lohkoja hetkeksi piikeiksi.
; - Raivossa pomo ryntää: huone pimenee, pomo kyyristyy, juoksee ja loikkaa lopuksi Samuksen yli. Alta pääsee pakoon.

!BT_Kappale = 5                         ; taistelumusiikki
!BT_LattiaRivi = 13
!BT_LattiaAlku = 2                      ; ensimmäinen lohko oven jälkeen
!BT_LattiaLeveys = 13
!BT_LattiaLohko = $83B0                 ; huoneen lattian lohko: vain näitä murennetaan
!BT_Aani_Huuto = $0027                  ; pomon oma huuto, kirjasto 2
!BT_Aani_Rysays = $0024                 ; superohjuksen räjähdys, kirjasto 2

; Hyökkäysten numerot
!BT_Ei = 0
!BT_Pallot = 1
!BT_Kaaret = 2
!BT_Hyppy = 3
!BT_Ryntays = 4

; === Kytkennät ===============================================================
org EnemyHeaders_BombTorizo+$18         ; mainAI
    dw V2_BT_Main
org EnemyHeaders_BombTorizo+$1C         ; hurtAI: osuma ei pysäytä vaikeutettua pomoa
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

org Instruction_Torizo_SpawnTorizoLandingDustClouds     ; alastulo: PHY : LDY.W #...
    JMP.W V2_BT_Alastulo
    NOP

org Instruction_Torizo_SpawnBombTorizosChozoOrbs        ; PHY : LDY.W #...
    JMP.W V2_BT_Pallot
    NOP

macro V2_BT_KaariaKaskyyn(lista)         ; dw Instruction_Common_TimerInY,$0004
org <lista>+$04
    dw V2_BT_KaskyKaaria
endmacro
    %V2_BT_KaariaKaskyyn(InstList_Torizo_FacingLeft_SonicBooms_LeftFootForward_0)
    %V2_BT_KaariaKaskyyn(InstList_Torizo_FacingLeft_SonicBooms_RightFootForward_0)
    %V2_BT_KaariaKaskyyn(InstList_Torizo_FacingRight_SonicBooms_LeftFootForward_0)
    %V2_BT_KaariaKaskyyn(InstList_Torizo_FacingRight_SonicBooms_RightFootForward_0)

; === Pomon omassa pankissa ===================================================
org !ROM_V2_AA_Alku

V2_BT_Hurt:
    JSL HurtAI_BombTorizo
    LDA.L BR_Vaikea
    BNE V2_BT_Main
    RTL

V2_BT_Main:
    LDX.W EnemyIndex
    JSR.W (Torizo_function,X)
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_BT_Ruutu
+   RTL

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

V2_BT_Alastulo:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.W AreaIndex                     ; sama käsky on Golden Torizolla
    BNE .tavallinen
    JSL V2_BT_Tomahdys
  .tavallinen:
    PHY
    LDY.W #EnemyProjectile_TorizoLandingDustCloud_RightFoot
    JMP.W Instruction_Torizo_SpawnTorizoLandingDustClouds+$04

; Kolme palloa: yksi Samusta kohti, muut sattumanvaraisesti.
V2_BT_Pallot:
    PHY
    LDA.L BR_Vaikea
    BNE .vaikea
    LDY.W #EnemyProjectile_BombTorizoChozoOrbs
    JMP.W Instruction_Torizo_SpawnBombTorizosChozoOrbs+$04
  .vaikea:
    LDA.W #$0001
    LDY.W #V2_Ammus_Pallo
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    LDA.W #$0000
    LDY.W #V2_Ammus_Pallo
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    LDA.W #$0000
    LDY.W #V2_Ammus_Pallo
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    PLY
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
    JSL V2_BT_Valitse                   ; A = hyökkäys
    CMP.W #!BT_Ei
    BEQ .paluu
    CMP.W #!BT_Ryntays
    BEQ .ryntays
    CMP.W #!BT_Hyppy
    BEQ .hyppy
    PHA
    TYA                                 ; hyökkäyslista palaa tähän askeleeseen
    STA.L Torizo_linkInstruction,X
    JSR .jalka
    PLA
    DEC
    BEQ +
    TYA
    CLC
    ADC.W #$0008
    TAY
+   LDA.W .hyokkaykset,Y
    TAY
  .paluu:
    RTL
  .hyppy:
    LDY.W #InstList_Torizo_FacingLeft_JumpingForwards_0
    LDA.W Torizo_graphicalProperties,X
    BPL .paluu
    LDY.W #InstList_Torizo_FacingRight_JumpingForwards_0
    RTL
  .ryntays:
    LDY.W #V2_BT_RyntaysVasen
    LDA.W Torizo_graphicalProperties,X
    BPL .paluu
    LDY.W #V2_BT_RyntaysOikea
    RTL
  .jalka:                               ; Y = suunta ja edessä oleva jalka: bitit $8000 ja $2000
    LDA.W Torizo_graphicalProperties,X
    AND.W #$A000
    XBA
    LSR #4                              ; $80 -> 8, $20 -> 2
    CMP.W #$0008
    BCC +
    SBC.W #$0004
+   TAY
    RTS
  .hyokkaykset:                         ; vasen/vasen jalka, vasen/oikea, oikea/oikea, oikea/vasen
    dw InstList_Torizo_FacingLeft_SpewingChozoOrbs_LeftFootFwd_0, InstList_Torizo_FacingLeft_SpewingChozoOrbs_RightFootFwd_0
    dw InstList_Torizo_FacingRight_SpewingChozoOrbs_RightFootFwd_0, InstList_Torizo_FacingRight_SpewingChozoOrbs_LeftFootFwd_0
    dw InstList_Torizo_FacingLeft_SonicBooms_LeftFootForward_0, InstList_Torizo_FacingLeft_SonicBooms_RightFootForward_0
    dw InstList_Torizo_FacingRight_SonicBooms_RightFootForward_0, InstList_Torizo_FacingRight_SonicBooms_LeftFootForward_0

; Ryntäys: varoitus, juoksu (V2_BT_Juoksu) ja joko loikka tai törmäys seinään.
macro V2_BT_RyntaysListat(nimi, suunta, jalka1, jalka2, kaannos)
V2_BT_Ryntays<nimi>:
    dw Instruction_Common_Enemy0FB2_InY, Function_Torizo_Movement_Attacking
    dw V2_BT_KaskyVaroitus
    dw !V2_BT_RyntaysVaroitus,ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_0
    dw V2_BT_KaskyValo
    dw Instruction_Common_Enemy0FB2_InY, V2_BT_Juoksu
V2_BT_Juoksu<nimi>:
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
    dw Instruction_Common_GotoY, V2_BT_Juoksu<nimi>
V2_BT_Seina<nimi>:
    dw Instruction_Common_Enemy0FB2_InY, Function_Torizo_Movement_Attacking
    dw V2_BT_KaskySeina
    dw !V2_BT_SeinaTauko,ExtendedSpritemaps_Torizo_Jumping_Falling_Facing<suunta>_0
    dw V2_BT_KaskyKaannos
    dw InstList_Torizo_Facing<suunta>_Faceless_<kaannos>
    dw Instruction_Common_GotoY, InstList_Torizo_Facing<suunta>_<kaannos>
endmacro
    %V2_BT_RyntaysListat(Vasen, Left, Right, Left, TurningLeft)
    %V2_BT_RyntaysListat(Oikea, Right, Left, Right, TurningRight)

V2_BT_KaskyKaaria:                      ; kaaria tulee pareittain
    JSL Instruction_Common_TimerInY
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #!V2_BT_KaariPareja
    STA.W Enemy_loopCounter,X
+   RTL
V2_BT_KaskyVaroitus:
    JSL V2_BT_Varoitus
    RTL
V2_BT_KaskyValo:
    JSL V2_ValoPaalle
    RTL
V2_BT_KaskySeina:
    JSL V2_BT_Rysays
    RTL
V2_BT_KaskyKaannos:                     ; päättömällä on omat käskylistansa
    BIT.W Torizo_behavioralProperties,X
    BVS .paaton
    INY
    INY
    RTL
  .paaton:
    LDA.W $0000,Y
    TAY
    RTL

; Liikerutiini juoksun aikana, joka ruudulla.
V2_BT_Juoksu:
    JSL V2_BT_JuoksuAskel               ; A = 0 jatkuu, 1 seinä, 2 loikka
    TAY
    BEQ .paluu
    LDA.W Torizo_graphicalProperties,X
    ASL                                 ; C = oikealle
    TYA
    ROL
    ASL
    TAY
    LDA.W .listat-4,Y
    STA.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
  .paluu:
    RTS
  .listat:                              ; vasen, oikea
    dw V2_BT_SeinaVasen, V2_BT_SeinaOikea
    dw InstList_Torizo_FacingLeft_JumpingForwards_0, InstList_Torizo_FacingRight_JumpingForwards_0
warnpc !ROM_V2_AA_Loppu+1

; === Yhteinen koodipankki ====================================================
org V2_PohjaLoppu

; Pomon alustus, juuri ennen kuin huone kirkastuu. X = vihollinen.
V2_BT_Alusta:
    LDA.L BR_Vaikea
    BNE .vaikea
    JML Spawn_BombTorizoHaze
  .vaikea:                              ; ei usvaa: musta jää mustaksi
    LDX.W EnemyIndex
    LDA.W #!V2_BT_Kunto
    STA.W Enemy_health,X
    LDA.W #$0000
    STA.L V2_Vaihe
    STA.L V2_Askeleet
    STA.L V2_Hyokkays
    STA.L V2_Hiljaisuus
    LDA.W #!V2_BT_Valo
    LDY.W #!V2_BT_RaivoValo
    JSL V2_ValoAlusta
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
    LDA.W Enemy_health,X
    CMP.W #!V2_BT_RaivoRaja
    RTL

V2_BT_VertaaPaa:
    LDA.L BR_Vaikea
    BNE .vaikea
    LDA.W Enemy_health,X
    CMP.W #$0064
    RTL
  .vaikea:
    LDA.W Enemy_health,X
    CMP.W #!V2_BT_PaaRaja
    RTL

; Vatsa hajosi: musiikki vaikenee ja huone on musta, sitten palaa himmeämpi valo.
V2_BT_Raivo:
    PHX
    PHY
    LDA.W #$0002
    STA.L V2_Vaihe
    LDA.W #$0001
    STA.L V2_ValoTaso
    LDA.W #!V2_BT_RaivonHiljaisuus
    JSL V2_ValoPois
    LDA.W #!V2_BT_RaivonHiljaisuus
    LDY.W #!BT_Kappale
    JSL V2_Hiljenna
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
    LDA.W Torizo_function,X             ; kaikki liikkeet nopeutuvat, kun käskyn ajastin kuluu välillä kaksi kerralla
    CMP.W #Function_Torizo_NormalMovement
    BNE .valmis
    LDA.W NMI_FrameCounter
    AND.W #!V2_BT_NopeusMaski
    BNE .valmis
    LDA.W Enemy_instTimer,X
    CMP.W #$0002
    BCC .valmis
    DEC.W Enemy_instTimer,X
  .valmis:
    RTL
  .kuoli:
    LDA.W #$0003
    STA.L V2_Vaihe
    LDA.W #$0000
    STA.L V2_ValoTaso
    STA.L V2_Hiljaisuus
    JSL V2_ValoPaalle
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTL

; Valitsee hyökkäyksen askeleen alussa. Palauttaa A:ssa numeron. X ja Y säilyvät.
V2_BT_Valitse:
    PHY
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_BT_AskeliaValissa
    BCC .ei
    LDA.W SamusXPosition                ; vain kun Samus on edessä. Pomo kääntyy itse
    SEC
    SBC.W Enemy_XPosition,X
    EOR.W Torizo_graphicalProperties,X
    BPL .ei
    LDY.W #$0010
    LDA.W Torizo_behavioralProperties,X
    ASL
    BMI .arvo                           ; pää on poissa
    LDY.W #$0008
    BCS .arvo                           ; vatsa on poissa
    LDY.W #$0000
  .arvo:
    PHY
    JSL GenerateRandomNumber
    AND.W #$0007
    CLC
    ADC.B $01,S
    PLY
    PHX
    TAX
    LDA.L .arvat,X
    PLX
    AND.W #$00FF
    BEQ .kavele
    CMP.W #!BT_Kaaret
    BNE +
    LDY.W Missiles                      ; kuten alkuperäinen: kun ohjukset ovat vähissä, tulee palloja, joista niitä saa
    CPY.W #$0005
    BCS +
    LDA.W #!BT_Pallot
+   STA.L V2_Hyokkays
    CMP.W #!BT_Hyppy
    BNE +
    JSR V2_BT_Loikkaa
+   LDA.W #$0000
    STA.L V2_Askeleet
    LDA.L V2_Hyokkays
    PLY
    RTL
  .kavele:
  .ei:
    LDA.W #!BT_Ei
    PLY
    RTL
  .arvat:                               ; taistelu, raivo ja päätön: kahdeksan yhtä todennäköistä
    db !BT_Ei, !BT_Pallot, !BT_Pallot, !BT_Pallot, !BT_Kaaret, !BT_Hyppy, !BT_Hyppy, !BT_Hyppy
    db !BT_Pallot, !BT_Pallot, !BT_Kaaret, !BT_Hyppy, !BT_Hyppy, !BT_Ryntays, !BT_Ryntays, !BT_Ryntays
    db !BT_Ei, !BT_Hyppy, !BT_Hyppy, !BT_Hyppy, !BT_Ryntays, !BT_Ryntays, !BT_Ryntays, !BT_Ryntays

; Hyppy siihen, missä Samus on nyt. Ilmassa ollaan noin 50 ruutua.
V2_BT_Loikkaa:
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    STA.B DP_Temp12
    ASL
    ASL
    CLC
    ADC.B DP_Temp12
    BPL .oikealle
    CMP.W #-!V2_BT_HypynNopein
    BCS .aseta
    LDA.W #-!V2_BT_HypynNopein
    BRA .aseta
  .oikealle:
    CMP.W #!V2_BT_HypynNopein
    BCC .aseta
    LDA.W #!V2_BT_HypynNopein
  .aseta:
    STA.W Torizo_XVelocity,X
    LDA.W #-!V2_BT_HypynNousu
    STA.W Torizo_YVelocity,X
    LDA.W #!V2_BT_HypynPainovoima
    STA.W Torizo_YAcceleration,X
    RTS

V2_BT_Varoitus:
    PHX
    PHY
    LDA.W #!V2_BT_RyntaysVaroitus+30    ; juoksun alku sytyttää valon jo aiemmin
    JSL V2_ValoPois
    JSR V2_BT_Huuto
    PLY
    PLX
    RTL

; Yksi ruutu juoksua. Palauttaa A: 0 = jatkuu, 1 = seinä, 2 = loikka alkaa. X = vihollinen.
V2_BT_JuoksuAskel:
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    STA.B DP_Temp12
    EOR.W Torizo_graphicalProperties,X
    BPL .juokse                         ; Samus on jo takana
    LDA.B DP_Temp12
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!V2_BT_LoikanEtaisyys
    BCS .juokse
    JSR .nopeus
    STA.W Torizo_XVelocity,X
    LDA.W #-!V2_BT_LoikanNousu
    STA.W Torizo_YVelocity,X
    LDA.W #!V2_BT_HypynPainovoima
    STA.W Torizo_YAcceleration,X
    LDA.W #$0002
    RTL
  .juokse:
    STZ.B DP_Temp12
    STZ.B DP_Temp14
    JSR .nopeus
    BPL +
    DEC.B DP_Temp14
+   STA.B DP_Temp13
    JSL MoveEnemyRightBy_14_12_IgnoreSlopes
    LDA.W #$0000
    ROL                                 ; C = seinä
    RTL
  .nopeus:
    LDA.W Torizo_graphicalProperties,X
    BMI +
    LDA.W #-!V2_BT_RyntaysNopeus
    RTS
+   LDA.W #!V2_BT_RyntaysNopeus
    RTS

; Törmäys seinään: tärähdys ja lattia murenee.
V2_BT_Rysays:
    PHX
    PHY
    LDA.W #$0004
    STA.W EarthquakeType
    LDA.W #$0020
    STA.W EarthquakeTimer
    LDA.W #!BT_Aani_Rysays
    JSL QueueSound_Lib2_Max6
    JSR V2_BT_MurennaLattiaa
    PLY
    PLX
    RTL

; Alastulo hypystä: paineaallot kumpaankin suuntaan ja lattia murenee.
V2_BT_Tomahdys:
    PHX
    PHY
    LDA.W #$0000
    LDY.W #V2_Ammus_Aalto
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    LDA.W #$0001
    LDY.W #V2_Ammus_Aalto
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    JSR V2_BT_MurennaLattiaa
    PLY
    PLX
    RTL

; Kaksi vierekkäistä lohkoa Samuksen alta ja raivossa lisäksi kaksi muualta.
V2_BT_MurennaLattiaa:
    LDA.W SamusXPosition
    SEC
    SBC.W #$0008
    LSR #4
    JSR V2_BT_MurennaPari
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .valmis
    JSL GenerateRandomNumber
    AND.W #$0007
    CLC
    ADC.W #!BT_LattiaAlku+2
    JSR V2_BT_MurennaPari
  .valmis:
    RTS

; A = vasen sarake
V2_BT_MurennaPari:
    PHA
    JSR V2_BT_MurennaLohko
    PLA
    INC
V2_BT_MurennaLohko:
    CMP.W #!BT_LattiaAlku
    BCC .paluu
    CMP.W #!BT_LattiaAlku+!BT_LattiaLeveys
    BCS .paluu
    ADC.W #!BT_LattiaRivi*16
    STA.W CurrentBlockIndex
    LDY.W #$0000                        ; montako lohkoa on jo rikki
    LDX.W #$004E
-   LDA.W PLM_IDs,X
    CMP.W #V2_PLM_Murenee
    BNE +
    INY
+   DEX
    DEX
    BPL -
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .raivo
    CPY.W #!V2_BT_LohkojaKerralla
    BCS .paluu
  .raivo:
    CPY.W #!V2_BT_LohkojaRaivossa
    BCS .paluu
    LDA.W #V2_PLM_Murenee
    JSL Spawn_PLM_to_CurrentBlockIndex
  .paluu:
    RTS

V2_BT_Loppu85:
warnpc !ROM_V2_85_Loppu+1

; === Lattian lohko ===========================================================
; Lohko pysyy koko ajan kiinteänä, vain pinta muuttuu piikeiksi. Samus tai pomo ei voi jäädä sen sisään.
org !ROM_V2_84_Alku

V2_PLM_Murenee:
    dw V2_PLM_Alku, V2_PLM_Lista

V2_PLM_Alku:                            ; Y = PLM
    LDX.W PLM_BlockIndices,Y
    LDA.L LevelData,X
    CMP.W #!BT_LattiaLohko
    BNE .pois
    STA.W PLM_Vars,Y
    RTS
  .pois:
    LDA.W #$0000
    STA.W PLM_IDs,Y
    RTS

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
warnpc !ROM_V2_84_Loppu+1

; === Ammukset ================================================================
; Ominaisuudet: $8000 = ammuttavissa, $4000 = ei katoa osumasta, $2000 = ei osu Samukseen, alimmat 12 bittiä = vahinko.
org !ROM_V2_86_Alku

V2_Ammus_Pallo:
    dw V2_Pallo_Alku, V2_Pallo_Liike, InstList_EnemyProjectile_TorizoChozoOrbs_Left
    db 7, 7
    dw $9008, $0000, InstList_EnemyProjectile_Shot_TorizoChozoOrbs
V2_Ammus_Miina:
    dw V2_Pallo_Alku, V2_Miina_Odota, InstList_EnemyProjectile_TorizoChozoOrbs_Left
    db 7, 7
    dw $9008, $0000, InstList_EnemyProjectile_Shot_TorizoChozoOrbs
V2_Ammus_Aalto:
    dw V2_Aalto_Alku, V2_Aalto_Liike, V2_Aalto_Lista
    db 6, 8
    dw $1008, $0000, InstList_EnemyProjectile_Delete

; Y = ammus. EnemyProjectile_InitParam0: 1 = kohti Samusta
V2_Pallo_Alku:
    LDA.W EnemyProjectile_InitParam0
    BEQ +
    JMP.W UNUSED_InitializeTorizoChozoOrbToTargetSamus
+   JMP.W InitAI_EnemyProjectile_BombTorizoChozoOrbs

; X = ammus
V2_Pallo_Liike:
    JSR.W Move_EnemyProjectile_Horizontally
    BCC .pysty
    LDA.W EnemyProjectile_XVelocity,X
    EOR.W #$FFFF
    INC
    STA.W EnemyProjectile_XVelocity,X
  .pysty:
    JSR.W Move_EnemyProjectile_Vertically
    BIT.W EnemyProjectile_YVelocity,X
    BMI .ilmassa
    BCS .lattia
  .ilmassa:
    LDA.W EnemyProjectile_YVelocity,X
    CLC
    ADC.W #$0012
    STA.W EnemyProjectile_YVelocity,X
    RTS
  .lattia:
    LDA.W EnemyProjectile_YPositions,X
    AND.W #$FFF0
    ORA.W #$0006
    STA.W EnemyProjectile_YPositions,X
    LDA.W EnemyProjectile_Var1,X        ; raivossa pallo pomppaa kerran ennen kuin jää lattialle
    BNE .miinaksi
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .miinaksi
    INC.W EnemyProjectile_Var1,X
    LDA.W #$FE00
    STA.W EnemyProjectile_YVelocity,X
    RTS
  .miinaksi:
    PHX
    LDY.W #$0000
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    CMP.W #V2_Ammus_Miina
    BNE +
    INY
+   DEX
    DEX
    BPL -
    PLX
    CPY.W #!V2_BT_Miinoja
    BCS V2_Miina_Rajahda
    LDA.W #V2_Ammus_Miina
    STA.W EnemyProjectile_ID,X
    LDA.W #V2_Miina_Odota
    STA.W EnemyProjectile_PreInstructions,X
    LDA.W #!V2_BT_MiinaAika
    STA.W EnemyProjectile_Var0,X
    RTS

V2_Miina_Odota:
    DEC.W EnemyProjectile_Var0,X
    BEQ V2_Miina_Rajahda
    LDA.W EnemyProjectile_Var0,X
    CMP.W #!V2_BT_MiinaVilkku
    BNE .paluu
    LDA.W #V2_Miina_Vilkkuu
    BRA V2_AsetaLista
  .paluu:
    RTS

V2_Miina_Rajahda:
    LDA.W #InstList_EnemyProjectile_TorizoChozoOrbs_BreakOnFloor
V2_AsetaLista:
    STA.W EnemyProjectile_InstListPointers,X
    LDA.W #$0001
    STA.W EnemyProjectile_InstructionTimers,X
    RTS

V2_Miina_Vilkkuu:
    dw $0006,EnemyProjSpritemaps_Blank_Default
    dw $0006,EnemyProjSpritemaps_TorizoChozoOrbs_0
    dw Instruction_EnemyProjectile_GotoY, V2_Miina_Vilkkuu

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
warnpc !ROM_V2_86_Loppu+1
