; Vaikeutettu Phantoon. Alkuperäiset toiminnot säilyvät, ja tämä koodi reagoi niiden vaihtumiseen (V2_PH_Vaihtui).
; - Esittely käydään pimeässä ja hiljaisuudessa. Huone sammuu aina, kun pomo on piilossa.
; - Syöksyn jälkeen, ennen seuraavaa kierrosta, tulee kolme samannäköistä haamua kolmiona Samuksen ympärille: kaksi yläviistoon ja yksi
;   suoraan alle, lattian läpi. Kaikki näkyvät alusta asti. Ne kulkevat Samusta kohti ja satuttavat koskettaessa. Yksi on oikea. Osuma siihen siirtää kaikki
;   takaisin kauas, ja oikea arvotaan uudestaan. Ammukset menevät väärien läpi.
; - Raivossa liekkiaaltoja tulee koko ajan. Huone sammuu varoitukseksi ennen jokaista.

!PH_Kappale = 5
!PH_Aani_Spiraali = $0028               ; pomon omat äänet, kirjasto 3
!PH_Aani_Raivo = $0029
!PH_AaltoTilaa = !V2_PH_AaltoVaroitus+64  ; aalto on poissa 64 ruudussa
!PH_Kosketus = 40                       ; sama vahinko kuin pomolla
!PH_Laatat = EnemyBG2Tilemap+$400       ; pomon laatat pienennettäviksi. Peli käyttää taulukosta vain alun
!PH_LaattaAlku = $0130                  ; taustan laatat $130-$17F
!PH_TyhjaLaatta = $0180                 ; niiden perässä taulukossa: haamun 16x16-palojen läpinäkyvät kulmat
!PH_KaannettyLaatta = $0181             ; ja laatta $178 ylösalaisin
!PH_LaattoinaRuudussa = 10
!PH_LukuValmis = 5                      ; ruutuja haamuvaiheen alusta: laatat ovat muistissa
!PH_PienennysAlkaa = 6
!PH_KirjoitusAlkaa = !PH_PienennysAlkaa+28
!PH_Leveys = 80                         ; haamun kuva
!PH_Korkeus = 112
!PH_KuvaAlempana = 4                    ; pienennetyn kuvan keskipiste on laatoissa tämän verran alempana
!PH_Alhaalla = 2                        ; alhaalta tulevan haamun paikka taulukoissa. 0 on vasemmalla ja 4 oikealla
!PH_Siirto = 128                        ; haamu voi olla kuvan ulkopuolella, joten paikat ovat muistissa tämän verran suurempia
!PH_Ylin = 8                            ; ylempänä taustakerroksen haamu näkyisi myös kuvan alareunassa

; Haamuvaiheen tilat
!PH_Valmistelu = 2
!PH_Ilmestyy   = 4
!PH_Kulkee     = 6
!PH_Katoaa     = 8
!PH_Kuolee     = 10                     ; oikea kuoli ja himmenee: pienennetty kuva jää taustalle, kunnes se on musta

function ph_muistissa(laatta) = (!PH_Laatat&$FFFF)+((laatta-!PH_LaattaAlku)*32)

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
V2_PH_Nopeus     = !V2_PomonMuisti+$2C  ; 256 = pikseli ruudussa. Enimmäisnopeus
V2_PH_Vauhti     = !V2_PomonMuisti+$32  ; nykyinen vauhti samoin

; === Kytkennät ===============================================================
org EnemyHeaders_PhantoonBody+$12       ; initAI
    dw V2_PH_InitHyppy
org EnemyHeaders_PhantoonBody+$18       ; mainAI
    dw V2_PH_MainHyppy
org EnemyHeaders_PhantoonBody+$1C       ; hurtAI
    dw V2_PH_HurtHyppy
org EnemyHeaders_PhantoonBody+$20       ; aika on pysähdyksissä. Alkuperäisellä pomolla ei ole tätä
    dw V2_PH_AikaSeisHyppy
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
V2_PH_AikaSeisHyppy:
    JML V2_PH_AikaSeis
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

; Haamun osuma-alue: pomon oma alue 85-prosenttisena. Kuva piirretään itse, joten laattakartta on tyhjä.
org !ROM_V2_PH_Oma2_Alku
InstList_PH_Haamu:
    dw $0001, .kuva
    dw Instruction_Common_Sleep
  .kuva:
    dw $0001, $0000, $0000, .kartta, .alueet
  .kartta:
    dw $FFFE, $FFFF
  .alueet:
    dw $0005
    dw -28, -34, 27, 48, EnemyTouch_Phantoon, EnemyShot_Phantoon
    dw -8, 19, 7, 33, EnemyTouch_Phantoon, EnemyShot_Phantoon
    dw -20, 44, -14, 60, EnemyTouch_Phantoon, EnemyShot_Phantoon
    dw 13, 45, 19, 60, EnemyTouch_Phantoon, EnemyShot_Phantoon
    dw -10, 45, 9, 59, EnemyTouch_Phantoon, EnemyShot_Phantoon
warnpc !ROM_V2_PH_Oma2_Loppu+1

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
    BRA .jatka
  .kuollut:
    LDA.L V2_PH_Haamut
    BEQ .jatka
    LDA.W Phantoon_fadeCounter
    BNE .musta
    JSR V2_PH_TauonJalkeen
    PLB
    JSL MainAI_Phantoon                 ; himmenee
    JML V2_PH_TaustaPomoon
  .musta:
    JSR V2_PH_HaamutPois
  .jatka:
    PLB
  .aja:
    JML MainAI_Phantoon                 ; lataa itse X:n

; Ammus osui pomoon. Myös tavallinen säde, joka ei vahingoita, vie haamut takaisin: muuten ilman ohjuksia ei ehtisi etsiä oikeaa.
V2_PH_Ammuttiin:
    LDA.L BR_Vaikea
    BEQ .alkuperainen
    LDA.L V2_PH_Haamut
    BEQ .alkuperainen
    LDA.W #$0001
    STA.L V2_PH_Osuma
    JSL .alkuperainen
    LDA.W Enemy_health
    BNE .paluu
    LDA.W #!PH_Kuolee
    STA.L V2_PH_Haamut
    LDA.W #$7FFF                        ; mikään pala ei saa piirtyä tavallisen kokoisena
    STA.W Enemy_instTimer
    STA.W Enemy_instTimer+$40
    STA.W Enemy_instTimer+$80
    LDA.W Enemy_XPosition               ; kuvan ulkopuolella tai lattian alla kuoleva tuodaan näkyviin
    BMI .vasemmalla
    CMP.W #$0028
    BCS +
  .vasemmalla:
    LDA.W #$0028
+   CMP.W #$00D8
    BCC +
    LDA.W #$00D8
+   STA.W Enemy_XPosition
    LDA.W Enemy_YPosition
    CMP.W #!V2_PH_HaamuAlin
    BCC +
    LDA.W #!V2_PH_HaamuAlin
    STA.W Enemy_YPosition
+   JML V2_PH_TaustaPomoon
  .paluu:
    RTL
  .alkuperainen:
    PHB
    LDA.W Phantoon_function
    JML EnemyShot_Phantoon+$04

; Kuoleva haamu näkyy taustakerroksessa, vaikka se olisi ennen osumaa piirretty spriteinä.
V2_PH_TaustaPomoon:
    LDA.W Layer1XPosition
    SEC
    SBC.W Enemy_XPosition
    CLC
    ADC.W #$0028
    STA.B DP_BG2XScroll
    LDA.W Layer1YPosition
    SEC
    SBC.W Enemy_YPosition
    CLC
    ADC.W #$0028+!PH_KuvaAlempana
    STA.B DP_BG2YScroll
    RTL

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
; väreistä: laatat luetaan videomuistista pimeän aikana, pienennetään ja kirjoitetaan spritelaattoihin $160-$19F, jotka ovat tässä
; huoneessa vapaat, ja taustan tyhjiin laattoihin.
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
    JSR.W (V2_PH_HaamuTilat-2,X)
    LDA.L V2_PH_Haamut                  ; vaihe loppui: tavallinen kuva jää
    BEQ V2_PH_TauonJalkeen_paluu
    LDA.W #$7FFF                        ; lonkerot pysyvät paikallaan
    STA.W Enemy_instTimer+$80
    LDA.L EnemyBG2Tilemap+$208
    CMP.W #$3E70                        ; $3D67 pienennettynä
    BEQ V2_PH_TauonJalkeen
    JSL V2_PH_VartalonKartta
    LDX.W #V2_PH_HaamuTausta_loppu-V2_PH_HaamuTausta-4       ; silmä auki ja lonkerot samaan asentoon kuin spriteinä piirretyillä
-   LDA.W V2_PH_HaamuTausta+2,X
    LDY.W V2_PH_HaamuTausta,X
    PHX
    TYX
    STA.L EnemyBG2Tilemap,X
    PLX
    DEX #4
    BPL -
    LDY.W #$0000
    JSL V2_PH_VaihdaKartta
; Taukoruutu käyttää samaa videomuistia, eikä peli palauta pienennettyjä laattoja. Kuva on vielä musta.
V2_PH_TauonJalkeen:
    LDA.W GameState
    CMP.W #$0012
    BNE .paluu
    LDA.B DP_Brightness
    AND.W #$000F
    CMP.W #$0003
    BCS .paluu
    JSL V2_PH_KirjoitaTausta
  .paluu:
    RTS

V2_PH_HaamuTilat:
    dw V2_PH_H_Valmistelu, V2_PH_H_Ilmestyy, V2_PH_H_Kulkee, V2_PH_H_Katoaa
V2_PH_HaamuTausta:                      ; kohta taulukossa, laatta
    dw $0208,$3D67, $020A,$3D3F, $0248,$3D77, $024A,$3D4F
    dw $0304,$3D58, $0344,$3D68, $030E,$7D58, $034E,$7D68
  .loppu:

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
    SBC.W #!PH_LukuValmis
    BCC .paluu
    BNE +
    JSL V2_PH_KaannaLaatta
    RTS
+   DEC
    CMP.W #!PH_KirjoitusAlkaa-!PH_PienennysAlkaa
    BCS +
    JSL V2_PH_Pienenna
    RTS
+   SBC.W #!PH_KirjoitusAlkaa-!PH_PienennysAlkaa
    CMP.W #(V2_PH_Lahdelaatat_loppu-V2_PH_Lahdelaatat)/2/!PH_LaattoinaRuudussa
    BCC .kirjoita
    BNE .paluu
    JSL V2_PH_KirjoitaTausta
    RTS
  .kirjoita:
    STA.B DP_Temp12                     ; kymmenen laattaa kerralla
    ASL #2
    ADC.B DP_Temp12
    ASL #2
    TAY
    LDA.W #!PH_LaattoinaRuudussa
    STA.B DP_Temp12
    LDX.W VRAMWriteStack
  .laatta:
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
    LDA.W #!V2_PH_HaamuNopeus
-   STA.L V2_PH_Nopeus,X
    DEX
    DEX
    BPL -
    LDA.W #$0000
    STA.L V2_PH_Vauhti
    STA.L V2_PH_Vauhti+2
    STA.L V2_PH_Vauhti+4
    STZ.W Phantoon_fadeCompleteFlag
    STZ.W Phantoon_paletteChangeNumerator
    LDA.W #$0000
    STA.L V2_PH_Puoli
    STA.L V2_PH_Osui
    LDA.W LayerBlending_PhantoonSemiTransparencyFlag
    AND.W #$BFFF
    STA.W LayerBlending_PhantoonSemiTransparencyFlag
    LDA.W #InstList_PH_Haamu
    STA.W Enemy_instList
    LDA.W #$0001
    STA.W Enemy_instTimer
    LDA.W #!PH_Ilmestyy
    STA.L V2_PH_Haamut
    LDA.W #!PH_Aani_Spiraali
    JSL QueueSound_Lib3_Max6
    RTS

; Kolmio Samuksen ympärille. Alhaalta tuleva kurkistaa aina lattiasta ja seinän takaa tuleva reunasta (käyttäjän pyyntö 28.12.2026).
; Sivulta lähemmäs siirretty alkaa ylempää, joten se ei ole kosketusetäisyydellä, vaikka Samus hyppäisi.
V2_PH_Kolmio:
    LDA.W SamusYPosition
    SEC
    SBC.W #!V2_PH_KolmioYlhaalla+!PH_Ylin
    BPL +
    LDA.W #$0000
+   STA.B DP_Temp14                     ; tilaa ylhäällä. Jos se loppuu, haamu jää enemmän kuvan ulkopuolelle
    LDX.W #$0004
  .haamu:
    LDA.W .x,X
    CLC
    ADC.W SamusXPosition
    STA.B DP_Temp12
    CMP.W #!PH_Siirto+!V2_PH_KolmioReuna
    BCS +
    LDA.W #!PH_Siirto+!V2_PH_KolmioReuna
+   CMP.W #!PH_Siirto+256-!V2_PH_KolmioReuna
    BCC +
    LDA.W #!PH_Siirto+256-!V2_PH_KolmioReuna
+   SEC
    SBC.B DP_Temp12
    PHP
    JSR V2_Itseisarvo
    LSR
    CMP.B DP_Temp14
    BCC +
    LDA.B DP_Temp14
+   STA.B DP_Temp16                     ; nousu on puolet sivusiirrosta
    ASL
    PLP
    JSR V2_Itseisarvo
    CLC
    ADC.B DP_Temp12
    ASL #7
    STA.L V2_PH_X,X
    LDA.B DP_Temp14
    SEC
    SBC.B DP_Temp16
    CLC
    ADC.W #!PH_Siirto+!PH_Ylin
    CPX.W #!PH_Alhaalla
    BNE +
    LDA.W #!PH_Siirto+!V2_PH_KolmioLattiassa
+   ASL #7
    STA.L V2_PH_Y,X
    DEX
    DEX
    BPL .haamu
    RTS
  .x:
    dw !PH_Siirto-!V2_PH_KolmioSivulla, !PH_Siirto, !PH_Siirto+!V2_PH_KolmioSivulla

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
    LDA.W #!V2_PH_HaamuAika
    STA.L V2_PH_Ajastin
    LDA.W #!PH_Kulkee
    STA.L V2_PH_Haamut
  .paluu:
    RTS

V2_PH_H_Kulkee:
    LDA.L V2_PH_Osuma
    BEQ +
    LDA.W #$0001
    STA.L V2_PH_Osui
    JMP .katoaa
+   LDA.L V2_PH_Ajastin
    CMP.W #$0009
    BCC +
    DEC
    STA.L V2_PH_Ajastin
+   LDX.W #$0004
  .haamu:
    JSR V2_PH_Suunta
    JSR V2_PH_Koskeeko
    BCC +
    JMP .katoaa
+   LDA.W NMI_FrameCounter              ; jokaisen vauhti lasketaan joka neljännellä ruudulla
    AND.W #$0003
    ASL
    STA.B DP_Temp16
    CPX.B DP_Temp16
    BNE +
    JSL V2_PH_LaskeVauhti
+   LDA.L V2_PH_Vauhti,X
    CMP.L V2_PH_Nopeus,X
    BCC +
    LDA.L V2_PH_Nopeus,X
+   LSR
    STA.B DP_Temp18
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
    BMI +
    JMP .haamu
+   JMP V2_PH_Piirra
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
    LDY.W #$0001
    JSL V2_PH_VaihdaKartta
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

; $12, $14 = matka Samukseen. Palauttaa C = 1, jos jokin haamu osui Samukseen. Alue on 85 % pomon omasta. X säilyy.
V2_PH_Koskeeko:
    LDA.W SamusInvincibilityTimer
    BEQ +
    CMP.W #$005E                        ; oikea haamu ehti jo osua: pelin oma törmäys
    BCS .osui
    CLC
    RTS
+   LDY.W #$003C                        ; lonkerot ulottuvat vartaloa alemmas mutta ovat kapeammat
    LDA.B DP_Temp12
    JSR V2_Itseisarvo
    SEC
    SBC.W SamusXRadius
    BMI +
    CMP.W #$0014
    BCC +
    LDY.W #$0030
    CMP.W #$001B
    BCS .ei
+   LDA.B DP_Temp14
    BPL +
    EOR.W #$FFFF
    INC
    LDY.W #$0022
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
    ADC.W #$0028+!PH_KuvaAlempana
    STA.B DP_BG2YScroll

V2_PH_PiirraSpritet:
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
    SBC.W #$0029+!PH_KuvaAlempana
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

; Varatankki täyttyy, crystal flash on kesken tai X-Ray on käytössä: pomon oma rutiini ei kulje, mutta haamujen spritet on piirrettävä
; joka ruudulla. Taustahaamu pysyy paikallaan itsestään, eikä taustakerrokseen kosketa: X-Ray käyttää sitä itse.
V2_PH_AikaSeis:
    LDA.L BR_Vaikea
    BEQ .paluu
    LDA.L V2_PH_Haamut
    CMP.W #!PH_Ilmestyy
    BCC .paluu
    CMP.W #!PH_Katoaa
    BCC .piirra
    BNE .paluu
    LDA.L V2_PH_Ajastin
    CMP.W #!V2_PH_HaamuKatoaa-!V2_PH_HaamuValahdys+1
    BCC .paluu
  .piirra:
    PHB
    PHK
    PLB
    JSR V2_PH_PiirraSpritet
    PLB
  .paluu:
    RTL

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
    dw $0169, $016A, $013F, $014F, !PH_TyhjaLaatta, !PH_TyhjaLaatta, !PH_TyhjaLaatta, !PH_TyhjaLaatta
    dw !PH_TyhjaLaatta, !PH_TyhjaLaatta, !PH_TyhjaLaatta, !PH_TyhjaLaatta      ; pituus on jaollinen kymmenellä
  .loppu:
V2_PH_Kohdelaatat:
    dw $0170, $0171, $0162, $0163, $0172, $0173, $0164, $0165, $0174, $0175, $0166, $0167
    dw $0176, $0177, $0168, $0169, $0178, $0179, $016A, $016B, $017A, $017B, $016C, $016D
    dw $017C, $017D, $016E, $016F, $017E, $017F, $0180, $0181, $0190, $0191, $0182, $0183
    dw $0192, $0193, $0185, $0195, $0186, $0187, $0196, $0197, $0189, $0199, $018A, $018B
    dw $019A, $019B, $019C, $019D, $0184, $0188, $0194, $0198
    dw $0160, $0161, $018C, $018D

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
    CMP.W #!PH_Kuolee
    BEQ .vari
    TXA
+   AND.W #$001F
    STA.L V2_PH_Puoli
    BNE .tehty
    INC.W Phantoon_paletteChangeNumerator
    BRA .tehty

; Haamun X vauhti (256 = pikseli ruudussa). Matka kosketukseen jaetaan jäljellä olevalla ajalla, joten kaikki koskettavat yhtä
; aikaa, vaikka toinen aloittaa lähempää. $12, $14 = matka Samukseen. X, $12 ja $14 säilyvät.
V2_PH_LaskeVauhti:
    LDY.W #$0000                        ; 1 = sivusuunta ratkaisee
    LDA.B DP_Temp14
    BMI .alhaalta
    SEC
    SBC.W #$003C
    BRA +
  .alhaalta:
    EOR.W #$FFFF
    SEC
    SBC.W #$0022-1
+   SEC
    SBC.W SamusYRadius
    BPL +
    LDA.W #$0000
+   STA.B DP_Temp18
    LDA.B DP_Temp12
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W SamusXRadius
    SEC
    SBC.W #$001B
    BMI +
    CMP.B DP_Temp18
    BCC +
    INY
    STA.B DP_Temp18
+   LDA.B DP_Temp18
    BNE +
    INC
+   CMP.W #$0100
    BCC +
    LDA.W #$00FF
+   XBA
    STA.W $4204
    SEP #$20
    LDA.L V2_PH_Ajastin
    STA.W $4206
    REP #$20
    PHA                                 ; jakolasku kestää 16 kellojaksoa
    PLA
    PHA
    PLA
    LDA.W $4214                         ; pikselit * 256 / ruudut
    CPY.W #$0000
    BEQ +
    ASL                                 ; matka on vino, joten se on pidempi
+   STA.L V2_PH_Vauhti,X
    RTL

warnpc !ROM_V2_PH_86_Loppu+1

org !ROM_V2_PH_AD_Alku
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

; Tavuihin mahtuva pala kuvaan. A = paikka, X = kohta OAMissa.
macro PH_PalaKuvaan(palat)
    STA.W OAMLow,X
    LDA.W <palat>+2,Y
    ORA.B DP_Temp1C
    STA.W OAMLow+2,X
    INX #4
endmacro

; Pystysuunnassa kokonaan näkyvän haamun palat. Ne ovat järjestyksessä vasemmalta oikealle, ja ne piirretään oikealta alkaen.
; $12 = paikka (Y ylätavussa), $16 = vasen reuna.
macro PH_Sivuttain(palat, loppu, iso)
    LDY.W #<loppu>-<palat>-4
?oikealta:                              ; kuvan oikean reunan takana olevat ohi
    LDA.W <palat>,Y
    AND.W #$00FF
    CLC
    ADC.B DP_Temp16
    BMI ?vasen
    CMP.W #$0100
    BCC ?piirra
    DEY #4
    BPL ?oikealta
    BRA ?valmis
?seuraava:
    LDA.W <palat>,Y                     ; vasemman reunan yli menevästä haamusta tutkitaan jokainen pala
    AND.W #$00FF
    CLC
    ADC.B DP_Temp16
    BMI ?vasen
