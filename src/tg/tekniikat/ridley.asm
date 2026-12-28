; tila 1792
; Ridley: alkuosumat ja X-factor (Any% PRKD / RBO 4X).
;
; Norfairin Ridley (18000 HP) ilmestyy tasanteen vasempaan reunaan (x=96, y=394) ja on haavoittuva 54 ruutua paikallaan
; ennen lentoonlähtöä (Function_Ridley_Liftoff). Wave SBA (X-factor: Charge + Wave, Power Bombs valittuna, 120 ruudun
; lataus) osuu neljällä pallolla (4 x 300 = 1200 vahinkoa) ja vapauttaa aseet heti, kun kaikki neljä osuvat. Tasanteella
; kohdasta x=88..96 ja oikealle väistämällä 0-vahingon 4-osuman ikkuna on 11 ruutua; sen perään ehtii ampua 3+ superohjusta
; (600 vahinkoa kukin = 3000+ vahinkoa avauksessa). Taso 4 harjoittelee RBO-tyylisiä peräkkäisiä X-factoreita lentävään
; Ridleyhyn (12 osumaa = 3600 vahinkoa, enintään 6 Power Bombia).
;
; Pelin oma kuolinsekvenssi (Norfairin voittolippu) estetään, jotta tavallisen pelin tila säilyy puhtaana.

!RI_Kunto        = 18000
!RI_AlkuAjastin  = $00AA                ; Ridleyn alkuperäinen Norfair-odotus (170 ruutua)
!RI_IkkunaAlku   = 240                  ; 4-osuman 0-vahingon alku-X-factorin laukaisuikkuna (mitattu 240..252, 13 ruutua)
!RI_IkkunaLev    = 13
!RI_Merkki       = 114                  ; latausmerkki 6 ruutua ennen ikkunan alkua (120..132)
!RI_UlosRaja     = 330                  ; tähän mennessä alku-X-factorin on oltava osunut
!RI_ArvioViive   = 44                   ; ruutuja laukaisusta ennen arviota
!RI_SuperRaja    = 180                  ; taso 3: ruutuja 1. X-factorista 3 superosuman saamiseen
!RI_UusintaAika  = 75
!RI_TavoiteT3    = 3000                 ; 1200 (X-factor) + 3 x 600 (Super)
!RI_TavoiteT4    = 3600                 ; 12 x 300 (3 täyttä X-factoria)

RI_Vaihe       = !TG_TekniikanMuisti    ; 0 = alustus, 1 = odottaa viivaa, 2 = alku-XF, 3 = t3 superit, 4 = t4 3X, 5 = poissa, 6 = uusinta
RI_Aika        = !TG_TekniikanMuisti+2  ; ruutuja vaiheen alusta
RI_Laukaisu    = !TG_TekniikanMuisti+4  ; ruutu (RI_Aika), jolla 1. SBA laukesi (0 = ei vielä)
RI_SbaVahinko  = !TG_TekniikanMuisti+6  ; SBA-osumien vahinko (tasot 1-3: 0..1200, taso 4: 0..3600)
RI_EdKunto     = !TG_TekniikanMuisti+8  ; Ridleyn edellisen ruudun kunto
RI_AlkuPB      = !TG_TekniikanMuisti+10 ; Power Bombien määrä yrityksen alussa
RI_LoppuAika   = !TG_TekniikanMuisti+12 ; taso 4: ruutuja PB:n ja pallojen loppumisesta
RI_EdSbaOsumat = !TG_TekniikanMuisti+14 ; taso 4: edellinen näytetty osumamäärä (0..12)

