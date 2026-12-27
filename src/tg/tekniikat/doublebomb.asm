; Double bomb jump: kaksi pommia kierroksella. Molemmat nostavat, koska seuraava pommi lasketaan heti jokaisen nousun huipulla.
;
; Sama liike kuin bomb jumpissa (bombjump.asm), mutta tahti on nopea. Mitattu pelissä:
; - pommi nostaa 51 ruutua laskemisen jälkeen, ja uusi nousu voi alkaa aikaisintaan 29 ruutua edellisen alusta
; - kun pommi lasketaan 30 ruutua jokaisen nousun alusta, nousut alkavat vuorotellen 29 ja 52 ruudun välein ja nostavat yhteensä
;   41,7 pikseliä. 43 ruutua myöhemmin laskettuna ne nostavat 31,8 ja 44 ruutua 30,2. Yksi pommi kerrallaan nostaa
;   kahdella pommilla vain 12
; Pommi nostaa aina toiseksi seuraavassa nousussa, joten sen viive on kahden nousun välinen aika ilman räjähdyksen 51 ruutua. Palkki
; näyttää viiveen, ja ikkunassa kaksi nousua nostaa noin kaksi laattaa tai enemmän.
; Maalin edessä oleva pylväs aukeaa, kun nopeita nousuja on tarpeeksi peräkkäin: hitaalla tahdilla tai seinähypyillä ei pääse läpi.

!DBJ_Rajahdys = 51              ; ruutuja laskemisesta nousuun
!DBJ_Ensimmainen = 30           ; viive, jolla pommi vielä nostaa: aikaisempi räjähtää kesken edellisen nousun
!DBJ_Leveys  = 14
!DBJ_Laskuri = 8                ; BombTimers, jolla peli tarkistaa osuman
!DBJ_Sivulla = 28               ; kauempana Samus siirtyi tahallaan, esimerkiksi hyllylle
!DBJ_Putosi  = 100              ; näin pian viimeisen nousun jälkeen maahan pudonnut oli vielä yrittämässä
!DBJ_Hiljaa  = 60               ; hukkaan menneen pommin jälkeen seuraava menee usein samasta syystä: vain ensimmäisestä kerrotaan
!DBJ_Hylly   = 48               ; näin paljon lähtöviivaa ylempänä seisova Samus on pylvään edessä

DBJ_EdSuunta = !TG_TekniikanMuisti+0     ; BombJumpDirection edellisellä ruudulla
DBJ_Alku     = !TG_TekniikanMuisti+2     ; TG_Ruudut, jolla viimeisin nousu alkoi
DBJ_EdAlku   = !TG_TekniikanMuisti+4     ; ja sitä edellinen
DBJ_Nousuja  = !TG_TekniikanMuisti+6     ; nousuja maasta lähdön jälkeen
DBJ_Pohja    = !TG_TekniikanMuisti+8     ; Samuksen korkeus lähtöviivalla
DBJ_Kerrottu = !TG_TekniikanMuisti+10    ; 1 = kiinni olevasta pylväästä on jo kerrottu
DBJ_Hukka    = !TG_TekniikanMuisti+12    ; TG_Ruudut, jolla pommi viimeksi meni hukkaan

TG_doublebomb:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, DBJ_Ruutu, DBJ_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "AS A BALL LAY A BOMB ",!N_Ammu,!N_Rivi,"AND ONE MORE AS IT BLOWS",!N_Rivi,"THEN RIGHT AT EVERY PEAK",0
  .o2: db "FASTER THAN A BOMB JUMP",!N_Rivi,"BOMB ",!N_Ammu," RIGHT AT EACH PEAK",!N_Rivi,"A FAST LIFT OPENS THE GATE",0
  .o3: db "FIVE FAST LIFTS IN A ROW",!N_Rivi,"OPEN THE GATE",0
  .o4: db "NINE FAST LIFTS IN A ROW",!N_Rivi,"OPEN THE GATE",!N_Rivi,"STAY OFF THE SPIKES",0
  .o5: db "FIVE FAST LIFTS IN A ROW",!N_Rivi,"OPEN THE GATE",!N_Rivi,"THEN WALL JUMP OUT",0
DBJ_Portti: db "LIFT FASTER TO OPEN THE GATE",0
DBJ_Tahti:  db "KEEP A STEADY PACE",0
DBJ_Toinen: db "NEXT BOMB AS THE FIRST BLOWS",0

DBJ_Tarve: dw 999, 1, 5, 9, 5            ; nopeita nousuja peräkkäin, ennen kuin pylväs aukeaa

DBJ_Yritys:
    LDA.W SamusYPosition
    STA.L DBJ_Pohja
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L DBJ_Nousuja
    STA.L DBJ_Kerrottu
    RTL

DBJ_Ruutu:
    LDX.W #$0008
  .pommi:
    LDA.W SamusProjectile_BombTimers,X
    CMP.W #!DBJ_Laskuri
    BEQ .rajahti
    DEX
    DEX
    BPL .pommi
    BRA +
  .rajahti:
    JSR DBJ_Rajahti
+
    LDA.W BombJumpDirection
    AND.W #$00FF
    STA.L DBJ_EdSuunta
    BNE .paluu
    LDA.W SamusYDirection
    BNE .paluu
    LDA.L DBJ_Nousuja                           ; maassa
    BEQ +
    LDA.W #$0000
    STA.L DBJ_Nousuja
    JSL TG_Virhe
+   LDA.L TG_Paluulla
    BNE .paluu
    LDA.L DBJ_Pohja
    SEC
    SBC.W SamusYPosition
    BMI .pohjalla
    CMP.W #!DBJ_Hylly
    BCS .hyllylla
  .pohjalla:                                    ; pudonnut takaisin: pylväs sulkeutuu
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L DBJ_Kerrottu
  .paluu:
    RTL
  .hyllylla:
    LDA.L TGP_Auki
    ORA.L DBJ_Kerrottu
    BNE .paluu
    INC
    STA.L DBJ_Kerrottu
    LDA.W #DBJ_Portti
    JSL TG_VirheTeksti
    RTL

; X = pommin paikka * 2
DBJ_Rajahti:
    LDA.L DBJ_EdSuunta
    BNE .hukkaan                                ; kesken edellisen nousun
    LDA.W BombJumpDirection
    BEQ +
    JMP .nosti
+
    LDA.W SamusProjectile_XPositions+$A,X
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!DBJ_Sivulla
    BCS .rts
    LDA.L DBJ_Nousuja
    BNE .hukkaan
    LDA.L TG_Ruudut                             ; Samus ehti pudota maahan ennen räjähdystä
    SEC
    SBC.L DBJ_Alku
    CMP.W #!DBJ_Putosi
    BCS .rts
    JSR .ensimmainen
    BCC .rts
    LDA.W #!DBJ_Leveys
    BRA .ohi
  .rts:
    RTS

; C = 1, jos hukkaan menneestä pommista pitää kertoa
  .ensimmainen:
    LDA.L TG_Ruudut
    TAY
    SEC
    SBC.L DBJ_Hukka
    CMP.W #!DBJ_Hiljaa
    TYA
    STA.L DBJ_Hukka
    RTS

  .hukkaan:
    JSR .ensimmainen
    BCC .rts
    LDA.L DBJ_Nousuja
    CMP.W #$0002
    BCC .toinen
    LDA.L DBJ_EdAlku
    JSR .kohta
    CMP.W #!DBJ_Leveys
    BCS .ohi                                    ; myös negatiivinen
    LDA.W #DBJ_Tahti                            ; viive on hyvä, mutta edellinen pommi laskettiin eri tahdissa
    BRA .teksti
  .toinen:
    LDA.W #DBJ_Toinen
  .teksti:
    JSL TG_VirheTeksti
    RTS
  .ohi:
    LDX.W #!DBJ_Leveys
    JSL TG_Ohi
    RTS

; A = toiseksi edellisen nousun alku. Palauttaa pommin viiveen ikkunan alusta laskien
  .kohta:
    EOR.W #$FFFF
    SEC
    ADC.L TG_Ruudut
    SEC
    SBC.W #!DBJ_Rajahdys+!DBJ_Ensimmainen
    RTS

  .nosti:
    LDA.L DBJ_EdAlku
    TAY
    LDA.L DBJ_Alku
    STA.L DBJ_EdAlku
    LDA.L TG_Ruudut
    STA.L DBJ_Alku
    LDA.L DBJ_Nousuja
    INC
    STA.L DBJ_Nousuja
    CMP.W #$0003                                ; kaksi ensimmäistä lähtevät maasta
    BCC .valmis
    TYA
    JSR .kohta
    CMP.W #!DBJ_Leveys
    BCS .ohi
    LDX.W #!DBJ_Leveys
    JSL TG_Onnistui
    JSL TG_TasoX
    LDA.L TG_Putki
    CMP.W DBJ_Tarve,X
    BCC .valmis
    LDA.W #$0001
    STA.L TGP_Auki
  .valmis:
    RTS
