; SPEED-sivun lopputaso. Osat ja niiden järjestys: SUUNNITELMA.md, "Lopputasot".
; Osan 1 huoneesta ei pääse läpi ilman tekniikoita, joten sillä ei ole rutiineja. Osat 2 ja 3 käyttävät tekniikoiden omia (%TG_Kutsu).

LS_Vaihe = !TG_TekniikanMuisti+42       ; osa 3: 0 = spike suit, 1 = spark on tallessa, 2 = blue suit on saatu
LS_Loppu = !TG_TekniikanMuisti+44       ; osa 3: ruutuja osan alkuun, 0 = ei tulossa

!LS_Odotus = 100

TG_loppuspeed:
    %TG_Osa(!Speed, 0, 0, 0, 0, 0, 0, 1, .o1)
    %TG_Osa(!Morph|!Speed, 0, 0, 0, 0, LS_Ruutu2, LS_Yritys2, 6, .o2)
    %TG_Osa(!Morph|!Bombs|!Speed, 0, 10, 10, 11, LS_Ruutu3, LS_Yritys3, 6, .o3)
  .o1: db "SHORT CHARGE TO BREAK IN",!N_Rivi,"PRESS ",!N_Alas," AND JUMP THE LAVA",!N_Rivi,"SPARK UP BEFORE IT ENDS",0
  .o2: db "TEMPORARY BLUE",!N_Rivi,"CHAIN JUMPS UP THE STEPS",!N_Rivi,"THEN JUMP TO THE LEDGE",0
  .o3: db "SPIKE SUIT, THEN USE IT",!N_Rivi,"FOR A CRYSTAL SPARK ABOVE",!N_Rivi,"WALK OUT, DO NOT RUN",0

LS_Ruutu2:
    %TG_Kutsu(TB_Ruutu)
    RTL
LS_Yritys2:
    %TG_Kutsu(TB_Yritys)
    RTL

; Osa 3. Pylväs aukeaa vasta blue suitista, vaikka spike suitin rutiini avaisi sen jo talteen jääneestä sparkista. Muu spark kuin talteen
; jäänyt ei kelpaa: jos se tai puku menee hukkaan, osa alkaa alusta.
LS_Ruutu3:
    LDA.L LS_Loppu
    BEQ +
    DEC
    STA.L LS_Loppu
    BNE .paluu
    LDX.W #$0000
    JML TG_Uudestaan
+   LDA.L LS_Vaihe
    CMP.W #$0002
    BEQ .puku
    %TG_Kutsu(SU_Ruutu)
    LDA.L LS_Vaihe
    BNE .tallessa
    LDA.L SU_Tila
    CMP.W #$0008
    BNE .paluu
    LDA.W #$0001
    STA.L LS_Vaihe
    STA.L KS_Annettu
    %TG_Kutsu(KS_Yritys)                        ; ammukset, Crystal Flashin energia ja pylväs kiinni
    LDA.W #LS_T_Nyt
    JSL TG_Palaute
  .paluu:
    RTL
  .tallessa:
    %TG_Kutsu(KS_Ruutu)
    LDA.L KS_Puku
    BEQ +
    LDA.W #$0002
    STA.L LS_Vaihe
    RTL
+   LDA.L SU_Tila
    BNE .paluu
    LDA.W #LS_T_Spark
    BRA .hukassa
  .puku:
    LDA.L TG_Maalissa
    BNE .paluu
    %TG_Kutsu(KS_Ruutu)
    LDA.L KS_Puku
    BNE .paluu
    LDA.W #LS_T_Puku
  .hukassa:
    JSL TG_VirheTeksti
    LDA.W #$0000
    STA.L TGP_Auki
    LDA.W #!LS_Odotus
    STA.L LS_Loppu
    RTL

LS_Yritys3:
    LDA.W #$0000
    STA.L LS_Vaihe
    STA.L LS_Loppu
    %TG_Kutsu(SU_Yritys)
    RTL

LS_T_Nyt:   db "NOW CRYSTAL SPARK",0
LS_T_Spark: db "THE STORED SPARK IS GONE",0
LS_T_Puku:  db "THE BLUE SUIT IS GONE",0
