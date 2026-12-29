; Devmode: piilotettu lista, josta voi kokeilla jokaista pomoa erikseen. Avataan asetusvalikossa: L ja R pohjassa, sitten X.
;
; Listalta alkaa boss rush, jossa on vain yksi taistelu: varusteet kuten oikealla kierroksella siinä kohdassa, mikään kyky ei puutu.
; Voitto, kuolema ja tauolla painettu Select palaavat listaan. Dev_Tila on 1 vain taistelun ajan, ja jokainen koukku tarkistaa
; sen. Asetusvalikon avaaminen nollaa sen, eikä taistelun jälkeen pääse listalta muualle kuin pelin käynnistykseen. Siksi mikään
; ei voi jäädä päälle tavalliseen peliin tai kierrokseen. Harjoittelusta palataan asetusvalikkoon: tg/paluu.asm.

; Listan kohdat (Dev_Kohta): 0-4 pomot vasemmassa ja 5-9 oikeassa palstassa, 10 vaikeus, 11-14 muut kytkimet,
; 15 Varjo-Samus vasemman palstan alimpana ja 16 Training Groundsin lopputasot oikean palstan alimpana.
!Dev_Palsta      = 5
!Dev_EkaKytkin   = 10
!Dev_VikaKytkin  = 14
!Dev_Varjo       = 15
!Dev_TGLoput     = 16
!Dev_VarjonRivi  = 14           ; laattarivejä
!Dev_KytkinRivi  = 16

!Dev_VoitonViive = 150          ; ruutuja voitosta kuvan pimenemiseen
!Dev_OviX        = $0027        ; tähän Samus päätyy vasemman reunan ovesta
!Dev_Crocomire   = 3            ; BR_Pomo
!Dev_GoldenTorizo = 7
!Dev_MotherBrain = 9
!Dev_MotherBraininMusiikki = $0024 ; sama kuin kierroksella: Ridleyn musiikki jää ladatuksi
!Dev_MBLasi      = $0024        ; tapahtumat 2 ja 5: Mother Brainin lasi on rikki ja zebetiitit tuhottu
!Dev_CrocoRaivoX = $0580        ; Crocomiren paikka raivovaiheesta aloitettaessa. Taistelu alkaa muuten paikasta $0480
!Dev_CrocoSilta  = $0640        ; tässä silta romahtaa

; GameOptionsMenuIndex: 0-$C ovat pelin omat
!Dev_TilaHaivytys = $000D       ; kuva pimenee, sitten lista
!Dev_TilaAvaus    = $000E       ; lista ladataan pimeässä. Kuvan on oltava pimeä
!Dev_TilaKirkastus = $000F
!Dev_TilaLista    = $0010
!Dev_TilaPoistu   = $0011       ; kuva pimenee, sitten pois listalta
!Dev_TilaTaistelu = $0012       ; kuva pimenee, sitten taistelu

org GameState_2_GameOptionsMenu+$0B             ; $82EBAA: JSR.W (.pointers,X)
    JSR.W (Dev_Valikkotilat,X)

org HandleSamusRunningOutOfEnergy_and_IncrementGameTime+$03 ; $82DB6C: LDA.W Energy
    JSR Dev_Energia

org GameState_1A_GameOverScreen                 ; $8289E0: JSL GameOverMenu
    JSL Dev_GameOver

org $8289AB                                     ; pelin tilojen taulukko: GameState_15_DeathSequence_WaitForMusic
    dw Dev_Kuolema

org HandleMusicQueueFor20Frames+$03             ; JSL EnableNMI : LDX.B #$14
    JSL Dev_LatausOdotus
    NOP #2

org !ROM_Dev_82_Alku

Dev_Valikkotilat:
    dw GameOptionsMenu_0_FinishFadingOut
    dw Dev_LataaAsetukset
    dw GameOptionsMenu_2_FadingInOptionsMenu
    dw Dev_Asetusvalikko
    dw GameOptionsMenu_4_StartGame
    dw GameOptionsMenu_5_DissolveOutScreen
    dw GameOptionsMenu_6_DissolveInScreen
    dw GameOptionsMenu_7_ControllerSettings
    dw GameOptionsMenu_8_SpecialSettings
    dw GameOptionsMenu_9_ScrollControllerSettingsDown
    dw GameOptionsMenu_A_ScrollControllerSettingsUp
    dw GameOptionsMenu_B_TransitionBackToFileSelect
    dw GameOptionsMenu_C_FadingOutOptionsMenuToStartGame
    dw Dev_Haivytys
    dw Dev_Avaus
    dw Dev_Kirkastus
    dw Dev_ListaTila
    dw Dev_PoistuTila
    dw Dev_TaisteluTila

Dev_LataaAsetukset:
    LDA.W #$0000
    STA.L Dev_Tila
    STA.L TG_Tila
    JMP GameOptionsMenu_1_LoadingOptionsMenu

; Salainen yhdistelmä. L, R ja X eivät tee asetusvalikossa mitään.
Dev_Asetusvalikko:
    LDA.B DP_Controller1Input
    AND.W #$0030
    CMP.W #$0030
    BNE Dev_Asetusvalikko_tavallinen
    LDA.B DP_Controller1New
    BIT.W #$0040
    BEQ Dev_Asetusvalikko_tavallinen
    LDA.W #$0000
    STA.L TG_Valikossa
    STA.L Dev_TGLoput
Dev_AvaaLista:                                  ; TG_Valikossa = kumpi lista
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    LDA.W #!Dev_TilaHaivytys
    BRA Dev_VaihdaTila
Dev_Asetusvalikko_tavallinen:
    JMP GameOptionsMenu_3_OptionsMenu

Dev_VaihdaTila:
    STA.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    RTS

; Palauttaa Z = 0, kun kuva on pimeä.
Dev_Pimenna:
    JSL HandleFadingOut
    LDA.B DP_Brightness
    AND.W #$0080
    BEQ +
    JSL EnableNMI
    LDA.W #$0080
+   RTS

; Samus on kuollut ja ympäristö on musta. Devmodessa kuva himmenee heti, eikä kuoleman musiikkia ladata.
Dev_Kuolema:
    REP #$30
    LDA.L Dev_Tila
    BNE +
    JMP GameState_15_DeathSequence_WaitForMusic
+   JSL Dev_TyhjennaMusiikkijono
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #$0019                                ; GameState_19_DeathSequence_BlackOut
    STA.W GameState
    RTS

Dev_Haivytys:
    JSR Dev_Pimenna
    BEQ +
    LDA.W #!Dev_TilaAvaus
    JMP Dev_VaihdaTila
+   RTS

Dev_Avaus:
    JSL Dev_SiivoaPeli
    STZ.W PauseMenu_MenuIndex
    JSL FileSelectMenu                          ; ensimmäinen vaihe lataa valikon laatat ja paletit
    REP #$30
    STZ.W PauseMenu_MenuIndex
    JSR Dev_LataaAsetukset                      ; tausta ja alareunan ohje
    JSR Delete_GameOptionsMenu_Objects
    LDY.W #Dev_Osoitin
    JSR Spawn_GameOptionsMenu_Object
    LDY.W #GameOptionsMenu_Objects_OPTION_MODE_Border
    LDA.L TG_Valikossa
    BEQ +
    LDY.W #TG_Kehys
+   JSR Spawn_GameOptionsMenu_Object
    LDA.L TG_Valikossa
    BNE +
    JSL Dev_PiirraLista
    BRA ++
+   JSL TG_PiirraLista
++  LDA.W #!Dev_TilaKirkastus
    JMP Dev_VaihdaTila

Dev_Kirkastus:
    JSL HandleFadingIn
    LDA.B DP_Brightness
    AND.W #$000F
    CMP.W #$000F
    BNE +
    LDA.W #!Dev_TilaLista
    JMP Dev_VaihdaTila
+   RTS

Dev_ListaTila:
    LDA.L TG_Valikossa
    BNE +
    JSL Dev_Lista
    RTS
+   JSL TG_Lista
    RTS

Dev_PoistuTila:
    JSR Dev_Pimenna
    BEQ +
    LDA.W #$0000
    STA.L Dev_TGLoput
    LDA.L Dev_Pelattu
    BNE .kaynnistys
    LDA.W #$0001
    JMP Dev_VaihdaTila
  .kaynnistys:                                  ; taistelu on muuttanut pelin muistia: puhdas alku kuten Game Overin jälkeen
    LDA.L TG_Valikossa
    BEQ ++
    JSL TG_MuistaPaluu                          ; harjoittelusta palataan kuitenkin OPTION MODE -ruutuun
++  JML SoftReset
+   RTS

Dev_TaisteluTila:
    JSR Dev_Pimenna
    BEQ +
    LDA.L TG_Valikossa
    BNE ++
    JSL Dev_AloitaTaistelu
+   RTS
++  JSL TG_ListastaHuoneeseen
    RTS

Dev_Osoitin:
    dw Setup_MenuSelectionMissile, Dev_OsoitinPaikka, InstList_GameOptionsMenu_MenuSelectionMissile
Dev_OsoitinPaikka:                              ; X = objekti
    LDA.L TG_Valikossa
    BEQ +
    JMP TG_OsoitinPaikka
+
    LDY.W #$0010                                ; tekstin vasemmalla puolella
    LDA.L Dev_Kohta
    CMP.W #!Dev_TGLoput
    BNE +
    LDY.W #$0080
    BRA .rivi
+   CMP.W #!Dev_EkaKytkin
    BCS .rivi
    CMP.W #!Dev_Palsta
    BCC .rivi
    LDY.W #$0080
    SBC.W #!Dev_Palsta                          ; sama rivi kuin vasemmassa palstassa
  .rivi:
    PHA
    TYA
    STA.W GameOptionsMenuObject_XPositions,X
    PLY
    LDA.W .rivit,Y
    AND.W #$00FF
    STA.W GameOptionsMenuObject_YPositions,X
    RTS
  .rivit:                                       ; pikseleinä, rivit kuten Dev_PiirraListassa
    db 4*8+4, 6*8+4, 8*8+4, 10*8+4, 12*8+4
    db 0,0,0,0,0
!i = 0
while !i < 5
    db (!Dev_KytkinRivi+(!i*2))*8+4
    !i #= !i+1
endif
    db !Dev_VarjonRivi*8+4, !Dev_VarjonRivi*8+4

; Joka ruudulla ennen kuin peli katsoo, loppuiko energia. Palauttaa A = energia ja sen liput.
Dev_Energia:
    LDA.L Dev_Tila
    BEQ +
    JSL Dev_Ruutu
+   LDA.W Energy                                ; korvattu käsky
    RTS

warnpc !ROM_Dev_82_Loppu+1

org !ROM_Dev_B8_Alku

; === Liitoskohta vaikeutetuille pomoille ====================================
; V2 muuttaa vain tätä lohkoa eikä muuta tästä tiedostosta.

; 1 = listassa on rivi DIFFICULTY NORMAL/HARD. Valinta on muuttujassa Dev_Vaikea.
Dev_NaytaVaikeus:
    dw 1

; Kutsutaan ennen taistelun lataamista.
Dev_OtaVaikeus:
    LDA.L Dev_Vaikea
    STA.L BR_Vaikea
    RTS

; START IN RAGE: kutsutaan kerran, taistelun ensimmäisellä ruudulla. X = BR_Pomo * 2. Pomo, jolla ei ole kuntoa, siirtyy tässä
; suoraan raivovaihettaan vastaavaan kohtaan.
Dev_RaivoAlku:
    CPX.W #!Dev_GoldenTorizo*2
    BNE +++
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_GT_SuoraanRaivoon            ; vaikeutettu raivo alkaa, kun toinen Torizo on kuollut
    RTS
+++ CPX.W #!Dev_Crocomire*2
    BNE +
    LDA.L BR_Vaikea
    BEQ ++
    JSL V2_CR_SuoraanLuurankoon         ; vaikeutetun pomon raivoa vastaa luuranko
    RTS
++  LDA.W #!Dev_CrocoRaivoX
    STA.W Enemy_XPosition
+   RTS

; X = BR_Pomo * 2. Palauttaa A = suurin kunto, joka pomolla saa raivovaiheesta aloitettaessa olla, 0 = kuntoa ei vielä rajoiteta.
; Kutsutaan taistelun jokaisella ruudulla. Ei koske Crocomirea eikä Mother Brainia.
; Vaikeutettu pomo aloittaa raivon itse, kun kunto on alle sen rajan. Sen on ensin herättävä (V2_Vaihe 1).
Dev_RaivoRaja:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    LDA.L V2_Vaihe
    CMP.W #$0001
    BNE .eiVielaTaiJo
    LDA.L V2_RaivoRajat,X
    DEC
    RTS
  .eiVielaTaiJo:
    LDA.W #$0000
    RTS
  .tavallinen:
    LDA.L Dev_RaivoRajat,X
    RTS

; Noin neljännes kunnosta, ja kuitenkin alle rajan, josta pomo muuttuu alkuperäisessä pelissä rajummaksi.
Dev_RaivoRajat:
    dw   300    ; Bomb Torizo:   800, vatsa hajoaa alle 350:ssä
    dw   380    ; Spore Spawn:   960, nopeutuu alle 400:ssa
    dw   250    ; Kraid:        1000
    dw     0    ; Crocomire:    ei kuntoa, aloittaa läheltä siltaa: Dev_RaivoAlku
    dw   620    ; Phantoon:     2500
    dw   740    ; Botwoon:      3000, nopein alle neljänneksessä
    dw  1490    ; Draygon:      6000
    dw  3300    ; Golden Torizo: 13500
    dw  4500    ; Ridley:      18000, rajumpi alle 9000:ssa
    dw     0    ; Mother Brain: jokaisella vaiheella oma kunto: Dev_MBRajat
; Indeksi on MotherBrainBody_form: 0 = lasissa (3000), 1-3 = toinen vaihe (18000), 4 = kolmas vaihe (36000). Kunto täyttyy
; kolmatta vaihetta varten jo muodon 3 aikana.
Dev_MBRajat:
    dw   100,  4400,  4400,  4400,  4400

; === Lista ==================================================================

!Dev_Kartta = GameOptionsMenuTilemap
!Dev_VasenX = 3
!Dev_OikeaX = 17
!Dev_ArvoX  = 21

' ' = $000F
'A' = $006A
'B' = $006B
'C' = $006C
'D' = $006D
'E' = $006E
'F' = $006F
'G' = $0070
'H' = $0071
'I' = $0072
'K' = $0074
'L' = $0075
'M' = $0076
'N' = $0077
'O' = $0078
'P' = $0079
'R' = $007B
'S' = $007C
'T' = $007D
'U' = $007E
'V' = $007F
'W' = $0080
'X' = $0081
'Y' = $0082
'Z' = $0083

; Paikka valikon kartassa, teksti ja sen pituus
macro Dev_Nimi(rivi, sarake, nimi)
    dw !Dev_Kartta+(<rivi>*$40)+(<sarake>*2), .<nimi>, .<nimi>Loppu-.<nimi>
endmacro

; Piirtää listan asetusvalikon päälle. Otsikkorivit 1-2, taustan ja alareunan ohjeen rivit 25-26 säilyvät.
Dev_PiirraLista:
    PHB
    PHK
    PLB
    LDX.W #(21*$40)-2                           ; rivit 4-24 tyhjiksi
    LDA.W #' '
-   STA.L !Dev_Kartta+(4*$40),X
    DEX
    DEX
    BPL -
    LDX.W #.otsikkoAla-.otsikko-2
-   LDA.W .otsikko,X
    STA.L !Dev_Kartta+(1*$40)+(10*2),X
    LDA.W .otsikkoAla,X
    STA.L !Dev_Kartta+(2*$40)+(10*2),X
    DEX
    DEX
    BPL -
    LDY.W #$0000
  .rivi:
    LDA.W .nimet,Y
    STA.B DP_Temp12                             ; kohde pankissa $7E
    LDA.W .nimet+2,Y
    TAX
    LDA.W .nimet+4,Y
    STA.B DP_Temp14
    CPY.W #!Dev_EkaKytkin*6
    BNE +
    LDA.W Dev_NaytaVaikeus
    BEQ .seuraava
+   PHY
    LDA.W #!Dev_Kartta>>16
    STA.B DP_Temp18
    LDA.B DP_Temp12
    STA.B DP_Temp16
    LDY.W #$0000
-   LDA.W $0000,X
    STA.B [DP_Temp16],Y
    INX
    INX
    INY
    INY
    CPY.B DP_Temp14
    BNE -
    PLY
  .seuraava:
    TYA
    CLC
    ADC.W #$0006
    TAY
    CPY.W #(!Dev_TGLoput+1)*6
    BNE .rivi
    JSR Dev_PiirraArvot
    PLB
    RTL

  .nimet:
    %Dev_Nimi(4, !Dev_VasenX, bombTorizo)
    %Dev_Nimi(6, !Dev_VasenX, sporeSpawn)
    %Dev_Nimi(8, !Dev_VasenX, kraid)
    %Dev_Nimi(10, !Dev_VasenX, crocomire)
    %Dev_Nimi(12, !Dev_VasenX, phantoon)
    %Dev_Nimi(4, !Dev_OikeaX, botwoon)
    %Dev_Nimi(6, !Dev_OikeaX, draygon)
    %Dev_Nimi(8, !Dev_OikeaX, goldenTorizo)
    %Dev_Nimi(10, !Dev_OikeaX, ridley)
    %Dev_Nimi(12, !Dev_OikeaX, motherBrain)
    %Dev_Nimi(16, !Dev_VasenX, vaikeus)
    %Dev_Nimi(18, !Dev_VasenX, kuolematon)
    %Dev_Nimi(20, !Dev_VasenX, ammukset)
    %Dev_Nimi(22, !Dev_VasenX, raivo)
    %Dev_Nimi(24, !Dev_VasenX, kunto)
    %Dev_Nimi(14, !Dev_VasenX, varjo)
    %Dev_Nimi(14, !Dev_OikeaX, tgLoput)

  .bombTorizo:   dw "BOMB TORIZO"
  .bombTorizoLoppu:
  .sporeSpawn:   dw "SPORE SPAWN"
  .sporeSpawnLoppu:
  .kraid:        dw "KRAID"
  .kraidLoppu:
  .crocomire:    dw "CROCOMIRE"
  .crocomireLoppu:
  .phantoon:     dw "PHANTOON"
  .phantoonLoppu:
  .botwoon:      dw "BOTWOON"
  .botwoonLoppu:
  .draygon:      dw "DRAYGON"
  .draygonLoppu:
  .goldenTorizo: dw "GOLDEN TORIZO"
  .goldenTorizoLoppu:
  .ridley:       dw "RIDLEY"
  .ridleyLoppu:
  .motherBrain:  dw "MOTHER BRAIN"
  .motherBrainLoppu:
  .vaikeus:      dw "DIFFICULTY"
  .vaikeusLoppu:
  .kuolematon:   dw "INVINCIBLE"
  .kuolematonLoppu:
  .ammukset:     dw "INFINITE AMMO"
  .ammuksetLoppu:
  .raivo:        dw "START IN RAGE"
  .raivoLoppu:
  .kunto:        dw "SHOW BOSS HEALTH"
  .kuntoLoppu:
  .varjo:        dw "SHADOW SAMUS"
  .varjoLoppu:
  .tgLoput:      dw "TG FINALS"
  .tgLoputLoppu:

; BOSS SELECT valikon isoilla kirjaimilla, yhtä leveä kuin OPTION MODE, joten sama kehys sopii
  .otsikko:
    dw $000B,$0000,$002B,$002B,$000F,$002B,$000E,$0025,$000E,$000C,$002C
  .otsikkoAla:
    dw $001B,$0010,$003B,$003B,$000F,$003B,$001E,$0035,$001E,$001C,$0011

; Kytkinten arvot: päällä oleva kirkkaana, pois päältä oleva himmeänä. DB = $B8.
Dev_PiirraArvot:
    LDY.W #$0000
  .kytkin:
    CPY.W #$0000
    BNE +
    LDA.W Dev_NaytaVaikeus
    BEQ .seuraava
    LDA.L Dev_Vaikea
    BEQ ++
    LDA.W #.hard-.normal
++  CLC
    ADC.W #.normal
    BRA .piirra
+   TYX
    LDA.L Dev_Kytkimet,X
    BEQ +
    LDA.W #.paalla-.pois
+   CLC
    ADC.W #.pois
  .piirra:
    STA.B DP_Temp12
    LDX.W .paikat,Y
    PHY
    LDY.W #$0000
-   LDA.B (DP_Temp12),Y
    STA.L !Dev_Kartta&$FF0000,X
    INX
    INX
    INY
    INY
    CPY.W #6*2
    BNE -
    PLY
  .seuraava:
    INY
    INY
    CPY.W #(!Dev_VikaKytkin+1-!Dev_EkaKytkin)*2
    BNE .kytkin
    RTS

  .paikat:
!i = !Dev_KytkinRivi
while !i < !Dev_KytkinRivi+10
    dw !Dev_Kartta+(!i*$40)+(!Dev_ArvoX*2)
    !i #= !i+2
endif
  .normal: dw "NORMAL"
  .hard:   dw "HARD  "
  .pois:   dw 'O'|$0400,'F'|$0400,'F'|$0400,"   "
  .paalla: dw "ON    "
cleartable

Dev_Lista:
    PHB
    PHK
    PLB
    LDA.L Dev_Kohta
    TAY
    LDA.B DP_Controller1New
    BIT.W #$8000
    BEQ +
    JMP .poistu
+   BIT.W #$1080                                ; Start tai A
    BNE .valitse
    BIT.W #$0C00                                ; ylös tai alas
    BNE .siirra
    BIT.W #$0300                                ; vasen tai oikea: toinen palsta tai kytkimen vaihto
    BEQ .paluu
    CPY.W #!Dev_Varjo
    BCS .siirra
    CPY.W #!Dev_EkaKytkin
    BCS .vaihda
  .siirra:
    JSR Dev_UusiKohta
    TYA
    STA.L Dev_Kohta
    CPY.W #!Dev_Varjo
    BCS .palstaAlarivi
    CPY.W #!Dev_EkaKytkin
    BCS .aani
    LDA.W #$0000
    CPY.W #!Dev_Palsta
    BCC +
    LDA.W #!Dev_Palsta
+   STA.L Dev_PalstanAlku
    BRA .aani
  .palstaAlarivi:
    LDA.W #$0000
    CPY.W #!Dev_Varjo
    BEQ +
    LDA.W #!Dev_Palsta
+   STA.L Dev_PalstanAlku
  .aani:
    LDA.W #$0037
    JSL QueueSound_Lib1_Max6
  .paluu:
    PLB
    RTL

  .valitse:
    CPY.W #!Dev_TGLoput
    BEQ .tgLoput
    LDX.W #!Dev_TilaTaistelu
    CPY.W #!Dev_EkaKytkin
    BCC .tilaan
    CPY.W #!Dev_Varjo
    BEQ .tilaan
  .vaihda:
    TYA
    SEC
    SBC.W #!Dev_EkaKytkin
    ASL
    TAX
    LDA.L Dev_Kytkimet,X
    EOR.W #$0001
    STA.L Dev_Kytkimet,X
    JSR Dev_PiirraArvot
    BRA .aani

  .tgLoput:
    JSL TG_AvaaDevLoput
    LDX.W #!Dev_TilaHaivytys
    BRA .tilaan

  .poistu:
    LDX.W #!Dev_TilaPoistu
  .tilaan:
    STX.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    BRA .paluu

; A = painettu suunta, Y = kohta. Palauttaa uuden kohdan Y:ssä. Ylös ja alas kulkevat palstaa pitkin kytkimiin ja takaisin
; samaan palstaan, vasen ja oikea vaihtavat palstaa. DB = $B8.
Dev_UusiKohta:
    PHA
    LDA.W Dev_NaytaVaikeus
    EOR.W #$0001
    CLC
    ADC.W #!Dev_EkaKytkin
    STA.B DP_Temp12                             ; ylin näkyvä kytkin
    PLA
    BIT.W #$0800
    BNE .ylos
    BIT.W #$0400
    BNE .alas
    TYA
    CMP.W #!Dev_Varjo
    BNE +
    LDY.W #!Dev_TGLoput
    RTS
+   CMP.W #!Dev_TGLoput
    BNE +
    LDY.W #!Dev_Varjo
    RTS
+   CMP.W #!Dev_Palsta
    BCC +
    SBC.W #!Dev_Palsta
    TAY
    RTS
+   ADC.W #!Dev_Palsta
    TAY
    RTS

  .ylos:
    CPY.W #!Dev_Varjo
    BNE +
    LDY.W #!Dev_Palsta-1
    RTS
+   CPY.W #!Dev_TGLoput
    BNE +
    LDY.W #(!Dev_Palsta*2)-1
    RTS
+   CPY.B DP_Temp12
    BEQ .palstanLoppuun
    DEY
    BMI .viimeiseen
    CPY.W #!Dev_Palsta-1
    BEQ .viimeiseen
    RTS
  .palstanLoppuun:
    LDY.W #!Dev_Varjo
    LDA.L Dev_PalstanAlku
    BEQ +
    LDY.W #!Dev_TGLoput
+   RTS
  .viimeiseen:
    LDY.W #!Dev_VikaKytkin
    RTS

  .alas:
    CPY.W #!Dev_Varjo
    BCS .kytkimiin
    INY
    CPY.W #!Dev_VikaKytkin+1
    BEQ .palstanAlkuun
    CPY.W #!Dev_Palsta
    BNE +
    LDY.W #!Dev_Varjo
    RTS
+   CPY.W #!Dev_Palsta*2
    BNE +
    LDY.W #!Dev_TGLoput
+   RTS
  .palstanAlkuun:
    LDA.L Dev_PalstanAlku
    TAY
    RTS
  .kytkimiin:
    LDY.B DP_Temp12
    RTS

; === Taistelun alku ja loppu ================================================

; Listalta. Kuva on pimeä.
Dev_AloitaTaistelu:
    PHB
    PHK
    PLB
    LDA.W #$0001
    STA.L BR_Tila
    STA.L Dev_Tila
    STA.L Dev_Pelattu
    JSL BR_AlustaKierros                        ; energia ja ohjukset täyteen, kello ja kyvyt nollaan
    JSR Dev_OtaVaikeus
    LDA.L Dev_Kohta
    CMP.W #!Dev_Varjo
    BNE +
    LDA.W #!Dev_MotherBrain                     ; varjo tulee ennen Mother Brainia: samat varusteet
+   STA.L Dev_Pomo
    STA.L BR_Pomo
    JSR BR_PaivitaKyvyt                         ; arvontaa ei tehdä, joten mitään ei puutu
    JSR BR_AnnaAseet
    LDA.L Dev_Pomo
    INC
    STA.L BR_Annettu
    STA.L BR_ViestiNahty                        ; ei viestiä uusista kyvyistä
    LDA.W #$0000
    STA.L Dev_Loppu
    STA.L Dev_RaivoTehty
    LDA.W MusicDataIndex
    STA.L Dev_Musiikki
    STZ.W HyperBeam                             ; Mother Brainin edellisestä taistelusta
    LDA.L Dev_Raivo
    BEQ +
    LDA.W #!Dev_MBLasi
    STA.L SRAMMirror_Event
+   LDA.W #$0006                                ; pelin lataus
    STA.W GameState
    STZ.W GameOptionsMenuIndex
    STZ.W MenuOptionIndex
    PLB
    RTL

; Aloituskammio on ladattu, mutta kuva on vielä pimeä. Siirrytään heti pomon huoneeseen samalla tavalla kuin kammion ovesta.
Dev_MenePomoon:
    LDA.L Dev_Pomo
    ASL
    TAX
    LDA.L BR_PomoOvet,X
    STA.W DoorPointer
    LDA.W #DoorTransitionFunction_HandleElevator
    STA.W DoorTransitionFunction
    LDA.W #$0009
    STA.W GameState
    LDA.W #$7FFF                                ; kuva pysyy pimeänä: Dev_KuvaNakyviin
    STA.W ScreenFadeCounter
    LDA.W #$000C                                ; paletit mustiksi yhdellä askeleella: häivytys ei näkyisi
    STA.L PaletteChangeNumerator
    PHX
    JSL Dev_TyhjennaMusiikkijono                ; aloituskammion fanfaari pois. Mother Brainin huoneessa ei ole omaa musiikkia
    LDA.W #$0000                                ; peittämässä sitä
    JSL QueueMusicDataOrTrack_8FrameDelay
    PLX
    CPX.W #!Dev_MotherBrain*2
    BNE +
    LDA.L Dev_Musiikki                          ; lasin hajotessa peli soittaa raidan 6. Kaikissa musiikeissa sitä ei ole, ja silloin
    CMP.W #!Dev_MotherBraininMusiikki           ; äänipiiri kaatuisi ja peli jumittuisi seuraavaan lataukseen
    BEQ +
    LDA.W #!Dev_MotherBraininMusiikki
    STA.L Dev_Musiikki
    ORA.W #$FF00
    PHX
    JSL QueueMusicDataOrTrack_8FrameDelay
    PLX
+
    LDA.L Dev_Musiikki                          ; pelin lataus unohti tämän. Saman pomon musiikkia ei ladata uudestaan
    STA.W MusicDataIndex
    LDA.W #$0001
    STA.L BR_KelloKay
    LDA.L Dev_Kohta
    CMP.W #!Dev_Varjo
    BNE +
    LDA.W #Ovi_Varjo
    STA.W DoorPointer
    LDA.W #!Varjo_SamusX
    STA.L BR_PaikkaX
    LDA.W #!Varjo_SamusY
    STA.L BR_PaikkaY
    RTL
+   LDA.L BR_PomoPaikatX,X
    BNE .paikkaTaulukosta
    LDX.W DoorPointer
    LDA.L (DoorHeaders&$FF0000)+6,X               ; ruutu, johon ovi vie: x ja y
    AND.W #$FF00
    ORA.W #!Huone_OviY
    STA.L BR_PaikkaY
    LDA.W #!Dev_OviX
    STA.L BR_PaikkaX
    RTL
  .paikkaTaulukosta:
    STA.L BR_PaikkaX
    LDA.L BR_PomoPaikatY,X
    STA.L BR_PaikkaY
    RTL

; Oven siirtymän loppu, kutsu: BR_KorjaaPaikka. Paletit ovat vielä mustat ja kirkastuvat tästä eteenpäin itsestään.
Dev_KuvaNakyviin:
    LDA.L Dev_Tila
    BEQ +
    SEP #$20
    LDA.B #$0F
    STA.B DP_Brightness
    REP #$20
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #$0001                                ; aloituskammion lataus lukitsi Samuksen aloitusmusiikin ajaksi
    JSL Run_Samus_Command
+   RTL

; Pelin latauksen 20 ruudun odotus musiikille, jota aloituskammiossa ei ole. Kutsujan X on 8-bittinen. Palauttaa X = ruutuja.
Dev_LatausOdotus:
    JSL EnableNMI                               ; korvattu käsky
    LDX.B #$14
    LDA.L Dev_Tila
    ORA.L TG_Tila
    BEQ +
    LDX.B #$01
+   RTL

Dev_TyhjennaMusiikkijono:
    LDX.W #$000E
-   STZ.W APU_MusicQueueEntries,X
    STZ.W APU_MusicQueueTimers,X
    DEX
    DEX
    BPL -
    STZ.W APU_MusicQueueStartIndex
    STZ.W APU_MusicQueueNextIndex
    STZ.W APU_MusicEntry
    STZ.W APU_MusicTimer
    RTL

; Kuva on pimeä: takaisin listaan.
Dev_Listaan:
    LDA.W #$0002
    STA.W GameState
    LDA.W #!Dev_TilaAvaus
    STA.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    RTL

Dev_GameOver:
    REP #$30
    LDA.L Dev_Tila
    BNE Dev_Listaan
    JML GameOverMenu                            ; korvattu käsky

; Ennen listan lataamista: taistelun äänet, keskeytykset ja kuvan tehosteet pois. Vastaa rutiinia
; GameState_14_DeathSequence_BlackOutSurroundings.
Dev_SiivoaPeli:
    LDA.L Dev_Tila
    ORA.L TG_Tila
    BNE .taistelusta
    RTL
  .taistelusta:
    JSL TG_PoistaPomo
    LDA.W #$0000
    STA.L Dev_Tila
    STA.L TG_Tila
    STA.L Dev_Loppu
    JSL Dev_SiivoaKuva
    LDA.W #$0000                                ; lista on taistelun jälkeen hiljaa: musiikin lataus kestäisi yli sekunnin,
    JSL QueueMusicDataOrTrack_8FrameDelay       ; ja pomon oma musiikki pitäisi sitten ladata uudestaan
    RTL

; Kesken jääneen pelin äänet, keskeytykset ja kuvan tehosteet pois.
Dev_SiivoaKuva:
    STZ.W DisableSounds
    STZ.W PowerBombExplosionStatus
    STZ.W TimeIsFrozenFlag
    JSL Cancel_Sound_Effects
    JSL Dev_TyhjennaMusiikkijono                ; voiton musiikki voi olla vielä lataamatta
    JSL DisableHVCounterInterrupts
    STZ.B DP_IRQCmd
    STZ.W LayerBlending_DefaultConfig
    SEP #$20
    STZ.B DP_NextGameplayColorMathA
    STZ.B DP_NextGameplayColorMathB
    STZ.B DP_WindowAreaMainScreen
    STZ.B DP_WindowAreaSubScreen
    STZ.B DP_Mosaic
    LDA.B #$09
    STA.B DP_BGModeSize
    REP #$20
    JSR Dev_NollaaObjektit
    RTL

; Valikon objektit ovat samassa muistissa kuin taistelun ammukset. Tämä on ajettava ennen kuin GameState on 2: se käsittelee
; objektit joka ruudulla ja hyppäisi ammusten jättämiin osoitteisiin.
Dev_NollaaObjektit:
    LDX.W #$00FE
-   STZ.W $1A8D,X
    DEX
    DEX
    BPL -
    RTS

; Boss rushin tauolta suoraan OPTION MODE -valikkoon: sama pimeneminen ja puhdas paluu kuin Training Groundsin listalta.
Dev_PalaaValikkoon:
    JSR Dev_NollaaObjektit
    LDA.W #$0001
    STA.L Dev_Pelattu
    STA.L TG_Valikossa
    LDA.W #$0002
    STA.W GameState
    LDA.W #!Dev_TilaPoistu
    STA.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    RTS

; === Taistelun aikana =======================================================

; Joka ruudulla, kun Dev_Tila = 1.
Dev_Ruutu:
    LDA.L Dev_Ammukset
    BEQ +
    LDA.W MaxMissiles
    STA.W Missiles
    LDA.W MaxSuperMissiles
    STA.W SuperMissiles
    LDA.W MaxPowerBombs
    STA.W PowerBombs
+   LDA.L Dev_Kuolematon                        ; osumat näkyvät, mutta loppunut energia täyttyy
    ORA.L Dev_Loppu                             ; voiton jälkeen ei enää kuolla
    BEQ +
    LDA.W Energy
    BEQ .tayta
    BPL +
  .tayta:
    LDA.W MaxEnergy
    STA.W Energy
+   LDA.W GameState
    CMP.W #$0008
    BEQ .taistelu
    CMP.W #$0007
    BNE .paluu
    LDA.W RoomPointer
    CMP.W #Huone_Aloitus
    BNE .paluu
    JMP Dev_MenePomoon
  .taistelu:
    LDA.W RoomPointer
    CMP.W #Huone_Varjo
    BNE +
    LDA.L VS_Voitettu
    BNE .voitettu
+   LDA.L BR_Pomo
    CMP.L Dev_Pomo
    BNE .voitettu
    LDA.L Dev_Raivo
    BEQ .paluu
    JSR Dev_Raivoon
  .paluu:
    RTL

  .voitettu:
    LDA.W #$0000
    STA.L BR_KelloKay
    LDA.L Dev_Loppu
    CMP.W #!Dev_VoitonViive
    BCS .pimenna
    INC
    STA.L Dev_Loppu
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    RTL
  .pimenna:
    JSL HandleFadingOut
    LDA.B DP_Brightness
    AND.W #$0080
    BEQ .paluu
    JMP Dev_Listaan

; Pomon kunto pidetään raivovaiheen rajan alla.
Dev_Raivoon:
    LDA.W RoomPointer
    CMP.W #Huone_Varjo
    BNE .pomo
    LDA.L V2_Vaihe
    CMP.W #$0001                                ; taistelu on alkanut
    BNE .paluu
    LDA.L BR_Vaikea
    BEQ +
    LDA.W #!VS_RaivoRaja-1
    BRA .rajaan
+   LDA.W #!VS_Kunto_N/4                        ; NORMALissa ei ole raivoa
    BRA .rajaan
  .pomo:
    JSL BR_OnkoPomoKesken                       ; X = BR_Pomo * 2
    BCC .paluu
    LDA.L Dev_RaivoTehty
    BNE +
    INC
    STA.L Dev_RaivoTehty
    PHX
    JSR Dev_RaivoAlku
    PLX
+   LDA.W RoomPointer
    CMP.W #RoomHeader_MotherBrain
    BEQ .motherBrain
    JSR Dev_RaivoRaja
    CMP.W #$0000
    BEQ .paluu
  .rajaan:
    CMP.W Enemy_health
    BCS .paluu
    STA.W Enemy_health
  .paluu:
    RTS
  .motherBrain:                                 ; kunto on päällä, joka on toinen vihollinen
    LDA.L MotherBrainBody_form
    CMP.W #$0002
    BNE +
    LDA.L BR_Vaikea
    BEQ +
    LDX.W #9*2
    JSR Dev_RaivoRaja                           ; HARDissa toisen vaiheen raivo alkaa omasta rajastaan, ja vain kerran
    CMP.W #$0000
    BEQ .paluu
    BRA ++
+   LDA.L MotherBrainBody_form
    ASL
    TAX
    LDA.L Dev_MBRajat,X
++  CMP.W Enemy_health+$40
    BCS .paluu
    STA.W Enemy_health+$40
    RTS

; === HUD ====================================================================

; Kellon piirron jälkeen, kutsu: BR_PeliRuutu ja BR_TaukoRuutu. Toinen rivi on pomon kunto tai järjestysnumero. BR_Pomo on voiton
; jälkeen jo seuraavassa, joten numero tulee Dev_Pomosta.
Dev_HUD:
    LDA.L Dev_Tila
    BNE +
    RTL
+   PHB
    PHK
    PLB
    LDA.L Dev_Kunto
    BNE .kunto
    LDA.L Dev_Pomo
    INC
    JSR BR_NumerotIlmanNollaa
    STA.L HUDTilemap_Row2Minimap
    TYA
    STA.L HUDTilemap_Row2Minimap+2
    PLB
    RTL
  .kunto:
    LDA.W #!Laatta_Tyhja
    STA.L HUDTilemap_Row2Minimap+10
    JSR Dev_PomonKunto
    STA.B DP_Temp12
    LDY.W #$0000
    STZ.B DP_Temp14                             ; onko jokin numero jo näkynyt
  .numero:
    LDX.W #$0000
    LDA.B DP_Temp12
-   CMP.W .kymmenet,Y
    BCC +
    SBC.W .kymmenet,Y
    INX
    INX
    BRA -
+   STA.B DP_Temp12
    TXA
    ORA.B DP_Temp14
    BNE .nakyy
    CPY.W #4*2                                  ; pelkkä nolla näkyy
    BEQ .nakyy
    LDA.W #!Laatta_Tyhja
    BRA .kirjoita
  .nakyy:
    INC.B DP_Temp14
    LDA.W BR_Numerot_laatat,X
  .kirjoita:
    TYX
    STA.L HUDTilemap_Row2Minimap,X
    INY
    INY
    CPY.W #5*2
    BNE .numero
    PLB
    RTL
  .kymmenet:
    dw 10000,1000,100,10,1

; Crocomirella ei ole kuntoa ennen luurankoa: sen tilalla on matka sillalle pikseleinä.
Dev_PomonKunto:
    LDA.W RoomPointer
    CMP.W #Huone_Varjo
    BNE +
    LDA.W Enemy_health
    RTS
+   JSL BR_OnkoPomoKesken
    BCC .nolla
    LDA.W RoomPointer
    CMP.W #RoomHeader_Crocomire
    BEQ .crocomire
    CMP.W #RoomHeader_MotherBrain
    BEQ .motherBrain
    CMP.W #RoomHeader_GoldenTorizo
    BNE +
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_GT_NaytettavaKunto           ; vaikeutettuna huoneessa on kaksi pomoa
    RTS
+   LDA.W Enemy_health
    RTS
  .motherBrain:
    LDA.W Enemy_health+$40
    RTS
  .crocomire:
    LDA.W Crocomire_deathSequenceIndex
    BNE .luuranko
    LDA.W #!Dev_CrocoSilta
    SEC
    SBC.W Enemy_XPosition
    BCS +
  .nolla:
    LDA.W #$0000
+   RTS
  .luuranko:                                    ; vaikeutetulla luurangolla ja päällä on kunto
    CMP.W #$0048
    BNE .nolla
    LDA.L BR_Vaikea
    BEQ .nolla
    LDA.W Enemy_health
    RTS

; Tauolla: Select palaa listaan. Ohje on HUDissa kellon yläpuolella. Kutsu: BR_TaukoRuutu.
Dev_Tauko:
    JSL Dev_HUD
    LDA.L Dev_Tila
    BEQ .paluu
    LDX.W #$000A
-   LDA.L .ohje,X
    STA.L HUDTilemap_Row1Minimap,X
    LDA.L .ohje+12,X
    STA.L HUDTilemap_Row2Minimap,X
    DEX
    DEX
    BPL -
    LDA.B DP_Controller1New
    BIT.W #$2000
    BEQ .paluu
    LDA.W GameState
    CMP.W #$000F                                ; ei enää, jos Start on jo sulkemassa taukoa
    BNE .paluu
    JSR Dev_NollaaObjektit
    LDA.W #$0002
    STA.W GameState
    LDA.W #!Dev_TilaHaivytys
    STA.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
  .paluu:
    RTL
' ' = !Laatta_Tyhja
'C' = $3CE2
'E' = $3CE4
'I' = $3CE8
'L' = $3CEB
'S' = $3CF2
'T' = $3CF3
  .ohje:
    dw "SELECT"
    dw " LIST "
cleartable

warnpc !ROM_Dev_B8_Loppu+1
