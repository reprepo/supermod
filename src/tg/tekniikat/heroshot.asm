; tila 640
; Hero shot: ammus poistuu, kun se on yli 64 pikseliä kuvan ulkopuolella. Samus juoksee laukauksensa perässä, jotta kamera pitää sen
; kuvassa ja se osuu kauas. Paikaltaan se kantaa noin 240 pikseliä, juosten 428 ja Speed Boosterilla 569.
;
; Taulu on osuttava kaukaa: laukauksen lähtöpaikka muistetaan, ja matkan on oltava vähintään tason raja.

!HS_Osuu = 12                   ; ammus osuu tauluun, kun etäisyys on enintään näin monta pikseliä kumpaankin suuntaan

HS_Vaihe  = !TG_TekniikanMuisti+0        ; 1 = lähtöviiva on ylitetty
HS_Tyypit = !TG_TekniikanMuisti+2        ; 5 sanaa: 0 = ei ammusta, 1 = lentää, 2 = osui seinään
HS_X      = !TG_TekniikanMuisti+12       ; 5 sanaa: lähtöpaikka
HS_Y      = !TG_TekniikanMuisti+22       ; 5 sanaa
HS_Odota  = !TG_TekniikanMuisti+32       ; ruutuja, jotka osuttu taulu vielä näkyy

TG_heroshot:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, HS_Ruutu, HS_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "SHOOT AS YOU RUN",!N_Rivi,"KEEP RUNNING ",!N_Juoksu," AFTER IT",!N_Rivi,"SO THE SHOT STAYS IN VIEW",0
  .o2: db "SHOOT AT FULL SPEED",!N_Rivi,"AND RUN AFTER THE SHOT",0
  .o3: db "USE THE SPEED BOOSTER",!N_Rivi,"SHOOT WITHOUT STOPPING",0
  .o4: db "JUMP DOWN THE SHAFT",!N_Rivi,"SHOOT ",!N_Alas," HALFWAY DOWN",0

; Vähimmäismatka tasoittain
HS_Matkat:   dw 300, 330, 450, 300

HS_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L TGP_Taulut
    STA.L HS_Odota
    INC
    STA.L HS_Vaihe
    STA.L TGP_Esilla
    JSL TG_PoistaSateet                         ; ennen viivaa ammuttu ei kelpaa
    LDX.W #$0008
    LDA.W #$0000
-   STA.L HS_Tyypit,X
    DEX
    DEX
    BPL -
    RTL

HS_Ruutu:
    LDA.L HS_Vaihe
    BEQ .paluu
    LDA.L HS_Odota
    BEQ .ammukset
    DEC
    STA.L HS_Odota
    BNE .paluu
    JSL TG_TasoX
    CPX.W #0*2
    BNE .paluu
    LDA.W #$0000                                ; vapaa taso: taulu takaisin
    STA.L TGP_Taulut
  .paluu:
    RTL
  .ammukset:
    LDA.L TGP_Taulut
    BNE .paluu
    LDX.W #$0008
  .ammus:
    LDA.W SamusProjectile_Types,X
    BNE +
    LDA.L HS_Tyypit,X
    BEQ .seuraava
    LDY.W #HS_T_Katosi
    DEC
    BEQ ++
    LDY.W #HS_T_Seina
++  LDA.W #$0000                                ; laukaus katosi osumatta
    STA.L HS_Tyypit,X
    LDA.W PoseXDirection                        ; vasemmalla on ovi, jota saa ampua
    AND.W #$00FF
    CMP.W #$0004
    BEQ .seuraava
    PHX
    TYA
    JSL TG_VirheTeksti
    PLX
    BRA .seuraava
+   LDA.L HS_Tyypit,X
    BNE +
    LDA.W #$0001                                ; uusi laukaus
    STA.L HS_Tyypit,X
    LDA.W SamusProjectile_XPositions,X
    STA.L HS_X,X
    LDA.W SamusProjectile_YPositions,X
    STA.L HS_Y,X
+   PHX
    LDA.W #!HS_Osuu
    JSL TG_OsututTaulut
    PLX
    BCS .osui
    LDA.W SamusProjectile_Types,X
    AND.W #$0F00
    CMP.W #$0700                                ; räjähdys: osui seinään, lattiaan tai kattoon
    BCC .seuraava
    LDA.W #$0002
    STA.L HS_Tyypit,X
  .seuraava:
    DEX
    DEX
    BPL .ammus
    RTL

  .osui:
    LDA.W SamusProjectile_XPositions,X
    SEC
    SBC.L HS_X,X
    JSR HS_Itseisarvo
    STA.B DP_Temp12
    LDA.W SamusProjectile_YPositions,X
    SEC
    SBC.L HS_Y,X
    JSR HS_Itseisarvo
    CMP.B DP_Temp12
    BCC +
    STA.B DP_Temp12
+   JSL Clear_Projectile
    LDA.W #$0000                                ; ei katoamisen neuvoa seuraavalla ruudulla
    STA.L HS_Tyypit,X
    JSL TG_TasoX
    LDA.B DP_Temp12
    CMP.W HS_Matkat,X
    BCC .lahelta
    LDA.W #$0001
    STA.L TGP_Taulut
    CPX.W #0*2
    BEQ +
    STA.L TGP_Auki
+   LDA.W #60
    STA.L HS_Odota
    JSL TG_Suoritus
    RTL
  .lahelta:
    LDA.W #HS_T_Lahelta
    JSL TG_VirheTeksti
    RTL

HS_Itseisarvo:
    BPL +
    EOR.W #$FFFF
    INC
+   RTS

HS_T_Katosi:  db "THE SHOT WENT OUT OF VIEW",0
HS_T_Seina:   db "THE SHOT MISSED THE TARGET",0
HS_T_Lahelta: db "SHOOT FROM FARTHER AWAY",0
