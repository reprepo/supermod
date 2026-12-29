; Asetusvalikon rivi TRAINING GROUNDS ja lista, josta valitaan tekniikka ja taso.
; Listan avaaminen, häivytys ja sulkeminen ovat devmoden listan kanssa yhteisiä (devmode.asm): TG_Valikossa kertoo, kumpi on auki.

!TG_Sivulla    = 9              ; rivejä sivulla. Sivut ja niiden järjestys: SIVUT tiedostossa tyokalut/tg.py
!TG_Kytkimia   = 4              ; hidastus, napit ja omat varusteet samassa järjestyksessä kuin muuttujat alkaen TG_Hidastus, ja haamu
!TG_KytkinVarusteet = 2
!TG_KytkinHaamu = 3
!SK_Rivi       = !TG_Tekniikoita+!TG_Kytkimia ; TG_Kohta: alin rivi, josta sekoituksen sivu aukeaa
!TG_RiviSivu   = 4              ; sivujen nimet
!TG_RiviNumerot = 6             ; tasojen numerot
!TG_RiviEka    = 7              ; ensimmäinen tekniikka
!TG_RiviSelite = 17
!TG_RiviKytkin = 19
!TG_NimiX      = 3
!TG_JatkoX     = 15             ; 1-5 + tai 6-7, kun rivillä on yli viisi tasoa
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
    BEQ ++
    CMP.W #$0002
    BNE +
    JMP SK_Osoitin
+   JMP TG_VarusteenPaikka
++   LDA.L TG_Kohta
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
+   JSR TG_ListanKohta
-   CMP.W #!TG_Sivulla
    BCC +
    SBC.W #!TG_Sivulla
    BRA -
+   ADC.W #!TG_RiviEka
    RTS

; A = tekniikka -> A = sen paikka taulukossa TG_ListanRivit. Jatko on samalla rivillä kuin tekniikka, jota se jatkaa.
; X ja Y säilyvät.
TG_ListanKohta:
    PHX
    PHA
    ASL
    TAX
    LDA.L TG_Edeltaja,X
    BMI +
    STA 1,S
+   LDX.W #$0000
-   LDA.L TG_ListanRivit,X
    CMP 1,S
    BEQ +
    INX
    INX
    CPX.W #TG_Sivuja*!TG_Sivulla*2
    BCC -
    LDX.W #$0000
+   PLA
    TXA
    LSR
    PLX
    CLC
    RTS

; Sivun rivit taulukossa TG_ListanRivit tavuina: DP_Temp1A = ensimmäinen, DP_Temp1C = seuraavan sivun ensimmäinen. A muuttuu.
TG_SivunRajat:
    LDA.L TG_ListaSivu
    ASL #3
    ADC.L TG_ListaSivu
    ASL
    STA.B DP_Temp1A
    ADC.W #!TG_Sivulla*2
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
    STA.L Dev_TGLoput
    INC
    STA.L TG_NaytaNapit
    LDA.W #!TG_KaikkiEsineet
    STA.L TG_OmatEsineet
    LDA.W #!TG_KaikkiSateet
    STA.L TG_OmatSateet
    JSL TG_LueEnnatykset
    JSR SK_Alusta
    JSL Haamu_Alusta
    RTL

; Devmodesta avattuna: kaikki lopputasot ovat auki ilman ennätyksiä ja kohdistin alkaa ensimmäisestä lopputasosta.
TG_AvaaDevLoput:
    JSL TG_AlustaLista
    LDA.W #$0001
    STA.L Dev_TGLoput
    STA.L TG_Valikossa
    LDA.W #!TG_LoppuEka
    STA.L TG_Kohta
    RTL

; Kuva on pimeä.
TG_ListastaHuoneeseen:
    LDA.L TG_Sivu
    BEQ +
    JMP SK_Aloita
+
    LDA.L TG_Kohta
    JSR TG_OnkoLoppu
    LDA.W #$0000
    BCC +
    LDA.L TG_Taso
    BEQ +
    LDA.W #$0001
+   STA.L TG_LoppuOsa
    JSR TG_ValittuHuone
    LDX.W #$0000
    JML TG_AloitaListalta

; Palauttaa A = valittu huone 0-559. Lopputason TG_Taso: 0 = koko taso, joka alkaa osasta 1, ja 1-5 = yksi osa.
TG_ValittuHuone:
    LDA.L TG_Kohta
    JSR TG_OnkoLoppu
    BCC +
    LDA.L TG_Taso
    BEQ +
    LDA.W #$FFFF
    BRA ++
+   LDA.W #$0000
++  STA.B DP_Temp12
    LDA.L TG_Kohta
    ASL
    ASL
    ADC.L TG_Kohta
    ADC.L TG_Taso
    CLC
    ADC.B DP_Temp12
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
    JSR SK_PalaaSivulle
    BCC +
    PLB
    RTL
+
    LDA.L TG_Kohta                              ; tekniikan kohdalla sivu on aina se, jolla tekniikka on
    CMP.W #!TG_Tekniikoita
    BCS .sivu
    JSR TG_ListanKohta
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
    JSR TG_SivunRajat
    STZ.B DP_Temp16
    LDX.B DP_Temp1A
  .tekniikka:
    LDA.W TG_ListanRivit,X
    BMI .kytkimet                               ; sivun rivit ovat peräkkäin
    ASL
    TAY
    PHX
    TXA
    SEC
    SBC.B DP_Temp1A
    ASL #5
    ADC.W #TG_ListanPaikka(!TG_RiviEka,!TG_NimiX)
    TAX
    PHX
    TYA
    LSR
    JSR TG_LaskeLoppu                           ; lukittu lopputaso on himmeä
    PLX
    LDA.W #!TG_VPois
    BCC +
    LDA.W #$0000
+   STA.B DP_Temp16
    LDA.W TG_Nimet,Y
    JSR TG_ValikkoTeksti
    PLX
    INX
    INX
    CPX.B DP_Temp1C
    BNE .tekniikka
  .kytkimet:
    STZ.B DP_Temp16
    LDA.W #TG_Kytkinnimet_varusteet
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+2,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #TG_Kytkinnimet_hidastus
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #TG_Kytkinnimet_napit
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+1,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #TG_Kytkinnimet_haamu
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+!TG_KytkinHaamu,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #SK_Tekstit_rivi
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+!TG_Kytkimia,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #SK_Tekstit_riviArvo
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+!TG_Kytkimia,22)
    JSR TG_ValikkoTeksti
    JSR TG_PiirraValinta
    PLB
    RTL

; L JUMPS BALL SPEED TRICKS R: avoin sivu on valkoinen, muut himmeitä. Vain saman ryhmän sivut mahtuvat näkyviin (TG_SivunRyhma).
TG_PiirraSivu:
    LDA.W #TG_Sivuja
    CMP.W #$0002
    BCC .paluu
    STZ.B DP_Temp16
    LDX.W #TG_ListanPaikka(!TG_RiviSivu,!TG_NimiX)
    LDA.W #TG_SivunTekstit_L
    JSR TG_ValikkoTeksti
    LDA.L TG_ListaSivu
    ASL
    ASL
    TAX
    LDY.W TG_SivunRyhma,X
    LDA.W TG_SivunRyhma+2,X
    STA.B DP_Temp14
    LDX.W #TG_ListanPaikka(!TG_RiviSivu,!TG_NimiX+2)
  .nimi:
    PHY
    LDA.W #!TG_VPois
    STA.B DP_Temp16
    TYA
    LSR
    CMP.L TG_ListaSivu
    BNE +
    STZ.B DP_Temp16
+   LDA.W TG_SivunNimet,Y
    JSR TG_ValikkoTeksti                        ; X on nimen jälkeen
    INX
    INX
    PLY
    INY
    INY
    CPY.B DP_Temp14
    BNE .nimi
    STZ.B DP_Temp16
    LDA.W #TG_SivunTekstit_R
    JSR TG_ValikkoTeksti
    LDA.L TG_ListaSivu
    ASL
    TAY
    LDA.W TG_SivunNumerot,Y                     ; toisten ryhmien sivut eivät näy nimirivillä
    LDX.W #TG_ListanPaikka(!TG_RiviSivu+1,!TG_NimiX)    ; planeetan yläpuolella ja irti listasta
    JMP TG_ValikkoTeksti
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

; A = teksti (ASCII, pankki $B8), X = kohta kartassa, DP_Temp16 = paletti. DB = $B8.
TG_ValikkoTeksti:
    STA.B DP_Temp12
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

; Tankit: täysi = taso on suoritettu, tyhjä = tekemättä. Taso, jota ei vielä ole, jää tyhjäksi. Kun kohdistin on jatkotasolla,
; rivillä ovat jatkon tankit, numerot alkavat kuudesta ja muiden rivien tankit ovat piilossa.
TG_PiirraTasot:
    STZ.B DP_Temp16
    STZ.B DP_Temp1E                             ; jatkotekniikka, jonka tasolla kohdistin on, tai 0
    LDY.W #TG_Numerot
    LDA.L TG_Kohta
    JSR TG_OnkoJatko
    BCC +
    LDA.L TG_Kohta
    STA.B DP_Temp1E
    LDY.W #TG_Jatkotekstit_numerot
+   TYA
    LDX.W #TG_ListanPaikka(!TG_RiviNumerot,!TG_TasoX)
    JSR TG_ValikkoTeksti
    JSR TG_SivunRajat
    LDA.B DP_Temp1A
    STA.B DP_Temp14                             ; rivi taulukossa
    LDA.W #TG_ListanPaikka(!TG_RiviEka,!TG_TasoX-1)
    STA.B DP_Temp1A                             ; tason vasen puoli
  .rivi:
    LDX.B DP_Temp14
    LDA.W TG_ListanRivit,X
    BPL +
    JMP .sulut                                  ; sivun rivit ovat peräkkäin
+
    STA.B DP_Temp18
    JSR TG_LaskeLoppu
    LDA.W #$0000
    ROL
    STA.L TG_LoppuAuki
    LDX.B DP_Temp14
    LDA.B DP_Temp18
    ASL
    TAX
    LDA.W TG_Jatko,X
    CMP.L TG_Kohta                              ; $FFFF ei ole koskaan kohta
    BNE +
    STA.B DP_Temp18
+   LDA.B DP_Temp18
    ASL
    ASL
    ADC.B DP_Temp18
    ASL
    TAY                                         ; huone * 2
  .taso:
    LDA.W #!TG_VTyhja
    STA.B DP_Temp12
    LDA.B DP_Temp1E                             ; numerot 6-10 eivät koske muita rivejä
    BEQ +
    CMP.B DP_Temp18
    BNE ++
+   LDA.L TG_LoppuAuki                          ; lukitun lopputason paikalla on, montako vaatimusta on täytetty
    BEQ ++
    LDA.W TG_Tasot,Y
    BEQ ++
    LDA.W #!TG_Tekematta
    STA.B DP_Temp12
    TYX
    LDA.L TG_Ennatykset,X
    BEQ ++
    LDA.W #!TG_Suoritettu
    STA.B DP_Temp12
++  LDX.B DP_Temp1A
    LDA.B DP_Temp12
    STA.L !TG_Kartta+2,X
    LDA.W #!TG_VTyhja                           ; edellisen kohdan sulut pois
    STA.L !TG_Kartta,X
    STA.L !TG_Kartta+4,X
    TXA
    CLC
    ADC.W #$0004
    STA.B DP_Temp1A
    INY
    INY
    SEC
    SBC.W #TG_ListanPaikka(0,!TG_TasoX-1+(!TG_Tasoja*2))
    AND.W #$003F
    BNE .taso
    LDA.L TG_LoppuAuki
    BNE +
    LDA.B DP_Temp1A
    SEC
    SBC.W #((!TG_Tasoja*2)-4)*2                 ; sarake 25: loppuu samaan kohtaan kuin tankit
    TAX
    JSR TG_LoppuLuku
+   LDX.B DP_Temp14                             ; tasoja on yli viisi: nimen perään näkyvät tasot
    LDA.W TG_ListanRivit,X
    ASL
    TAX
    LDA.W TG_Jatko,X
    BMI +
    LDY.W #TG_Jatkotekstit
    CMP.B DP_Temp1E
    BNE ++
    LDY.W #TG_Jatkotekstit_loput
++  LDA.B DP_Temp1A
    SEC
    SBC.W #(!TG_TasoX-1+(!TG_Tasoja*2)-!TG_JatkoX)*2
    TAX
    TYA
    JSR TG_ValikkoTeksti
+   LDA.B DP_Temp1A
    CLC
    ADC.W #$0040-(!TG_Tasoja*4)
    STA.B DP_Temp1A
    LDA.B DP_Temp14
    INC
    INC
    STA.B DP_Temp14
    CMP.B DP_Temp1C
    BEQ .sulut
    JMP .rivi
  .sulut:
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .paluu
    JSR TG_LaskeLoppu
    BCC .paluu                                  ; lukitulla rivillä ei ole valittavaa tasoa
    JSR TG_ValittuHuone                         ; sulut valitun tason ympärille
-   SEC
    SBC.W #!TG_Tasoja
    BCS -
    ADC.W #!TG_Tasoja
    STA.B DP_Temp14
    LDA.L TG_Kohta
    JSR TG_KohdanRivi
    ASL #5
    ADC.B DP_Temp14
    ADC.B DP_Temp14
    ADC.W #!TG_TasoX-1
    ASL
    TAX
    LDA.W #$008A
    STA.L !TG_Kartta,X
    JSR TG_OnkoKokoTaso
    BNE .loppusulku
    PHX                                         ; koko lopputaso: sulut kaikkien osien ympärillä
    JSR TG_OsienMaara
    DEC
    ASL #2
    ADC 1,S
    PLX
    TAX
  .loppusulku:
    LDA.W #$008B
    STA.L !TG_Kartta+4,X
  .paluu:
    RTS

; Palauttaa Z = 1, kun kohdistin on lopputasolla ja valittuna on koko taso. A muuttuu, X säilyy.
TG_OnkoKokoTaso:
    LDA.L TG_Kohta
    JSR TG_OnkoLoppu
    BCC .ei
    LDA.L TG_Taso
    RTS
  .ei:
    LDA.W #$0001
    RTS

; Palauttaa A = lopputason osien määrä kohdistimen rivillä ja C = 0. X säilyy.
TG_OsienMaara:
    PHX
    LDA.L TG_Kohta
    ASL
    ASL
    ADC.L TG_Kohta
    ASL
    TAX
    LDA.W #$0000
-   PHA
    LDA.L TG_Tasot,X
    BEQ +
    INX
    INX
    PLA
    INC
    CMP.W #!TG_Tasoja
    BCC -
    PHA
+   PLA
    PLX
    CLC
    RTS

; A = tekniikka tai muu kohta. Palauttaa C = 1, kun se on toisen tekniikan jatko, ja silloin A = tekniikka, jota se jatkaa.
; X muuttuu, Y säilyy.
TG_OnkoJatko:
    CMP.W #!TG_Tekniikoita
    BCS .ei
    ASL
    TAX
    LDA.L TG_Edeltaja,X
    CMP.W #$FFFF
    BEQ .ei
    SEC
    RTS
  .ei:
    CLC
    RTS

; A = taso 0-4, X = tekniikka -> A = tason nimi (teksti).
TG_TasonNimi:
    ASL
    TAY
    TXA
    JSR TG_OnkoLoppu
    BCC +
    LDA.W TG_Osanimet,Y
    RTS
+
    JSR TG_OnkoJatko
    BCS +
    LDA.W TG_Tasonimet,Y
    RTS
+   LDA.W TG_Jatkonimet,Y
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
    JSR TG_PiirraHaamukytkin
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
    CMP.W #!TG_Kytkimia
    BNE ++
    LDA.W #SK_Selitteet_aloita
    BRA .selite
++  CMP.W #!TG_KytkinHaamu
    BNE ++
    ADC.L TG_Haamu                              ; C = 1
    INC
    BRA +
++  CMP.W #!TG_KytkinVarusteet
    BNE +
    ADC.L TG_OmatVarusteet                      ; oletus tai omat. C = 1
+   ASL
    TAX
    LDA.W TG_Selitteet,X
    BRA .selite
  .taso:
    JSR TG_LoppuSelite
    BCS .selite
    TAX
    LDA.L TG_Taso
    JSR TG_TasonNimi
  .selite:
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .paluu
    JSR TG_OnkoLoppu
    BCC +
    JSR TG_LaskeLoppu
    BCC .paluu                                  ; lukossa: rivillä lukee jo, montako puuttuu
    LDA.L TG_Taso
    BEQ +
    ASL                                         ; yksi osa: sen nimi selitteen perään
    TAY
    LDA.W TG_Osanimet-2,Y
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_NimiX+9)
    JSR TG_ValikkoTeksti
    LDA.W #TG_Selitteet_harjoitus
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-10)
    JMP TG_ValikkoTeksti
+
    JSR TG_EnnatyksenHuone
    ASL
    TAX
    LDA.L TG_Tasot,X
    BEQ .paluu
    TAY
    LDA.L TG_Ennatykset,X
    BEQ .eiEnnatysta
    PHA
    TYX
    LDA.L !TG_TiedotPankki+!TGT_MaaliX0,X       ; vapaalla tasolla ei ole maalia
    CMP.W #$FFFF
    BEQ .putki
    LDA.W #TG_Tekstit_paras
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-12)
    JSR TG_ValikkoTeksti
    PLA
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-7)
    JMP TG_ValikkoAika
  .eiEnnatysta:
    LDA.W #TG_Selitteet_tyhja
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-13)
    JMP TG_ValikkoTeksti
  .paluu:
    RTS
  .putki:
    LDA.W #TG_Tekstit_putki
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-8)
    JSR TG_ValikkoTeksti
    PLA
    PHA
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-12)
    JSR TG_ValikkoLuku
    PLA
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_ReunaX-17)
    CMP.W #100
    BCS +
    INX
    INX
    CMP.W #10
    BCS +
    INX
    INX
+   LDA.W #TG_Tekstit_paras
    JMP TG_ValikkoTeksti
  .arvo:
    STZ.B DP_Temp16
    CMP.W #$0000
    BNE +
    LDA.W #!TG_VPois
    STA.B DP_Temp16
    LDA.W #TG_Kytkinnimet_pois
    BRA ++
+   LDA.W #TG_Kytkinnimet_paalla
++  JMP TG_ValikkoTeksti

TG_PiirraHaamukytkin:
    STZ.B DP_Temp16
    LDA.L TG_Haamu
    BNE +
    LDA.W #!TG_VPois
    STA.B DP_Temp16
    LDA.W #$0000
+   ASL
    TAX
    LDA.W .arvot,X
    LDX.W #TG_ListanPaikka(!TG_RiviKytkin+3,22)
    JMP TG_ValikkoTeksti
  .arvot:
    dw .pois, .paras, .malli
  .pois:  db "OFF ",0
  .paras: db "BEST",0
  .malli: db "DEMO",0

; A = tekniikka. Palauttaa C = 1, kun sen saa aloittaa: lopputaso on lukossa, kunnes vaatimukset täyttyvät. Vaatimus on ryhmä
; huoneita, joista yhden ennätys riittää (TG_Vaatimukset, tyokalut/tg.py). Kerran auki ollut pysyy auki, vaikka sivulle tulisi uusia
; tasoja: yhdenkin osan ennätys riittää. TG_LoppuTehty ja TG_LoppuTarve ovat voimassa vain lukossa. A ja X muuttuvat, Y säilyy.
TG_LaskeLoppu:
    JSR TG_OnkoLoppu
    BCS +
    SEC
    RTS
+   PHA
    LDA.L Dev_TGLoput
    BEQ +
    PLA
    SEC
    RTS
+   LDA 1,S
    ASL
    ASL
    ADC 1,S
    ASL
    TAX
    LDA.L TG_Ennatykset,X
    ORA.L TG_Ennatykset+2,X
    ORA.L TG_Ennatykset+4,X
    ORA.L TG_Ennatykset+6,X
    ORA.L TG_Ennatykset+8,X
    BEQ +
    PLA
    SEC
    RTS
+   PLA
    SEC
    SBC.W #!TG_LoppuEka
    ASL
    TAX
    LDA.W #$0000
    STA.L TG_LoppuTehty
    STA.L TG_LoppuTarve
    LDA.L TG_Vaatimukset,X
    TAX
  .ryhma:
    LDA.L !TG_TiedotPankki,X
    CMP.W #$FFFE
    BEQ .valmis
    LDA.L TG_LoppuTarve
    INC
    STA.L TG_LoppuTarve
  .huone:
    LDA.L !TG_TiedotPankki,X
    INX
    INX
    CMP.W #$FFFF
    BEQ .ryhma
    PHX
    ASL
    TAX
    LDA.L TG_Ennatykset,X
    PLX
    CMP.W #$0000
    BEQ .huone
    LDA.L TG_LoppuTehty
    INC
    STA.L TG_LoppuTehty
-   LDA.L !TG_TiedotPankki,X
    INX
    INX
    CMP.W #$FFFF
    BNE -
    BRA .ryhma
  .valmis:
    LDA.L TG_LoppuTehty
    CMP.L TG_LoppuTarve
    RTS

; "3 OF 8" viimeksi lasketusta. X = kohta kartassa. Y muuttuu.
TG_LoppuLuku:
    LDA.L TG_LoppuTehty
    ORA.W #$0060
    STA.L !TG_Kartta,X
    LDA.L TG_LoppuTarve
    ORA.W #$0060
    STA.L !TG_Kartta+10,X
    INX
    INX
    STZ.B DP_Temp16
    LDA.W #TG_Selitteet_osuus
    JMP TG_ValikkoTeksti

; A = tekniikka. Palauttaa C = 1 ja A = selite, kun se on lopputaso. Muuten A säilyy.
TG_LoppuSelite:
    JSR TG_OnkoLoppu
    BCC .paluu
    PHA
    JSR TG_LaskeLoppu
    PLA
    BCS .auki
    CMP.W #!TG_LoppuEka+!TG_Loppuja-1
    BEQ .finaali
    LDA.W #TG_Selitteet_lukossa
    SEC
    RTS
  .finaali:
    LDA.W #TG_Selitteet_finaali
    RTS
  .auki:
    LDA.L TG_Taso
    BEQ +
    LDA.W #TG_Selitteet_osa
    SEC
    RTS
+   LDA.W #TG_Selitteet_auki
    SEC
  .paluu:
    RTS

; Palauttaa A = huone, jonka ennätys näkyy valitusta tasosta. Lopputasossa se on viimeinen osa: sen aika on koko tason aika.
TG_EnnatyksenHuone:                             ; Y muuttuu
    LDA.L TG_Kohta
    JSR TG_OnkoLoppu
    BCC .valittu
    JSR TG_ValittuHuone
-   TAY
    ASL
    TAX
    LDA.L TG_Tasot,X
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Seuraava,X
    CMP.W #!TG_Listaan
    BNE -
    TYA
    RTS
  .valittu:
    JMP TG_ValittuHuone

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
    BEQ ++
    CMP.W #$0002
    BNE +
    JMP SK_Sivu
+   JMP TG_Varusteet
++
    LDA.B DP_Controller1New
    BIT.W #$8000
    BEQ +
    JMP .poistu
+   BIT.W #$1080
    BEQ +
    JMP .valitse
+   BIT.W #$0800
    BEQ +
    JMP .ylos
+   BIT.W #$0400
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
+   JSR TG_OnkoLoppu
    BCS .osa
    LDA.B DP_Controller1New
    BIT.W #$0200
    BNE .vasen
    LDA.L TG_Taso
    INC
    CMP.W #!TG_Tasoja
    BCS +
    STA.L TG_Taso
    JSR TG_OnkoTaso
    BEQ +
    JMP .siirtyi
+   LDA.W #$0000                                ; tekniikan tasot loppuivat: jatkoon tai takaisin ensimmäiseen
    STA.L TG_Taso
    LDA.L TG_Kohta
    ASL
    TAX
    LDA.W TG_Jatko,X
    BPL +
    LDA.W TG_Edeltaja,X
    BMI ++
+   STA.L TG_Kohta
++  JMP .siirtyi
  .osa:                                         ; lopputaso: koko taso ja sen jälkeen osat yksitellen
    JSR TG_LaskeLoppu
    BCS +
    JMP .paluu
+   JSR TG_OsienMaara
    STA.B DP_Temp14
    LDA.B DP_Controller1New
    BIT.W #$0200
    BNE .edellinenOsa
    LDA.B DP_Temp14
    CMP.L TG_Taso
    BEQ +
    LDA.L TG_Taso
    INC
    BRA ++
+   LDA.W #$0000
    BRA ++
  .edellinenOsa:
    LDA.L TG_Taso
    DEC
    BPL ++
    LDA.B DP_Temp14
++  STA.L TG_Taso
    JMP .siirtyi
  .vasen:
    LDA.L TG_Taso
    DEC
    BPL .taso
    LDA.L TG_Kohta                              ; ensimmäisestä viimeiseen, joka on jatkon tai edeltäjän viimeinen
    ASL
    TAX
    LDA.W TG_Edeltaja,X
    BPL +
    LDA.W TG_Jatko,X
    BMI ++
+   STA.L TG_Kohta
++  LDA.W #!TG_Tasoja-1
  .taso:
    STA.L TG_Taso
    JSR TG_RajaaTaso
    JMP .siirtyi
  .ylos:
    JSR TG_SivunRajat
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS +
    JSR TG_ListanKohta
    ASL
    TAX
    CPX.B DP_Temp1A
    BNE .edellinenRivi
    LDA.W #!SK_Rivi+1                           ; ylimmän rivin yläpuolella on alin rivi
+   DEC
    CMP.W #!TG_Tekniikoita
    BCS .kohta
    LDX.B DP_Temp1C                             ; kytkinten yläpuolella on sivun viimeinen tekniikka
  .edellinenRivi:
    DEX
    DEX
    LDA.W TG_ListanRivit,X
    BMI .edellinenRivi
    BRA .kohta
  .alas:
    JSR TG_SivunRajat
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCC +
    INC
    CMP.W #!SK_Rivi+1
    BCC .kohta
    LDX.B DP_Temp1A
    LDA.W TG_ListanRivit,X
    BRA .kohta
+   JSR TG_ListanKohta
    INC
    ASL
    TAX
    CPX.B DP_Temp1C
    BEQ +
    LDA.W TG_ListanRivit,X
    BPL .kohta
+   LDA.W #!TG_Tekniikoita
  .kohta:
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
    BEQ .lukossa                                ; tasoa ei vielä ole
    LDA.L TG_Kohta
    JSR TG_LaskeLoppu
    BCC .lukossa
    LDX.W #!Dev_TilaTaistelu
    BRA .tilaan
  .lukossa:
    JMP .paluu
  .vaihda:
    SBC.W #!TG_Tekniikoita
    ASL
    TAX
    CPX.W #!TG_Kytkimia*2
    BNE ++
    LDA.B DP_Controller1New
    BIT.W #$1080
    BEQ .paluuB
    JMP SK_Avaa
  .paluuB:
    JMP .paluu
++  CPX.W #!TG_KytkinHaamu*2
    BEQ .haamu
    CPX.W #!TG_KytkinVarusteet*2
    BNE +
    LDA.B DP_Controller1New
    BIT.W #$1080
    BEQ +
    JMP TG_AvaaVarusteet
+   LDA.L TG_Hidastus,X
    EOR.W #$0001
    STA.L TG_Hidastus,X
-   BRA .siirtyi
  .haamu:                                       ; pois, oma paras, malli. Vasen kiertää toisinpäin
    LDA.B DP_Controller1New
    BIT.W #$0200
    BNE +
    LDA.L TG_Haamu
    INC
    CMP.W #$0003
    BCC ++
    LDA.W #$0000
    BRA ++
+   LDA.L TG_Haamu
    DEC
    BPL ++
    LDA.W #$0002
++  STA.L TG_Haamu
    BRA -
  .poistu:
    LDX.W #!Dev_TilaPoistu
  .tilaan:
    STX.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    JMP .paluu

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

; Palauttaa Z = 0, kun valittu taso on olemassa. X muuttuu.
TG_OnkoTaso:
    LDA.L TG_Kohta
    JSR TG_OnkoLoppu
    BCC +
    LDA.L TG_Taso                               ; riville tultaessa on valittuna aina koko taso
    BEQ +
    LDA.W #$0000
    RTS
+   JSR TG_ValittuHuone
    ASL
    TAX
    LDA.L TG_Tasot,X
    RTS

; Tekniikalla voi olla alle viisi tasoa: viimeinen olemassa oleva, kun valittua ei ole. Kytkimillä taso säilyy.
TG_RajaaTaso:
    LDA.L TG_Kohta
    CMP.W #!TG_Tekniikoita
    BCS .paluu
    LDA.L TG_Taso
    CMP.W #!TG_Tasoja                           ; lopputason viimeinen osa on 5
    BCC .taso
    LDA.W #!TG_Tasoja-1
    STA.L TG_Taso
  .taso:
    JSR TG_OnkoTaso
    BNE .paluu
    LDA.L TG_Taso
    BEQ .paluu
    DEC
    STA.L TG_Taso
    BRA .taso
  .paluu:
    RTS

; Sivu vaihtui: sama rivi uudella sivulla tai sen viimeinen rivi. A = vanha kohta.
TG_KohdanSivulle:
    PHA
    JSR TG_SivunRajat
    PLA
    JSR TG_ListanKohta
-   CMP.W #!TG_Sivulla
    BCC +
    SBC.W #!TG_Sivulla
    BRA -
+   ASL
    ADC.B DP_Temp1A
    TAX
-   LDA.W TG_ListanRivit,X                      ; sivun ensimmäisellä rivillä on aina jotain
    BPL +
    DEX
    DEX
    BRA -
+   STA.L TG_Kohta
    RTS

TG_Kytkinnimet:
  .hidastus: db "SLOW MOTION",0
  .napit:    db "SHOW BUTTONS",0
  .varusteet: db "EQUIPMENT",0
  .haamu:    db "GHOST",0
  .paalla:   db "ON ",0
  .pois:     db "OFF",0
TG_Selitteet:                                   ; samassa järjestyksessä kuin kytkimet
    dw .hidastus, .napit, 0, .vakio, .omat, .eiHaamua, .omaHaamu, .malliHaamu
  .hidastus: db "HALF SPEED. NO RECORDS.",0
  .napit:    db "SHOWS WHAT YOU PRESS.",0
  .vakio:    db "DEFAULT ITEMS FOR EACH ROOM.",0
  .omat:     db "CUSTOM ITEMS. NO RECORDS.",0
  .eiHaamua: db "YOU RUN ALONE.",0
  .omaHaamu: db "RACE YOUR LATEST RECORDS.",0
  .malliHaamu: db "RACE THE DEMO RUN.",0
  .tyhja:    db "NO RECORD YET",0
  .lukossa:  db "CLEAR 4 OR THE LAST OF EACH",0
  .finaali:  db "CLEAR THE FOUR FINALS",0
  .auki:     db "ALL PARTS",0
  .osa:      db "PRACTICE",0
  .harjoitus: db "NO RECORDS",0
  .osuus:    db " OF ",0
TG_Tasonimet:
    dw .t1,.t2,.t3,.t4,.t5
  .t1: db "1 FREE",0
  .t2: db "2 EASY",0
  .t3: db "3 NORMAL",0
  .t4: db "4 HARD",0
  .t5: db "5 VERY HARD",0
TG_Jatkonimet:                                  ; ainoa jatko on Ice Clip
    dw .t6,.t7,.t8,.t9,.t10
  .t6: db "6 ICE CLIP",0
  .t7: db "7 ICE CLIP",0
  .t8: db "8 ICE CLIP",0
  .t9: db "9 ICE CLIP",0
  .t10: db "10 ICE CLIP",0
TG_Osanimet:
    dw .o1,.o2,.o3,.o4,.o5
  .o1: db "PART 1",0
  .o2: db "PART 2",0
  .o3: db "PART 3",0
  .o4: db "PART 4",0
  .o5: db "PART 5",0
TG_Numerot:                                     ; yhtä pitkä kuin TG_Jatkotekstit_numerot, jotta edellinen jää alle
    db "1 2 3 4 5 ",0

; ASCII $20-$5F valikon pienenä fonttina
TG_ValikkoMerkit:
    db $0F,$84,$0F,$0F,$0F,$0F,$0F,$89, $8A,$8B,$0F,$86,$0F,$87,$88,$0F
    db $60,$61,$62,$63,$64,$65,$66,$67, $68,$69,$8C,$0F,$0F,$0F,$0F,$0F
    db $0F,$6A,$6B,$6C,$6D,$6E,$6F,$70, $71,$72,$73,$74,$75,$76,$77,$78
    db $79,$7A,$7B,$7C,$7D,$7E,$7F,$80, $81,$82,$83,$0F,$0F,$0F,$0F,$0F

TG_ListanLoppu:
