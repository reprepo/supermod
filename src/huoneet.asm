; Uudet huoneet. Kentät pakkaa tyokalut/huoneet.py rakennuskansioon, josta incbin löytää ne pelkällä nimellä.
;
; Huoneet: Huone_Aloitus -> (pomo) -> Huone_Vali_1 -> (pomo) -> ... -> Huone_Vali_9 -> (Mother Brain) -> Huone_Tulos.
; Jokaisessa huoneessa kuljetaan vasemmalta oikealle. Vasen ovi sulkeutuu harmaaksi eikä aukea.
; Välihuoneiden alustus, vihjeet ja tehosteet ovat tiedostossa vali.asm.
; Valo: huoneen setup-ASM himmentää laataston paletit 4-6, ja main-ASM voi muuttaa kirkkautta. Samus, HUD, ovet,
; Chozo-patsas ja Tourianin punaiset lamput ovat muissa paleteissa, joten ne pysyvät kirkkaina.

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

macro HuoneenTila(kartta, musiikki, kappale, fx, main, plmt, setup)
    dl Kentta_<kartta>
    db !Laatasto_<kartta>, <musiikki>, <kappale>
    dw <fx>, !EiVihollisia, !EiVihollisjoukkoa
    db $00, $00                         ; tausta tulee kentästä ja kulkee kentän tahdissa
    dw $0000, $0000, <main>, <plmt>, $0000, <setup>
endmacro

; Valinta: kolme esinettä jalustoilla (BR_Valinta = 1). Esine valitaan seisomalla hetki paikallaan sen jalustalla: pelkkä
; kosketus valitsisi vahingossa, kun pelaaja hyppii huoneen läpi. Jalustojen paikat ovat huoneen kartassa.
!Valinta_Viive = 12             ; ruutuja, jotka Samuksen on seistävä jalustalla

macro ValihuoneenOtsikko(n)
Huone_Vali_<n>:
    %HuoneenOtsikko(Vali_<n>, vali_<n>, $E0+<n>, $04, Ovet_Vali)
    dw TilanValinta_Vali
endmacro

macro ValihuoneenTila(n)
Tila_Vali_<n>:
    %HuoneenTila(vali_<n>, !Musiikki_vali_<n>, !Kappale_vali_<n>, !Fx_vali_<n>, MainASM_Vali, PLM_EiMitaan, SetupASM_Vali)
endmacro

; --- Pakatut kentät -----------------------------------------------------------
org !ROM_Huoneet_CE_Alku
incsrc "huoneet_kentat.asm"
warnpc !ROM_Huoneet_CE_Loppu+1

; --- Ovet ja FX ---------------------------------------------------------------
org !ROM_Huoneet_83_Alku

; Makro on tiedostossa kulku/pomot.asm. Suunta 4 = oikealle ja ovi sulkeutuu perässä
Ovi_HuoneTulos:   %BR_Ovi(Huone_Tulos, 4, $01, $06, 0, 0, 0)

macro ValihuoneenOvi(n)
Ovi_Vali_<n>: %BR_Ovi(Huone_Vali_<n>, 4, $01, !Ovirivi_vali_<n>, 0, !Ovirivi_vali_<n>/16, 0)
endmacro
%ValihuoneenOvi(1)
%ValihuoneenOvi(2)
%ValihuoneenOvi(3)
%ValihuoneenOvi(4)
%ValihuoneenOvi(5)
%ValihuoneenOvi(6)
%ValihuoneenOvi(7)
%ValihuoneenOvi(8)
%ValihuoneenOvi(9)

FX_EiMitaan:
    dw $FFFF
    fillbyte $FF : fill 14
    ; Mother Brainin alustus lataa luettelon toisen tietueen katsomatta, onko sitä. Harjoitushuoneissa se on tämä: ei efektiä.
    dw $0000, $FFFF, $FFFF, $0000
    db $00, $00, $02, $02, $00, $00, $00, $00
FX_Happo:                               ; huone 3: pinta on ritilälattian alla, joten Samus ei koske siihen
    dw $0000, $01B9, $FFFF, $0000       ; ovi, pinnan korkeus pikseleinä, ei nouse
    db $00, $04, $02, $1E, $81, $00, $01, $02 ; happo samoin asetuksin kuin Crocomiren huoneessa (FXHeader_Crocomire_State0_1)

incsrc "vali_kentat.asm"                ; välihuoneiden pakatut kentät
warnpc !ROM_Huoneet_83_Loppu+1

; --- Huoneiden otsikot --------------------------------------------------------
org !ROM_Huoneet_8F_Alku

Huone_Aloitus:
    %HuoneenOtsikko(Aloitus, aloitus, $F0, $02, Ovet_Aloitus)
    dw Use_StatePointer_inX
Tila_Aloitus:                           ; myös harjoitushuoneen tila latauksen jälkeen (tg/pohja.asm)
    %HuoneenTila(aloitus, $00, 0, FX_EiMitaan, $0000, PLM_EiMitaan, SetupASM_Aloitus)

; Välihuoneiden otsikot ovat peräkkäin: Vali_Numero laskee huoneen numeron osoitteesta.
%ValihuoneenOtsikko(1)
%ValihuoneenOtsikko(2)
%ValihuoneenOtsikko(3)
%ValihuoneenOtsikko(4)
%ValihuoneenOtsikko(5)
%ValihuoneenOtsikko(6)
%ValihuoneenOtsikko(7)
%ValihuoneenOtsikko(8)
%ValihuoneenOtsikko(9)
Huone_Vali_Loppu:
assert Huone_Vali_Loppu-Huone_Vali_1 == !Vali_Otsikko*!Vali_Huoneita, "vali/pohja.asm: !Vali_Otsikko on väärin"
%ValihuoneenTila(1)
%ValihuoneenTila(2)
%ValihuoneenTila(3)
%ValihuoneenTila(4)
%ValihuoneenTila(5)
%ValihuoneenTila(6)
%ValihuoneenTila(7)
%ValihuoneenTila(8)
%ValihuoneenTila(9)

Huone_Tulos:
    %HuoneenOtsikko(Tulos, tulos, $F3, $0C, Ovet_Tulos)
    dw Use_StatePointer_inX
    %HuoneenTila(tulos, !Tulos_Musiikki, 0, FX_EiMitaan, MainASM_Tulos, PLM_VasenOviKiinni, SetupASM_Tulos)

Huone_Varjo:
    %HuoneenOtsikko(varjo, varjo, $F4, $0E, Ovet_Tulos)
    dw Use_StatePointer_inX
    %HuoneenTila(varjo, !VS_Musiikki, 0, FX_EiMitaan, MainASM_Varjo, PLM_VarjonOvet, SetupASM_Varjo)

; Ovilistat: järjestys on kartan ovi-rivien ovinumero. Boss rushissa kulku/ovet.asm valitsee kohteen itse, ja listasta
; käytetään vain suuntaa.
Ovet_Aloitus:
    dw Ovi_Vali_1
Ovet_Vali:                              ; ovi 1 on oikea ovi ja ovi 2 käytävän salainen ovi
    dw Ovi_HuoneTulos, Ovi_HuoneTulos, Ovi_Varjo
Ovet_Tulos:
    dw Ovi_HuoneTulos
Ovet_Loppu:

; Kartan oven numero ei saa osoittaa listan yli.
assert !Ovia_aloitus <= (Ovet_Vali-Ovet_Aloitus)/2, "aloitus.txt: oven numeroa ei ole listassa Ovet_Aloitus"
assert !Ovia_tulos <= (Ovet_Loppu-Ovet_Tulos)/2, "tulos.txt: oven numeroa ei ole listassa Ovet_Tulos"
assert !Ovia_vali_1 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_1.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_2 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_2.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_3 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_3.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_4 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_4.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_5 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_5.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_6 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_6.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_7 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_7.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_8 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_8.txt: oven numeroa ei ole listassa Ovet_Vali"
assert !Ovia_vali_9 <= (Ovet_Tulos-Ovet_Vali)/2, "vali_9.txt: oven numeroa ei ole listassa Ovet_Vali"

; Otsikot ja tilat ovat samassa järjestyksessä, ja tila (26 tavua) on kaksi kertaa otsikon kokoinen. X = otsikon loppu.
TilanValinta_Vali:
    TXA
    SEC
    SBC.W #Huone_Vali_1+!Vali_Otsikko
    ASL
    CLC
    ADC.W #Tila_Vali_1
    TAX
    JMP.W Use_StatePointer_inX

PLM_VarjonOvet:                         ; oikea ovi aukeaa, kun varjo on voitettu: $80 = odottaa alueen pomon voittolippua
    dw PLMEntries_greyDoorFacingRight : db $01, $08 : dw $9000
    dw PLMEntries_greyDoorFacingLeft : db $0E, $08 : dw $8000
    dw $0000
PLM_VasenOviKiinni:
    dw PLMEntries_greyDoorFacingRight : db $01, $06 : dw $9000   ; $90: ei aukea koskaan
PLM_EiMitaan:
    dw $0000

SetupASM_Aloitus:
    JSR HiljennaMusiikki
    LDA.W #5
    BRA AsetaValo

SetupASM_Vali:
    JSL Vali_Alusta
    RTS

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

MainASM_Vali:
    JSL Vali_Ruutu
    RTS

SetupASM_Varjo:
    JSL VS_HuoneAlku
    RTS
MainASM_Varjo:
    JSL VS_HuoneRuutu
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

; Kirjoittaa jalustan kenttään ennen kuin huone piirretään. Kansi ja esine ovat paletissa 0, jota huoneen himmennys ei koske.
; Pylväs on huoneen omia laattoja (asetus pylvas): se jää Samuksen taakse. Y = PLM.
Setup_Valinta:
    LDA.W #$0000
    STA.W PLM_Vars,Y
    LDA.W RoomWidthBlocks
    ASL
    STA.B DP_Temp12             ; rivi kentässä tavuina
    LDA.W #!VT_Pylvas
    CLC
    ADC.L Vali_Tieto
    STA.B DP_Temp14
    LDA.W PLM_BlockIndices,Y
    PHA
    CLC
    ADC.B DP_Temp12
    TAX
    LDA.W #$8057                ; kiinteä kansi, jossa on Chozo-kuvio
    STA.L LevelData,X
    LDA.W #$0003
    STA.B DP_Temp16
  .pylvas:                      ; yläpää, varsi ja jalka: niiden ohi kävellään
    TXA
    CLC
    ADC.B DP_Temp12
    PHA
    LDX.B DP_Temp14
    LDA.L $9B0000,X
    PLX
    STA.L LevelData,X
    INC.B DP_Temp14
    INC.B DP_Temp14
    DEC.B DP_Temp16
    BNE .pylvas
    PLX
    LDA.W #$0045                ; sama kuin pelin omissa esineissä: Samus pääsee läpi, eikä ruutu reagoi muuhun
    JMP.W Write_Level_Data_Block_Type_and_BTS

; Vihje: varjon kypärä. Paikka on ilmaa, ja Samus kerää sen koskettamalla.
PLM_Vihje:
    dw Setup_Vihje, Lista_Vihje
Setup_Vihje:
    LDX.W PLM_BlockIndices,Y
    LDA.W #$0045
    JMP.W Write_Level_Data_Block_Type_and_BTS

Lista_Vihje:
    dw Ohje_Vihje_Lataa
    dw Instruction_PLM_PreInstruction_inY, EsiOhje_Vihje
  .silmukka:
    dw Instruction_PLM_DrawItemFrame0, Instruction_PLM_DrawItemFrame0, Instruction_PLM_DrawItemFrame0
    dw Instruction_PLM_DrawItemFrame1, Instruction_PLM_DrawItemFrame1
    dw Instruction_PLM_GotoY, .silmukka

; Pelin oma lataus ottaa kuvan pankista $89. Kuva on muualla, joten siirtojonon viimeisen rivin pankki vaihdetaan.
Ohje_Vihje_Lataa:
    PHY
    LDY.W #.kuva
    JSR.W Instruction_PLM_LoadItemPLMGFX
    PHX
    LDX.W VRAMWriteStack
    SEP #$20
    LDA.B #Vihje_Kuva>>16
    STA.B VRAMWrite_src+2-7,X
    REP #$20
    PLX
    PLY
    RTS

  .kuva:
    dw Vihje_Kuva
    db 0,0,0,0, 0,0,0,0

EsiOhje_Vihje:
    JSL Vihje_Kosketus
    BCC +
    LDA.W #InstList_PLM_EmptyItem
    JMP.W EsiOhje_Valinta_listaan
+   RTS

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
    PHA
    JSL Calculate_PLM_Block_Coordinates
    LDA.W PLM_YBlock
    INC
    ASL #4
    CMP.B $01,S
    BNE .muualla
    PLA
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
  .muualla:
    PLA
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

; Välihuoneen oikea ovi on harmaa, kunnes jalustalta on valittu; sitten siitä tulee tavallinen sininen ovi.
PLM_ValintaOvi:
    dw Setup_ColoredDoor, Lista_ValintaOvi

Lista_ValintaOvi:
    dw Instruction_PLM_PreInstruction_inY, EsiOhje_ValintaOvi
    dw $0001, DrawInst_GreyDoorFacingLeft_0
    dw Instruction_PLM_Sleep

EsiOhje_ValintaOvi:
    LDA.L BR_Valittu
    BEQ .odota
    LDA.W #InstList_PLM_ClosedBlueDoorFacingLeft_40
    JMP.W EsiOhje_Valinta_listaan
  .odota:
    RTS
warnpc !ROM_Huoneet_84_Loppu+1


; Salainen reitti: huoneen 9 lattia murenee, kun Samus lähestyy sitä. PLM:t luodaan vain, kun kaikki vihjeet on löydetty.
; Jokainen murentaa yhden rivin, kolme laattaa.
org !ROM_Reitti_84_Alku
PLM_Reitti:
    dw .alustus, .lista
  .alustus:
    RTS

  .odota:
    JSL Vali_ReittiAukeaa
    BCC .alustus
    LDA.W #.auki
    JMP.W EsiOhje_Valinta_listaan

  .lista:
    dw Instruction_PLM_PreInstruction_inY, .odota
    dw Instruction_PLM_Sleep
  .auki:
    dw Instruction_PLM_QueueSound_Y_Lib2_Max1
    db $43                      ; mureneva lattia
    dw $0008, .muru1, $0008, .muru2, $0008, .muru3, $0001, .tyhja
    dw Instruction_PLM_Delete

  .muru1:
    dw 3, $8053, $8053, $8053, 0
  .muru2:
    dw 3, $8054, $8054, $8054, 0
  .muru3:
    dw 3, $8055, $8055, $8055, 0
  .tyhja:
    dw 3, $00FF, $00FF, $00FF, 0
warnpc !ROM_Reitti_84_Loppu+1

; --- Valo ---------------------------------------------------------------------
org !ROM_Huoneet_B8_Alku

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

; Sama toisesta pankista.
Huone_AsetaKirkkausL:
    JSR Huone_AsetaKirkkaus
    RTL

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

; Huone 9: eteinen on valaistu, ja käytävän valo sammuu kameran edetessä, 12 -> 3.
Huone_Valo_Kaytava:
    LDA.W Layer1XPosition
    ASL
    ASL
    XBA
    AND.W #$001F
    TAX
    LDA.L .portaat,X
    AND.W #$00FF
    JSR Huone_AsetaKirkkaus
    RTL

  .portaat:                     ; kameran x 64 pikselin välein, enintään 1280
    db 12,12,12,12, 12,11,11,10, 10,9,8,8, 7,7,6,6, 5,5,4,4, 3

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
