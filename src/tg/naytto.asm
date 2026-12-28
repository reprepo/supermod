; HUDin napit, tekstit, kello ja ajoituspalkki.
;
; Tekstit ovat BG3-kerroksella huoneen päällä. TG_Rivit on niiden kopio RAMissa, ja sieltä lähtee joka ruudulla näytölle enintään
; kaksi muuttunutta riviä ja yksi vuorossa oleva. Vuoro palauttaa rivit myös tauon jälkeen.

!TG_Riveja     = 22             ; BG3-rivit 5-26
!TG_EkaRivi    = 5
!TG_Tyhja      = $2C0E          ; läpinäkyvä
!TG_Tausta     = $2C0F          ; musta
!TG_Valkoinen  = $3800          ; paletti 6, väri asetetaan itse
!TG_Oranssi    = $3C00          ; paletti 7
!TGL_Palkki    = $2466          ; kaksi ruutua ajoituspalkissa (laatat.asm)
!TGL_Ikkuna    = $3066
!TGL_MerkkiIkkunassa = $2067    ; vasen puolisko, peilattuna oikea. Paletti 0, värit asetetaan itse
!TGL_MerkkiMuualla = $2068
!TGL_Huuto     = $69
!TGL_Ylos      = $60
!TGL_Oikea     = $61
; Rivit (TG_Rivit) ja paneelit: ruudun rivi - !TG_EkaRivi
!TGR_Kello     = 0
!TGR_Paneeli   = 1
!TGR_PaneelinRiveja = 9
!TGR_Malli     = 19             ; DEMO oikeassa reunassa palkin yläpuolella: Samus lähtee aina vasemmalta
!TGR_Palkki    = 20
!TG_PalkinSarake = 8
!TG_PalkinLaattoja = 16
!TG_PalkinKesto = 120           ; ruutuja, jotka palkki tai palaute näkyy
; Merkit tekstien sisällä: näppäin pelaajan omien asetusten mukaan, suunnat ja rivinvaihto
!N_Ammu    = $01
!N_Hyppy   = $02
!N_Juoksu  = $03
!N_Peru    = $04
!N_Valitse = $05
!N_TahtaaAlas = $06
!N_TahtaaYlos = $07
!N_Vasen   = $08
!N_Oikea   = $09
!N_Rivi    = $0A
!N_Ylos    = $0B
!N_Alas    = $0C

function TG_Paikka(rivi, sarake) = ((rivi-!TG_EkaRivi)*$40)+(sarake*2)          ; ruudun rivi ja sarake -> siirto TG_Riveissä

incsrc "laatat.asm"

org TG_MallinLoppu

TG_AlustaNaytto:
    PHB
    PHK
    PLB
    LDX.W #(!TG_Riveja*$40)-2
    LDA.W #!TG_Tyhja
-   STA.L TG_Rivit,X
    DEX
    DEX
    BPL -
    LDX.W #(!TG_Riveja*2)-2
    LDA.W #$0001
-   STA.L TG_Likaiset,X
    DEX
    DEX
    BPL -
    LDA.L TG_Paluulla
    BEQ +
    LDA.W #$0002                                ; maaliovi voi olla ylhäällä, jolloin ohje peittäisi Samuksen
    STA.L TG_OhjeNakyy
    JSR TG_NaytaTulo
    BRA .kello
+   JSR TG_NaytaOhje
  .kello:
    JSR TG_PiirraKelloRivi
    PLB
    RTL

; Maaliovelta tultaessa alareunassa lukee hetken, mille tasolle tultiin: tasomerkit ovat huoneen alussa.
TG_NaytaTulo:
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDA.W #TG_Tekstit_tulo
    LDX.W #(!TGR_Palkki*$40)+(2*2)
    JSR TG_OmaTeksti
    JSR TG_TasonNumero
    JSR TG_TasonNimi
    LDX.W #(!TGR_Palkki*$40)+(10*2)
    JSR TG_OmaTeksti
    LDA.W #!TG_PalkinKesto
    STA.L TG_PalkkiAika
    RTS

TG_OhjeEsiin:
    PHB
    PHK
    PLB
    JSR TG_NaytaOhje
    PLB
    RTL

; Tason ohje, kunnes lähtöviiva ylittyy. Mallisuorituksen aikana vain sana DEMO. DB = $B8.
TG_NaytaOhje:
    LDA.L TG_Malli
    BEQ .ohje
    LDX.W #(!TGR_Malli*$40)+(25*2)
    LDY.W #6
    JSR TG_PiirraTausta
    LDX.W #(!TGR_Malli*$40)+(26*2)
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDA.W #TG_Tekstit_malli
    JMP TG_OmaTeksti
  .ohje:
    LDA.W #$0001
    STA.L TG_OhjeNakyy
    LDA.W #(2*2)
    LDX.W #28
    JSR TG_PiirraPaneeli
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    JSR TG_TasonNumero                          ; tekniikan nimi ja taso
    PHX
    PHA
    TXA
    ASL
    TAX
    LDA.W TG_Nimet,X
    LDX.W #TG_Paikka(7,3)
    JSR TG_OmaTeksti
    PLA
    PLX
    JSR TG_TasonNimi
    LDX.W #TG_Paikka(8,3)                       ; omalla rivillään: pisin nimi on 18 merkkiä
    JSR TG_OmaTeksti
    LDA.W #!TG_Valkoinen
    STA.L TG_Vari
    LDA.W #TG_Tekstit_tauko                     ; paneelin alin rivi, joten se ei peitä huoneesta mitään
    LDX.W #TG_Paikka(14,3)
    JSR TG_OmaTeksti
    JSR TG_OnkoOsa                              ; lopputason osan taulukossa on vain yksi ohje
    LDA.W #$0000
    BCS +
    JSR TG_TasonNumero
+   ASL
    CLC
    ADC.W #!TGK_Ohjeet
    TAY
    JSR TG_TekniikkaDP
    LDA.B [DP_Temp12],Y
    BEQ +
    STA.B DP_Temp12
    LDX.W #TG_Paikka(10,3)
    JSR TG_PiirraTeksti
+   JSR TG_NaytaHaamu
    LDA.L TG_LoppuOsa
    BEQ +
    LDX.W #TG_Paikka(8,17)
    LDA.W #TG_Tekstit_osa
    JMP TG_OmaTeksti
+   LDA.L SK_Kaynnissa
    BEQ +
    LDX.W #TG_Paikka(8,17)
    JMP SK_HuoneTeksti
+   JSR TG_HuoneenEnnatys
    BEQ .paluu
    LDX.W #TG_Paikka(8,17)
    LDA.W #TG_Tekstit_paras
    JSR TG_OmaTeksti
    JSR TG_HuoneenEnnatys
    PHA
    JSR TG_OnkoVapaa
    BEQ +
    PLA
    LDX.W #TG_Paikka(8,22)
    JMP TG_PiirraAika
+   PLA
    LDX.W #TG_Paikka(8,22)
    JMP TG_PiirraLuku
  .paluu:
    RTS

; Ohjeen ja tason nimen väliin: mikä haamu juoksee vieressä.
TG_NaytaHaamu:
    LDA.L TG_Haamu
    BEQ .paluu
    DEC
    BNE +
    JSR TG_OnkoVapaa                            ; omaa haamua ei tule vapaalta tasolta eikä lopputasosta
    BEQ .eiTaalla
    JSR TG_TasonNumero
    TXA
    JSR TG_OnkoLoppu
    BCS .eiTaalla
+   LDA.L Haamu_Piirtyy
    BEQ .eiTaalla
    JSL Haamu_Onko
    LDY.W #TG_Tekstit_haamuPuuttuu
    BCC .teksti
    LDY.W #TG_Tekstit_omaHaamu
    LDA.L TG_Haamu
    DEC
    BEQ .teksti
    LDY.W #TG_Tekstit_malliHaamu
    BRA .teksti
  .eiTaalla:
    LDY.W #TG_Tekstit_eiHaamua
  .teksti:
    LDX.W #TG_Paikka(9,3)
    TYA
    JMP TG_OmaTeksti
  .paluu:
    RTS

; Musta tausta yhdelle riville. X = kohta TG_Riveissä, Y = leveys laattoina.
TG_PiirraTausta:
    LDA.W #!TG_Tausta
-   STA.L TG_Rivit,X
    INX
    INX
    DEY
    BNE -
    RTS

; Musta paneeli riveille 6-14. A = ensimmäinen sarake * 2, X = leveys laattoina.
TG_PiirraPaneeli:
    STA.B DP_Temp12
    STX.B DP_Temp14
    JSR TG_TyhjennaPaneeli
    LDA.W #!TGR_PaneelinRiveja
    STA.B DP_Temp16
    LDX.B DP_Temp12
  .rivi:
    TXA
    CLC
    ADC.W #!TGR_Paneeli*$40
    TAX
    LDY.B DP_Temp14
    JSR TG_PiirraTausta
    LDA.B DP_Temp12
    CLC
    ADC.W #$0040
    STA.B DP_Temp12
    TAX
    DEC.B DP_Temp16
    BNE .rivi
    RTS

TG_TyhjennaPaneeli:
    LDX.W #!TGR_Paneeli
-   JSR TG_TyhjennaRivi
    INX
    CPX.W #!TGR_Paneeli+!TGR_PaneelinRiveja
    BNE -
    RTS

TG_YritysAlkoi:
    PHB
    PHK
    PLB
    LDA.W #$0000
    STA.L TG_OhjeNakyy
    JSR TG_TyhjennaPaneeli
    LDX.W #!TGR_Palkki
    JSR TG_TyhjennaRivi
    PLB
    RTL

TG_MaaliNaytto:
    PHB
    PHK
    PLB
    JSR TG_PiirraKelloRivi
    LDA.L TG_Malli
    BEQ +
    JMP .paluu
+   LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    LDA.W #(8*2)
    LDX.W #15
    JSR TG_PiirraPaneeli
    LDA.L TG_EiEnnatysta
    BNE +                                       ; syylle tarvitaan yksi rivi lisää
    LDX.W #14-!TG_EkaRivi                       ; tulos on riveillä 7-13
    JSR TG_TyhjennaRivi
+   LDX.W #6-!TG_EkaRivi
    JSR TG_TyhjennaRivi
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDA.W #TG_Tekstit_maali
    LDX.W #TG_Paikka(8,13)
    JSR TG_OmaTeksti
    LDA.L TG_Maalissa
    CMP.W #$0002
    BNE +
    LDA.W #TG_Tekstit_ennatys
    LDX.W #TG_Paikka(12,11)
    JSR TG_OmaTeksti
+   LDA.W #!TG_Valkoinen
    STA.L TG_Vari
    LDA.W #TG_Tekstit_aika
    LDX.W #TG_Paikka(10,9)
    JSR TG_OmaTeksti
    LDA.L TG_Aika
    LDX.W #TG_Paikka(10,15)
    JSR TG_PiirraAika
    LDA.L SK_Kaynnissa
    BEQ +
    JSR SK_MaaliTeksti
    BRA .paluu
+   LDA.L TG_Maalissa
    CMP.W #$0002
    BEQ .paluu
    LDA.L TG_EiEnnatysta
    BEQ .paras
    LDA.W #TG_Tekstit_eiEnnatysta               ; ja syy sen alle
    LDX.W #TG_Paikka(12,11)
    JSR TG_OmaTeksti
    LDA.L TG_Hidastus
    BEQ .osa
    LDA.W #TG_Tekstit_hidastus
    LDX.W #TG_Paikka(13,10)
    JSR TG_OmaTeksti
    BRA .paluu
  .osa:
    LDA.L TG_LoppuOsa
    BEQ .omat
    LDA.W #TG_Tekstit_osa
    LDX.W #TG_Paikka(13,12)
    JSR TG_OmaTeksti
    BRA .paluu
  .omat:
    LDA.W #TG_Tekstit_omat
    LDX.W #TG_Paikka(13,10)
    JSR TG_OmaTeksti
    BRA .paluu
  .paras:
    LDA.W #TG_Tekstit_paras
    LDX.W #TG_Paikka(12,9)
    JSR TG_OmaTeksti
    JSR TG_HuoneenEnnatys
    LDX.W #TG_Paikka(12,15)
    JSR TG_PiirraAika
  .paluu:
    PLB
    RTL

; Joka ruudulla pelin aikana.
TG_Naytto:
    PHB
    PHK
    PLB
    LDA.L SK_Kaynnissa
    BNE +
    JSR TG_OnkoVapaa
    BEQ .kello                                  ; putki voi muuttua milloin vain
+   JSR TG_KelloKay
    BEQ +
  .kello:
    JSR TG_PiirraKelloRivi
+   JSR SK_PaneeliPois
    LDA.L TG_PalkkiAika
    BEQ +
    DEC
    STA.L TG_PalkkiAika
    BNE +
    LDX.W #!TGR_Palkki
    JSR TG_TyhjennaRivi
+   SEP #$20                                    ; BG3 näyttää HUDin kartan alaosaa, kuten boss rushin tuloksissa
    LDA.B #$5A
    STA.B DP_GameplayBG1TilemapAddrSize
    LDA.B #$04
    TSB.B DP_MainScreenLayers
    REP #$20
    STZ.B DP_BG3XScroll
    STZ.B DP_BG3YScroll
    LDA.W #$0000
    STA.L BG3XPosition
    STA.L BG3YPosition
    LDA.W #$7FFF
    STA.L Palettes_BG3P6FXPrimary
    STA.L Palettes_BG3P0AcidHighlight           ; ajoituspalkin merkki. Huoneissa ei ole pelin omaa happoa
    LDA.W #$1EA9
    STA.L Palettes_BG3P0AcidBubbles
    LDA.W #$356A
    STA.L Palettes_BG3P0AcidBackground
    JSR TG_LahetaRivit
    PLB
    RTL

; --- Rivien lähetys ---------------------------------------------------------

TG_LahetaRivit:
    LDX.W #$0000
    LDY.W #$0002                                ; enintään kaksi muuttunutta
  .etsi:
    LDA.L TG_Likaiset,X
    BEQ +
    LDA.W #$0000
    STA.L TG_Likaiset,X
    PHX
    PHY
    TXA
    LSR
    JSR .laheta
    PLY
    PLX
    DEY
    BEQ .kierto
+   INX
    INX
    CPX.W #!TG_Riveja*2
    BNE .etsi
  .kierto:
    LDA.L TG_Kierto
    INC
    CMP.W #!TG_Riveja
    BCC +
    LDA.W #$0000
+   STA.L TG_Kierto
  .laheta:                                      ; A = rivi 0-21
    ASL #5
    PHA
    ASL
    ADC.W #TG_Rivit
    TAX
    LDA.W #TG_Rivit>>16
    STA.B DP_Temp14
    PLA
    CLC
    ADC.W #$5800+(!TG_EkaRivi*$20)
    LDY.W #$0040
    JMP BR_JonotaRivi

; X = rivi. A, X ja Y säilyvät.
TG_TyhjennaRivi:
    PHA
    PHX
    PHY
    TXA
    JSR TG_RivinKohta
    LDY.W #$0020
    LDA.W #!TG_Tyhja
-   STA.L TG_Rivit,X
    INX
    INX
    DEY
    BNE -
    PLY
    PLX
    PLA
    RTS

; A = rivi. Merkitsee rivin lähetettäväksi ja palauttaa X = sen siirto TG_Riveissä.
TG_RivinKohta:
    ASL
    TAX
    PHA
    LDA.W #$0001
    STA.L TG_Likaiset,X
    PLA
    ASL #5
    TAX
    RTS

; --- Tekstit ----------------------------------------------------------------

; A = teksti pankissa $B8, X = siirto TG_Riveissä.
TG_OmaTeksti:
    STA.B DP_Temp12
    PHK
    PHK
    PLA
    STA.B DP_Temp14

; Piirtää tekstin, väri TG_Vari. DP_Temp12-14 = teksti, X = siirto TG_Riveissä. Rivinvaihto jatkaa samasta sarakkeesta seuraavalta
; riviltä, ja nolla lopettaa.
TG_PiirraTeksti:
    LDY.W #$0000
  .rivi:
    STX.B DP_Temp16
    TXA
    LSR #6
    PHX
    JSR TG_RivinKohta
    PLX
  .merkki:
    LDA.B [DP_Temp12],Y
    AND.W #$00FF
    BEQ .paluu
    INY
    CMP.W #!N_Rivi
    BEQ .rivinvaihto
    CMP.W #!N_Vasen
    BCC .nappi
    CMP.W #$0020
    BCC .suunta
    PHX
    TAX
    CMP.W #':'+1                                ; numeroilla ja kaksoispisteellä on oma väritys
    BCS +
    CMP.W #'0'
    BCC +
    LDA.L TG_Merkit-$20,X
    PLX
    AND.W #$00FF
    ORA.W #$2C00
    BRA .kirjoita
+   LDA.L TG_Merkit-$20,X
    PLX
    AND.W #$00FF
    ORA.L TG_Vari
  .kirjoita:
    STA.L TG_Rivit,X
    INX
    INX
    BRA .merkki
  .rivinvaihto:
    LDA.B DP_Temp16
    CLC
    ADC.W #$0040
    TAX
    BRA .rivi
  .suunta:
    PHX
    ASL
    TAX
    LDA.L TG_SuuntaLaatat-(!N_Vasen*2),X
    PLX
    BRA .kirjoita
  .nappi:
    PHX
    ASL
    TAX
    LDA.W ShotBinding-2,X
    LDX.W #TG_NappiLaatatLoppu-TG_NappiLaatat-4
-   CMP.L TG_NappiLaatat,X
    BEQ +
    DEX
    DEX
    DEX
    DEX
    BPL -
    LDX.W #$0000
+   LDA.L TG_NappiLaatat+2,X
    PLX
    BRA .kirjoita
  .paluu:
    RTS

TG_SuuntaLaatat:                                ; !N_Vasen - !N_Alas, painettu nappi
    dw !TG_Oranssi|$4000|!TGL_Oikea, !TG_Oranssi|!TGL_Oikea, 0, !TG_Oranssi|!TGL_Ylos, !TG_Oranssi|$8000|!TGL_Ylos
TG_NappiLaatat:                                 ; ohjaimen bitti ja painettu nappi
    dw $0080,!TG_Oranssi|$58, $8000,!TG_Oranssi|$59, $0040,!TG_Oranssi|$5A, $4000,!TG_Oranssi|$5B
    dw $0020,!TG_Oranssi|$5C, $0010,!TG_Oranssi|$5D, $2000,!TG_Oranssi|$64
TG_NappiLaatatLoppu:

; ASCII $20-$5F BG3-laattoina. Tuntematon merkki on tyhjä.
TG_Merkit:
    db $0F,!TGL_Huuto,$0F,$0F,$0F,$0F,$0F,$FC, $0F,$0F,$0F,$0F,$FB,$CF,$FA,$72        ;  !"#$%&'()*+,-./
    db $09,$00,$01,$02,$03,$04,$05,$06, $07,$08,$70,$0F,$0F,$0F,$0F,$FE        ; 0-9 :;<=>?
    db $0F,$E0,$E1,$E2,$E3,$E4,$E5,$E6, $E7,$E8,$E9,$EA,$EB,$EC,$ED,$EE        ; @A-O
    db $EF,$F0,$F1,$F2,$F3,$F4,$F5,$F6, $F7,$F8,$F9,$0F,$0F,$0F,$0F,$0F        ; P-Z

TG_Tekstit:
  .malli:    db "DEMO",0
  .tauko:    db "PAUSE TO LEAVE OR SEE DEMO",0
  .tulo:     db "BACK TO",0
  .maali:    db "CLEAR",0
  .ennatys:  db "NEW BEST!",0
  .eiEnnatysta: db "NO RECORD",0
  .hidastus: db "SLOW MOTION",0
  .omat:     db "CUSTOM ITEMS",0
  .osa:      db "PRACTICE",0
  .aika:     db "TIME",0
  .putki:    db "IN A ROW",0
  .paras:    db "BEST",0
  .haamuPuuttuu: db "GHOST NONE YET",0
  .eiHaamua: db "NO GHOST IN THIS ROOM",0
  .omaHaamu: db "GHOST BEST",0
  .malliHaamu: db "GHOST DEMO",0
  .early:    db "EARLY",0
  .good:     db "GOOD",0
  .late:     db "LATE",0

; --- Kello ja ennätys ---------------------------------------------------------

TG_PiirraKelloRivi:
    LDX.W #!TGR_Kello
    JSR TG_TyhjennaRivi
    LDA.W #!TG_Valkoinen
    STA.L TG_Vari
    LDA.L SK_Kaynnissa                          ; sekoituksessa kaikissa huoneissa näkyy yhteinen kello, ei vapaan tason putkea
    BNE +
    JSR TG_OnkoVapaa
    BEQ .putki
+   LDX.W #22*2
    LDY.W #9
    JSR TG_PiirraTausta
    LDX.W #23*2
    LDA.L TG_Aika
    JMP TG_PiirraAika
  .putki:
    LDX.W #2*2
    LDY.W #14
    JSR TG_PiirraTausta
    LDX.W #20*2
    LDY.W #10
    JSR TG_PiirraTausta
    LDA.W #TG_Tekstit_putki
    LDX.W #3*2
    JSR TG_OmaTeksti
    LDX.W #12*2
    LDA.L TG_Putki
    JSR TG_PiirraLuku
    LDA.W #TG_Tekstit_paras
    LDX.W #21*2
    JSR TG_OmaTeksti
    JSR TG_HuoneenEnnatys
    LDX.W #26*2
    JMP TG_PiirraLuku

; Palauttaa A = nykyisen huoneen ennätys.
TG_HuoneenEnnatys:
    LDA.L TG_Huone
    ASL
    TAX
    LDA.L TG_Ennatykset,X
    RTS

; A = ruutuja. Palauttaa Y = minuutit, $4214 = sekunnit ja $4216 = loput ruudut. X säilyy.
; Jakolasku kestää 16 sykliä: paluu vie niistä 9, joten lue tulos aikaisintaan 7 syklin päästä.
TG_JaaAika:
    LDY.W #$0000
-   CMP.W #60*60
    BCC +
    SBC.W #60*60
    INY
    BRA -
+   STA.W $4204
    SEP #$20
    LDA.B #60
    STA.W $4206
    REP #$20
    RTS

; A = ruutuja, X = kohta TG_Riveissä: 0:12.34. DB = $B8.
TG_PiirraAika:
    STX.B DP_Temp1C
    JSR TG_JaaAika
    TYA
    JSR BR_Numerot
    LDA.W $4216
    PHA
    LDA.W $4214
    PHA
    TYA
    JSR .laatta
    LDA.W #$2C00|!Laatta_Kaksoispiste
    JSR .laatta
    PLA
    JSR .pari
    LDA.W #$2C00|!Laatta_Piste
    JSR .laatta
    PLX
    LDA.W BR_Sadasosat,X
    AND.W #$00FF
  .pari:
    JSR BR_Numerot
    JSR .laatta
    TYA
  .laatta:
    LDX.B DP_Temp1C
    STA.L TG_Rivit,X
    INX
    INX
    STX.B DP_Temp1C
    RTS

; A = 0-999, X = kohta. Kolme laattaa, ei etunollia.
TG_PiirraLuku:
    STX.B DP_Temp1C
    CMP.W #1000
    BCC +
    LDA.W #999
+   LDX.W #$0000
-   CMP.W #100
    BCC +
    SBC.W #100
    INX
    BRA -
+   STX.B DP_Temp1A
    JSR BR_Numerot
    LDX.B DP_Temp1A
    BNE .sadat
    CMP.W BR_Numerot_laatat
    BNE +
    LDA.W #!TG_Tausta
+   PHA
    LDA.W #!TG_Tausta
    BRA .kirjoita
  .sadat:
    PHA
    TXA
    ASL
    TAX
    LDA.W BR_Numerot_laatat,X
  .kirjoita:
    JSR TG_PiirraAika_laatta
    PLA
    JSR TG_PiirraAika_laatta
    TYA
    JMP TG_PiirraAika_laatta

; === Palaute: tekniikan rutiini kutsuu näitä =================================

; Onnistuminen, jolla on ajoitus. A = monesko ruutu ikkunassa (0 = ensimmäinen), X = ikkunan leveys. Kasvattaa putkea.
; Ikkunan ulkopuolelle menevä arvo rajataan reunaan: onnistunut suoritus ei näytä hudilta.
TG_Onnistui:
    PHB
    PHK
    PLB
    CMP.W #$0000
    BPL +
    LDA.W #$0000
    BRA ++
+   STX.B DP_Temp12
    CMP.B DP_Temp12
    BCC ++
    TXA
    DEC
++  JSR TG_AsetaPalkki
    LDA.W #$0001
    STA.L TG_PalkkiTulos
    JSR TG_PiirraPalkki
    JSR TG_PutkiKasvaa
    PLB
    RTL

; Oikea ajoitus, joka ei vielä ole suoritus: GOOD ja palkki kuten edellä, mutta putki ei kasva.
TG_Ajoitus:
    PHB
    PHK
    PLB
    JSR TG_AsetaPalkki
    LDA.W #$0001
    STA.L TG_PalkkiTulos
    JSR TG_PiirraPalkki
    PLB
    RTL

; Väärään aikaan painettu. A = ruutu ikkunan alusta: negatiivinen = liian aikaisin, vähintään leveys = liian myöhään. X = leveys.
TG_Ohi:
    PHB
    PHK
    PLB
    JSR TG_AsetaPalkki
    LDA.L TG_PalkkiArvo
    BMI .aikaisin
    LDA.W #$0002
    BRA +
  .aikaisin:
    LDA.W #$0000
+   STA.L TG_PalkkiTulos
    JSR TG_PiirraPalkki
    LDA.W #$0000
    STA.L TG_Putki
    PLB
    RTL

; Onnistuminen ilman ajoitusta.
TG_Suoritus:
    PHB
    PHK
    PLB
    JSR TG_PutkiKasvaa
    PLB
    RTL

; Virhe ilman ajoitusta.
TG_Virhe:
    LDA.W #$0000
    STA.L TG_Putki
    RTL

; Virhe ja sen syy tekstinä. A kuten rutiinissa TG_Palaute.
TG_VirheTeksti:
    PHA
    JSL TG_Virhe
    PLA

; Palauteteksti palkin paikalle, enintään 28 merkkiä. A = teksti kutsujan pankissa (DB).
TG_Palaute:
    STA.B DP_Temp12
    PHB
    PHB
    PLA
    STA.B DP_Temp14
    PHB
    PHK
    PLB
    LDX.W #!TGR_Palkki
    JSR TG_TyhjennaRivi
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDX.W #(!TGR_Palkki*$40)+(2*2)
    JSR TG_PiirraTeksti
    LDA.W #!TG_PalkinKesto
    STA.L TG_PalkkiAika
    PLB
    RTL

; Gate glitch: maaliovelta tultaessa portti on kiinni ja Samus napin puolella. Neuvo näkyy, kunnes portti aukeaa. C = 1: vihreä nappi.
; Täällä eikä tiedostossa gateglitch.asm, koska tekniikan 1024 tavua ovat täynnä.
TG_NeuvoPortti:
    LDY.W #.sininen
    BCC +
    LDY.W #.vihrea
+   LDA.L TG_Paluulla
    BEQ .paluu
    LDA.L TG_PalkkiAika                         ; ensin lukee, mille tasolle tultiin
    BNE .paluu
    LDA.L GG_Kiinni
    BEQ .paluu
    LDA.L GG_Raja
    BPL .paluu
    PHB
    PHK
    PLB
    TYA
    JSL TG_Palaute
    PLB
  .paluu:
    RTL
  .sininen: db "SHOOT THE BUTTON ABOVE",0
  .vihrea:  db "HIT THE BUTTON WITH A SUPER",0

TG_PutkiKasvaa:
    LDA.L TG_Putki
    CMP.W #999
    BCS +
    INC
    STA.L TG_Putki
+   JSR TG_OnkoVapaa
    BNE .paluu
    LDA.L SK_Kaynnissa
    BEQ +
    JMP SK_VapaaOnnistui
+   JSR TG_OnkoApuja
    BNE .paluu
    LDA.L TG_Putki
    JSL TG_TarkistaPutki
  .paluu:
    RTS

TG_AsetaPalkki:
    STA.L TG_PalkkiArvo
    TXA
    CMP.W #(!TG_PalkinLaattoja*2)-4
    BCC +
    LDA.W #(!TG_PalkinLaattoja*2)-4
+   STA.L TG_PalkkiLeveys
    RTS

; Sana ja palkki. Laatta on kaksi ruutua, joten ikkunan reunat pyöristyvät parillisiin.
TG_PiirraPalkki:
    LDX.W #!TGR_Palkki
    JSR TG_TyhjennaRivi
    LDX.W #(!TGR_Palkki*$40)+(1*2)
    LDY.W #24
    JSR TG_PiirraTausta
    LDA.W #!TG_Oranssi
    STA.L TG_Vari
    LDA.L TG_PalkkiTulos
    ASL
    TAX
    LDA.W .sanat,X
    LDX.W #(!TGR_Palkki*$40)+(2*2)
    JSR TG_OmaTeksti

    LDA.L TG_PalkkiLeveys                       ; ikkunan alku ja loppu laattoina
    INC
    LSR
    STA.B DP_Temp14
    LDA.W #!TG_PalkinLaattoja
    SEC
    SBC.B DP_Temp14
    LSR
    STA.B DP_Temp12
    CLC
    ADC.B DP_Temp14
    STA.B DP_Temp14
    LDX.W #(!TGR_Palkki*$40)+(!TG_PalkinSarake*2)
    LDY.W #$0000
  .laatta:
    LDA.W #!TGL_Palkki
    CPY.B DP_Temp12
    BCC +
    CPY.B DP_Temp14
    BCS +
    LDA.W #!TGL_Ikkuna
+   STA.L TG_Rivit,X
    INX
    INX
    INY
    CPY.W #!TG_PalkinLaattoja
    BNE .laatta

    LDA.B DP_Temp12                             ; merkki ruutuina palkin alusta, jää reunaan
    ASL
    CLC
    ADC.L TG_PalkkiArvo
    BPL +
    LDA.W #$0000
+   CMP.W #!TG_PalkinLaattoja*2
    BCC +
    LDA.W #(!TG_PalkinLaattoja*2)-1
+   LSR
    PHP
    LDY.W #!TGL_MerkkiMuualla
    CMP.B DP_Temp12
    BCC +
    CMP.B DP_Temp14
    BCS +
    LDY.W #!TGL_MerkkiIkkunassa
+   ASL
    TAX
    TYA
    PLP
    BCC +
    ORA.W #$4000                                ; pariton ruutu on laatan oikea puolisko
+   STA.L TG_Rivit+(!TGR_Palkki*$40)+(!TG_PalkinSarake*2),X
    LDA.W #!TG_PalkinKesto
    STA.L TG_PalkkiAika
    RTS
  .sanat:
    dw TG_Tekstit_early, TG_Tekstit_good, TG_Tekstit_late

; === HUD ====================================================================

!TG_HUD1 = HUDTilemap_Row1Minimap-HUDTilemap
!TG_HUD2 = HUDTilemap_Row2Minimap-HUDTilemap
!TG_HUD3 = HUDTilemap_Row3Minimap-HUDTilemap

TG_TyhjennaHUD:
    LDX.W #$000A
    LDA.W #!Laatta_Tyhja
-   STA.L HUDTilemap_Row1Minimap,X
    STA.L HUDTilemap_Row2Minimap,X
    STA.L HUDTilemap_Row3Minimap,X
    DEX
    DEX
    BPL -
    LDA.W #BR_HUD_Ylarivi>>16                   ; kartan yläreunan pisteviiva
    STA.B DP_Temp14
    LDX.W #BR_HUD_Ylarivi
    LDA.W #$581A
    LDY.W #12
    JMP BR_JonotaRivi

; Pelin aikana: pohjassa olevat napit pikkukartan paikalla.
TG_HUD:
    PHB
    PHK
    PLB
    JSR TG_TyhjennaHUD
    LDA.L TG_NaytaNapit
    BEQ .paluu
    LDY.W #.loppu-.napit-8
  .nappi:
    LDX.W .napit,Y
    LDA.L TG_Napit
    AND.W .napit+2,Y
    BEQ +
    LDA.W .napit+4,Y
    BRA ++
+   LDA.W .napit+6,Y
++  STA.L HUDTilemap,X
    TYA
    SEC
    SBC.W #8
    TAY
    BPL .nappi
  .paluu:
    PLB
    RTL
  .napit:                                       ; paikka, ohjaimen bitti, painettu ja ei painettu
    dw !TG_HUD1+0,$0020,$3C5C,$3474, !TG_HUD1+2,$0800,$3C60,$3462, !TG_HUD1+8,$0040,$3C5A,$346C, !TG_HUD1+10,$0010,$3C5D,$3475
    dw !TG_HUD2+0,$0200,$7C61,$7463, !TG_HUD2+4,$0100,$3C61,$3463, !TG_HUD2+6,$4000,$3C5B,$3473, !TG_HUD2+10,$0080,$3C58,$346A
    dw !TG_HUD3+2,$0400,$BC60,$B462, !TG_HUD3+4,$2000,$3C64,$3465, !TG_HUD3+8,$8000,$3C59,$346B
  .loppu:

; Tauolla: Select palaa listaan, ja X käynnistää mallisuorituksen.
TG_Tauko:
    PHB
    PHK
    PLB
    JSR TG_TyhjennaHUD
    JSR TG_PiirraPainikkeet
    STZ.W PauseMenu_ButtonPressedHighlightTimer ; ei kehystä START-painikkeelle, jota ei ole
    LDA.L TG_Malli
    BNE .paluu
    LDA.W GameState
    CMP.W #$000F                                ; ei enää, jos Start on jo sulkemassa taukoa
    BNE .paluu
    LDA.B DP_Controller1New
    BIT.W #$2000
    BNE .listaan
    BIT.W #$0040
    BEQ .paluu
    JSR TG_OnkoMalli
    BEQ .paluu
    LDA.W #$0001
    STA.L TG_MalliPyynto
    BRA .paluu
  .listaan:
    JSR Dev_NollaaObjektit
    LDA.W #$0002
    STA.W GameState
    LDA.W #!Dev_TilaHaivytys
    STA.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
  .paluu:
    PLB
    RTL

; Palauttaa Z = 0, kun huoneella on mallisuoritus.
TG_OnkoMalli:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Nauha,X
    ORA.L !TG_TiedotPankki+!TGT_Nauha+1,X
    RTS

; Pelin EXIT- ja START-painikkeiden tilalla kerrotaan kaikki kolme nappia. BR_LataaTauko piirtää ne ennen kuin kuva kirkastuu, ja
; tauolla ne piirretään joka ruudulla, koska peli vaihtaa painikkeidensa värin Startista.
!TGP_Rivi    = PauseMenuTilemap+(25*$40)+2      ; sarakkeet 1-30 riveillä 25 ja 26
!TGP_Tyhja   = $2801
!TGP_Nappi   = $2800                            ; valkoinen
!TGP_Teksti  = $2400                            ; kulta
!TGP_Leveys  = 10                               ; SELECT-kohta alkaa sarakkeesta 1 ja X-kohta sarakkeesta 21

TG_TaukoPainikkeet:
    LDA.L TG_Tila
    BEQ .paluu
    PHB
    PHK
    PLB
    JSR TG_PiirraPainikkeet
    PLB
  .paluu:
    RTL

TG_PiirraPainikkeet:
    LDX.W #(30*2)-2
    LDY.W #30-1
-   LDA.W .napit,X
    STA.L !TGP_Rivi,X
    LDA.W .tekstit,Y
    AND.W #$00FF
    CMP.W #' '
    BNE +
    LDA.W #!TGP_Tyhja
    BRA ++
+   CLC
    ADC.W #!TGP_Teksti+$30-'A'
++  STA.L !TGP_Rivi+$40,X
    DEX
    DEX
    DEY
    BPL -
    LDA.L TG_Malli                              ; malli käy itse tauolla: Select ja X eivät tee siinä omaa tehtäväänsä
    BEQ +
    LDX.W #0
    JSR .pois
    BRA .eiMallia
+   JSR TG_OnkoMalli
    BNE .paluu
  .eiMallia:
    LDX.W #20*2
  .pois:
    LDY.W #!TGP_Leveys
    LDA.W #!TGP_Tyhja
-   STA.L !TGP_Rivi,X
    STA.L !TGP_Rivi+$40,X
    INX
    INX
    DEY
    BNE -
  .paluu:
    RTS
  .napit:                                       ; pelin pienet sanat SELECT ja START ovat kolme laattaa
    dw !TGP_Nappi|$70,!TGP_Nappi|$71,!TGP_Nappi|$72
    dw !TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja
    dw !TGP_Nappi|$73,!TGP_Nappi|$74,!TGP_Nappi|$75,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja
    dw !TGP_Nappi|$47                           ; X
    dw !TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja,!TGP_Tyhja
  .tekstit:
    db "LEAVE ROOM  RESUME  WATCH DEMO"

TG_NaytonLoppu:
