; tila 640
; Doorskip: kun Samus lentää Shinesparkilla oviblokkiin tauolta kirkastumisen (GameState $12) viimeisellä ruudulla
; (DP_Brightness $0E -> $0F), GameState_12 ylikirjoittaa GameState = 9 takaisin 8:ksi ($8293BB). Seuraavalla ruudulla
; Shinesparkin nopeus (11 px/ruutu) vie Samuksen etureunan 16 px oviblokin ohi ilmaan, ja ovisiirtymä jää kokonaan väliin.
; Huoneen sisäinen testiovi käyttää ovityyppiä 9 ja BTS:ää 02 (TG_OviOsuma + TG_DoorskipSiirtyma).

!DS_OviX    = 36*16             ; testioviblokin sarake pikseleinä
!DS_LapiX   = 37*16+4           ; läpäisyraja oven oikealla puolella
!DS_PaluuX  = 24*16             ; palautuskohta epäonnistuneen yrityksen jälkeen (lattiaviivan kohdalle)
!DS_PaluuY  = 13*16-21
!DS_Myohaan = 15                ; ruutuja kirkastumisen jälkeen, jotka näytetään myöhäisenä palkilla

DS_EdGS     = !TG_TekniikanMuisti+0     ; GameState edellisellä ruudulla (ei 9)
DS_FadeCnt  = !TG_TekniikanMuisti+2     ; kuluneet ruudut GameState $12:ssa (0 = ei kirkastumassa)
DS_KirkAika = !TG_TekniikanMuisti+4     ; ruutuja GameState $12 -> 8 päättymisestä (0 = ei äsken)
DS_Ohi      = !TG_TekniikanMuisti+6     ; 1 = ovi on jo ohitettu tällä puolella (vapaa taso)

TG_doorskip:
    %TG_Tekniikka(!HiJump|!Speed, 0, 0, 0, 0, DS_Ruutu, DS_Yritys)
    dw .o1, .o2
  .o1: db "CHARGE SPARK, PAUSE AT MARK",!N_Rivi,"UNPAUSE AND SPARK INTO DOOR",!N_Rivi,"ON LAST FADE FRAME TO SKIP",0
  .o2: db "CHARGE SPARK, PAUSE AT MARK",!N_Rivi,"SPARK THROUGH THE DOOR ON",!N_Rivi,"LAST FADE FRAME TO THE GOAL",0

DS_Yritys:
    LDA.W #$0000
    STA.L DS_EdGS
    STA.L DS_FadeCnt
    STA.L DS_KirkAika
    STA.L DS_Ohi
    STA.L TGP_Kiinni
    RTL

DS_Ruutu:
    ; Tarkistetaan, laukaisiko ovi normaalin siirtymän (TG_DoorskipSiirtyma asetti TGP_Kiinni = 1)
    LDA.L TGP_Kiinni
    BNE +
    JMP.W .eiOsumaa
+   LDA.W #$0000
    STA.L TGP_Kiinni
    ; Palautetaan kirkkaus täydeksi siltä varalta, että osuma keskeytti GameState $12 -kirkastumisen
    SEP #$20
    LDA.B #$0F
    STA.B DP_Brightness
    REP #$20
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #!DS_PaluuX
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    LDA.W #!DS_PaluuY
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    STZ.W SamusXBaseSpeed
    STZ.W SamusXBaseSubSpeed
    STZ.W SamusXExtraRunSpeed
    STZ.W SamusXExtraRunSubSpeed
    ; Katkaistaan mahdollinen Shinespark jottei Samus jää lentämään palautuspaikasta takaisin oveen
    JSL Cancel_SpeedBoosting
    STZ.W SamusBoostTimer
    STZ.W SpecialPaletteTimer
    STZ.W SpecialSamusPaletteType
    JSL LoadSamusSuitPalette
    LDA.W #$0001
    STA.W Pose
    STA.W PreviousPose
    LDA.W #$0008                                ; katse oikealle
    STA.W PoseXDirection
    LDA.W #$A337                                ; normaali liikekäsittelijä
    STA.W MovementHandler
    LDA.W #SamusPoseInputHandler_Normal         ; normaali asentokäsittelijä
    STA.W PoseInputHandler
    STZ.W ContactDamageIndex
    LDA.L DS_EdGS
    CMP.W #$0012
    BEQ .aikaisin
    LDA.L DS_KirkAika
    BEQ .eiTaukoa
    LDX.W #$0001                                ; 1 ruudun ikkuna, myöhässä +DS_KirkAika ruutua
    JSL TG_Ohi
    BRA .nollaaFade
  .aikaisin:
    LDA.L DS_FadeCnt
    SEC
    SBC.W #$001D                                ; < 29 = aikaisin (-N), 30 = +1 myöhässä (osuma heti $12->08 jälkeen)
    BNE +
    LDA.W #$0001
+   LDX.W #$0001
    JSL TG_Ohi
    BRA .nollaaFade
  .eiTaukoa:
    LDA.W #DS_T_Tauko
    JSL TG_VirheTeksti
  .nollaaFade:
    LDA.W #$0000
    STA.L DS_FadeCnt
    STA.L DS_KirkAika
    LDA.W #$0008
    STA.L DS_EdGS
    RTL

  .eiOsumaa:
    ; Tarkistetaan läpäisy oven oikealle puolelle
    LDA.W SamusXPosition
    CMP.W #!DS_LapiX
    BCC .vasemmalla
    LDA.L DS_Ohi
    BNE .paivita
    LDA.L TG_Paluulla
    BNE .paivita
    LDA.W #$0001
    STA.L DS_Ohi
    LDX.W #$0001
    JSL TG_Ajoitus
    JSL TG_Suoritus
    LDA.W #DS_T_Onnistui
    JSL TG_Palaute
    BRA .paivita
  .vasemmalla:
    CMP.W #!DS_OviX-16
    BCS .paivita
    LDA.W #$0000
    STA.L DS_Ohi

  .paivita:
    ; Jos GameState on 9 (ovi juuri osuttu samalla ruudulla), säilytetään edellinen tila seuraavan ruudun raportointia varten
    LDA.W GameState
    CMP.W #$0009
    BEQ .loppu
    CMP.W #$0012
    BNE .ei12
    LDA.L DS_FadeCnt
    INC
    STA.L DS_FadeCnt
    LDA.W #$0000
    STA.L DS_KirkAika
    LDA.W #$0012
    STA.L DS_EdGS
    RTL
  .ei12:
    CMP.W #$0008
    BNE .muu
    LDA.L DS_EdGS
    CMP.W #$0012
    BNE +
    LDA.W #$0002                                ; +1 tuli jo DS_FadeCnt=30 -haarasta
    STA.L DS_KirkAika
    BRA .tallenna8
+   LDA.L DS_KirkAika
    BEQ .tallenna8
    INC
    CMP.W #!DS_Myohaan+1
    BCC +
    LDA.W #$0000
+   STA.L DS_KirkAika
  .tallenna8:
    LDA.W #$0000
    STA.L DS_FadeCnt
    LDA.W #$0008
    STA.L DS_EdGS
    RTL
  .muu:
    LDA.W #$0000
    STA.L DS_FadeCnt
    STA.L DS_KirkAika
    LDA.W GameState
    STA.L DS_EdGS
  .loppu:
    RTL

DS_T_Tauko:    db "UNPAUSE INTO THE DOOR",0
DS_T_Onnistui: db "DOORSKIP",0
