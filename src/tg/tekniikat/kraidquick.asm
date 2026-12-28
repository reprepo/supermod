; Kraid quick kill: osuma suuhun oikealla hetkellä jättää suun auki, ja Kraid kuolee ennen kuin nousee täyteen korkeuteen.
;
; Kraid alkaa nousta, kun hänen energiansa laskee alle 7/8:n (HandleKraidPhase1). Silloin peli vaihtaa suun käskyn, mutta ei sen
; ajastinta. Jos osuma tulee viimeisen avausasennon aikana, ajastimeen jää karjunnan 64 ruutua, ja suu pysyy auki.
; Ikkuna on siis 10 ruutua: suun käskyosoitin on InstList_Kraid_Roar_3, ja ajastin laskee siinä 10:stä 1:een.
; Neljä superohjusta tai kaksi ohjusta ja kolme superohjusta riittää. Ohjuksilla vasta toinen osuma laukaisee nousun.
; Pomoa ei voi palauttaa alkuun, joten uusi yritys lataa huoneen (asetus pomo, src/tg/pohja.asm).

!KQ_Odotus = 60                         ; ruutuja ennen nousua lattiasta, pelissä 300. Pelin oma esittely käyttää samaa arvoa
!KQ_Leveys = 10
!KQ_Merkki = 12                         ; merkki annetaan näin monta ruutua silmän sammumisen alusta, 20 ruutua ennen suun aukeamista
!KQ_Uusinta = 90                        ; ammusten loputtua huone alkaa alusta tämän ajan päästä. Viimeinen ammus ehtii osua
!KQ_Vasen  = 48                         ; vapaa taso: tämän vasemmalla puolella huone alkaa alusta, kun Kraid on jo noussut

KQ_Vaihe    = !TG_TekniikanMuisti       ; 0 = ensimmäinen ruutu, 1 = taistelu, 2 = nousu alkoi, 3 = kuollut
KQ_EdSuu    = !TG_TekniikanMuisti+2     ; suun käskyosoitin edellisellä ruudulla
KQ_EdAika   = !TG_TekniikanMuisti+4     ; ja sen ajastin
KQ_Noussut  = !TG_TekniikanMuisti+6     ; 1 = Kraid kasvaa täyteen korkeuteen
KQ_Tyhjana  = !TG_TekniikanMuisti+10    ; ruutuja siitä, kun ammukset loppuivat
KQ_Sammuu   = !TG_TekniikanMuisti+8     ; ruutuja siitä, kun Kraidin silmä alkoi sammua. Suu aukeaa heti sen jälkeen

TG_kraidquick:
    %TG_Tekniikka(!Morph, !Charge, 10, 10, 0, KQ_Ruutu, KQ_Ammukset)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "SHOOT KRAID IN THE HEAD",!N_Rivi,"HIT THE OPENING MOUTH",!N_Rivi,"WITH SUPERS",0
  .o2: db "SHOOT KRAID IN THE HEAD",!N_Rivi,"JUMP ON THE SIGNAL",!N_Rivi,"FIRE SUPERS AT THE MOUTH",0
  .o3: db "NO SIGNAL THIS TIME",!N_Rivi,"FIRE AS THE MOUTH OPENS",0
  .o4: db "ONLY FOUR SUPERS",!N_Rivi,"EVERY ONE MUST HIT",0
  .o5: db "TWO MISSILES FIRST",!N_Rivi,"THE SECOND ONE IN TIME",!N_Rivi,"THEN THREE SUPERS",0
KQ_Nyt:    db "JUMP AND FIRE!",0
KQ_Loppu:  db "OUT OF AMMO",0
KQ_Alkuun: db "GO LEFT TO TRY AGAIN",0

KQ_Ohjuksia: dw 10, 10, 2, 0, 2
KQ_Supereita: dw 10, 10, 6, 4, 3

; Myös lähtöviivalla, koska runko antaa siinä tekniikan ammukset.
KQ_Ammukset:
    JSL TG_TasoX
    LDA.W KQ_Ohjuksia,X
    STA.W Missiles
    STA.W MaxMissiles
    LDA.W KQ_Supereita,X
    STA.W SuperMissiles
    STA.W MaxSuperMissiles
    RTL

KQ_Ruutu:
    LDA.L KQ_Vaihe
    BNE +
    INC
    STA.L KQ_Vaihe
    JSL KQ_Ammukset
+   LDA.L KQ_Vaihe
    CMP.W #$0003
    BNE +
    JMP .kamera
+   LDA.L TG_Paluulla
    BNE .paluu
    JSR .ammuksia
    LDA.W Kraid_function
    CMP.W #Function_Kraid_RestrictSamusXPositionToFirstScreen
    BNE .taistelu
    LDA.L TG_Kesken                             ; Kraid odottaa lattian alla, kunnes kello käy: muuten hänet voisi kaataa
    BEQ +                                       ; alkupaikalta ilman tulosta, tai odottaa ennen viivaa ja saada paremman ajan
    LDA.W Kraid_functionTimer
    CMP.W #!KQ_Odotus
    BCC .paluu
+   LDA.W #!KQ_Odotus
    STA.W Kraid_functionTimer
  .paluu:
    RTL

  .taistelu:
    JSL TG_TasoX
    CPX.W #$0000
    BNE +
    JSL KQ_Ammukset                             ; vapaa taso: ammukset eivät lopu
+   LDA.W Enemy_health
    BEQ .kuoli
    LDA.L KQ_Vaihe
    CMP.W #$0002
    BNE +
    JMP .nousee
+   LDA.W Enemy_health
    CMP.L Kraid_maxHealth_7_8
    BMI .osuma
    JSR .merkki
    LDA.W Kraid_instListPointer
    STA.L KQ_EdSuu
    LDA.W Kraid_instructionTimer
    STA.L KQ_EdAika
    RTL

  .kuoli:
    LDA.W #$0003
    STA.L KQ_Vaihe
    LDA.L SK_Kaynnissa
    BNE +
    JSL TG_TasoX
    CPX.W #$0000
    BEQ .paluu                                  ; vapaan tason putkea kasvattaa ajoissa tullut osuma, ei kaato
+   JSL TG_MaaliSaavutettu
    RTL

; Nousu alkoi: kertoo palkissa, missä kohdassa ikkunaa osuma oli.
  .osuma:
    LDA.W #$0002
    STA.L KQ_Vaihe
    LDX.W #!KQ_Leveys
    LDA.L KQ_EdSuu
    CMP.W #InstList_Kraid_Roar_3
    BEQ .ajoissa
    BCS .myohassa
    CMP.W #InstList_Kraid_Roar_2
    BEQ +
    LDA.L KQ_EdAika                             ; suu on vasta alussa: ikkunaan on vielä yksi asento
    CLC
    ADC.W #!KQ_Leveys
    BRA ++
+   LDA.L KQ_EdAika
++  EOR.W #$FFFF
    INC
    JSL TG_Ohi
    RTL
  .myohassa:
    LDA.W #64+!KQ_Leveys
    SEC
    SBC.L KQ_EdAika
    JSL TG_Ohi
    RTL
  .ajoissa:
    LDA.W #!KQ_Leveys
    SEC
    SBC.L KQ_EdAika
    JSL TG_Onnistui
    RTL

  .nousee:
    LDA.L KQ_Noussut
    BNE .vapaa
    LDA.W Kraid_function
    CMP.W #Function_Kraid_KraidGetsBig_BreakCeilingIntoPlatforms
    BNE .paluu2
    JSL TG_TasoX
    CPX.W #$0000
    BNE .alusta
    LDA.W #$0001
    STA.L KQ_Noussut
    LDA.W #KQ_Alkuun
    JSL TG_VirheTeksti
  .paluu2:
    RTL
  .vapaa:                                       ; Kraidin voi kaataa myös tavallisesti, joten ovelle pääsee ilman tekniikkaa
    LDA.W SamusXPosition
    CMP.W #!KQ_Vasen
    BCS .paluu2
  .alusta:
    JSL TG_UusiYritys
    RTL

; Ilman ammuksia osumaa ei enää tule. Jos nousu on jo alkanut, huone alkaa alusta Kraidin kasvaessa.
  .ammuksia:
    LDA.L KQ_Vaihe
    CMP.W #$0001
    BNE +
    LDA.L TG_Kesken
    BEQ +
    LDA.W Missiles
    ORA.W SuperMissiles
    BEQ ++
+   LDA.W #$0000
    STA.L KQ_Tyhjana
    RTS
++  LDA.L KQ_Tyhjana
    INC
    STA.L KQ_Tyhjana
    CMP.W #!KQ_Uusinta
    BNE +
    JSL TG_UusiYritys
    RTS
+   CMP.W #!KQ_Uusinta/3
    BNE +
    LDA.W #KQ_Loppu
    JSL TG_VirheTeksti
+   RTS

  .kamera:                                      ; peli vapauttaa kameran vasta kasvaessa, joten oikea ovi jäisi kuvan ulkopuolelle
    LDA.L SK_Kaynnissa                          ; sekoituksessa Kraidin kaato päättää huoneen: kamera aukeaa ovelle
    BNE +
    JSL TG_TasoX                                ; vapaalla tasolla ei ole maalia, joten viiva ei aloita alusta
    CPX.W #$0000
    BNE +
    LDA.W SamusXPosition
    CMP.W #!KQ_Vasen
    BCC .alusta
+   LDA.W Kraid_function
    CMP.W #Function_Kraid_FadeInRegularBG_SetToDead_KraidWasAlive
    BNE .paluu3
    LDA.L SK_Kaynnissa
    BNE +
    JSL TG_TasoX
    CPX.W #$0000
    BNE +
    LDA.W #KQ_Alkuun
    JSL TG_Palaute
+
    LDA.W #$0202
    STA.L Scrolls
    LDA.W #$0101
    STA.L Scrolls+2
  .paluu3:
    RTL

; Tasot 1 ja 2: merkki niin ajoissa, että siihen ehtii reagoida. Ammus lentää 12 ruutua, ja hypystä suun korkeudelle kestää 12.
  .merkki:
    LDA.W Kraid_function
    CMP.W #Function_Kraid_KraidShot_UnglowEye
    BEQ +
    LDA.W #$0000
    STA.L KQ_Sammuu
    RTS
+   LDA.L KQ_Sammuu
    INC
    STA.L KQ_Sammuu
    CMP.W #!KQ_Merkki
    BNE +
    JSL TG_TasoX
    CPX.W #2*2
    BCS +
    LDA.W #KQ_Nyt
    JSL TG_Palaute
+   RTS
