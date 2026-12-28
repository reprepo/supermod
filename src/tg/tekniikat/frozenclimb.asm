; tila 896
; Climbing with frozen enemies: viholliset jäädytetään askelmiksi ja niiden päältä hypätään ylöspäin. Super Missile pudottaa
; seinällä tai katolla kulkevat Sciserit alas maanjäristyksellä. Tasot 4-5 ovat veden alla ilman Gravity Suitia (14% Ice).
;
; Pylväs (TGP_Auki) aukeaa vasta, kun Samus on seissyt kaikkien tason vaadittujen jäädytettyjen vihollisten päällä.
; Sciserien kunto pidetään korkeana (400), jottei Ice Beam tai vahingossa osunut Super Missile tapa kiipeilyaskelmaa.

!FC_Toleranssi = 2              ; jalkojen ja jäädytetyn vihollisen yläreunan sallittu ero pikseleinä
!FC_Pylvaskohd = 21*16          ; x, josta eteenpäin kiinni olevasta pylväästä neuvotaan
!FC_MaxViholl  = 4              ; enintään neljä seurattavaa vihollista (indeksit 0..3)

FC_Kaynnissa = !TG_TekniikanMuisti+0    ; 1 = lähtöviiva on ylitetty
FC_Seisottu  = !TG_TekniikanMuisti+2    ; bittimaski vihollisista, joiden päällä on seisty jäädytettynä
FC_EdPaalla  = !TG_TekniikanMuisti+4    ; 1 = edellisellä ruudulla jäädytetyn vihollisen päällä (vapaa taso)
FC_Kerrottu  = !TG_TekniikanMuisti+6    ; 1 = pylväästä on jo kerrottu tällä nousulla
FC_VihOsuma  = !TG_TekniikanMuisti+8    ; 1 = suorasta Super-osumasta viholliseen on kerrottu

TG_frozenclimb:
    %TG_Tekniikka(!Varia|!Morph|!Bombs, !Ice, 0, 10, 0, FC_Ruutu, FC_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "FREEZE THE RIPPER WITH ICE",!N_Rivi,"JUMP ON TOP OF IT",!N_Rivi,"TO REACH THE HIGH LEDGE",0
  .o2: db "FREEZE BOTH RIPPERS",!N_Rivi,"CLIMB FROM ONE TO THE NEXT",!N_Rivi,"TO REACH THE TOP LEDGE",0
  .o3: db "SHOOT A SUPER AT THE WALL",!N_Rivi,"TO DROP THE ZEELA",!N_Rivi,"FREEZE IT AND CLIMB UP",0
  .o4: db "UNDERWATER WITHOUT GRAVITY",!N_Rivi,"FREEZE ALL THREE RIPPERS",!N_Rivi,"CLIMB BEFORE THEY THAW",0
  .o5: db "DROP THE ZEELA WITH SUPER",!N_Rivi,"FREEZE ALL 3 UNDERWATER",!N_Rivi,"CLIMB TO THE TOP",0

; Vaadittujen vihollisten bittimaski ja ylätasanteen lattian y-koordinaatti tasoittain.
FC_Vaaditut: dw $0001, $0003, $0001, $0007, $0007
FC_YlaY:     dw 17*16, 12*16, 16*16, 16*16, 16*16

FC_T_Kiipea: db "FREEZE THE ENEMIES TO CLIMB",0
FC_T_Seina:  db "SHOOT THE WALL NOT ZEELA",0
FC_T_Askel:  db "NICE STEP",0

FC_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L FC_Seisottu
    STA.L FC_EdPaalla
    STA.L FC_Kerrottu
    STA.L FC_VihOsuma
    INC
    STA.L FC_Kaynnissa
    JSR FC_PidatElossa
    RTL

FC_Ruutu:
    JSR FC_PidatElossa
    LDA.L FC_Kaynnissa
    BEQ .paluu
    JSR FC_TarkistaSeisominen
    JSL TG_TasoX
    CPX.W #0
    BEQ .vapaa
    LDA.L TGP_Auki
    BNE .paluu
    LDA.L FC_Seisottu
    AND.W FC_Vaaditut,X
    CMP.W FC_Vaaditut,X
    BNE .tarkista_pylvas
    LDA.W #$0001
    STA.L TGP_Auki
  .paluu:
    RTL

  .vapaa:                                       ; vapaalla tasolla onnistuu, kun on seissyt jäädytetyn Ripperin päällä
    LDA.L FC_Seisottu
    BEQ .ei_vapaalla
    LDA.L FC_EdPaalla
    BNE .paluu
    LDA.W #$0001
    STA.L FC_EdPaalla
    JSL TG_Suoritus
    LDA.W #FC_T_Askel
    JSL TG_Palaute
    RTL
  .ei_vapaalla:
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #26*16                                ; maassa taas: saa kerätä uuden onnistumisen
    BCC .paluu
    LDA.W #$0000
    STA.L FC_EdPaalla
    RTL

  .tarkista_pylvas:                             ; yritys ohittaa seinähypyllä: kerrotaan pylväästä ylätasanteella
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W FC_YlaY,X
    BEQ +
    BCS .alhaalla
+   LDA.W SamusXPosition
    CMP.W #!FC_Pylvaskohd
    BCC .paluu
    LDA.L FC_Kerrottu
    BNE .paluu
    LDA.W #$0001
    STA.L FC_Kerrottu
    LDA.W #FC_T_Kiipea
    JSL TG_VirheTeksti
    RTL
  .alhaalla:
    LDA.W #$0000
    STA.L FC_Kerrottu
    RTL

; Pitää jäädytetyn Zeelan elossa (jottei toinen laukaus tapa sitä) ja sulaneen yhden laukauksen päässä jäätymisestä.
FC_PidatElossa:
    LDX.W #$0000
  .silmukka:
    LDA.W Enemy_ID,X
    BEQ .seuraava
    CMP.W #EnemyHeaders_Zeela
    BNE .seuraava
    LDA.W Enemy_freezeTimer,X
    BNE .jaassa
    LDA.W #30
    STA.W Enemy_health,X
    BRA .seuraava
  .jaassa:
    LDA.W #400
    STA.W Enemy_health,X
  .seuraava:
    TXA
    CLC
    ADC.W #$0040
    TAX
    CMP.W #!FC_MaxViholl*$40
    BCC .silmukka
    ; Tasoilla 3 ja 5 (Zeela indeksissä 0): jos Zeela tapettiin suoralla Superilla, kerrotaan virhe
    JSL TG_TasoX
    CPX.W #4
    BEQ .tarkista_elossa
    CPX.W #8
    BNE .pois_elossa
  .tarkista_elossa:
    LDA.W Enemy_ID
    BNE .pois_elossa
    LDA.L FC_VihOsuma
    BNE .pois_elossa
    LDA.W #$0001
    STA.L FC_VihOsuma
    LDA.W #FC_T_Seina
    JSL TG_VirheTeksti
  .pois_elossa:
    RTS

; Tarkistaa seisooko Samus jonkin jäädytetyn vihollisen päällä ja merkitsee sen bitin muuttujaan FC_Seisottu.
FC_TarkistaSeisominen:
    LDA.W SamusYDirection
    BEQ +
    RTS
+   LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0002
    BCC +
    RTS
+   LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    STA.B DP_Temp18                             ; Samuksen jalkojen Y
    LDX.W #$0000
    LDA.W #$0001
    STA.B DP_Temp1A                             ; vihollisen bitti
  .silmukka:
    LDA.W Enemy_ID,X
    BEQ .seuraava
    LDA.W Enemy_freezeTimer,X
    BEQ .seuraava
    ; Y-tarkistus: jalat vihollisen yläreunalla (+- FC_Toleranssi)
    LDA.W Enemy_YPosition,X
    SEC
    SBC.W Enemy_YHitboxRadius,X
    SEC
    SBC.B DP_Temp18
    CLC
    ADC.W #!FC_Toleranssi
    CMP.W #!FC_Toleranssi*2+1
    BCS .seuraava
    ; X-tarkistus: |SamusX - EnemyX| <= SamusXRadius + EnemyXRadius
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,X
    BPL +
    EOR.W #$FFFF
    INC
+   STA.B DP_Temp1C
    LDA.W SamusXRadius
    CLC
    ADC.W Enemy_XHitboxRadius,X
    CMP.B DP_Temp1C
    BCC .seuraava
    ; Osuma! Vapaalla tasolla riittää ensimmäinen kerta (palautetaan nollaan kun käy maassa).
    LDA.L FC_Seisottu
    ORA.B DP_Temp1A
    STA.L FC_Seisottu
  .seuraava:
    ASL.B DP_Temp1A
    TXA
    CLC
    ADC.W #$0040
    TAX
    CMP.W #!FC_MaxViholl*$40
    BCC .silmukka
    ; Vapaalla tasolla nollataan FC_Seisottu kun Samus laskeutuu takaisin pohjalle, jotta putkea voi kasvattaa
    JSL TG_TasoX
    CPX.W #0
    BNE .pois
    LDA.B DP_Temp18
    CMP.W #26*16
    BCC .pois
    LDA.W #$0000
    STA.L FC_Seisottu
    STA.L FC_EdPaalla
  .pois:
    RTS