TG_ridley:
    %TG_Tekniikka(!Morph|!Varia|!Gravity|!HiJump, !Charge|!Wave, 0, 0, 10, RI_Ruutu, RI_Yritys)
    dw .o1, .o2, .o3, .o4, 0
  .o1: db "SELECT POWER BOMBS. STAND",!N_Rivi,"UNDER RIDLEY, HOLD ",!N_Ammu," ON",!N_Rivi,"SIGNAL, THEN DODGE RIGHT",0
  .o2: db "HIT ALL 4 X-FACTOR ORBS",!N_Rivi,"ON RIDLEY AS HE APPEARS.",!N_Rivi,"HOLD ",!N_Ammu," ON THE SIGNAL",0
  .o3: db "NO SIGNAL. LAND A 4-HIT",!N_Rivi,"X-FACTOR, THEN HIT 3",!N_Rivi,"SUPERS AS RIDLEY LIFTS OFF",0
  .o4: db "RBO STYLE: LAND 12 ORBS,",!N_Rivi,"3600 DMG, WITH X-FACTORS.",!N_Rivi,"YOU HAVE 6 POWER BOMBS",0
RI_LataaNyt:    db "CHARGE NOW!",0
RI_Superit:     db "4 HITS! NOW HIT 3 SUPERS",0
RI_EiSba:       db "HOLD ",!N_Ammu," WITH POWER BOMB",0
RI_EiPB:        db "OUT OF POWER BOMBS",0
RI_AikaLoppu:   db "TOO SLOW - HIT 3 SUPERS",0
RI_Osumat:                              ; 24 tavua kukin
    db "MISSED - STAND AT BOSS ",0
    db "HITS 1 - STAND AT BOSS ",0
    db "HITS 2 - STAND AT BOSS ",0
    db "HITS 3 - STAND AT BOSS ",0
RI_T4Osumat:                            ; 12 tavua kukin (1..11)
    db "ORBS  1/12 ",0
    db "ORBS  2/12 ",0
    db "ORBS  3/12 ",0
    db "ORBS  4/12 ",0
    db "ORBS  5/12 ",0
    db "ORBS  6/12 ",0
    db "ORBS  7/12 ",0
    db "ORBS  8/12 ",0
    db "ORBS  9/12 ",0
    db "ORBS 10/12 ",0
    db "ORBS 11/12 ",0

RI_PBMaara:     dw 10, 10, 1, 6
RI_SuperMaara:  dw 0, 0, 5, 0

RI_Yritys:
    JSL RI_Ammukset
    LDA.W Enemy_properties
    AND.W #$FEFF                                ; palauta näkyviin (pidä $0400 intangible Ridleyn alkunäytöksen ajan)
    STA.W Enemy_properties
    LDA.W #$0001
    STA.L Ridley_movementAnimationEnable
    LDA.W #!RI_AlkuAjastin
    STA.W Ridley_functionTimer
    LDA.W #!RI_Kunto
    STA.W Enemy_health
    STA.L RI_EdKunto
    LDA.W #$0000
    STA.L RI_Laukaisu
    STA.L RI_SbaVahinko
    STA.L RI_LoppuAika
    STA.L RI_EdSbaOsumat
    STA.L TGP_Auki
    JSL TG_TasoX
    CPX.W #3*2
    BEQ .t4
    LDA.W #$0002
    JSR RI_Vaiheeseen
    RTL
  .t4:
    LDA.W #$0004
    JSR RI_Vaiheeseen
    RTL

RI_Ammukset:
    JSL TG_TasoX
    LDA.W RI_PBMaara,X
    STA.W PowerBombs
    STA.W MaxPowerBombs
    STA.L RI_AlkuPB
    LDA.W RI_SuperMaara,X
    STA.W SuperMissiles
    BEQ .eiSupereita
    LDY.W MaxSuperMissiles
    STA.W MaxSuperMissiles
    TYA
    BNE .paluu
    PHX
    JSL AddSuperMissilesToHUDTilemap
    PLX
    RTL
  .eiSupereita:
    STA.W MaxSuperMissiles
  .paluu:
    RTL

RI_Vaiheeseen:
    STA.L RI_Vaihe
    LDA.W #$0000
    STA.L RI_Aika
    RTS

; Piilottaa Ridleyn, siivet, hännän ja ammukset ilman pelin kuolinsekvenssiä.
RI_Piilota:
    LDA.L Ridley_holdingSamus
    BEQ +
    LDA.W #$0001                                ; vapauta Samus, jos Ridley piti kiinni voiton hetkellä (ReleaseSamus)
    JSL Run_Samus_Command
+   LDA.W #$0000
    STA.L Ridley_movementAnimationEnable
    STA.L Ridley_fightMode
    STA.L Ridley_holdingSamus
    STA.W Enemy_flashTimer
    LDA.W #$0001                                ; facingDirection=1 -> DrawRidleyWings ei piirrä siipiä
    STA.L Ridley_facingDirection
    LDA.W #Function_Ridley_WaitToFadeIn
    STA.W Ridley_function
    LDA.W #$7FFF
    STA.W Ridley_functionTimer
    LDA.W Enemy_properties
    ORA.W #$0700                                ; $0200 pysäyttää myös AI:n/käskylistan, ettei näkymätön Ridley sylje tulipalloja
    STA.W Enemy_properties
    JSL Clear_Enemy_Projectiles
    RTS

; C = 1, jos jokin Samuksen ammus (slotit 0..3) on aito Wave SBA -pallo (X-factor).
RI_OnkoSba:
    LDY.W #$0006
-   LDA.W SamusProjectile_Types,Y
    BEQ +
    LDA.W SamusProjectile_PreInstructions,Y
    CMP.W #ProjectilePreInstruction_WaveSBA
    BEQ .on
+   DEY
    DEY
    BPL -
    CLC
    RTS
  .on:
    SEC
    RTS

RI_Ruutu:
    LDA.L RI_Vaihe
    BEQ +
    LDA.W TimeIsFrozenFlag
    BNE .palaa
+   LDA.L RI_Vaihe
    ASL
    TAX
    JSR.W (.vaiheet,X)
    LDA.L RI_Aika
    INC
    STA.L RI_Aika
  .palaa:
    RTL
  .vaiheet:
    dw RI_Alustus, RI_Odottaa, RI_AlkuXF, RI_T3Superit, RI_T4Taistelu, RI_Poissa, RI_Uusinta

RI_Alustus:
    JSL RI_Ammukset
    LDA.L TG_Paluulla
    BEQ .odota
    JSR RI_Piilota
    LDA.W #$0001
    STA.L TGP_Auki
    LDA.W #$0005
    JMP RI_Vaiheeseen
  .odota:
    LDA.W #$0001
    JMP RI_Vaiheeseen

RI_Odottaa:
    LDA.W #Function_Ridley_WaitToFadeIn
    STA.W Ridley_function
    LDA.W #!RI_AlkuAjastin
    STA.W Ridley_functionTimer
    LDA.W Enemy_properties
    ORA.W #$0100                                ; piilossa ennen lähtöviivaa (ei mustaa siluettia Samuksen päällä)
    STA.W Enemy_properties
    LDA.W #$0000
    STA.L Ridley_movementAnimationEnable
    RTS

; Tasot 1-3: alku-X-factor Ridleyn ilmestyessä.
RI_AlkuXF:
    ; Ajoitusmerkki tasoilla 1 ja 2
    JSL TG_TasoX
    CPX.W #$0004
    BCS +
    LDA.L RI_Aika
    CMP.W #!RI_Merkki
    BNE +
    LDA.W #RI_LataaNyt
    JSL TG_Palaute
+   ; Tunnista aito Wave SBA:n laukaisu (PowerBombs väheni JA SBA-ammus ilmestyi, ei Morph Ball PB)
    LDA.L RI_Laukaisu
    BNE .laukaisuTapahtui
    LDA.W PowerBombs
    CMP.L RI_AlkuPB
    BCS .eiLaukaisua
    STA.L RI_AlkuPB
    JSR RI_OnkoSba
    BCC .eiLaukaisua
    LDA.L RI_Aika
    BNE +
    INC
+   STA.L RI_Laukaisu
    BRA .laukaisuTapahtui

  .eiLaukaisua:
    LDA.W Enemy_health
    STA.L RI_EdKunto
    LDA.L RI_Aika
    CMP.W #!RI_UlosRaja
    BCC .paluu
    LDA.W #RI_EiSba
    JSL TG_VirheTeksti
    LDA.W #$0006
    JMP RI_Vaiheeseen

  .laukaisuTapahtui:
    ; Laske vain SBA-ammusten aikana tulleet >= 300 vahingot (300/pallo)
    LDA.L RI_EdKunto
    SEC
    SBC.W Enemy_health
    BEQ .tarkistaValmis
    BMI .paivitaKunto
    CMP.W #300
    BCC .paivitaKunto
    PHA
    JSR RI_OnkoSba
    PLA
    BCC .paivitaKunto
    CLC
    ADC.L RI_SbaVahinko
    CMP.W #1200
    BCC +
    LDA.W #1200
+   STA.L RI_SbaVahinko
  .paivitaKunto:
    LDA.W Enemy_health
    STA.L RI_EdKunto

  .tarkistaValmis:
    LDA.L RI_SbaVahinko
    CMP.W #1200
    BCS .neljaOsumaa
    LDA.L RI_Aika
    CMP.W #!RI_UlosRaja
    BCC .paluu
    SEC
    SBC.L RI_Laukaisu
    CMP.W #!RI_ArvioViive
    BCC .paluu
    JMP .alleNelja
  .paluu:
    RTS

  .neljaOsumaa:
    JSL TG_TasoX
    CPX.W #2*2                                  ; taso 3 -> jatka 3 superosumaan
    BEQ .taso3Jatkaa
    CPX.W #$0000                                ; taso 1 -> vapaa putki
    BNE .taso2Voitto
    LDA.L RI_Laukaisu
    SEC
    SBC.W #!RI_IkkunaAlku
    LDX.W #!RI_IkkunaLev
    JSL TG_Onnistui
    JSR RI_Piilota
    LDA.L TG_Maalissa                           ; sekoituksessa yksi onnistuminen avaa oven
    BEQ +
    LDA.W #$0005
    JMP RI_Vaiheeseen
+   LDA.W #$0006
    JMP RI_Vaiheeseen

  .taso2Voitto:
    LDA.L RI_Laukaisu
    SEC
    SBC.W #!RI_IkkunaAlku
    BPL +
    LDA.W #$0000
+   CMP.W #!RI_IkkunaLev
    BCC +
    LDA.W #!RI_IkkunaLev-1
+   LDX.W #!RI_IkkunaLev
    JSL TG_Ajoitus
    JSR RI_Voitto
    RTS

  .taso3Jatkaa:
    LDA.W #RI_Superit
    JSL TG_Palaute
    LDA.W #$0003
    JMP RI_Vaiheeseen

  .alleNelja:
    LDA.L RI_Laukaisu
    SEC
    SBC.W #!RI_IkkunaAlku
    BMI .palkkiOhi
    CMP.W #!RI_IkkunaLev
    BCS .palkkiOhi
    ; Ikkunan sisällä mutta alle 4 osumaa -> paikka pielessä
    LDY.W #$0000
    LDA.L RI_SbaVahinko
  .jako:
    CMP.W #300
    BCC .teksti
    SEC
    SBC.W #300
    INY
    BRA .jako
  .teksti:
    CPY.W #$0004
    BCC +
    LDY.W #$0003
+   TYA
    ASL
    ASL
    ASL
    STA.B DP_Temp12
    ASL
    CLC
    ADC.B DP_Temp12
    CLC
    ADC.W #RI_Osumat
    JSL TG_VirheTeksti
    LDA.W #$0006
    JMP RI_Vaiheeseen
  .palkkiOhi:
    LDX.W #!RI_IkkunaLev
    JSL TG_Ohi
    LDA.W #$0006
    JMP RI_Vaiheeseen

; Taso 3: 1. X-factorin (1200) jälkeen osu 3 superohjusta (1800 uutta vahinkoa) avauksessa.
RI_T3Superit:
    LDA.L RI_EdKunto
    SEC
    SBC.W Enemy_health
    CMP.W #1800
    BCC .eiViela
    JSR RI_Voitto
    RTS
  .eiViela:
    LDA.L RI_Aika
    CMP.W #!RI_SuperRaja
    BCC .paluu
    LDA.W #RI_AikaLoppu
    JSL TG_VirheTeksti
    LDA.W #$0006
    JMP RI_Vaiheeseen
  .paluu:
    RTS

; Taso 4 (RBO/4X): osu 12 X-factor-palloa (3600 vahinkoa) enintään 6 Power Bombilla.
RI_T4Taistelu:
    ; Laske vain SBA-ammusten aikana tulleet >= 300 vahingot (300/pallo)
    LDA.L RI_EdKunto
    SEC
    SBC.W Enemy_health
    BEQ .tarkistaKunto4
    BMI .paivitaT4
    CMP.W #300
    BCC .paivitaT4
    PHA
    JSR RI_OnkoSba
    PLA
    BCC .paivitaT4
    CLC
    ADC.L RI_SbaVahinko
    CMP.W #!RI_TavoiteT4
    BCC +
    LDA.W #!RI_TavoiteT4
+   STA.L RI_SbaVahinko
  .paivitaT4:
    LDA.W Enemy_health
    STA.L RI_EdKunto
  .tarkistaKunto4:
    ; Estä pelin oma kuolinsekvenssi (Norfairin voittolippu SRAMMirror_Boss+2), vaikka pelaaja ampuisi säteillä
    LDA.W Enemy_health
    BNE +
    JSR RI_Piilota
    LDA.W #$0006
    JMP RI_Vaiheeseen
+   CMP.W #4000
    BCS .tarkistaT4
    LDA.W #!RI_Kunto
    STA.W Enemy_health
    STA.L RI_EdKunto

  .tarkistaT4:
    ; Näytä edistyminen (ORBS HIT N OF 12) kun osumamäärä kasvaa
    LDY.W #$0000
    LDA.L RI_SbaVahinko
  .jako4:
    CMP.W #300
    BCC .laskettu4
    SEC
    SBC.W #300
    INY
    BRA .jako4
  .laskettu4:
    TYA
    BEQ .tarkistaPB
    CMP.L RI_EdSbaOsumat
    BEQ .tarkistaPB
    STA.L RI_EdSbaOsumat
    CMP.W #12
    BCS .voitto4
    ; Valitse 12 tavun teksti (A-1) * 12
    DEC
    ASL
    ASL                                         ; * 4
    STA.B DP_Temp12
    ASL                                         ; * 8
    CLC
    ADC.B DP_Temp12                             ; * 12
    CLC
    ADC.W #RI_T4Osumat
    JSL TG_Palaute
    RTS
  .voitto4:
    JSR RI_Voitto
    RTS

  .tarkistaPB:
    LDA.W PowerBombs
    BNE .onPB
    JSR RI_OnkoSba
    BCS .onPB
    LDA.L RI_LoppuAika
    INC
    STA.L RI_LoppuAika
    CMP.W #45
    BCC .paluu
    LDA.W #RI_EiPB
    JSL TG_VirheTeksti
    LDA.W #$0006
    JMP RI_Vaiheeseen
  .onPB:
    LDA.W #$0000
    STA.L RI_LoppuAika
  .paluu:
    RTS

RI_Voitto:
    JSR RI_Piilota
    LDA.W #$0024
    JSL QueueSound_Lib2_Max6
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_MaaliSaavutettu
    LDA.W #$0005
    JMP RI_Vaiheeseen

RI_Poissa:
    RTS

RI_Uusinta:
    LDA.L RI_Aika
    CMP.W #!RI_UusintaAika
    BCC +
    JSL TG_UusiYritys
+   RTS
