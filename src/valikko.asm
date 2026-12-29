; Boss rushin valinta valikosta, taukovalikko, kello ja tulosten näyttö.
;
; Valikko asettaa BR_Tilan. Kello käy, kun BR_KelloKay = 1. Tulokset näkyvät, kun BR_Valmis = 2.

; === Asetusvalikko: uudet rivit BOSS RUSH ja TRAINING GROUNDS =====================================
; Sisäiset numerot 0-4 ovat samat kuin alkuperäisessä, koska peli käyttää niitä
; muuallakin; BOSS RUSH on numero 5 ja TRAINING GROUNDS 6. Nuolten järjestys tulee taulukoista.

org GameOptionsMenu_1_LoadingOptionsMenu+$AA    ; $82ECBB: LDX #$07FE ennen kartan kopiointia
    JSR BR_MuokkaaValikko

org GameOptionsMenu_3_OptionsMenu+$03           ; $82ED45: ylös ja alas
    JMP BR_ValikonNuolet

org GameOptionsMenu_3_OptionsMenu_actiate+$0C   ; $82ED9A: JSR (.pointers,X)
    JSR (BR_ValikonToiminnot,X)

org PreInstruction_MenuSelectionMissile_pointers+$04    ; osoittimen paikat
    dw BR_ValikonOsoitin, BR_ValikonOsoitin
org PreInstruction_MenuSelectionMissile_pointers+$16
    dw BR_ValikonOsoitin

org PreInstruction_MenuSelectionMissile+$21     ; LDA MenuOptionIndex : ASL : ASL
    JSR Puku_OsoittimenKohta
    NOP #2

; Kielirivit ovat siirtyneet alas: ENGLISH riville 14 ja JAPANESE riville 16, tai rivin alemmas, kun BLACK SUIT on näkyvissä.
; Valittu kieli on kirkas ja toinen himmeä. Sama kuin alkuperäinen, mutta rivit tulevat laskettuna.
org Set_Language_Text_Option_Highlight
    LDX.W #(14*$40)+8
    JSL Puku_OnkoAuki
    BCC +
    LDX.W #(15*$40)+8
+   LDA.W AltText
    BEQ +
    LDA.W #$0400
+   JSR .rivi                                   ; ENGLISH
    EOR.W #$0400                                ; JAPANESE
  .rivi:                                        ; kaksi laattariviä. X siirtyy seuraavaan tekstiin, A säilyy
    JSR .puolikas
  .puolikas:
    PHX
    PHA
    LDY.W #$0032
    JSR Set_GameOptionsMenu_TilePalettes
    PLA
    PLX
    PHA
    TXA
    CLC
    ADC.W #$0040
    TAX
    PLA
    RTS
warnpc Start_GameOptionsMenu_DissolveTransition

org !ROM_Valikko_82_Alku

BR_MuokkaaValikko:
    LDA.W #$0000
    STA.L BR_Tila
    LDY.W #.siirrot
    JSR BR_SiirraRivit
    LDX.W #.bossRushLoppu-.bossRush-2
-   LDA.W .bossRush,X
    STA.L GameOptionsTilemap_Options+(8*$40)+8,X
    LDA.W .bossRushLoppu,X
    STA.L GameOptionsTilemap_Options+(9*$40)+8,X
    DEX
    DEX
    BPL -
    JSR TG_ValikonTeksti
    JSR V2_ValikonTeksti
    JSR Puku_ValikonTeksti
    LDX.W #$07FE                                ; korvattu käsky
    RTS

  .siirrot:     ; lähde, kohde; rivi 3 on tyhjä
    dw  6*$40, 5*$40,   7*$40, 6*$40,   3*$40, 7*$40    ; START GAME   6 -> 5
    dw 22*$40,23*$40,  21*$40,22*$40,   3*$40,21*$40    ; SPECIAL     21 -> 22
    dw 18*$40,20*$40,  17*$40,19*$40,   3*$40,18*$40    ; CONTROLLER  17 -> 19
    dw 14*$40,17*$40,  13*$40,16*$40,   3*$40,13*$40    ; JAPANESE    13 -> 16
    dw 11*$40,15*$40,  10*$40,14*$40                    ; ENGLISH     10 -> 14
    dw  3*$40,10*$40                                    ; TRAINING GROUNDS tulee riville 11
    dw $FFFF
  .bossRush:    ; valikon fontin merkit ovat kahden laatan korkuisia
    dw $000B,$0000,$002B,$002B,$000F,$000D,$002D,$002B,$0021
  .bossRushLoppu:
    dw $001B,$0010,$003B,$003B,$000F,$003A,$0010,$003B,$0031

; Y = lista siirroista valikon pohjassa: lähde, kohde. $FFFF lopettaa.
BR_SiirraRivit:
    LDX.W $0000,Y
    BMI .valmis
    PHY
    LDA.W $0002,Y
    TAY
    LDA.W #$0020
    STA.B DP_Temp12
    PHB
    PEA.W GameOptionsTilemap_Options>>8&$FF00
    PLB
    PLB
  .laatta:
    LDA.W GameOptionsTilemap_Options,X
    STA.W GameOptionsTilemap_Options,Y
    INX
    INX
    INY
    INY
    DEC.B DP_Temp12
    BNE .laatta
    PLB
    PLY
    INY
    INY
    INY
    INY
    BRA BR_SiirraRivit
  .valmis:
    RTS

BR_ValikonNuolet:
    JSR V2_ValikonVaihto
    LDX.W #BR_ValikonNuolet_edellinen
    LDA.B DP_Controller1New
    BIT.W #$0800
    BNE .siirra
    LDX.W #BR_ValikonNuolet_seuraava
    BIT.W #$0400
    BEQ .valmis
  .siirra:
    JSR Puku_ValikonNuolet
    PHX
    LDA.W #$0037
    JSL QueueSound_Lib1_Max6
    PLA
    CLC
    ADC.W MenuOptionIndex
    TAX
    LDA.W $0000,X
    AND.W #$00FF
    STA.W MenuOptionIndex
  .valmis:
    JMP GameOptionsMenu_3_OptionsMenu_checkB
  .seuraava:
    db 5,2,3,4,0,6,1, 0,0                       ; täyte: Puku_ValikonNuolet siirtyy samalla luvulla molemmista taulukoista
  .edellinen:
    db 4,6,1,2,3,0,5
  .seuraavaPuku:                                ; musta puku on voitettu: rivi 7 on BLACK SUIT, ja TRAINING GROUNDS on numero 8
    db 5,2,3,4,0,8,1,1,7
  .edellinenPuku:
    db 4,7,1,2,3,0,5,8,5

BR_ValikonToiminnot:
    dw GameOptionsMenu_StartGame
    dw GameOptionsMenu_OptionsMenu_ToggleLanguageText
    dw GameOptionsMenu_OptionsMenu_ToggleLanguageText
    dw Start_GameOptionsMenu_DissolveTransition
    dw Start_GameOptionsMenu_DissolveTransition
    dw BR_ValitseBossRush
    dw TG_ValikostaListaan
    dw V2_ValikonVaihto_puku
    dw TG_ValikostaListaan

BR_ValikonOsoitin:
    dw $0018,$0030, $0018,$0078, $0018,$0088, $0018,$00A0, $0018,$00B8, $0018,$0048, $0018,$0060
  .puku:                                        ; kun BLACK SUIT on näkyvissä
    dw $0018,$0030, $0018,$0080, $0018,$0090, $0018,$00A8, $0018,$00B8, $0018,$0040, $0018,$0050
    dw $0018,$0068, $0018,$0050

; Kierroksen alustaa BR_AloitaPeli, kun valikko on häipynyt.
BR_ValitseBossRush:
    JSR V2_OtaKayttoon
    LDA.W #$0001
    STA.L BR_Tila
    JMP GameOptionsMenu_StartGame_fadeScreen

; === Tauko: vain SAMUS-sivu =================================================
; Boss rushissa ei ole karttaa, joten Start avaa suoraan kykysivun. L ja R painikkeineen puuttuvat,
; ja alareunassa kerrotaan SELECT (MAIN MENU) ja START (RESUME).

!Tauko_TyhjaLaatta = $2801      ; painikerivin tausta
!Tauko_Painikkeet  = PauseMenuTilemap+(25*$40)    ; taulukon rivit 25 ja 26, jotka peli lähettää joka ruudulla
!Tauko_Leveys      = 10         ; L ja MAP sarakkeissa 1-10, SAMUS ja R sarakkeissa 21-30

BR_LataaTauko:
    JSR ContinueInitializingPauseMenu           ; korvattu käsky
    LDA.L BR_Tila
    BNE .bossRushTauko
    JSL HP_TaukoKuolemat
    RTS
  .bossRushTauko:
    JSR EquipmentScreen_SetupReserveMode_and_DetermineInitialSelect
    JSL EquipmentScreen_TransferBG1Tilemap
    LDA.W #$0001
    STA.W PauseMenu_MenuIndex                   ; sivu, jota tauko pyörittää
    STA.W PauseMenu_MenuMode                    ; sivu, joka näkyy kuvan pimetessä
    INC
    STA.W PauseMenu_ButtonLabelMode
    STZ.W PauseMenu_ShoulderButtonPressedHighlight  ; ettei tavallisessa pelissä painettu L tai R välähdä poistuttaessa
    LDX.W #(!Tauko_Leveys*2)-2
    LDA.W #!Tauko_TyhjaLaatta
-   STA.L !Tauko_Painikkeet+(1*2),X
    STA.L !Tauko_Painikkeet+$40+(1*2),X
    STA.L !Tauko_Painikkeet+(21*2),X
    STA.L !Tauko_Painikkeet+$40+(21*2),X
    DEX
    DEX
    BPL -
    JSL BR_TaukoPainikkeet
    JSR Update_PauseMenu_L_R_Start_VRAMTilemap
  .valmis:
    RTS

BR_SivunVaihto:
    LDA.L BR_Tila
    BNE .ohita
    JMP Handle_PauseScreen_L_R_Input            ; korvattu käsky
  .ohita:
    PLA                                         ; myöskään painikkeiden vilkkuvia kehyksiä ei piirretä
    RTS

BR_Valikko82Loppu:                              ; tästä jatkaa varjo/puku.asm
warnpc !ROM_Valikko_82_Loppu+1

org GameState_D_Pausing_LoadingPauseScreen+$3D  ; $828D2C: JSR ContinueInitializingPauseMenu
    JSR BR_LataaTauko
org Handle_PauseScreen_L_R                      ; $82A505: JSR Handle_PauseScreen_L_R_Input
    JSR BR_SivunVaihto

; === Kello ja tulokset ======================================================

!Laatta_Tyhja        = $2C0F
!Laatta_Kaksoispiste = $70      ; pelin käyttämättömiä BG3-laattoja
!Laatta_Piste        = $71
!Laatta_Kauttaviiva  = $72
!Tulos_Pomoja        = 10
!Pal_Himmea          = $1400    ; sama sävy kuin valitsemattomilla aseilla
!Pal_Kirkas          = $0C00
!HUD_Kello           = HUDTilemap_Row3Minimap

org GameState_8_MainGameplay_skipProcessing     ; $828BA0: JSL HandleHUDTilemap_PausedAndRunning
    JSL BR_PeliRuutu
org GameState_F_Paused_MapAndItemScreens+$0E    ; $8290F6: sama kutsu tauolla
    JSL BR_TaukoRuutu

; Game Over -ruutu kertoo, mihin kierros päättyi.
org GameOverMenu_Index1_Initialise+$8F          ; $819233: STZ.W Enemy.instList : STZ.W Enemy.instTimer
    JSL BR_GameOverTekstit
    NOP
    NOP

; Tuloksissa Start vie alkuun, ei taukovalikkoon.
org PauseCheck+$12                              ; $90EA57: LDA.W AreaIndex : CMP.W #$0006
    JSL BR_OnkoTaukoKielletty
    NOP
    NOP

; Numeroiden tyyliin piirretyt merkit, joita pelin fontissa ei ole
org Tiles_Standard_BG3+(!Laatta_Kaksoispiste*$10)
    db $FF,$FF,$FF,$C7,$EF,$D7,$FF,$C7,$EF,$D7,$FF,$C7,$FF,$FF,$FF,$FF
org Tiles_Standard_BG3+(!Laatta_Piste*$10)
    db $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$C7,$EF,$D7,$FF,$C7
org Tiles_Standard_BG3+(!Laatta_Kauttaviiva*$10)
    db $FF,$F8,$FD,$F2,$FB,$E4,$F7,$C9,$EF,$93,$DF,$A7,$FF,$8F,$FF,$FF

org !ROM_Valikko_B8_Alku

; BR_AlustaKierros kutsuu tätä jokaisen kierroksen alussa, myös Game Overin jälkeen.
BR_NollaaKello:
    LDA.W #$0000
    STA.L BR_KelloRuudut
    STA.L BR_KelloSekunnit
    STA.L BR_KelloMinuutit
    STA.L BR_TulosAika
    STA.L BR_TulosLoppu
    STA.L BR_KelloPomo
    PHX
    LDX.W #(!Tulos_Pomoja*4)-2
-   STA.L BR_PomoAjat,X
    DEX
    DEX
    BPL -
    PLX
    RTL

BR_PeliRuutu:
    LDA.L BR_Tila
    DEC
    BNE .muu
    PHB
    PHK
    PLB
    JSR BR_LaskeAikaa
    JSR BR_PiirraKello
    JSL Dev_HUD
    LDA.L BR_Valmis
    CMP.W #$0002
    BNE .eiTuloksia
    JSR BR_Tulokset
  .eiTuloksia:
    PLB
  .valmis:
    JML HandleHUDTilemap_PausedAndRunning
  .muu:                                         ; 0 = tavallinen peli, 2 = harjoitushuone
    BMI .tavallinen
    JSL TG_HUD
    BRA .valmis
  .tavallinen:
    LDA.L V2_PeliValinta
    BEQ .valmis
    JSL HP_ValoPulssi
    BRA .valmis

BR_TaukoRuutu:
    LDA.L BR_Tila
    BEQ .peruspeli
    LDA.L TG_Tila
    BNE .harjoitus
    PHB
    PHK
    PLB
    JSR BR_PiirraKello
    LDA.L BR_KelloKay
    BEQ +                                       ; jo himmeä
    JSR BR_HimmennaKello
+   JSL Dev_Tauko
    LDA.L Dev_Tila
    BNE +
    JSR BR_Tauko
+   PLB
  .valmis:
    JML HandleHUDTilemap_PausedAndRunning
  .peruspeli:                                   ; tavallinen peli: Select tauolla palaa alkuruutuun
    LDA.W GameState
    CMP.W #$000F
    BNE .valmis
    LDA.W APU_UploadingFlag
    BNE .valmis
    LDA.B DP_Controller1New
    BIT.W #$2000
    BEQ .valmis
    STZ.W DisableSounds
    JML SoftReset
  .harjoitus:
    JSL TG_Tauko
    BRA .valmis

; Boss rushin taukovalikon alareuna: pelin EXIT- ja START-painikkeiden tilalla kerrotaan SELECT (MAIN MENU) ja START (RESUME).
; Training Grounds piirtää omansa (TG_TaukoPainikkeet), ja devmode säilyttää pelin oman painikkeen.
!BRP_Rivi   = PauseMenuTilemap+(25*$40)+2       ; sarakkeet 1-30 riveillä 25 ja 26
!BRP_Tyhja  = $2801
!BRP_Nappi  = $2800                             ; valkoinen
!BRP_Teksti = $2400                             ; kulta

BR_TaukoPainikkeet:
    LDA.L TG_Tila
    BEQ +
    JML TG_TaukoPainikkeet
+   LDA.L Dev_Tila
    BNE .paluu
    PHB
    PHK
    PLB
    JSR BR_PiirraTaukoPainikkeet
    PLB
  .paluu:
    RTL

BR_Tauko:
    JSR BR_PiirraTaukoPainikkeet
    STZ.W PauseMenu_ButtonPressedHighlightTimer ; ei kehystä START-painikkeelle, jota ei ole
    LDA.W GameState
    CMP.W #$000F                                ; ei enää, jos Start on jo sulkemassa taukoa
    BNE .paluu
    LDA.B DP_Controller1New
    BIT.W #$2000
    BEQ .paluu
    JSR Dev_PalaaValikkoon
  .paluu:
    RTS

BR_PiirraTaukoPainikkeet:
    LDX.W #(20*2)-2
    LDY.W #20-1
-   LDA.W .napit,X
    STA.L !BRP_Rivi,X
    LDA.W .tekstit,Y
    AND.W #$00FF
    CMP.W #' '
    BNE +
    LDA.W #!BRP_Tyhja
    BRA ++
+   CLC
    ADC.W #!BRP_Teksti+$30-'A'
++  STA.L !BRP_Rivi+$40,X
    DEX
    DEX
    DEY
    BPL -
    LDX.W #(10*2)-2                             ; tyhjennetään myös oikea puoli: Start vaihtaa senkin paletin
    LDA.W #!BRP_Tyhja
-   STA.L !BRP_Rivi+(20*2),X
    STA.L !BRP_Rivi+$40+(20*2),X
    DEX
    DEX
    BPL -
    RTS
  .napit:                                       ; pelin pienet sanat SELECT ja START ovat kolme laattaa
    dw !BRP_Nappi|$70,!BRP_Nappi|$71,!BRP_Nappi|$72
    dw !BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja
    dw !BRP_Nappi|$73,!BRP_Nappi|$74,!BRP_Nappi|$75,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja,!BRP_Tyhja
  .tekstit:
    db "MAIN MENU   RESUME  "

BR_LaskeAikaa:
    LDA.L BR_Valmis
    BNE .valmis
    LDA.L BR_KelloKay
    BNE .kay
    LDA.L BR_Pomo                               ; pomo vaihtuu jo voitosta, mutta aika kuuluu voitetulle ovelle asti
    STA.L BR_KelloPomo
    RTS
  .kay:
    JSR BR_LaskePomonAikaa
    LDA.L BR_KelloRuudut
    INC
    STA.L BR_KelloRuudut
    CMP.W #60
    BCC .valmis
    LDA.W #$0000
    STA.L BR_KelloRuudut
    LDA.L BR_KelloSekunnit
    INC
    STA.L BR_KelloSekunnit
    CMP.W #60
    BCC .valmis
    LDA.W #$0000
    STA.L BR_KelloSekunnit
    LDA.L BR_KelloMinuutit
    INC
    STA.L BR_KelloMinuutit
    CMP.W #100
    BCC .valmis
    LDA.W #99                                   ; kello jää lukemaan 99:59.98
    STA.L BR_KelloMinuutit
    LDA.W #59
    STA.L BR_KelloSekunnit
    STA.L BR_KelloRuudut
  .valmis:
    RTS

; Pomojen ajat laskevat yhteen kokonaisajan.
BR_LaskePomonAikaa:
    LDA.L BR_KelloPomo
    CMP.W #!Tulos_Pomoja
    BCS .valmis
    ASL
    ASL
    TAX
    LDA.L BR_PomoAjat+2,X
    INC
    CMP.W #60*60
    BCC .ruudut
    LDA.L BR_PomoAjat,X
    CMP.W #99
    BCS .valmis                                 ; jää lukemaan 99:59.98
    INC
    STA.L BR_PomoAjat,X
    LDA.W #$0000
  .ruudut:
    STA.L BR_PomoAjat+2,X
  .valmis:
    RTS

; Pikkukartan paikalla: BOSS, monesko pomo ja kello. Pomojen huoneista ei ole karttaa.
BR_PiirraKello:
    LDX.W #$000A
  .tyhjenna:
    LDA.W BR_HUD_Boss,X
    STA.L HUDTilemap_Row1Minimap,X
    LDA.W BR_HUD_Numero,X
    STA.L HUDTilemap_Row2Minimap,X
    DEX
    DEX
    BPL .tyhjenna
    LDA.W #!Laatta_Tyhja                        ; kello peittää muut viisi
    STA.L HUDTilemap_Row3Minimap+10
    LDA.W #BR_HUD_Ylarivi>>16                   ; kartan yläreunan pisteviiva on kerroksen ylimmällä rivillä
    STA.B DP_Temp14
    LDX.W #BR_HUD_Ylarivi
    LDA.W #$581A
    LDY.W #12
    JSR BR_JonotaRivi

    JSR BR_PomonNumero
    JSR BR_NumerotIlmanNollaa
    STA.L HUDTilemap_Row2Minimap
    TYA
    STA.L HUDTilemap_Row2Minimap+2

    LDA.L BR_KelloMinuutit
    JSR BR_NumerotIlmanNollaa
    STA.L !HUD_Kello
    TYA
    STA.L !HUD_Kello+2
    LDA.W #$2C00|!Laatta_Kaksoispiste
    STA.L !HUD_Kello+4
    LDA.L BR_KelloSekunnit
    JSR BR_Numerot
    STA.L !HUD_Kello+6
    TYA
    STA.L !HUD_Kello+8

    LDA.L BR_KelloKay
    BEQ BR_HimmennaKello
    RTS

; Palauttaa A = vuorossa olevan pomon numero 1-10, voiton jälkeen yhä 10.
BR_PomonNumero:
    LDA.L BR_Pomo
    INC
    CMP.W #!Tulos_Pomoja+1
    BCC +
    LDA.W #!Tulos_Pomoja
+   RTS

; Himmeä kello ei käy. Muuttaa juuri piirretyn kirkkaan kellon paletin.
BR_HimmennaKello:
    LDX.W #$0008
  .laatta:
    LDA.L !HUD_Kello,X
    CMP.W #!Laatta_Tyhja
    BEQ +
    EOR.W #!Pal_Kirkas^!Pal_Himmea
    STA.L !HUD_Kello,X
+   DEX
    DEX
    BPL .laatta
    RTS

; A = 0-99. Palauttaa kymmenet X:ssä ja ykköset Y:ssä, molemmat kerrottuna kahdella.
BR_JaaNumeroiksi:
    LDX.W #$0000
  .kymmenet:
    CMP.W #10
    BCC .ykkoset
    SBC.W #10
    INX
    INX
    BRA .kymmenet
  .ykkoset:
    ASL
    TAY
    RTS

; A = 0-99. Palauttaa kymmenten HUD-laatan A:ssa ja ykkösten laatan Y:ssä.
BR_Numerot:
    JSR BR_JaaNumeroiksi
    LDA.W .laatat,Y
    TAY
    LDA.W .laatat,X
    RTS
  .laatat:
    dw $2C09,$2C00,$2C01,$2C02,$2C03,$2C04,$2C05,$2C06,$2C07,$2C08

; Kuten BR_Numerot, mutta alle kymmenen näkyy ilman etunollaa.
BR_NumerotIlmanNollaa:
    JSR BR_Numerot
    CMP.W BR_Numerot_laatat
    BNE +
    LDA.W #!Laatta_Tyhja
+   RTS

; Lisää VRAM-jonoon siirron. X = lähde, DP_Temp14 = lähteen pankki, A = VRAM-osoite, Y = tavuja.
BR_JonotaRivi:
    STA.B DP_Temp12
    PHX
    LDX.W VRAMWriteStack
    PLA
    STA.B VRAMWrite_src,X
    LDA.B DP_Temp14
    STA.B VRAMWrite_src+2,X
    LDA.B DP_Temp12
    STA.B VRAMWrite_dest,X
    TYA
    STA.B VRAMWrite_size,X
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    RTS

; Palauttaa Z = 1, kun taukoa ei sallita.
BR_OnkoTaukoKielletty:
    LDA.L Dev_Loppu
    BEQ +                                       ; devmoden taistelu on voitettu, ja kuva pimenee pian
    LDA.W #$0000
    RTL
+   LDA.L BR_Valmis
    CMP.W #$0002                                ; tulokset näkyvät
    BEQ .paluu
    LDA.W AreaIndex                             ; korvatut käskyt
    CMP.W #$0006
  .paluu:
    RTL

; --- Tulokset ---------------------------------------------------------------
; Kokonaisaika ja pomojen ajat BG3-kerroksella. Huoneessa ei saa olla BG3-efektiä (vesi, sumu, sade): se käyttää samaa
; kerrosta. Rivit lähetetään joka ruudulla, joten huoneen lataus tai välissä käynyt muu piirto ei jätä niitä vajaiksi.
; Jokaisella rivillä on teksti ROMista ja sen oikealla puolella aika RAMista.

!Tulos_Riveja  = 14
!Tulos_VRAM    = $5800+(6*$20)+4                ; rivi 6, sarake 4
!Tulos_Teksti  = 15                             ; tekstin leveys laattoina
!Tulos_Aika    = 8                              ; ajan leveys: 12:34.56
!Tulos_Viive   = 60                             ; ruutuja ennen kuin Start näkyy ja kelpaa
!Tulos_Tyhja   = $2C0E                          ; läpinäkyvä: huone näkyy tekstin välistä

BR_Tulokset:
    LDA.L BR_TulosLoppu
    BNE .pimenna
    LDA.L BR_TulosAika
    CMP.W #!Tulos_Viive
    BCS .odotaNappia
    INC
    STA.L BR_TulosAika
    BRA .piirra
  .odotaNappia:
    LDA.B DP_Controller1New
    BIT.W #$1000                                ; vain Start: A on hyppynappi
    BEQ .piirra
    LDA.W #$0001
    STA.L BR_TulosLoppu
    STA.W ScreenFadeDelay
    STA.W ScreenFadeCounter
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
  .piirra:
    JMP BR_PiirraTulokset
  .pimenna:
    JSL HandleFadingOut
    LDA.B DP_Brightness
    AND.W #$0080
    BEQ .piirra
    JML SoftReset

BR_PiirraTulokset:
    SEP #$20                                    ; BG3 näyttää HUDin kartan alaosaa, vaikka huoneella olisi oma efekti
    LDA.B #$5A
    STA.B DP_GameplayBG1TilemapAddrSize
    LDA.B #$04
    TSB.B DP_MainScreenLayers
    REP #$20
    STZ.B DP_BG3XScroll
    STZ.B DP_BG3YScroll

    LDA.L BR_KelloMinuutit
    STA.B DP_Temp16
    LDA.L BR_KelloSekunnit
    STA.B DP_Temp18
    LDA.L BR_KelloRuudut
    STA.B DP_Temp1A
    LDX.W #$0000
    JSR BR_KirjoitaAika
    LDY.W #$0000
  .pomo:
    PHY
    TYA
    ASL
    ASL
    TAX
    LDA.L BR_PomoAjat,X
    STA.B DP_Temp16
    LDA.L BR_PomoAjat+2,X
    STA.W $4204
    SEP #$20
    LDA.B #60
    STA.W $4206
    REP #$20
    TYA                                         ; jakolasku kestää 16 sykliä
    INC
    ASL
    ASL
    ASL
    ASL
    TAX
    LDA.W $4214
    STA.B DP_Temp18
    LDA.W $4216
    STA.B DP_Temp1A
    JSR BR_KirjoitaAika
    PLY
    INY
    CPY.W #!Tulos_Pomoja
    BCC .pomo

    LDA.W #!Tulos_VRAM
    STA.B DP_Temp16
    LDY.W #$0000
  .rivi:
    PHY
    LDX.W BR_TulosRivit,Y
    CPX.W #BR_TulosTekstit_otsikko
    BNE +
    LDA.L BR_Vaikea
    BEQ .teksti
    LDX.W #BR_TulosTekstit_hard
    BRA .teksti
+   CPX.W #BR_TulosTekstit_nappi
    BNE .teksti
    LDA.L BR_TulosAika
    CMP.W #!Tulos_Viive
    BCS .teksti
    LDX.W #BR_TulosTekstit_tyhja
  .teksti:
    LDA.W #BR_TulosTekstit>>16
    STA.B DP_Temp14
    LDA.B DP_Temp16
    LDY.W #!Tulos_Teksti*2
    JSR BR_JonotaRivi
    PLY
    PHY
    LDX.W BR_TulosRivit+2,Y
    BNE .aika
    LDX.W #BR_TulosTekstit_tyhja
    BRA .jonota
  .aika:
    LDA.W #BR_TulosAjat>>16
    STA.B DP_Temp14
  .jonota:
    LDA.B DP_Temp16
    CLC
    ADC.W #!Tulos_Teksti
    LDY.W #!Tulos_Aika*2
    JSR BR_JonotaRivi
    LDA.B DP_Temp16
    CLC
    ADC.W #$0020
    STA.B DP_Temp16
    PLA
    CLC
    ADC.W #$0004
    TAY
    CPY.W #!Tulos_Riveja*4
    BCC .rivi
    RTS

; Kirjoittaa ajan BR_TulosAjat-puskuriin kohtaan X. Minuutit DP_Temp16, sekunnit DP_Temp18, ruudut DP_Temp1A.
BR_KirjoitaAika:
    STX.B DP_Temp1C
    LDA.B DP_Temp16
    JSR BR_NumerotIlmanNollaa
    CMP.W #!Laatta_Tyhja
    BNE +
    LDA.W #!Tulos_Tyhja
+   JSR .pari
    LDA.W #$2C00|!Laatta_Kaksoispiste
    STA.L BR_TulosAjat,X
    INC.B DP_Temp1C
    INC.B DP_Temp1C
    LDA.B DP_Temp18
    JSR BR_Numerot
    JSR .pari
    LDA.W #$2C00|!Laatta_Piste
    STA.L BR_TulosAjat,X
    INC.B DP_Temp1C
    INC.B DP_Temp1C
    LDX.B DP_Temp1A
    LDA.W BR_Sadasosat,X
    AND.W #$00FF
    JSR BR_Numerot
  .pari:                                        ; laatat A ja Y, palauttaa X:ssä seuraavan paikan
    LDX.B DP_Temp1C
    STA.L BR_TulosAjat,X
    TYA
    STA.L BR_TulosAjat+2,X
    INX
    INX
    INX
    INX
    STX.B DP_Temp1C
    RTS

; Ruudut 0-59 sekunnin sadasosina
BR_Sadasosat:
!i = 0
while !i < 60
    db !i*100/60
    !i #= !i+1
endif

; Viestien fontti, paletti 7 (oranssi)
' ' = $2C0E
'A' = $3CE0
'B' = $3CE1
'C' = $3CE2
'D' = $3CE3
'E' = $3CE4
'G' = $3CE6
'H' = $3CE7
'I' = $3CE8
'K' = $3CEA
'L' = $3CEB
'M' = $3CEC
'N' = $3CED
'O' = $3CEE
'P' = $3CEF
'R' = $3CF1
'S' = $3CF2
'T' = $3CF3
'W' = $3CF6
'Y' = $3CF8
'Z' = $3CF9
BR_TulosTekstit:
  .tyhja:   dw "               "
  .otsikko: dw " CLEAR TIME    "
  .hard:    dw " HARD CLEAR    "
  .nappi:   dw "   PRESS START "
  .pomot:                                       ; samassa järjestyksessä kuin src/kulku/pomot.asm
    dw " BOMB TORIZO   "
    dw " SPORE SPAWN   "
    dw " KRAID         "
    dw " CROCOMIRE     "
    dw " PHANTOON      "
    dw " BOTWOON       "
    dw " DRAYGON       "
    dw " GOLDEN TORIZO "
    dw " RIDLEY        "
    dw " MOTHER BRAIN  "

BR_TulosRivit:                                  ; teksti, aika (0 = ei aikaa)
    dw BR_TulosTekstit_otsikko, BR_TulosAjat
    dw BR_TulosTekstit_tyhja, 0
!i = 0
while !i < !Tulos_Pomoja
    dw BR_TulosTekstit_pomot+(!i*!Tulos_Teksti*2), BR_TulosAjat+((!i+1)*!Tulos_Aika*2)
    !i #= !i+1
endif
    dw BR_TulosTekstit_tyhja, 0
    dw BR_TulosTekstit_nappi, 0

; HUDin pikkukartan sarakkeet 26-31
' ' = !Laatta_Tyhja
BR_HUD_Ylarivi:
    dw "      "
BR_HUD_Boss:
    dw "BOSS  "
BR_HUD_Numero:
    dw "  ",$2C00|!Laatta_Kauttaviiva,$2C00,$2C09," "
cleartable

; --- Game Over --------------------------------------------------------------
; Peli on jo piirtänyt omat tekstinsä. Boss rush kirjoittaa kahden rivin päälle.

!GO_Rivi  = MenuTilemap+(14*$40)+(5*2)          ; FIND THE METROID LARVA!
!GO_Kylla = MenuTilemap+(20*$40)+(11*2)         ; (RETURN TO GAME)
!GO_Hard  = !GO_Rivi-2                          ; HARD ja kaksi väliä. Muu rivi siirtyy kolme merkkiä oikealle

BR_GameOverTekstit:
    STZ.W Enemy_instList                        ; korvatut käskyt
    STZ.W Enemy_instTimer
    LDA.L BR_Tila
    BNE .bossRush
    RTL
  .bossRush:
    PHB
    PHK
    PLB
    LDX.W #(23*2)-2
-   LDA.W .rivi,X
    STA.L !GO_Rivi,X
    DEX
    DEX
    BPL -
    LDX.W #(16*2)-2
-   LDA.W .kylla,X
    STA.L !GO_Kylla,X
    DEX
    DEX
    BPL -

    JSR BR_PomonNumero
    JSR BR_PienetNumerot
    CMP.W #$0060
    BEQ .yksiNumero
    STA.L !GO_Rivi+(7*2)
    TYA
    STA.L !GO_Rivi+(8*2)
    BRA .aika
  .yksiNumero:
    TYA
    STA.L !GO_Rivi+(7*2)
  .aika:
    LDA.L BR_KelloMinuutit
    JSR BR_PienetNumerot
    CMP.W #$0060
    BNE +
    LDA.W #$000F
+   STA.L !GO_Rivi+(16*2)
    TYA
    STA.L !GO_Rivi+(17*2)
    LDA.L BR_KelloSekunnit
    JSR BR_PienetNumerot
    STA.L !GO_Rivi+(19*2)
    TYA
    STA.L !GO_Rivi+(20*2)
    LDA.L BR_Vaikea
    BEQ .valmis
    LDX.W #18*2
-   LDA.L !GO_Rivi+(2*2),X
    STA.L !GO_Rivi+(5*2),X
    DEX
    DEX
    BPL -
    LDX.W #(6*2)-2
-   LDA.W .hard,X
    STA.L !GO_Hard,X
    DEX
    DEX
    BPL -
  .valmis:
    PLB
    RTL

; Valikon pieni fontti
' ' = $000F
':' = $008C
'(' = $008A
')' = $008B
'B' = $006B
'E' = $006E
'I' = $0072
'A' = $006A
'D' = $006D
'H' = $0071
'M' = $0076
'O' = $0078
'R' = $007B
'S' = $007C
'T' = $007D
'V' = $007F
  .rivi:  dw "  BOSS     TIME   :    "
  .kylla: dw "(START OVER)    "
  .hard:  dw "HARD  "
cleartable

; A = 0-99. Palauttaa valikon pienen fontin kymmenet A:ssa ja ykköset Y:ssä.
BR_PienetNumerot:
    JSR BR_JaaNumeroiksi
    TYA
    LSR
    ORA.W #$0060
    TAY
    TXA
    LSR
    ORA.W #$0060
    RTS

warnpc !ROM_Valikko_B8_Loppu+1
