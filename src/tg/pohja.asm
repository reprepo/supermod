; Training Groundsin huoneen kulku: lataus, lähtöviiva, maali, kuolema ja ovi.
;
; Jokainen huone, myös kuoleman jälkeen, ladataan samalla tavalla kuin pelin alku (GameState 6). Siksi alkutila on aina
; täsmälleen sama, ja mallisuoritus toistuu samanlaisena.

!TG_Tekniikoita = 112           ; paikkoja listassa ja tallennuksessa (PAIKKOJA tiedostossa tyokalut/tg.py)
!TG_Huoneita   = !TG_Tekniikoita*5
!TG_Tasoja     = 5
!TG_LoppuEka   = 29             ; lopputasot ovat listassa tekniikoita, joiden tasot ovat osia (LOPUT tiedostossa tyokalut/tg.py)
!TG_Loppuja    = 5
!TG_OsanKoko   = 18             ; %TG_Osa
!TG_Listaan    = $FFFF          ; TG_Kohde
!TG_Maaliovelle = $4000         ; TG_Kohteen lisättynä: Samus tulee huoneen maaliovesta eikä alkuun
!TG_KelloKatto = 35999          ; 9:59.98
!TG_Haivytys   = 2              ; kirkkausaskelia ruudussa

; Huoneen tiedot (tyokalut/tg.py): siirrot taulukossa TG_Tiedot_<nimi>
!TGT_Otsikko = 0
!TGT_AlkuX   = 2
!TGT_AlkuY   = 4
!TGT_KameraX = 6
!TGT_KameraY = 8
!TGT_Lahto   = 10
!TGT_MaaliX0 = 12
!TGT_MaaliY0 = 14
!TGT_MaaliX1 = 16
!TGT_MaaliY1 = 18
!TGT_Energia = 20
!TGT_Esineet = 22             ; $FFFF = tekniikan varusteet
!TGT_Nauha   = 24
!TGT_OviX    = 27             ; paikka maaliovella: samat neljä tietoa samassa järjestyksessä kuin alusta !TGT_AlkuX
!TGT_OviAsento = 35           ; 1 = katsoo oikealle, 2 = vasemmalle
!TGT_Kentta  = 37             ; 3 tavua ja laatasto
!TGT_Viholliset = 41          ; pankissa $A1
!TGT_Joukko  = 43             ; pankissa $B4
!TGT_Plmt    = 45             ; pankissa !TG_TiedotPankki
!TGT_Vesi    = 47             ; veden tai laavan pinta pikseleinä, 0 = ei kumpaakaan
!TGT_Laava   = $8000          ; tämä bitti pinnan lisäksi = laava
!TGT_Kuuma   = $4000          ; koko huone on kuuma, pinta = 1
!TGT_Seuraava = 49            ; TG_Kohde maaliovesta, !TG_Listaan = listaan
!TGT_Edellinen = 51           ; ja toisesta ovesta

; Tekniikan taulukko TG_<nimi>, makro TG_Tekniikka
!TGK_Esineet  = 0
!TGK_Sateet   = 2
!TGK_Ohjukset = 4
!TGK_Superit  = 6
!TGK_Pommit   = 8
!TGK_Ruutu    = 10
!TGK_Yritys   = 12
!TGK_Ohjeet   = 14
!TGK_Taso     = 16             ; vain lopputason osalla

macro TG_Tekniikka(esineet, sateet, ohjukset, superit, pommit, ruutu, yritys)
    dw <esineet>, <sateet>, <ohjukset>, <superit>, <pommit>, <ruutu>, <yritys>
endmacro

; Lopputason osa: samat tiedot kuin tekniikalla, mutta joka osalla omansa ja vain yksi ohje. Osat ovat peräkkäin.
; taso = minkä tason säännöillä tekniikan rutiinit toimivat (TG_TasoX). 6 = tekniikan oma rivi lopputasoa varten, 1, jos sitä ei kysytä.
macro TG_Osa(esineet, sateet, ohjukset, superit, pommit, ruutu, yritys, taso, ohje)
    %TG_Tekniikka(<esineet>, <sateet>, <ohjukset>, <superit>, <pommit>, <ruutu>, <yritys>)
    dw <ohje>, <taso>-1
endmacro

; Toisen tekniikan Ruutu tai Yritys: se lukee taulukkonsa ja tekstinsä omasta pankistaan.
macro TG_Kutsu(rutiini)
    PHB
    PEA.W (<rutiini>>>16)*$0101
    PLB
    PLB
    JSL <rutiini>
    PLB
endmacro

; Huoneen otsikko on yhteinen kaikille samankokoisille huoneille. Tila on RAMissa (TG_TeeTila), koska pankissa $8F ei ole tilaa
; 180 huoneen tiloille. Peli lukee otsikot pankin $8F kautta, ja siellä osoitteet $0000-$1FFF ovat työmuistia.
macro TG_HuoneenOtsikko(leveys, korkeus, alue)
    db $F8, <alue>, $02, $1D, <leveys>, <korkeus>, $70, $A0, $00
    dw TG_Ovet
    dw TG_TilaRAMista
endmacro

