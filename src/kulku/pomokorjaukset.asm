; Yksittäisten pomojen muutokset boss rushissa.

org $AAC917                 ; Golden Torizo: LDA.B DP_Controller1Input : CMP.W #$C0C0 (A+B+X+Y antaa varusteet)
    JSL BR_GTHuijaus
    NOP

org $A9B282                 ; Mother Brain, pako alkaa: LDA.W #$0007 : JSL QueueMusicDataOrTrack_8FrameDelay
    JML BR_MBEiPakoa

org $A9B302                 ; Mother Brain, ovi räjähtää: LDA.W #$000F : JSL Run_Samus_Command
    JML BR_MBOviAukeaa

org $A9B33C                 ; Mother Brain, järistys jatkuu: LDA.W EarthquakeTimer : BNE : DEC : STA
    JSL BR_MBJaristys
    RTS

org BR_OvetLoppu

; Z = huijausnäppäimet ovat pohjassa. Boss rushissa aina ei: varusteet tulevat vain kierroksesta.
BR_GTHuijaus:
    LDA.L BR_Tila
    BNE .paluu
    LDA.B DP_Controller1Input
    CMP.W #$C0C0
  .paluu:
    RTL

; Kuoleman jälkeen alkaisi itsetuho: hälytys, tekstit ja kello. Boss rushissa siirrytään suoraan oven räjähdykseen.
BR_MBEiPakoa:
    LDA.L BR_Tila
    BNE .bossRush
    LDA.W #$0007
    JSL QueueMusicDataOrTrack_8FrameDelay
    JML $A9B289
  .bossRush:
    LDA.W #$0000
    STA.L MotherBrainBody_enableUnpauseHookFlag
    LDA.W #Function_MBBody_Phase3_DeathSequence_DoorExploding_StartTimer
    STA.W MotherBrainBody_function
    LDA.W #$0020
    STA.W MotherBrainBody_functionTimer
    JML $A9B2D0             ; RTS

; Voittolippu ja avautuva ovi, mutta ei pakokelloa eikä pakotapahtumaa.
BR_MBOviAukeaa:
    LDA.L BR_Tila
    BNE .bossRush
    LDA.W #$000F
    JSL Run_Samus_Command
    JML $A9B309
  .bossRush:
    LDA.W #$0002
    JSL SetBossBitsInAForCurrentArea
    JML $A9B31A

BR_MBJaristys:
    LDA.L BR_Tila
    BNE .paluu
    LDA.W EarthquakeTimer
    BNE .paluu
    DEC
    STA.W EarthquakeTimer
  .paluu:
    RTL

warnpc !ROM_Kulku_B8_Loppu+1
