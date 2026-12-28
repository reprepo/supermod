; Musta puku. Varjo-Samuksen voittaja saa sen boss rushiin ja Training Groundsiin, ja asetusvalikkoon ilmestyy sen kytkin.
;
; Pelin omiin väreihin ei kosketa. Pääsilmukka laskee Samuksen paletista tumman kopion, ja NMI kirjoittaa sen ruudun paletin päälle.
; Siksi häivytykset, puvun vaihdot ja välähdykset toimivat itsestään.

Puku_Lahde      = $7FFA30               ; pelin 16 väriä, joista kopio on laskettu
Puku_Varit      = $7FFA50               ; tumma kopio
Puku_Paalla     = $7FFA70               ; 1 = NMI kirjoittaa kopion
!Puku_Tallessa  = $70133C               ; SRAM: arvo ja sama käänteisenä. Mikä tahansa muu = pukua ei ole voitettu
!Puku_Pois      = $5650                 ; voitettu, mutta kytketty pois
!Puku_Kaytossa  = $5651
!Puku_Visiiri   = 4                     ; visiirin väri paletissa
!Puku_ValikonRivi = 7                   ; MenuOptionIndex
!Puku_RivinKohta  = (12*$40)
!Puku_SanojenVali = (8*2)               ; kuten NORMAL ja HARD: !V2_HardKohta-!V2_NormalKohta

org WaitForNMI+4                        ; SEP #$30 : LDA.B #$01 : STA.W NMI_Request
    JSL Puku_Ruutu
    NOP #3
warnpc WaitForNMI_wait+1

org UpdateOAM_CGRAM+$36                  ; LDX.B #$03 : STX.W $420B : RTS
    JSL Puku_NMI
    RTS

org Varjo_81Loppu

; C = 1, jos puku on voitettu. A = tallennettu arvo. X ja Y säilyvät.
Puku_OnkoAuki:
    LDA.L !Puku_Tallessa
    EOR.W #$FFFF
    CMP.L !Puku_Tallessa+2
    BNE .ei
    EOR.W #$FFFF
    CMP.W #!Puku_Kaytossa
    BEQ .kylla
    CMP.W #!Puku_Pois
    BEQ .kylla
  .ei:
    CLC
    RTL
  .kylla:
    SEC
    RTL

; Voitto: ensimmäisellä kerralla puku tulee heti päälle. Myöhemmin pelaajan valinta pysyy.
Puku_Voitettu:
    JSL Puku_OnkoAuki
    BCS .paluu
    LDA.W #!Puku_Kaytossa
; A = uusi arvo
Puku_Tallenna:
    STA.L !Puku_Tallessa
    EOR.W #$FFFF
    STA.L !Puku_Tallessa+2
Puku_Voitettu_paluu:
    RTL

; Valikon kytkin. Palauttaa A = 0 pois, 1 päällä.
Puku_Vaihda:
    JSL Puku_OnkoAuki
    EOR.W #!Puku_Pois^!Puku_Kaytossa
    PHA
    JSL Puku_Tallenna
    PLA
    AND.W #$0001
    RTL

; Joka ruudulla ennen NMI:n odotusta. A, X ja Y saavat muuttua, koska WaitForNMI on jo vaihtanut ne 8-bittisiksi.
Puku_Ruutu:
    REP #$30
    LDA.L BR_Tila
    BEQ .valmis
    LDA.L !Puku_Tallessa
    CMP.W #!Puku_Kaytossa
    BNE .pois
    JSL Puku_OnkoAuki
    BCC .pois
    LDX.W GameState                     ; muualla kuin pelissä paletti on valikon
    CPX.W #.tilatLoppu-.tilat
    BCS .pois
    LDA.L .tilat,X
    AND.W #$00FF
    BEQ .valmis
    LDX.W #$001E
    LDA.L Puku_Paalla
    CMP.W #$0001
    BEQ .vari
    LDA.W #$FFFF                        ; puku tuli päälle: kaikki värit lasketaan
-   STA.L Puku_Lahde,X
    DEX
    DEX
    BPL -
    LDX.W #$001E
  .vari:
    LDA.L Palettes_SpriteP4C0,X
    CMP.L Puku_Lahde,X
    BNE .laske
  .seuraava:
    DEX
    DEX
    BPL .vari
    LDA.W #$0001
    BRA .valmis
  .pois:
    LDA.W #$0000
  .valmis:
    STA.L Puku_Paalla
    SEP #$30
    LDA.B #$01                          ; korvatut käskyt
    STA.W NMI_Request
    RTL
  .laske:                               ; kirkkaus = punainen + vihreä + sininen, 0-93
    STA.L Puku_Lahde,X
    TAY
    AND.W #$001F
    STA.L Puku_Varit,X
    TYA
    LSR #5
    TAY
    AND.W #$001F
    CLC
    ADC.L Puku_Varit,X
    STA.L Puku_Varit,X
    TYA
    LSR #5
    AND.W #$001F
    CLC
    ADC.L Puku_Varit,X
    ASL
    CPX.W #!Puku_Visiiri*2
    BNE +
    CLC
    ADC.W #Puku_VisiirinVarit-Puku_PuvunVarit
+   PHX
    TAX
    LDA.L Puku_PuvunVarit,X
    PLX
    STA.L Puku_Varit,X
    BRA .seuraava
  .tilat:                               ; GameState: 7-$C peli, ovet ja tauon alku, $12 tauon loppu, $13-$17 kuolema ennen räjähdystä
    db 0,0,0,0,0,0,0,1, 1,1,1,1,1,0,0,0, 0,0,1,1,1,1,1,1, 0,0,0,1
  .tilatLoppu:

macro Puku_Vari(r, g, b)
    dw (<r>)|((<g>)<<5)|((<b>)<<10)
endmacro
Puku_PuvunVarit:                        ; varjot mustia, korostukset kylmän harmaita
    !n = 0
    while !n < 94
        %Puku_Vari((!n/12)+((!n*!n)/520), (!n/12)+((!n*!n)/520), (!n/10)+((!n*!n)/480))
        !n #= !n+1
    endif
Puku_VisiirinVarit:
    !n = 0
    while !n < 94
        %Puku_Vari((!n/4)+8, !n/18, !n/14)
        !n #= !n+1
    endif

; NMI: DB = $80, A 16-bittinen, X 8-bittinen. DMA-kanavalla 1 on vielä paletin asetukset.
Puku_NMI:
    LDX.B #$03                          ; korvatut käskyt
    STX.W $420B
    LDA.L Puku_Paalla
    BEQ .paluu
    LDA.W #Puku_Varit
    STA.W $4312
    LDX.B #Puku_Varit>>16
    STX.W $4314
    LDA.W #$0020
    STA.W $4315
    LDX.B #$C0                          ; spritepaletti 4
    STX.W $2121
    LDX.B #$02
    STX.W $420B
  .paluu:
    RTL
warnpc !ROM_Varjo_81_Loppu+1

; --- Asetusvalikko --------------------------------------------------------------

org BR_Valikko82Loppu

; Kun puku on voitettu, valikossa on rivi BLACK SUIT. Kahdeksan riviä ei mahdu väljästi, joten ne ovat neljänä ryhmänä, joiden välit
; ovat yhtä suuret: pelitilat, BLACK SUIT, kielet ja asetukset. Kutsu: BR_MuokkaaValikko, DB = $82.
Puku_ValikonTeksti:
    JSL Puku_OnkoAuki
    BCC .paluu
    AND.W #$0001
    PHA
    LDY.W #.siirrot
    JSR BR_SiirraRivit
    LDX.W #.ala-.yla-2
-   LDA.W .yla,X
    STA.L GameOptionsTilemap_Options+!Puku_RivinKohta+(4*2),X
    LDA.W .ala,X
    STA.L GameOptionsTilemap_Options+!Puku_RivinKohta+$40+(4*2),X
    DEX
    DEX
    BPL -
    PLA                                         ; valitsematon sana himmeäksi
    BNE +
    LDA.W #!Puku_SanojenVali
    BRA ++
+   LDA.W #$0000
++  TAX
    LDY.W #$0004
-   LDA.L GameOptionsTilemap_Options+!Puku_RivinKohta+(15*2),X
    ORA.W #$0400
    STA.L GameOptionsTilemap_Options+!Puku_RivinKohta+(15*2),X
    LDA.L GameOptionsTilemap_Options+!Puku_RivinKohta+$40+(15*2),X
    ORA.W #$0400
    STA.L GameOptionsTilemap_Options+!Puku_RivinKohta+$40+(15*2),X
    INX
    INX
    DEY
    BNE -
  .paluu:
    RTS
  .siirrot:     ; lähde, kohde; rivi 3 on tyhjä
    dw  8*$40, 7*$40,   9*$40, 8*$40                    ; BOSS RUSH    8 -> 7
    dw 11*$40, 9*$40,  12*$40,10*$40,   3*$40,11*$40    ; TRAINING    11 -> 9
    dw 17*$40,18*$40,  16*$40,17*$40                    ; JAPANESE    16 -> 17
    dw 15*$40,16*$40,  14*$40,15*$40,   3*$40,14*$40    ; ENGLISH     14 -> 15
    dw 20*$40,21*$40,  19*$40,20*$40,   3*$40,19*$40    ; CONTROLLER  19 -> 20
    dw $FFFF
  .yla:                                         ; BLACK SUIT  OFF  ON: samat sarakkeet kuin sanoilla NORMAL ja HARD
    dw $000B,$0025,$000A,$000C,$0024,$000F,$002B,$002D,$0022,$002C,$000F
    dw $0000,$000E,$000E,$000F,$000F,$000F,$000F,$000F,$0000,$0027
  .ala:
    dw $001B,$0035,$001A,$001C,$0034,$000F,$003B,$0010,$0011,$0011,$000F
    dw $0010,$001F,$001F,$000F,$000F,$000F,$000F,$000F,$0010,$0037

; X = nuolten taulukko. Voitettu puku ottaa käyttöön pidemmät taulukot. A muuttuu.
Puku_ValikonNuolet:
    JSL Puku_OnkoAuki
    BCC +
    TXA
    CLC
    ADC.W #BR_ValikonNuolet_seuraavaPuku-BR_ValikonNuolet_seuraava
    TAX
+   RTS

; Osoittimen kohta: A = siirto taulukossa DP_Temp12. Voitetulla puvulla asetusvalikon rivit ovat eri paikoissa. X säilyy.
Puku_OsoittimenKohta:
    LDA.B DP_Temp12
    CMP.W #BR_ValikonOsoitin
    BNE +
    JSL Puku_OnkoAuki
    BCC +
    LDA.W #BR_ValikonOsoitin_puku
    STA.B DP_Temp12
+   LDA.W MenuOptionIndex                       ; korvatut käskyt
    ASL
    ASL
    RTS

warnpc !ROM_Valikko_82_Loppu+1
