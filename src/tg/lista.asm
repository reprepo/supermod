; Asetusvalikon rivi TRAINING GROUNDS ja lista, josta valitaan tekniikka ja taso.
; Listan avaaminen, häivytys ja sulkeminen ovat devmoden listan kanssa yhteisiä (devmode.asm): TG_Valikossa kertoo, kumpi on auki.

!TG_Sivulla    = 12             ; tekniikoita sivulla. TG_Sivuja (tyokalut/tg.py) = sivut, joilla on jotain
!TG_Kytkimia   = 3              ; hidastus, napit ja omat varusteet. Samassa järjestyksessä kuin TG_Hidastus ja sitä seuraavat muuttujat
!TG_RiviSivu   = 4              ; sivun numero, kun sivuja on monta
!TG_RiviEka    = 5              ; tekniikat rivistä 5 alaspäin, puolivälissä tyhjä rivi (TG_KohdanRivi)
!TG_RiviSelite = 19
!TG_RiviKytkin = 21
!TG_NimiX      = 3
!TG_TasoX      = 22             ; tasot sarakkeissa 22, 24, 26, 28 ja 30
!TG_ReunaX     = 31             ; oikealle tasatut tekstit päättyvät ennen tätä
!TG_VTyhja     = $000F
!TG_VPois      = $0400          ; paletti 1
!TG_VKulta     = $1400          ; paletti 5: otsikko, kun kaikki on suoritettu
!TG_Suoritettu = $0098          ; täysi energiatankki
!TG_Tekematta  = $0C99          ; tyhjä tankki, paletti 3
; Omat varusteet aluksi
!TG_KaikkiEsineet = $F32F
!TG_KaikkiSateet  = $100B       ; ei Spazeria: se ei toimi Plasman kanssa

org !ROM_TG_82_Alku

; Kutsu: BR_MuokkaaValikko, DB = $82.
TG_ValikonTeksti:
    LDX.W #.ala-.yla-2
-   LDA.W .yla,X
    STA.L GameOptionsTilemap_Options+(11*$40)+8,X
    LDA.W .ala,X
    STA.L GameOptionsTilemap_Options+(12*$40)+8,X
    DEX
    DEX
    BPL -
    RTS
  .yla:                         ; TRAINING GROUNDS. Merkit ovat kahden laatan korkuisia
    dw $002C,$000D,$000A,$0022,$0027,$0022,$0027,$000C,$000F,$000C,$000D,$0000,$002D,$0027,$000D,$002B
  .ala:
    dw $0011,$003A,$001A,$0011,$0037,$0011,$0037,$0030,$000F,$0030,$003A,$0010,$0010,$0037,$001D,$003B
!TG_OtsikonPituus = 16

TG_ValikostaListaan:
    JSL TG_AlustaLista
    LDA.W #$0001
    STA.L TG_Valikossa
    JMP Dev_AvaaLista

; Listan leveä kehys: sama kuva kuin DATA CLEAR MODE -ruudussa.
TG_Kehys:
    dw .alustus, RTS_828C10, .kuvat
  .alustus:
    LDA.W #$0080
    STA.W GameOptionsMenuObject_XPositions,Y
    JMP Common_Border_Setup
  .kuvat:
    dw $0090, TitleMenuSpritemaps_4A_BorderAround_DATA_CLEAR_MODE
    dw Instruction_GameOptionsMenu_GotoY, .kuvat

TG_OsoitinPaikka:                               ; X = objekti. Rivin vasemmalla puolella
    JSL TG_ListanOsoitin
    RTS
TG_82Loppu:
warnpc !ROM_TG_82_Loppu+1

org TG_EnnatystenLoppu

; Osoittimen paikka. X = objekti, DB on pelin.
TG_ListanOsoitin:
    LDA.L TG_Sivu
    BEQ +
    JMP TG_VarusteenPaikka
