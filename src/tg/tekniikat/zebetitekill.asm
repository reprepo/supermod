; tila 768
; 10-missile Zebetite kill: Zebetitella on 1000 kuntoa, ja ohjus vie 100. Kun se on ruudulla, se paranee +1/ruutu, paitsi viiden
; ruudun ajan osuman jälkeen (Enemy_flashTimer >= 8, jolloin ajetaan tyhjä hurtAI). Ampumalla ohjus ruudun ulkopuolelta ja tuomalla
; Zebetite näkyviin vain osuman ajaksi (< 5 ruutua) se ei ehdi parantua, ja tasan 10 ohjusta riittää.
;
; InitAI_Zebetite lukee tapahtumabitit 3-5 ($7E:D820) ja sijoittaa Zebetite 0:n kohtaan X=$0338, Y=$006F. Kuollessaan se
; kasvattaa Zebetite_destroyedCounteria ja luo uuden Zebetiten, jos laskuri < 4. Asettamalla laskurin 3:ksi kuolema ei luo uutta,
; ja ZK_MerkitseBitti estää tapahtumabittien muuttamisen Training Groundsissa (myös häivytyksen aikana).

!ZK_OffscreenX = $0230                  ; Layer1XPosition < $0230 -> Zebetite 0 on ruudun ulkopuolella

ZK_Kunto  = !TG_TekniikanMuisti+0       ; Zebetiten kunto edellisellä ruudulla
ZK_Parani = !TG_TekniikanMuisti+2       ; 1 = parantumisesta on jo kerrottu tämän laukauksen jälkeen
ZK_Loppu  = !TG_TekniikanMuisti+4       ; ruutuja ilman ohjuksia ja ilman ilmassa olevia ammuksia
ZK_Kuoli  = !TG_TekniikanMuisti+6       ; 1 = tuhoamisesta on jo kerrottu
ZK_Osuma  = !TG_TekniikanMuisti+8       ; 1 = ohjus osui, odottaa ruudulta peruuttamista ennen parantumista

TG_zebetitekill:
    %TG_Tekniikka(!Morph, 0, 10, 0, 0, ZK_Ruutu, ZK_Yritys)
    dw .o1, .o2, .o3
  .o1: db "STAND ON THE MARK. SHOOT",!N_Rivi,"PEEK RIGHT FOR THE HIT",!N_Rivi,"BACK OFF BEFORE IT HEALS",0
  .o2: db "ONLY 10 MISSILES",!N_Rivi,"PEEK RIGHT JUST TO HIT",!N_Rivi,"AND BACK OFF AT ONCE",0
  .o3: db "NO MARK AND A RINKA",!N_Rivi,"DESTROY THE ZEBETITE",!N_Rivi,"WITH ONLY 10 MISSILES",0
ZK_T_Hyva:   db "CLEAN HIT",0
ZK_T_Parani: db "HEALED. BACK OFF SOONER",0
ZK_T_Loppu:  db "OUT OF MISSILES",0
ZK_T_Rikki:  db "ZEBETITE DESTROYED",0

ZK_Yritys:
    LDA.L SRAMMirror_Event
    AND.W #$FFC7                                ; tapahtumabitit 3-5 aina nolliksi
    STA.L SRAMMirror_Event
    LDA.W #$0003
    STA.W Zebetite_destroyedCounter             ; kuollessa 3 -> 4: ei synny uutta Zebetiteä
    LDA.W #1000
    STA.L ZK_Kunto
    LDA.W #$0000
    STA.L ZK_Parani
    STA.L ZK_Loppu
    STA.L ZK_Kuoli
    STA.L ZK_Osuma
    JSL TG_TasoX
    BNE .paluu
    LDA.W MaxMissiles                           ; vapaalla tasolla vähintään 99 ohjusta (myös omilla varusteilla)
    CMP.W #99
    BCS +
    LDA.W #99
    STA.W MaxMissiles
+   STA.W Missiles
  .paluu:
    RTL

ZK_Ruutu:
    LDA.L SRAMMirror_Event
    AND.W #$FFC7
    STA.L SRAMMirror_Event
    LDA.L TG_Paluulla                           ; paluureitillä ja maalissa este ja Rinka pois tieltä
    ORA.L TG_Maalissa
    BEQ +
    JMP .piilota
+   LDA.W Enemy_ID
    CMP.W #EnemyHeaders_Zebetite
    BEQ +
    JMP .kuollut
+   LDA.W #$0003
    STA.W Zebetite_destroyedCounter
    JSL TG_TasoX                                ; vapaalla tasolla ohjukset täyttyvät aina, etteivät lopu kesken
    BNE +
    LDA.W MaxMissiles
    STA.W Missiles
+   LDA.L TG_Kesken
    BNE +
    RTL
+   LDA.W Enemy_health
    CMP.L ZK_Kunto
    BCC .osuma
    BEQ .tarkistaPuhdas
    STA.L ZK_Kunto                              ; kunto nousi: Zebetite ehti parantua
    LDA.W #$0000
    STA.L ZK_Osuma
    LDA.L ZK_Parani
    BNE .ammukset
    LDA.W #$0001
    STA.L ZK_Parani
    LDA.W #ZK_T_Parani
    JSL TG_VirheTeksti
    BRA .ammukset

  .osuma:
    STA.L ZK_Kunto
    LDA.W #$0000
    STA.L ZK_Parani
    LDA.W #$0001
    STA.L ZK_Osuma
    JSL TG_TasoX
    BNE .tarkistaPuhdas
    LDA.W Enemy_health                          ; vapaalla tasolla Zebetite palautuu täyteen, kun kunto loppuu
    BNE .tarkistaPuhdas
    LDA.W #1000
    STA.W Enemy_health
    STA.L ZK_Kunto

  .tarkistaPuhdas:
    LDA.L ZK_Osuma
    BEQ .ammukset
    LDA.W Layer1XPosition                       ; puhdas osuma vasta, kun Zebetite on vieritetty ruudulta ennen parantumista
    CMP.W #!ZK_OffscreenX
    BCS .ammukset
    LDA.W #$0000
    STA.L ZK_Osuma
    JSL TG_TasoX
    BNE .ammukset
    JSL TG_Suoritus
    LDA.W #ZK_T_Hyva
    JSL TG_Palaute
    RTL

  .ammukset:
    JSL TG_TasoX
    BEQ .paluu
    LDA.W Missiles
    BNE .nollaaLoppu
    LDA.W Enemy_health
    BEQ .nollaaLoppu
    LDA.W SamusProjectile_ProjectileCounter     ; 10. ohjus vielä ilmassa
    ORA.W Xray_State                            ; tai X-Ray pysäyttää ruudun
    BNE .nollaaLoppu
    LDA.L ZK_Loppu
    INC
    STA.L ZK_Loppu
    CMP.W #20
    BNE .paluu
    LDA.W #ZK_T_Loppu
    JSL TG_VirheTeksti
    RTL
  .nollaaLoppu:
    LDA.W #$0000
    STA.L ZK_Loppu
    RTL

  .kuollut:
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.L ZK_Kuoli
    BNE .paluu
    LDA.W #$0001
    STA.L ZK_Kuoli
    LDA.W #ZK_T_Rikki
    JSL TG_Palaute
    RTL

  .piilota:
    LDA.W Enemy_properties
    ORA.W #$0200
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40
    ORA.W #$0200
    STA.W Enemy_properties+$40
  .paluu:
    RTL

; Training Groundsissa Zebetiten tuhoaminen ei saa koskaan kirjoittaa SRAMMirror_Event-bittejä 3-5.
ZK_MerkitseBitti:
    PHP
    LDA.L TG_Tila
    BNE .tg
    PLP
    BCC .poista
    TYA
    JML MarkEvent_inA
  .poista:
    TYA
    JML UnmarkEvent_inA
  .tg:
    PLP
    RTL

pushpc
org MarkUnmarkZebetiteDestroyedCounterEvent
    JSL ZK_MerkitseBitti
    RTS
warnpc MarkUnmarkZebetiteDestroyedCounterEvent+5
pullpc
