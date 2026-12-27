; Vaikeutettu Phantoon. Alkuperäiset toiminnot säilyvät, ja tämä koodi reagoi niiden vaihtumiseen (V2_PH_Vaihtui).
; - Esittely käydään pimeässä ja hiljaisuudessa. Huone sammuu aina, kun pomo on piilossa.
; - Syöksyn jälkeen, ennen seuraavaa kierrosta, tulee kolme samannäköistä haamua kolmiona Samuksen ympärille: kaksi yläviistoon ja yksi
;   suoraan alle, lattian läpi. Ne kulkevat Samusta kohti ja satuttavat koskettaessa. Yksi on oikea. Osuma siihen siirtää kaikki
;   takaisin kauas, ja oikea arvotaan uudestaan. Ammukset menevät väärien läpi.
; - Raivossa liekkiaaltoja tulee koko ajan. Huone sammuu varoitukseksi ennen jokaista.

!PH_Kappale = 5
!PH_Aani_Spiraali = $0028               ; pomon omat äänet, kirjasto 3
!PH_Aani_Raivo = $0029
!PH_AaltoTilaa = !V2_PH_AaltoVaroitus+64  ; aalto on poissa 64 ruudussa
!PH_Kosketus = 40                       ; sama vahinko kuin pomolla
!PH_Laatat = EnemyBG2Tilemap+$400       ; 80 laattaa haamujen spriteihin. Peli käyttää taulukosta vain alun
!PH_LaattaAlku = $0130                  ; taustan laatat $130-$17F
!PH_TyhjaLaatta = $0180                 ; niiden perässä taulukossa: haamun 16x16-palojen läpinäkyvät kulmat
!PH_LaattoinaRuudussa = 10
!PH_Leveys = 80                         ; haamun kuva
!PH_Korkeus = 112
!PH_Alhaalla = 2                        ; alhaalta tulevan haamun paikka taulukoissa. 0 on vasemmalla ja 4 oikealla
!PH_Siirto = 128                        ; haamu voi olla kuvan ulkopuolella, joten paikat ovat muistissa tämän verran suurempia
!PH_Ylin = 8                            ; ylempänä taustakerroksen haamu näkyisi myös kuvan alareunassa

; Haamuvaiheen tilat
!PH_Valmistelu = 2
!PH_Ilmestyy   = 4
!PH_Kulkee     = 6
!PH_Katoaa     = 8

V2_PH_Funktio    = !V2_PomonMuisti+$00  ; toiminto edellisellä ruudulla
V2_PH_Aalto      = !V2_PomonMuisti+$0E  ; ruutuja seuraavaan liekkiaaltoon
V2_PH_AaltoPuoli = !V2_PomonMuisti+$10
V2_PH_Puoli      = !V2_PomonMuisti+$16  ; häivytys: seuraavaksi laskettavan värin paikka paletissa
V2_PH_Kirkastuu  = !V2_PomonMuisti+$18  ; häivytys: 0 = himmenee, 1 = kirkastuu

V2_PH_Haamut     = !V2_PomonMuisti+$04  ; haamuvaiheen tila, 0 = ei haamuja
V2_PH_Ajastin    = !V2_PomonMuisti+$06
V2_PH_Kierros    = !V2_PomonMuisti+$08  ; montako kertaa haamut vielä ilmestyvät
V2_PH_Oikea      = !V2_PomonMuisti+$0A  ; oikean haamun paikka taulukoissa: 0, 2 tai 4
V2_PH_Tausta     = !V2_PomonMuisti+$0C  ; haamu, jonka taustakerros piirtää. Arvotaan erikseen, joten se ei paljasta oikeaa
V2_PH_Osuma      = !V2_PomonMuisti+$12  ; 1 = jokin ammus osui oikeaan haamuun
V2_PH_Osui       = !V2_PomonMuisti+$14  ; 1 = haamut katosivat, koska oikeaan osui
V2_PH_X          = !V2_PomonMuisti+$20  ; 128 = pikseli, -128...383. Luetaan rutiineilla V2_PH_LueX ja LueY
V2_PH_Y          = !V2_PomonMuisti+$26
V2_PH_Nopeus     = !V2_PomonMuisti+$2C  ; 256 = pikseli ruudussa

; === Kytkennät ===============================================================
org EnemyHeaders_PhantoonBody+$12       ; initAI
    dw V2_PH_InitHyppy
org EnemyHeaders_PhantoonBody+$18       ; mainAI
    dw V2_PH_MainHyppy
org EnemyHeaders_PhantoonBody+$1C       ; hurtAI
    dw V2_PH_HurtHyppy
org EnemyShot_Phantoon                  ; PHB : LDA.W Phantoon_function
    JML V2_PH_Ammuttiin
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
V2_PH_HurtHyppy:
    JML V2_PH_Hurt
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
    LDA.L V2_PH_Haamut
    BEQ .kuollut
    JSR V2_PH_HaamutPois
    BRA .kuollut
  .elossa:
    LDA.L V2_PH_Haamut
    BEQ +
    JSR V2_PH_HaamuRuutu
    PLB
    RTL
+   LDA.L V2_Vaihe
    BNE +
    LDA.W #!V2_PH_PimeysAlku
    LDY.W #!PH_Kappale
    JSL V2_Alkupimeys
+   LDA.W Phantoon_function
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

; Ammus osui pomoon. Myös tavallinen säde, joka ei vahingoita, vie haamut takaisin: muuten ilman ohjuksia ei ehtisi etsiä oikeaa.
V2_PH_Ammuttiin:
    LDA.L BR_Vaikea
    BEQ +
    LDA.L V2_PH_Haamut
    BEQ +
    LDA.W #$0001
    STA.L V2_PH_Osuma
+   PHB
    LDA.W Phantoon_function
    JML EnemyShot_Phantoon+$04

; Osuman jälkeen peli ajaa tätä pääohjelman sijaan. Haamuvaiheessa taustan paletti ei saa välähtää: se paljastaisi väärän haamun.
V2_PH_Hurt:
    LDA.L BR_Vaikea
    BEQ .alkuperainen
    LDA.L V2_PH_Haamut
    BEQ .alkuperainen
    LDA.W Enemy_health
    BEQ .alkuperainen
    STZ.W Enemy_flashTimer
    LDA.W Enemy_AI
    AND.W #$FFFD
    STA.W Enemy_AI
    JML V2_PH_Main
  .alkuperainen:
    JML HurtAI_Phantoon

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
    dw Function_Phantoon_Enraged_Rage
  .rutiinit:
    dw .musiikkiAlkoi, .alkaa, .piiloon, .valoPaalle, .sadePiilo, .valoPaalle, .raivoaa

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
    JSR V2_PH_HaamutAlkaa
+   RTS

  .sadePiilo:                           ; pomo katosi liekkisateen jälkeen
    JSR V2_PH_RaivoonkoNyt
    BCS +
    LDA.W #$7FFF
    JSL V2_ValoPois
+   RTS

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
    BEQ V2_PH_Aallot
    CMP.W #Function_Phantoon_Swooping_Opaque
    BEQ V2_PH_Aallot
    CMP.W #Function_Phantoon_FlameRain_InitialFlameRain
    BEQ .ennenSadetta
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
    BNE V2_PH_Aallot
    RTS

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

; --- Haamut --------------------------------------------------------------------
; Pomo on taustakerroksessa, ja sellaisia mahtuu kuvaan vain yksi. Kaksi muuta haamua piirretään spriteinä samoista laatoista ja
; väreistä: laatat luetaan videomuistista pimeän aikana ja kirjoitetaan spritelaattoihin $160-$19F, jotka ovat tässä huoneessa vapaat.
V2_PH_HaamutAlkaa:
    LDA.W #!PH_Valmistelu
    STA.L V2_PH_Haamut
    LDA.W #!V2_PH_HaamuOdotus
    STA.L V2_PH_Ajastin
    LDA.W #!V2_PH_HaamuKierroksia
    STA.L V2_PH_Kierros
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #!PH_Aani_Spiraali
    JSL QueueSound_Lib3_Max6
    RTS

; DB = $85. Pomon oma pääohjelma ei aja tämän vaiheen aikana.
V2_PH_HaamuRuutu:
    LDA.L V2_PH_Haamut
    TAX
    JSR.W (.tilat-2,X)
    LDA.W #$7FFF                        ; lonkerot pysyvät paikallaan
    STA.W Enemy_instTimer+$80
    LDA.L EnemyBG2Tilemap+$208          ; silmä auki ja lonkerot samaan asentoon kuin spriteinä piirretyillä. Ruumiin piirto pyyhkii ne
    CMP.W #$3D67
    BEQ .paluu
    LDX.W #.taustaLoppu-.tausta-4
-   LDA.W .tausta+2,X
    LDY.W .tausta,X
    PHX
    TYX
    STA.L EnemyBG2Tilemap,X
    PLX
    DEX #4
    BPL -
    INC.W RequestEnemyBG2TilemapTransferFlag
  .paluu:
    RTS
  .tilat:
    dw V2_PH_H_Valmistelu, V2_PH_H_Ilmestyy, V2_PH_H_Kulkee, V2_PH_H_Katoaa
  .tausta:                              ; kohta taulukossa, laatta
    dw $0208,$3D67, $020A,$3D3F, $0248,$3D77, $024A,$3D4F
    dw $0304,$3D58, $0344,$3D68, $030E,$7D58, $034E,$7D68
  .taustaLoppu:

V2_PH_H_Valmistelu:
    LDA.L V2_PH_Ajastin
    DEC
    STA.L V2_PH_Ajastin
    BNE +
    JMP V2_PH_AsetaHaamut
+   EOR.W #$FFFF                        ; ruutuja alusta
    SEC
    ADC.W #!V2_PH_HaamuOdotus
    CMP.W #$0002
    BEQ .lue
    CMP.W #$0004
    BEQ .lue
    SEC
    SBC.W #$0008
    BCC .paluu
    CMP.W #(V2_PH_Lahdelaatat_loppu-V2_PH_Lahdelaatat)/2/!PH_LaattoinaRuudussa+1
    BCS .paluu
    STA.B DP_Temp12                     ; kymmenen laattaa kerralla
    ASL #2
    ADC.B DP_Temp12
    ASL #2
    TAY
    LDA.W #!PH_LaattoinaRuudussa
    STA.B DP_Temp12
    LDX.W VRAMWriteStack
  .laatta:
    CPY.W #V2_PH_Lahdelaatat_loppu-V2_PH_Lahdelaatat
    BCS .valmis
    LDA.W #$0020
    STA.B VRAMWrite_size,X
    LDA.W V2_PH_Lahdelaatat,Y
    SEC
    SBC.W #!PH_LaattaAlku
    ASL #5
    CLC
    ADC.W #!PH_Laatat
    STA.B VRAMWrite_src,X
    LDA.W #!PH_Laatat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W V2_PH_Kohdelaatat,Y
    ASL #4
    CLC
    ADC.W #$6000
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    TAX
    INY
    INY
    DEC.B DP_Temp12
    BNE .laatta
  .valmis:
    STX.W VRAMWriteStack
  .paluu:
    RTS
  .lue:                                 ; 40 laattaa kerralla
    PHA
    LDX.W #$001E
    LDA.W #$0000
-   STA.L !PH_Laatat+((!PH_TyhjaLaatta-!PH_LaattaAlku)*32),X
    DEX
    DEX
    BPL -
    PLA
    SEC
    SBC.W #$0002
    LSR
    TAX
    BEQ +
    LDA.W #40*32
+   PHA
    LSR
    CLC
    ADC.W #!PH_LaattaAlku*16
    LDX.W VRAMReadStack
    STA.W VRAMRead_src,X
    LDA.W #$3981
    STA.W VRAMRead_control,X
    PLA
    CLC
    ADC.W #!PH_Laatat
    STA.W VRAMRead_dest,X
    LDA.W #!PH_Laatat>>16
    STA.W VRAMRead_dest+2,X
    LDA.W #40*32
    STA.W VRAMRead_size,X
    TXA
    CLC
    ADC.W #$0009
    STA.W VRAMReadStack
    RTS

; Uusi kierros. Oikea ja taustakerroksen haamu arvotaan. Taustakerros on yläviistosta tuleva, koska lattian laatat peittäisivät sen ja
; sen kuva kiertyisi alareunan yli yläreunaan. Oikea arvotaan siitä riippumatta, joten taustakerros ei paljasta mitään.
V2_PH_AsetaHaamut:
    JSL GenerateRandomNumber            ; oikea = 0, 2 tai 4. Alin bitti vuorottelee, joten sitä ei käytetä
    LSR #3
    AND.W #$001F
-   CMP.W #$0003
    BCC +
    SBC.W #$0003
    BRA -
+   ASL
    STA.L V2_PH_Oikea
    JSL GenerateRandomNumber
    AND.W #$0020
    LSR #3
    STA.L V2_PH_Tausta
    LDX.W #$0004
    LDA.W #!V2_PH_HaamuNopeus           ; matkat ovat yhtä pitkät, joten kaikki ovat perillä yhtä aikaa
-   STA.L V2_PH_Nopeus,X
    DEX
    DEX
    BPL -
    STZ.W Phantoon_fadeCompleteFlag
    STZ.W Phantoon_paletteChangeNumerator
    LDA.W #$0000
    STA.L V2_PH_Puoli
    STA.L V2_PH_Osui
    LDA.W LayerBlending_PhantoonSemiTransparencyFlag
    AND.W #$BFFF
    STA.W LayerBlending_PhantoonSemiTransparencyFlag
    LDA.W #InstList_Phantoon_Body_FullHitbox
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    LDA.W #!PH_Ilmestyy
    STA.L V2_PH_Haamut
    LDA.W #!PH_Aani_Spiraali
    JSL QueueSound_Lib3_Max6
    RTS

; Kolmio Samuksen ympärille
V2_PH_Kolmio:
    LDX.W #$0004
-   LDA.W .x,X
    CLC
    ADC.W SamusXPosition
    ASL #7
    STA.L V2_PH_X,X
    LDA.W .y,X
    CLC
    ADC.W SamusYPosition
    CMP.W #!PH_Siirto+!PH_Ylin
    BCS +
    LDA.W #!PH_Siirto+!PH_Ylin
+   ASL #7
    STA.L V2_PH_Y,X
    DEX
    DEX
    BPL -
    RTS
  .x:
    dw !PH_Siirto-!V2_PH_KolmioSivulla, !PH_Siirto, !PH_Siirto+!V2_PH_KolmioSivulla
  .y:
    dw !PH_Siirto-!V2_PH_KolmioYlhaalla, !PH_Siirto+!V2_PH_KolmioAlhaalla, !PH_Siirto-!V2_PH_KolmioYlhaalla

; Haamut kirkastuvat pimeässä huoneessa. Sen aikana ne eivät satuta eikä niihin osu. Kolmio pysyy Samuksen ympärillä, joten hän ei ole
; kosketusetäisyydellä, kun haamut lähtevät, vaikka juoksisi tai hyppäisi.
V2_PH_H_Ilmestyy:
    JSR V2_PH_Kolmio
    LDA.W #$0006                        ; 32 ruutua: väreistä neljäsosa kerralla
    STA.B DP_Temp12
    PHB
    PEA.W $A7A7
    PLB
    PLB
    JSL V2_PH_Kirkastu
    PLB
    JSR V2_PH_Piirra
    LDX.W #$001E                        ; samat värit kuin taustalla
-   LDA.L Palettes+$E0,X
    STA.L Palettes+$120,X
    STA.L Palettes+$140,X
    DEX
    DEX
    BPL -
    LDA.W Phantoon_fadeCompleteFlag
    BEQ .paluu
    JSL V2_ValoPaalle
    LDA.W #$0000
    STA.L V2_PH_Osuma
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
    LDA.W #!PH_Kulkee
    STA.L V2_PH_Haamut
  .paluu:
    RTS

V2_PH_H_Kulkee:
    LDA.L V2_PH_Osuma
    BEQ +
    LDA.W #$0001
    STA.L V2_PH_Osui
    BRA .katoaa
+   LDX.W #$0004
  .haamu:
    JSR V2_PH_Suunta
    JSR V2_PH_Koskeeko
    BCS .katoaa
    LDA.B DP_Temp12                     ; kulman laskentaan mahtuu 255 pikseliä, ja matka voi olla pidempi
    CMP.W #$8000
    ROR.B DP_Temp12
    LDA.B DP_Temp14
    CMP.W #$8000
    ROR.B DP_Temp14
    PHX
    JSL CalculateAngleOf_12_14_Offset
    PLX
    AND.W #$00FF
    ASL
    TAY
    LDA.L V2_PH_Nopeus,X
    LSR
    STA.B DP_Temp18
    PHX
    TYX
    LDA.L SineCosineTables_8bitSine_SignExtended,X
    PHA
    LDA.L SineCosineTables_NegativeCosine_SignExtended,X
    PLY
    PLX
    JSR .kerro
    CLC
    ADC.L V2_PH_Y,X
    CMP.W #(!PH_Siirto+!PH_Ylin)<<7
    BCS +
    LDA.W #(!PH_Siirto+!PH_Ylin)<<7
+   CPX.W #!PH_Alhaalla                 ; vain alhaalta tuleva menee lattian läpi
    BEQ +
    CMP.W #(!PH_Siirto+!V2_PH_HaamuAlin)<<7
    BCC +
    LDA.W #(!PH_Siirto+!V2_PH_HaamuAlin)<<7
+   STA.L V2_PH_Y,X
    TYA
    JSR .kerro
    CLC
    ADC.L V2_PH_X,X
    STA.L V2_PH_X,X
    DEX
    DEX
    BPL .haamu
    JMP V2_PH_Piirra
  .katoaa:
    LDA.W Enemy_properties
    ORA.W #$0400
    STA.W Enemy_properties
    LDA.W #!V2_PH_HaamuKatoaa
    STA.L V2_PH_Ajastin
    LDA.W #!PH_Katoaa
    STA.L V2_PH_Haamut
    JSR V2_PH_Valayta
    JMP V2_PH_Piirra
  .kerro:                               ; A = -256...256, $18 = nopeus / 2. Palauttaa A * nopeus / 512, koska 128 = pikseli. X ja Y säilyvät
    CMP.W #$0000
    PHP
    JSR V2_Itseisarvo
    CMP.W #$0100
    BCC +
    LDA.W #$00FF
+   SEP #$20
    STA.W $4202
    LDA.B DP_Temp18
    STA.W $4203
    REP #$20
    PHA
    PLA
    LDA.W $4216
    XBA
    AND.W #$00FF
    PLP
    JMP V2_Itseisarvo

; Oikeaan osui: se välähtää, ja sitten kaikki katoavat pimeään. Samoin, kun haamu koskettaa Samusta, mutta ilman välähdystä.
V2_PH_H_Katoaa:
    LDA.L V2_PH_Ajastin
    DEC
    STA.L V2_PH_Ajastin
    BEQ .seuraava
    CMP.W #!V2_PH_HaamuKatoaa-!V2_PH_HaamuValahdys
    BEQ .pimenee
    BCS .nakyy
    RTS
  .pimenee:
    LDX.W #$001E
    LDA.W #$0000
-   STA.L Palettes+$E0,X
    DEX
    DEX
    BPL -
    LDA.W #$7FFF
    JSL V2_ValoPois
  .paluu:
    RTS
  .nakyy:
    JMP V2_PH_Piirra
  .seuraava:
    LDA.L V2_PH_Kierros
    DEC
    STA.L V2_PH_Kierros
    BEQ .loppu
    JMP V2_PH_AsetaHaamut
  .loppu:                               ; alkuperäinen taistelu jatkuu
    LDA.W #Function_Phantoon_HidingBeforeFigure8_PlacePhantoon
    STA.W Phantoon_function

V2_PH_HaamutPois:
    LDA.W #$0000
    STA.L V2_PH_Haamut
    LDA.W LayerBlending_PhantoonSemiTransparencyFlag
    ORA.W #$4000
    STA.W LayerBlending_PhantoonSemiTransparencyFlag
    LDA.W #InstList_Phantoon_Body_Invulnerable
    STA.W Enemy_instList
    LDA.W #InstList_Phantoon_Eye_Closed
    STA.W Enemy_instList+$40
    LDA.W #$0001
    STA.W Enemy_instTimer
    STA.W Enemy_instTimer+$40
    STA.W Enemy_instTimer+$80
    RTS

; Haamun X paikka pikseleinä, voi olla negatiivinen
V2_PH_LueX:
    LDA.L V2_PH_X,X
    BRA +
V2_PH_LueY:
    LDA.L V2_PH_Y,X
+   LSR #7
    SEC
    SBC.W #!PH_Siirto
    RTS

; $12, $14 = matka haamusta X Samukseen
V2_PH_Suunta:
    JSR V2_PH_LueX
    STA.B DP_Temp12
    LDA.W SamusXPosition
    SEC
    SBC.B DP_Temp12
    STA.B DP_Temp12
    JSR V2_PH_LueY
    STA.B DP_Temp14
    LDA.W SamusYPosition
    SEC
    SBC.B DP_Temp14
    STA.B DP_Temp14
    RTS

; $12, $14 = matka Samukseen. Palauttaa C = 1, jos jokin haamu osui Samukseen. Alue on sama kuin pomolla itsellään. X säilyy.
V2_PH_Koskeeko:
    LDA.W SamusInvincibilityTimer
    BEQ +
    CMP.W #$005E                        ; oikea haamu ehti jo osua: pelin oma törmäys
    BCS .osui
    CLC
    RTS
+   LDY.W #$0047                        ; lonkerot ulottuvat vartaloa alemmas mutta ovat kapeammat
    LDA.B DP_Temp12
    JSR V2_Itseisarvo
    SEC
    SBC.W SamusXRadius
    BMI +
    CMP.W #$0017
    BCC +
    LDY.W #$0038
    CMP.W #$0020
    BCS .ei
+   LDA.B DP_Temp14
    BPL +
    EOR.W #$FFFF
    INC
    LDY.W #$0028
+   SEC
    SBC.W SamusYRadius
    BMI .osuma
    STY.B DP_Temp16
    CMP.B DP_Temp16
    BCC .osuma
  .ei:
    CLC
    RTS
  .osuma:
    LDY.W #$0000                        ; poispäin haamusta
    LDA.B DP_Temp12
    BMI +
    INY
+   LDA.W #!PH_Kosketus
    JSL V2_SatutaSamusta
  .osui:
    SEC
    RTS

; Kaikki kolme haamua: yksi taustakerroksena, muut spriteinä. Oikean paikka on pomon paikka, jotta siihen osuu.
V2_PH_Piirra:
    LDA.L V2_PH_Oikea
    TAX
    JSR V2_PH_LueX
    STA.W Enemy_XPosition
    JSR V2_PH_LueY
    STA.W Enemy_YPosition
    LDA.L V2_PH_Tausta
    TAX
    JSR V2_PH_LueX
    EOR.W #$FFFF
    SEC
    ADC.W Layer1XPosition
    CLC
    ADC.W #$0028
    STA.B DP_BG2XScroll
    JSR V2_PH_LueY
    EOR.W #$FFFF
    SEC
    ADC.W Layer1YPosition
    CLC
    ADC.W #$0028
    STA.B DP_BG2YScroll

    LDA.W #1<<9                         ; ensimmäinen sprite-haamu paletilla 1, toinen paletilla 2
    STA.B DP_Temp1A
    LDX.W #$0004
  .haamu:
    TXA
    CMP.L V2_PH_Tausta
    BEQ .ohi
    PHX
    JSR V2_PH_LueX                      ; vasen yläkulma. Spritet näkyvät pikselin alempana kuin tausta
    SEC
    SBC.W Layer1XPosition
    SEC
    SBC.W #$0028
    STA.B DP_Temp12
    JSR V2_PH_LueY
    SEC
    SBC.W Layer1YPosition
    SEC
    SBC.W #$0029
    STA.B DP_Temp14
    LDA.B DP_Temp1A
    CPX.W #!PH_Alhaalla
    BNE +
    ORA.W #$1000                        ; lattian laattojen eteen: muuten se näkyisi vasta, kun se jo koskettaa
+   STA.B DP_Temp1C
    JSL V2_PH_PiirraSpriteina
    PLX
    LDA.B DP_Temp1A
    CLC
    ADC.W #1<<9
    STA.B DP_Temp1A
  .ohi:
    DEX
    DEX
    BPL .haamu
    RTS

; Oikea haamu välähtää valkoisena, kun siihen osui.
V2_PH_Valayta:
    LDA.L V2_PH_Osui
    BEQ .paluu
    LDA.L V2_PH_Oikea
    CMP.L V2_PH_Tausta
    BNE +
    LDA.W #$00E0
    BRA .valkoinen
+   LDY.W #$0120                        ; paletti 1 on suurempi kahdesta sprite-haamusta
    LDA.W #$0006
    SEC
    SBC.L V2_PH_Oikea
    SEC
    SBC.L V2_PH_Tausta                  ; kolmas haamu
    CMP.L V2_PH_Oikea
    BCC +
    LDY.W #$0140
+   TYA
  .valkoinen:
    TAX
    LDY.W #$0010
    LDA.W #$7FFF
-   STA.L Palettes,X
    INX
    INX
    DEY
    BNE -
  .paluu:
    RTS

; Mistä taustan laatasta mihinkin spritelaattaan kopioidaan. Järjestys tekee vasemmasta puoliskosta 16x16-paloja.
V2_PH_Lahdelaatat:
    dw $0140, $0141, $0132, $0133, $0142, $0143, $0150, $0151, $0160, $0161, $0152, $0153
    dw $0162, $0163, $0170, $0171, $0134, $0135, $0172, $0173, $0136, $0137, $0144, $0145
    dw $0154, $0155, $0146, $0147, $0156, $0157, $0164, $0165, $0174, $0175, $0166, $0167
    dw $0176, $0177, $0138, $0148, $0139, $013A, $0149, $014A, $0158, $0168, $0159, $015A
    dw $0169, $016A, $0178, $0179, $013F, $014F, !PH_TyhjaLaatta, !PH_TyhjaLaatta, !PH_TyhjaLaatta, !PH_TyhjaLaatta
    dw !PH_TyhjaLaatta, !PH_TyhjaLaatta
  .loppu:
V2_PH_Kohdelaatat:
    dw $0170, $0171, $0162, $0163, $0172, $0173, $0164, $0165, $0174, $0175, $0166, $0167
    dw $0176, $0177, $0168, $0169, $0178, $0179, $016A, $016B, $017A, $017B, $016C, $016D
    dw $017C, $017D, $016E, $016F, $017E, $017F, $0180, $0181, $0190, $0191, $0182, $0183
    dw $0192, $0193, $0185, $0195, $0186, $0187, $0196, $0197, $0189, $0199, $018A, $018B
    dw $019A, $019B, $018C, $018D, $019C, $019D, $0184, $0188, $0194, $0198
    dw $0160, $0161

warnpc !ROM_V2_PH_85_Loppu+1

org !ROM_V2_PH_86_Alku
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
    BIT.W #$0007
    BNE .vari
    BIT.W #$000F
    BEQ +
    LDA.L V2_PH_Haamut                  ; haamut ovat raskaita piirtää: neljä väriä ruudussa
    BEQ .vari
    TXA
+   AND.W #$001F
    STA.L V2_PH_Puoli
    BNE .tehty
    INC.W Phantoon_paletteChangeNumerator
    BRA .tehty

warnpc !ROM_V2_PH_86_Loppu+1

org !ROM_V2_PH_89_Alku
; Yksi spriten pala, jos se on kuvassa. X = paikka OAMissa, Y = pala, $12 ja $14 = haamun vasen yläkulma, $1C = ominaisuudet.
; Yläreunan yli menevä pala olisi HUDin alla, joten sitä ei piirretä.
macro PH_Pala(palat, iso)
    LDA.W <palat>,Y
    AND.W #$00FF
    CLC
    ADC.B DP_Temp12
    CMP.W #$0100
    BCC ?nakyy
    CMP.W #$FFF9-(8*<iso>)
    BCC ?ohi
  ?nakyy:
    STA.B DP_Temp16
    LDA.W <palat>+1,Y
    AND.W #$00FF
    CLC
    ADC.B DP_Temp14
    CMP.W #$00E0
    BCS ?ohi
    XBA
    SEP #$20
    LDA.B DP_Temp16
    REP #$20
    STA.W OAMLow,X
    LDA.W <palat>+2,Y
    ORA.B DP_Temp1C
    STA.W OAMLow+2,X
if <iso>
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp18
    LDA.B (DP_Temp18)
    ORA.L MapOfOAMIndex_sizeBit,X
    BIT.B DP_Temp16
    BPL ?oikealla
    ORA.L MapOfOAMIndex_highXPosBit,X
  ?oikealla:
    STA.B (DP_Temp18)
else
    BIT.B DP_Temp16
    BPL ?oikealla
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp18
    LDA.B (DP_Temp18)
    ORA.L MapOfOAMIndex_highXPosBit,X
    STA.B (DP_Temp18)
  ?oikealla:
endif
    INX #4
  ?ohi:
    DEY #4
endmacro

; $12, $14 = haamun vasen yläkulma kuvassa, $1C = paletti ja etusija. Haamu voi olla osittain tai kokonaan kuvan ulkopuolella.
; Kokonaan näkyvä piirretään nopeammin: palojen tutkiminen yksitellen hidastaisi peliä.
V2_PH_PiirraSpriteina:
    LDA.B DP_Temp14
    CMP.W #$00E0
    BCS .eiNakyisi
    LDX.W OAMStack
    CPX.W #$0200-(V2_PH_Palat_loppu-V2_PH_Palat)+1
    BCS .paluu
    PHB
    PHK
    PLB
    CMP.W #$00E0-!PH_Korkeus+1
    BCS .osittain
    LDA.B DP_Temp12
    CMP.W #$0100-!PH_Leveys+1
    BCS +
    JMP .kokonaan
+   CMP.W #$0100
    BCC .osittain
    CMP.W #$10000-!PH_Leveys+1
    BCS .osittain
    PLB
  .paluu:
    RTL
  .eiNakyisi:                           ; lattian alla, tai yläreuna on HUDinkin yläpuolella
    BPL .paluu
    LDX.W OAMStack
    CPX.W #$0200-(V2_PH_Palat_loppu-V2_PH_Palat)+1
    BCS .paluu
    PHB
    PHK
    PLB
  .osittain:
    LDY.W #V2_PH_Palat_pienet-V2_PH_Palat-4
  .iso:
    %PH_Pala(V2_PH_Palat, 1)
    BMI +
    JMP .iso
+   LDY.W #V2_PH_Palat_loppu-V2_PH_Palat_pienet-4
  .pieni:
    %PH_Pala(V2_PH_Palat_pienet, 0)
    BMI .valmis
    JMP .pieni

  .kokonaan:
    LDA.B DP_Temp14
    XBA
    ORA.B DP_Temp12
    STA.B DP_Temp12                     ; Y ylätavussa, X alatavussa
    LDY.W #V2_PH_Palat_pienet-V2_PH_Palat-4
-   LDA.W V2_PH_Palat,Y
    CLC
    ADC.B DP_Temp12
    STA.W OAMLow,X
    LDA.W V2_PH_Palat+2,Y
    ORA.B DP_Temp1C
    STA.W OAMLow+2,X
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp18
    LDA.B (DP_Temp18)
    ORA.L MapOfOAMIndex_sizeBit,X
    STA.B (DP_Temp18)
    INX #4
    DEY #4
    BPL -
    LDY.W #V2_PH_Palat_loppu-V2_PH_Palat_pienet-4
-   LDA.W V2_PH_Palat_pienet,Y
    CLC
    ADC.B DP_Temp12
    STA.W OAMLow,X
    LDA.W V2_PH_Palat_pienet+2,Y
    ORA.B DP_Temp1C
    STA.W OAMLow+2,X
    INX #4
    DEY #4
    BPL -
  .valmis:
    STX.W OAMStack
    PLB
    RTL

; Haamun palat: paikka vasemmasta yläkulmasta (Y ylätavussa), laatta ja ominaisuudet. Oikea puoli on peilattu, silmä ei.
V2_PH_Palat:                            ; 16x16
    dw $0008, $2160, $0038, $6160, $0018, $2162, $0028, $6162, $1008, $2164, $1038, $6164
    dw $1018, $2166, $1028, $6166, $2008, $2168, $2038, $6168, $2018, $216A, $2028, $616A
    dw $3008, $216C, $3038, $616C, $3018, $216E, $3028, $616E, $4008, $2180, $4038, $6180
    dw $4018, $2182, $5008, $2184, $5038, $6184, $5018, $2186, $5028, $6186, $6008, $2188
    dw $6038, $6188, $6018, $218A, $6028, $618A
  .pienet:                              ; 8x8
    dw $4028, $219C, $4828, $219D, $4030, $6182, $4830, $6192, $1800, $218C, $2000, $218D
    dw $2800, $A18C, $1848, $618C, $2048, $618D, $2848, $E18C
  .loppu:
warnpc !ROM_V2_PH_89_Loppu+1