+   LDA.L TG_Kohta
    JSR TG_KohdanRivi
    ASL #3
    ADC.W #$0004
    STA.W GameOptionsMenuObject_YPositions,X
    LDA.W #$0010
    STA.W GameOptionsMenuObject_XPositions,X
    RTL

; A = kohta (tekniikka tai kytkin) -> A = sen rivi ja C = 0. X ja Y säilyvät.
TG_KohdanRivi:
    CMP.W #!TG_Tekniikoita
    BCC +
    ADC.W #!TG_RiviKytkin-!TG_Tekniikoita-1     ; C = 1
    CLC
    RTS
+
-   CMP.W #!TG_Sivulla
    BCC +
    SBC.W #!TG_Sivulla
    BRA -
+   CMP.W #!TG_Sivulla/2
    BCC +
    INC                                         ; tyhjä rivi puolivälissä
    CLC
+   ADC.W #!TG_RiviEka
    RTS

; DP_Temp1A = sivun ensimmäinen tekniikka ja DP_Temp1C = seuraavan sivun ensimmäinen. A muuttuu.
TG_SivunRajat:
    LDA.L TG_ListaSivu
    ASL
    ADC.L TG_ListaSivu
    ASL
    ASL
    STA.B DP_Temp1A
    ADC.W #!TG_Sivulla
    STA.B DP_Temp1C
    RTS

; Asetusvalikosta avattaessa: kytkimet oletuksiin ja ennätykset muistiin.
TG_AlustaLista:
    LDX.W #TG_Rivit-!TG_RAM_Alku-2
    LDA.W #$0000
-   STA.L !TG_RAM_Alku,X
    DEX
    DEX
    BPL -
    STA.L TG_Kohta
    STA.L TG_Taso
    INC
    STA.L TG_NaytaNapit
    LDA.W #!TG_KaikkiEsineet
    STA.L TG_OmatEsineet
    LDA.W #!TG_KaikkiSateet
    STA.L TG_OmatSateet
    JSL TG_LueEnnatykset
    RTL

; Kuva on pimeä.
TG_ListastaHuoneeseen:
    JSR TG_ValittuHuone
    LDX.W #$0000
    JML TG_AloitaListalta

; Palauttaa A = valittu huone 0-179.
TG_ValittuHuone:
    LDA.L TG_Kohta
    ASL
    ASL
    ADC.L TG_Kohta
    ADC.L TG_Taso
    RTS

!TG_Kartta = GameOptionsMenuTilemap
function TG_ListanPaikka(rivi, sarake) = (rivi*$40)+(sarake*2)  ; siirto kartassa

; Rivit 4-24 tyhjiksi ja otsikko. DB = $B8.
TG_PiirraOtsikko:
    LDX.W #(21*$40)-2
    LDA.W #!TG_VTyhja
-   STA.L !TG_Kartta+(4*$40),X
    DEX
    DEX
    BPL -
    LDA.W #$43BF                                ; kulta: kirkas ja tumma
    STA.L Palettes+(5*$20)+(13*2)
    LDA.W #$125B
    STA.L Palettes+(5*$20)+(14*2)
    STZ.B DP_Temp16
    LDX.W #(!TG_Huoneita*2)-2
-   LDA.L TG_Tasot,X
    BEQ +
    LDA.L TG_Ennatykset,X
    BEQ .kesken
+   DEX
    DEX
    BPL -
    LDA.W #!TG_VKulta
    STA.B DP_Temp16
  .kesken:
    LDX.W #(!TG_OtsikonPituus*2)-2
-   LDA.L TG_ValikonTeksti_yla,X
    ORA.B DP_Temp16
    STA.L !TG_Kartta+(1*$40)+(8*2),X
    LDA.L TG_ValikonTeksti_ala,X
    ORA.B DP_Temp16
    STA.L !TG_Kartta+(2*$40)+(8*2),X
    DEX
    DEX
    BPL -
    RTS

TG_PiirraLista:
    PHB
    PHK
    PLB
    LDA.L TG_Kohta                              ; tekniikan kohdalla sivu on aina se, jolla tekniikka on
    CMP.W #!TG_Tekniikoita
    BCS .sivu
    LDX.W #$0000
-   CMP.W #!TG_Sivulla
    BCC +
    SBC.W #!TG_Sivulla
    INX
    BRA -
+   TXA
    STA.L TG_ListaSivu
  .sivu:
    JSR TG_PiirraOtsikko
    JSR TG_PiirraSivu
    LDX.W #(!TG_Tasoja-1)*4                     ; tasojen numerot: 5 on laatta $65
    LDA.W #$0060+!TG_Tasoja
-   STA.L !TG_Kartta+(4*$40)+(!TG_TasoX*2),X
    DEC
    DEX
    DEX
    DEX
    DEX
    BPL -
    JSR TG_SivunRajat
    LDY.B DP_Temp1A
  .tekniikka:                                   ; vain valmiit tekniikat näkyvät
    JSR TG_OnkoTekniikkaa
    BEQ .ohi
    PHY
    TYA
    ASL
    TAX
    LDA.W TG_Nimet,X
    STA.B DP_Temp12
    TYA
    JSR TG_KohdanRivi
    ASL #6
    ADC.W #!TG_NimiX*2
    TAX
    STZ.B DP_Temp16
    JSR TG_ValikkoTeksti
    PLY
  .ohi:
    INY
    CPY.B DP_Temp1C
    BNE .tekniikka
    STZ.B DP_Temp16
    LDA.W #TG_Kytkinnimet_varusteet
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+2,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #TG_Kytkinnimet_hidastus
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #TG_Kytkinnimet_napit
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+1,!TG_NimiX)
    JSR TG_ValikkoTeksti
    JSR TG_PiirraValinta
    PLB
    RTL

; L PAGE 1 OF 3 R, kun sivuja on monta.
TG_PiirraSivu:
    LDA.W #TG_Sivuja
    CMP.W #$0002
    BCC .paluu
    STZ.B DP_Temp16
    LDA.W #TG_Tekstit_sivu
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviSivu,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.L TG_ListaSivu
    CLC
    ADC.W #$0061                                ; numero 1
    STA.L !TG_Kartta+TG_ListanPaikka(!TG_RiviSivu,!TG_NimiX+7)
    LDA.W #$0060+TG_Sivuja
    STA.L !TG_Kartta+TG_ListanPaikka(!TG_RiviSivu,!TG_NimiX+12)
  .paluu:
    RTS

; Y = tekniikka, säilyy. Palauttaa X = sen paikka taulukossa TG_Tekniikat, A = osoitteen alku ja Z = 0, kun se on olemassa.
TG_OnkoTekniikkaa:
    TYA
    STA.B DP_Temp12
    ASL
    ADC.B DP_Temp12
    TAX
    LDA.L TG_Tekniikat,X
    RTS

; DP_Temp12 = teksti (ASCII, pankki $B8), X = kohta kartassa, DP_Temp16 = paletti. DB = $B8.
TG_ValikkoTeksti:
    LDY.W #$0000
-   LDA.B (DP_Temp12),Y
    AND.W #$00FF
    BEQ .paluu
    PHY
    TAY
    LDA.W TG_ValikkoMerkit-$20,Y
    PLY
    AND.W #$00FF
    ORA.B DP_Temp16
    STA.L !TG_Kartta,X
    INX
    INX
    INY
    BRA -
  .paluu:
    RTS

; Tankit: täysi = taso on suoritettu, tyhjä = tekemättä. Taso, jota ei vielä ole, jää tyhjäksi.
TG_PiirraTasot:
    JSR TG_SivunRajat
    LDY.B DP_Temp1A                             ; tekniikka
    LDA.B DP_Temp1A
    ASL
    ASL
    ADC.B DP_Temp1A
    ASL
    STA.B DP_Temp14                             ; huone * 2
  .tekniikka:
    TYA
    JSR TG_KohdanRivi
    ASL #6
    ADC.W #(!TG_TasoX*2)-2
    STA.B DP_Temp16                             ; tason vasen puoli
    STZ.B DP_Temp18                             ; taso
  .taso:
    LDX.B DP_Temp16
    LDA.W #!TG_VTyhja
    STA.L !TG_Kartta,X                          ; edellisen kohdan sulut pois
    STA.L !TG_Kartta+4,X
    LDX.B DP_Temp14
    LDA.L TG_Tasot,X
    BEQ .seuraava
    LDA.L TG_Ennatykset,X
    BNE +
    LDA.W #!TG_Tekematta
    BRA ++
+   LDA.W #!TG_Suoritettu
++  LDX.B DP_Temp16
    STA.L !TG_Kartta+2,X
  .seuraava:
    INC.B DP_Temp14
    INC.B DP_Temp14
    LDA.B DP_Temp16
    CLC
    ADC.W #$0004
    STA.B DP_Temp16
    LDA.B DP_Temp18
    INC
    STA.B DP_Temp18
    CMP.W #!TG_Tasoja
    BNE .taso
    INY
    CPY.B DP_Temp1C
    BNE .tekniikka
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .paluu
    JSR TG_KohdanRivi                           ; sulut valitun tason ympärille
    ASL #5
    ADC.L TG_Taso
    ADC.L TG_Taso
    ADC.W #!TG_TasoX-1
    ASL
    TAX
    LDA.W #$008A
    STA.L !TG_Kartta,X
    LDA.W #$008B
    STA.L !TG_Kartta+4,X
  .paluu:
    RTS

; Kaikki, mikä muuttuu kohdistimen mukana: tasot, kytkinten arvot ja seliterivi.
TG_PiirraValinta:
    JSR TG_PiirraTasot
    LDA.L TG_Hidastus
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin,22)
    JSR .arvo
    LDA.L TG_NaytaNapit
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+1,22)
    JSR .arvo
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+2,22)
    JSR TG_PiirraVarustekytkin
    LDX.W #$003E
    LDA.W #!TG_VTyhja
-   STA.L !TG_Kartta+(!TG_RiviSelite*$40),X
    DEX
    DEX
    BPL -
    STZ.B DP_Temp16
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCC .taso
    SBC.W #!TG_Tekniikoita
    CMP.W #!TG_Kytkimia-1
    BNE +
    ADC.L TG_OmatVarusteet                      ; oletus tai omat. C = 1
+   ASL
    TAX
    LDA.W TG_Selitteet,X
    BRA .selite
  .taso:
    LDA.L TG_Taso
    ASL
    TAX
    LDA.W TG_Tasonimet,X
  .selite:
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .paluu
    JSR TG_ValittuHuone
    ASL
    TAX
    LDA.L TG_Tasot,X
    BEQ .paluu
    LDA.L TG_Ennatykset,X
    BEQ .eiEnnatysta
    PHA
    LDA.L TG_Taso
    BEQ .putki
    LDA.W #TG_Tekstit_paras
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-12)
    JSR TG_ValikkoTeksti
    PLA
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-7)
    JMP TG_ValikkoAika
  .putki:
    LDA.W #TG_Selitteet_putki
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-17)
    JSR TG_ValikkoTeksti
    PLA
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-12)
    JMP TG_ValikkoLuku
  .eiEnnatysta:
    LDA.W #TG_Selitteet_tyhja
    STA.B DP_Temp12
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-13)
    JMP TG_ValikkoTeksti
  .paluu:
    RTS
  .arvo:
    STZ.B DP_Temp16
    CMP.W #$0000
    BNE +
    LDA.W #!TG_VPois
    STA.B DP_Temp16
    LDA.W #TG_Kytkinnimet_pois
    BRA ++
+   LDA.W #TG_Kytkinnimet_paalla
++  STA.B DP_Temp12
    JMP TG_ValikkoTeksti

; A = ruutuja, X = kohta kartassa.
TG_ValikkoAika:
    JSR TG_JaaAika
    TYA
    ORA.W #$0060
    STA.L !TG_Kartta,X
    LDA.W #$008C                                ; :
    STA.L !TG_Kartta+2,X
    LDA.W #$0088                                ; .
    STA.L !TG_Kartta+8,X
    LDA.W $4214
    PHX
    PHA
    LDX.W $4216
    LDA.W BR_Sadasosat,X
    AND.W #$00FF
    STA.B DP_Temp12
    PLA
    JSR BR_PienetNumerot
    PLX
    STA.L !TG_Kartta+4,X
    TYA
    STA.L !TG_Kartta+6,X
    PHX
    LDA.B DP_Temp12
    JSR BR_PienetNumerot
    PLX
    STA.L !TG_Kartta+10,X
    TYA
    STA.L !TG_Kartta+12,X
    RTS

; A = 0-999, X = kohta.
TG_ValikkoLuku:
    LDY.W #$0000
-   CMP.W #100
    BCC +
    SBC.W #100
    INY
    BRA -
+   PHA
    TYA
    BEQ +
    ORA.W #$0060
    STA.L !TG_Kartta,X
+   PLA
    PHX
    PHY
    JSR BR_PienetNumerot
    PLX
    BNE +
    CMP.W #$0060                                ; ei etunollaa
    BNE +
    LDA.W #!TG_VTyhja
+   PLX
    STA.L !TG_Kartta+2,X
    TYA
    STA.L !TG_Kartta+4,X
    RTS

; Joka ruudulla. Kohdistin: sivun tekniikat, sitten kytkimet. L ja R vaihtavat sivua.
TG_Lista:
    PHB
    PHK
    PLB
    LDA.L TG_Sivu
    BEQ +
    JMP TG_Varusteet
+
    LDA.B DP_Controller1New
    BIT.W #$8000
    BEQ +
    JMP .poistu
+   BIT.W #$1080
    BEQ +
    JMP .valitse
+
    BIT.W #$0800
    BNE .ylos
    BIT.W #$0400
    BEQ +
    JMP .alas
+   BIT.W #$0030
    BEQ +
    JMP .sivulle
+   BIT.W #$0300
    BNE +
    JMP .paluu
+   LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCC +
    JMP .vaihda
+   LDY.W #!TG_Tasoja                           ; seuraava taso, joka on olemassa
  .tasoa:
    LDA.B DP_Controller1New
    BIT.W #$0200
    BNE .vasen
    LDA.L TG_Taso
    INC
    CMP.W #!TG_Tasoja
    BCC .taso
    LDA.W #$0000
    BRA .taso
  .vasen:
    LDA.L TG_Taso
    DEC
    BPL .taso
    LDA.W #!TG_Tasoja-1
  .taso:
    STA.L TG_Taso
    JSR TG_OnkoTaso
    BNE +
    DEY
    BNE .tasoa
+   JMP .siirtyi
  .ylos:
    JSR TG_SivunRajat
    LDA.L TG_Kohta
    TAY
-   CPY.B DP_Temp1A                             ; sivun ylärivin yläpuolella on viimeinen kytkin
    BNE +
    LDY.W #!TG_Tekniikoita+!TG_Kytkimia
    BRA ++
+   CPY.W #!TG_Tekniikoita                      ; ja kytkinten yläpuolella sivun viimeinen tekniikka
    BNE ++
    LDY.B DP_Temp1C
++  DEY
    JSR .kelpaako
    BEQ -
    BRA .kohta
  .alas:
    JSR TG_SivunRajat
    LDA.L TG_Kohta
    TAY
-   INY
    CPY.B DP_Temp1C
    BNE +
    LDY.W #!TG_Tekniikoita
+   CPY.W #!TG_Tekniikoita+!TG_Kytkimia
    BCC +
    LDY.B DP_Temp1A
+   JSR .kelpaako
    BEQ -
  .kohta:
    TYA
    STA.L TG_Kohta
    JSR TG_RajaaTaso
  .siirtyi:
    LDA.W #$0037
    JSL QueueSound_Lib1_Max6
    JSR TG_PiirraValinta
  .paluu:
    PLB
    RTL
  .valitse:
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .vaihda
    JSR TG_ValittuHuone
    ASL
    TAX
    LDA.L TG_Tasot,X
    BEQ .paluu                                  ; tasoa ei vielä ole
    LDX.W #!Dev_TilaTaistelu
    BRA .tilaan
  .vaihda:
    SBC.W #!TG_Tekniikoita
    ASL
    TAX
    CPX.W #(!TG_Kytkimia-1)*2
    BNE +
    LDA.B DP_Controller1New
    BIT.W #$1080
    BEQ +
    JMP TG_AvaaVarusteet
+   LDA.L TG_Hidastus,X
    EOR.W #$0001
    STA.L TG_Hidastus,X
    BRA .siirtyi
  .poistu:
    LDX.W #!Dev_TilaPoistu
  .tilaan:
    STX.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    BRA .paluu

  .sivulle:
    LDY.W #TG_Sivuja
    CPY.W #$0002
    BCS +
    JMP .paluu
+   BIT.W #$0020
    BNE .edellinen
    LDA.L TG_ListaSivu
    INC
    CMP.W #TG_Sivuja
    BCC .sivu
    LDA.W #$0000
    BRA .sivu
  .edellinen:
    LDA.L TG_ListaSivu
    DEC
    BPL .sivu
    LDA.W #TG_Sivuja-1
  .sivu:
    STA.L TG_ListaSivu
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .piirra                                 ; kytkimet ovat joka sivulla
    JSR TG_KohdanSivulle
    JSR TG_RajaaTaso
  .piirra:
    LDA.W #$0037
    JSL QueueSound_Lib1_Max6
    JSL TG_PiirraLista
    JMP .paluu

; Y = kohta. Palauttaa Z = 1, kun kohdassa ei ole mitään: tekniikkaa ei vielä ole.
  .kelpaako:
    CPY.W #!TG_Tekniikoita
    BCS +
    JMP TG_OnkoTekniikkaa
+   REP #$02
    RTS

; Palauttaa Z = 0, kun valittu taso on olemassa. X muuttuu.
TG_OnkoTaso:
    JSR TG_ValittuHuone
    ASL
    TAX
    LDA.L TG_Tasot,X
    RTS

; Tekniikalla voi olla alle viisi tasoa: viimeinen olemassa oleva, kun valittua ei ole. Kytkimillä taso säilyy.
TG_RajaaTaso:
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .paluu
-   JSR TG_OnkoTaso
    BNE .paluu
    LDA.L TG_Taso
    BEQ .paluu
    DEC
    STA.L TG_Taso
    BRA -
  .paluu:
    RTS

; Sivu vaihtui: sama rivi uudella sivulla, tai lähin tekniikka sen yläpuolella, tai sivun ensimmäinen. A = vanha kohta.
TG_KohdanSivulle:
-   CMP.W #!TG_Sivulla
    BCC +
    SBC.W #!TG_Sivulla
    BRA -
+   PHA
    JSR TG_SivunRajat
    PLA
    CLC
    ADC.B DP_Temp1A
    TAY
-   JSR TG_OnkoTekniikkaa
    BNE .loytyi
    CPY.B DP_Temp1A
    BEQ .alas
    DEY
    BRA -
  .alas:
    INY
    CPY.B DP_Temp1C
    BEQ .tyhja
    JSR TG_OnkoTekniikkaa
    BEQ .alas
  .loytyi:
    TYA
    STA.L TG_Kohta
    RTS
  .tyhja:                                       ; sivulla ei ole mitään
    LDA.W #!TG_Tekniikoita
    STA.L TG_Kohta
    RTS

TG_Nimet:                                       ; samassa järjestyksessä kuin TEKNIIKAT (tyokalut/tg.py)
    dw .n0,.n1,.n2,.n3,.n4,.n5
    dw .n6,.n7,.n8,.n9,.n10,.n11
    dw .n12,.n13,.n14,.n15,.n16,.n17
    dw .n18,.n19,.n20,.n21,.n22,.n23
    dw .n24,.n25,.n26,.n27,.n28,.n29
  .n0: db "WALL JUMP",0
  .n1: db "BOMB JUMP",0
  .n2: db "MOCKBALL",0
  .n3: db "SHINESPARK",0
  .n4: db "SHORT CHARGE",0
  .n5: db "ONE-WALL JUMP",0
  .n6: db "DIAGONAL BOMB JUMP",0
  .n7: db "SPRING BALL JUMP",0
  .n8: db "GATE GLITCH",0
  .n9: db "X-RAY CLIMB",0
  .n10: db "CRYSTAL FLASH",0
  .n11: db "CHARGE COMBOS",0
  .n12: db "CROUCH JUMP",0
  .n13: db "MID-AIR MORPH",0
  .n14: db "DAMAGE BOOST",0
  .n15: db "GRAVITY JUMP",0
  .n16: db "DOUBLE BOMB JUMP",0
  .n17: db "SPEEDBALL",0
  .n18: db "CONT. WALL JUMP",0
  .n19: db "CONT. DIAGONAL BJ",0
  .n20: db "CEILING BOMB JUMP",0
  .n21: db "MOONFALL",0
  .n22: db "GRAPPLE JUMP",0
  .n23: db "KRAID QUICK KILL",0
  .n24: db "TEMPORARY BLUE",0
  .n25: db "SPIKE SUIT",0
  .n26: db "CRYSTAL SPARK",0
  .n27: db "ICE CLIP",0
  .n28: db "KAGO",0
  .n29: db "MURDER BEAM",0
TG_Kytkinnimet:
  .hidastus: db "SLOW MOTION",0
  .napit:    db "SHOW BUTTONS",0
  .varusteet: db "EQUIPMENT",0
  .paalla:   db "ON ",0
  .pois:     db "OFF",0
TG_Selitteet:                                   ; samassa järjestyksessä kuin kytkimet
    dw .hidastus, .napit, 0, .vakio, .omat
  .hidastus: db "HALF SPEED. NO RECORDS.",0
  .napit:    db "SHOWS WHAT YOU PRESS.",0
  .vakio:    db "DEFAULT ITEMS FOR EACH ROOM.",0
  .omat:     db "CUSTOM ITEMS. NO RECORDS.",0
  .tyhja:    db "NO RECORD YET",0
  .putki:    db "BEST     IN A ROW",0
TG_Tasonimet:
    dw .t1,.t2,.t3,.t4,.t5
  .t1: db "1 FREE",0
  .t2: db "2 EASY",0
  .t3: db "3 NORMAL",0
  .t4: db "4 HARD",0
  .t5: db "5 VERY HARD",0

; ASCII $20-$5F valikon pienenä fonttina
TG_ValikkoMerkit:
    db $0F,$84,$0F,$0F,$0F,$0F,$0F,$89, $8A,$8B,$0F,$86,$0F,$87,$88,$0F
    db $60,$61,$62,$63,$64,$65,$66,$67, $68,$69,$8C,$0F,$0F,$0F,$0F,$0F
    db $0F,$6A,$6B,$6C,$6D,$6E,$6F,$70, $71,$72,$73,$74,$75,$76,$77,$78
    db $79,$7A,$7B,$7C,$7D,$7E,$7F,$80, $81,$82,$83,$0F,$0F,$0F,$0F,$0F

TG_ListanLoppu:
