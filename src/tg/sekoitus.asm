; Sekoitus: kymmenen arvottua huonetta yhdellä kellolla. Listan alimmalta riviltä avautuva sivu ja suorituksen kulku.
;
; Nelinumeroinen koodi ja vaikeus määräävät huoneet, joten sama koodi antaa kaikille saman sarjan. Huonetaulukot ja niiden tunniste
; tulevat tiedostosta tyokalut/tg.py (sekoituksen_taulukot), ja testeissä on sama arvonta Pythonilla.
; Suoritus käyttää lopputason kelloa: TG_LoppuKello 1 = kello käy huoneesta toiseen, 2 = viimeinen huone on läpäisty.
; Sekoitus ei muuta huoneiden omia ennätyksiä.

!SK_Huoneita   = 10
!SK_Vaikeuksia = 3
; Sivun rivit
!SK_RiviOtsikko = 4
!SK_RiviEka     = 6             ; rivit ovat kahden välein
!SK_RiviParas   = 15
!SK_ArvoX       = 17
!SK_Ennatyksia = 20             ; viimeisimmät, kuusi tavua kukin: avain, kirjain ja aika

pushpc
org !ROM_Seka_Alku
incsrc "tg_sekoitus.asm"        ; tyokalut/tg.py: SK_Listat, !SK_Kirjaimia ja !SK_TaulukkoTunniste
warnpc !ROM_Seka_Loppu+1
pullpc

!SK_MuokkausEka = 2             ; yhdellä kirjaimella muokataan vain numeroita 2-5; useammalla myös kirjainta 1
if !SK_Kirjaimia > 1
    !SK_MuokkausEka = 1
endif

SK_Kaynnissa = !Seka_RAM_Alku+0         ; 1 = huone kuuluu sekoitukseen
SK_Vuoro     = !Seka_RAM_Alku+2         ; monesko huone, 0-9
SK_Vaikeus   = !Seka_RAM_Alku+4         ; 0 = tasot 1-2, 1 = 1-4, 2 = kaikki
SK_Kohta     = !Seka_RAM_Alku+6         ; sivun kohdistin: SK_Rivit
SK_Muokkaus  = !Seka_RAM_Alku+8         ; 0 = ei, 1 = kirjain, 2-5 = muutettava numero
SK_Luku      = !Seka_RAM_Alku+10        ; satunnaisluku
SK_Lista     = !Seka_RAM_Alku+12        ; vaikeuden taulukko
SK_Kirjain   = !Seka_RAM_Alku+14        ; koodin eräkirjain: 0 = A, 1 = B, ...
SK_Numerot   = !Seka_RAM_Alku+16        ; koodin neljä numeroa
SK_Huoneet   = !Seka_RAM_Alku+24        ; kymmenen huonetta
SK_Arvotut   = !Seka_RAM_Alku+44        ; ja niiden tekniikat taulukon riveinä
SK_Avain     = !Seka_RAM_Alku+64        ; koodi ja vaikeus yhtenä lukuna 1-30000
SK_Paikat    = !Seka_RAM_Alku+66        ; ennätykset muistissa: avain, kirjain ja aika, !SK_Ennatyksia kertaa
!SK_PaikatKoko = !SK_Ennatyksia*6
SK_PaneeliAika = !Seka_RAM_Alku+66+!SK_PaikatKoko     ; ruutuja, jotka CLEAR vielä näkyy vapaalla tasolla
!SK_PaneelinKesto = 120

; Tallennus: "SK", taulukoiden tunniste, summa ja ennätykset uusimmasta vanhimpaan.
!SK_Tunnus = $4B53
!SK_Pankki = $EE0000

; === Lista ===================================================================

; Kutsu: TG_AlustaLista. Uusi koodi joka kerta, kun lista avataan valikosta.
SK_Alusta:
    LDA.W #$0000
    STA.L SK_Kaynnissa
    STA.L SK_Vaikeus
    STA.L SK_Kohta
    STA.L SK_Muokkaus
    JSR SK_UusiKoodi
    JSR SK_LueEnnatykset
    RTS

; Kutsu: TG_PiirraLista, kun listaan palataan. C = 1: sekoituksen sivu piirrettiin listan sijaan.
SK_PalaaSivulle:
    LDA.L SK_Kaynnissa
    BEQ .ei
    LDA.W #$0000
    STA.L SK_Kaynnissa
    LDA.W #!SK_Rivi
    STA.L TG_Kohta
    LDA.W #$0002
    STA.L TG_Sivu
    JSR SK_PiirraSivu
    SEC
    RTS
  .ei:
    CLC
    RTS

; Hyppy rutiinista TG_Lista: DB on pinossa.
SK_Avaa:
    LDA.W #$0002
    STA.L TG_Sivu
    LDA.W #$0000
    STA.L SK_Kohta
    STA.L SK_Muokkaus
    LDA.W #$0038
    BRA SK_Sivu_aani

; Joka ruudulla. Hyppy rutiinista TG_Lista: DB on pinossa.
SK_Sivu:
    LDA.B DP_Controller1New
    TAY
    LDA.L SK_Muokkaus
    BEQ +
    JMP .muokkaus
+   TYA
    BIT.W #$8000
    BNE .takaisin
    BIT.W #$0800
    BNE .ylos
    BIT.W #$0400
    BNE .alas
    BIT.W #$1380
    BEQ .paluu
    PHY
    LDA.L SK_Kohta
    ASL
    TAX
    PLY
    JMP.W (.toiminnot,X)
  .toiminnot:
    dw .aloita, .vaikeus, .koodi, .arvo
  .ylos:
    LDA.L SK_Kohta
    DEC
    BPL .kohta
    LDA.W #$0003
    BRA .kohta
  .alas:
    LDA.L SK_Kohta
    INC
    CMP.W #$0004
    BCC .kohta
    LDA.W #$0000
  .kohta:
    STA.L SK_Kohta
  .siirtyi:
    LDA.W #$0037
  .aani:
    JSL QueueSound_Lib1_Max6
    JSR SK_PiirraSivu
  .paluu:
    PLB
    RTL
  .takaisin:
    LDA.W #$0000
    STA.L TG_Sivu
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    JSL TG_PiirraLista
    BRA .paluu

  .aloita:
    TYA
    BIT.W #$1080
    BEQ .paluu
    LDX.W #!Dev_TilaTaistelu
    STX.W GameOptionsMenuIndex
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    LDA.W #$0038
    JSL QueueSound_Lib1_Max6
    BRA .paluu
  .vaikeus:
    TYA
    BIT.W #$0200
    BNE .helpompi
    LDA.L SK_Vaikeus
    INC
    CMP.W #!SK_Vaikeuksia
    BCC +
    LDA.W #$0000
    BRA +
  .helpompi:
    LDA.L SK_Vaikeus
    DEC
    BPL +
    LDA.W #!SK_Vaikeuksia-1
+   STA.L SK_Vaikeus
    BRA .siirtyi
  .koodi:
    LDA.W #!SK_MuokkausEka
    STA.L SK_Muokkaus
    BRA .siirtyi
  .arvo:
    TYA
    BIT.W #$1080
    BEQ .paluu
    JSR SK_UusiKoodi
    BRA .siirtyi

  .muokkaus:
    ASL
    TAX                                         ; 2 = kirjain, 4-10 = SK_Numerot-4,X
    TYA
    BIT.W #$9080
    BNE .valmis
    BIT.W #$0800
    BNE .kasvaa
    BIT.W #$0400
    BNE .vahenee
    BIT.W #$0200
    BNE .edellinen
    BIT.W #$0100
    BEQ .poistu
    TXA
    LSR
    INC
    CMP.W #$0006
    BCC +
    LDA.W #!SK_MuokkausEka
    BRA +
  .edellinen:
    TXA
    LSR
    DEC
    CMP.W #!SK_MuokkausEka
    BCS +
    LDA.W #$0005
    BRA +
  .poistu:
    JMP .paluu
  .valmis:
    LDA.W #$0000
+   STA.L SK_Muokkaus
    JMP .siirtyi
  .kasvaa:
    CPX.W #$0002
    BEQ .kirjainKasvaa
    LDA.L SK_Numerot-4,X
    INC
    CMP.W #10
    BCC +
    LDA.W #$0000
    BRA +
  .vahenee:
    CPX.W #$0002
    BEQ .kirjainVahenee
    LDA.L SK_Numerot-4,X
    DEC
    BPL +
    LDA.W #9
+   STA.L SK_Numerot-4,X
    JMP .siirtyi
  .kirjainKasvaa:
    LDA.L SK_Kirjain
    INC
    CMP.W #!SK_Kirjaimia
    BCC +
    LDA.W #$0000
    BRA +
  .kirjainVahenee:
    LDA.L SK_Kirjain
    DEC
    BPL +
    LDA.W #!SK_Kirjaimia-1
