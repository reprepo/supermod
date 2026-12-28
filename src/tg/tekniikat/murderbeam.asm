; Murder beam: ladattu laukaus vasemmalle, kun kaikki viisi sädettä ovat päällä. Pelillä ei ole yhdistelmälle liikerutiinia, joten säde
; jää paikoilleen, kunnes se jää kuvan ulkopuolelle. Osuma-alue on 144 pikseliä sivuille ja 181 ylös ja alas.
; Muut laukaukset samoilla säteillä kaataisivat pelin tai sotkisivat muistia. Suojat: tg/sateet.asm.
;
; Peli ei anna pitää Spazeria ja Plasmaa yhtä aikaa. Varustesivulla vasen ja A samalla ruudulla saappaiden kohdalla siirtää kohdistimen
; Plasmaan ja kytkee sen, ja silloin Spazeria ei tarkisteta (EquipmentScreen_Main_Boots).
;
; Pelillä ei ole yhdistelmälle myöskään kuvia eikä värejä, joten lataus olisi musta. Ne lainataan Plasman, Icen ja Waven yhdistelmältä.
; Paikoilleen jäävä säde on silti näkymätön: osuman näkee tauluista.
;
; Vaiheen tauluihin on osuttava yhdellä laukauksella.

!MU_Kaikki   = !Charge|!Wave|!Ice|!Spazer|!Plasma
!MU_Lataus   = 60               ; ruutuja täyteen lataukseen
!MU_Lahella  = 20               ; tästä alkaen irrotus lasketaan yritykseksi
!MU_Nakyy    = 45               ; ruutuja, jotka säde näkyy osuman tai hudin jälkeen

MU_Vaihe   = !TG_TekniikanMuisti+0       ; vaiheen osoite taulukossa, 0 = lähtöviivaa ei ole ylitetty
MU_Aika    = !TG_TekniikanMuisti+2       ; ruutuja, jotka säde vielä näkyy
MU_Lataus  = !TG_TekniikanMuisti+4       ; latauslaskuri edellisellä ruudulla
MU_Annettu = !TG_TekniikanMuisti+6       ; 1 = tason säteet on annettu latauksen jälkeen
MU_Vari    = !TG_TekniikanMuisti+8       ; lainatun paletin toinen väri, 0 = ei vielä lainattu
MU_Pomo    = !TG_TekniikanMuisti+10      ; taso 4: 0 = ensimmäinen ruutu, 1 = odottaa viivaa, 2 = taistelu, 3 = voitto
MU_Kunto   = !TG_TekniikanMuisti+12      ; pään kunto edellisellä ruudulla
MU_Loppu   = !TG_TekniikanMuisti+14      ; ruutuja voitosta listaan

TG_murderbeam:
    %TG_Tekniikka(!HiJump, !MU_Kaikki, 0, 0, 0, MU_Ruutu, MU_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "FACE LEFT AND HOLD ",!N_Ammu,!N_Rivi,"LET GO WHEN FULLY CHARGED",!N_Rivi,"IT HITS ALL AROUND YOU",0
  .o2: db "CROSS THE LINE AND PAUSE",!N_Rivi,"AT BOOTS PRESS ",!N_Vasen,"A TOGETHER",!N_Rivi,"TO USE SPAZER AND PLASMA",0
  .o3: db "ONE BEAM, BOTH ORBS",!N_Rivi,"SHOOT HALFWAY BETWEEN THEM",0
  .o4: db "PAUSE AT BOOTS AND PRESS",!N_Rivi,!N_Vasen,"A TOGETHER, THEN FIGHT",!N_Rivi,"ONLY MURDER BEAM HURTS",0

; Vaiheiden taulujen bitit. 0 = kaikki tehty.
MU_Tasot: dw MU_Vaiheet1, MU_Vaiheet2, MU_Vaiheet3, 0, 0, MU_Vaiheet3     ; viimeisenä lopputaso
MU_Vaiheet1: dw $003F, 0
MU_Vaiheet2: dw $000F, 0
MU_Vaiheet3: dw $0003, $000C, $0030, 0

MU_Yritys:
    JSR MU_PoistaSateet
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L MU_Aika
    STA.L MU_Lataus
    STA.W SamusProjectile_FlareCounter          ; ennen viivaa ladattu säästäisi latauksen ajan
    JSL TG_TasoX
    CPX.W #3*2
    BNE +
    LDA.W #$0002                                ; Mother Brain alkaa nousta
    STA.L MU_Pomo
    RTL
+   PHX
    JSR MU_AnnaSateet
    PLX
    LDA.W MU_Tasot,X

; A = vaiheen osoite
MU_AloitaVaihe:
    STA.L MU_Vaihe
    TAX
    LDA.W $0000,X
    STA.L TGP_Esilla
    LDA.W #$0000
    STA.L TGP_Taulut
    RTL

; Tasoilla 2 ja 4 ja lopputasolla Plasma on kerätty mutta pois päältä.
MU_AnnaSateet:
    JSL TG_OmatKaytossa
    BNE .paluu
    JSR MU_OnkoTauko
    BNE .paluu
    LDA.W #!MU_Kaikki-!Plasma
    STA.W EquippedBeams
    JSL Load_Beam_Palette_External
  .paluu:
    RTS

; Z = 1, jos tasolla kytketään säteet itse tauolla. A ja X muuttuvat.
MU_OnkoTauko:
    JSL TG_TasoX
    CPX.W #1*2
    BEQ +
    CPX.W #5*2
    BEQ +
    CPX.W #3*2
+   RTS

MU_Ruutu:
    LDA.L MU_Annettu
    BNE +
    INC
    STA.L MU_Annettu
    JSR MU_AnnaSateet
+   JSL TG_LainaaKuvat
    JSL TG_TasoX
    CPX.W #3*2
    BNE +
    JMP MU_Taistelu
+   LDA.L MU_Vaihe
    BEQ .paluu
    LDA.L MU_Aika
    BNE .nakyy
    LDA.L TGP_Auki
    BNE .paluu
    JSR MU_EtsiSade
    BEQ .laukaus
    JSR MU_Neuvo
  .paluu:
    RTL

  .laukaus:
    LDA.W #!MU_Nakyy
    STA.L MU_Aika
    LDA.W #$0000
    STA.L MU_Lataus
    JSR MU_Osumat
    BNE .huti
    JSL TG_Suoritus
    JSR MU_Seuraava
    BNE .paluu
    JSL TG_TasoX
    CPX.W #0
    BEQ .paluu
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .huti:
    LDA.W #MU_T_Huti
    JSL TG_VirheTeksti
    RTL

  .nakyy:
    DEC
    STA.L MU_Aika
    BNE .paluu
    JSR MU_PoistaSateet
    LDA.L TGP_Taulut                            ; huti: sama vaihe alusta
    CMP.L TGP_Esilla
    BNE .sama
    JSR MU_Seuraava
    BNE +
    LDA.L TGP_Auki
    BNE .paluu
+   TXA
    JMP MU_AloitaVaihe
  .sama:
    LDA.L MU_Vaihe
    JMP MU_AloitaVaihe

; X = seuraavan vaiheen osoite, vapaalla tasolla viimeisen jälkeen ensimmäinen. Z = 1, jos vaiheita ei ole enempää.
MU_Seuraava:
    LDA.L MU_Vaihe
    INC
    INC
    TAX
    LDA.W $0000,X
    BNE .paluu
    LDX.W #MU_Vaiheet1
    LDA.W #$0000
  .paluu:
    RTS

; Z = 1 ja X = indeksi, jos murder beam on huoneessa.
MU_EtsiSade:
    LDX.W #$0008
-   LDA.W SamusProjectile_Types,X
    AND.W #$101F
    CMP.W #$101F
    BEQ +
    DEX
    DEX
    BPL -
+   RTS

MU_PoistaSateet:
    LDX.W #$0008
-   LDA.W SamusProjectile_Types,X
    BEQ +
    JSL Clear_Projectile
+   DEX
    DEX
    BPL -
    RTS

; X = säteen indeksi. Merkitsee osutut taulut. Z = 1, jos kaikkiin osui.
MU_Osumat:
    LDA.W SamusProjectile_XPositions,X
    STA.B DP_Temp12
    LDA.W SamusProjectile_YPositions,X
    STA.B DP_Temp14
    LDA.W SamusProjectile_XRadii,X
    AND.W #$00FF
    STA.B DP_Temp16
    LDA.W SamusProjectile_YRadii,X
    AND.W #$00FF
    STA.B DP_Temp18
    LDX.W #$004E
  .taulu:
    LDA.W PLM_IDs,X
    CMP.W #TG_PLM_Taulu
    BNE .ohi
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    LDY.B DP_Temp12
    JSR .etaisyys
    CMP.B DP_Temp16
    BEQ +
    BCS .ohi
+   LDA.W PLM_YBlock
    LDY.B DP_Temp14
    JSR .etaisyys
    CMP.B DP_Temp18
    BEQ +
    BCS .ohi
+   LDA.W PLM_RoomArgs,X
    AND.L TGP_Esilla
    ORA.L TGP_Taulut
    STA.L TGP_Taulut
  .ohi:
    DEX
    DEX
    BPL .taulu
    LDA.L TGP_Taulut
    CMP.L TGP_Esilla
    RTS

; A = taulun sarake tai rivi, Y = säteen paikka. Palauttaa etäisyyden taulun keskeltä.
  .etaisyys:
    ASL #4
    CLC
    ADC.W #8
    STA.B DP_Temp1A
    TYA
    SEC
    SBC.B DP_Temp1A
    BPL +
    EOR.W #$FFFF
    INC
+   RTS

; Miksi säde ei jäänyt paikoilleen: vajaa lataus, puuttuva säde tai väärä suunta.
MU_Neuvo:
    LDA.L MU_Lataus
    TAX
    LDA.W SamusProjectile_FlareCounter
    STA.L MU_Lataus
    BNE .paluu
    LDY.W #MU_T_Lataa
    CPX.W #!MU_Lahella
    BCC .paluu
    CPX.W #!MU_Lataus
    BCC .viesti
    LDY.W #MU_T_Sateet
    LDA.W EquippedBeams
    AND.W #!MU_Kaikki
    CMP.W #!MU_Kaikki
    BNE .sateet
    LDY.W #MU_T_Vasemmalle
  .viesti:
    TYA
    JSL TG_VirheTeksti
  .paluu:
    RTS

; Tasolla 2 ohjepaneeli on jo poissa, kun Plasma pitää kytkeä, joten keino kerrotaan tässä.
  .sateet:
    JSL TG_OmatKaytossa
    BNE .viesti
    JSR MU_OnkoTauko
    BNE .viesti
    LDY.W #MU_T_Kytke
    BRA .viesti

; === Taso 4: seisova Mother Brain ===========================================

!MU_CLEAR = 150                 ; ruutuja voitosta listaan. Sateenkaarisäteen lataus alkaisi aikaisintaan 256 ruudun kuluttua

; Peli rikkoo ensin lasin ja putket. Tässä alku ohitetaan: hän on jo lattian alla ja nousee, kun viiva ylittyy.
MU_Taistelu:
    LDA.L MU_Pomo
    BNE +
    INC
    STA.L MU_Pomo
    JML TG_MBAlusta
+   DEC
    BNE +
    JML TG_MBOdota
+   DEC
    BNE .voitto
    LDA.L MotherBrainBody_form                  ; ennen vaihetta 2 osumat eivät tehoa
    CMP.W #$0002
    BCC .muista
    JSR MU_EtsiSade                             ; vain murder beam vie kuntoa: muuten tason voisi läpäistä tavallisella latauksella
    BEQ .sade
    LDA.L MU_Kunto
    STA.W Enemy_health+$40
    JSR MU_Neuvo
    RTL
  .sade:
    LDA.W #$0000
    STA.L MU_Lataus
    LDA.W Enemy_health+$40
    BNE .muista
    LDA.W #$0003
    STA.L MU_Pomo
    LDA.W #!MU_CLEAR
    STA.L MU_Loppu
    JSL TG_MaaliSaavutettu
    RTL
  .muista:
    LDA.W Enemy_health+$40
    STA.L MU_Kunto
    RTL

  .voitto:
    LDA.L MU_Loppu
    DEC
    STA.L MU_Loppu
    JML TG_MBVoitto

MU_T_Huti:       db "NOT ALL ORBS WERE HIT",0
MU_T_Lataa:      db "CHARGE LONGER",0
MU_T_Sateet:     db "ALL FIVE BEAMS ARE NEEDED",0
MU_T_Kytke:      db "PAUSE, BOOTS, ",!N_Vasen,"A TOGETHER",0
MU_T_Vasemmalle: db "SHOOT STRAIGHT LEFT",0
