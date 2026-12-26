; Vaikeutettu Phantoon. Alkuperäiset toiminnot säilyvät, ja tämä koodi reagoi niiden vaihtumiseen (V2_PH_Vaihtui).
; - Esittely käydään pimeässä ja hiljaisuudessa. Huone sammuu aina, kun pomo on piilossa.
; - Syöksyn jälkeen pimeässä syttyy liekkikehä Samuksen ympärille. Se vilkkuu ja kiristyy, ja ulos pääsee aukosta tai ampumalla.
; - Liekkisateen sijaan pomo voi ilmestyä Samuksen viereen. Ensin näkyy vain silmä.
; - Kahdeksikko ja syöksy ovat nopeampia, ja silmä aukeaa aiemmin.
; - Raivossa liekkiaaltoja tulee koko ajan. Huone sammuu varoitukseksi ennen jokaista.

!PH_Kappale = 5
!PH_Aani_Liekki = $001D                 ; pomon omat äänet, kirjasto 3
!PH_Aani_Spiraali = $0028
!PH_Aani_Raivo = $0029
!PH_LiekinVahinko = $28
!PH_AaltoTilaa = (!V2_PH_AaltoVaroitus+64)*2  ; aalto on poissa 64 ruudussa, ja silmän laskuri kulkee kaksinkertaisena

V2_PH_Funktio    = !V2_PomonMuisti+$00  ; toiminto edellisellä ruudulla
V2_PH_Alku       = !V2_PomonMuisti+$02  ; ruutuja huoneeseen tulosta
V2_PH_KeskiX     = !V2_PomonMuisti+$04  ; liekkikehän keskipiste
V2_PH_KeskiY     = !V2_PomonMuisti+$06
V2_PH_Suunta     = !V2_PomonMuisti+$08  ; kehän pyöriminen: $0001 tai $00FF
V2_PH_Viereen    = !V2_PomonMuisti+$0A  ; 1: pomo ilmestyy seuraavaksi Samuksen viereen
V2_PH_Silma      = !V2_PomonMuisti+$0C  ; ruutuja, jotka vain silmä vielä näkyy
V2_PH_Aalto      = !V2_PomonMuisti+$0E  ; ruutuja seuraavaan liekkiaaltoon
V2_PH_AaltoPuoli = !V2_PomonMuisti+$10
V2_PH_Kulma      = !V2_PomonMuisti+$12
V2_PH_Kiristys   = !V2_PomonMuisti+$14  ; kehän nopeus
V2_PH_Puoli      = !V2_PomonMuisti+$16  ; häivytys: 0 = seuraavaksi värit 0-7, $10 = värit 8-15
V2_PH_Kirkastuu  = !V2_PomonMuisti+$18  ; häivytys: 0 = himmenee, 1 = kirkastuu

; === Kytkennät ===============================================================
org EnemyHeaders_PhantoonBody+$12       ; initAI
    dw V2_PH_InitHyppy
org EnemyHeaders_PhantoonBody+$18       ; mainAI
    dw V2_PH_MainHyppy
org AdvancePhantoonFadeOut_DenominatorInA       ; PHX : STA.B DP_Temp12
    JMP.W V2_PH_HimmeneHyppy
org AdvancePhantoonFadeIn_DenominatorInA        ; PHX : STA.B DP_Temp12
    JMP.W V2_PH_KirkastuHyppy

; === Pomon omassa pankissa ===================================================
org !ROM_V2_PH_Oma_Alku

V2_PH_InitHyppy:
    JML V2_PH_Init
V2_PH_MainHyppy:
    JML V2_PH_Main
V2_PH_FunktioViereen:                   ; Phantoon_function
    JSL V2_PH_Ilmesty
    RTS
V2_PH_HimmeneHyppy:
    PHX
    STA.B DP_Temp12
    JSL V2_PH_Himmene
    BCS .tehty
    JMP.W AdvancePhantoonFadeOut_DenominatorInA+$03
  .tehty:
    PLX
    RTS
V2_PH_KirkastuHyppy:
    PHX
    STA.B DP_Temp12
    JSL V2_PH_Kirkastu
    BCS V2_PH_HimmeneHyppy_tehty
    JMP.W AdvancePhantoonFadeIn_DenominatorInA+$03
V2_PH_Vari:
    JSR.W GetPhantoonHealthBasedPaletteColor
    RTL
V2_PH_Valivari:
    JSR.W CalculateAthTransitionalColorFromXToY
    RTL
V2_PH_Kahdeksikko:
    JSR.W AdjustSpeedAndMovePhantoonInFigure8
    RTL
V2_PH_Syoksy:
    JSR.W MovePhantoonInSwoopingPattern
    RTL
V2_PH_Spiraali:
    JSR.W PhantoonMaterializationFlameSpiral
    RTL
warnpc !ROM_V2_PH_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_PH_85_Alku

V2_PH_Init:
    JSL InitAI_PhantoonBody
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #!V2_PH_Kunto
    STA.W Enemy_health
    JSL V2_NollaaPomo
    LDA.W #1<<7
    STA.L V2_Kirkkaat
    LDA.W #!V2_PH_Valo
    LDY.W #!V2_PH_RaivoValo
    JSL V2_ValoAlusta
+   RTL

V2_PH_Main:
    LDA.L BR_Vaikea
    BEQ .aja
    PHB
    PHK
    PLB
    JSL V2_ValoRuutu
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .kuollut
    LDA.W Enemy_health
    BNE .elossa
    JSL V2_PomoKuoli
    BRA .kuollut
  .elossa:
    JSR V2_PH_Alkupimeys
    LDA.W Phantoon_function
    CMP.L V2_PH_Funktio
    BEQ +
    JSR V2_PH_Vaihtui
+   JSR V2_PH_Ruutu
    LDA.W Phantoon_function
    STA.L V2_PH_Funktio
  .kuollut:
    PLB
  .aja:
    JML MainAI_Phantoon                 ; lataa itse X:n

; Huone sammuu ja musiikki vaikenee vähän sen jälkeen, kun Samus on tullut sisään.
V2_PH_Alkupimeys:
    LDA.L V2_PH_Alku
    CMP.W #!V2_PH_PimeysAlku
    BCS .paluu
    INC
    STA.L V2_PH_Alku
    CMP.W #!V2_PH_PimeysAlku
    BNE .paluu
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!PH_Kappale
    JSL V2_Hiljenna
  .paluu:
    RTS

; A = uusi toiminto. DB = $85.
V2_PH_Vaihtui:
    LDX.W #.rutiinit-.toiminnot-2
-   CMP.W .toiminnot,X
    BEQ .loytyi
    DEX
    DEX
    BPL -
    RTS
  .loytyi:
    JMP.W (.rutiinit,X)
  .toiminnot:
    dw Function_Phantoon_FightIntro_WavyFadeIn
    dw Function_Phantoon_FightIntro_PickFirstPattern
    dw Function_Phantoon_HidingBeforeFigure8_Hiding
    dw Function_Phantoon_HidingBeforeFigure8_FadingIn
    dw Function_Phantoon_FlameRain_SubsequentFlameRain
    dw Function_Phantoon_FlameRain_ShowPhantoon
    dw Function_Phantoon_Swooping_Opaque
    dw Function_Phantoon_Enraged_Rage
  .rutiinit:
    dw .musiikkiAlkoi, .alkaa, .piiloon, .valoPaalle, .sadePiilo, .nakyviin, .syoksy, .raivoaa

  .musiikkiAlkoi:                       ; peli jonotti kappaleen itse
    LDA.W #$0000
    STA.L V2_Hiljaisuus
    RTS

  .alkaa:
    LDA.W #$0001
    STA.L V2_Vaihe
  .valoPaalle:
    JSL V2_ValoPaalle
    RTS

  .piiloon:                             ; syöksy päättyi
    JSR V2_PH_RaivoonkoNyt
    BCS +
    LDA.W #!V2_PH_PiiloAika
    STA.W Phantoon_functionTimer
    LDA.W #$7FFF
    JSL V2_ValoPois
    JSR V2_PH_SytytaKeha
+   RTS

  .sadePiilo:                           ; pomo katosi liekkisateen jälkeen
    JSR V2_PH_RaivoonkoNyt
    BCS +
    LDA.W #$7FFF
    JSL V2_ValoPois
    JSL GenerateRandomNumber
    AND.W #$0010                        ; alin bitti vuorottelee
    STA.L V2_PH_Viereen
    BEQ +
    LDA.W #!V2_PH_ViereenPiilo
    STA.W Phantoon_functionTimer
+   RTS

  .nakyviin:
    JSL V2_ValoPaalle
    LDA.L V2_PH_Viereen
    BEQ +
    LDA.W #$0000
    STA.L V2_PH_Viereen
    LDX.W #$0000
    PHB
    PEA.W $A7A7
    PLB
    PLB
    JSL V2_PH_Spiraali
    PLB
+   RTS

  .syoksy:
    LDA.W #!V2_PH_SyoksyAika
    STA.W Phantoon_functionTimer
    RTS

  .raivoaa:
    LDA.W #8-!V2_PH_RaivoAaltoja        ; laskuri käy kahdeksaan
    STA.W Phantoon_rageRoundCounter
    RTS

; Raivovaihe alkaa pomon ollessa piilossa. Palauttaa C = 1, jos se alkoi nyt.
V2_PH_RaivoonkoNyt:
    LDA.L V2_Vaihe
    CMP.W #$0001
    BNE .ei
    LDA.W Enemy_health
    CMP.W #!V2_PH_RaivoRaja
    BCS .ei
    LDA.W #!V2_PH_RaivonHiljaisuus
    LDY.W #!PH_Kappale
    JSL V2_AloitaRaivo
    LDA.W #Function_Phantoon_Enraged_Hiding
    STA.W Phantoon_function
    LDA.W #!V2_PH_RaivonHiljaisuus
    STA.W Phantoon_functionTimer
    LDA.W #!V2_PH_AaltoVali
    STA.L V2_PH_Aalto
    SEC
    RTS
  .ei:
    CLC
    RTS

; Joka ruudulla ennen alkuperäistä toimintoa.
V2_PH_Ruutu:
    LDA.W Phantoon_function
    CMP.W #Function_Phantoon_Figure8_Moving
    BEQ .kahdeksikko
    CMP.W #Function_Phantoon_FlameRain_InitialFlameRain
    BEQ .ennenSadetta
    CMP.W #Function_Phantoon_Swooping_Opaque
    BEQ .syoksy
    CMP.W #Function_Phantoon_HidingBeforeFigure8_Hiding
    BEQ .piilossa
    CMP.W #Function_Phantoon_FlameRain_SubsequentFlameRain
    BEQ .sadePiilossa
    CMP.W #Function_Phantoon_Enraged_Rage
    BNE .paluu
    LDA.W Phantoon_functionTimer
    CMP.W #!V2_PH_RaivoVali
    BCC .varoitaRaivosta
    LDA.W #!V2_PH_RaivoVali
    STA.W Phantoon_functionTimer
    RTS
  .varoitaRaivosta:
    CMP.W #!V2_PH_AaltoVaroitus
    BNE .paluu
    LDA.W #!V2_PH_AaltoVaroitus
    JSL V2_ValoPois
  .paluu:
    RTS

  .ennenSadetta:                        ; häivytys on raskas: ei muuta samaan aikaan, tai peli hidastuu
    LDA.W Phantoon_fadeCompleteFlag
    BEQ .paluu
  .kahdeksikko:
    LDA.W Enemy_var0+$40                ; silmä aukeaa tai liekkisade alkaa: laskuri kulkee kaksinkertaisena
    CMP.W #$0003
    BCC .kahdeksikkoLiike
    DEC.W Enemy_var0+$40
  .kahdeksikkoLiike:
    LDA.W NMI_FrameCounter
    AND.W #!V2_PH_LiikeMaski
    BNE V2_PH_Aallot
    LDX.W #$0000
    PHB
    PEA.W $A7A7
    PLB
    PLB
    JSL V2_PH_Kahdeksikko
    PLB
    BRA V2_PH_Aallot

  .syoksy:
    LDA.W NMI_FrameCounter
    AND.W #!V2_PH_SyoksyMaski
    BNE V2_PH_Aallot
    LDX.W #$0000
    PHB
    PEA.W $A7A7
    PLB
    PLB
    JSL V2_PH_Syoksy
    PLB
    BRA V2_PH_Aallot

  .piilossa:
    LDA.W Phantoon_functionTimer
    CMP.W #!V2_PH_PiiloAika-!V2_PH_RengasOdotus
    BNE .paluu
    LDA.W #!PH_Aani_Spiraali            ; kehä alkaa kiristyä
    JSL QueueSound_Lib3_Max6
    RTS

  .sadePiilossa:
    LDA.L V2_PH_Viereen
    BEQ .paluu
    LDA.W Phantoon_functionTimer
    CMP.W #$0002
    BCS .paluu
    JMP V2_PH_Viereen_Aseta

; Raivovaiheessa liekkiaallot jatkuvat koko ajan, kun pomo liikkuu.
V2_PH_Aallot:
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE .paluu
    LDA.L V2_PH_Aalto
    CMP.W #!V2_PH_AaltoVaroitus+1
    BNE .laske
    LDA.W Phantoon_function             ; aalto odottaa, jos silmän spiraali tai liekkisade on tulossa: peli hidastuisi
    CMP.W #Function_Phantoon_Swooping_Opaque
    BEQ .varoita
    LDA.W Enemy_var0+$40
    CMP.W #!PH_AaltoTilaa
    BCC .paluu
  .varoita:
    LDA.W #!V2_PH_AaltoVaroitus
    STA.L V2_PH_Aalto
    JSL V2_ValoPois                     ; A = varoituksen pituus
    RTS
  .laske:
    DEC
    STA.L V2_PH_Aalto
    BEQ .aalto
  .paluu:
    RTS
  .aalto:
    LDA.W #!V2_PH_AaltoVali
    STA.L V2_PH_Aalto
    LDA.L V2_PH_AaltoPuoli              ; suunta vaihtuu joka aallolla
    EOR.W #$0008
    STA.L V2_PH_AaltoPuoli
    LDY.W #$0006
-   PHY
    TYA
    ORA.L V2_PH_AaltoPuoli
    ORA.W #$0200
    LDX.W #$0000
    LDY.W #EnemyProjectile_PhantoonDestroyableFlames
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    PLY
    DEY
    BPL -
    LDA.W #!PH_Aani_Raivo
    JSL QueueSound_Lib3_Max6
    RTS

; Liekkikehä Samuksen ympärille: kuusi liekkiä ja kahden levyinen aukko sivulla. Aukon puoli arvotaan, mutta se ei tule seinää vasten.
V2_PH_SytytaKeha:
    LDA.W SamusXPosition
    STA.L V2_PH_KeskiX
    LDA.W SamusYPosition
    STA.L V2_PH_KeskiY
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ +
    LDA.W #!V2_PH_RengasNopeus
    BRA ++
+   LDA.W #!V2_PH_RengasRaivo
++  STA.L V2_PH_Kiristys
    LDA.W SamusXPosition
    CMP.W #$0060
    BCC .oikealle
    CMP.W #$00A0
    BCS .vasemmalle
    JSL GenerateRandomNumber
    AND.W #$0010                        ; alin bitti vuorottelee
    BEQ .vasemmalle
  .oikealle:                            ; aukon keskikohta kulkee yläviistosta alaviistoon. Kulmat: 0 = ylös, $40 = oikealle
    LDA.W #$0001
    LDX.W #$0030+$30
    BRA +
  .vasemmalle:
    LDA.W #$00FF
    LDX.W #$00D0+$30
+   STA.L V2_PH_Suunta
    TXA
    STA.L V2_PH_Kulma
    LDY.W #$0006
-   PHY
    LDA.L V2_PH_Kulma
    AND.W #$00FF
    LDX.W #$0000
    LDY.W #V2_Ammus_Keha
    JSL SpawnEnemyProjectileY_ParameterA_XGraphics
    LDA.L V2_PH_Kulma
    CLC
    ADC.W #$0020
    STA.L V2_PH_Kulma
    PLY
    DEY
    BNE -
    LDA.W #!PH_Aani_Liekki
    JSL QueueSound_Lib3_Max6
    RTS

