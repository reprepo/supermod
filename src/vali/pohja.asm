; Välihuoneen tiedot ja alustus. Koodi on pankissa $9B ja kutsutaan JSL:llä.

; Taulukon Vali_Tiedot_<n> kentät tavuina. Järjestys on tyokalut/huoneet.py:n vali_asm.
!VT_Valo      = 0               ; kirkkaus 0-16, kun huone latautuu
!VT_Viesti    = 2               ; laattasarake, jonka jälkeen uudet kyvyt kerrotaan
!VT_Ovirivi   = 4               ; vasemman oven ylin rivi
!VT_JalustaY  = 6               ; jalustojen esineiden rivi. Kansi on sen alla, ja lattia neljä riviä kannen alla
!VT_JalustaX  = 8               ; kolme saraketta: energia, ammukset, kyky
!VT_Pylvas    = 14              ; jalustan pylvään kolme laattaa ylhäältä alas
!VT_Vihjeet   = 20              ; kolme paikkaa: x ja y laattoina. Helppo, perustekniikka, vaikea
!VT_Tehoste   = 32              ; tehosteen kaksi rutiinia: alustus ja joka ruutu
!VT_Varjo     = 34              ; varjon vilahduksen x ja y pikseleinä, 0 = ei varjoa
!VT_OikeaOvi  = 38              ; oikean oven ylin rivi
!VT_OikeaOvi2 = 40              ; toisen oikean oven ylin rivi (huone 9), $FFFF = ei ole

!Vali_Otsikko = 13              ; huoneen otsikon koko pankissa $8F
!Vali_Huoneita = 9

!Reitti_Sarake = 83             ; käytävän salainen reitti: murenevan lattian vasen yläkulma, 3 x 4 laattaa
!Reitti_Rivi = 10
!Reitti_Riveja = 4
!Reitti_Etaisyys = 88           ; pikseliä, joiden päästä lattia alkaa murentua kävelijän edestä

; Huoneen aikainen muisti, !Vali_RAM_Alku. Nollautuu latauksessa.
Vali_Tieto    = !Vali_RAM_Alku+$00      ; huoneen taulukko Vali_Tiedot_<n>, 0 = ei välihuoneessa
Vali_Vihje    = !Vali_RAM_Alku+$02      ; huoneen vihjeen järjestysnumero 0-2
Vali_Ruudut   = !Vali_RAM_Alku+$04      ; ruutuja huoneen alusta
!Vali_TehosteMuisti = !Vali_RAM_Alku+$40

Vali_Taulukko:
    dw Vali_Tiedot_1, Vali_Tiedot_2, Vali_Tiedot_3, Vali_Tiedot_4, Vali_Tiedot_5
    dw Vali_Tiedot_6, Vali_Tiedot_7, Vali_Tiedot_8, Vali_Tiedot_9
incsrc "vali_tiedot.asm"

; Palauttaa C = 1 ja A = välihuoneen numero 1-9, kun RoomPointer on välihuone. Muuten C = 0. X ja Y säilyvät.
Vali_Numero:
    LDA.W RoomPointer
    SEC
    SBC.W #Huone_Vali_1
    CMP.W #!Vali_Otsikko*!Vali_Huoneita
    BCS .ei
    PHX
    LDX.W #$0000
  .jako:
    INX
    SEC
    SBC.W #!Vali_Otsikko
    BPL .jako
    TXA
    PLX
    SEC
    RTL
  .ei:
    CLC
    RTL

