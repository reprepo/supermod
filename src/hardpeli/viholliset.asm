; Peruspelin HARD: vihollisten 1,75x vahinko, 0,9x HP ja 1,125x nopeus.
;
; Poikkeukset:
; - 10 HARD-pomohuonetta (pomot ja niiden huoneiden apuviholliset)
; - Ceresin Ridley (huone ja vihollinen)
; - Mini-Kraid ja Tourianin Metroidit: ei 1,75x vahinkoa eikä 0,9x HP:ta, vain 1,125x nopeus
; - Alus, hissit, ovet/sulkimet, eläimet, patsaat ja välivideoiden oliot: ei muuteta

; Koukut pankissa $A0: vihollisten HP huoneen latauksen lopussa ja dynaamisessa luonnissa sekä 1,125x nopeus.
org $A08BE3                         ; LoadEnemies .endOfList: STA NumberOfEnemiesRequiredToKill : PLB : PLP : RTL (6 tavua)
    JML HP_VihollisHP_Huone
    NOP #2

org $A09338                         ; SpawnEnemy: LDA.L EnemyHeaders_health,X : STA.W Enemy.health,Y (7 tavua)
    JSL HP_VihollisHP_Luo
    NOP #3

org $A09145                         ; MainEnemyRoutine .return: JSL.L HandleSpriteObjects (4 tavua, kerran ruudussa)
    JSL HP_NopeusRuutu

org !ROM_HardPeli_A0_Alku

; Kutsutaan kerran ruudussa (DB = $A0) kaikkien vihollisten jälkeen. NORMALissa ja pomotaisteluissa vain yksi tarkistus/ruutu.
; Joka 8. ruutu ajetaan kullekin kelvolliselle aktiiviselle viholliselle yksi ylimääräinen tekoäly- ja käskylista-askel (9/8 = 1,125x).
HP_NopeusRuutu:
    LDA.L V2_PeliValinta
    BEQ .loppuAlku
    LDA.L BR_Tila
    BNE .loppuAlku
    LDA.L BR_Vaikea
    BNE .loppuAlku
    LDA.W NumberOfTimesMainEnemyRoutineExecuted
    AND.W #$0007
    BNE .loppuAlku
    LDA.W TimeIsFrozenFlag
    BNE .loppuAlku
    LDA.W FirstFreeEnemyIndex
    BEQ .loppuAlku
    JSL HP_OnkoPomoHuonePitka
    BCC .aloita
  .loppuAlku:
    JML HandleSpriteObjects
  .aloita:
    LDY.W #$0000
  .silmukka:
    LDA.W ActiveEnemyIndices,Y
    CMP.W #$FFFF
    BEQ .loppu
    PHY
    STA.W EnemyIndex
    TAX
    CLC
    ADC.W #Enemy_ID
    STA.W EnemyDataPointer
    LDA.W Enemy_ID,X
    BEQ .seuraava
    LDA.W Enemy_freezeTimer,X
    BNE .seuraava
    LDA.W Enemy_AI,X
    BNE .seuraava
    LDA.W Enemy_properties,X
    BIT.W #$0200                    ; poistettu vihollinen
    BNE .seuraava
    LDA.W Enemy_properties2,X
    BIT.W #$0001                    ; halvaantunut / kuolemassa
    BNE .seuraava
    JSL HP_SaakoNopeuttaa
    BCC .seuraava
    ; Aja vihollisen päätekoäly kerran ylimääräisenä
    LDY.W EnemyIndex
    LDX.W Enemy_ID,Y
    LDA.W $0018,X                   ; Main AI -osoitin pankissa $A0
    STA.W EnemyAIPointer
    PHB
    JSL $A09096                     ; MainEnemyRoutine .executeAI
    PLB
    ; Jos vihollinen pysyi hengissä eikä aika jäätynyt, etene myös animaatio/käskylista
    LDA.W TimeIsFrozenFlag
    BNE .seuraava
    LDX.W EnemyIndex
    LDA.W Enemy_ID,X
    BEQ .seuraava
    LDA.W Enemy_properties,X
    BIT.W #$0200
    BNE .seuraava
    INC.W Enemy_frameCounter,X
    BIT.W #$2000
    BEQ .seuraava
    JSR.W ProcessEnemyInstructions
  .seuraava:
    PLY
    INY
    INY
    BRA .silmukka
  .loppu:
    JML HandleSpriteObjects

warnpc !ROM_HardPeli_A0_Loppu+1

org !ROM_HardPeli_F0_Alku

; C = 1, jos ollaan peruspelin HARD-tilassa (myös pomohuoneissa). Muuttaa vain A:n.
HP_OnkoHardPeli:
    LDA.L BR_Tila
    BNE .ei
    LDA.L V2_PeliValinta
    BEQ .ei
    SEC
    RTL
  .ei:
    CLC
    RTL