; Pomo siirtyy Samuksen selän taakse, tai toiselle puolelle, jos selän takana ei ole tilaa. Ensin näkyy vain silmä.
V2_PH_Viereen_Aseta:
    LDA.W PoseXDirection                ; 4 = vasemmalle, 8 = oikealle
    AND.W #$00FF
    CMP.W #$0008
    BEQ .vasemmalle
  .oikealle:
    LDA.W SamusXPosition
    CLC
    ADC.W #!V2_PH_Vieressa
    CMP.W #$00D1
    BCC .aseta
    LDA.W SamusXPosition
    SEC
    SBC.W #!V2_PH_Vieressa
    BRA .aseta
  .vasemmalle:
    LDA.W SamusXPosition
    SEC
    SBC.W #!V2_PH_Vieressa
    BCC .oikealle
    CMP.W #$0030
    BCC .oikealle
  .aseta:
    STA.W Enemy_XPosition
    LDA.W SamusYPosition
    SEC
    SBC.W #$0020
    CMP.W #$0050
    BCS +
    LDA.W #$0050
+   CMP.W #$0090
    BCC +
    LDA.W #$0090
+   STA.W Enemy_YPosition
    LDA.W #V2_PH_FunktioViereen
    STA.W Phantoon_function
    LDA.W #!V2_PH_SilmaAika
    STA.L V2_PH_Silma
    STZ.W Phantoon_fadeCompleteFlag
    STZ.W Phantoon_paletteChangeNumerator
    LDA.W #$0000
    STA.L V2_PH_Puoli
    LDA.W #$0001
    STA.W Enemy_instTimer+$40
    LDA.W #InstList_Phantoon_Eyeball_Centered
    STA.W Enemy_instList+$40
    RTS

; Pomon häivytys. Alkuperäinen laskee 16 väriä joka toisella ruudulla, ja peli hidastuu, jos ruudulla on paljon liekkejä. Tässä
; lasketaan puolet väreistä joka ruudulla, joten kesto on sama. $12 = askelia. Palauttaa C = 0, jos alkuperäinen hoitaa häivytyksen.
V2_PH_Himmene:
    LDY.W #$0000
    BRA +
V2_PH_Kirkastu:
    LDY.W #$0001
+   LDA.L BR_Vaikea
    BEQ .alkuperainen
    LDA.W Phantoon_function             ; esittelyssä pomo aaltoilee, ja jokainen ruutu on jo raskas
    CMP.W #Function_Phantoon_FightIntro_WavyFadeIn
    BNE .vaikea
  .alkuperainen:
    CLC
    RTL
  .vaikea:
    TYA
    STA.L V2_PH_Kirkastuu
    LDA.W Phantoon_fadeCompleteFlag
    BNE .tehty
    LDA.B DP_Temp12
    STA.W Phantoon_paletteChangeDenominator
    INC
    CMP.W Phantoon_paletteChangeNumerator
    BCS .laske
    STZ.W Phantoon_paletteChangeNumerator
    LDA.W #$0000
    STA.L V2_PH_Puoli
    INC
    STA.W Phantoon_fadeCompleteFlag
  .tehty:
    SEC
    RTL
  .laske:
    LDA.L V2_PH_Puoli
    TAX
  .vari:
    PHX
    LDY.W #$0000                        ; himmenee mustaksi
    LDA.L V2_PH_Kirkastuu
    BEQ +
    JSL V2_PH_Vari                      ; Y = kunnon mukainen väri, X säilyy
+   LDA.L Palettes+$E0,X
    TAX
    LDA.W Phantoon_paletteChangeNumerator
    JSL V2_PH_Valivari
    PLX
    STA.L Palettes+$E0,X
    INX
    INX
    TXA
    BIT.W #$000F
    BNE .vari
    AND.W #$0010
    STA.L V2_PH_Puoli
    BNE .tehty
    INC.W Phantoon_paletteChangeNumerator
    BRA .tehty

; Toiminto: silmä palaa pimeässä, sitten pomo kirkastuu. Tämän aikana siihen ei voi osua eikä se satuta. X = 0, DB = $A7.
V2_PH_Ilmesty:
    PHX
    LDA.L V2_PH_Silma
    BEQ .kirkastuu
    DEC
    STA.L V2_PH_Silma
    CMP.W #!V2_PH_SilmaAika-1
    BNE +
    LDA.W #!PH_Aani_Spiraali
    JSL QueueSound_Lib3_Max6
+   LDX.W #.varitLoppu-.varit-2
-   LDA.L .varit,X
    STA.L Palettes+$E0,X
    DEX
    DEX
    BPL -
    PLX
    RTL
  .kirkastuu:
    LDA.W #$000C
    STA.B DP_Temp12
    JSL V2_PH_Kirkastu
    LDA.W Phantoon_fadeCompleteFlag
    BEQ +
    LDA.W #Function_Phantoon_FlameRain_ShowPhantoon
    STA.W Phantoon_function
+   PLX
    RTL
  .varit:                               ; vain silmän värit
    dw $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
    dw $0000,$7FFF,$0000,$0000,$0000,$381D,$1814,$000A
  .varitLoppu:
warnpc !ROM_V2_PH_85_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_PH_86_Alku

; Kiristyvän kehän liekki. Kentät: XVelocity = odotus, YVelocity = säde, Var0 = kulma, Var1 = pyörimissuunta.
V2_Ammus_Keha:
    dw V2_Keha_Alku, V2_Keha_Liike, InstList_EnemyProj_PhantoonDestroyableFlame_Casual_Falling_0
    db 8, 16
    dw $2000|!PH_LiekinVahinko, $0000, InstList_EnemyProjectile_Shot_PhantoonDestroyableFlames

; Y = ammus, EnemyProjectile_InitParam0 = kulma
V2_Keha_Alku:
    LDA.W EnemyProjectile_InitParam0
    STA.W EnemyProjectile_Var0,Y
    LDA.L V2_PH_Suunta
    STA.W EnemyProjectile_Var1,Y
    LDA.W #!V2_PH_RengasOdotus
    STA.W EnemyProjectile_XVelocity,Y
    LDA.W #!V2_PH_RengasSade<<8
    STA.W EnemyProjectile_YVelocity,Y
    PHX
    TYX
    JSR.W V2_Keha_Paikka
    PLX
    RTS

V2_Keha_Liike:
    LDA.W EnemyProjectile_XVelocity,X
    BEQ .kiristyy
    DEC
    STA.W EnemyProjectile_XVelocity,X
    BNE V2_Keha_Paikka
    LDA.W EnemyProjectile_Properties,X  ; liekki syttyy: satuttaa, ja sen voi ampua
    AND.W #$0FFF
    ORA.W #$8000
    STA.W EnemyProjectile_Properties,X
    LDA.W #InstList_EnemyProjectile_PhantoonDestroyableFlame_Idle
    STA.W EnemyProjectile_InstListPointers,X
    LDA.W #$0001
    STA.W EnemyProjectile_InstructionTimers,X
    BRA V2_Keha_Paikka
  .kiristyy:
    LDA.W EnemyProjectile_YVelocity,X
    SEC
    SBC.L V2_PH_Kiristys
    STA.W EnemyProjectile_YVelocity,X
    CMP.W #!V2_PH_RengasPienin<<8
    BCS +
    STZ.W EnemyProjectile_ID,X
    RTS
+   LDA.W EnemyProjectile_Var0,X
    CLC
    ADC.W EnemyProjectile_Var1,X
    AND.W #$00FF
    STA.W EnemyProjectile_Var0,X
V2_Keha_Paikka:
    LDA.W EnemyProjectile_Var0,X
    TAY
    LDA.W EnemyProjectile_YVelocity,X
    XBA
    AND.W #$00FF
    JSR.W Calculate_XY_ComponentsOf_RadiusA_AngleY
    LDA.L V2_PH_KeskiX
    CLC
    ADC.B DP_Temp14
    STA.W EnemyProjectile_XPositions,X
    LDA.L V2_PH_KeskiY
    CLC
    ADC.B DP_Temp16
    STA.W EnemyProjectile_YPositions,X
    RTS
warnpc !ROM_V2_PH_86_Loppu+1
