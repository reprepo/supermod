; Ovien kohteet, Samuksen paikka siirtymän jälkeen ja voiton tunnistus.

org $94938B                 ; Samus osuu oviblokkiin sivusuunnassa: LDA.W #DoorTransitionFunction_HandleElevator
    JMP.W BR_OviVaaka
org $9493CE                 ; sama pystysuunnassa
    JMP.W BR_OviPysty

org $82DE06                 ; Load_Destination_RoomCRE_Bitset: LDA.W $0008,X : AND.W #$00FF
    JSL BR_CRE
    NOP #2

org $82E6A2                 ; oven siirtymän loppu: LDA.W SamusXPosition : AND.W #$00F0
    JSL BR_KorjaaPaikka
    NOP #2

org $828BA8                 ; pelin pääsilmukka: JSL Execute_Room_Main_ASM
    JSL BR_Ruutu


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
    LDA.W #DoorTransitionFunction_HandleElevator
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
; Hallin oikea ovi vie seuraavaan pomoon ja voitetun pomon jokainen ovi halliin.
BR_OviKohde:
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
    LDA.W RoomPointer
    CMP.W #!BR_Halli
    BEQ .halli
    LDA.L BR_Pomo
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
    LDA.W #!BR_HalliSamusX
    STA.L BR_PaikkaX
    LDA.W #!BR_HalliSamusY
    STA.L BR_PaikkaY
  .kyvyt:
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .halliin
    JSL BR_AnnaKyvyt
  .halliin:
    LDA.W #Ovi_Halliin
    CLC
    RTL

  .halli:
    LDA.L BR_OviSuunta
    BNE .kiinni
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .kiinni             ; kaikki pomot on voitettu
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
    LDA.W $0008,X
    AND.W #$00FF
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
  .paluu:
    LDA.W SamusXPosition    ; korvatut käskyt
    AND.W #$00F0
    RTL


; Joka ruudulla pelin aikana: huomaa voiton pomon voittolipusta.
BR_Ruutu:
    LDA.L BR_Tila
    BEQ .paluu
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .paluu
    ASL
    TAX
    LDA.L BR_PomoHuoneet,X
    CMP.W RoomPointer
    BNE .paluu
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

BR_OvetLoppu:

warnpc !ROM_Kulku_B8_Loppu+1
