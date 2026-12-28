; Seisova Mother Brain ilman lasia ja putkia (asetus pomo motherbrain). Hän odottaa lattian alla, kunnes tekniikka antaa nousta:
; TG_MBAlusta ensimmäisellä ruudulla, TG_MBOdota joka ruudulla ennen lähtöviivaa ja TG_MBNouse viivalla. Sen jälkeen pelin oma
; taistelu jatkuu itse.
;
; Pelin nousun ajaksi käynnistämä HDMA ottaa BG3:n pois pääkuvasta riviltä 56 alaspäin, jolloin ohjeen musta tausta ei peitä huonetta.
; Siksi se pysäytetään odotuksen ajaksi ja käynnistetään viivalla uudelleen.

TG_MBAlusta:
    LDA.W #$0000
    STA.L MotherBrainBody_HDMAObjectIndex
    INC
    STA.L MotherBrainBody_deleteTurretsRinkasFlag
    STA.L MotherBrainBody_form
    DEC                                         ; vartalon alustus haki huoneen hapon, jota tässä ei ole: sen paikalta tuli roskaa
    STA.W FX_YSubVelocity
    STA.W FX_LiquidOptions
    STA.L Palettes_BG3P6FXBackground            ; tekstien tausta
    STA.L TargetPalettes_BGP1+$16
    DEC
    STA.W FX_BaseYPosition
    STA.W FX_TargetYPosition
    LDA.W #$0002                                ; sama kuin huoneissa, joissa ei ole efektiä
    STA.W LayerBlending_DefaultConfig
    STA.W LayerBlending_Layer3Config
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
++  LDA.L MotherBrainBody_HDMAObjectIndex
    BMI +++                                     ; jo pysäytetty
    TAX
    STZ.W HDMAObject_ChannelBitflags,X
    LDA.W #$FFFF
    STA.L MotherBrainBody_HDMAObjectIndex
+++ LDX.W #$0001                                ; ajastin ei lopu ennen viivaa
+   STX.W MotherBrainBody_functionTimer
  .paluu:
    RTL

TG_MBNouse:
    LDA.L MotherBrainBody_HDMAObjectIndex
    BPL .paluu                                  ; viiva ylittyi ennen odotusta: peli käynnistää sen itse
    JSL Spawn_MotherBrainRising_HDMAObject
    STA.L MotherBrainBody_HDMAObjectIndex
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
    LDA.L SK_Kaynnissa
    BEQ .listaan
    LDA.L TG_Siirto
    BNE .paluu
    JSL SK_Seuraava
    LDX.W #$0000
    BRA +
  .listaan:
    LDA.W #!TG_Listaan
+   JML TG_Siirry                               ; X = 0
  .paluu:
    RTL

!TG_MBOsuu = 14                 ; säde osuu, kun se on enintään näin kaukana pään keskeltä sivusuunnassa

; A = teksti, joka näytetään, kun uusi säde jäi muualle kuin pään kohdalle eikä osunut eikä mikään vanhakaan osu.
;
; Säteet eivät poistu huoneesta, ja peli sallii viisi ammusta. Viidennen jälkeen poistetaan siksi vanhin, joka ei osu:
; muuten pelaaja ei voisi enää ampua. Säteet ovat näkymättömiä, joten poisto ei näy.
TG_MBNeuvo:
    PHA
    STZ.B DP_Temp12                             ; säteitä
    STZ.B DP_Temp14                             ; niistä pään kohdalla
    LDX.W #$0008
-   LDA.W SamusProjectile_Types,X
    AND.W #$101F
    CMP.W #$101F
    BNE +
    INC.B DP_Temp12
    JSR .osuuko
    BCS +
    INC.B DP_Temp14
+   DEX
    DEX
    BPL -
    LDA.L MU_Aika
    CMP.B DP_Temp12
    LDA.B DP_Temp12
    STA.L MU_Aika
    LDA.L MU_Kunto                              ; kunto edellisellä ruudulla
    STA.B DP_Temp12
    PLA
    BCS +
    LDX.B DP_Temp14
    BNE +
    LDX.W Enemy_health+$40                      ; kauempaakin voi osua: se riippuu pään asennosta
    CPX.B DP_Temp12
    BNE +
    JSL TG_VirheTeksti
+   LDA.L MU_Aika
    CMP.W #$0005
    BCC .paluu
    DEC
    STA.L MU_Aika
    LDA.L MU_Vaihe                              ; paikat täyttyvät järjestyksessä, joten vanhin on viimeksi poistetun jälkeen
    TAX
    LDY.W #$0005
-   JSR .osuuko
    BCS .poista
    JSR .seuraava
    DEY
    BNE -
  .poista:
    JSL Clear_Projectile
    JSR .seuraava
    TXA
    STA.L MU_Vaihe
  .paluu:
    RTL

; C = 0, jos säde X on pään kohdalla.
  .osuuko:
    LDA.W SamusProjectile_XPositions,X
    CLC
    ADC.W #!TG_MBOsuu
    SEC
    SBC.W Enemy_XPosition+$40
    CMP.W #2*!TG_MBOsuu+1
    RTS

  .seuraava:
    INX
    INX
    CPX.W #$000A
    BCC +
    LDX.W #$0000
+   RTS
