; Vino bomb jump: pommi työntää palloa poispäin itsestään, jos pallo on räjähtäessä pommin sivulla mutta vielä sen ulottuvilla.
;
; Peli päättää suunnan ruudulla, jolla pommin laskuri on 8 ($A0:982C), vertaamalla Samuksen ja pommin paikkaa. Vino hyppy kantaa
; reunalta noin 6 laattaa, suora alle 3. Palkki näyttää tässä etäisyyden pommista eikä ajoitusta.

!VB_Leveys = 8                  ; pikseliä pommista: työntää vielä
!VB_Lahella = 48                ; kauempana räjähtänyt pommi ei ole yritys
!VB_Suora = 34                  ; huone, jossa tarvitaan myös suoraa hyppyä: taso 5

TG_vinobomb:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, VB_Ruutu, 0)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "LAY A BOMB AS A BALL",!N_Rivi,"ROLL OFF IT A LITTLE",!N_Rivi,"THEN HOLD ",!N_Oikea,0
  .o2: db "BOMB AT THE EDGE WITH ",!N_Ammu,!N_Rivi,"ROLL OFF IT A LITTLE",!N_Rivi,"THEN HOLD ",!N_Oikea,0
  .o3: db "THREE GAPS IN A ROW",!N_Rivi,"THE LAST ONE IS WIDER",0
  .o4: db "LAY THE BOMB CLOSE",!N_Rivi,"TO THE EDGE",0
  .o5: db "CROSS THE LAVA",!N_Rivi,"BOMB JUMP STRAIGHT UP",!N_Rivi,"AND WALL JUMP OUT",0
VB_Keskella: db "ROLL OFF THE BOMB A LITTLE",0
VB_Kaukana: db "TOO FAR FROM THE BOMB",0

VB_Ruutu:
    LDX.W #$0008
  .pommi:
    LDA.W SamusProjectile_BombTimers,X
    CMP.W #$0008
    BNE .seuraava
    LDA.W SamusProjectile_Types+$A,X
    AND.W #$0F00
    CMP.W #$0500
    BEQ .rajahti
  .seuraava:
    DEX
    DEX
    BPL .pommi
    RTL

  .rajahti:
    LDA.W BombJumpDirection
    AND.W #$00FF
    TAY
    CPY.W #$0002
    BEQ .suora
    LDA.W SamusXPosition
    SEC
    SBC.W SamusProjectile_XPositions+$A,X
    BPL +
    EOR.W #$FFFF
    INC
+   CPY.W #$0000
    BEQ .eiOsunut
    DEC
    BPL +
    LDA.W #$0000
+   LDX.W #!VB_Leveys
    JSL TG_Onnistui
    RTL
  .suora:
    LDA.L TG_Huone
    CMP.W #!VB_Suora
    BEQ .paluu
    LDA.W #VB_Keskella
    BRA .virhe
  .eiOsunut:
    CMP.W #!VB_Lahella
    BCS .paluu
    LDA.W SamusYPosition
    SEC
    SBC.W SamusProjectile_YPositions+$A,X
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!VB_Lahella/2
    BCS .paluu
    LDA.W MovementType                          ; vain pallona
    AND.W #$00FF
    CMP.W #$0004
    BEQ +
    CMP.W #$0008
    BNE .paluu
+   LDA.W #VB_Kaukana
  .virhe:
    JSL TG_Palaute
    JSL TG_Virhe
  .paluu:
    RTL