+   STA.L SK_Kirjain
    JMP .siirtyi

; Osoittimen paikka. X = objekti. DB on pelin. Hyppy rutiinista TG_ListanOsoitin.
SK_Osoitin:
    LDA.L SK_Kohta
    ASL #4
    ADC.W #(!SK_RiviEka*8)+4
    STA.W GameOptionsMenuObject_YPositions,X
    LDA.W #$0010
    STA.W GameOptionsMenuObject_XPositions,X
    RTL


SK_PiirraSivu:
    JSR TG_PiirraOtsikko
    STZ.B DP_Temp16
    LDA.W #SK_Tekstit_otsikko
    LDX.W #TG_ListanPaikka(!SK_RiviOtsikko,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #SK_Tekstit_aloita
    LDX.W #TG_ListanPaikka(!SK_RiviEka,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #SK_Tekstit_tasot
    LDX.W #TG_ListanPaikka(!SK_RiviEka+2,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.L SK_Vaikeus
    ASL
    TAX
    LDA.W SK_Vaikeudet,X
    LDX.W #TG_ListanPaikka(!SK_RiviEka+2,!SK_ArvoX)
    JSR TG_ValikkoTeksti
    LDA.W #SK_Tekstit_koodi
    LDX.W #TG_ListanPaikka(!SK_RiviEka+4,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDA.W #SK_Tekstit_arvo
    LDX.W #TG_ListanPaikka(!SK_RiviEka+6,!TG_NimiX)
    JSR TG_ValikkoTeksti
    LDY.W #!TG_VPois                            ; koodin kirjain: valkoinen normaalisti tai kun sitä muokataan
    LDA.L SK_Muokkaus
    BEQ .kirjValk
    DEC
    BNE +
  .kirjValk:
    LDY.W #$0000
+   STY.B DP_Temp12
    LDA.L SK_Kirjain
    CLC
    ADC.W #$006A                                ; 'A' = $6A taulukossa TG_ValikkoMerkit
    ORA.B DP_Temp12
    STA.L !TG_Kartta+TG_ListanPaikka(!SK_RiviEka+4,!SK_ArvoX)
    LDX.W #$0006                                ; muutettava numero on valkoinen, muut himmeitä
-   LDY.W #!TG_VPois
    LDA.L SK_Muokkaus
    BEQ .valkoinen
    SEC
    SBC.W #$0002
    ASL
    STA.B DP_Temp12
    CPX.B DP_Temp12
    BNE +
  .valkoinen:
    LDY.W #$0000
+   STY.B DP_Temp12
    LDA.L SK_Numerot,X
    ORA.W #$0060
    ORA.B DP_Temp12
    STA.L !TG_Kartta+TG_ListanPaikka(!SK_RiviEka+4,!SK_ArvoX+1),X
    DEX
    DEX
    BPL -
    JSR SK_Ennatys
    BEQ .eiEnnatysta
    PHA
    LDA.W #SK_Tekstit_paras
    LDX.W #TG_ListanPaikka(!SK_RiviParas,!TG_NimiX)
    JSR TG_ValikkoTeksti
    PLA
    LDX.W #TG_ListanPaikka(!SK_RiviParas,!SK_ArvoX)
    JSR TG_ValikkoAika
    BRA .selite
  .eiEnnatysta:
    LDA.W #SK_Tekstit_eiEnnatysta
    LDX.W #TG_ListanPaikka(!SK_RiviParas,!TG_NimiX)
    JSR TG_ValikkoTeksti
  .selite:
    LDA.L SK_Muokkaus
    BEQ +
    LDA.W #$0004
    BRA ++
+   LDA.L SK_Kohta
++  ASL
    TAX
    LDA.W SK_Selitteet,X
    LDX.W #TG_ListanPaikka(!TG_RiviSelite,!TG_NimiX)
    JSR TG_ValikkoTeksti
    JSR TG_OnkoApuja                            ; asetukset tulevat listalta, joten ne kerrotaan myös täällä
    BEQ +
    LDA.W #SK_Tekstit_apuja
    LDX.W #TG_ListanPaikka(!TG_RiviSelite+2,!TG_NimiX)
    JMP TG_ValikkoTeksti
+   RTS

; === Arvonta =================================================================

; Satunnaisluku 1-65535 (xorshift). Palauttaa A = SK_Luku. X ja Y säilyvät.
SK_Arvo:
    LDA.L SK_Luku
    ASL #7
    EOR.L SK_Luku
    STA.L SK_Luku
    XBA
    AND.W #$00FF
    LSR
    EOR.L SK_Luku
    STA.L SK_Luku
    XBA
    AND.W #$FF00
    EOR.L SK_Luku
    STA.L SK_Luku
    RTS

; A = jaettava, Y = jakaja 1-255. Palauttaa A = jakojäännös.
SK_Jaannos:
    STA.W $4204
    SEP #$20
    TYA
    STA.W $4206
    REP #$20
    NOP #8
    LDA.W $4216
    RTS

SK_UusiKoodi:
    LDA.W #!SK_Kirjaimia-1
    STA.L SK_Kirjain
    LDA.W NMI_FrameCounter
    ASL #2
    EOR.W RandomNumberSeed
    EOR.L SK_Luku
    BNE +
    INC
+   STA.L SK_Luku
    LDX.W #$0006
-   JSR SK_Arvo
    LDY.W #10
    JSR SK_Jaannos
    STA.L SK_Numerot,X
    DEX
    DEX
    BPL -
    RTS

; Palauttaa A = SK_Avain: vaikeus * 10000 + koodi + 1.
SK_LaskeAvain:
    LDA.L SK_Vaikeus
    LDX.W #$0000
-   STA.B DP_Temp12                             ; * 10 + seuraava numero
    ASL #2
    ADC.B DP_Temp12
    ASL
    ADC.L SK_Numerot,X
    INX
    INX
    CPX.W #$0008
    BCC -
    INC
    STA.L SK_Avain
    RTS

; Kymmenen eri tekniikkaa ja kustakin yksi taso.
SK_ArvoHuoneet:
    JSR SK_LaskeAvain
    STA.L SK_Luku
    LDX.W #$0004
-   JSR SK_Arvo
    DEX
    BNE -
    LDA.L SK_Kirjain
    ASL
    CLC
    ADC.L SK_Kirjain
    ADC.L SK_Vaikeus
    ASL
    TAX
    LDA.L SK_Listat,X
    STA.L SK_Lista
    LDX.W #$0000
  .huone:
    PHX
    LDA.L SK_Lista
    TAX
    LDA.L !SK_Pankki,X             ; tekniikoiden määrä
    TAY
    PLX
  .uudestaan:
    PHY
    JSR SK_Arvo
    JSR SK_Jaannos
    PLY
    STA.L SK_Arvotut,X
    PHX
-   DEX
    DEX
    BMI .uusi
    CMP.L SK_Arvotut,X
    BNE -
    PLX
    BRA .uudestaan
  .uusi:
    ASL #2
    ADC.L SK_Lista
    TAX
    LDA.L !SK_Pankki+4,X          ; tasoja
    TAY
    LDA.L !SK_Pankki+2,X          ; ensimmäinen huone
    PHA
    JSR SK_Arvo
    JSR SK_Jaannos
    CLC
    ADC 1,S
    PLX
    PLX
    STA.L SK_Huoneet,X
    INX
    INX
    CPX.W #!SK_Huoneita*2
    BCC .huone
    RTS

; === Suoritus ================================================================

; Kuva on pimeä. Kutsu: TG_ListastaHuoneeseen, kun sekoituksen sivu on auki.
SK_Aloita:
    JSR SK_ArvoHuoneet
    LDA.W #$0000
    STA.L SK_Vuoro
    STA.L TG_LoppuOsa
    INC
    STA.L SK_Kaynnissa
    LDA.L SK_Huoneet
    LDX.W #$0000
    JML TG_AloitaListalta

; A = seuraavan huoneen numero tai !TG_Listaan. X muuttuu.
SK_Seuraava:
    LDA.L SK_Vuoro
    INC
    CMP.W #!SK_Huoneita
    BCS .listaan
    STA.L SK_Vuoro
    ASL
    TAX
    LDA.L SK_Huoneet,X
    RTL
  .listaan:
    LDA.W #!TG_Listaan
    RTL

; Samus koskee oveen. Vain eteenpäin, ja vasta, kun huone on läpäisty. Palauttaa C = 1 ja A = kohde, tai C = 0.
SK_Ovi:
    LDX.W CurrentBlockIndex
    LDA.L BTS,X
    AND.W #$007F
    BNE .takaisin
    LDA.L TG_Maalissa
    BEQ .kesken
    LDA.L TG_Siirto                             ; vuoro vaihtuu vain kerran
    BNE .ei
    JSL SK_Seuraava
    SEC
    RTS
  .takaisin:
    LDA.W #SK_Tekstit_eiTakaisin
    BRA +
  .kesken:
    LDA.W #SK_Tekstit_eiViela
