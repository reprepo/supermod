; tila 1536
; Botwoon X-factor & D-factor: Wave-erikoishyökkäys (Charge + Wave + Power Bomb valittuna) ajoitetaan Botwoonin
; ensimmäiseen ulostuloon vasemmasta yläreiästä (x=64, y=112).
;
; Pelissä Botwoon odottaa $0100 (256) ruutua ja ui suoraan reikään 0: pää tulee näkyviin ja haavoittuvaksi aina samalla
; ruudulla lähdöstä (mitattu pelissä: ruutu 288 lähtöviivalta, 32 ruutua initTimerin loputtua).
; Wave SBA (X-factor) laukeaa 120 ruudun latauksesta: neljä palloa (300 vahinkoa kukin, yht. 1200) syntyy ±128 px päähän
; Samuksesta ja kohtaa hänen kohdallaan 31 ruudun päästä. Kun Samus hyppää reiän 0 korkeudelle juuri ennen laukaisua ja
; väistää sivulle (D-factor), kaikki 4 palloa osuvat Botwoonin päähän samalla ruudulla 7 ruudun ikkunassa kaikilla 4
; satunnaisella reitillä ilman että Samus ottaa vahinkoa, ja aseet vapautuvat heti 6 superohjuksen viimeistelyä varten.
;
; Pelin oma kuolinsekvenssi (seinän murtuminen ja voittolippu) estetään, jotta huone ja Maridian tila säilyvät puhtaina.

!BO_Kunto       = 3000
!BO_Odotus      = $0100                 ; Botwoonin alkuperäinen initTimer (256 ruutua)
!BO_IkkunaAlku  = 260                   ; 4-osuman X-factorin laukaisuruudun ikkuna lähtöviivalta (mitattu 260..266, 7 ruutua)
!BO_IkkunaLev   = 7
!BO_Merkki      = 134                   ; latausmerkki 6 ruutua ennen ikkunan alkua (140..146)
!BO_UlosRaja    = 315                   ; tähän mennessä X-factorin on oltava osunut (26 ruutua ulostulosta f=289)
!BO_ArvioViive  = 40                    ; ruutuja laukaisusta ennen osumien lopullista arviota
!BO_UusintaAika = 75                    ; ruutuja palautteen näyttämiseen ennen uutta yritystä
!BO_Tyhjana     = 90                    ; taso 4: ruutuja superohjusten loppumisesta (viimeinen ehtii osua)

BO_Vaihe      = !TG_TekniikanMuisti     ; 0 = alustus, 1 = odottaa viivaa, 2 = X-factor, 3 = viimeistely (t4), 4 = poissa, 5 = uusinta
BO_Aika       = !TG_TekniikanMuisti+2   ; ruutuja vaiheen alusta
BO_Laukaisu   = !TG_TekniikanMuisti+4   ; ruutu (BO_Aika), jolla Wave SBA laukesi (0 = ei vielä)
BO_SbaVahinko = !TG_TekniikanMuisti+6   ; SBA-osumien yhteenlaskettu vahinko (0..1200)
BO_EdKunto    = !TG_TekniikanMuisti+8   ; Botwoonin edellisen ruudun kunto
BO_OsumaSamus = !TG_TekniikanMuisti+10  ; 1 = Samus otti vahinkoa X-factor-vaiheessa (D-factor taso 3)
BO_LoppuAika  = !TG_TekniikanMuisti+12  ; taso 4: ruutuja superohjusten loppumisesta
BO_AlkuPB     = !TG_TekniikanMuisti+14  ; Power Bombien määrä yrityksen alussa

TG_botwoon:
    %TG_Tekniikka(!Morph|!Varia|!Gravity|!HiJump, !Charge|!Wave, 0, 0, 10, BO_Ruutu, BO_Yritys)
    dw .o1, .o2, .o3, .o4, 0
  .o1: db "SELECT POWER BOMBS. HOLD ",!N_Ammu,!N_Rivi,"ON SIGNAL, JUMP AT TOP",!N_Rivi,"LEFT HOLE BEFORE IT FIRES",0
  .o2: db "HIT ALL 4 X-FACTOR ORBS.",!N_Rivi,"HOLD ",!N_Ammu," ON THE SIGNAL AND",!N_Rivi,"JUMP AT THE TOP LEFT HOLE",0
  .o3: db "D-FACTOR: NO SIGNAL AND",!N_Rivi,"NO DAMAGE. HIT ALL 4 ORBS",!N_Rivi,"AND DODGE AWAY FROM HOLE",0
  .o4: db "FULL KILL: 4 X-FACTOR HITS",!N_Rivi,"NO SIGNAL. FINISH HIM WITH",!N_Rivi,"7 SUPER MISSILES",0
BO_LataaNyt:    db "CHARGE NOW!",0
BO_Viimeistele: db "4 HITS! FINISH WITH SUPERS",0
BO_Vahinko:     db "TOOK DAMAGE - DODGE AWAY",0
BO_EiSba:       db "HOLD ",!N_Ammu," WITH POWER BOMB",0
BO_EiSupereita: db "OUT OF SUPERS",0
BO_Osumat:                              ; 24 tavua kukin
    db "MISSED - JUMP AT HOLE  ",0
    db "HITS 1 - JUMP AT HOLE  ",0
    db "HITS 2 - JUMP AT HOLE  ",0
    db "HITS 3 - JUMP AT HOLE  ",0

BO_PBMaara:     dw 10, 10, 10, 1
BO_SuperMaara:  dw 0, 0, 0, 7

BO_Yritys:
    JSL BO_Ammukset
    LDA.W #!BO_Odotus
    STA.L Botwoon_initTimer
    LDA.W #!BO_Kunto
    STA.W Enemy_health
    STA.L BO_EdKunto
    LDA.W #$0000
    STA.L BO_Laukaisu
    STA.L BO_SbaVahinko
    STA.L BO_OsumaSamus
    STA.L BO_LoppuAika
    STA.L TGP_Auki
    LDA.W #$0002
    JSR BO_Vaiheeseen
    RTL

BO_Ammukset:
    JSL TG_TasoX
    LDA.W BO_PBMaara,X
    STA.W PowerBombs
    STA.W MaxPowerBombs
    STA.L BO_AlkuPB
    LDA.W BO_SuperMaara,X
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

BO_Vaiheeseen:
    STA.L BO_Vaihe
    LDA.W #$0000
    STA.L BO_Aika
    RTS

; Piilottaa Botwoonin ja sen vartalon ilman pelin omaa kuolinsekvenssiä (ei murtuvaa seinää eikä voittolippua).
BO_Piilota:
    LDA.W #$0000
    STA.L Botwoon_deathFlag
    STA.L Botwoon_bodyDeathFlag
    INC
    STA.W Enemy_health
    LDA.W #Function_Botwoon_Initial
    STA.W Botwoon_function
    LDA.W #$7FFF
    STA.L Botwoon_initTimer
    LDA.W #InstList_Botwoon_Hide
    STA.W Enemy_instList
    LDA.W Enemy_properties
    ORA.W #$0500
    STA.W Enemy_properties
    JSL Clear_Enemy_Projectiles                 ; vartalo ja ilmassa olevat sylkyt pois
    RTS

; C = 1, jos jokin Samuksen ammus (slotit 0..3) on aito Wave SBA -pallo (X-factor).
BO_OnkoSba:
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

; Estä pelin oma kuolinsekvenssi (seinän murtuminen) jos Botwoon kuolee X-factor-vaiheessa.
BO_TarkistaKuolema:
    LDA.W Enemy_health
    BEQ .kuoli
    LDA.L Botwoon_deathFlag
    ORA.L Botwoon_bodyDeathFlag
    BNE .kuoli
    CLC
    RTS
  .kuoli:
    JSR BO_Piilota
    LDA.W #$0005
    JSR BO_Vaiheeseen
    SEC
    RTS

BO_Ruutu:
    LDA.L BO_Vaihe
    BEQ +
    LDA.W TimeIsFrozenFlag
    BNE .palaa
+   LDA.L BO_Vaihe
    ASL
    TAX
    JSR.W (.vaiheet,X)
    LDA.L BO_Aika
    INC
    STA.L BO_Aika
  .palaa:
    RTL
  .vaiheet:
    dw BO_Alustus, BO_Odottaa, BO_Taistelu, BO_Viimeistely, BO_Poissa, BO_Uusinta

BO_Alustus:
    JSL BO_Ammukset
    LDA.L TG_Paluulla
    BEQ .odota
    JSR BO_Piilota
    LDA.W #$0001
    STA.L TGP_Auki
    LDA.W #$0101
    STA.L Scrolls
    LDA.W #$0004
    JMP BO_Vaiheeseen
  .odota:
    LDA.W #$0001
    JMP BO_Vaiheeseen

BO_Odottaa:
    LDA.W #!BO_Odotus
    STA.L Botwoon_initTimer
    LDA.W #Function_Botwoon_Initial
    STA.W Botwoon_function
    LDA.W #$0001                                ; vain vasen ruutu näkyy taistelussa
    STA.L Scrolls
    RTS

BO_Taistelu:
    LDA.W #$0001
    STA.L Scrolls
    ; Ajoitusmerkki tasoilla 1 ja 2
    JSL TG_TasoX
    CPX.W #$0004
    BCS +
    LDA.L BO_Aika
    CMP.W #!BO_Merkki
    BNE +
    LDA.W #BO_LataaNyt
    JSL TG_Palaute
+   ; Seuraa ottiko Samus vahinkoa (D-factor taso 3)
    LDA.W Energy
    CMP.W MaxEnergy
    BCS +
    LDA.W #$0001
    STA.L BO_OsumaSamus
+   ; Tunnista aito Wave SBA:n laukaisu (PowerBombs väheni JA SBA-ammus ilmestyi, ei Morph Ball PB)
    LDA.L BO_Laukaisu
    BNE .laukaisuTapahtui
    LDA.W PowerBombs
    CMP.L BO_AlkuPB
    BCS .eiLaukaisua
    STA.L BO_AlkuPB
    JSR BO_OnkoSba
    BCC .eiLaukaisua
    LDA.L BO_Aika
    BNE +
    INC                                         ; varmista että BO_Laukaisu != 0
+   STA.L BO_Laukaisu
    BRA .laukaisuTapahtui

  .eiLaukaisua:
    LDA.W Enemy_health
    STA.L BO_EdKunto
    JSR BO_TarkistaKuolema
    BCS .paluu
    LDA.L BO_Aika
    CMP.W #!BO_UlosRaja
    BCC .paluu
    LDA.W #BO_EiSba
    JSL TG_VirheTeksti
    LDA.W #$0005
    JMP BO_Vaiheeseen

  .laukaisuTapahtui:
    ; Laske vain SBA-ammusten aikana tulleet >= 300 vahingot (300/pallo)
    LDA.L BO_EdKunto
    SEC
    SBC.W Enemy_health
    BEQ .tarkistaValmis
    BMI .paivitaKunto
    CMP.W #300
    BCC .paivitaKunto
    PHA
    JSR BO_OnkoSba
    PLA
    BCC .paivitaKunto
    CLC
    ADC.L BO_SbaVahinko
    CMP.W #1200
    BCC +
    LDA.W #1200
+   STA.L BO_SbaVahinko
  .paivitaKunto:
    LDA.W Enemy_health
    STA.L BO_EdKunto

  .tarkistaValmis:
    LDA.L BO_SbaVahinko
    CMP.W #1200
    BCS .neljaOsumaa
    JSR BO_TarkistaKuolema
    BCS .paluu
    LDA.L BO_Aika
    CMP.W #!BO_UlosRaja
    BCC .paluu
    SEC
    SBC.L BO_Laukaisu
    CMP.W #!BO_ArvioViive
    BCC .paluu
    JMP .alleNelja
  .paluu:
    RTS

  .neljaOsumaa:
    JSL TG_TasoX
    CPX.W #2*2                                  ; taso 3 = D-factor: ei saa ottaa vahinkoa
    BNE .hyvaksy4
    LDA.L BO_OsumaSamus
    BEQ .hyvaksy4
    LDA.W #BO_Vahinko
    JSL TG_VirheTeksti
    LDA.W #$0005
    JMP BO_Vaiheeseen

  .hyvaksy4:
    CPX.W #3*2                                  ; taso 4 = jatka viimeistelyyn Super Missileillä
    BEQ .taso4Jatkaa
    CPX.W #$0000                                ; taso 1 = vapaa putki
    BNE .taso2Tai3Voitto
    LDA.L BO_Laukaisu
    SEC
    SBC.W #!BO_IkkunaAlku
    LDX.W #!BO_IkkunaLev
    JSL TG_Onnistui
    JSR BO_Piilota
    LDA.L TG_Maalissa                           ; sekoituksessa yksi onnistuminen avaa oven: älä aloita uutta yritystä
    BEQ +
    LDA.W #$0004
    JMP BO_Vaiheeseen
+   LDA.W #$0005
    JMP BO_Vaiheeseen

  .taso2Tai3Voitto:
    LDA.L BO_Laukaisu
    SEC
    SBC.W #!BO_IkkunaAlku
    BPL +
    LDA.W #$0000
+   CMP.W #!BO_IkkunaLev
    BCC +
    LDA.W #!BO_IkkunaLev-1
+   LDX.W #!BO_IkkunaLev
    JSL TG_Ajoitus
    JSR BO_Voitto
    RTS

  .taso4Jatkaa:
    LDA.W #BO_Viimeistele
    JSL TG_Palaute
    LDA.W #$0003
    JMP BO_Vaiheeseen

  .alleNelja:
    ; Jos laukaisu oli ikkunan ulkopuolella, näytä EARLY / LATE palkilla vaikka 1-3 palloa olisi hipaissut
    LDA.L BO_Laukaisu
    SEC
    SBC.W #!BO_IkkunaAlku
    BMI .palkkiOhi
    CMP.W #!BO_IkkunaLev
    BCS .palkkiOhi
    BRA .osuiOsa
  .palkkiOhi:
    LDX.W #!BO_IkkunaLev
    JSL TG_Ohi
    LDA.W #$0005
    JMP BO_Vaiheeseen

  .osuiOsa:
    ; Laske osumien määrä 0..3 (BO_SbaVahinko / 300) ja valitse 24 tavun teksti
    LDY.W #$0000
    LDA.L BO_SbaVahinko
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
    ASL                                         ; * 8
    STA.B DP_Temp12
    ASL                                         ; * 16
    CLC
    ADC.B DP_Temp12                             ; * 24
    CLC
    ADC.W #BO_Osumat
    JSL TG_VirheTeksti
    LDA.W #$0005
    JMP BO_Vaiheeseen

BO_Viimeistely:
    LDA.W #$0001
    STA.L Scrolls
    LDA.W Enemy_health
    BEQ .kaatui
    LDA.L Botwoon_deathFlag
    BNE .kaatui
    LDA.W SuperMissiles
    BNE .onSupereita
    LDA.L BO_LoppuAika
    INC
    STA.L BO_LoppuAika
    CMP.W #!BO_Tyhjana
    BCC .paluu
    LDA.W #BO_EiSupereita
    JSL TG_VirheTeksti
    LDA.W #$0005
    JMP BO_Vaiheeseen
  .onSupereita:
    LDA.W #$0000
    STA.L BO_LoppuAika
  .paluu:
    RTS
  .kaatui:
    JSR BO_Voitto
    RTS

BO_Voitto:
    JSR BO_Piilota
    LDA.W #$0024
    JSL QueueSound_Lib2_Max6
    LDA.W #$0001
    STA.L TGP_Auki
    LDA.W #$0101
    STA.L Scrolls
    JSL TG_MaaliSaavutettu
    LDA.W #$0004
    JMP BO_Vaiheeseen

BO_Poissa:
    LDA.W #$0101
    STA.L Scrolls
    RTS

BO_Uusinta:
    LDA.W Enemy_health
    BEQ .piilota
    LDA.L Botwoon_deathFlag
    ORA.L Botwoon_bodyDeathFlag
    BEQ +
  .piilota:
    JSR BO_Piilota
+   LDA.L BO_Aika
    CMP.W #!BO_UusintaAika
    BCC +
    JSL TG_UusiYritys
+   RTS
