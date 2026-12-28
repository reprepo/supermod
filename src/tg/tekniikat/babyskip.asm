; tila 768
; Baby skip (Metroid skip): Baby Metroidin torjunta spin-hypyllä ja karkuunjuoksu vaara-alueen läpi maaliin.
;
; Alkuperäisessä Big Boy Roomissa (bank_A9.asm $F79F) Samus kulkee oikealta vasemmalle: alueella X >= $0200 spin-hyppy
; torjuu Babyn (EnemyTouch_BabyMetroid.repelled), mutta rajan $0200 jälkeen Baby tarttuu kiinni myös spin-hypyssä.
; Training Groundsissa huone kulkee vasemmalta oikealle (koko 3x1): BK_Raja peilaa saman rajan (X <= BK_TorjuntaRaja ->
; spin-hyppy torjuu Babyn, sen jälkeen vaara-alue maaliin asti). Tavallisessa pelissä (TG_Tila == 0) koodi ei muutu.

!BK_OhiX      = 560
!BK_Uusinta   = 45

BK_Kiinni     = !TG_TekniikanMuisti+0   ; 1 = Baby sai Samuksen kiinni
BK_Aika       = !TG_TekniikanMuisti+2   ; ruutuja kiinni jäämisestä tai vapaan tason ohituksesta
BK_Ohitettu   = !TG_TekniikanMuisti+4   ; 1 = vapaa taso ohitettu

TG_babyskip:
    %TG_Tekniikka(!Morph|!HiJump|!Speed|!SpaceJump, !Charge|!Spazer|!Wave, 10, 0, 0, BK_Ruutu, BK_Yritys)
    dw .o1, .o2, .o3, 0, 0
  .o1: db "SPIN JUMP REPELS THE BABY.",!N_Rivi,"BOUNCE IT BACK AND REACH",!N_Rivi,"THE RIGHT SIDE UNCAUGHT",0
  .o2: db "SPIN JUMP REPELS BEFORE",!N_Rivi,"THE MARK. KNOCK IT BACK",!N_Rivi,"AND SPRINT TO THE GOAL",0
  .o3: db "LOWER CEILING. TWO STEPS.",!N_Rivi,"REPEL THE BABY EARLY AND",!N_Rivi,"SPRINT PAST THE MARK",0

BK_AlkuX:        dw 280, 260, 250
BK_AlkuY:        dw 108, 108, 108
BK_TorjuntaRaja: dw $0270, $01E0, $01B0         ; X <= raja -> spin-hyppy torjuu Babyn (peilattu Big Boy Roomin $0200)
BK_KiinniTeksti: db "CAUGHT BY THE BABY",0
BK_OhiTeksti:    db "BABY SKIPPED",0

BK_Yritys:
    LDA.W #$0000
    STA.L BK_Kiinni
    STA.L BK_Aika
    STA.L BK_Ohitettu
    STZ.W XSpeedDivisor
    STZ.W SamusProjectile_BombCounter
    JSL TG_TasoX
    LDA.W BK_AlkuX,X
    STA.W Enemy_XPosition
    LDA.W BK_AlkuY,X
    STA.W Enemy_YPosition
    STZ.W BabyMetroid_XVelocity
    STZ.W BabyMetroid_YVelocity
    LDA.W Enemy_properties
    AND.W #$F8FF                                ; näkyviin ja kosketettavaksi
    STA.W Enemy_properties
    LDA.W #InstList_BabyMetroid_Normal
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    STA.W BabyMetroid_contactReactionFlag
    LDA.W #Function_BabyMetroid_LatchOntoSamus
    STA.W BabyMetroid_function
  .paluu:
    RTL

BK_Ruutu:
    LDA.W #$0101                                ; avaa kaikki 3 ruutua (WaitForCamera sulkee huoneen alussa)
    STA.L Scrolls
    STA.L Scrolls+2
    LDA.W TimeIsFrozenFlag
    BEQ +
    RTL
+   LDA.L TG_Paluulla
    ORA.L TG_Maalissa
    BEQ +
    JMP .piilota
+   LDA.L BK_Kiinni
    ORA.L BK_Ohitettu
    BNE .odotaUusinta
    LDA.L TG_Kesken
    BEQ .odottaa
    LDA.W BabyMetroid_function
    CMP.W #Function_BabyMetroid_StartDrainingSamus
    BEQ .jaiKiinni
    CMP.W #Function_BabyMetroid_DrainingSamus
    BEQ .jaiKiinni
    JSL TG_TasoX
    TXA
    BEQ +
    RTL
+   LDA.W SamusXPosition
    CMP.W #!BK_OhiX
    BCS +
    RTL
+   LDA.W #$0001
    STA.L BK_Ohitettu
    LDA.W #BK_OhiTeksti
    JSL TG_Palaute
    JSL TG_Suoritus
    BRA .piilota

  .odottaa:
    LDA.W SamusXPosition
    CMP.W #$0080
    BCS +
    STZ.W Layer1XPosition
+   STZ.W BabyMetroid_XVelocity
    STZ.W BabyMetroid_YVelocity
    STZ.W BabyMetroid_contactReactionFlag
    LDA.W #Function_BabyMetroid_Disappeared
    STA.W BabyMetroid_function
    RTL

  .jaiKiinni:
    LDA.W #$0001
    STA.L BK_Kiinni
    STZ.W XSpeedDivisor
    STZ.W SamusProjectile_BombCounter
    STZ.W BabyMetroid_contactReactionFlag
    STZ.W BabyMetroid_XVelocity
    STZ.W BabyMetroid_YVelocity
    LDA.W #Function_BabyMetroid_Disappeared
    STA.W BabyMetroid_function
    LDA.W #$0001
    JSL Run_Samus_Command
    LDA.W #BK_KiinniTeksti
    JSL TG_VirheTeksti
    RTL

  .odotaUusinta:
    LDA.L BK_Aika
    INC
    STA.L BK_Aika
    CMP.W #!BK_Uusinta
    BCC .paluu
    JSL TG_UusiYritys
    RTL

  .piilota:
    LDA.W Enemy_properties
    ORA.W #$0500
    STA.W Enemy_properties
    STZ.W BabyMetroid_contactReactionFlag
    STZ.W BabyMetroid_XVelocity
    STZ.W BabyMetroid_YVelocity
    LDA.W #Function_BabyMetroid_Disappeared
    STA.W BabyMetroid_function
  .paluu:
    RTL

; EnemyTouch_BabyMetroid ($A9:F79F): peilattu spin-hypyn torjuntaraja Training Groundsissa.
; Tavallisessa pelissä (TG_Tila == 0) täsmälleen alkuperäinen LDA SamusXPosition : CMP #$0200.
BK_Raja:
    LDA.L TG_Tila
    BNE .tg
    LDA.W SamusXPosition
    CMP.W #$0200
    RTL
  .tg:
    PHX
    JSL TG_TasoX
    LDA.L BK_TorjuntaRaja,X
    PLX
    SEC
    SBC.W SamusXPosition                        ; raja - SamusX >= 0 (N = 0) -> BPL .repelled
    RTL

pushpc
org $A9F79F
    JSL BK_Raja
    NOP
    NOP
warnpc $A9F7A5
pullpc
