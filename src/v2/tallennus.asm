; HARD-pomot tavallisessa pelissä.
;
; V2_PeliValinta on koko pelin vaikeus. BR_Vaikea on 1 vain elossa olevan pomon huoneessa, joten muualla ja voitetun pomon
; huoneessa peli on alkuperäinen.
;
; Tallennuspaikan merkintä kertoo, mikä paikka on aloitettu HARDina. Se on tallennuspaikkojen ulkopuolella, joten paikkojen
; sisältö on sama kuin alkuperäisessä pelissä. Merkintä on sidottu paikan tarkistussummaan: jos jokin muu ROM tallentaa samaan
; paikkaan, merkintä lakkaa olemasta voimassa. NORMAL-peli ei kirjoita mitään, ellei paikassa ole vanhaa merkintää.

!V2_Merkinnat  = $701330        ; kolme paikkaa, 4 tavua kukin: summa EOR !V2_MerkinnanAvain ja sama käänteisenä
!V2_MerkinnanAvain = $4844

org $819A98                     ; tallennuspaikka on kopioitu: INC.W PauseMenu_MenuIndex : LDX.W #$0500
    JSL V2_KopioiMerkinta
    NOP #2

org FileSelectMenu_Index10_1C_ReloadMain_loadTilemap    ; SAMUS DATA: LDY #Tilemap_FileSelect_exit : LDX #$0688
    JSL V2_NaytaHardTallennukset
    NOP #2

org !ROM_Varjo_85_Alku

; Tavallisessa pelissä tullaan huoneeseen, jonka otsikko on X. X ja Y säilyvät. Boss rushissa BR_Vaikea on aina kierroksen vaikeus.
V2_HuoneVaihtuu:
    LDA.L V2_PeliValinta
    BEQ .valmis
    PHX
    TXA
    LDX.W #(!BR_Pomoja-1)*2
-   CMP.L BR_PomoHuoneet,X
    BEQ .pomo
    DEX
    DEX
    BPL -
    LDA.W #$0000
    BRA .paluu
  .pomo:
    LDA.L BR_PomoBitit,X
    PHA
    LDA.L BR_PomoAlueet,X
    TAX
    PLA
    AND.L SRAMMirror_Boss,X     ; tavun voittoliput
    BEQ +
    LDA.W #$0001
+   EOR.W #$0001
  .paluu:
    PLX
  .valmis:
    STA.L BR_Vaikea
    LDA.W #$0000
    STA.L HP_ValkeaSade
    RTL

; A = tallennuspaikka 0-2, johon peli juuri tallennettiin.
V2_MerkitseTallennus:
    PHX
    AND.W #$0003
    ASL
    TAX
    LDA.L V2_PeliValinta
    BEQ .tavallinen
    LDA.L SRAM_Checksum0,X
    EOR.W #!V2_MerkinnanAvain
    PHA
    TXA
    ASL
    TAX
    PLA
    STA.L !V2_Merkinnat,X
    EOR.W #$FFFF
    STA.L !V2_Merkinnat+2,X
    PLX
    RTL
  .tavallinen:
    TXA
    ASL
    TAX
    LDA.L !V2_Merkinnat,X
    EOR.W #$FFFF
    CMP.L !V2_Merkinnat+2,X
    BNE .paluu                  ; merkintää ei ole
    LDA.W #$0000
    STA.L !V2_Merkinnat,X
    STA.L !V2_Merkinnat+2,X
  .paluu:
    PLX
    RTL

; A = tallennuspaikka 0-2. C = 1, jos sen peli on aloitettu HARDina.
V2_OnkoHardTallennus:
    PHX
    AND.W #$0003
    ASL
    PHA
    ASL
    TAX
    LDA.L !V2_Merkinnat,X
    EOR.W #$FFFF
    CMP.L !V2_Merkinnat+2,X
    BNE .ei
    EOR.W #!V2_MerkinnanAvain^$FFFF
    PLX
    CMP.L SRAM_Checksum0,X
    BNE +
    PLX                         ; C = 1, koska verratut olivat samat
    RTL
  .ei:
    PLX
+   PLX
    CLC
    RTL

; Tallennuspaikan kopio on samaa vaikeutta.
V2_KopioiMerkinta:
    LDA.L V2_PeliValinta
    PHA
    LDA.W TitleMenu_FileCopySrcFileClearSlot
    JSL V2_OnkoHardTallennus
    LDA.W #$0000
    ROL
    STA.L V2_PeliValinta
    LDA.W TitleMenu_FileCopyDestSlot
    JSL V2_MerkitseTallennus
    JSL HP_KopioiKuolemat
    PLA
    STA.L V2_PeliValinta
    INC.W PauseMenu_MenuIndex   ; korvatut käskyt
    LDX.W #$0500
    RTL

; SAMUS DATA -ruutu: HARD-pelin paikan nimen alle tulee sana HARD. Muiden paikkojen rivit eivät muutu.
V2_NaytaHardTallennukset:
    LDY.W #$0002
  .paikka:
    TYA
    ASL
    TAX
    LDA.W NonEmptySaveSlots
    AND.L .bitit,X
    BEQ .seuraava
    TYA
    JSL V2_OnkoHardTallennus
    BCC .seuraava
    LDA.L .kohdat,X
    TAX
    LDA.W #$2071                ; valikon pienet kirjaimet alkavat laatasta $206A = A
    STA.L MenuTilemap,X
    LDA.W #$206A
    STA.L MenuTilemap+2,X
    LDA.W #$207B
    STA.L MenuTilemap+4,X
    LDA.W #$206D
    STA.L MenuTilemap+6,X
    JSL HP_NaytaKuolematValikossa
  .seuraava:
    DEY
    BPL .paikka
    LDY.W #Tilemap_FileSelect_exit      ; korvatut käskyt
    LDX.W #$0688
    RTL
  .bitit:
    dw $0001,$0002,$0004
  .kohdat:                      ; rivit 7, 12 ja 17, sarake 3: nimen SAMUS A alla
    dw (7*$40)+6,(12*$40)+6,(17*$40)+6

warnpc !ROM_Varjo_85_Loppu+1
