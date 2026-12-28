; tila 1152
; Phantoon Doppler: monta ohjusta yhteen lentoon.
;
; Phantoon katoaa, kun hän on ottanut lennon aikana 300 vahinkoa eli kolme ohjusta. Osuma kuitenkin pysäyttää hänet kahdeksaksi
; ruuduksi, joten niin kauan kuin uusi ohjus osuu viimeistään 9 ruudun päästä edellisestä, hän ei ehdi kadota. Ohjuksen voi ampua
; vain 10 ruudun välein. Kun Samus kävelee Phantoonia kohti, ohjusten matka lyhenee ja ne osuvat tiheämmin.
; Paikaltaan osuu enintään neljä.
;
; Pelin oma kuolema ja alkunäytös jäävät pois: tekniikka laskee osumat, eikä Phantoonin kunto lopu. Siksi voittolippua ei tule.

!PH_Kunto   = 2500
!PH_X       = 84                        ; lennon alkupaikka: sama, josta hän lähtee pelissä vasemman puolen kuviossa
!PH_Y       = 128
!PH_Tauko   = 40                        ; ruutuja piilossa kierrosten välissä
!PH_Merkki  = 192                       ; lennon ruutu, jolla merkki annetaan. Viisi osumaa vaatii lähdön ruudulla 200-222
!PH_Silma   = 60                        ; taso 4: ruutuja silmän aukeamiseen, pelin lyhin. Silloin hän on aina samassa paikassa
!PH_Ikkuna  = 60                        ; ja ruutuja, jotka silmä on auki. Pelissä 15, 30 tai 60
!PH_Vapaa   = 5                         ; vapaa taso: näin monta osumaa kasvattaa putkea

PH_Vaihe    = !TG_TekniikanMuisti       ; 0 = odottaa lähtöviivaa, 1 = ilmestyy, 2 = lentää, 3 = häipyy, 4 = läpäisty
PH_Osumat   = !TG_TekniikanMuisti+2     ; ohjuksia tällä lennolla
PH_EdKunto  = !TG_TekniikanMuisti+4
PH_Aika     = !TG_TekniikanMuisti+6     ; ruutuja vaiheen alusta
PH_Auki     = !TG_TekniikanMuisti+8     ; taso 4: silmä on jo auennut tällä kierroksella
PH_EdOhjukset = !TG_TekniikanMuisti+10  ; ohjuksia ennen seuraavaa laskettavaa osumaa

TG_phantoon:
    %TG_Tekniikka(!Morph, 0, 20, 0, 0, PH_Ruutu, PH_Yritys)
    dw .o1, .o2, .o3, .o4, 0
  .o1: db "SELECT MISSILES. STAY LEFT",!N_Rivi,"ON THE SIGNAL WALK AT HIM",!N_Rivi,"AND FIRE IN A STEADY BEAT",0
  .o2: db "FIVE HITS IN ONE FLIGHT",!N_Rivi,"WALK AT HIM ON THE SIGNAL",!N_Rivi,"AND KEEP A STEADY BEAT",0
  .o3: db "FIVE HITS IN ONE FLIGHT",!N_Rivi,"NO SIGNAL THIS TIME",!N_Rivi,"HE RETURNS FROM THE RIGHT",0
  .o4: db "LIKE THE REAL FIGHT",!N_Rivi,"AIM UP AT THE OPEN EYE",!N_Rivi,"THEN FIVE HITS IN FLIGHT",0
PH_Nyt:    db "WALK AND FIRE!",0
PH_Ohi:    db "HIT THE EYE WHEN IT OPENS",0
PH_Liikaa: db "TOO MANY HITS AT THE EYE",0
PH_Tulokset:                            ; seitsemän tavua kukin
    db "HITS 0",0,"HITS 1",0,"HITS 2",0,"HITS 3",0,"HITS 4",0,"HITS 5",0,"HITS 6",0,"HITS 7",0,"HITS 8",0

PH_Tavoitteet: dw !PH_Vapaa, 5, 5, 5

; Lähtöviiva: ensimmäinen lento alkaa.
PH_Yritys:
    JSR PH_Esiin
    RTL

PH_Ruutu:
    LDA.L PH_Vaihe
    BEQ +
    LDA.W TimeIsFrozenFlag
    BNE .palaa
+   LDA.L PH_Aika
    INC
    STA.L PH_Aika
    LDA.L PH_Vaihe
    ASL
    TAX
    JSR.W (.vaiheet,X)
  .palaa:
    RTL
  .vaiheet:
    dw PH_Odottaa, PH_Ilmestyy, PH_Lentaa, PH_Haipyy, PH_Lapi

; Ennen viivaa: pelin oma alkunäytös ei ala.
PH_Odottaa:
    LDA.L PH_Aika
    DEC
    CMP.W #$0002
    BCS +
    JSL TG_PomonTausta
+
    LDA.W #Function_Phantoon_FightIntro_SpawnCircleOfFlames
    STA.W Phantoon_function
    LDA.W #$0002
    STA.W Phantoon_functionTimer
    RTS

; Phantoon tulee näkyviin lennon alkupaikalla täysissä voimissa. Jokainen lento on oma yrityksensä, joten kello alkaa nollasta.
PH_Esiin:
    LDA.L TG_LoppuKello
    BNE +
    STA.L TG_Aika
+   LDA.W MaxEnergy
    STA.W Energy
    LDA.W #!PH_Kunto
    STA.W Enemy_health
    STA.L PH_EdKunto
    LDA.W MaxMissiles
    STA.W Missiles
    LDA.W #!PH_X
    STA.W Enemy_XPosition
    LDA.W #!PH_Y
    STA.W Enemy_YPosition
    STZ.W Enemy_XSubPosition
    STZ.W Enemy_YSubPosition
    STZ.W Phantoon_fadeCompleteFlag
    STZ.W Phantoon_paletteChangeNumerator
    LDA.W #$0001
    STA.W Phantoon_semiTransparencyHDMAObjectControl
    LDA.W LayerBlending_PhantoonSemiTransparencyFlag
    ORA.W #$4000
    STA.W LayerBlending_PhantoonSemiTransparencyFlag
    LDA.W Enemy_properties
    ORA.W #$0400                                ; ammukset eivät osu
    STA.W Enemy_properties
    LDA.W #InstList_Phantoon_Body_Invulnerable
    LDY.W #InstList_Phantoon_Eye_Closed
    JSR PH_Kuva
    JSL TG_TasoX
    CPX.W #3*2
    BNE +
    LDA.W #$0030                                ; pelin oma vasen alkupaikka. Peli arpoo myös puolen ja suunnan, mutta vain tästä
    STA.W Enemy_XPosition                       ; lento palaa samaa rataa kuin muilla tasoilla ja silmä on vinon laukauksen tiellä
    LDA.W #$0060
    STA.W Enemy_YPosition
    LDA.W #$018F
    STA.W Phantoon_movementIndex
    LDA.W #$0001
    STA.W Phantoon_speed
    STZ.W Phantoon_subSpeed
    STZ.W Phantoon_movementFlags
    STZ.W Phantoon_reversedMovementFlag
    STZ.W Phantoon_fadeCounter
    LDA.W #!PH_Silma
    STA.W Enemy_var0+$40
+   LDA.W #Function_Phantoon_HidingBeforeFigure8_FadingIn
    STA.W Phantoon_function
    LDA.W #$0000
    STA.L PH_Osumat
    STA.L PH_Auki
    INC
; A = uusi vaihe.
PH_Vaiheeseen:
    STA.L PH_Vaihe
    LDA.W #$0000
    STA.L PH_Aika
    RTS

; A = vartalon ja Y = silmän käskylista.
PH_Kuva:
    STA.W Enemy_instList
    STY.W Enemy_instList+$40
    LDA.W #$0001
    STA.W Enemy_instTimer
    STA.W Enemy_instTimer+$40
    RTS

PH_Ilmestyy:
    JSL TG_TasoX
    CPX.W #3*2
    BEQ .kuviosta
    LDA.W Phantoon_function
    CMP.W #Function_Phantoon_Figure8_Moving
    BNE .paluu
    LDA.W Enemy_properties
    AND.W #$FBFF
    STA.W Enemy_properties
    STZ.W Phantoon_roundDamage
    LDA.W #Function_Phantoon_Figure8_SwoopingTriggered ; lento alkaa kuten silmään osuneen laukauksen jälkeen
    STA.W Phantoon_function
  .lentoon:
    LDA.W #!PH_Kunto
    STA.W Enemy_health
    STA.L PH_EdKunto
    LDA.W Missiles
    STA.L PH_EdOhjukset
    LDA.W #$0002
    JMP PH_Vaiheeseen
  .paluu:
    RTS

; Taso 4: pelin oma kahdeksikko. Lento alkaa, kun ohjus on osunut silmään.
  .kuviosta:
    LDA.W #!PH_Kunto                            ; kunto ei lopu silmävaiheessakaan (omat varusteet)
    STA.W Enemy_health
    LDA.W Phantoon_function
    CMP.W #Function_Phantoon_Swooping_Opaque
    BEQ .lentoon
    LDX.W #PH_Liikaa
    CMP.W #Function_Phantoon_Swooping_FadeOut   ; kolme ohjusta silmään lopettaa kierroksen ilman lentoa
    BEQ .virhe
    LDX.W #PH_Ohi
    CMP.W #Function_Phantoon_FlameRain_ShowPhantoon ; silmä sulkeutui: pelissä alkaisi liekkisade
    BCS .virhe
    CMP.W #Function_Phantoon_Figure8_VulnerableWindow
    BNE .paluu
    LDA.L PH_Auki
    BNE .paluu
    INC
    STA.L PH_Auki
    LDA.W #!PH_Ikkuna
    STA.W Phantoon_functionTimer
    RTS
  .virhe:
    JSR PH_Pois
    TXA
    JSL TG_VirheTeksti
    LDA.W #$0003
    JMP PH_Vaiheeseen

; Phantoon muuttuu aineettomaksi ja häipyy näkyvistä.
PH_Pois:
    LDA.W #Function_Phantoon_Swooping_FadeOut
    STA.W Phantoon_function
    LDA.W LayerBlending_PhantoonSemiTransparencyFlag
    ORA.W #$4000
    STA.W LayerBlending_PhantoonSemiTransparencyFlag
    LDA.W Enemy_properties
    ORA.W #$0400                                ; aineeton: ei vahingoita Samusta eikä ota osumia
    STA.W Enemy_properties
    LDA.W #InstList_Phantoon_Body_Invulnerable
    LDY.W #InstList_Phantoon_Eye_Close
    JSR PH_Kuva
    STZ.W Phantoon_fadeCompleteFlag
    STZ.W Phantoon_roundDamage
    RTS

PH_Lentaa:
    JSL TG_TasoX
    LDA.L PH_EdKunto
    SEC
    SBC.W Enemy_health
    PHA
    LDA.W #!PH_Kunto                            ; kunto ei lopu koskaan (omat varusteet eivät tapa Phantoonia)
    STA.W Enemy_health
    STA.L PH_EdKunto
    PLA
    CMP.W #100                                  ; vain tavallinen ohjus (100 vahinkoa) ja ammuttu ohjus
    BNE .eiOsumaa
    LDA.W Missiles
    CMP.L PH_EdOhjukset
    BCS .eiOsumaa
    LDA.L PH_EdOhjukset
    DEC
    STA.L PH_EdOhjukset
    LDA.L PH_Osumat
    INC
    STA.L PH_Osumat
    CPX.W #$0000
    BEQ .eiOsumaa
    CMP.W PH_Tavoitteet,X
    BNE .eiOsumaa
    JSL TG_MaaliSaavutettu
    LDA.W #$0001
    STA.L TGP_Auki
  .lapi:
    JSR PH_Pois
    LDA.W #$0004
    JMP PH_Vaiheeseen
  .eiOsumaa:
    LDA.L PH_Aika
    CMP.W #!PH_Merkki
    BNE +
    CPX.W #2*2
    BCS +
    LDA.W #PH_Nyt
    JSL TG_Palaute
+   LDA.W Phantoon_function
    CMP.W #Function_Phantoon_Swooping_Opaque
    BEQ .paluu
    CMP.W #Function_Phantoon_Figure8_SwoopingTriggered
    BNE .loppu
  .paluu:
    RTS
  .loppu:                                       ; lento loppui: tulos ja uusi yritys samalta paikalta
    JSL TG_TasoX
    LDA.L PH_Osumat
    CMP.W #$0009
    BCC +
    LDA.W #$0008
+   STA.B DP_Temp12
    ASL
    ASL
    ASL
    SEC
    SBC.B DP_Temp12
    CLC
    ADC.W #PH_Tulokset
    CPX.W #$0000
    BNE .virhe
    CMP.W #PH_Tulokset+(7*!PH_Vapaa)
    BCC .virhe
    JSL TG_Palaute
    JSL TG_Suoritus
    BRA +
  .virhe:
    JSL TG_VirheTeksti
+   JSL TG_TasoX
    CPX.W #$0000
    BNE .haipyy
    LDA.W #$0001                                ; vapaalla tasolla ovelle pääsee ensimmäisen lennon jälkeen
    STA.L TGP_Auki
    LDA.L TG_Maalissa                           ; sekoituksessa vapaa taso on läpäisty: pomo jää piiloon
    BNE .lapi
  .haipyy:
    LDA.W #$0003
    JMP PH_Vaiheeseen

PH_Haipyy:
    JSR PH_Piiloon
    BCC .paluu
    LDA.L PH_Aika
    CMP.W #!PH_Tauko
    BCC .paluu
    JMP PH_Esiin
  .paluu:
    RTS

; Läpäisyn jälkeen hän jää piiloon.
; C = 1, kun Phantoon on häipynyt. Hän pysyy piilossa, kunnes PH_Esiin kutsutaan. Vaiheen aika alkaa häipymisestä.
PH_Lapi:
PH_Piiloon:
    LDA.W Phantoon_function
    CMP.W #Function_Phantoon_HidingBeforeFigure8_Hiding
    BEQ +
    LDA.W #$0000
    STA.L PH_Aika
    CLC
    RTS
+   LDA.W #$0002
    STA.W Phantoon_functionTimer
    SEC
    RTS
