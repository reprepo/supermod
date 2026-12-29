; Varjo-Samuksen taistelu. Varjo on pelin tavallinen vihollinen, joten ammukset, power bomb ja kosketus kulkevat pelin omaa reittiä.
; Kuvan piirtää huoneen main-ASM (VS_HuoneRuutu).
;
; Kulku: ALKU (peilikuva pimeässä) -> PEILI -> VAROITUS -> hyökkäys -> PALUU -> PEILI ...
; HARDissa kunto !VS_RaivoRaja aloittaa raivon: RAIVOON -> VAROITUS -> hyökkäys -> VAROITUS ... eikä varjo enää peilaa.

VS_Tila         = !Varjo_RAM_Alku+$00
VS_Aika         = !Varjo_RAM_Alku+$02   ; ruutuja tilan alusta
VS_Taso         = !Varjo_RAM_Alku+$04   ; taulukoiden indeksi: 0 = NORMAL, 2 = HARD
VS_Luotu        = !Varjo_RAM_Alku+$06   ; 1 = vihollinen on luotu
VS_Suunta       = !Varjo_RAM_Alku+$08   ; 0 = varjo katsoo oikealle, 2 = vasemmalle
VS_Kerrat       = !Varjo_RAM_Alku+$0A
VS_Ajastin      = !Varjo_RAM_Alku+$0C
VS_Ase          = !Varjo_RAM_Alku+$0E   ; varjon suosima ase: 0 = säde, 1 = ohjus, 2 = superohjus, 3 = pommit
VS_Ampui        = !Varjo_RAM_Alku+$10   ; ruutuja, ennen kuin varjo voi vastata laukaukseen
VS_Hiljaa       = !Varjo_RAM_Alku+$12   ; ruutuja varjon edellisestä laukauksesta
VS_Raivossa     = !Varjo_RAM_Alku+$14
VS_Hyokkays     = !Varjo_RAM_Alku+$16   ; seuraava tai viimeksi tehty hyökkäys: tilan numero
VS_Edelliset    = !Varjo_RAM_Alku+$18   ; pelaajan ammuspaikat, jotka olivat käytössä edellisellä ruudulla
VS_Ilmassa      = !Varjo_RAM_Alku+$1A
VS_Valahdys     = !Varjo_RAM_Alku+$1C   ; 1 = varoitus: varjo vilkkuu
VS_Kohta        = !Varjo_RAM_Alku+$1E   ; kohta renkaassa
!VS_Rengas      = !Varjo_RAM_Alku+$100  ; Samuksen 32 viimeistä ruutua: x, y, asento ja kuva
VS_Voitettu     = $7FFA28               ; 1 = varjo on voitettu tällä kierroksella

!T_Alku         = 0
!T_Peili        = 1
!T_Varoitus     = 2
!T_Juoksu       = 3
!T_Hyppy        = 4
!T_Sarja        = 5
!T_Pallo        = 6
!T_Syoksy       = 7
!T_Paluu        = 8
!T_Raivoon      = 9
!T_Kuolema      = 10
!T_Valmis       = 11

!VS_Kuolinaika  = 170
!VS_Musiikki    = $24                   ; Ridleyn ja Draygonin taistelu
!VS_Kappale     = 5
!VS_Liikkuu     = $0900                 ; ominaisuudet: näkymätön (piirretään itse) ja toimii myös kuvan ulkopuolella
!VS_Aineeton    = $0D00

org !ROM_Varjo_A0_Alku
VS_Otsikko:
    dw $0000, $0000, !VS_Kunto_N, 0, 8, 21      ; laatat, paletti, kunto, vahinko, leveys ja korkeus
    db VS_MainAI>>16, 0
    dw $0066, 0, VS_InitAI, 1, 0                ; huuto osumasta, pomo, alustus, osia, -
    dw VS_MainAI, CommonA3_GrappleAI_CancelGrappleBeam, VS_MainAI, VS_MainAI
    dw 0, 0 : dd 0
    dw VS_PowerBombAI, 0 : dd 0
    dw VS_TouchAI, VS_ShotAI, 0
    dl Tiles_Boyon
    db 5
    dw EnemyDropChances_Ridley_RidleyCeres, VS_Haavoittuvuudet, 0
VS_OtsikkoLoppu:
assert VS_OtsikkoLoppu-VS_Otsikko == $40, "Varjon vihollisotsikko on väärän kokoinen"
warnpc !ROM_Varjo_A0_Loppu+1

org !ROM_Varjo_B4_Alku
VS_Haavoittuvuudet:                     ; puolikkaina: 2 = täysi vahinko. $80 = ei jäädy
    db $81,$81,$81,$81,$81,$81,$81,$81,$81,$81,$81,$81      ; lataamattomat säteet
    db $82,$82,$82,$82,$80,$80,$80,$82,$80,$80              ; ohjus, super, pommi, power bomb, vauhti, shinespark, screw, ladattu
warnpc !ROM_Varjo_B4_Loppu+1

org !ROM_Varjo_A3_Alku

macro VS_Taulu(nimi)
VS_T_<nimi>: dw !VS_<nimi>_N, !VS_<nimi>_H
endmacro
%VS_Taulu(Kunto)
%VS_Taulu(PeiliAika)
%VS_Taulu(AmpumaVali)
%VS_Taulu(OmaLaukaus)
%VS_Taulu(Varoitus)
%VS_Taulu(Juoksu)
%VS_Taulu(JuoksuAmpuu)
%VS_Taulu(JuoksuKerrat)
%VS_Taulu(HyppyKerrat)
%VS_Taulu(HyppyTauko)
%VS_Taulu(SarjaVali)
%VS_Taulu(SarjaKerrat)
%VS_Taulu(Pallo)
%VS_Taulu(PommiVali)
%VS_Taulu(PommiSytytys)
%VS_Taulu(Nopeus)

VS_T_Vahinko:                           ; laukauksen lajin mukaan 1-5
    dw !VS_Vahinko_Sade, !VS_Vahinko_Ohjus, !VS_Vahinko_Super, 0, !VS_Vahinko_Pommi
; Suunnat 0-9: ylös, ylävinoon, oikealle, alavinoon, alas ja samat vasemmalle katsoen toisin päin. 1 = suora, 2 = vino, $8000 = miinus
VS_T_SuuntaX:   dw 0, 2, 1, 2, 0, 0, $8002, $8001, $8002, 0
VS_T_SuuntaY:   dw $8001, $8002, 0, 2, 1, 1, 2, 0, $8002, $8001
VS_T_SuuKX:     dw 2, 14, 16, 14, 2, -2, -14, -16, -14, -2
VS_T_SuuKY:     dw -24, -14, -3, 8, 16, 16, 8, -3, -14, -24
; Asento, kun varjo katsoo oikealle ja vasemmalle
VS_A_Seisoo:    dw $0001, $0002
VS_A_Juoksee:   dw $000B, $000C
VS_A_Kierre:    dw $0019, $001A
VS_A_Pallo:     dw $001E, $001F
VS_A_Kyykky:    dw $0027, $0028
VS_A_Putoaa:    dw $0029, $002A
VS_A_Syoksy:    dw $00C9, $00CA
VS_A_Kolhu:     dw $0053, $0054

VS_Asukas:                              ; SpawnEnemy: otsikko, x, y, käskyt, ominaisuudet
    dw VS_Otsikko, $00D0, !VS_Lattia-21, 0, !VS_Aineeton, 0, 0, 0
VS_TyhjaKuva:                           ; osumia ei tutkita, jos vihollisella ei ole kuvaa
    dw $0000

; --- Huone ----------------------------------------------------------------------

; Setup-ASM: huone on pimeä, ja varjo on Samuksen peilikuva.
VS_HuoneAlku:
    PHB
    PHK
    PLB
    LDX.W #!Varjo_RAM_Koko-2
    LDA.W #$0000
-   STA.L !Varjo_RAM_Alku,X
    DEX
    DEX
    BPL -
    STA.L VS_Voitettu
    JSL Varjo_Alusta
    JSL V2_NollaaPomo
    LDA.L BR_Vaikea
    ASL
    STA.L VS_Taso
    JSL Varjo_Suosikki
    STA.L VS_Ase
    LDA.W #!VS_Valo
    LDY.W #!VS_RaivoValo
    JSL V2_ValoAlusta
    LDX.W #$00BE                        ; kuva kirkastuu pimeään huoneeseen
    LDA.W #$0000
-   STA.L TargetPalettes_BGP2,X
    DEX
    DEX
    BPL -
    LDA.W #$7FFF
    STA.L V2_Pimea
    LDA.W #$0001
    STA.L Varjo_Nakyy
    STA.L Varjo_Peili
    PLB
    RTL

; Main-ASM, joka ruudulla spritejen piirron jälkeen.
VS_HuoneRuutu:
    PHB
    PHK
    PLB
    LDA.L VS_Luotu
    BNE +
    INC
    STA.L VS_Luotu
    LDX.W #VS_Asukas
    JSL SpawnEnemy
    LDA.W #$0040                        ; huoneen oma vihollislista on tyhjä, ja ilman tätä peli ei käsittele vihollisia
    STA.W FirstFreeEnemyIndex
+   LDA.L Varjo_Peili
    CMP.W #$0001
    BNE .oma
    JSR VS_PeiliPaikka
  .oma:
    LDA.L VS_KX
    STA.L Varjo_X
    LDA.L VS_KY
    STA.L Varjo_Y
    JSL Varjo_Piirra
    JSL VS_PiirraLaukaukset
    PLB
    RTL

VS_PeiliPaikka:                         ; huone on yhden ruudun levyinen ja symmetrinen
    LDA.W #$0100
    SEC
    SBC.W SamusXPosition
    STA.L VS_KX
    LDA.W SamusYPosition
    STA.L VS_KY
    RTS

; --- Vihollisen rutiinit --------------------------------------------------------

VS_InitAI:
    LDX.W EnemyIndex
    LDA.W #VS_TyhjaKuva
    STA.W Enemy_spritemap,X
    LDA.L VS_Taso
    TAY
    LDA.W VS_T_Kunto,Y
    STA.W Enemy_health,X
    RTL

VS_ShotAI:
    JSL NormalEnemyShotAI_NoDeathCheck_NoEnemyShotGraphic_External
    RTL

VS_PowerBombAI:
    LDX.W EnemyIndex
    LDA.W Enemy_properties,X
    BIT.W #$0400                        ; aineeton varjo ei ota vahinkoa power bombistakaan
    BNE +
    JSL NormalEnemyPowerBombAI_NoDeathCheck_External
+   RTL

VS_TouchAI:
    LDA.W SamusInvincibilityTimer
    BNE .paluu
    LDY.W #$0000
    LDA.L VS_KX
    CMP.W SamusXPosition
    BCS +
    INY
+   LDA.W #!VS_Vahinko_Kosketus
    JSL VS_KerroVahinko
    JSL V2_SatutaSamusta
  .paluu:
    RTL

VS_MainAI:
    JSL V2_ValoRuutu
    LDA.L VS_Tila
    CMP.W #!T_Raivoon
    BCS .tila
    LDX.W EnemyIndex
    LDA.W Enemy_health,X
    BEQ .kuoli
    CMP.W #!VS_RaivoRaja
    BCS .tila
    LDA.L VS_Taso
    BEQ .tila                           ; raivo on vain HARDissa
    LDA.L VS_Raivossa
    BNE .tila
    JSR VS_AloitaRaivo
    BRA .tila
  .kuoli:
    JSR VS_AloitaKuolema
  .tila:
    LDA.L VS_Aika
    INC
    STA.L VS_Aika
    LDA.L VS_Tila
    ASL
    TAX
    JSR.W (.tilat,X)
    JSR VS_Vihollinen
    JSL VS_LaukausRuutu
    RTL
  .tilat:
    dw VS_Alku, VS_Peili, VS_Varoitus, VS_Juoksu, VS_Hyppy, VS_Sarja, VS_Pallo, VS_Syoksy, VS_Paluu, VS_Raivoon, VS_Kuolema, VS_Valmis

; Vihollisen paikka ja osuma-alue varjon asennon mukaan, ja osuman välähdys.
VS_Vihollinen:
    LDX.W EnemyIndex
    LDA.L VS_KX
    STA.W Enemy_XPosition,X
    LDA.L VS_KY
    STA.W Enemy_YPosition,X
    JSR VS_Sade
    STA.W Enemy_YHitboxRadius,X
    LDA.W Enemy_flashTimer,X
    ORA.L VS_Valahdys
    BEQ +
    LDA.W NMI_FrameCounter
    AND.W #$0002
    LSR
+   STA.L Varjo_Vilkku
    RTS

; Palauttaa A = varjon asennon korkeus keskeltä. X säilyy.
VS_Sade:
    PHX
    LDA.L Varjo_Peili
    CMP.W #$0001
    BNE +
    LDA.W Pose
    BRA ++
+   LDA.L Varjo_Asento
++  ASL #3
    TAX
    LDA.L PoseDefinitions_YRadius,X
    AND.W #$00FF
    PLX
    RTS

; A = ominaisuudet
VS_Ominaisuudet:
    LDX.W EnemyIndex
    STA.W Enemy_properties,X
    RTS

; Y = asentotaulukko. Asento varjon suunnan mukaan.
VS_Asento:
    TYA
    CLC
    ADC.L VS_Suunta
    TAX
    LDA.W $0000,X
    JSL Varjo_AsetaAsento
    RTS

; Y = vaikeuden taulukko. Palauttaa sen arvon.
VS_Arvo:
    TYA
    CLC
    ADC.L VS_Taso
    TAX
    LDA.W $0000,X
    RTS

VS_KatsoSamukseen:
    LDA.W SamusXPosition
    CMP.L VS_KX
    LDA.W #$0000
    BCS +
    LDA.W #$0002
+   STA.L VS_Suunta
    RTS

; A = nopeus. Varjo liikkuu katseensa suuntaan.
VS_Eteenpain:
    PHA
    LDA.L VS_Suunta
    BEQ +
    PLA
    EOR.W #$FFFF
    INC
    STA.L VS_KVX
    RTS
+   PLA
    STA.L VS_KVX
    RTS

; Vaakasuora laukaus katseen suuntaan.
VS_AmmuEteen:
    LDA.L VS_Suunta
    BEQ +
    LDA.W #$0005
+   CLC
    ADC.W #$0002                        ; 2 = oikealle, 7 = vasemmalle
    JSL VS_Ammu
    RTS

; Painovoima, lattia ja seinät. C = 1, jos varjo osui seinään.
VS_Liiku:
    LDA.L VS_Ilmassa
    BEQ +
    LDA.L VS_KVY
    CLC
    ADC.W #!VS_Painovoima
    STA.L VS_KVY
+   LDX.W #$0000
    JSL VS_Siirra
    JSR VS_Sade
    STA.B DP_Temp12
    LDA.W #!VS_Lattia
    SEC
    SBC.B DP_Temp12
    STA.B DP_Temp12
    LDA.L VS_Ilmassa
    BEQ .lattialla
    LDA.L VS_KVY
    BMI .ylos
    LDA.L VS_KY
    CMP.B DP_Temp12
    BCC .seinat
    LDA.W #$0000
    STA.L VS_Ilmassa
    STA.L VS_KVY
  .lattialla:
    LDA.B DP_Temp12
    STA.L VS_KY
    BRA .seinat
  .ylos:
    LDA.L VS_KY
    CMP.W #!VS_Katto+16
    BCS .seinat
    LDA.W #!VS_Katto+16
    STA.L VS_KY
    LDA.W #$0000
    STA.L VS_KVY
  .seinat:
    LDA.L VS_KX
    CMP.W #!VS_Vasen+12
    BCS +
    LDA.W #!VS_Vasen+12
    BRA .seina
+   CMP.W #!VS_Oikea-12
    BCC .vapaa
    LDA.W #!VS_Oikea-12
  .seina:
    STA.L VS_KX
    SEC
    RTS
  .vapaa:
    CLC
    RTS

VS_Pysahdy:
    LDA.W #$0000
    STA.L VS_KVX
    STA.L VS_KVY
    RTS

; A = uusi tila
VS_Tilaan:
    STA.L VS_Tila
    LDA.W #$0000
    STA.L VS_Aika
    STA.L VS_Ajastin
    RTS

; --- Tilat ----------------------------------------------------------------------

VS_Alku:
    JSR VS_PeiliPaikka
    LDA.L VS_Aika
    CMP.W #!VS_AlkuAika
    BCS +
    RTS
+   LDA.W #$0001
    STA.L V2_Vaihe
    STA.L V2_Pimea                      ; valo syttyy seuraavalla ruudulla
    LDA.W #!VS_Kappale
    JSL QueueMusicDataOrTrack_8FrameDelay
; Varjosta tulee taas peilikuva.
VS_AloitaPeili:
    JSR VS_PeiliPaikka                  ; siirretään peilipaikkaan ennen kiinteäksi muuttamista, ettei vanha katoamispaikka osu
    LDA.W #!VS_Liikkuu
    JSR VS_Ominaisuudet
    LDA.W #$0000
    STA.L VS_Hiljaa
    STA.L VS_Valahdys
    INC
    STA.L Varjo_Nakyy
    STA.L Varjo_Peili
    LDA.L VS_Taso
    BNE +
    LDA.W #$0002                        ; NORMAL: kuva laahaa perässä, joten varjolla on oma asento
    STA.L Varjo_Peili
    LDA.W Pose
    STA.L Varjo_Asento
    LDA.W SamusAnimationFrame
    STA.L Varjo_Ruutu
    LDX.W #$00F8
-   JSR VS_RenkaaseenX
    TXA
    SEC
    SBC.W #$0008
    TAX
    BPL -
+   LDA.W #!T_Peili
    BRA VS_Tilaan

VS_RenkaaseenX:
    LDA.W SamusXPosition
    STA.L !VS_Rengas,X
    LDA.W SamusYPosition
    STA.L !VS_Rengas+2,X
    LDA.W Pose
    STA.L !VS_Rengas+4,X
    LDA.W SamusAnimationFrame
    STA.L !VS_Rengas+6,X
    RTS

VS_Peili:
    LDA.L VS_Taso
    BEQ .laahaa
    JSR VS_PeiliPaikka
    BRA VS_Peili_ammu
  .laahaa:
    LDA.L VS_Kohta
    CLC
    ADC.W #$0008
    AND.W #$00F8
    STA.L VS_Kohta
    TAX
    JSR VS_RenkaaseenX
    TXA
    SEC
    SBC.W #!VS_PeiliViive_N*8
    AND.W #$00F8
    TAX
    LDA.W #$0100
    SEC
    SBC.L !VS_Rengas,X
    STA.L VS_KX
    LDA.L !VS_Rengas+2,X
    STA.L VS_KY
    LDA.L !VS_Rengas+4,X
    STA.L Varjo_Asento
    LDA.L !VS_Rengas+6,X
    STA.L Varjo_Ruutu
    LDA.L VS_Aika
    CMP.W #!VS_VaistoAika
    BCC VS_Peili_ammu
    JSR VS_LaukausLahestyy
    BCC VS_Peili_ammu
    JSR VS_ValitseHyokkays
VS_Vaista:                              ; hyppy ylös. Varoitus kestää ainakin siihen asti, että varjo laskeutuu
    LDA.W #-!VS_VaistoVoima
    STA.L VS_KVY
    LDA.W #$0001
    STA.L VS_Ilmassa
    LDA.L VS_KY
    CMP.W #!VS_Lattia-19
    BCC +
    LDA.W #!VS_Lattia-19
    STA.L VS_KY
+   LDY.W #VS_A_Putoaa
    JSR VS_Asento
    RTS

VS_Peili_ammu:
    JSR VS_VastaaLaukaukseen
    LDY.W #VS_T_PeiliAika
    JSR VS_Arvo
    CMP.L VS_Aika
    BCS +
    JMP VS_ValitseHyokkays
+   RTS

; C = 1, jos pelaajan säde, ohjus tai superohjus on osumassa varjoon.
VS_LaukausLahestyy:
    LDX.W #$0008
  .paikka:
    LDA.W SamusProjectile_Types,X
    BEQ .seuraava
    AND.W #$0F00
    CMP.W #$0300                        ; muut lajit ovat pommeja ja räjähdyksiä
    BCS .seuraava
    LDA.W SamusProjectile_YPositions,X
    SEC
    SBC.L VS_KY
    CLC
    ADC.W #$0020
    CMP.W #$0040
    BCS .seuraava
    LDA.L VS_KX
    SEC
    SBC.W SamusProjectile_XPositions,X
    STA.B DP_Temp12
    LDA.W SamusProjectile_Directions,X
    AND.W #$000F
    CMP.W #$0005                        ; 0-4 = oikealle, 5-9 = vasemmalle
    LDA.B DP_Temp12
    BCC +
    EOR.W #$FFFF
    INC
+   CMP.W #!VS_VaistoMatka
    BCS .seuraava
    SEC
    RTS
  .seuraava:
    DEX
    DEX
    BPL .paikka
    CLC
    RTS

; Varjo ampuu peilattuna samaan suuntaan kuin pelaaja, tai itse, jos pelaaja ei ammu.
VS_VastaaLaukaukseen:
    LDA.L VS_Hiljaa
    INC
    STA.L VS_Hiljaa
    LDA.L VS_Ampui
    BEQ +
    DEC
    STA.L VS_Ampui
+   STZ.B DP_Temp12                     ; käytössä olevat paikat
    STZ.B DP_Temp14                     ; uuden laukauksen paikka + 1
    LDX.W #$0008
    LDY.W #$0010
  .paikka:
    LDA.W SamusProjectile_Types,X
    BEQ .seuraava
    TYA
    TSB.B DP_Temp12
    AND.L VS_Edelliset
    BNE .seuraava
    TXA
    INC
    STA.B DP_Temp14
  .seuraava:
    TYA
    LSR
    TAY
    DEX
    DEX
    BPL .paikka
    LDA.B DP_Temp12
    STA.L VS_Edelliset
    LDA.L VS_Ampui
    BNE .paluu
    LDX.B DP_Temp14
    BEQ .itse
    LDA.W SamusProjectile_Directions-1,X
    AND.W #$000F
    STA.B DP_Temp12
    LDA.W #$0009
    SEC
    SBC.B DP_Temp12
    BCS .ammu
  .itse:
    LDY.W #VS_T_OmaLaukaus
    JSR VS_Arvo
    CMP.L VS_Hiljaa
    BCS .paluu
    LDA.W SamusXPosition
    CMP.L VS_KX
    LDA.W #$0002
    BCS .ammu
    LDA.W #$0007
  .ammu:
    JSL VS_Ammu
    LDA.W #$0000
    STA.L VS_Hiljaa
    LDY.W #VS_T_AmpumaVali
    JSR VS_Arvo
    STA.L VS_Ampui
  .paluu:
    RTS

; Arpoo hyökkäyksen varjon aseen mukaan ja aloittaa varoituksen. Sama hyökkäys ei tule kahdesti peräkkäin.
VS_ValitseHyokkays:
    LDA.L VS_Raivossa
    BEQ .aseesta
    LDA.W RandomNumberSeed
    BIT.W #$0300
    BNE .aseesta
    LDA.W #!T_Syoksy
    CMP.L VS_Hyokkays
    BNE .valittu
  .aseesta:
    LDA.L VS_Ase
    ASL #3
    STA.B DP_Temp12
    LDA.W RandomNumberSeed
    AND.W #$0007
  .kokeile:
    PHA
    CLC
    ADC.B DP_Temp12
    TAX
    LDA.W .hyokkaykset,X
    AND.W #$00FF
    CMP.L VS_Hyokkays
    BNE .uusi
    PLA
    INC
    AND.W #$0007
    BRA .kokeile
  .uusi:
    PLX
  .valittu:
    STA.L VS_Hyokkays
    LDA.W #$0000                        ; irti peilikuvasta
    STA.L Varjo_Peili
    INC
    STA.L VS_Valahdys
    STA.L Varjo_Nakyy
    JSR VS_Pysahdy
    JSR VS_KatsoSamukseen
    LDA.L VS_KY
    CMP.W #!VS_Lattia-22
    BCC .ilmassa
    LDA.W #$0000
    STA.L VS_Ilmassa
    LDY.W #VS_A_Kyykky
    BRA .asento
  .ilmassa:
    LDA.W #$0001
    STA.L VS_Ilmassa
    LDY.W #VS_A_Putoaa
  .asento:
    JSR VS_Asento
    JSR VS_Liiku
    LDA.W #!T_Varoitus
    JMP VS_Tilaan
  .hyokkaykset:                         ; säde, ohjus, superohjus, pommit
    db !T_Juoksu, !T_Hyppy, !T_Juoksu, !T_Sarja, !T_Hyppy, !T_Juoksu, !T_Pallo, !T_Hyppy
    db !T_Sarja, !T_Hyppy, !T_Sarja, !T_Juoksu, !T_Sarja, !T_Hyppy, !T_Sarja, !T_Pallo
    db !T_Hyppy, !T_Sarja, !T_Juoksu, !T_Hyppy, !T_Sarja, !T_Hyppy, !T_Juoksu, !T_Pallo
    db !T_Pallo, !T_Hyppy, !T_Pallo, !T_Juoksu, !T_Pallo, !T_Sarja, !T_Pallo, !T_Hyppy

VS_Varoitus:
    LDA.L VS_Taso
    ORA.L VS_Ilmassa
    BNE +
    JSR VS_LaukausLahestyy
    BCC +
    JSR VS_Vaista
+   JSR VS_KatsoSamukseen
    LDY.W #VS_A_Kyykky
    LDA.L VS_Ilmassa
    BEQ +
    LDY.W #VS_A_Putoaa
+   JSR VS_Asento
    JSL Varjo_Animoi
    JSR VS_Liiku
    LDA.L VS_Raivossa
    BEQ +
    LDA.W #!VS_Varoitus_R
    BRA ++
+   LDY.W #VS_T_Varoitus
    JSR VS_Arvo
++  CMP.L VS_Aika
    BCC +
  .paluu:
    RTS
+   LDA.L VS_Ilmassa
    BNE .paluu
    STA.L VS_Valahdys
    LDA.L VS_Hyokkays
    JSR VS_Tilaan
    LDA.L VS_Hyokkays
    ASL
    TAX
    LDY.W .kerrat-(!T_Juoksu*2),X
    JSR VS_Arvo
    STA.L VS_Kerrat
    RTS
  .kerrat:                              ; juoksu, hyppy, sarja, pallo, syöksy
    dw VS_T_JuoksuKerrat, VS_T_HyppyKerrat, VS_T_SarjaKerrat, .pallo, .syoksy
  .pallo:
    dw 1, 2
  .syoksy:
    dw !VS_SyoksyKerrat, !VS_SyoksyKerrat

VS_Loppu:                               ; hyökkäys on ohi
    JSR VS_Pysahdy
    LDA.L VS_Raivossa
    BEQ +
    JMP VS_ValitseHyokkays
+   LDA.W #!VS_Aineeton
    JSR VS_Ominaisuudet
    LDA.W #!T_Paluu
    JMP VS_Tilaan

; Seinästä seinään Samuksen yli tai ali. A = kerta väheni. Z = 1: hyökkäys loppui
VS_Kaanny:
    LDA.L VS_Suunta
    EOR.W #$0002
    STA.L VS_Suunta
    LDA.L VS_Kerrat
    DEC
    STA.L VS_Kerrat
    RTS

VS_Juoksu:
    LDY.W #VS_A_Juoksee
    JSR VS_Asento
    JSL Varjo_Animoi
    LDY.W #VS_T_Juoksu
    JSR VS_Arvo
    JSR VS_Eteenpain
    JSR VS_Liiku
    BCC +
    JSR VS_Kaanny
    BEQ VS_Loppu
+   LDY.W #VS_T_JuoksuAmpuu
; Ampuu eteen Y:n taulukon välein. C = 1 sillä ruudulla.
VS_AmmuValein:
    JSR VS_AjastinValmis
    BCC +
    JSR VS_AmmuEteen
    SEC
+   RTS

; Kasvattaa ajastinta ja palauttaa C = 1, kun Y:n taulukon väli täyttyy.
VS_AjastinValmis:
    JSR VS_Arvo
    STA.B DP_Temp12
    LDA.L VS_Ajastin
    INC
    STA.L VS_Ajastin
    CMP.B DP_Temp12
    BCC +
    LDA.W #$0000
    STA.L VS_Ajastin
    SEC
+   RTS

VS_Hyppy:
    LDA.L VS_Ilmassa
    BNE .ilmassa
    LDY.W #VS_A_Kyykky
    JSR VS_Asento
    JSR VS_KatsoSamukseen
    JSR VS_Pysahdy
    JSR VS_Liiku
    LDA.L VS_Ajastin
    BEQ .hyppaa
    DEC
    STA.L VS_Ajastin
    RTS
  .hyppaa:
    LDA.L VS_Kerrat
    BNE +
    JMP VS_Loppu
+   DEC
    STA.L VS_Kerrat
    LDA.W #-!VS_HyppyVoima
    STA.L VS_KVY
    LDA.W SamusXPosition                ; laskeutuu Samuksen kohdalle: ilmassa noin 70 ruutua
    SEC
    SBC.L VS_KX
    ASL #2
    BMI .vasemmalle
    CMP.W #!VS_HyppySivulle
    BCC .nopeus
    LDA.W #!VS_HyppySivulle
    BRA .nopeus
  .vasemmalle:
    CMP.W #-!VS_HyppySivulle
    BCS .nopeus
    LDA.W #-!VS_HyppySivulle
  .nopeus:
    STA.L VS_KVX
    LDA.W #$0001
    STA.L VS_Ilmassa
    LDA.W #$0000
    STA.L VS_Aika
    RTS
  .ilmassa:
    LDY.W #VS_A_Kierre
    JSR VS_Asento
    JSL Varjo_Animoi
    JSR VS_Liiku
    LDA.L VS_Ilmassa
    BNE +
    LDY.W #VS_T_HyppyTauko
    JSR VS_Arvo
    STA.L VS_Ajastin
    RTS
+   LDA.L VS_KVY                        ; laukaus kerran, kun hyppy kääntyy alas
    CMP.W #!VS_Painovoima
    BCS .paluu
    LDA.W SamusXPosition
    SEC
    SBC.L VS_KX
    CLC
    ADC.W #$0018
    CMP.W #$0030
    BCC .alas
    CMP.W #$8000
    LDA.W #$0003
    BCC .ammu
    LDA.W #$0006
    BRA .ammu
  .alas:
    LDA.W #$0004
  .ammu:
    JSL VS_Ammu
  .paluu:
    RTS

VS_Sarja:
    JSR VS_KatsoSamukseen
    LDY.W #VS_A_Seisoo
    LDA.L VS_Kerrat
    LSR
    BCC +
    LDY.W #VS_A_Kyykky
+   JSR VS_Asento
    JSL Varjo_Animoi
    JSR VS_Liiku
    LDY.W #VS_T_SarjaVali
    JSR VS_AmmuValein
    BCC .paluu
    LDA.L VS_Kerrat
    DEC
    STA.L VS_Kerrat
    BNE .paluu
    JMP VS_Loppu
  .paluu:
    RTS

VS_Pallo:
    LDY.W #VS_A_Pallo
    JSR VS_Asento
    JSL Varjo_Animoi
    LDY.W #VS_T_Pallo
    JSR VS_Arvo
    JSR VS_Eteenpain
    JSR VS_Liiku
    BCC +
    JSR VS_Kaanny
    BNE +
    JMP VS_Loppu
+   LDY.W #VS_T_PommiVali
    JSR VS_AjastinValmis
    BCC +
    JSL VS_LaskePommi
+   RTS

; Varjo nousee Samuksen korkeudelle, vilkkuu ja syöksyy huoneen läpi.
VS_Syoksy:
    LDA.L VS_Ajastin
    BNE .lentaa
    JSR VS_KatsoSamukseen
    LDY.W #VS_A_Syoksy
    JSR VS_Asento
    LDA.W #$0001
    STA.L VS_Valahdys
    LDA.L VS_Aika
    CMP.W #$0018
    BCS .valmis                         ; paikka lukittuu ennen syöksyä
    LDA.W SamusYPosition
    CMP.W #!VS_Lattia-19
    BCC +
    LDA.W #!VS_Lattia-19
+   SEC
    SBC.L VS_KY
    BEQ .paluu
    BMI .ylos
    CMP.W #$0004
    BCC .siirra
    LDA.W #$0004
    BRA .siirra
  .ylos:
    CMP.W #-$0004
    BCS .siirra
    LDA.W #-$0004
  .siirra:
    CLC
    ADC.L VS_KY
    STA.L VS_KY
  .paluu:
    RTS
  .valmis:
    CMP.W #$0024
    BCC .paluu
    LDA.W #$0000
    STA.L VS_Valahdys
    INC
    STA.L VS_Ajastin
    LDA.W #!VS_SyoksyNopeus
    JSR VS_Eteenpain
    LDA.W #$000F
    JSL QueueSound_Lib3_Max6
    RTS
  .lentaa:
    JSL Varjo_Animoi
    LDX.W #$0000
    JSL VS_Siirra
    JSR VS_Liiku_seinat
    BCC .paluu
    LDA.W #$0010
    STA.W EarthquakeTimer
    JSR VS_Kaanny
    BNE +
    LDA.W #$0001
    STA.L VS_Ilmassa
    JMP VS_Loppu
+   JSR VS_Pysahdy
    LDA.W #!T_Syoksy
    JMP VS_Tilaan

; Varjo siirtyy näkyvästi peilipaikkaan ilman katoamista tai teleporttausta. Jos Samus jää huoneen keskelle, jossa peilikuva
; osuisi häneen, varjo siirtyy kauemmalle sivulle ja hyökkää sieltä.
; DP_Temp12 = kohde X, DP_Temp14 = kohde Y, DP_Temp16 = 1 jos Samus on keskellä, DP_Temp18 = liikkui vaakasuunnassa.
VS_Paluu:
    LDA.W #$0001
    STA.L Varjo_Nakyy
    STZ.B DP_Temp16
    STZ.B DP_Temp18
    LDA.W SamusXPosition
    SEC
    SBC.W #$0080-32
    CMP.W #$0040
    BCC .keskella
    LDA.W #$0000
    STA.L VS_Ajastin
    LDA.W #$0100
    SEC
    SBC.W SamusXPosition
    STA.B DP_Temp12
    LDA.W SamusYPosition
    STA.B DP_Temp14
    BRA .siirry
  .keskella:
    INC.B DP_Temp16
    LDA.L VS_Ajastin
    INC
    STA.L VS_Ajastin
    LDA.W SamusXPosition
    CMP.W #$0080
    LDA.W #$0040
    BCS +
    LDA.W #$00C0
+   STA.B DP_Temp12
    LDA.W #!VS_Lattia-21
    STA.B DP_Temp14
  .siirry:
    LDA.B DP_Temp12
    SEC
    SBC.L VS_KX
    BEQ .y
    BMI .vasemmalle
    STZ.B DP_Temp1A
    CMP.W #!VS_PaluuNopeus+1
    BCC .aseta_x
    LDA.W #!VS_PaluuNopeus
    BRA .aseta_x
  .vasemmalle:
    CMP.W #-!VS_PaluuNopeus
    BCS +
    LDA.W #-!VS_PaluuNopeus
+   LDY.W #$0002
    STY.B DP_Temp1A
  .aseta_x:
    CLC
    ADC.L VS_KX
    STA.L VS_KX
    LDA.B DP_Temp1A
    STA.L VS_Suunta
    INC.B DP_Temp18
  .y:
    LDA.B DP_Temp14
    SEC
    SBC.L VS_KY
    BEQ .tarkista
    BMI .ylos
    CMP.W #!VS_PaluuNopeus+1
    BCC .aseta_y
    LDA.W #!VS_PaluuNopeus
    BRA .aseta_y
  .ylos:
    CMP.W #-!VS_PaluuNopeus
    BCS .aseta_y
    LDA.W #-!VS_PaluuNopeus
  .aseta_y:
    CLC
    ADC.L VS_KY
    STA.L VS_KY
  .tarkista:
    LDA.L VS_KX
    CMP.B DP_Temp12
    BNE .liikkeessa
    LDA.L VS_KY
    CMP.B DP_Temp14
    BNE .liikkeessa
    LDA.B DP_Temp16
    BEQ .peiliin
    LDA.L VS_Ajastin
    CMP.W #!VS_PaluuKeskella
    BCC .liikkeessa
  .hyokkaa:
    LDA.W #!VS_Liikkuu
    JSR VS_Ominaisuudet
    JMP VS_ValitseHyokkays
  .peiliin:
    JMP VS_AloitaPeili
  .liikkeessa:
    LDA.L VS_Aika
    CMP.W #!VS_PaluuEnintaan
    BCC .asento
    LDA.L VS_KX
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #$0018
    BCS .hyokkaa
  .asento:
    LDA.L VS_KY
    CMP.W #!VS_Lattia-24
    BCC .kierre
    LDA.B DP_Temp18
    BNE .juoksu
    JSR VS_KatsoSamukseen
    LDY.W #VS_A_Seisoo
    BRA .animoi
  .juoksu:
    LDY.W #VS_A_Juoksee
    BRA .animoi
  .kierre:
    LDY.W #VS_A_Kierre
  .animoi:
    JSR VS_Asento
    JSL Varjo_Animoi
    RTS

VS_AloitaRaivo:
    LDA.W #$0001
    STA.L VS_Raivossa
    STA.L VS_Ilmassa
    STA.L Varjo_Nakyy
    DEC
    STA.L Varjo_Peili
    STA.L VS_Valahdys
    JSL VS_TyhjennaLaukaukset
    JSR VS_Pysahdy
    JSR VS_KatsoSamukseen
    LDA.W #!VS_Aineeton
    JSR VS_Ominaisuudet
    LDA.W #!VS_RaivoPimeys
    LDY.W #!VS_Kappale
    JSL V2_AloitaRaivo
    LDA.W #!T_Raivoon
    JMP VS_Tilaan

VS_Raivoon:
    JSR VS_KatsoSamukseen
    LDY.W #VS_A_Seisoo
    JSR VS_Asento
    JSL Varjo_Animoi
    JSR VS_Liiku
    LDA.L VS_Aika
    CMP.W #!VS_RaivoPimeys
    BCC +
    LDA.W #!VS_Liikkuu
    JSR VS_Ominaisuudet
    JMP VS_ValitseHyokkays
+   RTS

VS_AloitaKuolema:
    JSL VS_TyhjennaLaukaukset
    JSR VS_Pysahdy
    LDA.W #$0000
    STA.L Varjo_Peili
    STA.L VS_Valahdys
    INC
    STA.L Varjo_Nakyy
    STA.L VS_Ilmassa
    LDA.W #!VS_Aineeton
    JSR VS_Ominaisuudet
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    LDA.W #!T_Kuolema
    JMP VS_Tilaan

VS_Kuolema:
    LDY.W #VS_A_Kolhu
    JSR VS_Asento
    JSR VS_Liiku
    LDA.L VS_Aika
    CMP.W #!VS_Kuolinaika/2             ; loppua kohti varjo katoaa vilkkuen
    BCC +
    LSR
    AND.W #$0001
    STA.L Varjo_Nakyy
+   LDA.L VS_Aika
    AND.W #$0007
    BNE .ei
    LDA.W RandomNumberSeed
    AND.W #$001F
    SEC
    SBC.W #$0010
    CLC
    ADC.L VS_KX
    STA.B DP_Temp12
    LDA.W RandomNumberSeed+1
    AND.W #$001F
    SEC
    SBC.W #$0010
    CLC
    ADC.L VS_KY
    STA.B DP_Temp14
    LDA.W #$0003
    STA.B DP_Temp16
    STZ.B DP_Temp18
    JSL Create_Sprite_Object
    LDA.W #$0024
    JSL QueueSound_Lib2_Max6
  .ei:
    LDA.L VS_Aika
    CMP.W #!VS_Kuolinaika
    BCC VS_Valmis
; Voitto: varat täyteen ennen Mother Brainia, valo palaa ja ovi aukeaa (harmaa ovi odottaa alueen pomon voittolippua).
    LDA.W #$0000
    STA.L Varjo_Nakyy
    INC
    STA.L VS_Voitettu
    LDA.L SRAMMirror_Boss
    ORA.W #$0001
    STA.L SRAMMirror_Boss
    LDA.W MaxEnergy
    STA.W Energy
    LDA.W MaxReserveEnergy
    STA.W ReserveEnergy
    LDA.W MaxMissiles
    STA.W Missiles
    LDA.W MaxSuperMissiles
    STA.W SuperMissiles
    LDA.W MaxPowerBombs
    STA.W PowerBombs
    JSL Puku_Voitettu
    JSL V2_PomoKuoli
    LDA.W #$0003
    JSL QueueMusicDataOrTrack_8FrameDelay
    LDA.W #!T_Valmis
    JMP VS_Tilaan

VS_Valmis:
    RTS

print "Varjo-Samus loppuu: ",pc
warnpc !ROM_Varjo_A3_Loppu+1
