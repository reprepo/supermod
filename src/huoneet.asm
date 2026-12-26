; Uudet huoneet. Kentät pakkaa tyokalut/huoneet.py rakennuskansioon, josta incbin löytää ne pelkällä nimellä.
;
; Huoneet: Huone_Aloitus -> (pomo) -> Huone_Halli -> ... -> Huone_Kaytava -> Huone_Tulos.
; Jokaisessa huoneessa kuljetaan vasemmalta oikealle. Vasen ovi sulkeutuu harmaaksi eikä aukea.
; Halli valitsee tilansa voitettujen pomojen määrästä (!Huone_Voitot) latauksen aikana.
; Valo: huoneen setup-ASM himmentää laataston paletit 4-6, ja main-ASM voi muuttaa kirkkautta. Samus, HUD, ovet,
; Chozo-patsas ja Tourianin punaiset lamput ovat muissa paleteissa, joten ne pysyvät kirkkaina.

!Huone_Voitot = BR_Pomo         ; voitettujen pomojen määrä, hallissa 1-9

!Valo_Taysi = 16
!Tulos_Musiikki = $0C          ; Craterian teema: ladataan oven aikana, soitetaan vasta, kun valo palaa
!Tulos_Kappale = 5
!Valo_Koko = $0060              ; paletit 4-6 tavuina
!Valo_Siirto = $0080            ; paletin 4 kohta palettimuistissa
!EiVihollisia = EnemyPopulations_CrateriaMap
!EiVihollisjoukkoa = EnemySets_Draygon_1_MotherBrain_2

macro HuoneenOtsikko(nimi, kartta, numero, karttaX, ovet)
    db <numero>, $00                    ; huoneen numero, alue Crateria
    db <karttaX>, $1D                   ; paikka kartalla: tyhjä alareuna
    db !Leveys_<kartta>, !Korkeus_<kartta>
    db $70, $A0, $00
    dw <ovet>
endmacro

macro HuoneenTila(kartta, musiikki, kappale, main, plmt, setup)
    dl Kentta_<kartta>
    db !Laatasto_<kartta>, <musiikki>, <kappale>
    dw FX_EiMitaan, !EiVihollisia, !EiVihollisjoukkoa
    db $00, $00                         ; tausta tulee kentästä ja kulkee kentän tahdissa
    dw $0000, $0000, <main>, <plmt>, $0000, <setup>
endmacro

macro Ovi(kohde, suunta, x, y, ruutuX, ruutuY)
    dw <kohde>
    db $40, <suunta>, <x>, <y>, <ruutuX>, <ruutuY>    ; $40: alue voi vaihtua, joten kartta tallennetaan ja ladataan
    dw $8000, $0000
endmacro

; --- Pakatut kentät -----------------------------------------------------------
org !ROM_Huoneet_CE_Alku
incsrc "huoneet_kentat.asm"
warnpc !ROM_Huoneet_CE_Loppu+1

; --- Ovet ja FX ---------------------------------------------------------------
org !ROM_Huoneet_83_Alku

; Sisääntulot, suunta 4 = oikealle ja ovi sulkeutuu perässä
Ovi_HuoneHalli:     %Ovi(Huone_Halli, 4, $01, $06, 0, 0)
Ovi_HuoneKaytava:   %Ovi(Huone_Kaytava, 4, $01, $06, 0, 0)
Ovi_HuoneTulos:   %Ovi(Huone_Tulos, 4, $01, $06, 0, 0)

; Ulosmenot. Boss rushissa kulku.asm valitsee kohteen itse; nämä ovat vain kelvollisia oletuksia.
Ovi_AloitusUlos: %Ovi(Huone_Halli, 4, $01, $06, 0, 0)
Ovi_HalliUlos:   %Ovi(Huone_Kaytava, 4, $01, $06, 0, 0)
Ovi_KaytavaUlos: %Ovi(Huone_Tulos, 4, $01, $06, 0, 0)

FX_EiMitaan:
    dw $FFFF
warnpc !ROM_Huoneet_83_Loppu+1

; --- Huoneiden otsikot --------------------------------------------------------
org !ROM_Huoneet_8F_Alku

Huone_Aloitus:
    %HuoneenOtsikko(Aloitus, aloitus, $F0, $02, Ovet_Aloitus)
    dw Use_StatePointer_inX
    %HuoneenTila(aloitus, $00, 0, $0000, PLM_EiMitaan, SetupASM_Aloitus)

Huone_Halli:
    %HuoneenOtsikko(Halli, halli_1, $F1, $04, Ovet_Halli)
    dw TilanValinta_Halli
Tila_Halli_1:
    %HuoneenTila(halli_1, $30, 6, $0000, PLM_VasenOviKiinni, SetupASM_Halli)
Tila_Halli_2:
    %HuoneenTila(halli_2, $30, 6, MainASM_Halli_Valkynta, PLM_VasenOviKiinni, SetupASM_Halli)
Tila_Halli_3:
    %HuoneenTila(halli_3, $30, 5, $0000, PLM_VasenOviKiinni, SetupASM_Halli)
Tila_Halli_4:
    %HuoneenTila(halli_4, $00, 0, $0000, PLM_VasenOviKiinni, SetupASM_HalliHiljaa)

Huone_Kaytava:
    %HuoneenOtsikko(Kaytava, kaytava, $F2, $07, Ovet_Kaytava)
    dw Use_StatePointer_inX
    %HuoneenTila(kaytava, $00, 0, MainASM_Kaytava, PLM_VasenOviKiinni, SetupASM_Kaytava)

Huone_Tulos:
    %HuoneenOtsikko(Tulos, tulos, $F3, $0C, Ovet_Tulos)
    dw Use_StatePointer_inX
    %HuoneenTila(tulos, !Tulos_Musiikki, 0, MainASM_Tulos, PLM_VasenOviKiinni, SetupASM_Tulos)

; Ovilistat: järjestys on kartan ovi-rivien ovinumero.
Ovet_Aloitus:
    dw Ovi_AloitusUlos
Ovet_Halli:
    dw Ovi_HalliUlos, Ovi_HalliUlos
Ovet_Kaytava:
    dw Ovi_KaytavaUlos, Ovi_KaytavaUlos
Ovet_Tulos:
    dw Ovi_HuoneTulos
Ovet_Loppu:

; Kartan oven numero ei saa osoittaa listan yli.
assert !Ovia_aloitus <= (Ovet_Halli-Ovet_Aloitus)/2, "aloitus.txt: oven numeroa ei ole listassa Ovet_Aloitus"
assert !Ovia_halli_1 <= (Ovet_Kaytava-Ovet_Halli)/2, "halli_1.txt: oven numeroa ei ole listassa Ovet_Halli"
assert !Ovia_halli_2 <= (Ovet_Kaytava-Ovet_Halli)/2, "halli_2.txt: oven numeroa ei ole listassa Ovet_Halli"
assert !Ovia_halli_3 <= (Ovet_Kaytava-Ovet_Halli)/2, "halli_3.txt: oven numeroa ei ole listassa Ovet_Halli"
assert !Ovia_halli_4 <= (Ovet_Kaytava-Ovet_Halli)/2, "halli_4.txt: oven numeroa ei ole listassa Ovet_Halli"
assert !Ovia_kaytava <= (Ovet_Tulos-Ovet_Kaytava)/2, "kaytava.txt: oven numeroa ei ole listassa Ovet_Kaytava"
assert !Ovia_tulos <= (Ovet_Loppu-Ovet_Tulos)/2, "tulos.txt: oven numeroa ei ole listassa Ovet_Tulos"

PLM_VasenOviKiinni:
    dw PLMEntries_greyDoorFacingRight : db $01, $06 : dw $9000   ; $90: ei aukea koskaan
PLM_EiMitaan:
    dw $0000

; Huoneen tilan valinta: hyppy tilankäsittelijästä, X = seuraava tavu otsikossa. Tila valitaan aina.
TilanValinta_Halli:
    JSL Huone_HallinVaihe
    LDA.W .tilat,X
    TAX
    JMP.W Use_StatePointer_inX

  .tilat:
    dw Tila_Halli_1, Tila_Halli_2, Tila_Halli_3, Tila_Halli_4

SetupASM_Aloitus:
    JSR HiljennaMusiikki
    LDA.W #5
    BRA AsetaValo

SetupASM_HalliHiljaa:
    JSR HiljennaMusiikki
SetupASM_Halli:
    JSL Huone_HallinValo
    BRA AsetaValo

SetupASM_Kaytava:
    JSR HiljennaMusiikki
    LDA.W #10
    BRA AsetaValo

SetupASM_Tulos:
    JSR HiljennaMusiikki
    LDA.W #4
AsetaValo:
    JSL Huone_AlustaValo
    RTS

HiljennaMusiikki:
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTS

MainASM_Halli_Valkynta:
    JSL Huone_Valo_Valkynta
    RTS

MainASM_Kaytava:
    JSL Huone_Valo_Kaytava
    RTS

MainASM_Tulos:
    JSL Huone_Valo_Tulos
    RTS
warnpc !ROM_Huoneet_8F_Loppu+1

; --- Valo ---------------------------------------------------------------------
org !ROM_Huoneet_B8_Alku

; Palauttaa A = voitot rajattuna välille 1-9.
Huone_RajatutVoitot:
    LDA.L !Huone_Voitot
    BNE +
    INC
+   CMP.W #10
    BCC +
    LDA.W #9
+   RTS

; Palauttaa X = hallin vaihe 0-3 kertaa 2.
Huone_HallinVaihe:
    JSR Huone_RajatutVoitot
    TAX
    LDA.L .vaiheet,X
    AND.W #$00FF
    TAX
    RTL

  .vaiheet:                     ; voitot 0-9
    db 0, 0,0, 2,2, 4,4,4, 6,6

; Palauttaa A = hallin perusvalo. Valo laskee joka voitolla, ja pimeä laatasto alkaa vaiheesta 3.
Huone_HallinValo:
    JSR Huone_RajatutVoitot
    TAX
    LDA.L .valot,X
    AND.W #$00FF
    RTL

  .valot:                       ; voitot 0-9
    db 16, 16,14, 13,11, 15,13,11, 11,8

; Ottaa laataston värit talteen ja asettaa huoneen alkukirkkauden A (0-16) ennen häivytystä.
Huone_AlustaValo:
    PHA
    LDA.W #$0000
    STA.L Huone_Laskuri
    LDX.W #!Valo_Koko-2
  .talteen:
    LDA.L TargetPalettes_BGP0+!Valo_Siirto,X
    STA.L Huone_Varit,X
    DEX
    DEX
    BPL .talteen
    PLA
    STA.L Huone_ValoNyt
    JSR Huone_TeeTaulu
    LDX.W #!Valo_Koko-2
  .vari:
    JSR Huone_HimmennaVari
    STA.L TargetPalettes_BGP0+!Valo_Siirto,X
    DEX
    DEX
    BPL .vari
    RTL

; Vaihtaa kirkkauden kesken pelin. A = kirkkaus 0-16, säilyy. Laskee paletin vain, kun arvo muuttuu.
Huone_AsetaKirkkaus:
    CMP.L Huone_ValoNyt
    BEQ .valmis
    STA.L Huone_ValoNyt
    PHA
    JSR Huone_TeeTaulu
    LDX.W #!Valo_Koko-2
  .vari:
    JSR Huone_HimmennaVari
    STA.L Palettes+!Valo_Siirto,X
    DEX
    DEX
    BPL .vari
    PLA
  .valmis:
    RTS

; Huone_ValoTaulu[i] = i * A / 16, kun i = 0-31.
Huone_TeeTaulu:
    STA.B DP_Temp12
    STZ.B DP_Temp14
    LDX.W #$0000
  .silmukka:
    LDA.B DP_Temp14
    LSR #4
    STA.L Huone_ValoTaulu,X
    LDA.B DP_Temp14
    CLC
    ADC.B DP_Temp12
    STA.B DP_Temp14
    INX
    INX
    CPX.W #$0040
    BNE .silmukka
    RTS

; Palauttaa A = Huone_Varit[X] himmennettynä taulun mukaan. X säilyy.
Huone_HimmennaVari:
    PHX
    LDA.L Huone_Varit,X
    STA.B DP_Temp12
    AND.W #$001F
    ASL
    TAX
    LDA.L Huone_ValoTaulu,X
    STA.B DP_Temp14
    LDA.B DP_Temp12
    LSR #4
    AND.W #$003E
    TAX
    LDA.L Huone_ValoTaulu,X
    ASL #5
    TSB.B DP_Temp14
    LDA.B DP_Temp13
    LSR
    AND.W #$003E
    TAX
    LDA.L Huone_ValoTaulu,X
    XBA
    ASL
    ASL
    ORA.B DP_Temp14
    PLX
    RTS

; Halli 4 voitolla: virta pätkii noin neljän sekunnin välein, juuri ennen kuin se katkeaa. 3 voitolla valo on tasainen.
; Enintään kaksi himmennystä peräkkäin: nopeampi välkyntä olisi vaarallista valoherkille.
Huone_Valo_Valkynta:
    LDA.L !Huone_Voitot
    CMP.W #4
    BNE .tasainen
    LDA.L Huone_Laskuri
    INC
    AND.W #$00FF
    STA.L Huone_Laskuri
    SEC
    SBC.W #$00C0
    CMP.W #18
    BCS .tasainen
    LSR
    TAX
    LDA.L .katkot,X
    AND.W #$00FF
    BRA .aseta
  .tasainen:
    JSL Huone_HallinValo
  .aseta:
    JSR Huone_AsetaKirkkaus
    RTL

  .katkot:                      ; kirkkaus kahden ruudun välein
    db 7,7,7, 11,11,11,11, 8,8

; Viimeinen käytävä: valo sammuu kameran edetessä, 10 -> 7 -> 5 -> 3.
Huone_Valo_Kaytava:
    LDA.W Layer1XPosition
    ASL
    ASL
    XBA
    AND.W #$000F
    TAX
    LDA.L .portaat,X
    AND.W #$00FF
    JSR Huone_AsetaKirkkaus
    RTL

  .portaat:                     ; kameran x 64 pikselin välein, enintään 768
    db 10,9,8,8, 7,7,6,6, 5,5,4,4, 3,3,3,3

; Tuloshuone: kun Samus on huoneen keskellä, valo palaa kahdessa sekunnissa ja jää päälle.
; BR_Valmis = 2 kertoo silloin valikko.asm:lle, että tulokset saa näyttää.
Huone_Valo_Tulos:
    LDA.L Huone_ValoNyt
    CMP.W #!Valo_Taysi
    BCS .valmis
    LDA.L Huone_Laskuri
    BNE .nousee
    LDA.W SamusXPosition
    CMP.W #$0070
    BCC .valmis
    LDA.W #!Tulos_Kappale
    JSL QueueMusicDataOrTrack_8FrameDelay
    LDA.W #$0000
  .nousee:
    INC
    CMP.W #10
    BCC .odota
    LDA.L Huone_ValoNyt
    INC
    JSR Huone_AsetaKirkkaus
    CMP.W #!Valo_Taysi
    BNE +
    LDA.W #2
    STA.L BR_Valmis
+   LDA.W #1
  .odota:
    STA.L Huone_Laskuri
  .valmis:
    RTL
warnpc !ROM_Huoneet_B8_Loppu+1
