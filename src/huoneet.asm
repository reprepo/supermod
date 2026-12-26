; Uudet huoneet. Kentät pakkaa tyokalut/huoneet.py rakennuskansioon, josta incbin löytää ne pelkällä nimellä.
;
; Huoneet: Huone_Aloitus -> (pomo) -> Huone_Halli -> ... -> Huone_Kaytava -> Huone_Tulos.
; Jokaisessa huoneessa kuljetaan vasemmalta oikealle. Vasen ovi sulkeutuu harmaaksi eikä aukea.
; Halli valitsee tilansa voitettujen pomojen määrästä (!Huone_Voitot) latauksen aikana.
; Valo: huoneen setup-ASM himmentää laataston paletit 4-6, ja main-ASM voi muuttaa kirkkautta. Samus, HUD, ovet,
; Chozo-patsas ja Tourianin punaiset lamput ovat muissa paleteissa, joten ne pysyvät kirkkaina.

!Huone_Voitot = BR_Pomo         ; voitettujen pomojen määrä, hallissa 1-9

; Samuksen paikka huoneen sisällä, kun hän on tullut vasemmasta ovesta (seisoo ovilaatikon korkeudella).
!Huone_OviX = $0030
!Huone_OviY = $008B
; Kierroksen aloituspaikka LoadStations-taulukon muodossa.
!Huone_AlkuRuutuX = $0000
!Huone_AlkuRuutuY = $0000
!Huone_AlkuSamusY = $00BB
!Huone_AlkuSamusX = $0010       ; ruudun keskeltä

!Valo_Taysi = 16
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
    db $00, <suunta>, <x>, <y>, <ruutuX>, <ruutuY>
    dw $8000, $0000
endmacro

; --- Pakatut kentät -----------------------------------------------------------
org !ROM_Huoneet_CE_Alku
incsrc "huoneet_kentat.asm"
warnpc !ROM_Huoneet_CE_Loppu+1

; --- Ovet ja FX ---------------------------------------------------------------
org !ROM_Huoneet_83_Alku

; Sisääntulot, suunta 4 = oikealle ja ovi sulkeutuu perässä
Ovi_Halliin:     %Ovi(Huone_Halli, 4, $01, $06, 0, 0)
Ovi_Kaytavaan:   %Ovi(Huone_Kaytava, 4, $01, $06, 0, 0)
Ovi_Tulokseen:   %Ovi(Huone_Tulos, 4, $01, $06, 0, 0)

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
    %HuoneenTila(aloitus, $24, 3, MainASM_Aloitus, PLM_EiMitaan, SetupASM_Aloitus)

Huone_Halli:
    %HuoneenOtsikko(Halli, halli_1, $F1, $04, Ovet_Halli)
    dw TilanValinta_Halli
Tila_Halli_1:
    %HuoneenTila(halli_1, $30, 6, $0000, PLM_VasenOviKiinni, SetupASM_Halli)
Tila_Halli_2:
    %HuoneenTila(halli_2, $30, 5, MainASM_Halli_Valkynta, PLM_VasenOviKiinni, SetupASM_Halli)
Tila_Halli_3:
    %HuoneenTila(halli_3, $30, 3, $0000, PLM_VasenOviKiinni, SetupASM_Halli)
Tila_Halli_4:
    %HuoneenTila(halli_4, $00, 0, MainASM_Halli_Hengitys, PLM_VasenOviKiinni, SetupASM_HalliHiljaa)

Huone_Kaytava:
    %HuoneenOtsikko(Kaytava, kaytava, $F2, $07, Ovet_Kaytava)
    dw Use_StatePointer_inX
    %HuoneenTila(kaytava, $00, 0, MainASM_Kaytava, PLM_VasenOviKiinni, SetupASM_Kaytava)

Huone_Tulos:
    %HuoneenOtsikko(Tulos, tulos, $F3, $0C, Ovet_Tulos)
    dw Use_StatePointer_inX
    %HuoneenTila(tulos, $0C, 5, MainASM_Tulos, PLM_VasenOviKiinni, SetupASM_Tulos)

; Ovilistat: järjestys on kartan ovi-rivien ovinumero.
Ovet_Aloitus:
    dw Ovi_AloitusUlos
Ovet_Halli:
    dw Ovi_HalliUlos, Ovi_HalliUlos
Ovet_Kaytava:
    dw Ovi_KaytavaUlos, Ovi_KaytavaUlos
Ovet_Tulos:
    dw Ovi_Tulokseen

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
    LDA.W #7
    BRA AsetaValo

SetupASM_HalliHiljaa:
    JSR HiljennaMusiikki
SetupASM_Halli:
    JSL Huone_HallinValo
    BRA AsetaValo

SetupASM_Kaytava:
    JSR HiljennaMusiikki
    LDA.W #14
    BRA AsetaValo

SetupASM_Tulos:
    LDA.W #2
AsetaValo:
    JSL Huone_AlustaValo
    RTS

HiljennaMusiikki:
    LDA.W #$0000
    JSL QueueMusicDataOrTrack_8FrameDelay
    RTS

MainASM_Aloitus:
    JSL Huone_Valo_Aloitus
    RTS

MainASM_Halli_Valkynta:
    JSL Huone_Valo_Valkynta
    RTS

MainASM_Halli_Hengitys:
    JSL Huone_Valo_Hengitys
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
    db 16, 16,15, 14,12, 16,14,12, 11,8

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

; Vaihtaa kirkkauden kesken pelin. A = kirkkaus 0-16. Laskee paletin vain, kun arvo muuttuu.
Huone_AsetaKirkkaus:
    CMP.L Huone_ValoNyt
    BEQ .valmis
    STA.L Huone_ValoNyt
    JSR Huone_TeeTaulu
    LDX.W #!Valo_Koko-2
  .vari:
    JSR Huone_HimmennaVari
    STA.L Palettes+!Valo_Siirto,X
    DEX
    DEX
    BPL .vari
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

; Kasvattaa huoneen ruutulaskuria ja palauttaa sen A:ssa.
Huone_Laske:
    LDA.L Huone_Laskuri
    INC
    STA.L Huone_Laskuri
    RTS

; Aloituskammio: patsaan valo lepattaa hitaasti.
Huone_Valo_Aloitus:
    JSR Huone_Laske
    LSR #4
    AND.W #$0007
    TAX
    LDA.L .portaat,X
    AND.W #$00FF
    JSR Huone_AsetaKirkkaus
    RTL

  .portaat:
    db 7,7,8,8,7,7,6,6

; Halli, voitot 3-4: virta pätkii noin neljän sekunnin välein, 3 voitolla puolet harvemmin.
Huone_Valo_Valkynta:
    JSR Huone_Laske
    STA.B DP_Temp12
    LDA.L !Huone_Voitot
    CMP.W #4
    LDA.B DP_Temp12
    BCS .tihea
    AND.W #$01FF
    BRA +
  .tihea:
    AND.W #$00FF
+   SEC
    SBC.W #$00C0
    CMP.W #$0020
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
    db 8,5,5,10,12,12,12,12,12,9,4,3,3,5,8,11

; Halli, voitot 8-9: valo nousee ja laskee hitaasti kuin huone hengittäisi.
Huone_Valo_Hengitys:
    JSR Huone_Laske
    LSR #4
    AND.W #$000F
    TAX
    LDA.L .portaat,X
    AND.W #$00FF
    STA.B DP_Temp12
    JSL Huone_HallinValo
    SEC
    SBC.B DP_Temp12
    JSR Huone_AsetaKirkkaus
    RTL

  .portaat:
    db 0,0,0,1,1,2,3,3,4,4,4,3,3,2,1,1

; Viimeinen käytävä: valo sammuu Samuksen edetessä, porras joka neljännesruudulla.
Huone_Valo_Kaytava:
    LDA.W SamusXPosition
    ASL
    ASL
    XBA
    AND.W #$000F
    TAX
    LDA.L .portaat,X
    AND.W #$00FF
    JSR Huone_AsetaKirkkaus
    RTL

  .portaat:
    db 14,14,13,12, 11,10,9,8, 7,6,5,4, 3,3,2,2

; Tuloshuone: valo palaa hitaasti sekunnin pimeyden jälkeen ja jää päälle.
Huone_Valo_Tulos:
    LDA.L Huone_ValoNyt
    CMP.W #!Valo_Taysi
    BCS .valmis
    JSR Huone_Laske
    SEC
    SBC.W #60
    BCC .valmis
    LSR #3
    CLC
    ADC.W #2
    JSR Huone_AsetaKirkkaus
  .valmis:
    RTL
warnpc !ROM_Huoneet_B8_Loppu+1
