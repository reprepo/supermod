; Charge-hyökkäykset (special beam attack): charge ja tasan yksi muu säde, power bomb valittuna, ampumisnappi pohjassa 2 sekuntia.
;
; Hyökkäys lähtee itsestään, kun lataus on 120 ruutua, ja maksaa yhden power bombin. Jokaisella säteellä on oma kuvionsa:
;   Ice     kiertää Samusta kahden laatan päässä ja seuraa häntä noin 5 sekuntia
;   Wave    neljästä kulmasta vinosti Samuksen läpi ja takaisin
;   Spazer  ylös kaarena molemmilta puolilta
;   Plasma  kiertää ja laajenee koko ruudun kokoiseksi. Suunta riippuu siitä, minne Samus katsoo
; Taso etenee vaiheittain: vaihe antaa säteen ja näyttää sen taulut, ja kaikkiin on osuttava samalla hyökkäyksellä.

!CH_Lataus   = 120              ; ruutuja, joiden jälkeen hyökkäys lähtee
!CH_Lahella  = 60               ; tästä alkaen napin irrotus lasketaan yritykseksi
!CH_Odotus   = 100              ; ruutuja viestistä huoneen alkuun
!CH_KestoEnintaan = 300         ; Ice ja Wave jäisivät muuten kiertämään yli 10 sekunniksi. Tasolla 5 Ice kestää loppuun asti
!CH_KestoOsuman   = 40          ; näin monta ruutua hyökkäys vielä näkyy, kun kaikkiin on osuttu

CH_Vaihe   = !TG_TekniikanMuisti+0       ; vaiheen osoite taulukossa
CH_Laukesi = !TG_TekniikanMuisti+2       ; 1 = hyökkäys oli käynnissä edellisellä ruudulla
CH_Lataus  = !TG_TekniikanMuisti+4       ; latauslaskuri edellisellä ruudulla
CH_Loppu   = !TG_TekniikanMuisti+6       ; ruutuja huoneen alkuun, 0 = ei tulossa
CH_Kesto   = !TG_TekniikanMuisti+8       ; ruutuja, jotka hyökkäys vielä kestää
CH_Annettu = !TG_TekniikanMuisti+12      ; 1 = huoneen power bombit on annettu latauksen jälkeen
CH_Tehty   = !TG_TekniikanMuisti+10      ; 1 = käynnissä oleva hyökkäys on jo osunut kaikkiin tauluihin

TG_charge:
    %TG_Tekniikka(0, !Charge|!Ice, 0, 0, 5, CH_Ruutu, CH_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "SELECT POWER BOMBS",!N_Rivi,"AND HOLD ",!N_Ammu,!N_Rivi,"EACH BEAM HAS ITS OWN WAY",0
  .o2: db "SELECT POWER BOMBS",!N_Rivi,"HOLD ",!N_Ammu," BETWEEN THE ORBS",0
  .o3: db "FOUR BEAMS, FOUR SHAPES",!N_Rivi,"FIND THE SPOT FOR EACH",0
  .o4: db "NO POWER BOMBS TO SPARE",!N_Rivi,"THE NEXT ORBS SHOW THE WAY",0
  .o5: db "THE ICE FOLLOWS YOU",!N_Rivi,"CARRY IT UP THE SHAFT",0

; Vaiheet: säde ja sen taulujen bitit. Säde 0 = kaikki tehty.
; Viimeisenä lopputaso: kaksi hyökkäystä, ja jäljelle jää Crystal Flashin 11 pommia.
CH_Tasot:    dw CH_Vaiheet1, CH_Vaiheet2, CH_Vaiheet3, CH_Vaiheet4, CH_Vaiheet5, CH_Vaiheet6
CH_Pommit:   dw 5, 5, 6, 3, 2, 13
CH_Vaiheet1:
CH_Vaiheet3:
    dw !Ice, $0003, !Wave, $000C, !Spazer, $0070, !Plasma, $0380, 0
CH_Vaiheet2:
    dw !Wave, $0003, 0
CH_Vaiheet4:
    dw !Wave, $0003, !Spazer, $001C, !Plasma, $00E0, 0
CH_Vaiheet5:
    dw !Ice, $0007, 0
CH_Vaiheet6:
    dw !Wave, $0003, !Spazer, $001C, 0

CH_Yritys:
    JSR CH_OnkoHyokkays                         ; ennen viivaa ammuttu ei kelpaa: se säästäisi latauksen ajan ja power bombin
    BEQ +
    JSR CH_PoistaHyokkays
+   LDA.W #$0000
    STA.L TGP_Auki
    STA.L TGP_Hyokkays
    STA.L CH_Laukesi
    STA.L CH_Loppu
    JSL TG_TasoX
    LDA.W CH_Tasot,X
    JSR CH_AloitaVaihe
    JSR CH_AnnaPommit
    RTL

CH_AnnaPommit:
    JSL TG_TasoX
    LDA.W CH_Pommit,X
    STA.W PowerBombs
    STA.W MaxPowerBombs
    RTS

; A = vaiheen osoite
CH_AloitaVaihe:
    STA.L CH_Vaihe
    TAX
    LDA.W #$0000
    STA.L TGP_Taulut
    LDA.W $0002,X
    STA.L TGP_Esilla
    JSL TG_OmatKaytossa
    BNE .paluu
    LDA.W $0000,X
    ORA.W #!Charge
    STA.W EquippedBeams
    STA.W CollectedBeams
    JSL Load_Beam_Palette_External
  .paluu:
    RTS

CH_Ruutu:
    LDA.L CH_Annettu                            ; oikea määrä näkyy jo ennen lähtöviivaa
    BNE +
    INC
    STA.L CH_Annettu
    JSR CH_AnnaPommit
+
    LDA.L CH_Loppu
    BEQ +
    DEC
    STA.L CH_Loppu
    BNE .paluu
    LDX.W #$0000
    JSL TG_Uudestaan
  .paluu:
    RTL
+   LDA.L CH_Vaihe
    BEQ .paluu                                  ; lähtöviivaa ei ole vielä ylitetty
    JSR CH_OnkoHyokkays
    STA.L TGP_Hyokkays
    CMP.W #$0000
    BNE +
    JMP .eiHyokkaysta
+   LDA.L CH_Laukesi
    BNE .kaynnissa
    INC                                         ; hyökkäys lähti
    STA.L CH_Laukesi
    LDA.W #!CH_KestoEnintaan
    STA.L CH_Kesto
    LDA.W #$0000
    STA.L CH_Lataus
    STA.L CH_Tehty
  .kaynnissa:
    LDA.L CH_Kesto
    BEQ .poista
    DEC
    STA.L CH_Kesto
    LDA.L CH_Tehty
    BNE .paluu
    JSR CH_Kaikki
    BNE .kesken
    LDA.W #$0001
    STA.L CH_Tehty
    LDA.W #!CH_KestoOsuman
    STA.L CH_Kesto
    LDA.L TGP_Auki
    BNE .paluu
    JSL TG_Suoritus
    LDA.L CH_Vaihe
    CLC
    ADC.W #$0004
    TAX
    LDA.W $0000,X
    BNE .paluu
    LDA.W #$0001
    STA.L TGP_Auki
    RTL
  .kesken:
    JSL TG_TasoX
    CPX.W #4*2
    BNE .paluu
    LDA.W #!CH_KestoEnintaan
    STA.L CH_Kesto
    RTL
  .poista:
    JSR CH_PoistaHyokkays
    RTL

  .eiHyokkaysta:
    LDA.L CH_Laukesi
    BNE .ohi
    JSR CH_Neuvo
    LDA.L TGP_Auki
    BNE .paluu2
    LDA.W PowerBombs
    BNE .paluu2
    BRA .loppuivat

; Hyökkäys loppui.
  .ohi:
    LDA.W #$0000
    STA.L CH_Laukesi
    JSR CH_Kaikki
    BNE .huti
    LDA.L CH_Vaihe
    CLC
    ADC.W #$0004
    TAX
    LDA.W $0000,X
    BNE .seuraava
    JSL TG_TasoX
    CPX.W #0
    BNE .paluu2
    LDA.W #$0000                                ; vapaa taso alkaa alusta
    STA.L TGP_Auki
    LDA.W CH_Tasot
    TAX
  .seuraava:
    TXA
    JSR CH_AloitaVaihe
    JSL TG_TasoX
    CPX.W #2*2
    BCS .paluu2
    JSR CH_AnnaPommit
  .paluu2:
    RTL
  .huti:
    LDA.W #$0000
    STA.L TGP_Taulut
    LDA.W #CH_T_Huti
    JSL TG_VirheTeksti
    JSL TG_TasoX
    CPX.W #2*2
    BCS +
    JSR CH_AnnaPommit
+   RTL
  .loppuivat:
    LDA.W #CH_T_Loppuivat
    JSL TG_Palaute
    LDA.W #!CH_Odotus
    STA.L CH_Loppu
    RTL

CH_PoistaHyokkays:
    LDX.W #$0006
-   LDA.W SamusProjectile_Types,X
    BEQ +
    JSL Clear_Projectile
+   DEX
    DEX
    BPL -
    RTS

CH_Kaikki:                                      ; Z = kaikkiin vaiheen tauluihin on osuttu
    LDA.L TGP_Taulut
    AND.L TGP_Esilla
    CMP.L TGP_Esilla
    RTS

CH_OnkoHyokkays:                                ; palauttaa A = 1, jos ammukset ovat charge-hyökkäyksen
    LDA.W SamusProjectile_Types
    BEQ .ei
    LDA.W SamusProjectile_PreInstructions
    LDX.W #CH_RutiinitLoppu-CH_Rutiinit-2
-   CMP.W CH_Rutiinit,X
    BEQ .on
    DEX
    DEX
    BPL -
  .ei:
    LDA.W #$0000
    RTS
  .on:
    LDA.W #$0001
    RTS

CH_Rutiinit:
    dw ProjectilePreInstruction_WaveSBA, ProjectilePreInstruction_IceSBA_Main, ProjectilePreInstruction_IceSBA_End
    dw ProjectilePreInstruction_SpazerSBA, ProjectilePreInstruction_PlasmaSBA
CH_RutiinitLoppu:

; Miksi hyökkäys ei lähtenyt: väärä ase valittuna tai nappi irti liian aikaisin.
CH_Neuvo:
    LDA.L CH_Lataus
    TAX
    LDA.W SamusProjectile_FlareCounter
    STA.L CH_Lataus
    CMP.W #!CH_Lataus
    BCC .kesken
    CPX.W #!CH_Lataus
    BCS .paluu
    LDY.W #CH_T_Valitse
    LDA.W SelectedHUDItem
    CMP.W #$0003
    BNE .viesti
    LDY.W #CH_T_Sateet                          ; vain omilla varusteilla: säteitä on oltava Chargen lisäksi tasan yksi
    LDA.W EquippedBeams
    AND.W #$000F
    BEQ .viesti
    DEC
    AND.W EquippedBeams
    AND.W #$000F
    BNE .viesti
  .paluu:
    RTS
  .kesken:
    CMP.W #$0000
    BNE .paluu
    CPX.W #!CH_Lahella
    BCC .paluu
    CPX.W #!CH_Lataus
    BCS .paluu                                  ; pito riitti, syy oli muu
    LDA.W SelectedHUDItem
    CMP.W #$0003
    BNE .paluu
    LDY.W #CH_T_Pidempaan
  .viesti:
    TYA
    JSL TG_VirheTeksti
    RTS

CH_T_Huti:      db "NOT ALL ORBS WERE HIT",0
CH_T_Loppuivat: db "OUT OF POWER BOMBS",0
CH_T_Valitse:   db "SELECT POWER BOMBS",0
CH_T_Sateet:    db "USE CHARGE AND ONE BEAM",0
CH_T_Pidempaan: db "KEEP HOLDING IT",0
