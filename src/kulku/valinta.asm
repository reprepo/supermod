; Kyvyt ja välihuoneen valinta. Kyvyt tulevat pomoittain, mutta osa arvotaan puuttuviksi. Osassa välihuoneista on (BR_Valintahuoneet)
; kolme jalustaa: energiaa, ammuksia tai yksi puuttuva kyky. Täydennyksen ottaja jää ilman kykyä, ja se voi tulla tarjolle
; myöhemmin uudestaan. Kaikki arvottavat pomot ja uloskäynnit onnistuvat ilman näitä kykyjä.

!Valinta_Energiaa      = 1500    ; täyttää tavalliset tankit aina: maksimi on 1499. Varatankit eivät täyty
!Valinta_Ohjuksia      = 100
!Valinta_OhjuksiaAlussa = 100    ; ensimmäinen valinta, ennen Kraidia: superohjukset tulevat silloin joka tapauksessa täytenä
!Valinta_EkaHuone      = 2      ; BR_Pomo ensimmäisessä valintahuoneessa. HARDissa valinta on jo huoneessa 1, ja siihen pätee sama
!Valinta_Superohjuksia = 50      ; sama kuin maksimi

org BR_PomokorjauksetLoppu

; Kykyjen numerot ovat muisti.asm:ssä BR_ValintaKyvyn kohdalla.
BR_KykyEsineet:
    dw 0, !Morph, !Bombs, 0, !HiJump, 0, !Varia, !Speed, 0, 0, !Grapple, !Gravity, !SpaceJump, !SpringBall, 0, !Screw, !XRay
BR_KykySateet:
    dw 0, 0, 0, !Charge, 0, !Spazer, 0, 0, !Ice, !Wave, 0, 0, 0, 0, !Plasma, 0, 0
!Kykyja = 16
!Kyky_Spazer = 5

; Mistä arvotaan puuttuva kyky, kun BR_Pomo tulee vuoroon. Pakolliset eivät ole mukana: Morph, Bombs ja Charge tulevat ennen
; ensimmäistä valintaa. Gravity suojaa kuumuudelta, vaikka Varia puuttuisi, ja ilman sitä Draygonia ei voi juuri väistää.
BR_Arvonnat:
    dw 0, 0, BR_Arvonta1, BR_Arvonta2, 0, 0, 0, BR_Arvonta4, 0, 0
BR_Arvonta1: dw 4, 5, 0             ; pomo 3: Hi-Jump, Spazer
BR_Arvonta2: dw 6, 7, 8, 9, 10, 0   ; pomot 4-5: Varia, Speed Booster, Ice, Wave, Grapple
BR_Arvonta4: dw 12, 13, 14, 15, 0   ; pomot 8-9: Space Jump, Spring Ball, Plasma, Screw Attack


; Kerran jokaista pomoa kohti, kun matka välihuoneeseen alkaa: arpoo puuttuvan kyvyn, antaa muut ja valmistelee huoneen valinnan.
BR_AnnaKyvyt:
    LDA.L BR_Pomo
    INC
    CMP.L BR_Annettu        ; Samus voi osua samalla ruudulla usean oven laattaan
    BEQ .paluu
    STA.L BR_Annettu
    PHX
    LDA.W #$0000
    STA.L BR_Valinta
    STA.L BR_ValintaKyky
    STA.L BR_Valittu
    JSR BR_ArvoPuuttuva
    JSR BR_PaivitaKyvyt
    JSR BR_AnnaAseet
    JSR BR_TarjoaKyky
    PLX
  .paluu:
    RTL


BR_ArvoPuuttuva:
    LDA.L BR_Pomo
    ASL
    TAX
    LDA.L BR_Arvonnat,X
    BEQ .paluu
    TAX
    JSR BR_KeraaEhdokkaat
    JSR BR_Arvo
    ASL
    TAX
    LDA.L BR_KykyEsineet,X
    ORA.L BR_PuuttuuEsineet
    STA.L BR_PuuttuuEsineet
    LDA.L BR_KykySateet,X
    ORA.L BR_PuuttuuSateet
    STA.L BR_PuuttuuSateet
  .paluu:
    RTS


; Laskee vuorossa olevan pomon mukaiset kyvyt. Pelaajan pois kytkemät pysyvät pois, uudet kytketään päälle.
BR_PaivitaKyvyt:
    LDA.L BR_Pomo
    ASL
    TAX
    LDA.L BR_PuuttuuEsineet
    EOR.W #$FFFF
    AND.L BR_PomoKyvyt,X
    ORA.L BR_ValitutEsineet
    PHA
    LDA.W CollectedItems
    EOR.W #$FFFF
    AND.B $01,S             ; uudet
    ORA.W EquippedItems
    STA.W EquippedItems
    PLA
    STA.W CollectedItems
    LDA.L BR_PuuttuuSateet
    EOR.W #$FFFF
    AND.L BR_PomoSateet,X
    ORA.L BR_ValitutSateet
    CPX.W #(!BR_Pomoja-1)*2
    BEQ .motherBrain
    BIT.W #!Plasma
    BEQ .sateet
    AND.W #~!Spazer         ; Plasma tulee Spazerin tilalle. Jos Plasma puuttuu, Spazer jää
    BRA .sateet
  .motherBrain:             ; Mother Brainissa Samuksella on aina myös Spazer (käyttäjän pyyntö 28.12.2026)
    ORA.W #!Spazer
    PHA
    LDA.W CollectedBeams
    BIT.W #!Spazer
    BNE +
    LDA.W #$0001
    STA.L BR_SpazerUusi
+   PLA
  .sateet:
    PHA
    LDA.W CollectedBeams
    EOR.W #$FFFF
    AND.B $01,S
    PHA                     ; uudet
    ORA.W EquippedBeams
    AND.B $03,S             ; korvattu säde pois
    STA.W EquippedBeams
    PLA
    BIT.W #!Spazer|!Plasma
    BEQ +
    LDA.B $01,S
    BIT.W #!Plasma
    BEQ +
    LDA.W #!Spazer          ; uusina ne eivät tule päälle yhtä aikaa: Plasma jää. Muuten pelaajan valinta säilyy
    TRB.W EquippedBeams
+   PLA
    STA.W CollectedBeams
    LDA.W CollectedItems
    BIT.W #!Grapple
    BEQ +
    JSL AddGrappleToHUDTilemap
+   LDA.W CollectedItems
    BIT.W #!XRay
    BEQ +
    JSL AddXrayToHUDTilemap
+   RTS


; Antaa vuorossa olevaan pomoon mennessä saadut aseet. Uusi ase tulee kerran täytenä: maksimi kertoo, onko se jo saatu.
BR_AnnaAseet:
    LDA.L BR_Pomo
    CMP.W #!BR_SuperohjuksetPomo
    BCC .eiSuperohjuksia
    LDA.W MaxSuperMissiles
    BNE .eiSuperohjuksia
    LDA.W #!BR_AseitaTaynna
    STA.W SuperMissiles
    STA.W MaxSuperMissiles
    JSL AddSuperMissilesToHUDTilemap
  .eiSuperohjuksia:
    LDA.L BR_Pomo
    CMP.W #!BR_PowerBombitPomo
    BCC .paluu
    LDA.W MaxPowerBombs
    BNE .paluu
    LDA.W #!BR_AseitaTaynna
    STA.W PowerBombs
    STA.W MaxPowerBombs
    JSL AddPowerBombsToHUDTilemap
  .paluu:
    RTS


; Missä välihuoneissa on valinta, voitettujen pomojen mukaan 0-10: 0 = ei, 1 = aina, 2 = vain vaikeutetuilla pomoilla (HARD).
BR_Valintahuoneet:
    db 0, 2,1,0,1,2, 1,2,1,2,0

; Kykyjalustalle tulee jokin puuttuvista. Jos mitään ei puutu, siinä on yksi kyky etuajassa: Bomb Torizon jälkeen Hi-Jump tai
; Spazer, muulloin yksi pomojen 8-9 kyvyistä. Jos Samuksella on jo nekin, BR_ValintaKyky jää nollaksi eikä kolmatta jalustaa tule.
BR_TarjoaKyky:
    LDA.L BR_Pomo
    TAX
    LDA.L BR_Valintahuoneet,X
    AND.W #$00FF
    BEQ .paluu
    DEC
    BEQ .valinta
    LDA.L BR_Vaikea
    BEQ .paluu
  .valinta:
    JSL GenerateRandomNumber    ; puuttuva arvottiin samalla ruudulla: tarjous ei saa riippua siitä
    LDA.W #$0001
    STA.L BR_Valinta
    LDA.W #!Kykyja
  .puuttuvat:
    PHA
    JSR BR_OnkoPuuttuva
    BCC .seuraava
    LDA.B $01,S
    CMP.W #!Kyky_Spazer
    BNE .ehdokas
    LDA.W CollectedBeams
    BIT.W #!Plasma|!Spazer
    BNE .seuraava           ; Plasma on jo sen tilalla, tai Spazer tuli Mother Brainiin
  .ehdokas:
    LDA.B $01,S
    JSR BR_LisaaEhdokas
  .seuraava:
    PLA
    DEC
    BNE .puuttuvat
    JSR BR_Arvo
    BNE .tarjoa
    LDX.W #BR_Arvonta1
    LDA.L BR_Pomo
    DEC
    BEQ +
    LDX.W #BR_Arvonta4
+   JSR BR_KeraaEhdokkaat
    JSR BR_Arvo
  .tarjoa:
    STA.L BR_ValintaKyky
  .paluu:
    RTS


; A = kyvyn numero. C = kyky puuttuu.
BR_OnkoPuuttuva:
    ASL
    TAX
    LDA.L BR_PuuttuuEsineet
    AND.L BR_KykyEsineet,X
    BNE .puuttuu
    LDA.L BR_PuuttuuSateet
    AND.L BR_KykySateet,X
    BNE .puuttuu
    CLC
    RTS
  .puuttuu:
    SEC
    RTS

; A = kyvyn numero. C = kyky on otettu jalustalta.
BR_OnkoValittu:
    ASL
    TAX
    LDA.L BR_ValitutEsineet
    AND.L BR_KykyEsineet,X
    BNE .valittu
    LDA.L BR_ValitutSateet
    AND.L BR_KykySateet,X
    BNE .valittu
    CLC
    RTS
  .valittu:
    SEC
    RTS


; X = lista kykyjen numeroista. Ehdokkaiksi tulevat ne, joita Samuksella ei ole.
BR_KeraaEhdokkaat:
    LDA.L BR_KykyEsineet&$FF0000,X
    BEQ .paluu
    PHX
    PHA
    ASL
    TAX
    LDA.W CollectedItems
    AND.L BR_KykyEsineet,X
    BNE .onJo
    LDA.W CollectedBeams
    AND.L BR_KykySateet,X
    BNE .onJo
    LDA.B $01,S
    JSR BR_LisaaEhdokas
  .onJo:
    PLA
    PLX
    INX
    INX
    BRA BR_KeraaEhdokkaat
  .paluu:
    RTS

BR_LisaaEhdokas:
    PHA
    LDA.L BR_Ehdokkaita
    ASL
    TAX
    LSR
    INC
    STA.L BR_Ehdokkaita
    PLA
    STA.L BR_Ehdokkaat,X
    RTS

; Palauttaa A:ssa yhden ehdokkaista ja tyhjentää listan. 0 = ehdokkaita ei ole. Pelin satunnaisluku vaihtuu joka ruudulla, joten
; tulos riippuu siitä, milloin pelaaja kulkee ovesta. BR_ArvontaLukko on testejä varten: sen kyky voittaa, jos se on ehdolla.
BR_Arvo:
    LDA.L BR_Ehdokkaita
    BEQ .paluu
    DEC
    ASL
    TAX
    LDA.L BR_ArvontaLukko
    BEQ .satunnainen
  .lukittu:
    CMP.L BR_Ehdokkaat,X
    BEQ .valmis
    DEX
    DEX
    BPL .lukittu
  .satunnainen:
    LDA.W RandomNumberSeed
    XBA                     ; alimmat bitit toistuvat neljän ruudun välein
    AND.W #$00FF
  .jako:
    CMP.L BR_Ehdokkaita
    BCC .jaettu
    SBC.L BR_Ehdokkaita
    BRA .jako
  .jaettu:
    ASL
    TAX
  .valmis:
    LDA.W #$0000
    STA.L BR_Ehdokkaita
    LDA.L BR_Ehdokkaat,X
  .paluu:
    RTS


; Huoneet kutsuu, kun Samus koskee jalustan esineeseen. A = 1 energia, 2 ammukset, 3 kyky. Vain ensimmäinen kosketus kelpaa.
; Vaikutus tulee saman ruudun lopussa (BR_TeeValinta).
BR_Valitse:
    PHA
    LDA.L BR_Valinta
    CMP.W #$0001
    BNE .ei
    LDA.L BR_Valittu
    BNE .ei
    LDA.B $01,S
    CMP.W #$0003
    BNE .kelpaa
    LDA.L BR_ValintaKyky
    BEQ .ei                 ; tyhjä jalusta
  .kelpaa:
    PLA
    STA.L BR_Valittu
    RTL
  .ei:
    PLA
    RTL


; HARDissa valintoja on enemmän, joten niillä on omat määränsä. Ensimmäinen valinta on sama kuin NORMALissa.
!Valinta_HardEnergiaa      = 750
!Valinta_HardOhjuksia      = 50
!Valinta_HardSuperohjuksia = 25

; Joka ruudulla boss rushissa.
BR_TeeValinta:
    LDA.L BR_Valinta
    CMP.W #$0001
    BNE .paluu
    LDA.L BR_Valittu
    BEQ .paluu
    PHA
    LDA.W #$0002
    STA.L BR_Valinta
    PLA
    DEC
    BEQ .energia
    DEC
    BEQ .ammukset
    LDA.L BR_ValintaKyky
    STA.L BR_ViestiKyky
    ASL
    TAX
    LDA.L BR_KykyEsineet,X
    ORA.L BR_ValitutEsineet
    STA.L BR_ValitutEsineet
    LDA.L BR_KykySateet,X
    ORA.L BR_ValitutSateet
    STA.L BR_ValitutSateet
    LDA.L BR_KykyEsineet,X
    EOR.W #$FFFF
    AND.L BR_PuuttuuEsineet
    STA.L BR_PuuttuuEsineet
    LDA.L BR_KykySateet,X
    EOR.W #$FFFF
    AND.L BR_PuuttuuSateet
    STA.L BR_PuuttuuSateet
    JSR BR_PaivitaKyvyt
    JSL LoadSamusSuitPalette
    JSL Update_Beam_Tiles_and_Palette
  .paluu:
    RTL

  .energia:
    LDX.W #!Valinta_Energiaa
    LDA.L BR_Vaikea
    BEQ +
    LDX.W #!Valinta_HardEnergiaa
+   TXA
    CLC
    ADC.W Energy
    CMP.W MaxEnergy
    BCC +
    LDA.W MaxEnergy
+   STA.W Energy
    RTL

  .ammukset:
    LDX.W #!Valinta_Ohjuksia
    LDY.W #!Valinta_Superohjuksia
    LDA.L BR_Vaikea
    BEQ +
    LDX.W #!Valinta_HardOhjuksia
    LDY.W #!Valinta_HardSuperohjuksia
+   LDA.L BR_Pomo
    CMP.W #!Valinta_EkaHuone+1
    BCS +
    LDX.W #!Valinta_OhjuksiaAlussa
+   TXA
    CLC
    ADC.W Missiles
    CMP.W MaxMissiles
    BCC +
    LDA.W MaxMissiles
+   STA.W Missiles
    TYA
    CLC
    ADC.W SuperMissiles
    CMP.W MaxSuperMissiles
    BCC +
    LDA.W MaxSuperMissiles
+   STA.W SuperMissiles
    RTL

BR_ValintaLoppu:
