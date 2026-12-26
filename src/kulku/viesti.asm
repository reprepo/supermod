; Hallin ja aloituskammion viesti uusista kyvyistä: yksi viestiruutu, jossa on kaikki seuraavan pomon uudet kyvyt ja aseet.
; Ruutu on pelin oma viestiruutu (pankki $85). Nimet luetaan pelin omista viesteistä. Tavarafanfaaria ei soiteta.

!Viesti_KammioX = $00A0     ; viesti tulee, kun Samus on kulkenut tähän asti
!Viesti_HalliX  = $0100     ; hallin puoliväli
!Viesti_ViidenPaikka = $0180  ; viiden nimen ruutu alkaa BG3-kartan riviltä 12
!Viesti_Viive   = 30        ; ruutuja ennen kuin nappi kelpaa, ettei juokseva pelaaja sulje viestiä vahingossa

org BR_PomokorjauksetLoppu

; Joka ruudulla boss rushissa. Viesti näytetään kerran jokaista pomoa kohti.
BR_KykyViesti:
    LDA.W GameState
    CMP.W #$0008            ; pelirutiini pyörii myös tauon häivytyksissä, ja viesti pysäyttäisi pelin pimeään kuvaan
    BNE .paluu
    LDA.L BR_Pomo
    CMP.W #!BR_Pomoja
    BCS .paluu
    INC
    CMP.L BR_ViestiNahty
    BEQ .paluu
    LDY.W #!Viesti_KammioX
    LDA.W RoomPointer
    CMP.W #Huone_Aloitus
    BEQ .huone
    LDY.W #!Viesti_HalliX
    CMP.W #Huone_Halli
    BNE .paluu
  .huone:
    CPY.W SamusXPosition
    BCS .paluu
    LDA.L BR_Pomo
    INC
    STA.L BR_ViestiNahty
    DEC
    ASL
    TAX
    LDA.L BR_ViestiListat,X
    BEQ .paluu              ; tälle pomolle ei tule uutta
    JSL BR_NaytaViesti
  .paluu:
    RTL

warnpc !ROM_Kulku_B8_Loppu+1


org !ROM_Kulku_85_Alku

; A = nimilista tässä pankissa. Palaa vasta, kun viesti on suljettu. Vaiheet ovat samat kuin rutiinissa MessageBox_Routine.
BR_NaytaViesti:
    PHP
    PHB
    PHX
    PHY
    PHK
    PLB
    PHA
    JSL Cancel_Sound_Effects
    JSR.W Initialise_PPU_for_MessageBoxes
    JSR.W Clear_MessageBox_BG3Tilemap
    REP #$30
    PLY
    JSR.W BR_KirjoitaViesti
    LDA.B DP_Temp34
    PHA
    JSR.W Setup_PPU_for_Active_MessageBox
    REP #$30
    PLA
    CMP.W #!Viesti_ViidenPaikka
    BNE +
    JSR.W BR_ViidenAlareuna
+
    JSR.W Play_2_Lag_Frames_of_Music_and_Sound_Effects
    JSR.W Open_MessageBox
    JSR.W BR_OdotaNappia
    JSR.W Close_MessageBox
    JSR.W Clear_MessageBox_BG3Tilemap
    JSR.W Restore_PPU
    JSL Queue_Samus_Movement_SoundEffects
    JSR.W Play_2_Lag_Frames_of_Music_and_Sound_Effects
    REP #$30                ; edellinen rutiini jättää rekisterit 8-bittisiksi
    PLY
    PLX
    PLB
    PLP
    RTL

; Y = nimilista. Kirjoittaa ruudun laatat ja palauttaa koon $09:ssä ja paikan BG3-kartalla $34:ssä.
BR_KirjoitaViesti:
    LDA.W #$0070
    STA.W MessageBoxAnim_BottomHalf
    LDA.W #$007C
    STA.W MessageBoxAnim_BottomHalfPlusRadius
    STZ.W MessageBoxAnim_YRadius
    LDX.W #$00DE
    LDA.W #$0000
  .nollaa:
    STA.L MessageBoxBG3YScrollHDMADataTable,X
    DEX
    DEX
    BPL .nollaa
    LDX.W #$0000
    JSR.W .reuna
  .nimet:
    LDA.W $0000,Y
    BEQ .loppu
    INY
    INY
    PHY
    TAY
    LDA.W #$0000            ; sarake kertaa kaksi
  .laatta:
    PHA
    CMP.W #$000C            ; pelin suuret viestit ovat leveämpiä: niistä otetaan vain pienen ruudun sarakkeet 6-24
    BCC .tyhja
    CMP.W #$0032
    BCS .tyhja
    LDA.W $0000,Y
    BRA +
  .tyhja:
    LDA.W #$000E
+   STA.L MessageBoxTilemap,X
    INX
    INX
    INY
    INY
    PLA
    INC
    INC
    CMP.W #$0040
    BNE .laatta
    PLY
    BRA .nimet
  .loppu:
    CPX.W #$0180            ; viisi nimeä: pelin laattapuskuri on täynnä, joten alareuna siirretään erikseen
    BNE .mahtuu
    STX.B DP_Temp09
    LDA.W #!Viesti_ViidenPaikka
    STA.B DP_Temp34
    RTS

  .mahtuu:
    JSR.W .reuna
    STX.B DP_Temp09
    LDA.W #$01C0            ; 1-2 nimeä: riviltä 14
    CPX.W #$0140
    BCC +
    LDA.W #$01A0            ; 3-4 nimeä: riviltä 13
+   STA.B DP_Temp34
    RTS

  .reuna:
    PHY
    LDY.W #$0000
  .reunalaatta:
    LDA.W Small_MessageBox_TopBottomBorder_Tilemap,Y
    STA.L MessageBoxTilemap,X
    INX
    INX
    INY
    INY
    CPY.W #$0040
    BNE .reunalaatta
    PLY
    RTS

; Viiden nimen ruudun alareuna suoraan ROMista seitsemännelle riville.
BR_ViidenAlareuna:
    JSR.W Wait_for_Lag_Frame
    REP #$20
    LDA.W #$5800+!Viesti_ViidenPaikka+$00C0
    STA.W $2116
    LDA.W #$1801
    STA.W $4310
    LDA.W #Small_MessageBox_TopBottomBorder_Tilemap
    STA.W $4312
    LDA.W #Small_MessageBox_TopBottomBorder_Tilemap>>16
    STA.W $4314
    LDA.W #$0040
    STA.W $4315
    SEP #$20
    LDA.B #$80
    STA.W $2115
    LDA.B #$02
    STA.W $420B
    REP #$30
    RTS

; Mikä tahansa uusi painallus sulkee viestin.
BR_OdotaNappia:
    REP #$30
    LDX.W #!Viesti_Viive
  .viive:
    JSR.W .ruutu
    DEX
    BNE .viive
  .nappi:
    JSR.W .ruutu
    LDA.B DP_Controller1New
    BEQ .nappi
    RTS

  .ruutu:
    JSR.W Wait_for_Lag_Frame
    PHX
    JSL HandleMusicQueue
    JSL HandleSounds
    JSL ReadControllerInput
    REP #$30
    PLX
    RTS

; Pomon uudet kyvyt ja aseet samassa järjestyksessä kuin pomot.asm:n taulukot, enintään viisi. Osoittavat pelin viestien nimiriveihin.
BR_ViestiListat85:
  .1:  dw MessageTilemaps_morphingBall, MessageTilemaps_bomb, 0
  .2:  dw MessageTilemaps_chargeBeam, 0
  .3:  dw MessageTilemaps_hiJumpBoots, MessageTilemaps_spazer, MessageTilemaps_superMissile, 0
  .4:  dw MessageTilemaps_variaSuit, MessageTilemaps_speedBooster, MessageTilemaps_iceBeam, MessageTilemaps_waveBeam
       dw MessageTilemaps_powerBomb, 0
  .5:  dw MessageTilemaps_grapplingBeam, 0
  .6:  dw MessageTilemaps_gravitySuit, 0
  .8:  dw MessageTilemaps_spaceJump, MessageTilemaps_springBall, MessageTilemaps_plasmaBeam, 0
  .9:  dw MessageTilemaps_screwAttack, 0
  .10: dw MessageTilemaps_xrayScope, 0

BR_ViestiListat:
    dw BR_ViestiListat85_1, BR_ViestiListat85_2, BR_ViestiListat85_3, BR_ViestiListat85_4, BR_ViestiListat85_5
    dw BR_ViestiListat85_6, 0, BR_ViestiListat85_8, BR_ViestiListat85_9, BR_ViestiListat85_10

warnpc !ROM_Kulku_85_Loppu+1
