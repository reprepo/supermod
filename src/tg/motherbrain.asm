; Seisova Mother Brain ilman lasia ja putkia (asetus pomo motherbrain). Hän odottaa lattian alla, kunnes tekniikka antaa nousta:
; TG_MBAlusta ensimmäisellä ruudulla ja sitten TG_MBOdota joka ruudulla ennen lähtöviivaa. Sen jälkeen pelin oma taistelu jatkuu itse.

TG_MBAlusta:
    LDA.W #$0001
    STA.L MotherBrainBody_deleteTurretsRinkasFlag
    STA.L MotherBrainBody_form
    DEC
    JSL Load_FX_Entry                           ; vartalon alustus nosti huoneen hapon, jota tässä ei ole
    LDA.W #$003B
    STA.W Enemy_XPosition
    LDA.W #$0117
    STA.W Enemy_YPosition
    LDA.W #$00C4
    STA.W Enemy_YPosition+$40
    PHK
    PEA.W .kaula-1
    PEA.W RTL_A98786-1
    JML SetupMotherBrainsNeckForFakeDeathAscent
  .kaula:
    LDA.W #Function_MotherBrainBody_FakeDeath_Ascent_DrawRoomBG_Rows2_3
    STA.W MotherBrainBody_function
    RTL

TG_MBOdota:
    LDX.W #$0000
    LDA.W MotherBrainBody_function
    CMP.W #Function_MotherBrainBody_FakeDeath_Ascent_PauseForSuspense
    BEQ +
    CMP.W #Function_MotherBrainBody_FakeDeath_Ascent_PrepareMBForRising
    BEQ +
    CMP.W #Function_MotherBrainBody_FakeDeath_Ascent_LoadMBLegTiles
    BEQ ++
    CMP.W #Function_MotherBrainBody_FakeDeath_Ascent_ContinuePausing
    BNE .paluu
++  INX                                         ; ajastin ei lopu ennen viivaa
+   STX.W MotherBrainBody_functionTimer
  .paluu:
    RTL

; Voiton jälkeen joka ruudulla. A = ruutuja listaan.
TG_MBVoitto:
    TAX
    LDA.W MaxEnergy                             ; viimeiset ammukset eivät vie voittoa
    STA.W Energy
    LDA.L TG_Malli                              ; malli alkaa itse alusta
    BNE .paluu
    TXA
    BNE .paluu
    LDA.W #!TG_Listaan
    JML TG_Siirry                               ; X = 0
  .paluu:
    RTL