; C = 1, jos ollaan peruspelin HARD-tilassa elossa olevan pomotaistelun ulkopuolella. Muuttaa vain A:n.
HP_OnkoKentta:
    LDA.L BR_Tila
    BNE .ei
    LDA.L V2_PeliValinta
    BEQ .ei
    LDA.L BR_Vaikea
    BNE .ei
    SEC
    RTL
  .ei:
    CLC
    RTL

; C = 1, jos nykyinen huone on jokin 10 pomohuoneesta tai Ceresin Ridleyn huone. X ja Y säilyvät.
HP_OnkoPomoHuone:
    PHX
    LDA.W RoomPointer
    CMP.W #RoomHeader_CeresRidley
    BEQ .kylla
    LDX.W #(!BR_Pomoja-1)*2
-   CMP.L BR_PomoHuoneet,X
    BEQ .kylla
    DEX
    DEX
    BPL -
    PLX
    CLC
    RTS
  .kylla:
    PLX
    SEC
    RTS

; A = Enemy_ID. C = 1, jos vihollinen on epä-vihollinen (alus, hissi, ovi, eläin, patsas, välivideo, Ceresin Ridley).
; X ja Y säilyvät.
HP_OnkoErikois:
    PHX
    LDX.W #.listaLoppu-.lista-2
-   CMP.L .lista,X
    BEQ .kylla
    DEX
    DEX
    BPL -
    PLX
    CLC
    RTS
  .kylla:
    PLX
    SEC
    RTS
  .lista:
    dw EnemyHeaders_ShipTop
    dw EnemyHeaders_ShipBottomEntrance
    dw EnemyHeaders_Elevator
    dw EnemyHeaders_ShutterGrowing
    dw EnemyHeaders_ShutterShootable
    dw EnemyHeaders_ShutterHorizShootable
    dw EnemyHeaders_ShutterDestroyable
    dw EnemyHeaders_CeresDoor
    dw EnemyHeaders_Etecoon
    dw EnemyHeaders_Dachora
    dw EnemyHeaders_EtecoonEscape
    dw EnemyHeaders_DachoraEscape
    dw EnemyHeaders_BabyMetroidCutscene
    dw EnemyHeaders_BabyMetroid
    dw EnemyHeaders_TourianStatue
    dw EnemyHeaders_TourianStatueGhost
    dw EnemyHeaders_Shaktool
    dw EnemyHeaders_Chozo
    dw EnemyHeaders_Zebetite
    dw EnemyHeaders_RidleyCeres
    dw EnemyHeaders_CorpseTorizo
    dw EnemyHeaders_CorpseSidehopper
    dw EnemyHeaders_CorpseSidehopper2
    dw EnemyHeaders_CorpseZoomer
    dw EnemyHeaders_CorpseRipper
    dw EnemyHeaders_CorpseSkree
  .listaLoppu:

; Pitkä kutsu pankista $A0: C = 1, jos nykyinen huone on pomohuone tai Ceresin Ridleyn huone.
HP_OnkoPomoHuonePitka:
    JSR HP_OnkoPomoHuone
    RTL

; Kutsutaan HP_NopeusRuudusta. X = EnemyIndex. C = 1, jos vihollista saa nopeuttaa 1,125x.
HP_SaakoNopeuttaa:
    LDA.W Enemy_ID,X
    JSR HP_OnkoErikois
    BCS .ei
    ; Tourianin Metroid nopeutuu liikkeessä, mutta ei Samukseen tarttuneena (imuvahinko pysyy 1x)
    CMP.W #EnemyHeaders_Metroid
    BNE .kylla
    LDA.W Metroid_functionIndex,X
    CMP.W #$0002                    ; Function_Metroid_2_LatchedOntoSamus
    BEQ .ei
  .kylla:
    SEC
    RTL
  .ei:
    CLC
    RTL

