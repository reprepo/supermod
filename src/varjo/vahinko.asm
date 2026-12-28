; Varjo oppii: kierroksen aikana lasketaan, millä aseella pelaaja on tehnyt eniten vahinkoa.
; Laskuri on kunkin aseen vahinko jaettuna kahdeksalla, enintään $FFFF.

VS_AseVahinko = $7FFA20                 ; 4 sanaa: säde, ohjus, superohjus, pommit

org $A0A809                             ; NormalEnemyShotAI, vahinko on laskettu: LDX.W EnemyIndex kahdesti
    JSL Varjo_KirjaaVahinko
    NOP #2

org $A0A602                             ; NormalEnemyPowerBombAI: STA.W Enemy_invincibilityTimer,X : LDX.W EnemyIndex
    JSL Varjo_KirjaaPowerBomb
    NOP #2

org !ROM_Varjo_A2_Alku

; Laskurit nollataan kierroksen alussa (BR_AlustaKierros). A ja X muuttuvat.
Varjo_NollaaVahingot:
    LDA.W #$0000
    STA.L VS_AseVahinko
    STA.L VS_AseVahinko+2
    STA.L VS_AseVahinko+4
    STA.L VS_AseVahinko+6
    RTL

; EnemySpritemapEntryXPositionDuringCollision = vahinko, CollisionIndex = ammus. Korvatut käskyt: X = EnemyIndex. Y säilyy.
Varjo_KirjaaVahinko:
    LDA.L BR_Tila
    CMP.W #$0001
    BNE .paluu
    LDA.W CollisionIndex
    ASL
    TAX
    LDA.W SamusProjectile_Types,X
    XBA
    AND.W #$000F
    ASL
    TAX
    LDA.L .laji,X
  .kirjaa:
    TAX
    LDA.W EnemySpritemapEntryXPositionDuringCollision
    LSR #3
    CLC
    ADC.L VS_AseVahinko,X
    BCC +
    LDA.W #$FFFF
+   STA.L VS_AseVahinko,X
  .paluu:
    LDX.W EnemyIndex
    RTL
  .laji:                                ; ammuksen laji -> laskurin kohta
    dw 0,2,4,6,0,6,0,0,0,0,0,0,0,0,0,0

Varjo_KirjaaPowerBomb:
    STA.W Enemy_invincibilityTimer,X
    LDA.L BR_Tila
    CMP.W #$0001
    BNE Varjo_KirjaaVahinko_paluu
    LDA.W #$0006
    BRA Varjo_KirjaaVahinko_kirjaa

; Palauttaa A = ase, jolla vahinkoa on eniten: 0 = säde, 1 = ohjus, 2 = superohjus, 3 = pommit. Tasatilanteessa ensimmäinen.
Varjo_Suosikki:
    LDY.W #$0000
    LDX.W #$0000
    LDA.L VS_AseVahinko
    STA.B DP_Temp12
  .ase:
    INX
    INX
    CPX.W #$0008
    BEQ .valmis
    LDA.B DP_Temp12
    CMP.L VS_AseVahinko,X
    BCS .ase
    LDA.L VS_AseVahinko,X
    STA.B DP_Temp12
    TXY
    BRA .ase
  .valmis:
    TYA
    LSR
    RTL