?piirra:
    LDA.W <palat>,Y
    CLC
    ADC.B DP_Temp12
    %PH_PalaKuvaan(<palat>)
    DEY #4
    BMI ?valmis
    BIT.B DP_Temp16
    BMI ?seuraava
?nopea:                                 ; loput ovat varmasti kuvassa
    LDA.W <palat>,Y
    CLC
    ADC.B DP_Temp12
    %PH_PalaKuvaan(<palat>)
    DEY #4
    BPL ?nopea
    BRA ?valmis
?vasen:
    CMP.W #$FFF9-(8*<iso>)
    BCC ?valmis                         ; loput ovat vielä vasemmammalla
    LDA.W <palat>,Y
    CLC
    ADC.B DP_Temp12
    CLC
    ADC.W #$0100                        ; negatiivinen X lainasi Y:ltä
    %PH_PalaKuvaan(<palat>)
    LDA.L MapOfOAMIndexToHighOAM_address-4,X
    STA.B DP_Temp18
    LDA.B (DP_Temp18)
    ORA.L MapOfOAMIndex_highXPosBit-4,X
    STA.B (DP_Temp18)
    DEY #4
    BPL ?seuraava
?valmis:
endmacro

; $12, $14 = haamun vasen yläkulma kuvassa, $1C = paletti ja etusija. Haamu voi olla osittain tai kokonaan kuvan ulkopuolella.
; Reunan yli menevälle on omat nopeat reittinsä: palojen tutkiminen yksitellen hidastaisi peliä.
V2_PH_PiirraSpriteina:
    LDX.W OAMStack
    CPX.W #$0200-(V2_PH_Palat_loppu-V2_PH_Palat)+1
    BCS .paluu
    LDA.B DP_Temp14
    BMI .ylhaalla
    CMP.W #$00E0
    BCS .paluu
    LDA.B DP_Temp12
    CMP.W #$0100
    BCC .kuvassa
    CMP.W #$10000-!PH_Leveys+1
    BCC .paluu
    BRA .kuvassa
  .ylhaalla:
    PHB
    PHK
    PLB
    JMP .osittain
  .paluu:
    RTL
  .kuvassa:
    PHB
    PHK
    PLB
    STA.B DP_Temp16
    LDA.B DP_Temp14
    CMP.W #$00E0-!PH_Korkeus+1
    BCC +
    JMP .alareunassa
+   XBA
    CLC
    ADC.B DP_Temp12
    STA.B DP_Temp12
    STX.B DP_Temp20
    %PH_Sivuttain(V2_PH_Palat, V2_PH_Palat_pienet, 1)
    JSR V2_PH_IsotPalat
    %PH_Sivuttain(V2_PH_Palat_pienet, V2_PH_Palat_loppu, 0)
    JMP .valmis

  .alareunassa:                         ; palat ylhäältä alas, kunnes kuva loppuu
    LDA.B DP_Temp12
    CMP.W #$0100-!PH_Leveys+1
    BCC +
    JMP .osittain
+   LDA.W #$00E0
    SEC
    SBC.B DP_Temp14
    XBA
    STA.B DP_Temp1E
    LDA.B DP_Temp14
    XBA
    ORA.B DP_Temp12
    STA.B DP_Temp12
    STX.B DP_Temp20
    LDY.W #$0000
-   LDA.W V2_PH_PalatAlas,Y
    CMP.B DP_Temp1E
    BCS +
    ADC.B DP_Temp12
    %PH_PalaKuvaan(V2_PH_PalatAlas)
    INY #4
    CPY.W #V2_PH_PalatAlas_pienet-V2_PH_PalatAlas
    BCC -
+   JSR V2_PH_IsotPalat
    LDY.W #$0000
-   LDA.W V2_PH_PalatAlas_pienet,Y
    CMP.B DP_Temp1E
    BCS +
    ADC.B DP_Temp12
    %PH_PalaKuvaan(V2_PH_PalatAlas_pienet)
    INY #4
    CPY.W #V2_PH_PalatAlas_loppu-V2_PH_PalatAlas_pienet
    BCC -
+   JMP .valmis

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

  .valmis:
    STX.W OAMStack
    PLB
    RTL

; Spritet kohdasta $20 kohtaan X 16x16-kokoisiksi, kahdeksan kerrallaan. X säilyy.
V2_PH_IsotPalat:
    PHX
    TXA
    LSR #4
    AND.W #$FFFE
    STA.B DP_Temp22
    TXA
    AND.W #$001C
    LSR
    TAX
    LDA.L .loppuun,X
    STA.B DP_Temp24
    LDA.B DP_Temp20
    AND.W #$001C
    LSR
    TAX
    LDA.L .alkaen,X
    STA.B DP_Temp1E
    LDA.B DP_Temp20
    LSR #4
    AND.W #$FFFE
    TAX
    LDA.B DP_Temp1E
-   CPX.B DP_Temp22
    BEQ +
    ORA.W OAMHigh,X
    STA.W OAMHigh,X
    INX
    INX
    LDA.W #$AAAA
    BRA -
+   AND.B DP_Temp24
    BEQ +
    ORA.W OAMHigh,X
    STA.W OAMHigh,X
+   PLX
    RTS
  .alkaen:
    dw $AAAA, $AAA8, $AAA0, $AA80, $AA00, $A800, $A000, $8000
  .loppuun:
    dw $0000, $0002, $000A, $002A, $00AA, $02AA, $0AAA, $2AAA

; Haamun palat: paikka vasemmasta yläkulmasta (Y ylätavussa), laatta ja ominaisuudet. Oikea puoli on peilattu, silmä ei.
V2_PH_Palat:                            ; 16x16, vasemmalta oikealle
    dw $0008, $2160, $1008, $2164, $2008, $2168, $3008, $216C, $4008, $2180, $5008, $2184, $6008, $2188, $0018, $2162
    dw $1018, $2166, $2018, $216A, $3018, $216E, $4018, $2182, $5018, $2186, $6018, $218A, $0028, $6162, $1028, $6166
    dw $2028, $616A, $3028, $616E, $5028, $6186, $6028, $618A, $0038, $6160, $1038, $6164, $2038, $6168, $3038, $616C
    dw $4038, $6180, $5038, $6184, $6038, $6188
  .pienet:                              ; 8x8
    dw $4028, $219C, $4828, $219D, $4030, $6182, $4830, $6192
  .loppu:
V2_PH_PalatAlas:                        ; samat ylhäältä alas
    dw $0008, $2160, $0018, $2162, $0028, $6162, $0038, $6160, $1008, $2164, $1018, $2166, $1028, $6166, $1038, $6164
    dw $2008, $2168, $2018, $216A, $2028, $616A, $2038, $6168, $3008, $216C, $3018, $216E, $3028, $616E, $3038, $616C
    dw $4008, $2180, $4018, $2182, $4038, $6180, $5008, $2184, $5018, $2186, $5028, $6186, $5038, $6184, $6008, $2188
    dw $6018, $218A, $6028, $618A, $6038, $6188
  .pienet:                              ; 8x8
    dw $4028, $219C, $4030, $6182, $4828, $219D, $4830, $6192
  .loppu:

; Pomon korvien alareunassa on sama laatta kuin yläreunassa mutta ylösalaisin.
V2_PH_KaannaLaatta:
    LDX.W #$000E
    LDY.W #$0000
-   LDA.L !PH_Laatat+(($0178-!PH_LaattaAlku)*32),X
    PHA
    LDA.L !PH_Laatat+(($0178-!PH_LaattaAlku)*32)+$10,X
    PHX
    TYX
    STA.L !PH_Laatat+((!PH_KaannettyLaatta-!PH_LaattaAlku)*32)+$10,X
    PLX
    PLA
    PHX
    TYX
    STA.L !PH_Laatat+((!PH_KaannettyLaatta-!PH_LaattaAlku)*32),X
    PLX
    INY
    INY
    DEX
    DEX
    BPL -
    RTL

; Pienennetyt laatat taustaan. Laatat $178 ja $179 ovat pienennettyinä tyhjiä.
V2_PH_KirjoitaTausta:
    PHB
    PHK
    PLB
    LDX.W #$003E
    LDA.W #$0000
-   STA.L !PH_Laatat+(($0178-!PH_LaattaAlku)*32),X
    DEX
    DEX
    BPL -
    LDX.W VRAMWriteStack
    LDY.W #.loppu-.osat-6
-   LDA.W .osat,Y
    STA.B VRAMWrite_src,X
    LDA.W #!PH_Laatat>>16
    STA.B VRAMWrite_src+2,X
    LDA.W .osat+2,Y
    STA.B VRAMWrite_size,X
    LDA.W .osat+4,Y
    STA.B VRAMWrite_dest,X
    TXA
    CLC
    ADC.W #$0007
    TAX
    TYA
    SEC
    SBC.W #$0006
    TAY
    BPL -
    STX.W VRAMWriteStack
    PLB
    RTL
  .osat:                                ; muistissa, tavuja, videomuistissa
    dw ph_muistissa($0132), 14*32, $2400, ph_muistissa($0140), 16*32, $24E0, ph_muistissa($0150), 11*32, $25E0
    dw ph_muistissa($0160), 11*32, $2690, ph_muistissa($0170), 10*32, $2740
  .loppu:

; Koko vartalo pomon omasta kuvasta: silmä on voinut jäädä kiinni.
V2_PH_VartalonKartta:
    PHB
    PEA.W $A7A7
    PLB
    PLB
    LDY.W #ExtendedTilemap_Phantoon_Body+$02
  .rivi:                                ; kohta muistissa, laattojen määrä ja laatat
    LDA.W $0000,Y
    CMP.W #$FFFF
    BEQ .valmis
    TAX
    LDA.W $0002,Y
    INY #4
-   PHA
    LDA.W $0000,Y
    STA.L $7E0000,X
    INX
    INX
    INY
    INY
    PLA
    DEC
    BNE -
    BRA .rivi
  .valmis:
    PLB
    RTL

; Y = 0: laattakartta pienennettyihin laattoihin, 1: takaisin
V2_PH_VaihdaKartta:
    LDX.W #(13*64)+18
  .laatta:
    LDA.L EnemyBG2Tilemap,X
    AND.W #$03FF
    CPY.W #$0000
    BNE .takaisin
    CMP.W #$0132
    BCC .seuraava
    CMP.W #$017A
    BCS .seuraava
    CMP.W #$0170
    BCC +
    LDA.W #$0104
    BRA .siirra
+   CMP.W #$0160
    LDA.W #$010E
    BCC .siirra
    LDA.W #$0109
    BRA .siirra
  .takaisin:
    CMP.W #$0240
    BCC .seuraava
    CMP.W #$027E
    BCS .seuraava
    CMP.W #$0274
    BCC +
    LDA.W #-$0104
    BRA .siirra
+   CMP.W #$0269
    LDA.W #-$010E
    BCC .siirra
    LDA.W #-$0109
  .siirra:
    CLC
    ADC.L EnemyBG2Tilemap,X
    STA.L EnemyBG2Tilemap,X
  .seuraava:
    DEX
    DEX
    BMI .valmis
    TXA
    AND.W #$003F
    CMP.W #$003E
    BNE .laatta
    TXA
    SEC
    SBC.W #64-20
    TAX
    BRA .laatta
  .valmis:
    INC.W RequestEnemyBG2TilemapTransferFlag
    RTL
warnpc !ROM_V2_PH_AD_Loppu+1

org !ROM_V2_PH_89_Alku
; --- Haamujen pienennys ----------------------------------------------------------
; Haamut ovat 85 % pomon koosta (käyttäjän pyyntö 28.12.2026). Kuva lasketaan pelin aikana pomon omista laatoista jättämällä pois
; joka seitsemäs pikselirivi ja -sarake, joten sitä ei ole patchissa. Pois jäävät rivit on valittu niin, että silmä ja ääriviiva
; säilyvät. Kuva kutistuu kohti keskiviivaa, joten se mahtuu samoihin laattoihin ja oikea puoli on yhä vasemman peilikuva. Se on
; neljä pikseliä tavallista alempana, jotta silmän epäsymmetriset laatat $13F ja $14F riittävät.
; Tulos tulee muistissa alkuperäisten päälle. Taustassa se menee laattoihin $240-$27D, jotka ovat tyhjiä, joten pomon omat laatat
; pysyvät ennallaan ja koko vaihtuu laattakarttaa muuttamalla.
; Seuraavat pikselit mukaan tulokseen, oikealta ja vasemmalta alkaen. Pelkkä LSR tai ASL jättää pikselin pois.
macro PH_Mukaan(maara)
    !PH_n = 0
    while !PH_n < <maara>
        LSR A
        ROR.B DP_Temp28
        !PH_n #= !PH_n+1
    endif
endmacro
macro PH_Vasemmalta(maara)
    !PH_n = 0
    while !PH_n < <maara>
        ASL A
        ROL.B DP_Temp28
        !PH_n #= !PH_n+1
    endif
endmacro
macro PH_Talteen(kohde)
    TAX
    LDA.B DP_Temp28
    STA.B (<kohde>),Y
    TXA
endmacro

; A = vaihe 0-27: neljä pikseliriviä. Alaosa lasketaan ylhäältä alas ja yläosa alhaalta ylös, jotta lähde ei ehdi muuttua.
V2_PH_Pienenna:
    PHB
    PEA.W $7E7E
    PLB
    PLB
    ASL #2
    STA.B DP_Temp2C
  .rivi:
    LDA.B DP_Temp2C
    CMP.W #48
    BCS .ylaosa
    ADC.W #64
    BRA +
  .ylaosa:
    EOR.W #$FFFF
    SEC
    ADC.W #111
+   STA.B DP_Temp2E                     ; rivi, jolle tulos tulee
    AND.W #$0007
    ASL
    STA.B DP_Temp2A
    LDA.B DP_Temp2E
    AND.W #$0078
    STA.B DP_Temp28
    LSR
    ADC.B DP_Temp28
    TAX
    LDA.L V2_PH_Osoitteet+2,X
    ADC.B DP_Temp2A
    STA.B DP_Temp1E
    LDA.L V2_PH_Osoitteet+4,X
    ADC.B DP_Temp2A
    STA.B DP_Temp20
    LDA.L V2_PH_Osoitteet+6,X
    ADC.B DP_Temp2A
    STA.B DP_Temp22
    LDA.L V2_PH_Osoitteet+8,X
    ADC.B DP_Temp2A
    STA.B DP_Temp24
    LDA.L V2_PH_Osoitteet+10,X
    ADC.B DP_Temp2A
    STA.B DP_Temp26
    LDX.B DP_Temp2E
    LDA.L V2_PH_Rivit,X
    AND.W #$00FF
    CMP.W #$00FF
    BNE .kuvaa
    LDA.W #$0000
    LDY.W #$0010
-   STA.B (DP_Temp1E),Y
    STA.B (DP_Temp20),Y
    STA.B (DP_Temp22),Y
    STA.B (DP_Temp24),Y
    TYA
    BEQ .seuraava
    LDA.W #$0000
    TAY
    BRA -
  .kuvaa:
    PHA
    AND.W #$0007
    ASL
    STA.B DP_Temp2A
    LDA.B $01,S
    AND.W #$0078
    STA.B DP_Temp28
    LSR
    ADC.B DP_Temp28
    TAX
    LDA.L V2_PH_Osoitteet,X
    ADC.B DP_Temp2A
    STA.B DP_Temp12
    LDA.L V2_PH_Osoitteet+2,X
    ADC.B DP_Temp2A
    STA.B DP_Temp14
    LDA.L V2_PH_Osoitteet+4,X
    ADC.B DP_Temp2A
    STA.B DP_Temp16
    LDA.L V2_PH_Osoitteet+6,X
    ADC.B DP_Temp2A
    STA.B DP_Temp18
    LDA.L V2_PH_Osoitteet+8,X
    ADC.B DP_Temp2A
    STA.B DP_Temp1A
    LDA.L V2_PH_Osoitteet+10,X
    ADC.B DP_Temp2A
    STA.B DP_Temp1C
    PLA
    LDX.W #$0000                        ; oikean puolen silmälaatta: 0 = ei ole, 1 = lasketaan, 2 = on vasemman peilikuva
    CMP.W #80
    LDA.B DP_Temp2E
    AND.W #$FFF0
    EOR.W #64
    BNE +
    LDX.W #$0001
    BCC +
    INX
+   STX.B DP_Temp2A
    LDY.W #$0000
    JSR V2_PH_PienennaTaso
    INY
    JSR V2_PH_PienennaTaso
    LDY.W #$0010
    JSR V2_PH_PienennaTaso
    INY
    JSR V2_PH_PienennaTaso
  .seuraava:
    INC.B DP_Temp2C
    LDA.B DP_Temp2C
    AND.W #$0003
    BEQ +
    JMP .rivi
+   PLB
    RTL

; Y = bittitaso rivin alusta. 40 pikselistä jää 34, ja vasemmanpuoleisimmat kaksi ovat aina tyhjiä. Pois jäävät sarakkeet 8, 15, 24, 28
; ja 35.
V2_PH_PienennaTaso:
    SEP #$20
    LDA.B DP_Temp2A
    DEC
    BNE +
    LDA.B (DP_Temp1C),Y                 ; pikselit 40-48 ilman 44:ää. 48 on 31:n peilikuva
    %PH_Vasemmalta(4)
    ASL
    %PH_Vasemmalta(3)
    LDA.B (DP_Temp18),Y
    LSR
    ROL.B DP_Temp28
    LDA.B DP_Temp28
    STA.B (DP_Temp26),Y
+   LDA.B (DP_Temp1A),Y
    %PH_Mukaan(4)
    LSR
    %PH_Mukaan(3)
    LDA.B (DP_Temp18),Y
    %PH_Mukaan(1)
    %PH_Talteen(DP_Temp24)
    %PH_Mukaan(2)
    LSR
    %PH_Mukaan(3)
    LDA.B (DP_Temp16),Y
    %PH_Mukaan(3)
    %PH_Talteen(DP_Temp22)
    %PH_Mukaan(5)
    LDA.B (DP_Temp14),Y
    LSR
    %PH_Mukaan(3)
    %PH_Talteen(DP_Temp20)
    %PH_Mukaan(3)
    LDA.B (DP_Temp12),Y
    %PH_Mukaan(5)
    LDA.B DP_Temp28
    STA.B (DP_Temp1E),Y
    LDA.B DP_Temp2A
    CMP.B #$02
    BNE +
    LDX.W #$0008
    LDA.B (DP_Temp24),Y
-   LSR A
    ROL.B DP_Temp28
    DEX
    BNE -
    LDA.B DP_Temp28
    STA.B (DP_Temp26),Y
+   REP #$20
    RTS

; Laatat pikseliriveittäin: 14 riviä, sarakkeet 0-5
V2_PH_Osoitteet:
    dw ph_muistissa($0180), ph_muistissa($0180), ph_muistissa($0180), ph_muistissa($0132), ph_muistissa($0133), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0140), ph_muistissa($0141), ph_muistissa($0142), ph_muistissa($0143), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0150), ph_muistissa($0151), ph_muistissa($0152), ph_muistissa($0153), ph_muistissa($0180)
    dw ph_muistissa($0178), ph_muistissa($0160), ph_muistissa($0161), ph_muistissa($0162), ph_muistissa($0163), ph_muistissa($0180)
    dw ph_muistissa($0179), ph_muistissa($0170), ph_muistissa($0171), ph_muistissa($0172), ph_muistissa($0173), ph_muistissa($0180)
    dw ph_muistissa($0181), ph_muistissa($0134), ph_muistissa($0135), ph_muistissa($0136), ph_muistissa($0137), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0144), ph_muistissa($0145), ph_muistissa($0146), ph_muistissa($0147), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0154), ph_muistissa($0155), ph_muistissa($0156), ph_muistissa($0157), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0164), ph_muistissa($0165), ph_muistissa($0166), ph_muistissa($0167), ph_muistissa($013F)
    dw ph_muistissa($0180), ph_muistissa($0174), ph_muistissa($0175), ph_muistissa($0176), ph_muistissa($0177), ph_muistissa($014F)
    dw ph_muistissa($0180), ph_muistissa($0180), ph_muistissa($0138), ph_muistissa($0139), ph_muistissa($013A), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0180), ph_muistissa($0148), ph_muistissa($0149), ph_muistissa($014A), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0180), ph_muistissa($0158), ph_muistissa($0159), ph_muistissa($015A), ph_muistissa($0180)
    dw ph_muistissa($0180), ph_muistissa($0180), ph_muistissa($0168), ph_muistissa($0169), ph_muistissa($016A), ph_muistissa($0180)
V2_PH_Rivit:                            ; miltä alkuperäiseltä riviltä kukin rivi tulee, $FF = tyhjä
    db $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $00, $02, $03, $04, $05, $06
    db $07, $08, $09, $0B, $0C, $0D, $0E, $0F, $11, $12, $13, $14, $15, $16, $17, $19
    db $1A, $1B, $1D, $1E, $1F, $20, $21, $22, $24, $25, $26, $27, $28, $2A, $2B, $2C
    db $2D, $2E, $2F, $31, $32, $33, $34, $35, $36, $38, $39, $3A, $3B, $3C, $3D, $3E
    db $40, $41, $42, $44, $45, $46, $47, $48, $49, $4B, $4C, $4D, $4E, $4F, $50, $51
    db $52, $53, $55, $56, $57, $58, $59, $5B, $5C, $5D, $5E, $60, $61, $62, $63, $64
    db $65, $66, $68, $69, $6A, $6B, $6C, $6D, $6F, $FF, $FF, $FF, $FF, $FF, $FF, $FF
warnpc !ROM_V2_PH_89_Loppu+1