; Vihollisen vahinko peruspelin HARDissa (BR_Vaikea == 0). Kutsutaan V2_Vahinko:sta ennen puvun jakoa.
; DP_Temp12 = vahinko, X = Enemy_ID (osuma) tai EnemyProjectile-indeksi 0-$22 (ammus). X ja Y säilyvät.
HP_VihollisVahinko:
    LDA.L BR_Tila
    BNE .paluu
    LDA.L V2_PeliValinta
    BEQ .paluu
    JSR HP_OnkoPomoHuone
    BCS .paluu
    ; Tarkista Mini-Kraid, Metroid ja Ceresin Ridley (osuma tai Mini-Kraidin ammus)
    TXA
    CMP.W #$0024
    BCC .ammus
    CMP.W #EnemyHeaders_MiniKraid
    BEQ .paluu
    CMP.W #EnemyHeaders_Metroid
    BEQ .paluu
    CMP.W #EnemyHeaders_RidleyCeres
    BEQ .paluu
    BRA .kerro
  .ammus:
    ; Peli nollaa EnemyProjectile_ID,X:n ennen Suit_Damage_Divisionia; PreInstructions säilyy.
    LDA.W EnemyProjectile_PreInstructions,X
    CMP.W #PreInstruction_EnemyProjectile_MiniKraidSpikes
    BEQ .paluu
    CMP.W #PreInstruction_EnemyProjectile_MiniKraidSpit
    BEQ .paluu
  .kerro:
    ; 1,75x = (dmg * 7) / 4 = ((dmg << 3) - dmg) >> 2
    LDA.B DP_Temp12
    BEQ .paluu
    ASL
    ASL
    ASL
    SEC
    SBC.B DP_Temp12
    LSR
    LSR
    BNE +
    LDA.W #$0001
+   CMP.W #300                      ; peli ohittaa tasan 300 vahingon
    BCC +
    ORA.W #$0007
+   STA.B DP_Temp12
  .paluu:
    RTL

; Vihollisten HP:n 0,9x-skaalaus huoneen latauksen lopussa (kerran huonetta kohti -> NORMALissa olematon kuorma).
HP_VihollisHP_Huone:
    STA.W NumberOfEnemiesRequiredToKill
    LDA.L V2_PeliValinta
    BEQ .paluu
    LDA.L BR_Tila
    BNE .paluu
    LDA.L BR_Vaikea
    BNE .paluu
    JSR HP_OnkoPomoHuone
    BCS .paluu
    LDY.W #$0000
  .silmukka:
    CPY.W FirstFreeEnemyIndex
    BCS .paluu
    LDA.W Enemy_ID,Y
    BEQ .seuraava
    CMP.W #EnemyHeaders_MiniKraid
    BEQ .seuraava
    CMP.W #EnemyHeaders_Metroid
    BEQ .seuraava
    JSR HP_OnkoErikois
    BCS .seuraava
    LDA.W Enemy_health,Y
    BEQ .seuraava
    JSR HP_Kerro09
    STA.W Enemy_health,Y
  .seuraava:
    TYA
    CLC
    ADC.W #$0040
    TAY
    BRA .silmukka
  .paluu:
    PLB
    PLP
    RTL

; Vihollisten HP:n 0,9x-skaalaus dynaamisessa luonnissa (SpawnEnemy).
; X = Enemy_ID, Y = Enemy-paikka. X ja Y säilyvät.
HP_VihollisHP_Luo:
    LDA.L V2_PeliValinta
    BEQ .nopea
    LDA.L EnemyHeaders_health,X
    BEQ .tallenna
    PHA
    LDA.L BR_Tila
    BNE .alkup
    LDA.L BR_Vaikea
    BNE .alkup
    JSR HP_OnkoPomoHuone
    BCS .alkup
    TXA
    CMP.W #EnemyHeaders_MiniKraid
    BEQ .alkup
    CMP.W #EnemyHeaders_Metroid
    BEQ .alkup
    JSR HP_OnkoErikois
    BCS .alkup
    PLA
    JSR HP_Kerro09
    BRA .tallenna
  .alkup:
    PLA
    BRA .tallenna
  .nopea:
    LDA.L EnemyHeaders_health,X
  .tallenna:
    STA.W Enemy_health,Y
    RTL

; A = A - floor(A / 10), vähintään 1. Ei käytä laitteiston kerto-/jakorekistereitä ($4202-$4206).
; Säilyttää X, Y ja DP_Temp12..16.
HP_Kerro09:
    PHX
    PHY
    PHA
    LDA.B DP_Temp12
    PHA
    LDA.B DP_Temp14
    PHA
    LDA.B DP_Temp16
    PHA
    LDA.B $07,S                     ; alkuperäinen A
    STA.B DP_Temp12
    STA.B DP_Temp14                 ; jaettava -> osamäärä
    STZ.B DP_Temp16                 ; jakojäännös
    LDX.W #16
  .jako:
    ASL.B DP_Temp14
    ROL.B DP_Temp16
    LDA.B DP_Temp16
    CMP.W #10
    BCC .seuraava
    SBC.W #10
    STA.B DP_Temp16
    INC.B DP_Temp14
  .seuraava:
    DEX
    BNE .jako
    LDA.B DP_Temp12
    SEC
    SBC.B DP_Temp14
    BNE +
    LDA.W #$0001
+   STA.B $07,S
    PLA
    STA.B DP_Temp16
    PLA
    STA.B DP_Temp14
    PLA
    STA.B DP_Temp12
    PLA
    PLY
    PLX
    RTS

HP_Viholliset_F0Loppu:
