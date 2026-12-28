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

; Valinta: kolme esinettä jalustoilla (BR_Valinta = 1). Esine valitaan seisomalla hetki paikallaan sen jalustalla: pelkkä
; kosketus valitsisi vahingossa, kun pelaaja hyppii huoneen läpi.
!Valinta_X1 = 14
!Valinta_X2 = 18
!Valinta_X3 = 22
!Valinta_Y = 7                  ; esineen rivi, lattia on rivillä 12
!Valinta_Rivi = $0040           ; hallin yksi rivi kentässä tavuina
!Valinta_Viive = 12             ; ruutuja, jotka Samuksen on seistävä jalustalla

; --- Pakatut kentät -----------------------------------------------------------
org !ROM_Huoneet_CE_Alku
incsrc "huoneet_kentat.asm"
warnpc !ROM_Huoneet_CE_Loppu+1

; --- Ovet ja FX ---------------------------------------------------------------
org !ROM_Huoneet_83_Alku

; Makro on tiedostossa kulku/pomot.asm. Suunta 4 = oikealle ja ovi sulkeutuu perässä
Ovi_HuoneHalli:   %BR_Ovi(Huone_Halli, 4, $01, $06, 0, 0, 0)
Ovi_HuoneKaytava: %BR_Ovi(Huone_Kaytava, 4, $01, $06, 0, 0, 0)
Ovi_HuoneTulos:   %BR_Ovi(Huone_Tulos, 4, $01, $06, 0, 0, 0)

FX_EiMitaan:
    dw $FFFF
    fillbyte $FF : fill 14
    ; Mother Brainin alustus lataa luettelon toisen tietueen katsomatta, onko sitä. Harjoitushuoneissa se on tämä: ei efektiä.
    dw $0000, $FFFF, $FFFF, $0000
    db $00, $00, $02, $02, $00, $00, $00, $00
warnpc !ROM_Huoneet_83_Loppu+1

; --- Huoneiden otsikot --------------------------------------------------------
org !ROM_Huoneet_8F_Alku

Huone_Aloitus:
    %HuoneenOtsikko(Aloitus, aloitus, $F0, $02, Ovet_Aloitus)
    dw Use_StatePointer_inX
Tila_Aloitus:                           ; myös harjoitushuoneen tila latauksen jälkeen (tg/pohja.asm)
    %HuoneenTila(aloitus, $00, 0, $0000, PLM_EiMitaan, SetupASM_Aloitus)

Huone_Halli:
    %HuoneenOtsikko(Halli, halli_1, $F1, $04, Ovet_Halli)
    dw TilanValinta_Halli
Tila_Halli_1:
    %HuoneenTila(halli_1, $30, 6, MainASM_Halli, PLM_Halli, SetupASM_Halli)
Tila_Halli_2:
    %HuoneenTila(halli_2, $30, 6, MainASM_Halli_Valkynta, PLM_Halli, SetupASM_Halli)
Tila_Halli_3:
    %HuoneenTila(halli_3, $30, 5, MainASM_Halli, PLM_Halli, SetupASM_Halli)
Tila_Halli_4:
    %HuoneenTila(halli_4, $00, 0, MainASM_Halli, PLM_Halli, SetupASM_HalliHiljaa)

Huone_Kaytava:
    %HuoneenOtsikko(Kaytava, kaytava, $F2, $07, Ovet_Kaytava)
    dw Use_StatePointer_inX
    %HuoneenTila(kaytava, $00, 0, MainASM_Kaytava, PLM_VasenOviKiinni, SetupASM_Kaytava)

Huone_Tulos:
    %HuoneenOtsikko(Tulos, tulos, $F3, $0C, Ovet_Tulos)
    dw Use_StatePointer_inX
    %HuoneenTila(tulos, !Tulos_Musiikki, 0, MainASM_Tulos, PLM_VasenOviKiinni, SetupASM_Tulos)

; Ovilistat: järjestys on kartan ovi-rivien ovinumero. Boss rushissa kulku/ovet.asm valitsee kohteen itse, ja listasta
; käytetään vain suuntaa.
Ovet_Aloitus:
    dw Ovi_HuoneHalli
Ovet_Halli:
    dw Ovi_HuoneKaytava, Ovi_HuoneKaytava
Ovet_Kaytava:
    dw Ovi_HuoneTulos, Ovi_HuoneTulos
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

PLM_Halli:                      ; valinnan jalustat poistavat itsensä, jos hallissa ei ole valintaa
    dw PLM_Valinta_Energia  : db !Valinta_X1, !Valinta_Y : dw 1
    dw PLM_Valinta_Ammukset : db !Valinta_X2, !Valinta_Y : dw 2
    dw PLM_Valinta_Kyky     : db !Valinta_X3, !Valinta_Y : dw 3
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
MainASM_Halli:
    JSL Huone_ValintaNimet
    RTS

MainASM_Kaytava:
    JSL Huone_Valo_Kaytava
    RTS

MainASM_Tulos:
    JSL Huone_Valo_Tulos
    RTS
warnpc !ROM_Huoneet_8F_Loppu+1

; --- Valinnan jalustat ja esineet ----------------------------------------------
org !ROM_Huoneet_84_Alku

; PLM:n argumentti on valinnan numero: 1 = energia, 2 = ammukset, 3 = kyky (sama kuin BR_Valitse).
PLM_Valinta_Energia:
    dw Setup_Valinta, Lista_Valinta_Energia
PLM_Valinta_Ammukset:
    dw Setup_Valinta, Lista_Valinta_Ammukset
PLM_Valinta_Kyky:
    dw Setup_Valinta, Lista_Valinta_Kyky

; Kirjoittaa jalustan kenttään ennen kuin huone piirretään. Kansi ja esine ovat paletissa 0, jota hallin himmennys ei koske.
; Pylväs on hallin omia laattoja: se himmenee ja jää Samuksen taakse. Y = PLM.
Setup_Valinta:
    LDA.L BR_Valinta
    CMP.W #1
    BNE .pois
    LDA.W PLM_RoomArgs,Y
    CMP.W #3
    BNE .jalusta
    LDA.L BR_ValintaKyky
    BEQ .pois                   ; ei tarjottavaa kykyä: kolmatta jalustaa ei ole
  .jalusta:
    LDA.W #$0000
    STA.W PLM_Vars,Y
    LDX.W PLM_BlockIndices,Y
    LDA.W #$8057                ; kiinteä kansi, jossa on Chozo-kuvio
    STA.L LevelData+(1*!Valinta_Rivi),X
    LDA.W #$01BF                ; pylvään yläpää, varsi ja jalka: niiden ohi kävellään
    STA.L LevelData+(2*!Valinta_Rivi),X
    LDA.W #$01BD
    STA.L LevelData+(3*!Valinta_Rivi),X
    LDA.W #$019F
    STA.L LevelData+(4*!Valinta_Rivi),X
    LDA.W #$0045                ; sama kuin pelin omissa esineissä: Samus pääsee läpi, eikä ruutu reagoi muuhun
    JMP.W Write_Level_Data_Block_Type_and_BTS
  .pois:
    LDA.W #$0000
    STA.W PLM_IDs,Y
    RTS

Lista_Valinta_Energia:
    dw Instruction_PLM_PreInstruction_inY, EsiOhje_Valinta
  .silmukka:
    dw $0004, DrawInst_EnergyTank_0
    dw $0004, DrawInst_EnergyTank_1
    dw Instruction_PLM_GotoY, .silmukka

macro Valinta_Kuva4(kuva)       ; tankin kaksi ruutua neljästi, 32 ruutua
    dw $0004, <kuva>_0, $0004, <kuva>_1, $0004, <kuva>_0, $0004, <kuva>_1
    dw $0004, <kuva>_0, $0004, <kuva>_1, $0004, <kuva>_0, $0004, <kuva>_1
endmacro

; Ohjus ja superohjus vuorotellen, noin sekunti kumpaakin.
Lista_Valinta_Ammukset:
    dw Instruction_PLM_PreInstruction_inY, EsiOhje_Valinta
  .silmukka:
    %Valinta_Kuva4(DrawInst_MissileTank)
    %Valinta_Kuva4(DrawInst_MissileTank)
    %Valinta_Kuva4(DrawInst_SuperMissileTank)
    %Valinta_Kuva4(DrawInst_SuperMissileTank)
    dw Instruction_PLM_GotoY, .silmukka

Lista_Valinta_Kyky:
    dw Ohje_Valinta_LataaKyky
    dw Instruction_PLM_PreInstruction_inY, EsiOhje_Valinta
  .silmukka:
    dw Instruction_PLM_DrawItemFrame0, Instruction_PLM_DrawItemFrame1
    dw Instruction_PLM_GotoY, .silmukka

Lista_Valinta_Valittu:
    dw Ohje_Valinta_Valitse
    dw Instruction_PLM_GotoY, InstList_PLM_EmptyItem

Lista_Valinta_Katoaa:
    dw $0003, DrawInst_ItemChozoOrb
    dw $0003, DrawInst_ItemOrbBurst
    dw Instruction_PLM_GotoY, InstList_PLM_EmptyItem

; Laskee, kauanko Samus on seissyt jalustalla, ja valitsee sitten esineen. Kun jokin toinen on jo valittu, tämä katoaa:
; PLM:t ajetaan peräkkäin, joten kahta ei voi valita samallakaan ruudulla. X = PLM.
EsiOhje_Valinta:
    LDA.L BR_Valittu
    BNE .katoaa
    LDA.B DP_Controller1Input
    BIT.W #$0300                ; vasen tai oikea: pelaaja on menossa yli
    BNE .poissa
    LDA.W SamusYPosition
    CLC
    ADC.W SamusYRadius
    CMP.W #(!Valinta_Y+1)*16
    BNE .poissa
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_XBlock
    ASL #4
    CLC
    ADC.W #8
    SEC
    SBC.W SamusXPosition
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W SamusXRadius
    BMI .paalla
    CMP.W #8
    BCS .poissa
  .paalla:
    INC.W PLM_Vars,X
    LDA.W PLM_Vars,X
    CMP.W #!Valinta_Viive
    BCC .paluu
    LDA.W #Lista_Valinta_Valittu
    BRA .listaan
  .poissa:
    STZ.W PLM_Vars,X
  .paluu:
    RTS
  .katoaa:
    LDA.W #Lista_Valinta_Katoaa
  .listaan:
    STA.W PLM_InstListPointers,X
    LDA.W #1
    STA.L PLMExtra_InstructionTimers,X
    JMP.W Instruction_PLM_ClearPreInstruction

; Lataa tarjotun kyvyn kuvan ja paletit. Molemmat luetaan pelin oman esineen listasta, jonka ensimmäinen käsky on sama lataus.
Ohje_Valinta_LataaKyky:
    PHY
    LDA.L BR_ValintaKyky
    DEC
    ASL
    TAY
    LDA.W .kyvyt,Y
    INC
    INC
    TAY
    JSR.W Instruction_PLM_LoadItemPLMGFX
    PLY
    RTS

  .kyvyt:                       ; BR_ValintaKyky 1-16
    dw InstList_PLM_MorphBall_0, InstList_PLM_Bombs_0, InstList_PLM_ChargeBeam_0, InstList_PLM_HiJumpBoots_0
    dw InstList_PLM_Spazer_0, InstList_PLM_VariaSuit_0, InstList_PLM_SpeedBooster_0, InstList_PLM_IceBeam_0
    dw InstList_PLM_WaveBeam_0, InstList_PLM_GrappleBeam_0, InstList_PLM_GravitySuit_0, InstList_PLM_SpaceJump_0
    dw InstList_PLM_SpringBall_0, InstList_PLM_PlasmaBeam_0, InstList_PLM_ScrewAttack_0, InstList_PLM_XrayScope_0

; Kyvyn ääni tulee kulun viestiruudusta.
Ohje_Valinta_Valitse:
    LDA.W PLM_RoomArgs,X
    PHA
    JSL BR_Valitse
    PLA
    CMP.W #3
    BEQ .paluu
    INC                         ; 2 = suuri energiapallo, 3 = ohjus
    JSL QueueSound_Lib2_Max1
  .paluu:
    RTS
warnpc !ROM_Huoneet_84_Loppu+1

; --- Valo ---------------------------------------------------------------------
org !ROM_Huoneet_B8_Alku

; Palauttaa A = voitot, enintään 9.
Huone_RajatutVoitot:
    LDA.L !Huone_Voitot
    CMP.W #10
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

; --- Valinnan nimet -----------------------------------------------------------
; Esineiden nimet BG3-kerroksella jalustojen yläpuolella. Kerros kulkee huoneen mukana, mutta toistuu 32 laatan välein, joten
; riville kirjoitetaan joka ruudulla vain ne merkit, jotka ovat kokonaan ruudulla: reunan yli jäävä merkki näkyisi myös
; vastakkaisessa reunassa. Valinnan jälkeen rivi on tyhjä.

!Nimi_VRAM = $5800+(13*$20)     ; juuri esineiden yläpuolella
!Nimi_Nosto = 2                 ; pikseliä ylöspäin
!Nimi_Leveys = 7
!Nimi_Tyhja = $184E             ; tyhjän BG3-kerroksen oma laatta

Huone_ValintaNimet:
    LDA.L BR_Valinta
    BNE .on
    RTL
  .on:
    LDX.W #$003E
    LDA.W #!Nimi_Tyhja
  .tyhjenna:
    STA.L Huone_NimiRivi,X
    DEX
    DEX
    BPL .tyhjenna
    LDA.L BR_Valittu
    BNE .laheta
    LDA.W #(!Valinta_X1*2)-2
    LDX.W #Valinta_Nimet_energia
    JSR .nimi
    LDA.W #(!Valinta_X2*2)-1
    LDX.W #Valinta_Nimet_ammukset
    JSR .nimi
    LDA.L BR_ValintaKyky
    BEQ .laheta
    ASL
    TAX
    LDA.L Valinta_KykyNimet-2,X
    TAX
    LDA.W #(!Valinta_X3*2)-2
    JSR .nimi
  .laheta:
    SEP #$20                    ; sama BG3:n asetus kuin tulosnäytöllä (valikko.asm)
    LDA.B #$5A
    STA.B DP_GameplayBG1TilemapAddrSize
    LDA.B #$04
    TSB.B DP_MainScreenLayers
    REP #$20
    LDA.W Layer1XPosition
    STA.L BG3XPosition
    LDA.W #!Nimi_Nosto
    STA.L BG3YPosition
    LDA.W #$7FFF
    STA.L Palettes_BG3P6FXPrimary
    LDA.W #Huone_NimiRivi>>16
    STA.B DP_Temp14
    LDX.W #Huone_NimiRivi
    LDY.W #$0040
    LDA.W #!Nimi_VRAM
    JSR BR_JonotaRivi
    RTL

; A = nimen ensimmäinen sarake huoneessa (8 pikselin laattoina), X = teksti.
  .nimi:
    STA.B DP_Temp12
    LDA.W Layer1XPosition       ; ensimmäinen kokonaan näkyvä sarake
    CLC
    ADC.W #$0007
    LSR #3
    STA.B DP_Temp14
    LDA.W Layer1XPosition       ; ja niiden määrä: 32, tai 31, kun kamera on laattojen välissä
    LSR #3
    CLC
    ADC.W #$0020
    SEC
    SBC.B DP_Temp14
    STA.B DP_Temp18
    LDA.W #!Nimi_Leveys
    STA.B DP_Temp16
  .merkki:
    LDA.B DP_Temp12
    SEC
    SBC.B DP_Temp14
    CMP.B DP_Temp18
    BCS .ohi                    ; ei ruudulla
    LDA.L $B80000,X
    PHX
    PHA
    LDA.B DP_Temp12
    AND.W #$001F
    ASL
    TAX
    PLA
    STA.L Huone_NimiRivi,X
    PLX
  .ohi:
    INX
    INX
    INC.B DP_Temp12
    DEC.B DP_Temp16
    BNE .merkki
    RTS

; Viestien fontti, paletti 6: huone-efektien paletti, joka on hallissa vapaa, joten väri asetetaan itse valkoiseksi
' ' = !Nimi_Tyhja
'A' = $38E0
'B' = $38E1
'C' = $38E2
'D' = $38E3
'E' = $38E4
'F' = $38E5
'G' = $38E6
'H' = $38E7
'I' = $38E8
'J' = $38E9
'K' = $38EA
'L' = $38EB
'M' = $38EC
'N' = $38ED
'O' = $38EE
'P' = $38EF
'Q' = $38F0
'R' = $38F1
'S' = $38F2
'T' = $38F3
'U' = $38F4
'V' = $38F5
'W' = $38F6
'X' = $38F7
'Y' = $38F8
'Z' = $38F9
'-' = $38CF
Valinta_Nimet:                  ; seitsemän merkkiä, kapeat nimet keskitettyinä
  .energia:  dw "ENERGY "
  .ammukset: dw "AMMO   "
  .morph:    dw " MORPH "
  .bomb:     dw " BOMB  "
  .charge:   dw "CHARGE "
  .hijump:   dw "HI-JUMP"
  .spazer:   dw "SPAZER "
  .varia:    dw " VARIA "
  .speed:    dw " SPEED "
  .ice:      dw "  ICE  "
  .wave:     dw " WAVE  "
  .grapple:  dw "GRAPPLE"
  .gravity:  dw "GRAVITY"
  .space:    dw " SPACE "
  .spring:   dw "SPRING "
  .plasma:   dw "PLASMA "
  .screw:    dw " SCREW "
  .xray:     dw " X-RAY "
cleartable

Valinta_KykyNimet:              ; BR_ValintaKyky 1-16
    dw Valinta_Nimet_morph, Valinta_Nimet_bomb, Valinta_Nimet_charge, Valinta_Nimet_hijump
    dw Valinta_Nimet_spazer, Valinta_Nimet_varia, Valinta_Nimet_speed, Valinta_Nimet_ice
    dw Valinta_Nimet_wave, Valinta_Nimet_grapple, Valinta_Nimet_gravity, Valinta_Nimet_space
    dw Valinta_Nimet_spring, Valinta_Nimet_plasma, Valinta_Nimet_screw, Valinta_Nimet_xray
warnpc !ROM_Huoneet_B8_Loppu+1
