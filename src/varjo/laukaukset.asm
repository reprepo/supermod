; Varjo-Samuksen laukaukset ja pommit. Varjon oma liike käyttää samoja taulukoita: kappale 0 on varjo, 1-8 laukauksia.
; Kutsut JSL:llä, DB = $A3 (taulukot VS_T_...). X = kappale * 2.

VS_KX           = !Varjo_RAM_Alku+$20   ; paikka huoneessa, pikseleinä
VS_KY           = !Varjo_RAM_Alku+$32
VS_KXS          = !Varjo_RAM_Alku+$44   ; ja 1/256 pikseleinä
VS_KYS          = !Varjo_RAM_Alku+$56
VS_KVX          = !Varjo_RAM_Alku+$68   ; nopeus, 1/256 pikseliä ruudussa
VS_KVY          = !Varjo_RAM_Alku+$7A
VS_KLaji        = !Varjo_RAM_Alku+$8C   ; 0 = vapaa, muuten !L_...
VS_KAika        = !Varjo_RAM_Alku+$9E
VS_KSuunta      = !Varjo_RAM_Alku+$B0   ; ampumasuunta 0-9 kuten pelissä: 0 ylös, 2 oikealle, 4 ja 5 alas, 7 vasemmalle, 9 ylös
VS_KLista       = !Varjo_RAM_Alku+$C2   ; kuvan paikka ammuksen käskylistassa, pankki $93
VS_KKuvaAika    = !Varjo_RAM_Alku+$D4   ; ruutuja seuraavaan kuvaan
!VS_Kappaleita  = 9

!L_Sade         = 1
!L_Ohjus        = 2
!L_Super        = 3
!L_Pommi        = 4
!L_Rajahdys     = 5

; Areenan rajat pikseleinä: huoneen kartta huoneet/varjo.txt
!VS_Lattia      = 192
!VS_Katto       = 48
!VS_Vasen       = 16
!VS_Oikea       = 240

; Siirtää kappaletta X nopeutensa verran. X säilyy.
VS_Siirra:
    SEP #$20
    LDA.L VS_KXS,X
    CLC
    ADC.L VS_KVX,X
    STA.L VS_KXS,X
    LDA.L VS_KVX+1,X
    BPL .x_pos
    REP #$20
    ORA.W #$FF00
    BRA .x_lisaa
  .x_pos:
    REP #$20
    AND.W #$00FF
  .x_lisaa:
    ADC.L VS_KX,X
    STA.L VS_KX,X
    SEP #$20
    LDA.L VS_KYS,X
    CLC
    ADC.L VS_KVY,X
    STA.L VS_KYS,X
    LDA.L VS_KVY+1,X
    BPL .y_pos
    REP #$20
    ORA.W #$FF00
    BRA .y_lisaa
  .y_pos:
    REP #$20
    AND.W #$00FF
  .y_lisaa:
    ADC.L VS_KY,X
    STA.L VS_KY,X
    RTL

; Etsii vapaan laukauksen. C = 1 ja X = kappale, tai C = 0.
VS_VapaaLaukaus:
    LDX.W #(!VS_Kappaleita-1)*2
-   LDA.L VS_KLaji,X
    BEQ .loytyi
    DEX
    DEX
    BNE -
    CLC
    RTS
  .loytyi:
    SEC
    RTS

; Varjo ampuu suosimallaan aseella. A = suunta 0-9.
VS_Ammu:
    STA.B DP_Temp16
    JSR VS_VapaaLaukaus
    BCS +
    RTL
+   LDA.L VS_Ase
    CMP.W #$0003
    BNE +
    LDA.W #$0000                        ; pommien suosija ampuu säteellä
+   INC
    STA.L VS_KLaji,X
    PHA
    LDA.B DP_Temp16
    STA.L VS_KSuunta,X
    ASL
    TAY
    LDA.W VS_T_SuuKX,Y
    CLC
    ADC.L VS_KX
    STA.L VS_KX,X
    LDA.W VS_T_SuuKY,Y
    CLC
    ADC.L VS_KY
    STA.L VS_KY,X
    LDA.W #$0000
    STA.L VS_KXS,X
    STA.L VS_KYS,X
    STA.L VS_KAika,X
    PHX
    LDA.L VS_Taso
    TAX
    LDA.W VS_T_Nopeus,X
    PLX
    STA.B DP_Temp18                     ; suora nopeus, ja vinoon noin 0,7 siitä
    LSR
    STA.B DP_Temp1A
    LSR #2
    CLC
    ADC.B DP_Temp1A
    STA.B DP_Temp1A
    LDA.W VS_T_SuuntaX,Y
    JSR .nopeus
    STA.L VS_KVX,X
    LDA.W VS_T_SuuntaY,Y
    JSR .nopeus
    STA.L VS_KVY,X
    JSR VS_LaukauksenLista
    PLA
    CMP.W #!L_Sade
    BEQ .sade
    INC                                 ; ohjus 3, superohjus 4
    BRA +
  .sade:
    LDA.W #$0017                        ; ladattu säde
+   JSL QueueSound_Lib1_Max6
    RTL
  .nopeus:                              ; A = 0, 1 = suora, 2 = vino, ylin bitti = miinus
    STA.B DP_Temp1C
    AND.W #$0003
    BEQ .nolla
    DEC
    BEQ .suora
    LDA.B DP_Temp1A
    BRA +
  .suora:
    LDA.B DP_Temp18
+   BIT.B DP_Temp1C
    BPL .nolla
    EOR.W #$FFFF
    INC
  .nolla:
    RTS

; Pommi varjon kohdalle.
VS_LaskePommi:
    JSR VS_VapaaLaukaus
    BCS +
    RTL
+   LDA.W #!L_Pommi
    STA.L VS_KLaji,X
    LDA.L VS_KX
    STA.L VS_KX,X
    LDA.L VS_KY
    STA.L VS_KY,X
    PHX
    LDA.L VS_Taso
    TAX
    LDA.W VS_T_PommiSytytys,X
    PLX
    STA.L VS_KAika,X
    JSR VS_LaukauksenLista
    LDA.W #$0007
    JSL QueueSound_Lib1_Max6
    RTL

VS_TyhjennaLaukaukset:
    LDX.W #(!VS_Kappaleita-1)*2
    LDA.W #$0000
-   STA.L VS_KLaji,X
    DEX
    DEX
    BNE -
    RTL

; Joka ruudulla vihollisen tekoälystä.
VS_LaukausRuutu:
    LDX.W #(!VS_Kappaleita-1)*2
  .laukaus:
    LDA.L VS_KLaji,X
    BNE +
    JMP .seuraava
+   CMP.W #!L_Pommi
    BEQ .pommi
    BCS .rajahdys
    JSL VS_Siirra
    LDA.L VS_KX,X
    CMP.W #!VS_Vasen
    BCC .seinaan
    CMP.W #!VS_Oikea
    BCS .seinaan
    LDA.L VS_KY,X
    CMP.W #!VS_Katto
    BCC .seinaan
    CMP.W #!VS_Lattia
    BCS .seinaan
    LDA.W #$0005
    JSR VS_OsuuSamukseen
    BCC .seuraava
    JSR VS_Satuta
    BRA .pois
  .seinaan:
    LDA.L VS_KLaji,X
    CMP.W #!L_Sade
    BEQ .pois
    LDA.W #$0003                        ; ohjus räjähtää seinään, mutta räjähdys ei satuta
    JSR VS_Savu
  .pois:
    LDA.W #$0000
    STA.L VS_KLaji,X
    BRA .seuraava
  .pommi:
    LDA.L VS_KAika,X
    DEC
    STA.L VS_KAika,X
    BNE .seuraava
    LDA.W #!L_Rajahdys
    STA.L VS_KLaji,X
    LDA.W #$000A
    STA.L VS_KAika,X
    LDA.W #$001D
    JSR VS_Savu
    LDA.W #$0008
    JSL QueueSound_Lib2_Max6
    BRA .seuraava
  .rajahdys:
    LDA.W #!VS_RajahdysSade
    JSR VS_OsuuSamukseen
    BCC +
    JSR VS_Satuta
+   LDA.L VS_KAika,X
    DEC
    STA.L VS_KAika,X
    BEQ .pois
  .seuraava:
    DEX
    DEX
    BEQ .valmis
    JMP .laukaus
  .valmis:
    RTL

; A = räjähdyksen numero (spriteolio). X säilyy.
VS_Savu:
    STA.B DP_Temp16
    LDA.L VS_KX,X
    STA.B DP_Temp12
    LDA.L VS_KY,X
    STA.B DP_Temp14
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
    RTS

; A = kappaleen säde. C = 1, jos kappale X osuu Samukseen, joka voi ottaa vahinkoa.
VS_OsuuSamukseen:
    STA.B DP_Temp12
    LDA.W SamusInvincibilityTimer
    BNE .ei
    LDA.L VS_KX,X
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.B DP_Temp12
    BMI +
    CMP.W SamusXRadius
    BCS .ei
+   LDA.L VS_KY,X
    SEC
    SBC.W SamusYPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.B DP_Temp12
    BMI +
    CMP.W SamusYRadius
    BCS .ei
+   SEC
    RTS
  .ei:
    CLC
    RTS

; Laukaus X vahingoittaa Samusta. X säilyy.
VS_Satuta:
    LDA.L VS_KLaji,X
    ASL
    TAY
    LDA.W VS_T_Vahinko-2,Y
    PHA
    LDY.W #$0000
    LDA.L VS_KX,X
    CMP.W SamusXPosition
    BCS +
    INY                                 ; laukaus tuli vasemmalta: Samus lentää oikealle
+   PLA
    JSL VS_KerroVahinko
    JSL V2_SatutaSamusta
    RTS

; A = vahinko NORMALissa. Palauttaa vahingon kierroksen vaikeudella. X ja Y säilyvät.
VS_KerroVahinko:
    PHA
    LDA.L VS_Taso
    BNE .hard
    PLA
    RTL
  .hard:
    PLA
    PHX
    STA.B DP_Temp12
    LDX.W #!VS_HardKerroin
    LDA.W #$0000
    CLC
-   ADC.B DP_Temp12
    DEX
    BNE -
    LSR #2
    PLX
    RTL

; Huoneen main-ASM:stä varjon piirron jälkeen. Kuvat ovat pelin omia: pelaajan säde, ohjukset ja pommi, mutta varjon väreissä.
VS_PiirraLaukaukset:
    PHB
    PEA.W $9393
    PLB
    PLB
    LDA.W #!Varjo_AmmusPaletti
    STA.B DP_Temp16
    LDX.W #(!VS_Kappaleita-1)*2
  .laukaus:
    LDA.L VS_KLaji,X
    BEQ .seuraava
    CMP.W #!L_Rajahdys
    BEQ .seuraava
    JSR VS_LaukauksenKuva
    LDA.L VS_KX,X
    SEC
    SBC.W Layer1XPosition
    STA.B DP_Temp14
    LDA.L VS_KY,X
    SEC
    SBC.W Layer1YPosition
    STA.B DP_Temp12
    JSR VS_PiirraAmmus
  .seuraava:
    DEX
    DEX
    BNE .laukaus
    PLB
    RTL

; Nopea piirto areenan sisällä oleville ammuksille (kaikki spritemapit mahtuvat +-40 px sisään). Reunoilla pelin oma rutiini.
VS_PiirraAmmus:
    LDA.B DP_Temp14
    SEC
    SBC.W #40
    CMP.W #176
    BCS .hidas
    LDA.B DP_Temp12
    SEC
    SBC.W #40
    CMP.W #144
    BCS .hidas
    LDA.W $0000,Y
    BEQ .paluu
    STA.B DP_Temp18
    ASL #2
    CLC
    ADC.W OAMStack
    CMP.W #$0201
    BCS .hidas
    PHX
    LDX.W OAMStack
    INY
    INY
  .silmukka:
    LDA.W $0000,Y
    BMI .iso
    CLC
    ADC.B DP_Temp14
    STA.W OAMLow,X
  .y:
    LDA.W $0002,Y
    CLC
    ADC.B DP_Temp12
    STA.W OAMLow+1,X
    LDA.W $0003,Y
    AND.W #$F1FF
    ORA.B DP_Temp16
    STA.W OAMLow+2,X
    INX #4
    TYA
    CLC
    ADC.W #$0005
    TAY
    DEC.B DP_Temp18
    BNE .silmukka
    STX.W OAMStack
    PLX
  .paluu:
    RTS
  .iso:
    CLC
    ADC.B DP_Temp14
    STA.W OAMLow,X
    LDA.L MapOfOAMIndexToHighOAM_address,X
    STA.B DP_Temp1C
    LDA.B (DP_Temp1C)
    ORA.L MapOfOAMIndex_sizeBit,X
    STA.B (DP_Temp1C)
    BRA .y
  .hidas:
    JSL AddSpritemapToOAM
    RTS

; Uuden laukauksen X kuvalista lajin ja suunnan mukaan. X säilyy.
VS_LaukauksenLista:
    PHX
    LDA.L VS_KSuunta,X
    ASL
    STA.B DP_Temp12
    LDA.L VS_KLaji,X
    CMP.W #!L_Pommi
    BEQ .pommi
    CMP.W #!L_Sade
    BNE .ohjus
    LDA.W EquippedBeams
    AND.W #$000F
    CMP.W #$000C                        ; Plasma ja Spazer yhtä aikaa: taulukossa ei ole sellaista
    BCC +
    AND.W #$000B
+   ASL
    TAX
    LDA.L SamusProjectileDataPointers_ChargedBeams,X
    BRA .lista
  .pommi:
    STZ.B DP_Temp12
    LDA.W #$0006                        ; NonBeam-taulukon kohta 5
  .ohjus:                               ; ohjus 1, superohjus 2
    DEC
    ASL
    TAX
    LDA.L SamusProjectileDataPointers_NonBeam,X
  .lista:
    CLC
    ADC.B DP_Temp12
    TAX
    LDA.L $930002,X                     ; ensin vahinko, sitten listat
    PLX
    STA.L VS_KLista,X
    LDA.W #$0001
    STA.L VS_KKuvaAika,X
    RTS

; X = laukaus. DB = $93. Palauttaa Y = spritekuva pankissa $93. X säilyy.
VS_LaukauksenKuva:
    LDA.L VS_KLista,X
    TAY
    LDA.L VS_KKuvaAika,X
    DEC
    STA.L VS_KKuvaAika,X
    BNE .kuva
    TYA
    CLC
    ADC.W #$0008
    TAY
  .kasky:
    LDA.W $0000,Y
    BPL .aika
    CMP.W #Instruction_SamusProjectile_GotoY
    BNE .loppu
    LDA.W $0002,Y
    TAY
    BRA .kasky
  .loppu:                               ; lista loppui: viimeinen kuva jää
    TYA
    SEC
    SBC.W #$0008
    TAY
    LDA.W #$7FFF
  .aika:
    STA.L VS_KKuvaAika,X
    TYA
    STA.L VS_KLista,X
  .kuva:
    LDA.W $0002,Y
    TAY
    RTS

warnpc !ROM_Varjo_A2_Loppu+1