; Huoneen setup-ASM: kenttä ja laattataulu ovat valmiina, mutta huonetta ei ole vielä piirretty.
Vali_Alusta:
    PHB
    PHK
    PLB
    LDX.W #!Vali_RAM_Koko-2
    LDA.W #$0000
  .nollaa:
    STA.L !Vali_RAM_Alku,X
    DEX
    DEX
    BPL .nollaa
    STA.L BR_VarjoVilahti
    JSL Vali_Numero
    STA.L BR_Valihuone
    ASL
    TAX
    LDA.W Vali_Taulukko-2,X
    STA.L Vali_Tieto
    TAX
    LDA.W #$9000                ; vasen ovi sulkeutuu harmaaksi eikä aukea koskaan
    STA.B DP_Temp16
    LDA.W !VT_Ovirivi,X
    XBA
    ORA.W #$0001
    LDY.W #PLMEntries_greyDoorFacingRight
    JSR Vali_LuoPLM
    LDA.L BR_Valinta
    CMP.W #$0001
    BNE .eiValintaa
    LDY.W #PLM_Valinta_Energia
    LDA.W #1
    JSR .jalusta
    LDY.W #PLM_Valinta_Ammukset
    LDA.W #2
    JSR .jalusta
    LDA.L BR_ValintaKyky
    BEQ .oikeaOvi               ; ei tarjottavaa kykyä: kolmatta jalustaa ei ole
    LDY.W #PLM_Valinta_Kyky
    LDA.W #3
    JSR .jalusta
  .oikeaOvi:                    ; oikea ovi on harmaa, kunnes jalustalta on valittu
    STZ.B DP_Temp16
    LDA.L Vali_Tieto
    TAX
    LDA.W !VT_OikeaOvi,X
    JSR .harmaaOvi
    LDA.W !VT_OikeaOvi2,X
    BMI .eiValintaa
    JSR .harmaaOvi
  .eiValintaa:
    JSR Vihje_Alusta
    JSR Vali_Reitti
    JSR Vilahdus_Alusta
    LDX.W RoomStatePointer
    LDA.L RoomStates_musicData,X
    AND.W #$00FF
    BNE +
    JSL QueueMusicDataOrTrack_8FrameDelay       ; A = 0: huone ilman musiikkia on hiljainen
+   LDA.L Vali_Tieto
    TAX
    LDA.W !VT_Valo,X
    JSL Huone_AlustaValo
    LDA.L Vali_Tieto
    TAX
    LDY.W !VT_Tehoste,X
    LDA.W $0000,Y
    BEQ .valmis
    TYX
    JSR.W ($0000,X)
  .valmis:
    PLB
    RTL

; Y = PLM, A = valinnan numero 1-3.
  .jalusta:
    STA.B DP_Temp16
    LDA.L Vali_Tieto
    TAX
    PHX
    LDA.W !VT_JalustaY,X
    XBA
    STA.B DP_Temp12
    TXA
    CLC
    ADC.B DP_Temp16
    ADC.B DP_Temp16
    TAX
    LDA.W !VT_JalustaX-2,X
    ORA.B DP_Temp12
    PLX
    BRA Vali_LuoPLM

; A = oikean oven ylin rivi. Luo harmaan oven luukulle (RoomWidthBlocks - 2). X säilyy.
  .harmaaOvi:
    XBA
    STA.B DP_Temp12
    LDA.W RoomWidthBlocks
    DEC
    DEC
    ORA.B DP_Temp12
    LDY.W #PLM_ValintaOvi

; Luo huoneen PLM:n. Y = PLM, A = x ja y tavuina, DP_Temp16 = argumentti. Luettelo tehdään työmuistiin, joka näkyy myös
; pankissa $8F, joten ROMissa ei tarvita omaa listaa joka huoneelle. X säilyy.
Vali_LuoPLM:
    STA.B DP_Temp14
    STY.B DP_Temp12
    PHX
    LDX.W #DP_Temp12
    JSL Spawn_Room_PLM
    PLX
    RTS

; Käytävä on kahden ruudun korkuinen, mutta alempi kerros näkyy vasta, kun salainen reitti aukeaa.
Vali_Reitti:
    LDA.L BR_Valihuone
    CMP.W #!Vali_Huoneita
    BNE .paluu
    LDX.W #$0004
  .vieritys:                    ; yläkerta: 1 = kamera ei laske, alakerta: 0 = kamera ei mene sinne
    LDA.W #$0101
    STA.L Scrolls,X
    LDA.W #$0000
    STA.L Scrolls+6,X
    DEX
    DEX
    BPL .vieritys
    LDA.L BR_Reitti
    BEQ .paluu
    STZ.B DP_Temp16
    LDX.W #!Reitti_Riveja-1
  .rivi:
    TXA
    CLC
    ADC.W #!Reitti_Rivi
    XBA
    ORA.W #!Reitti_Sarake
    LDY.W #PLM_Reitti
    JSR Vali_LuoPLM
    DEX
    BPL .rivi
  .paluu:
    RTS

; PLM_Reitti odottaa Samusta. C = 1, kun lattia alkaa murentua. X ja Y säilyvät.
; Murtuminen kestää 25 ruutua, ja Speed Boosterilla Samus kulkee lähes 10 pikseliä ruudussa. Siksi etäisyys kasvaa vauhdin mukaan:
; 32 + 28 kertaa vauhti, mutta vähintään !Reitti_Etaisyys. Muuten hän juoksisi yli ennen kuin lattia on poissa.
Vali_ReittiAukeaa:
    LDA.W TotalSamusXSpeed
    ASL #2
    STA.B DP_Temp12
    ASL #3
    SEC
    SBC.B DP_Temp12
    CLC
    ADC.W #32
    CMP.W #!Reitti_Etaisyys
    BCS +
    LDA.W #!Reitti_Etaisyys
+   CLC
    ADC.W SamusXPosition
    CMP.W #!Reitti_Sarake*16
    BCC .paluu
    LDA.W #$000A                ; sama pieni tärinä kuin huoneen 2 askelissa
    STA.W EarthquakeType
    LDA.W #$0028
    STA.W EarthquakeTimer
    SEP #$20
    LDA.B #$02                  ; ylempi ruutu saa vieriä alas asti, ja alempi tulee esiin
    STA.L Scrolls+5
    DEC
    STA.L Scrolls+11
    REP #$20
    SEC
  .paluu:
    RTL

; Huoneen main-ASM, joka ruudulla spritejen piirron jälkeen.
Vali_Ruutu:
    PHB
    PHK
    PLB
    LDA.L Vali_Ruudut
    INC
    STA.L Vali_Ruudut
    JSR Vali_ValintaNimet
    JSR Vilahdus_Ruutu
    LDA.L Vali_Tieto
    TAX
    LDY.W !VT_Tehoste,X
    LDA.W $0002,Y
    BEQ .valmis
    TYX
    JSR.W ($0002,X)
  .valmis:
    PLB
    RTL

; Ovi pomon huoneesta välihuoneeseen BR_Pomo. Palauttaa A = oven otsikko. Jos pomon huoneesta poistuttiin muualle kuin oikealle
; (BR_PaikkaX), asettaa myös Samuksen korkeuden: ovet ovat eri riveillä.
Vali_Tulo:
    PHB
    PHK
    PLB
    LDA.L BR_Pomo
    ASL
    TAX
    LDA.L BR_PaikkaX
    BEQ +
    LDY.W Vali_Taulukko-2,X
    LDA.W !VT_Ovirivi,Y
    ASL #4
    CLC
    ADC.W #!Huone_OviY-(6*16)
    STA.L BR_PaikkaY
+   LDA.W .ovet-2,X
    PLB
    RTL

  .ovet:
    dw Ovi_Vali_1, Ovi_Vali_2, Ovi_Vali_3, Ovi_Vali_4, Ovi_Vali_5, Ovi_Vali_6, Ovi_Vali_7, Ovi_Vali_8, Ovi_Vali_9

; Palauttaa C = 1 ja A = Samuksen x, jonka jälkeen seuraavan pomon kyvyt kerrotaan. C = 0: huone ei ole välihuone.
Vali_ViestinPaikka:
    JSL Vali_Numero
    BCC .paluu
    PHX
    LDA.L Vali_Tieto
    TAX
    LDA.L $9B0000+!VT_Viesti,X
    ASL #4
    PLX
    SEC
  .paluu:
    RTL
