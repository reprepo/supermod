; tila 768
; Bomb spread: täysi lataus palloksi muututtaessa, ja viisi pommia lentää kerralla.
;
; Ampumisnappi on pidettävä pohjassa koko ajan. Pallona alas-nappi pidättää heittoa: pommit lähtevät, kun se irtoaa tai kun sitä on
; pidetty 192 ruutua. Jokainen täysi 64 ruutua lisää ylösvauhtia yhdellä pikselillä, joten pitkä pito heittää korkealle.
;
; Vaiheen tauluihin on osuttava saman heiton räjähdyksillä.

!BS_Taysi  = 60                 ; täyden latauksen ruudut
!BS_Osuu   = 15                 ; räjähdys osuu tauluun, kun etäisyys on enintään näin monta pikseliä kumpaankin suuntaan

BS_Vaihe   = !TG_TekniikanMuisti+0       ; vaiheen osoite taulukossa, 0 = lähtöviivaa ei ole ylitetty
BS_Heitto  = !TG_TekniikanMuisti+2       ; 1 = heitto on käynnissä
BS_Tehty   = !TG_TekniikanMuisti+4       ; 1 = heitto on osunut kaikkiin
BS_Pito    = !TG_TekniikanMuisti+6       ; heiton pidon ruudut
BS_Pommi   = !TG_TekniikanMuisti+8       ; 1 = huoneessa on tavallinen pommi
BS_EdLiike = !TG_TekniikanMuisti+10      ; MovementType edellisellä ruudulla

TG_bombspread:
    %TG_Tekniikka(!Morph|!Bombs, !Charge, 0, 0, 0, BS_Ruutu, BS_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "CHARGE. KEEP HOLDING ",!N_Ammu,!N_Rivi,"AND ROLL INTO A BALL",!N_Rivi,"LET GO OF ",!N_Alas," TO THROW",0
  .o2: db "HOLD ",!N_Ammu," AND ROLL UP",!N_Rivi,"AT THE MARK",0
  .o3: db "HOLD ",!N_Alas," AS A BALL",!N_Rivi,"THE LONGER YOU HOLD",!N_Rivi,"THE HIGHER THEY FLY",0
  .o4: db "LOW, HIGH AND LOW AGAIN",!N_Rivi,"ONE THROW FOR EACH",0

BS_Tasot:    dw BS_Vaiheet1, BS_Vaiheet1, BS_Vaiheet1, BS_Vaiheet4
BS_Vaiheet1: dw $0007, 0
BS_Vaiheet4: dw $0007, $0038, $01C0, 0

BS_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L BS_Heitto
    STA.L BS_Tehty
    STA.L BS_Pito
    STA.L BS_Pommi
    STA.W SamusProjectile_FlareCounter          ; ennen viivaa ladattu säästäisi latauksen ajan
    LDX.W #$0012                                ; samoin ennen viivaa heitetyt pommit
-   LDA.W SamusProjectile_Types,X
    BEQ +
    JSL Clear_Projectile
+   DEX
    DEX
    BPL -
    JSL TG_TasoX
    LDA.W BS_Tasot,X
; A = vaiheen osoite
BS_AloitaVaihe:
    STA.L BS_Vaihe
    TAX
    LDA.W $0000,X
    STA.L TGP_Esilla
    LDA.W #$0000
    STA.L TGP_Taulut
    RTL

BS_Ruutu:
    JSR BS_VajaaLataus
    LDA.L BS_Vaihe
    BEQ .paluu
    LDA.W SamusProjectile_BombSpreadChargeTimeoutCounter
    BEQ +
    STA.L BS_Pito
+   STZ.B DP_Temp12                             ; bitti 0 = heitettyjä, bitti 1 = tavallisia pommeja
    LDX.W #$0012
  .pommi:
    LDA.W SamusProjectile_Types,X
    AND.W #$0F00
    CMP.W #$0500
    BNE .seuraava
    LDY.W #$0002
    LDA.W SamusProjectile_PreInstructions,X
    CMP.W #ProjectilePreInstruction_BombSpread
    BNE +
    DEY
    LDA.W SamusProjectile_BombTimers-$A,X
    BNE +
    PHX
    PHY
    JSR BS_Osumat
    PLY
    PLX
+   TYA
    TSB.B DP_Temp12
  .seuraava:
    DEX
    DEX
    CPX.W #$000A
    BCS .pommi
    LDA.B DP_Temp12
    LSR
    BCS .heitto
    PHA
    LDA.L BS_Heitto
    BNE .loppui
    PLA
    CMP.L BS_Pommi
    STA.L BS_Pommi
    BEQ .paluu
    TAX
    BEQ .paluu
    LDA.W #BS_T_Lataa                           ; tavallinen pommi: lataus ei ollut täysi
    JSL TG_VirheTeksti
  .paluu:
    RTL

  .heitto:
    LDA.W #$0001
    STA.L BS_Heitto
    LDA.L BS_Tehty
    BNE .paluu
    LDA.L TGP_Taulut
    CMP.L TGP_Esilla
    BNE .paluu
    LDA.W #$0001
    STA.L BS_Tehty
    JSL TG_Suoritus
    RTL

  .loppui:                                      ; viimeinenkin pommi on räjähtänyt
    PLA
    LDA.W #$0000
    STA.L BS_Heitto
    LDA.L BS_Tehty
    BNE .tehty
    LDY.W #BS_T_Huti
    JSL TG_TasoX
    CPX.W #2*2
    BNE +
    LDA.L BS_Pito
    CMP.W #$00C0
    BCS +
    LDY.W #BS_T_Pida
+   TYA
    JSL TG_VirheTeksti
    LDA.W #$0000
    STA.L BS_Pito
    LDA.L BS_Vaihe
    JMP BS_AloitaVaihe
  .tehty:
    LDA.W #$0000
    STA.L BS_Tehty
    STA.L BS_Pito
    LDA.L BS_Vaihe
    INC
    INC
    TAX
    LDA.W $0000,X
    BNE +
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .alusta
    LDA.W #$0001
    STA.L TGP_Auki
    LDA.W #$0000
    STA.L BS_Vaihe
    RTL
  .alusta:                                      ; vapaa taso: samat taulut uudestaan
    LDX.W #BS_Vaiheet1
+   TXA
    JMP BS_AloitaVaihe

; Neuvo heti, kun Samus menee palloksi vajaalla latauksella. Peli nollaa latauksen vasta pallon ensimmäisen ruudun jälkeen.
BS_VajaaLataus:
    LDA.L BS_EdLiike
    TAY
    LDA.W MovementType
    AND.W #$00FF
    STA.L BS_EdLiike
    CPY.W #$000F                                ; muodonmuutos
    BNE .paluu
    CMP.W #$0004                                ; pallo maassa
    BEQ +
    CMP.W #$0008                                ; pallo ilmassa
    BNE .paluu
+   LDA.L BS_Vaihe
    BEQ .paluu
    LDA.W SamusProjectile_FlareCounter
    BEQ .paluu
    CMP.W #!BS_Taysi
    BCS .paluu
    LDA.W #BS_T_Lataa
    JSL TG_VirheTeksti
  .paluu:
    RTS

; X = räjähtävä pommi. Merkitsee näkyvät taulut, joihin se osuu.
BS_Osumat:
    LDA.W SamusProjectile_XPositions,X
    STA.B DP_Temp14
    LDA.W SamusProjectile_YPositions,X
    STA.B DP_Temp16
    LDX.W #$004E
  .taulu:
    LDA.W PLM_IDs,X
    CMP.W #TG_PLM_Taulu
    BNE .ohi
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    LDY.B DP_Temp14
    JSR .osuuko
    BCS .ohi
    LDA.W PLM_YBlock
    LDY.B DP_Temp16
    JSR .osuuko
    BCS .ohi
    LDA.W PLM_RoomArgs,X
    AND.L TGP_Esilla
    ORA.L TGP_Taulut
    STA.L TGP_Taulut
  .ohi:
    DEX
    DEX
    BPL .taulu
    RTS

; A = taulun sarake tai rivi, Y = pommin paikka. C = 0, jos ne ovat tarpeeksi lähellä.
  .osuuko:
    ASL #4
    CLC
    ADC.W #8+!BS_Osuu
    STA.B DP_Temp18
    TYA
    EOR.W #$FFFF
    SEC
    ADC.B DP_Temp18                             ; taulu + raja - pommi
    CMP.W #2*!BS_Osuu+1
    RTS

BS_T_Lataa: db "CHARGE FULLY BEFORE ROLLING",0
BS_T_Huti:  db "NOT ALL ORBS WERE HIT",0
BS_T_Pida:  db "HOLD DOWN LONGER",0