+   PHB
    PHK
    PLB
    JSL TG_Palaute
    PLB
  .ei:
    CLC
    RTS

; Huone on läpäisty. Kutsu: TG_MaaliSaavutettu.
SK_Maali:
    LDA.L TG_Malli
    BNE .paluu
    LDA.L SK_Vuoro
    CMP.W #!SK_Huoneita-1
    BNE .paluu
    LDA.L TG_LoppuKello
    CMP.W #$0001
    BNE .paluu
    INC
    STA.L TG_LoppuKello
    JSR TG_OnkoApuja
    BNE .paluu
    JSR SK_TallennaAika
    BCC .paluu
    LDA.W #$0002
    STA.L TG_Maalissa
  .paluu:
    RTS

; Vapaan tason suoritus onnistui. Siellä ei ole maalia, joten yksi onnistuminen avaa oven. Kutsu: TG_PutkiKasvaa.
; Ovelle voi olla matkaa, joten CLEAR ei jää peittämään sitä. Viimeisessä huoneessa se on koko sekoituksen tulos ja jää näkyviin.
SK_VapaaOnnistui:
    LDA.L TG_Malli
    BNE .paluu
    LDA.L TG_Kesken
    BEQ .paluu
    JSR TG_OnkoPomo                             ; Kraidin vapaa taso (kraidquick_1) läpäistään vasta kaadosta
    BEQ .paluu
    JSL TG_MaaliSaavutettu
    LDA.L SK_Vuoro
    CMP.W #!SK_Huoneita-1
    BCS .paluu
    LDA.W #!SK_PaneelinKesto
    STA.L SK_PaneeliAika
  .paluu:
    RTS

; Joka ruudulla pelin aikana. Kutsu: TG_Naytto.
SK_PaneeliPois:
    LDA.L SK_PaneeliAika
    BEQ .paluu
    LDA.L TG_Maalissa                           ; uusi yritys tai huone: paneelissa on jo muuta
    BEQ +
    LDA.L SK_PaneeliAika
    DEC
    BNE +
    JSR TG_TyhjennaPaneeli
    LDA.W #$0000
+   STA.L SK_PaneeliAika
  .paluu:
    RTS

; Maalin paneelin toinen rivi: monesko huone tai koko sekoituksen ennätys. DB = $B8.
SK_MaaliTeksti:
    LDA.L SK_Vuoro
    CMP.W #!SK_Huoneita-1
    BCC .huone
    LDA.L TG_Maalissa
    CMP.W #$0002
    BEQ SK_HuoneTeksti_paluu                                  ; NEW BEST! on jo piirretty
    JSR TG_OnkoApuja
    BNE .eiEnnatysta
    JSR SK_Ennatys
    PHA
    LDA.W #TG_Tekstit_paras
    LDX.W #TG_Paikka(12,9)
    JSR TG_OmaTeksti
    PLA
    LDX.W #TG_Paikka(12,15)
    JMP TG_PiirraAika
  .eiEnnatysta:
    LDA.W #TG_Tekstit_eiEnnatysta
    LDX.W #TG_Paikka(12,11)
    JMP TG_OmaTeksti
  .huone:
    LDX.W #TG_Paikka(12,10)
; X = kohta. "ROOM 3 OF 10". Kutsu myös: TG_NaytaOhje.
SK_HuoneTeksti:
    LDA.L SK_Vuoro
    CMP.W #!SK_Huoneita-1
    BCC +
    DEX                                         ; merkin pidempi: oikea reuna pysyy paikallaan
    DEX
    LDA.W #SK_Tekstit_viimeinen
    JMP TG_OmaTeksti
+   PHX
    LDA.W #SK_Tekstit_huone
    JSR TG_OmaTeksti
    PLA
    CLC
    ADC.W #5*2
    TAX
    LDA.L SK_Vuoro
    INC
    ASL
    TAY
    LDA.W BR_Numerot_laatat,Y
    STA.L TG_Rivit,X
  .paluu:
    RTS

; === Ennätykset ==============================================================

SK_LueEnnatykset:
    LDX.W #!SK_PaikatKoko-2
-   LDA.L !Seka_SRAM_Alku+6,X
    STA.L SK_Paikat,X
    DEX
    DEX
    BPL -
    LDA.L !Seka_SRAM_Alku
    CMP.W #!SK_Tunnus
    BNE .tyhja
    LDA.L !Seka_SRAM_Alku+2
    CMP.W #!SK_TaulukkoTunniste
    BNE .tyhja
    JSR SK_Summa
    CMP.L !Seka_SRAM_Alku+4
    BEQ .paluu
  .tyhja:
    LDX.W #!SK_PaikatKoko-2
    LDA.W #$0000
-   STA.L SK_Paikat,X
    DEX
    DEX
    BPL -
  .paluu:
    RTS

SK_Summa:
    LDX.W #!SK_PaikatKoko-2
    LDA.W #$5A17
-   ASL
    ADC.W #$0000
    EOR.L SK_Paikat,X
    DEX
    DEX
    BPL -
    RTS

; Palauttaa A = koodin, kirjaimen ja vaikeuden ennätys ja X = sen kohta. Ei ennätystä: A = 0, Z = 1 ja X = viimeinen kohta.
SK_Ennatys:
    JSR SK_LaskeAvain
    LDX.W #$0000
-   LDA.L SK_Paikat,X
    CMP.L SK_Avain
    BNE +
    LDA.L SK_Paikat+2,X
    CMP.L SK_Kirjain
    BEQ .loytyi
+   INX #6
    CPX.W #!SK_PaikatKoko
    BCC -
    LDX.W #!SK_PaikatKoko-6
    LDA.W #$0000
    RTS
  .loytyi:
    LDA.L SK_Paikat+4,X
    RTS

; Kellon aika on uusi ennätys: C = 1. Uusin tulee ensimmäiseksi, ja vanhin putoaa pois.
SK_TallennaAika:
    JSR SK_Ennatys
    BEQ .uusi
    CMP.L TG_Aika
    BEQ .ei
    BCS .uusi
  .ei:
    CLC
    RTS
  .uusi:
    TXA
    BEQ .kirjoita
-   LDA.L SK_Paikat-6,X
    STA.L SK_Paikat,X
    LDA.L SK_Paikat-4,X
    STA.L SK_Paikat+2,X
    LDA.L SK_Paikat-2,X
    STA.L SK_Paikat+4,X
    DEX #6
    BNE -
  .kirjoita:
    LDA.L SK_Avain
    STA.L SK_Paikat
    LDA.L SK_Kirjain
    STA.L SK_Paikat+2
    LDA.L TG_Aika
    STA.L SK_Paikat+4
    LDX.W #!SK_PaikatKoko-2
-   LDA.L SK_Paikat,X
    STA.L !Seka_SRAM_Alku+6,X
    DEX
    DEX
    BPL -
    JSR SK_Summa
    STA.L !Seka_SRAM_Alku+4
    LDA.W #!SK_TaulukkoTunniste
    STA.L !Seka_SRAM_Alku+2
    LDA.W #!SK_Tunnus
    STA.L !Seka_SRAM_Alku
    SEC
    RTS

SK_Vaikeudet:
    dw .helpot, .keski, .kaikki
  .helpot: db "1-2 EASY",0
  .keski:  db "1-4 MEDIUM",0
  .kaikki: db "ALL",0
SK_Selitteet:                                   ; samassa järjestyksessä kuin rivit, ja koodin muuttaminen
    dw .aloita, .tasot, .koodi, .arvo, .muokkaus
  .aloita:   db "TEN ROOMS ON ONE CLOCK.",0
  .tasot:    db "WHICH LEVELS CAN COME UP.",0
  .koodi:    db "SAME CODE GIVES SAME ROOMS.",0
  .arvo:     db "PICK A RANDOM CODE.",0
  .muokkaus: db "ARROWS CHANGE. A IS OK.",0
SK_Tekstit:
  .otsikko:  db "ROOM MIX",0
  .aloita:   db "START",0
  .tasot:    db "LEVELS",0
  .koodi:    db "CODE",0
  .arvo:     db "NEW CODE",0
  .paras:    db "BEST TIME",0
  .eiEnnatysta: db "NO RECORD YET",0
  .apuja:    db "SLOW OR CUSTOM. NO RECORDS.",0
  .rivi:     db "ROOM MIX",0
  .riviArvo: db "10 ROOMS",0
  .huone:    db "ROOM   OF 10",0
  .viimeinen: db "ROOM 10 OF 10",0
  .eiViela:  db "CLEAR THE ROOM FIRST",0
  .eiTakaisin: db "NO WAY BACK IN A MIX",0

