; Vaikeutettu Golden Torizo.
; - Askelten välissä pomo valitsee itse hyökkäyksen (V2_GT_Valitse): pallot, ääniaallot, silmäsäteet tai hyppy Samuksen päälle.
; - Hän nappaa edestä tulevan ohjuksen ja superohjuksen ja heittää sen takaisin. Kädet ylhäällä häneen tehoaa kaikki. Heti nappauksen
;   jälkeen hän ei nappaa uutta vaan loikkaa ammusten yli Samuksen päälle. Selkään osuu aina.
; - Jokainen alastulo lähettää paineaallon kumpaankin suuntaan ja murentaa lattian lohkoja hetkeksi piikeiksi.
; - Raivossa ohjukset hakeutuvat, paineaaltoja on kaksi peräkkäin ja mukaan tulevat munat. Huone pimenee, kun hän nostaa ohjuksen.
; - Yläkertaan ei voi jäädä ampumaan: sinne lentää hakeutuva ohjus jo ennen raivoa.
; Paineaallon liike ja murenevan lohkon käskyt ovat tiedostossa bomb_torizo.asm.

V2_GT_NappausTauko = !V2_PomonMuisti+$00 ; ruutuja, joiden ajan pomo ei nappaa uutta ohjusta

!GT_Kappale = 5                         ; taistelumusiikki
!GT_HuoneenLeveys = 32
!GT_LattiaRivi = 26
!GT_LattiaAlku = 2
!GT_LattiaLeveys = 28
!GT_YlakerranRaja = 208                 ; Samus on huoneen yläkerrassa, kun Y on tätä pienempi

; Hyökkäysten numerot
!GT_Ei = 0
!GT_Pallot = 1
!GT_Kaaret = 2
!GT_Silmat = 3
!GT_Munat = 4
!GT_Ohjus = 5
!GT_Hyppy = 6

; === Kytkennät ===============================================================
org EnemyHeaders_GoldenTorizo+$18       ; mainAI
    dw V2_GT_Main
org EnemyHeaders_GoldenTorizo+$1C       ; hurtAI: osuma ei pysäytä vaikeutettua pomoa
    dw V2_GT_Hurt

org InitAI_Torizo_GTCode                ; JSR.W LoadInitialGoldenTorizoPalettes
    JSR.W V2_GT_Alustus

org Function_GoldenTorizo_WakeIfSamusIsBelowAndRightOfTargetPos_return-$06  ; LDA.W #$0001 : STA.W Enemy.instTimer,X
    JSL V2_GT_Heraa
    NOP #2

org Inst_Torizo_StartFightMusic_GoldenTorizoBellyPaletteFX  ; LDA.W #$0005 : JSL QueueMusic
    JSL V2_GT_Taistelu
    NOP #3

org Instruction_GoldenTorizo_GotoY_JumpForwards_IfAtLeast70Pixel    ; jokaisen askeleen alussa: LDA.W #$0070
    JMP.W V2_GT_Askel

org Instruction_GoldenTorizo_CallY_25Chance_IfHealthLessThan789     ; LDA.W #$0788 : CMP.W Enemy.health,X
    JSL V2_GT_VertaaMunat
    NOP #2

org ShotReaction_GoldenTorizo_Normal_Missile        ; LDA.W SamusProjectile_Directions,Y
    JMP.W V2_GT_Ohjus
org ShotReaction_GoldenTorizo_Normal_SuperMissile   ; JSR.W CheckIfTorizoIsFacingSamus
    JMP.W V2_GT_Superohjus

org Instruction_GoldenTorizo_SpawnSuperMissile      ; PHY : LDY.W #...
    JMP.W V2_GT_Heitto
    NOP

org Goto_GoldenTorizoHealthBasedPaletteHandling+$03 ; JSL GoldenTorizo_HealthBasedPalette_Handling
    JSL V2_GT_Varit

org Instruction_GoldenTorizo_SpawnChozoOrbs+$01 ; LDY.W #EnemyProjectile_GoldenTorizoChozoOrbs : JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    JSL V2_GT_Pallo
    NOP #3

; === Pomon omassa pankissa ===================================================
org !ROM_V2_GT_Oma_Alku

V2_GT_Hurt:
    JSL HurtAI_GoldenTorizo
    LDA.L BR_Vaikea
    BNE V2_GT_Main
    RTL

V2_GT_Main:
    JSL MainAI_GoldenTorizo
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_GT_Ruutu
+   RTL

V2_GT_Alustus:
    JSR.W LoadInitialGoldenTorizoPalettes
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_GT_Alusta
+   RTS

; Käsky jokaisen askeleen alussa. Y = osoitin hyppylistaan, sen jälkeen seuraava käsky.
V2_GT_Askel:
    LDA.L BR_Vaikea
    BNE .vaikea
    LDA.W #$0070
    JMP.W Instruction_GoldenTorizo_GotoY_JumpForwards_IfAtLeast70Pixel+$03
  .vaikea:
    LDA.W Torizo_behavioralProperties,X ; osuma ei lamauta
    AND.W #$DFFF
    STA.W Torizo_behavioralProperties,X
    JSL V2_GT_Valitse                   ; A = hyökkäys
    CMP.W #!GT_Ei
    BEQ .kavele
    CMP.W #!GT_Hyppy
    BEQ .hyppy
    CMP.W #!GT_Ohjus
    BNE +
    PHA
    LDA.W Torizo_behavioralProperties,X ; kädet ylhäällä: kaikki tehoaa
    ORA.W #$1000
    STA.W Torizo_behavioralProperties,X
    PLA
+   PHA
    TYA                                 ; hyökkäyslista palaa tähän askeleeseen
    INC
    INC
    STA.L Torizo_linkInstruction,X
    LDA.W Torizo_graphicalProperties,X  ; suunta ja edessä oleva jalka: bitit $8000 ja $2000 -> 4 ja 2
    AND.W #$A000
    XBA
    LSR #4
    CMP.W #$0008
    BCC +
    SBC.W #$0004
+   STA.B DP_Temp12
    PLA
    DEC
    ASL #3
    ADC.B DP_Temp12
    TAY
    LDA.W .hyokkaykset,Y
    TAY
    RTL
  .hyppy:
    JSL V2_GT_Loikkaa
    LDA.W $0000,Y
    TAY
    RTL
  .kavele:
    INY
    INY
    RTL
  .hyokkaykset:                         ; vasen/vasen jalka, vasen/oikea, oikea/oikea, oikea/vasen
    dw InstList_GoldenTorizo_SpewChozoOrbs_FacingLeft_LeftFootFwd_0, InstList_GoldenTorizo_SpewChozoOrbs_FaceLeft_RightFootFwd_0
    dw InstList_GoldenTorizo_SpewChozoOrb_FacingLeft_RightFootFwd_0, InstList_GoldenTorizo_SpewChozoOrb_FacingLeft_LeftFootFwd_0
    dw InstList_GoldenTorizo_SonicBooms_FacingLeft_LeftFootFwd_0, InstList_GoldenTorizo_SonicBooms_FacingLeft_RightFootFwd_0
    dw InstList_GoldenTorizo_SonicBooms_FacingRight_RightFootFwd_0, InstList_GoldenTorizo_SonicBooms_FacingRight_LeftFootFwd_0
    dw InstList_GoldenTorizo_EyeBeamAttack_0, InstList_GoldenTorizo_EyeBeamAttack_0
    dw InstList_GoldenTorizo_EyeBeamAttack_0, InstList_GoldenTorizo_EyeBeamAttack_0
    dw InstList_GoldenTorizo_ReleaseGoldenTorizoEggs_0, InstList_GoldenTorizo_ReleaseGoldenTorizoEggs_0
    dw InstList_GoldenTorizo_ReleaseGoldenTorizoEggs_0, InstList_GoldenTorizo_ReleaseGoldenTorizoEggs_0
    dw InstList_GoldenTorizo_CaughtSuper_FacingLeft_LeftLegFwd, InstList_GoldenTorizo_CaughtSuper_FacingLeft_RightLegFwd
    dw InstList_GoldenTorizo_CaughtSuper_FacingRight_RightLegFwd, InstList_GoldenTorizo_CaughtSuper_FacingRight_LeftLegFwd

; Samuksen ohjus osui. X = pomo, Y = ammus x 2
V2_GT_Ohjus:
    LDA.L BR_Vaikea
    BNE V2_GT_Nappaa
    LDA.W SamusProjectile_Directions,Y
    JMP.W ShotReaction_GoldenTorizo_Normal_Missile+$03

V2_GT_Superohjus:
    LDA.L BR_Vaikea
    BNE V2_GT_Nappaa
    JSR.W CheckIfTorizoIsFacingSamus
    JMP.W ShotReaction_GoldenTorizo_Normal_SuperMissile+$03

V2_GT_Nappaa:
    JSR.W CheckIfTorizoIsFacingSamus
    BPL +
    JMP.W ShotReaction_GoldenTorizo_Damaged
+   LDA.W Torizo_function,X
    CMP.W #Function_GoldenTorizo_NormalMovement
    BNE .ohi
    LDA.W Torizo_movementFunction,X
    CMP.W #Function_Torizo_Movement_Jumping_Falling
    BEQ .ohi
    LDA.L V2_GT_NappausTauko
    BNE .loikka
    LDA.W #!V2_GT_NappausVali
    STA.L V2_GT_NappausTauko
    JMP.W ShotReaction_GoldenTorizo_Normal_SuperMissile_facingSamus
  .loikka:
    PHY
    JSL V2_GT_Loikkaa
    LDY.W #InstList_Torizo_FacingLeft_JumpingForwards_0
    LDA.W Torizo_graphicalProperties,X
    BPL +
    LDY.W #InstList_Torizo_FacingRight_JumpingForwards_0
+   TYA
    STA.W Enemy_instList,X
    LDA.W #$0001
    STA.W Enemy_instTimer,X
    PLY
  .ohi:                                 ; ammus lentää läpi
    LDA.W SamusProjectile_Directions,Y
    AND.W #$FFEF
    STA.W SamusProjectile_Directions,Y
    RTL

V2_GT_Heitto:
    PHY
    LDY.W #EnemyProjectile_GoldenTorizoSuperMissile
    LDA.L BR_Vaikea
    BEQ +
    LDY.W #V2_Ammus_Ohjus
+   JMP.W Instruction_GoldenTorizo_SpawnSuperMissile+$04
warnpc !ROM_V2_GT_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_GT_85_Alku

; Pomon alustus, ennen kuin huone kirkastuu.
V2_GT_Alusta:
    PHX
    PHY
    LDX.W EnemyIndex
    LDA.W #!V2_GT_Kunto
    STA.W Enemy_health,X
    JSL V2_NollaaPomo
    LDA.W #!V2_GT_Valo
    LDY.W #!V2_GT_RaivoValo
    JSL V2_ValoAlusta
    PLY
    PLX
    RTL

; Samus tuli alakertaan. Huone sammuu, ja pimeässä näkyy vain patsas, jonka silmät aukeavat.
V2_GT_Heraa:
    LDA.W #$0001
    STA.W Enemy_instTimer,X
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
+   RTL

V2_GT_Taistelu:
    LDA.L BR_Vaikea
    BEQ .musiikki
    LDA.W #$0001
    STA.L V2_Vaihe
    JSL V2_ValoPaalle
    JSR V2_BT_Huuto
  .musiikki:
    LDA.W #!GT_Kappale
    JML QueueMusicDataOrTrack_8FrameDelay

; Alkuperäinen kysyy: saako munia tulla. Vaikeutettu pomo valitsee ne itse. C = 0: ei munia
V2_GT_VertaaMunat:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    CLC
    RTL
  .tavallinen:
    LDA.W #$0788
    CMP.W Enemy_health,X
    RTL

; Pomon väri kunnon mukaan. A = kunto
V2_GT_Varit:
    PHA
    LDA.L BR_Vaikea
    BEQ +
    PLA
    LSR                                 ; väri vaihtuu koko taistelun ajan
    BRA ++
+   PLA
++  JML GoldenTorizo_HealthBasedPalette_Handling

; Joka ruudulla.
V2_GT_Ruutu:
    JSL V2_ValoRuutu
    LDX.W EnemyIndex
    LDA.L V2_Vaihe
    BEQ .valmis
    CMP.W #$0003
    BEQ .valmis
    LDA.W Enemy_health,X
    BEQ .kuoli
    CMP.W #!V2_GT_RaivoRaja+1
    BCS +
    LDA.L V2_Vaihe
    DEC
    BNE +
    JSR V2_GT_Raivo
+   LDA.L V2_GT_NappausTauko
    BEQ +
    DEC
    STA.L V2_GT_NappausTauko
+   LDA.W Torizo_function,X             ; liikkeet nopeutuvat, kun käskyn ajastin kuluu välillä kaksi kerralla
    CMP.W #Function_GoldenTorizo_NormalMovement
    BNE .valmis
    LDY.W #!V2_GT_NopeusMaski
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDY.W #!V2_GT_RaivoNopeusMaski
+   TYA
    AND.W NMI_FrameCounter
    BNE .valmis
    LDA.W Enemy_instTimer,X
    CMP.W #$0002
    BCC .valmis
    DEC.W Enemy_instTimer,X
  .valmis:
    RTL
  .kuoli:
    LDA.W #$0000
    STA.L V2_Hiljaisuus                 ; peli vaihtaa kappaleen itse
    JSL V2_PomoKuoli
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTL

V2_GT_Raivo:
    LDA.W #!V2_GT_RaivonHiljaisuus
    LDY.W #!GT_Kappale
    JSL V2_AloitaRaivo
    PHX
    JSR V2_BT_Huuto
    LDA.W #$0004
    STA.W EarthquakeType
    LDA.W #$0060
    STA.W EarthquakeTimer
    JSR V2_GT_MurennaLattiaa
    PLX
    RTS

; Valitsee hyökkäyksen askeleen alussa. Palauttaa A:ssa numeron. X ja Y säilyvät.
V2_GT_Valitse:
    PHY
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_GT_AskeliaValissa
    BCS +
    CMP.W #!V2_GT_RaivoAskelia
    BCC .ei
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .ei
+
    LDA.W SamusXPosition                ; vain kun Samus on edessä. Pomo kääntyy itse
    SEC
    SBC.W Enemy_XPosition,X
    STA.B DP_Temp12
    EOR.W Torizo_graphicalProperties,X
    BPL .ei
    LDA.W SamusYPosition
    CMP.W #!GT_YlakerranRaja
    BCS .arvo
    LDA.W #!GT_Ohjus
    BRA .tarkista
  .ei:
    LDA.W #!GT_Ei
    PLY
    RTL
  .arvo:
    PHX
    JSL GenerateRandomNumber
    AND.W #$0007
    TAX
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    TXA
    ORA.W #$0008
    TAX
+   LDA.L .arvat,X
    PLX
    AND.W #$00FF
  .tarkista:
    STA.L V2_Hyokkays
    CMP.W #!GT_Silmat
    BEQ .silmat
    CMP.W #!GT_Kaaret
    BEQ .kaaret
    CMP.W #!GT_Ohjus
    BEQ .ohjus
    CMP.W #!GT_Munat
    BNE .valmis
    LDY.W #EnemyProjectile_GoldenTorizoEgg  ; uudet munat vasta, kun edelliset ovat poissa
    JSR V2_GT_LaskeAmmukset
    BEQ .valmis
    LDA.W #!GT_Hyppy
    BRA .vaihda
  .silmat:                              ; säteet yltävät vain pomon eteen
    LDA.B DP_Temp12
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!V2_GT_SateidenMatka
    BCC .valmis
    LDA.W #!GT_Kaaret
    STA.L V2_Hyokkays
  .kaaret:                              ; kuten alkuperäinen: kun ohjukset ovat vähissä, tulee palloja, joista niitä saa
    LDA.W Missiles
    CMP.W #$0020
    BCS .valmis
    LDA.W #!GT_Pallot
    BRA .vaihda
  .ohjus:
    LDY.W #V2_Ammus_Ohjus
    JSR V2_GT_LaskeAmmukset
    CMP.W #!V2_GT_Ohjuksia
    BCS .liikaa
    LDA.W #!V2_GT_OhjuksenVaroitus      ; huone pimenee, ja nostettu ohjus näkyy
    JSL V2_ValoPois
    BRA .valmis
  .liikaa:
    LDA.W #!GT_Hyppy
  .vaihda:
    STA.L V2_Hyokkays
  .valmis:
    LDA.W #$0000
    STA.L V2_Askeleet
    LDA.L V2_Hyokkays
    PLY
    RTL
  .arvat:                               ; taistelu ja raivo: kahdeksan yhtä todennäköistä
    db !GT_Pallot, !GT_Pallot, !GT_Kaaret, !GT_Kaaret, !GT_Silmat, !GT_Hyppy, !GT_Hyppy, !GT_Hyppy
    db !GT_Pallot, !GT_Kaaret, !GT_Silmat, !GT_Munat, !GT_Ohjus, !GT_Ohjus, !GT_Hyppy, !GT_Hyppy

; Y = ammuksen tunnus. Palauttaa A = montako niitä on. X säilyy.
V2_GT_LaskeAmmukset:
    PHX
    STZ.B DP_Temp14
    LDX.W #$0022
-   TYA
    CMP.W EnemyProjectile_ID,X
    BNE +
    INC.B DP_Temp14
+   DEX
    DEX
    BPL -
    PLX
    LDA.B DP_Temp14
    RTS

; Hyppy siihen, missä Samus on nyt. Ilmassa ollaan noin 67 ruutua. X ja Y säilyvät.
V2_GT_Loikkaa:
    LDA.W #$0000
    STA.L Torizo_stepCounter,X
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    ASL
    ASL
    BPL .oikealle
    CMP.W #-!V2_GT_HypynNopein
    BCS .aseta
    LDA.W #-!V2_GT_HypynNopein
    BRA .aseta
  .oikealle:
    CMP.W #!V2_GT_HypynNopein
    BCC .aseta
    LDA.W #!V2_GT_HypynNopein
  .aseta:
    STA.W Torizo_XVelocity,X
    LDA.W #-!V2_GT_HypynNousu
    STA.W Torizo_YVelocity,X
    LDA.W #!V2_GT_HypynPainovoima
    STA.W Torizo_YAcceleration,X
    RTL

; Yksi pallo suusta. Vaikeutettu pomo jättää sen väliin, jos ammuksia on jo paljon: muuten peli hidastuu. A ja X säilyvät.
V2_GT_Pallo:
    PHA
    LDA.L BR_Vaikea
    BEQ .sylje
    JSR V2_GT_Tilaa
    BCS .sylje
    PLA
    RTL
  .sylje:
    PLA
    LDY.W #EnemyProjectile_GoldenTorizoChozoOrbs
    JML SpawnEnemyProjectileY_ParameterA_XGraphics

; C = 1, jos uusi ammus mahtuu. X säilyy.
V2_GT_Tilaa:
    PHX
    LDY.W #$0000
    LDX.W #$0022
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    INY
+   DEX
    DEX
    BPL -
    PLX
    CPY.W #!V2_GT_AmmuksiaEnintaan
    BCS +
    SEC
    RTS
+   CLC
    RTS

; Alastulo hypystä: paineaallot kumpaankin suuntaan ja lattia murenee. X ja Y säilyvät.
V2_GT_Tomahdys:
    PHX
    PHY
    LDY.W #$0001
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    JSR V2_GT_Tilaa
    LDY.W #$0001
    BCC +
    LDY.W #$0003                        ; raivossa kaksi paria: 3-2 ja 1-0
+   TYA
  .aalto:
    PHA
    LDY.W #V2_Ammus_KultainenAalto
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    PLA
    DEC
    BPL .aalto
    JSR V2_GT_MurennaLattiaa
    PLY
    PLX
    RTL

; Kaksi vierekkäistä lohkoa Samuksen alta ja raivossa lisäksi kaksi muualta.
V2_GT_MurennaLattiaa:
    LDA.W SamusXPosition
    SEC
    SBC.W #$0008
    LSR #4
    JSR V2_GT_MurennaPari
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .valmis
    JSL GenerateRandomNumber
    AND.W #$001F
    JSR V2_GT_MurennaPari
  .valmis:
    RTS

; A = vasen sarake
V2_GT_MurennaPari:
    PHA
    JSR V2_GT_MurennaLohko
    PLA
    INC
V2_GT_MurennaLohko:
    CMP.W #!GT_LattiaAlku
    BCC .paluu
    CMP.W #!GT_LattiaAlku+!GT_LattiaLeveys
    BCS .paluu
    ADC.W #!GT_LattiaRivi*!GT_HuoneenLeveys
    STA.W CurrentBlockIndex
    LDY.W #$0000                        ; montako lohkoa on jo rikki
    LDX.W #$004E
-   LDA.W PLM_IDs,X
    CMP.W #V2_PLM_KultainenMurenee
    BNE +
    INY
+   DEX
    DEX
    BPL -
    CPY.W #!V2_GT_LohkojaKerralla
    BCS .paluu
    LDA.W #V2_PLM_KultainenMurenee
    JSL Spawn_PLM_to_CurrentBlockIndex
  .paluu:
    RTS
warnpc !ROM_V2_GT_85_Loppu+1

; === Lattian lohko ===========================================================
org !ROM_V2_GT_84_Alku

V2_PLM_KultainenMurenee:
    dw V2_PLM_KultainenAlku, V2_PLM_Lista

V2_PLM_KultainenAlku:                   ; Y = PLM. Lattiassa on lohkoja $8191, $8192 ja $8592
    LDX.W PLM_BlockIndices,Y
    LDA.L LevelData,X
    CMP.W #$8191
    BEQ .kelpaa
    CMP.W #$8192
    BEQ .kelpaa
    CMP.W #$8592
    BEQ .kelpaa
    LDA.W #$0000
    STA.W PLM_IDs,Y
    RTS
  .kelpaa:
    STA.W PLM_Vars,Y
    RTS
warnpc !ROM_V2_GT_84_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_GT_86_Alku

V2_Ammus_KultainenAalto:
    dw V2_KultainenAalto_Alku, V2_Aalto_Liike, V2_Aalto_Lista
    db 6, 8
    dw $1000|!V2_GT_AaltoVahinko, $0000, InstList_EnemyProjectile_Delete

; Ohjus ei itse osu Samukseen vaan räjähtää lähellä. Sen voi ampua alas.
V2_Ammus_Ohjus:
    dw V2_Ohjus_Alku, PreInstruction_EnemyProjectile_GoldenTorizoSuperMissile_Held, V2_Ohjus_ListaVasen
    db 4, 4
    dw $A000|!V2_GT_OhjusVahinko, $0000, InstList_EnemyProjectile_Shot_GoldenTorizoSuperMissile

; Y = ammus. EnemyProjectile_InitParam0: 0 = vasemmalle, 1 = oikealle, 2 ja 3 = sama hitaammin
V2_KultainenAalto_Alku:
    LDA.W EnemyProjectile_InitParam0
    PHA
    AND.W #$0001
    STA.W EnemyProjectile_InitParam0
    JSR.W V2_Aalto_Alku
    PLA
    CMP.W #$0002
    BCC .paluu
    LDX.W #$0003
-   LDA.W EnemyProjectile_XVelocity,Y
    ASL
    LDA.W EnemyProjectile_XVelocity,Y
    ROR
    STA.W EnemyProjectile_XVelocity,Y
    DEX
    BNE -
  .paluu:
    RTS

V2_Ohjus_Alku:
    JSR.W InitAI_EnemyProjectile_GoldenTorizoSuperMissile
    LDA.W #!V2_GT_OhjuksenAika
    STA.W EnemyProjectile_Var1,Y
    LDA.W #V2_Ohjus_ListaVasen
    LDX.W EnemyIndex
    BIT.W Torizo_graphicalProperties,X
    BPL +
    LDA.W #V2_Ohjus_ListaOikea
+   STA.W EnemyProjectile_InstListPointers,Y
    RTS

V2_Ohjus_ListaVasen:
    dw $0030,EnemyProjSpritemaps_GoldenTorizoSuperMissile_6
    dw Instruction_AimSuperMissile_Leftwards
    dw Instruction_EnemyProjectile_PreInstructionInY, V2_Ohjus_Liike
    dw Instruction_EnemyProjectile_GotoY, InstList_EnemyProj_GoldenTorizoSuperMissile_Leftwards_1
V2_Ohjus_ListaOikea:
    dw $0030,EnemyProjSpritemaps_GoldenTorizoSuperMissile_6
    dw Instruction_AimSuperMissile_Rightwards
    dw Instruction_EnemyProjectile_PreInstructionInY, V2_Ohjus_Liike
    dw Instruction_EnemyProjectile_GotoY, InstList_EnemyProj_GoldenTorizoSuperMissile_Rightwards_1

; X = ammus
V2_Ohjus_Liike:
    LDA.W SamusXPosition
    SEC
    SBC.W EnemyProjectile_XPositions,X
    STA.B DP_Temp12
    CLC
    ADC.W #!V2_GT_OhjuksenSytytys
    CMP.W #!V2_GT_OhjuksenSytytys*2
    LDA.W SamusYPosition
    PHP
    SEC
    SBC.W EnemyProjectile_YPositions,X
    STA.B DP_Temp14
    PLP
    BCS .kaukana
    CLC
    ADC.W #!V2_GT_OhjuksenSytytys+8
    CMP.W #!V2_GT_OhjuksenSytytys*2+16
    BCC .rajahda
  .kaukana:
    DEC.W EnemyProjectile_Var1,X
    BEQ .rajahda
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ .hakeudu
    LDA.W SamusYPosition
    CMP.W #!GT_YlakerranRaja
    BCS .liiku
  .hakeudu:
    LDA.B DP_Temp12
    ASL
    LDA.W EnemyProjectile_XVelocity,X
    JSR .kaanny
    STA.W EnemyProjectile_XVelocity,X
    LDA.B DP_Temp14
    ASL
    LDA.W EnemyProjectile_YVelocity,X
    JSR .kaanny
    STA.W EnemyProjectile_YVelocity,X
  .liiku:
    JSR.W Move_EnemyProjectile_Horizontally
    BCS .rajahda
    JSR.W Move_EnemyProjectile_Vertically
    BCS .rajahda
    RTS
  .rajahda:
    LDA.W #InstList_EnemyProjectile_Shot_GoldenTorizoSuperMissile
    JMP.W V2_AsetaLista
  .kaanny:                              ; A = nopeus, C = kohde on negatiivisessa suunnassa
    BCS .vahenna
    CLC
    ADC.W #!V2_GT_OhjuksenKaannos
    BMI .paluu
    CMP.W #!V2_GT_OhjuksenNopein
    BCC .paluu
    LDA.W #!V2_GT_OhjuksenNopein
  .paluu:
    RTS
  .vahenna:
    SEC
    SBC.W #!V2_GT_OhjuksenKaannos
    BPL .paluu
    CMP.W #-!V2_GT_OhjuksenNopein
    BCS .paluu
    LDA.W #-!V2_GT_OhjuksenNopein
    RTS
warnpc !ROM_V2_GT_86_Loppu+1