; 26 tavua, voimassa vain latauksen ajan: pelin aikana samassa kohdassa ovat vihollisten ammusten pystynopeudet
; (EnemyProjectile_YVelocity). Siksi TG_AlustaHuone vaihtaa tilan ROMissa olevaan.
TG_HuoneenTila = $7E1ADD

org !ROM_TG_83_Alku
TG_Ovi:                                 ; ei vie mihinkään: BR_OviKohde vaihtaa huoneen itse
    %BR_Ovi(Huone_Aloitus, 4, $01, $06, 0, 0, 0)
warnpc !ROM_TG_83_Loppu+1

org !ROM_Kulku_8F_Loppu-$1F             ; kulun lohkon loppu
TG_Ovet:
    dw TG_Ovi
TG_SetupASM:
    JSL TG_KoulunTyyli
TG_SetupPomo:
    JSL TG_LuoPLMt
    RTS
TG_TilaRAMista:
    JSL TG_TeeTila
    LDX.W #TG_HuoneenTila
    JMP.W Use_StatePointer_inX
warnpc !ROM_Kulku_8F_Loppu+1

org Load_Door_Header_positive-$4B                ; $82DE17: LDX.W DoorPointer : LDA.W $0000,X
    JSL TG_OvenHuone
    NOP
    NOP

org !ROM_TG_B8_Alku

; Lataus ottaa huoneen aloituspaikan ovesta. Harjoitushuoneissa ovi on aina TG_Ovi ja huone sen sijaan TG_Huoneen mukaan.
TG_OvenHuone:
    LDX.W DoorPointer
    LDA.L TG_Tila
    BNE +
    LDA.W $0000,X                               ; korvatut käskyt, DB = $83
    RTL
+   PHX
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Otsikko,X
    PLX
    RTL

; Huoneen tila pelin muodossa. Kutsu: huoneen otsikko latauksessa, DB = $8F.
TG_TeeTila:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Kentta,X
    STA.W TG_HuoneenTila
    LDA.L !TG_TiedotPankki+!TGT_Kentta+2,X               ; pankki ja laatasto
    STA.W TG_HuoneenTila+$02
    LDA.W #$0300                                ; esinehuoneen hiljainen ääni on kaikissa musiikeissa
    STA.W TG_HuoneenTila+$04
    LDA.W #FX_EiMitaan
    STA.W TG_HuoneenTila+$06
    LDA.L !TG_TiedotPankki+!TGT_Viholliset,X
    STA.W TG_HuoneenTila+$08
    LDA.L !TG_TiedotPankki+!TGT_Joukko,X
    STA.W TG_HuoneenTila+$0A
    STZ.W TG_HuoneenTila+$0C                    ; tausta kulkee kentän tahdissa
    LDA.W #$0001                                ; koko huone näkyy
    STA.W TG_HuoneenTila+$0E
    STZ.W TG_HuoneenTila+$10
    STZ.W TG_HuoneenTila+$12
    STZ.W TG_HuoneenTila+$14                    ; ei luetteloa: TG_LuoPLMt
    STZ.W TG_HuoneenTila+$16
    LDA.W #TG_SetupASM
    STA.W TG_HuoneenTila+$18
    JSR TG_OnkoPomo
    BNE +
    LDA.W #$0101                                ; Kraid on kerroksessa 2: se ei seuraa kenttää
    STA.W TG_HuoneenTila+$0C
    LDA.W #RoomScrolls_Kraid
    STA.W TG_HuoneenTila+$0E
    JSR TG_PomonTila
    TAX
    LDA.L $8F0016,X                             ; taustan lataus siirtää myös HUDin merkit pois Kraidin kuvan alta
    STA.W TG_HuoneenTila+$16
    BRA .omaLaatasto
+   JSR TG_OnkoMB
    BNE +
    LDA.W #$C1C1                                ; samat kuin pelin omassa huoneessa. Vihollisten rutiinit piirtävät taustan
    STA.W TG_HuoneenTila+$0C
    LDA.L RoomState_MotherBrain_1+$16
    STA.W TG_HuoneenTila+$16
    BRA .omaLaatasto
+   JSR TG_OmaPomo
    BCC +
    CMP.W #RoomState_Ridley_0                   ; Ridley on spritejä: sen huone käyttää omaa taustakerrosta
    BEQ .omaLaatasto
    LDA.W #$0101                                ; pomo on kerroksessa 2, jonka TG_PomonTausta tyhjentää
    STA.W TG_HuoneenTila+$0C
  .omaLaatasto:
    LDA.W #TG_SetupPomo                         ; koulun värejä ja laattoja ei ole tässä laatastossa
    STA.W TG_HuoneenTila+$18
+   RTL

; Huoneen PLM:t. Kutsu: huoneen setup latauksessa. Pelin luontirutiini lukee rivin pankista $8F, joten rivit käyvät yksitellen
; työmuistissa, joka näkyy siellä: pelin oma piirtopuskuri on täsmälleen rivin kokoinen.
TG_LuoPLMt:
    JSR TG_OmaPomo
    BCC ++
    LDX.W #$0006                                ; esteen kivi on koulun oma: tässä laatastossa sen tilalle tulee huoneen seinä
    CMP.W #RoomState_Ridley_0
    BEQ .ridleyEste
