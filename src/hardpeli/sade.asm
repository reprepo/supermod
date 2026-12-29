; Peruspelin HARD: täyden energian (100 % HP) sädebonus.
; Kun Energy == MaxEnergy (varatankkeja ei vaadita) eikä olla HARD-pomotaistelussa (BR_Vaikea == 0):
; - Laukaisuhetkellä ammutut säteet (lataamattomat + ladatut, ei Hyper Beam / ohjukset / pommit) tekevät 1,25x vahinkoa
; - Samat säteet välkkyvät lentoajan loppuun valkoisina (spritepaletti 0)

org $93803C                         ; InitializeProjectile .merge: LDA.W $0000,Y : STA.W SamusProjectile_Damages,X (6 tavua)
    JSL HP_AlustaAmmus
    NOP #2

org $90ADD5                         ; Clear_Projectile: STZ.W SamusProjectile_Types,X : STZ.W SamusProjectile_Damages,X (6 tavua)
    JSL HP_TyhjennaAmmus
    NOP #2

org $938257                         ; DrawProjectiles: LDX.W #$0008 : STX.W ProjectileIndex (6 tavua, kerran ruudussa)
    JSR.W HP_PiirraAmmukset93
    NOP #3

org !ROM_HardPeli_93_Alku

; NORMALissa ja ilman valkeaa sädettä vain yksi tarkistus ruudussa; muuten ajetaan valkovälkkyvä piirtosilmukka.
HP_PiirraAmmukset93:
    LDA.L HP_ValkeaSade
    BNE .valkea
    LDX.W #$0008
    STX.W ProjectileIndex
    RTS
  .valkea:
    PLA
    JML HP_DrawProjectilesValkea

warnpc !ROM_HardPeli_93_Loppu+1

org HP_Viholliset_F0Loppu

HP_AmmusBitit:
    dw $0001, $0002, $0004, $0008, $0010

; Kutsutaan InitializeProjectile:stä (DB = $93, X = ammuspaikka, Y = datataulukko pankissa $93).
; Palauttaa A = vahinko (N-lippu asetettuna .dontCrash-tarkistusta varten). X ja Y säilyvät.
HP_AlustaAmmus:
    LDA.L V2_PeliValinta
    BEQ .nopea
    CPX.W #$000A
    BCS .eiMaskia
    LDA.L HP_AmmusBitit,X
    EOR.W #$FFFF
    AND.L HP_ValkeaSade
    STA.L HP_ValkeaSade
  .eiMaskia:
    LDA.W $0000,Y                   ; alkuperäinen vahinko (DB = $93)
    BMI .tallenna                   ; negatiivinen = pelin oma crash-tarkistus
    CPX.W #$000A
    BCS .tallenna
    PHA
    LDA.L BR_Tila
    BNE .normaali
    LDA.L BR_Vaikea
    BNE .normaali
    LDA.W HyperBeam
    BNE .normaali
    LDA.W SamusProjectile_Types,X
    BIT.W #$0F00                    ; vain säteet (ei ohjukset, pommit, SBA)
    BNE .normaali
    LDA.W Energy
    BEQ .normaali
    CMP.W MaxEnergy
    BNE .normaali
    ; 100 % HP: merkitse ammus valkoiseksi ja kerro vahinko 1,25x (dmg + dmg/4)
    LDA.L HP_AmmusBitit,X
    ORA.L HP_ValkeaSade
    STA.L HP_ValkeaSade
    PLA
    PHA
    LSR
    LSR
    CLC
    ADC.B $01,S
    STA.B $01,S
  .normaali:
    PLA
    BRA .tallenna
  .nopea:
    LDA.W $0000,Y
  .tallenna:
    STA.W SamusProjectile_Damages,X
    ORA.W #$0000                    ; N-lippu BPL .dontCrash -hypylle
    RTL

; Tyhjennä valkean säteen lippu, kun ammus poistuu. X ja Y säilyvät.
HP_TyhjennaAmmus:
    STZ.W SamusProjectile_Types,X
    STZ.W SamusProjectile_Damages,X
    LDA.L HP_ValkeaSade
    BEQ .paluu
    CPX.W #$000A
    BCS .paluu
    LDA.L HP_AmmusBitit,X
    EOR.W #$FFFF
    AND.L HP_ValkeaSade
    STA.L HP_ValkeaSade
  .paluu:
    RTL

; Kopio DrawProjectiles-silmukasta ($938257-$9382FC), jota ajetaan vain kun ilmassa on 100 % HP -säde (HP_ValkeaSade != 0).
HP_DrawProjectilesValkea:
    LDX.W #$0008
    STX.W ProjectileIndex
  .loop:
    LDA.W SamusProjectile_InstructionPointers,X
    BNE +
    JMP.W .next
+   LDA.W SamusProjectile_Types,X
    BIT.W #$0F10
    BNE .noFlickering
    BIT.W #$000C
    BNE .spazerPlasma
    TXA
    BIT.W #$0002
    BNE .odd
    LDA.W NMI_FrameCounter
    BIT.W #$0001
    BNE .draw
    BRA .next
  .odd:
    LDA.W NMI_FrameCounter
    BIT.W #$0001
    BNE .next
    BRA .draw
  .spazerPlasma:
    TXA
    BIT.W #$0002
    BNE .spOdd
    LDA.W NMI_FrameCounter
    BIT.W #$0002
    BNE .next
    BRA .draw
  .spOdd:
    LDA.W NMI_FrameCounter
    BIT.W #$0002
    BEQ .next
    BRA .draw
  .noFlickering:
    AND.W #$0F00
    CMP.W #$0300
    BPL .next
  .draw:
    LDA.W CeresStatus
    BPL .noRotation
    JSL Calculate_ProjectilePosition_InRotatingElevatorRoom
    LDA.B DP_Temp12
    BRA .posReady
  .noRotation:
    LDA.W SamusProjectile_XPositions,X
    SEC
    SBC.W Layer1XPosition
    STA.B DP_Temp14
    LDA.W SamusProjectile_YPositions,X
    SEC
    SBC.W Layer1YPosition
    STA.B DP_Temp12
  .posReady:
    AND.W #$FF00
    BNE .offscreen
    LDA.W SamusProjectile_SpritemapPointers,X
    BPL .loadIndex
    JSR HP_PiirraAmmus
    BRA .loadIndex
  .offscreen:
    LDA.W SamusProjectile_SpritemapPointers,X
    BPL .loadIndex
    JSL RTL_818AB7
  .loadIndex:
    LDX.W ProjectileIndex
  .next:
    DEX
    DEX
    STX.W ProjectileIndex
    BMI .echoes
    JMP.W .loop
  .echoes:
    JSL DrawShinesparkCrashEchoProjectiles
    JSL HandleProjectileTrails
    PLP
    RTL

; Piirrä ammus OAMiin; jos se ammuttiin 100 % energialla, väläytä spritepaletilla 0 (valkoinen) 4 ruudun jaksolla.
HP_PiirraAmmus:
    CPX.W #$000A
    BCS .tavallinen
    LDA.L HP_ValkeaSade
    AND.L HP_AmmusBitit,X
    BEQ .tavallinen
    LDA.W NMI_FrameCounter
    AND.W #$0004                    ; riippumaton sekä normaalien (&1) että Spazer/Plasman (&2) piirtosuodatuksesta
    BEQ .tavallinen
    LDA.W OAMStack
    PHA
    JSL AddProjectileSpritemapToOAM
    PLA
    TAY
  .silmukka:
    CPY.W OAMStack
    BEQ .valmis
    LDA.W OAMLow+2,Y
    AND.W #$F1FF                    ; spritepaletti 0 = valkoinen
    STA.W OAMLow+2,Y
    TYA
    CLC
    ADC.W #$0004
    AND.W #$01FF
    TAY
    BRA .silmukka
  .valmis:
    RTS
  .tavallinen:
    JSL AddProjectileSpritemapToOAM
    RTS

HP_Sade_F0Loppu:
