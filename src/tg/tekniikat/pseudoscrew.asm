; tila 640
; Pseudo screw attack: täyteen ladattu säde voltin aikana (ContactDamageIndex = 4). Kosketus vie viholliselta 200 eikä satuta Samusta.
; Osuma kuluttaa latauksen, joten jokaiselle viholliselle ladataan uudestaan. Vedessä ei toimi ilman Gravity-pukua.
;
; Pelin Ripper ei välitä voltista, joten vihollinen on sen oma versio: laukaukset eivät tehoa, voltti tappaa kerralla.
; Este aukeaa, kun kaikki on kaadettu.

!PS_Enintaan  = 4               ; vihollisia huoneessa
!PS_Kestava   = 1000            ; vapaan tason vihollisen kunto: se ei kuole vaan katoaa osumasta hetkeksi
!PS_Laava     = 200             ; jalat näin alhaalla: Samus on lattian (192) alla laavassa (208), ei vihollisessa
!PS_Odotus    = 60              ; ruutuja, joiden jälkeen se palaa
!PS_Poissa    = $0500           ; Enemy_properties: näkymätön, eikä siihen voi osua

PS_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
PS_EdIsku    = !TG_TekniikanMuisti+4     ; SamusKnockbackTimer edellisellä ruudulla
PS_Odota     = !TG_TekniikanMuisti+2     ; ruutuja vihollisen paluuseen
PS_Kunnot    = !TG_TekniikanMuisti+8     ; 4 sanaa: kunto edellisellä ruudulla, 0 = kaadettu

TG_pseudoscrew:
    %TG_Tekniikka(!Morph, !Charge, 0, 0, 0, PS_Ruutu, PS_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "HOLD ",!N_Ammu," TO CHARGE",!N_Rivi,"SPIN JUMP INTO THE ENEMY",!N_Rivi,"AND KEEP HOLDING",0
  .o2: db "THE CHARGED SPIN KILLS",!N_Rivi,"A SHOT DOES NOTHING HERE",0
  .o3: db "EACH HIT USES THE CHARGE",!N_Rivi,"CHARGE AGAIN BEFORE THE",!N_Rivi,"NEXT ENEMY",0
  .o4: db "THEY MOVE. CHARGE AND WAIT",!N_Rivi,"FOR THE RIGHT MOMENT",!N_Rivi,"AND MIND THE LAVA",0

PS_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L PS_Odota
    STA.W SamusProjectile_FlareCounter          ; ennen viivaa ladattu säästäisi latauksen ajan
    INC
    STA.L PS_Kaynnissa
    JSR PS_Kesto
    LDX.W #(!PS_Enintaan-1)*2                   ; runko palautti viholliset juuri
-   JSR PS_Vihollinen
    LDA.W Enemy_health,Y
    STA.L PS_Kunnot,X
    DEX
    DEX
    BPL -
    RTL

; Vapaan tason vihollinen kestää osumat, myös ennen lähtöviivaa
PS_Kesto:
    JSL TG_TasoX
    CPX.W #0*2
    BNE +
    LDA.W #!PS_Kestava
    STA.W Enemy_health
+   RTS

; X = 0, 2, 4, 6 -> Y = vihollisen paikka taulukossa
PS_Vihollinen:
    TXA
    ASL #5
    TAY
    RTS

PS_Ruutu:
    LDA.L PS_Kaynnissa
    BNE +
    JSR PS_Kesto
    JMP .muista
+   LDA.L PS_Odota
    BEQ +
    DEC
    STA.L PS_Odota
    BNE +
    LDA.W Enemy_properties
    AND.W #~!PS_Poissa
    STA.W Enemy_properties
+   LDX.W #(!PS_Enintaan-1)*2
    STZ.B DP_Temp12                             ; jäljellä
  .vihollinen:
    LDA.L PS_Kunnot,X
    BEQ .seuraava
    JSR PS_Vihollinen
    LDA.L PS_Kunnot,X
    CMP.W Enemy_health,Y
    BEQ .jaljella
    PHX                                         ; vain voltti tehoaa, joten kunnon muutos on aina onnistuminen
    PHY
    JSL TG_Suoritus
    JSL TG_TasoX
    TXA
    PLY
    PLX
    CMP.W #0*2
    BEQ .kestava
    LDA.W Enemy_health,Y
    STA.L PS_Kunnot,X
    BEQ .seuraava
    BRA .jaljella
  .kestava:
    LDA.L PS_Kunnot,X
    STA.W Enemy_health,Y
    LDA.W Enemy_properties,Y                    ; lataus kului osumasta, joten seuraava kosketus satuttaisi heti
    ORA.W #!PS_Poissa
    STA.W Enemy_properties,Y
    LDA.W #!PS_Odotus
    STA.L PS_Odota
  .jaljella:
    INC.B DP_Temp12
  .seuraava:
    DEX
    DEX
    BPL .vihollinen
    LDA.B DP_Temp12
    BNE .osuma
    LDA.L TGP_Auki
    BNE .muista
    LDA.W #$0001
    STA.L TGP_Auki
    BRA .muista

  .osuma:                                       ; vihollinen osui Samukseen: lataus oli vajaa tai voltti puuttui
    LDA.L PS_EdIsku
    BNE .muista
    LDA.W SamusKnockbackTimer
    BEQ .muista
    LDX.W #PS_T_Osuma
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #!PS_Laava
    BCC +
    LDX.W #PS_T_Laava
+   TXA
    JSL TG_VirheTeksti

  .muista:
    LDA.W SamusKnockbackTimer
    STA.L PS_EdIsku
    RTL

PS_T_Osuma:   db "CHARGE FULLY AND SPIN",0
PS_T_Laava:   db "MIND THE LAVA",0

; Ripper, jonka haavoittuvuudet ovat Namihen: vain screw attack ja sen ladattu korvike tehoavat
pushpc
org !ROM_TG_A0_Alku
EnemyHeaders_LatausRipper:
    dw $0400, Palette_Ripper, 200, 5, 8, 4
    db InitAI_Ripper>>16, 0
    dw $003E, 0, InitAI_Ripper, 1, 0, MainAI_Ripper
    dw Common_GrappleAI_CancelGrappleBeam, RTL_A2804C, Common_NormalEnemyFrozenAI, 0
    dw 0 : dd 0 : dw 0, InstList_Ripper_MovingRight : dd 0
    dw Common_NormalEnemyTouchAI, Common_NormalEnemyShotAI, SpritemapPointers_Ripper
    dl Tiles_Ripper : db 5
    dw EnemyDropChances_Ripper, EnemyVulnerabilities_Namihe, EnemyName_Ripper
warnpc !ROM_TG_A0_Loppu+1
pullpc