-   LDA.L TileTable+($300*8),X
    STA.L TileTable+($334*8),X
    DEX
    DEX
    BPL -
    BRA ++
  .ridleyEste:                                  ; laatastossa 9 $300 on tyhjä; $148 on metallipylväs
    LDA.L TileTable+($148*8),X
    STA.L TileTable+($334*8),X
    DEX
    DEX
    BPL .ridleyEste
++  LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Plmt,X
  .seuraava:
    TAX
    LDA.L !TG_TiedotPankki,X
    BEQ .valmis
    STA.W CustomDrawInst_NumberOfBlocks
    LDA.L !TG_TiedotPankki+2,X
    STA.W CustomDrawInst_PLMBlock
    LDA.L !TG_TiedotPankki+4,X
    STA.W CustomDrawInst_Terminator
    PHX
    LDX.W #CustomDrawInst_NumberOfBlocks
    JSL Spawn_Room_PLM
    PLA
    CLC
    ADC.W #$0006
    BRA .seuraava
  .valmis:
    RTL

; Pomohuone (asetus pomo). Palauttaa Z = 1, jos huoneessa on Kraid. A ja X muuttuvat.
TG_OnkoPomo:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Viholliset,X
    CMP.W #EnemyPopulations_Kraid
    RTS

; Sama Mother Brainille (seisova vaihe). Kumpaakaan ei voi palauttaa alkuun, mutta muut poikkeukset ovat eri.
TG_OnkoMB:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Viholliset,X
    CMP.W #TG_Viholliset_motherbrain
    RTS

; Pomot, joiden taistelua tekniikka ohjaa itse: se aloittaa uuden yrityksen tai lataa huoneen (TG_UusiYritys). C = 1 ja A = pelin oma tila
; pankissa $8F, jos huoneessa on sellainen. A ja X muuttuvat.
TG_OmaPomo:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Viholliset,X
    CMP.W #EnemyPopulations_Phantoon_0
    BNE +
    LDA.W #RoomState_Phantoon_0
    SEC
    RTS
+   CMP.W #EnemyPopulations_Crocomire
    BNE +
    LDA.W #RoomState_Crocomire_0
    SEC
    RTS
+   CMP.W #EnemyPopulations_Ridley
    BNE +
    LDA.W #RoomState_Ridley_0
    SEC
    RTS
+   CLC
    RTS

; Kerroksen 2 laattakartta VRAMiin pomon alustamasta puskurista. Pelin oma taustan lataus tekisi sen harjoitushuoneessa
; ennen kuin pomo on täyttänyt puskurin. A = 0 tai 1: kumpi puolikas. Kutsu: tekniikan rutiini huoneen kahdella ensimmäisellä ruudulla.
TG_PomonTausta:
    XBA
    ASL
    ASL
    PHA                                         ; puolikas on $400 sanaa ja $800 tavua
    LDX.W VRAMWriteStack
    CLC
    ADC.W #$4800
    STA.B VRAMWrite_dest,X
    PLA
    ASL
    CLC
    ADC.W #EnemyBG2Tilemap
    STA.B VRAMWrite_src,X
    LDA.W #$0800
    STA.B VRAMWrite_size,X
    SEP #$20
    LDA.B #$7E
    STA.B VRAMWrite_src+2,X
    REP #$20
    TXA
    CLC
    ADC.W #$0007
    STA.W VRAMWriteStack
    RTL

; A = pelin oma tila pankissa $8F: Kraid elossa tai kuollut.
TG_PomonTila:
    LDA.L TG_Paluulla
    BNE +
    LDA.W #RoomState_Kraid_0
    RTS
+   LDA.W #RoomState_Kraid_1
    RTS

; Kraidin kuolinbitti: tyhjä huone, kun Samus tulee maaliovesta, muuten Kraid on elossa.
; Alueen 0 bittiä 0 ei käytä mikään muu, ja BR_Tila 2 ei tallennu.
TG_AsetaPomo:
    JSR TG_OnkoPomo
    BNE .paluu
    LDA.L SRAMMirror_Boss
    AND.W #$FFFE
    ORA.L TG_Paluulla
    STA.L SRAMMirror_Boss
  .paluu:
    RTS

; Listaan palattaessa, myös tauolta (Dev_SiivoaPeli): muuten Kraid olisi kuollut tavallisessa pelissä.
TG_PoistaPomo:
    LDA.L TG_Tila
    BEQ +
    LDA.L SRAMMirror_Boss
    AND.W #$FFFE
    STA.L SRAMMirror_Boss
+   RTL

; === Huoneeseen =============================================================

; Uusi yritys pomohuoneessa, jota ei voi palauttaa alkuun ilman latausta. Vapaan tason putki jatkuu.
TG_UusiYritys:
    LDX.W #$0000
    LDA.L TG_Siirto
    BNE TG_Uudestaan
    INC
    STA.L TG_PidaPutki
; Sama huone alusta. X = TG_Malli (0 tai 1).
TG_Uudestaan:
    LDA.L TG_Huone
; A = huone 0-559, myös + !TG_Maaliovelle, X = TG_Malli (0 tai 1). Kuva pimenee ensin. Kesken olevaa siirtymää ei vaihdeta.
TG_Siirry:
    PHA
    LDA.L TG_Siirto
    BNE .kesken
    TXA
    STA.L TG_Malli
    PLA
    STA.L TG_Kohde
    LDA.W #$0001
    STA.L TG_Siirto
    STZ.W ScreenFadeDelay
    STZ.W ScreenFadeCounter
    RTL
  .kesken:
    PLA
    RTL

; Listalta. Kuva on pimeä. A = huone, X = TG_Malli.
TG_AloitaListalta:
    STA.L TG_Kohde
    TXA
    STA.L TG_Malli
    LDA.W #$0002
    STA.L BR_Tila
    DEC
    STA.L TG_Tila
    STA.L Dev_Pelattu
    LDA.W #$0000
    STA.L BR_Vaikea
    STA.L TG_LoppuKello
    JSL BR_AlustaKierros
    STZ.W ReserveEnergy
    STZ.W MaxReserveEnergy
    STZ.W ReserveTankMode
    STZ.W HyperBeam
    STZ.W GameOptionsMenuIndex
    STZ.W MenuOptionIndex
; Kuva on pimeä: TG_Kohde latautuu.
TG_Lataa:
    LDA.L TG_Kohde
    AND.W #!TG_Maaliovelle-1
    STA.L TG_Huone
    LDA.L TG_Kohde
    ASL
    ASL                                         ; !TG_Maaliovelle C-lippuun
    LDA.W #$0000
    ROL
    STA.L TG_Paluulla
    JSR TG_HaeTiedot
    JSR TG_TasonNumero                          ; ovi vie seuraavalle tasolle: listan kohdistin seuraa
    STA.L TG_Taso
    TXA
    STA.L TG_Kohta
    JSR TG_OnkoLoppu
    BCC +
    LDA.L TG_LoppuOsa                           ; listalla lopputason arvo 0 on koko taso ja 1-5 yksi osa
    BEQ ++
    LDA.L TG_Taso
    INC
++  STA.L TG_Taso
+
    JSR TG_AnnaVarusteet
    LDA.W #$0000
    STA.L TG_Siirto
    STA.L TG_PaluuKierros
    LDX.W #!TG_TekniikanMuistiKoko-2
-   STA.L !TG_TekniikanMuisti,X
    DEX
    DEX
    BPL -
    LDA.L TG_Paluulla
    STA.L TGP_Auki
    LDA.W #$0001
    STA.L TG_Uusi
    LDA.W #$0006
    STA.W GameState
    RTL

; TG_HuoneTiedot ja TG_Tekniikka huoneen TG_Huone mukaan.
TG_HaeTiedot:
    LDA.L TG_Huone
    ASL
    TAX
    LDA.L TG_Tasot,X
    STA.L TG_HuoneTiedot
    JSR TG_TasonNumero
    STA.L TG_Saannot
    TXY
    JSR TG_OnkoTekniikkaa
    STA.L TG_Tekniikka
    LDA.L TG_Tekniikat+1,X
    STA.L TG_Tekniikka+1
    JSR TG_TasonNumero
    TAY
    TXA
    JSR TG_OnkoLoppu
    BCC .paluu
    TYA
    ASL
    PHA
    ASL #3
    ADC 1,S                                     ; !TG_OsanKoko
    ADC.L TG_Tekniikka
    STA.L TG_Tekniikka
    PLA
    JSR TG_TekniikkaDP
    LDY.W #!TGK_Taso
    LDA.B [DP_Temp12],Y
    STA.L TG_Saannot
  .paluu:
    RTS

; Palauttaa C = 1, kun huone on lopputason osa 2-5. A ja X muuttuvat.
TG_OnkoOsa:
    JSR TG_TasonNumero
    CMP.W #$0001
    BCC TG_OnkoLoppu_paluu
    TXA
; A = tekniikka. Palauttaa C = 1, kun se on lopputaso. A, X ja Y säilyvät.
TG_OnkoLoppu:
    CMP.W #!TG_LoppuEka+!TG_Loppuja
    BCS .ei
    CMP.W #!TG_LoppuEka
  .paluu:
    RTS
  .ei:
    CLC
    RTS

; Palauttaa C = 1, kun lopputason suoritus jatkuu edellisestä osasta: kelloa ei nollata. A ja X muuttuvat.
TG_JatkuukoLoppu:
    LDA.L TG_LoppuKello
    CMP.W #$0001
    BNE .ei
    LDA.L SK_Kaynnissa
    BEQ TG_OnkoOsa
    LDA.L SK_Vuoro                              ; sekoituksessa sama kuin lopputasossa: ensimmäinen huone aloittaa kellon alusta
    CMP.W #$0001
    RTS
  .ei:
    CLC
    RTS

; A = tason numero 0-4, X = tekniikan numero.
TG_TasonNumero:
    LDX.W #$0000
    LDA.L TG_Huone
-   CMP.W #!TG_Tasoja
    BCC +
    SBC.W #!TG_Tasoja
    INX
    BRA -
+   RTS

; Palauttaa Z = 1 vapaalla tasolla: siellä ei ole maalia, ja ennätys on putki eikä aika. A ja X muuttuvat.
TG_OnkoVapaa:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_MaaliX0,X
    CMP.W #$FFFF
    RTS

; Tekniikoille: X = tason numero kertaa kaksi, 0-8. Lopputason osassa se taso, jonka osa on valinnut, tai 10. A muuttuu.
TG_TasoX:
    LDA.L TG_Saannot
    ASL
    TAX
    RTL

; Osoitin tekniikan taulukkoon: LDA.B [DP_Temp12],Y
TG_TekniikkaDP:
    LDA.L TG_Tekniikka
    STA.B DP_Temp12
    LDA.L TG_Tekniikka+1
    STA.B DP_Temp13
    RTS

; Palauttaa Z = 0, kun käytössä ovat omat varusteet. Malli on nauhoitettu huoneen varusteilla.
TG_OmatKaytossa:
    LDA.L TG_Malli
    BEQ +
    LDA.W #$0000
    RTL
+   LDA.L TG_OmatVarusteet
    RTL

TG_AnnaVarusteet:
    PHY
    JSR TG_TekniikkaDP
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Esineet,X
    CMP.W #$FFFF
    BNE +
    LDY.W #!TGK_Esineet
    LDA.B [DP_Temp12],Y
+   TAX
    LDY.W #!TGK_Sateet
    LDA.B [DP_Temp12],Y
    TAY
    JSL TG_OmatKaytossa
    BEQ +
    LDA.L TG_OmatEsineet
    TAX
    LDA.L TG_OmatSateet
    TAY
+   STX.W CollectedItems
    STX.W EquippedItems
    STY.W CollectedBeams
    STY.W EquippedBeams
    LDY.W #!TGK_Ohjukset
    LDA.B [DP_Temp12],Y
    STA.W Missiles
    STA.W MaxMissiles
    LDY.W #!TGK_Superit
    LDA.B [DP_Temp12],Y
    STA.W SuperMissiles
    STA.W MaxSuperMissiles
    LDY.W #!TGK_Pommit
    LDA.B [DP_Temp12],Y
    STA.W PowerBombs
    STA.W MaxPowerBombs
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Energia,X
    STA.W Energy
    CMP.W #99
    BCS +
    LDA.W #99
+   STA.W MaxEnergy
    PLY
    RTS

; Pelin lataus. Kutsu: BR_LataaAloituspaikka.
TG_LataaAloituspaikka:
    LDA.W #$0001
    STA.W SaveStationLockoutFlag
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Otsikko,X
    STA.W RoomPointer
    LDA.W #TG_Ovi
    STA.W DoorPointer
    STZ.W DoorBTS
    LDA.L TG_Paluulla
    BEQ +
    TXA
    CLC
    ADC.W #!TGT_OviX-!TGT_AlkuX
    TAX
+
    LDA.L !TG_TiedotPankki+!TGT_KameraX,X
    STA.W Layer1XPosition
    STA.W Layer2ScrollY+1
    STZ.W BG1XOffset
    LDA.L !TG_TiedotPankki+!TGT_KameraY,X
    STA.W Layer1YPosition
    STA.W BG1YOffset
    STZ.B DP_BG1XScroll
    STZ.B DP_BG1YScroll
    LDA.L !TG_TiedotPankki+!TGT_AlkuX,X
    STA.W SamusXPosition
    STA.W SamusPreviousXPosition
    LDA.L !TG_TiedotPankki+!TGT_AlkuY,X
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    STZ.W AreaIndex
    JSR TG_AsetaPomo
    STZ.W LoadStationIndex
    STZ.W DisableMinimap
    JSL LoadMirrorOfCurrentAreasMapExplored
    RTL

; Huoneen ensimmäinen ruutu, kuva on vielä pimeä.
TG_AlustaHuone:
    LDA.W #$0000
    STA.L TG_Uusi
    STA.L TG_Kesken
    STA.L TG_Maalissa
    STA.L TG_Ruudut
    STA.L TG_PalkkiAika
    STA.L TG_MalliPyynto
    STA.L TG_OhjeNakyy
    JSR TG_JatkuukoLoppu
    BCS +
    LDA.W #$0000
    STA.L TG_Aika
    STA.L TG_EiEnnatysta
    STA.L TG_LoppuKello
+
    LDA.L TG_PidaPutki
    BNE +
    STA.L TG_Putki
+   LDA.W #$0000
    STA.L TG_PidaPutki
    JSR TG_OnkoPomo                             ; latauksen jälkeen peli lukee tilasta vain taustan (tauolta palatessa) ja X-Rayn
    BEQ +                                       ; erikoislohkot. Ne puuttuvat aloituskammiosta kuten muistakin kuin pomohuoneista
    JSR TG_OnkoMB
    BNE .koulu
    LDA.W #RoomState_MotherBrain_1
    BRA ++
  .koulu:
    JSR TG_OmaPomo
    BCS ++
    LDA.W #Tila_Aloitus
    BRA ++
+   JSR TG_PomonTila
++  STA.W RoomStatePointer
    LDA.W #$0001                                ; aloituksen fanfaari lukitsisi Samuksen
    JSL Run_Samus_Command
    JSL Clear_PaletteFXObjects                  ; ja latauksen sininen hehku jatkuisi 2 sekuntia
    LDA.W #$0003
    JSL QueueMusicDataOrTrack_8FrameDelay
    STZ.W SamusXSubPosition
    STZ.W SamusYSubPosition
    STZ.W NMI_FrameCounter
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_OviAsento,X
    TAY
    LDA.L TG_Paluulla
    BNE +
    LDY.W #$0001                                ; alussa oikealle, mutta Mother Brainia kohti
    JSR TG_OnkoMB
    BNE +
    INY
+   TYA
    JSR BR_AsetaAsento
    LDA.W SamusXPosition
    STA.L TG_EdellinenX
    JSL TG_AlustaVesi
    JSL Haamu_AlustaHuone
    JSL TG_AlustaNaytto
    JSL TG_AlustaMalli
    RTS

; === Joka ruudulla ==========================================================

; Samus on jo liikkunut. Kutsu: BR_Ruutu.
TG_Ruutu:
    LDA.L TG_Siirto
    BEQ .pelataan
    LDA.W GameState
    CMP.W #$0008
    BEQ +
    RTL
+   LDA.W #$0001                                ; häivytyksen aikana ei kuolla
    CMP.W Energy
    BCC +
    STA.W Energy
+   LDY.W #!TG_Haivytys
-   JSL HandleFadingOut
    DEY
    BNE -
    LDA.B DP_Brightness
    AND.W #$0080
    BNE .pimea
    RTL
  .pimea:
    JSL EnableNMI
    LDA.L TG_Kohde
    CMP.W #!TG_Listaan
    BNE +
    LDA.W #$0000
    STA.L TG_Siirto
    JML Dev_Listaan
+   JSL Dev_SiivoaKuva
    JML TG_Lataa

  .pelataan:
    JSL TG_Energia
    LDA.L TG_MalliPyynto
    BEQ +
    LDA.W GameState                             ; tauolta tultaessa kuva kirkastuu ensin
    CMP.W #$0008
    BNE +
    LDX.W #$0001
    JML TG_Uudestaan
+   LDA.L TG_Ruudut
    INC
    STA.L TG_Ruudut
    JSR TG_OhjeAlussa
    JSR TG_Lahtoviiva
    JSR TG_Kello
    JSL Haamu_Ruutu
    LDA.L TG_Malli
    CMP.W #$0003                                ; nauha loppui: napit irtoavat, eikä siitä saa tulla virheneuvoa
    BEQ +
    LDY.W #!TGK_Ruutu
    JSR TG_KutsuTekniikkaa
+   JSR TG_Maali
    JSL TG_MalliRuutu
    LDA.W SamusXPosition
    STA.L TG_EdellinenX
    JSL TG_VedenRuutu
    JSL TG_Naytto
    RTL

; Y = !TGK_Ruutu tai !TGK_Yritys. Rutiini on tekniikan pankissa ja päättyy käskyyn RTL. Sen DB on sama pankki.
TG_KutsuTekniikkaa:
    JSR TG_TekniikkaDP
    LDA.B [DP_Temp12],Y
    BEQ .paluu
    STA.B DP_Temp12
    PHB
    SEP #$20
    LDA.B DP_Temp14
    PHA
    PLB
    REP #$20
    PHK
    PEA.W .palaa-1
    JML.W [DP_Temp12]
  .palaa:
    PLB
  .paluu:
    RTS

!TG_ViivanKorkeus = 128         ; pikseliä alkupaikasta ylös ja alas

; Maaliovelta tultaessa tason ohje näkyy vasta, kun Samus on palannut lähtöviivan taakse.
TG_OhjeAlussa:
    LDA.L TG_OhjeNakyy
    CMP.W #$0002
    BNE .paluu
    LDA.L TG_HuoneTiedot
    TAX
    LDA.W SamusXPosition
    CMP.L !TG_TiedotPankki+!TGT_Lahto,X
    BCS .paluu
    JSR TG_AlunKorkeudella
    BCS .paluu
    JSL TG_OhjeEsiin
  .paluu:
    RTS

; C = 0, jos Samus on lähtöviivan korkeudella. X = huoneen tiedot.
TG_AlunKorkeudella:
    LDA.W SamusYPosition
    SEC
    SBC.L !TG_TiedotPankki+!TGT_AlkuY,X
    BPL +
    EOR.W #$FFFF
    INC
+   CMP.W #!TG_ViivanKorkeus
    RTS

; Viivan ylitys oikealle aloittaa yrityksen, myös kesken edellisen. Viiva on vain alun korkeudella: sama sarake voi olla myös
; kuilun yläpäässä tai paluukäytävässä. Mother Brain on vasemmalla, joten siellä viiva ylitetään vasemmalle.
TG_Lahtoviiva:
    JSR TG_OnkoMB
    BNE .oikealle
    LDA.L TG_Maalissa                           ; voitosta palataan listaan. Säde osuu itsekseen, joten Samus voi olla viivan takana
    BEQ +
    RTS
+   LDA.W SamusXPosition
    CMP.L !TG_TiedotPankki+!TGT_Lahto,X
    BCS .paluu
    LDA.L TG_EdellinenX
    CMP.L !TG_TiedotPankki+!TGT_Lahto,X
    BCS .kerran
    RTS
  .oikealle:
    LDA.L TG_EdellinenX
    CMP.L !TG_TiedotPankki+!TGT_Lahto,X
    BCS .paluu
    LDA.W SamusXPosition
    CMP.L !TG_TiedotPankki+!TGT_Lahto,X
    BCC .paluu
    JSR TG_AlunKorkeudella
    BCS .paluu
    JSR TG_OmaPomo                              ; tekniikka aloittaa seuraavat yritykset itse: viivan voi ylittää välillä takaisin
    BCS .kerran
    JSR TG_OnkoPomo                             ; pomoa ei voi palauttaa alkuun: yksi yritys latausta kohti
    BNE +
  .kerran:
    LDA.L TG_Kesken
    BNE .paluu
    LDA.L TG_Maalissa
    ORA.L TG_Paluulla
    BEQ +
    JSL TG_UusiYritys                           ; pomo on kuollut: viivalta uuteen taisteluun
    RTS
+   JSR TG_KelloAlkuun
    LDA.W #$0000
    STA.L TG_Maalissa
    STA.L TG_Paluulla                           ; särkyneet lohkot, laava ja piikit palaavat (TG_PLM_Paluu)
    INC
    STA.L TG_Kesken
    INC
    CLC
    ADC.L TG_PaluuKierros
    STA.L TG_PaluuKierros
    JSR TG_PalautaViholliset
    JSR TG_OnkoMB                               ; siellä viivaa ei näy, ja säteet saa valita jo ennen sitä: kello ei käy tauolla
    BEQ +
    JSR TG_AnnaVarusteet
+   LDY.W #!TGK_Yritys
    JSR TG_KutsuTekniikkaa
    JSL TG_YritysAlkoi
    JSL Haamu_Alku
  .paluu:
    RTS

; Uusi yritys alkaa: kello nollaan. Kesken olevassa lopputasossa kello käy osasta toiseen, joten siellä mikään ei muutu.
; Lopputason kello käynnistyy vain osasta 1. Yksi osa kerrallaan on harjoittelua ilman ennätystä.
TG_KelloAlkuun:
    JSR TG_JatkuukoLoppu
    BCS .vauhti
    LDA.W #$0000
    STA.L TG_Aika
    STA.L TG_LoppuKello
    JSR TG_OnkoApuja
    BEQ +
    LDA.W #$0001
+   STA.L TG_EiEnnatysta
    LDA.L SK_Kaynnissa                          ; sekoitus ei muuta huoneiden ennätyksiä
    BEQ +
    LDA.W #$0001
    STA.L TG_EiEnnatysta
    LDA.L SK_Vuoro                              ; viimeisen huoneen jälkeen kello ei enää ole sekoituksen
    BEQ .osa1
    BRA .vauhti
+   JSR TG_TasonNumero
    TAY
    TXA
    JSR TG_OnkoLoppu
    BCC .vauhti
    TYA
    ORA.L TG_LoppuOsa
    BEQ .osa1
    LDA.W #$0001
    STA.L TG_EiEnnatysta
    BRA .vauhti
  .osa1:
    LDA.L TG_Malli
    BNE .vauhti
    LDA.W #$0001
    STA.L TG_LoppuKello
  .vauhti:
    JSR TG_PoistaVauhti
  .paluu:
    RTS

; Viholliset alkuarvoihin: paikka, kunto ja jäätyminen. Myös kuollut tulee takaisin.
TG_PalautaViholliset:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Viholliset,X
    CMP.W #!EiVihollisia
    BEQ .paluu
    CMP.W #EnemyPopulations_Kraid
    BEQ .paluu
    CMP.W #TG_Viholliset_motherbrain
    BEQ .paluu
    JSR TG_OmaPomo
    BCS .paluu
    LDA.W EnemyIndex
    PHA
    LDY.W #$0000
    LDX.W EnemyPopulationPointer
-   LDA.L EnemyPopulations_ID,X
    CMP.W #$FFFF
    BEQ +
    TYA
    PHK                                         ; rutiini päättyy RTS:ään: se palaa pankkinsa RTL:ään ja siitä tänne
    PEA.W .palasi-1
    PEA.W Disable_Enemy_Projectiles-2         ; sitä edeltävä käsky on RTL
    JML Respawn_Enemy                           ; X ja Y säilyvät
  .palasi:
    TYA
    CLC
    ADC.W #$0040
    TAY
    TXA
    CLC
    ADC.W #$0010
    TAX
    BRA -
+   PLA
    STA.W EnemyIndex
  .paluu:
    RTS

; Yritys alkaa ilman valmista vauhtia: muuten latauksen voisi hakea viivan takaa ja säästää sen ajan kellosta.
; Oikeassa yrityksessä kumpaakaan ei vielä ole, joten se ei muutu. Kesken lennon viivan ylittänyt ei saa ennätystä.
TG_PoistaVauhti:
    LDA.W SamusBoostTimer
    CMP.W #$0400                                ; ylätavu = vauhtiporras, 4 = täysi
    BCC +
    JSL Cancel_SpeedBoosting
    STZ.W SamusBoostTimer
+   LDA.W SpecialSamusPaletteType
    CMP.W #$0002
    BCS .lento
    STZ.W SpecialPaletteTimer                   ; hyppy katsoo vain tätä: lataus voi olla tallessa, vaikka Samus ei välky
    CMP.W #$0001                                ; shinesparkin lataus
    BNE .paluu
    STZ.W SpecialSamusPaletteType
    JSL LoadSamusSuitPalette
  .paluu:
    RTS
  .lento:
    CMP.W #$0007                                ; keskeytynyt Crystal Flash: spark on varastossa (flashsuit.asm)
    BNE +
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BEQ +
    LDA.W #$FFFF                                ; peli lopettaa flashin itse ja palauttaa värit
    STA.W SpecialPaletteTimer
    RTS
+   LDA.W #$0001
    STA.L TG_EiEnnatysta
    RTS

TG_Kello:
    JSR TG_KelloKay
    BEQ .paluu
    LDA.L TG_Hidastus
    BEQ +
    LDA.W #$0001
    STA.L TG_EiEnnatysta
+   LDA.L TG_Aika
    CMP.W #!TG_KelloKatto
    BCS .paluu
    INC
    STA.L TG_Aika
  .paluu:
    RTS

; Palauttaa Z = 0, kun kello käy: yritys on kesken tai lopputason osa on alussa tai lopussa.
TG_KelloKay:
    LDA.L TG_LoppuKello
    AND.W #$0001
    ORA.L TG_Kesken
    RTS

TG_Maali:
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.L TG_HuoneTiedot
    TAX
    LDA.W SamusXPosition
    CMP.L !TG_TiedotPankki+!TGT_MaaliX0,X
    BCC .paluu
    CMP.L !TG_TiedotPankki+!TGT_MaaliX1,X
    BEQ +
    BCS .paluu
+   LDA.W SamusYPosition
    CMP.L !TG_TiedotPankki+!TGT_MaaliY0,X
    BCC .paluu
    CMP.L !TG_TiedotPankki+!TGT_MaaliY1,X
    BEQ +
    BCS .paluu
+   JSL TG_MaaliSaavutettu
  .paluu:
    RTS

; Maali. Tekniikka kutsuu tätä itse, jos maali ei ole paikka vaan tapahtuma.
TG_MaaliSaavutettu:
    LDA.L TG_Kesken
    BEQ .paluu
    LDA.W #$0000
    STA.L TG_Kesken
    INC
    STA.L TG_Maalissa
    STA.L TG_Paluulla                           ; reitti takaisin alkuun aukeaa
    LDA.L TG_Aika
    JSL TG_TarkistaAika
    BCC +
    LDA.W #$0002
    STA.L TG_Maalissa
+   LDA.L SK_Kaynnissa
    BEQ +
    JSR SK_Maali
    BRA ++
+   LDA.L TG_HuoneTiedot                        ; lopputason viimeinen osa: kello pysähtyy. Malli ei lopeta pelaajan suoritusta
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Seuraava,X
    CMP.W #!TG_Listaan
    BNE +
    LDA.L TG_Malli
    BNE +
    LDA.W #$0002
    STA.L TG_LoppuKello
+
++  JSL TG_MaaliNaytto
  .paluu:
    RTL

; Kaikki ruudun vahingot on jo otettu, mutta peli ei ole vielä katsonut, loppuiko energia.
TG_Energia:
    LDA.W Energy
    BEQ .loppui
    BPL .paluu
  .loppui:
    LDA.W #$0001
    STA.W Energy
    LDA.L SK_Kaynnissa
    BNE .alusta
    JSR TG_TasonNumero
    CMP.W #$0003
    BCS .alusta
    TXA
    JSR TG_OnkoLoppu                            ; osa alkaa alusta
    BCS .alusta
    JSR TG_OnkoJatko                            ; jatkotasot ovat vaikeampia kuin taso 5
    BCS .alusta
    LDA.W MaxEnergy                             ; tasoilla 1-3 ei kuolla
    STA.W Energy
  .paluu:
    RTL
  .alusta:
    LDX.W #$0000
    JML TG_Uudestaan

; Samus koskee oveen. Ovi 0: seuraavan tason alkuun, tai listaan, jos sitä ei ole. Ovi 1: edellisen tason maaliovelle.
; Kutsu: BR_OviKohde. Ovi on Samukselle seinä.
TG_OviOsuma:
    LDA.L TG_Malli                              ; malli ei vaihda huonetta, vaikka Samus liukuisi maalista oveen
    BNE .paluu
    LDA.L SK_Kaynnissa
    BEQ +
    JSR SK_Ovi
    BCS .mene
    BRA .paluu
+   LDX.W CurrentBlockIndex
    LDA.L BTS,X
    AND.W #$007F
    BEQ .eteen
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Edellinen,X
    BRA .mene
  .eteen:
    LDA.L TG_LoppuOsa
    BEQ +
    LDA.W #!TG_Listaan
    BRA .mene
+   LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_Seuraava,X
  .mene:
    LDX.W #$0000
    JSL TG_Siirry
  .paluu:
    SEC
    RTL

TG_PohjanLoppu:
