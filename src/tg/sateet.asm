; Suojat, joita ilman Spazer ja Plasma yhtä aikaa kaataisivat pelin tai sotkisivat muistia (murder beam -harjoitus).
; Pelin sädetaulukoissa on 12 paikkaa, eikä niissä ole yhdistelmiä C-F. Vain murder beam on vaaraton: ladattu laukaus suoraan
; vasemmalle kaikilla viidellä säteellä. Sen ohjeosoitin on 0, joten peli jättää ammuksen paikoilleen.
; Kaikissa muissa laukauksissa Plasma jää pois, eikä charge-hyökkäystä tule. Training Groundsin ulkopuolella suojat eivät muuta mitään.

!TGS_Molemmat    = $000C         ; Spazer ja Plasma
!TGS_Kaikki      = $100F         ; Charge, Wave, Ice, Spazer ja Plasma
!TGS_Vasemmalle  = $0007         ; SamusProjectile_Directions

pushpc
org Fire_Uncharge_Beam_zeroDamage+$15       ; $90B8D0: LDA.W EquippedBeams : ORA.W #$8000
    JSL TG_LataamatonSade
    NOP
    NOP
org FireChargeBeam_zeroDamage+$15           ; $90B9C7: LDA.W EquippedBeams : AND.W #$100F
    JSL TG_LadattuSade
    NOP
    NOP
org FireSBA_powerBombsSelected              ; $90CCCA: LDA.W EquippedBeams : AND.W #$000F
    JSL TG_HyokkayksenSade
    NOP
    NOP

pullpc

TG_LataamatonSade:
    JSR TG_TurvallisetSateet
    ORA.W #$8000
    RTL

; X = ammuksen indeksi. Suunta on jo asetettu.
TG_LadattuSade:
    LDA.W SamusProjectile_Directions,X
    AND.W #$000F
    CMP.W #!TGS_Vasemmalle
    BNE +
    LDA.W EquippedBeams
    AND.W #!TGS_Kaikki
    CMP.W #!TGS_Kaikki
    BEQ .paluu
+   JSR TG_TurvallisetSateet
    AND.W #!TGS_Kaikki
  .paluu:
    RTL

; Säteiden hyökkäysrutiinit lukevat EquippedBeamsin vielä itse, joten Plasman poisto ei riitä: hyökkäystä ei tule, kuten ei muillakaan
; yhdistelmillä. 0 = pelkkä Power Beam: ei hyökkäystä eikä power bombien kulutusta.
TG_HyokkayksenSade:
    JSR TG_TurvallisetSateet
    CMP.W EquippedBeams
    BEQ +
    LDA.W #$0000
+   AND.W #$000F
    RTL

; A = EquippedBeams, mutta harjoitushuoneessa ilman Plasmaa, jos myös Spazer on päällä.
TG_TurvallisetSateet:
    LDA.L TG_Tila
    BEQ .kaikki
    LDA.W EquippedBeams
    AND.W #!TGS_Molemmat
    CMP.W #!TGS_Molemmat
    BNE .kaikki
    LDA.W EquippedBeams
    AND.W #$FFF7
    RTS
  .kaikki:
    LDA.W EquippedBeams
    RTS

; Z = 1 ja X = indeksi, jos murder beam on huoneessa.
TG_EtsiMurderBeam:
    LDX.W #$0008
-   LDA.W SamusProjectile_Types,X
    AND.W #$101F
    CMP.W #$101F
    BEQ +
    DEX
    DEX
    BPL -
+   RTL

TG_PoistaSateet:
    LDX.W #$0008
; X = viimeisen poistettavan ammuksen indeksi: $08 = kaikki laukaukset, $12 = myös pommit
TG_PoistaAmmukset:
-   LDA.W SamusProjectile_Types,X
    BEQ +
    JSL Clear_Projectile
+   DEX
    DEX
    BPL -
    RTL

; Pelillä ei ole kaikkien viiden säteen yhdistelmälle kuvia eikä värejä: ne lainataan Plasman, Icen ja Waven yhdistelmältä.
; Pelin tauko lataa väärät värit takaisin, joten paletti tarkistetaan joka ruudulla.
TG_LainaaKuvat:
    LDA.W EquippedBeams
    AND.W #!TGS_Kaikki
    CMP.W #!TGS_Kaikki
    BNE .paluu
    LDA.L MU_Vari
    BEQ +
    CMP.L Palettes_SpriteP6+2
    BEQ .paluu
+   LDA.W EquippedBeams
    PHA
    AND.W #$FFFF-!Spazer
    STA.W EquippedBeams
    JSL Update_Beam_Tiles_and_Palette
    PLA
    STA.W EquippedBeams
    LDA.L Palettes_SpriteP6+2
    STA.L MU_Vari
  .paluu:
    RTL

warnpc !ROM_TG_B8_Loppu+1
