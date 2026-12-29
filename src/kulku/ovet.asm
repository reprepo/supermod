; Ovien kohteet, Samuksen paikka siirtymän jälkeen ja voiton tunnistus.

org $94938B                 ; Samus osuu oviblokkiin sivusuunnassa: LDA.W #DoorTransitionFunction_HandleElevator
    JMP.W BR_OviVaaka
org $9493CE                 ; sama pystysuunnassa
    JMP.W BR_OviPysty

org $82DE06                 ; Load_Destination_RoomCRE_Bitset: LDA.W $0008,X : AND.W #$00FF
    JSL BR_CRE
    NOP #2

org $82E315                 ; DoorTransitionFunction_ScrollScreenToAlignment: LDA.W DoorDirection : BIT.W #$0002
    JSL BR_TasaaKamera
    NOP #2

org $82E6A2                 ; oven siirtymän loppu: LDA.W SamusXPosition : AND.W #$00F0
    JSL BR_KorjaaPaikka
    NOP #2

org $828BA8                 ; pelin pääsilmukka: JSL Execute_Room_Main_ASM
    JSL BR_Ruutu


org Setup_BlueDoor          ; sinistä ovea ammutaan: LDX.W ProjectileIndex
    JMP.W BR_SininenOvi


org InstList_PLM_BombTorizoGreyDoor+$04 ; Bomb Torizon oven sulkeutuminen: dw Instruction_PLM_GotoYIfSamusDoesntHaveBombs
    dw BR_BombTorizonOvi


org !ROM_Kulku_84_Alku

; Bomb Torizon ovi odottaa ennen sulkeutumistaan 40 ruutua. Boss rushissa ovesta ei pääse takaisin, joten se sulkeutuisi oviaukkoon
; palanneen Samuksen päälle. Siksi se sulkeutuu heti kuten muiden pomojen harmaat ovet. Y = käskyn parametri, paluussa seuraava käsky.
BR_BombTorizonOvi:
    LDA.L BR_Tila
    BNE +
    JMP.W Instruction_PLM_GotoYIfSamusDoesntHaveBombs
+   LDY.W #InstList_PLM_BombTorizoGreyDoor+$0C  ; odotuksen yli
    RTS

; Pomon huoneesta ei pääse kesken taistelun, joten sininen ovikaan ei aukea. Y = PLM, joka avaisi oven.
BR_SininenOvi:
    LDA.L BR_Tila
    BEQ .tavallinen
    LDA.L BR_Valinta
    CMP.W #$0001
    BEQ .lukossa            ; huoneen valinta on tekemättä
    JSL BR_OnkoPomoKesken
    BCC .tavallinen
  .lukossa:
    LDA.W #$0000
    STA.W PLM_IDs,Y
    LDA.W #$0057            ; sama kumahdus kuin pelin omista lukituista ovista
    JSL QueueSound_Lib2_Max1
    RTS
  .tavallinen:
    LDX.W ProjectileIndex   ; korvattu käsky
    JMP.W Setup_BlueDoor+3

warnpc !ROM_Kulku_84_Loppu+1


org !ROM_Kulku_94_Alku

BR_OviVaaka:
    JSR.W BR_OviOsuma
    BMI .kiintea
    BEQ .tavallinen
    CLC
    RTS
  .tavallinen:
    LDA.W #DoorTransitionFunction_HandleElevator
    JMP.W $938E
  .kiintea:
    JMP.W SamusBlockCollisionReaction_Horizontal_SolidShootableGrapple

BR_OviPysty:
    JSR.W BR_OviOsuma
    BMI .kiintea
    BEQ .tavallinen
    CLC
    RTS
  .tavallinen:
    LDA.W #DoorTransitionFunction_HandleElevator
    JMP.W $93D1
  .kiintea:
    JMP.W SamusBlockCollisionReaction_Vertical_SolidShootableGrapple

; Palauttaa A:ssa ja lipuissa: 0 = tavallinen peli, $FFFF = ovi on kiinni, 1 = siirtymä alkoi.
BR_OviOsuma:
    LDA.L BR_Tila
    BEQ .paluu
    JSL BR_OviKohde
    BCS .kiinni
    STA.W DoorPointer
    CMP.W #TG_Ovi
    BEQ .doorskip
    LDA.W #DoorTransitionFunction_HandleElevator
    BRA .siirtyma
  .doorskip:
    LDA.W #TG_DoorskipSiirtyma
  .siirtyma:
    STA.W DoorTransitionFunction
    LDA.W #$0009
    STA.W GameState
    LDA.W #$0001
  .paluu:
    RTS
  .kiinni:
    LDA.W #$FFFF
    RTS

warnpc !ROM_Kulku_94_Loppu+1


org BR_AloitusLoppu

; Valitsee oven kohteen nykyisen huoneen mukaan. C = ovi on kiinni, muuten A = oven otsikko.
; Aloituskammion ja välihuoneiden oikea ovi vie eteenpäin, ja voitetun pomon jokainen ovi välihuoneeseen tai tuloshuoneeseen.
BR_OviKohde:
    LDA.L TG_Tila
    BEQ +
    JML TG_OviOsuma
+   LDA.L Dev_Tila                              ; devmodessa ei poistuta ovesta vaan odotetaan paluuta listaan
    BEQ +
    SEC
    RTL
+
    LDX.W CurrentBlockIndex
    LDA.L BTS,X
    AND.W #$007F
    ASL
    ADC.W DoorListPointer
    TAX
    LDA.L RoomDoors,X
    TAX
    LDA.L DoorHeaders_direction,X
    AND.W #$0003
    STA.L BR_OviSuunta
    CPX.W #Ovi_Varjo
    BEQ .varjoon
    LDA.W RoomPointer
    CMP.W #Huone_Aloitus
    BEQ .pomoon
    JSL Vali_Numero
    BCS .pomoon
    CMP.W #Huone_Varjo-Huone_Vali_1     ; Vali_Numero jättää A:han etäisyyden ensimmäisestä välihuoneesta
    BNE +
    LDA.L VS_Voitettu
    BNE .pomoon                         ; varjon huoneesta Mother Brainiin
    SEC
    RTL
+   LDA.L BR_Pomo
    BEQ .kiinni
    DEC
    ASL
    TAX
    LDA.L BR_PomoHuoneet,X
    CMP.W RoomPointer
    BNE .kiinni             ; pomo on vielä voittamatta
    LDA.W #$0000
    STA.L BR_KelloKay
    STA.L BR_PaikkaX
    LDA.L BR_OviSuunta
    BEQ .kyvyt              ; oikealle kuljettaessa peli laskee paikan itse
    LDA.W #!Huone_OviX
    STA.L BR_PaikkaX
    LDA.W #!Huone_OviY
    STA.L BR_PaikkaY
  .kyvyt:
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .tuloksiin
    JSL BR_AnnaKyvyt
    JSL Vali_Tulo           ; A = välihuoneen ovi
    CLC
    RTL
  .tuloksiin:
    LDA.W #Ovi_HuoneTulos
    CLC
    RTL

  .varjoon:                 ; kello ei käy Varjo-Samuksen huoneessa
    LDA.W #!Varjo_SamusX
    STA.L BR_PaikkaX
    LDA.W #!Varjo_SamusY
    STA.L BR_PaikkaY
    TXA
    CLC
    RTL

  .pomoon:
    LDA.L BR_OviSuunta
    BNE .kiinni
    LDA.L BR_Pomo
    ASL
    TAX
    LDA.W #$0001
    STA.L BR_KelloKay
    LDA.L BR_PomoPaikatX,X
    STA.L BR_PaikkaX
    LDA.L BR_PomoPaikatY,X
    STA.L BR_PaikkaY
    LDA.L BR_PomoOvet,X
    CLC
    RTL

  .kiinni:
    SEC
    RTL


; Palauttaa C = 1, kun Samus on vuorossa olevan pomon huoneessa eikä pomoa ole vielä voitettu. Silloin X = BR_Pomo * 2.
BR_OnkoPomoKesken:
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .ei
    ASL
    TAX
    LDA.L BR_PomoHuoneet,X
    CMP.W RoomPointer
    BNE .ei
    SEC
    RTL
  .ei:
    CLC
    RTL


; Huoneen CRE-bitit. Kraidin huone korvaa yhteiset laatat, joten seuraavan huoneen on ladattava ne uudelleen.
; Alkuperäisessä pelissä se on merkitty Kraidin naapurihuoneisiin. X = huoneen otsikko, DB = $8F.
BR_CRE:
    LDA.L BR_Tila
    BEQ .tavallinen
    LDA.W $0008,X
    AND.W #$00FF
    BIT.W #$0004
    BNE .paluu              ; huoneen omat laatat menevät yhteisten päälle
    ORA.W #$0002
  .paluu:
    RTL
  .tavallinen:
    JSL V2_HuoneVaihtuu     ; HARD-pomot tavallisessa pelissä
    LDA.W $0008,X
    AND.W #$00FF
    RTL


; Peli tasaa kameran ennen oven siirtymää vain oven suuntaan nähden poikittain: sivuovella pystysuunnassa. Boss rushin ovet ovat
; sivuovia, mutta Crocomiren kattoluukusta poistutaan ylös, jolloin kamera voi olla sivusuunnassa kesken ruudun. Silloin taustan
; siirtymä BG1XOffset jäisi vinoon, ja laatat piirtyisivät väärään kohtaan kaikissa seuraavissa huoneissa.
; Palauttaa Z = 0, kun kameraa siirretään sivusuunnassa (.vertical).
BR_TasaaKamera:
    LDA.L BR_Tila
    BEQ .tavallinen
    LDA.W Layer1XPosition
    AND.W #$00FF
    BNE .paluu
  .tavallinen:
    LDA.W DoorDirection     ; korvatut käskyt
    BIT.W #$0002
  .paluu:
    RTL


; Kun ovesta poistutaan eri suuntaan kuin seuraavaan huoneeseen saavutaan, paikka asetetaan tässä.
BR_KorjaaPaikka:
    LDA.L BR_PaikkaX
    BEQ .paluu
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    LDA.L BR_PaikkaY
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    LDA.W #$0000
    STA.L BR_PaikkaX
    JSR BR_KaannaSamus
  .paluu:
    JSL Dev_KuvaNakyviin
    LDA.W SamusXPosition    ; korvatut käskyt
    AND.W #$00F0
    RTL


; Samus seisoo selkä ovelle, josta hän tuli: ruudun oikealla puoliskolla hän katsoo vasemmalle, muuten oikealle.
; Asento vaihdetaan samalla tavalla kuin pelin omassa puvun poiminnassa (VariaSuitPickup_Stage3).
; Kesken jäänyt liike lopetetaan kuten rutiineissa SuperSpecialProspectivePoseCmd_1 ja _2: muuten esim. shinespark jatkuisi
; oven jälkeen seisoma-asennossa väärään suuntaan.
BR_KaannaSamus:
    LDA.W SamusXPosition
    AND.W #$0080
    BEQ +
    LDA.W #$0001
+   INC                     ; 1 = seisoo, oikealle, 2 = vasemmalle
; A = asento
BR_AsetaAsento:
    PHX
    PHY
    PHA
    JSL Cancel_SpeedBoosting
    STZ.W SamusBoostTimer                   ; edellinen ei nollaa tätä shinesparkista, ja puku jäisi siniseksi
    JSL LoadSamusSuitPalette
    STZ.W SamusXBaseSpeed
    STZ.W SamusXBaseSubSpeed
    STZ.W SamusXExtraRunSpeed
    STZ.W SamusXExtraRunSubSpeed
    STZ.W SamusYSpeed
    STZ.W SamusYSubSpeed
    STZ.W ShinesparkYAcceleration
    STZ.W ShinesparkYSubAcceleration
    STZ.W KnockbackDirection
    STZ.W BombJumpDirection
    LDA.W #SamusMovementHandler_Normal
    STA.W MovementHandler
    LDA.W #SamusPoseInputHandler_Normal
    STA.W PoseInputHandler
    PLA
    STA.W Pose
    JSL InitializeSamusPose_1
    JSL Set_Samus_AnimationFrame_if_PoseChanged
    LDA.W Pose
    STA.W PreviousPose
    STA.W LastDifferentPose
    LDA.W PoseXDirection
    STA.W PreviousPoseXDirection
    STA.W LastDifferentPoseXDirection
    PLY
    PLX
    RTS


; Joka ruudulla pelin aikana: huomaa voiton pomon voittolipusta.
BR_Ruutu:
    LDA.L BR_Tila
    DEC
    BNE .muu
    LDA.W DisableMinimap                        ; 1 = pelin oma esto pomon huoneessa: ei tehtävää
    DEC
    BEQ +
    JSR BR_MerkitseKartta
+   JSL BR_TeeValinta
    JSL BR_KykyViesti
    JSL BR_OnkoPomoKesken
    BCC .paluu
    LDA.L BR_PomoBitit,X
    PHA
    LDA.L BR_PomoAlueet,X
    TAX
    PLA
    AND.L SRAMMirror_Boss,X
    BEQ .paluu
    LDA.L BR_Pomo
    INC
    STA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCC .paluu
    LDA.W #$0000
    STA.L BR_KelloKay
    LDA.W #$0001
    STA.L BR_Valmis
  .paluu:
    JML Execute_Room_Main_ASM
  .muu:                                         ; 0 = tavallinen peli, 2 = harjoitushuone
    BMI .paluu
    JSL TG_Ruutu
    BRA .paluu

; Kello peittää pikkukartan, joten boss rushissa peli ei piirrä sitä (Update_Minimap, noin 7,5 juovaa joka ruudulla). Käyty ruutu
; merkitään tässä samalla kaavalla kuin siinä. DisableMinimap = $8000 + Samuksen ruutu huoneessa, joten merkintä tehdään vain,
; kun ruutu vaihtuu. Peli nollaa sen ovissa.
BR_MerkitseKartta:
    LDA.W SamusYPosition
    AND.W #$FF00
    STA.B DP_Temp12
    LDA.W SamusXPosition
    XBA
    AND.W #$00FF
    ORA.B DP_Temp12
    ORA.W #$8000
    CMP.W DisableMinimap
    BEQ .paluu
    STA.W DisableMinimap
    LDA.W SamusXPosition                        ; huoneen ulkopuolella ei ole karttaa
    LSR #4
    CMP.W RoomWidthBlocks
    BCS .paluu
    LDA.W SamusYPosition
    LSR #4
    CMP.W RoomHeightBlocks
    BCS .paluu
    LDA.W SamusYPosition
    XBA
    AND.W #$00FF
    SEC                                         ; kartan ylin rivi on tyhjä
    ADC.W RoomMapY
    ASL #5
    STA.B DP_Temp12
    LDA.W SamusXPosition
    XBA
    AND.W #$00FF
    CLC
    ADC.W RoomMapX
    PHA
    AND.W #$0020                                ; kartan oikea puolisko on 1024 ruutua myöhemmin
    ASL #5
    ADC.B DP_Temp12
    STA.B DP_Temp12
    PLA
    AND.W #$001F
    ADC.B DP_Temp12
    EOR.W #$0007                                ; tavun vasen ruutu on ylin bitti
    JSL BitIndexToByteIndexAndBitmask
    SEP #$20
    LDA.W MapTilesExplored,X
    ORA.W Bitmask
    STA.W MapTilesExplored,X
    REP #$20
  .paluu:
    RTS

BR_OvetLoppu:

warnpc !ROM_Kulku_B8_Loppu+1
