; tila 1664
; Flash suit: sparkin tila jää varastoon Crystal Flashista. Seuraava hyppy suoraan ylös laukaisee sen ilman latausta.
;
; Hyppy katsoo vain, onko SpecialPaletteTimer muuta kuin nolla (InitializeSamusPose_NormalJumping). Crystal Flash kierrättää samaa
; ajastinta arvoissa 1-5 niin kauan kuin SpecialSamusPaletteType = 7, ja tyypin nollaa vasta sen oma loppu. Hissi vaihtaa Samuksen
; liikerutiinin samalla ruudulla, jolla flash alkaa: loppu jää tulematta, ajastin kiertää, eivätkä ammukset ehdi kulua.
; Se vaatii alas-painalluksen juuri räjähdyksen viimeisellä ruudulla, L, R ja ampumisnappi valmiiksi pohjassa. Power bombin on oltava
; tarkalleen seisovan Samuksen korkeudella, joten se lasketaan hypystä.
;
; Puku säilyy juostessa, volteissa ja pallona. Hyppy suoraan ylös laukaisee sen, ja uusi lataus vie sen.
; Tasoilla 1 ja 2 puvun saa vaalealta lattialta. Tasolla 3 painallus ja pommin korkeus saavat heittää, ja hissi lähtee vain
; onnistuneesta. Tasolla 4 hissi on pelin oma: se lähtee jokaisesta alas-painalluksesta ja palaa, jos pukua ei tullut.

!FS_AlkuX   = 8*16              ; vaalea lattia, jolta puvun saa
!FS_AlkuL   = 3*16
!FS_AlkuY   = 27*16-21          ; seisovan Samuksen keskikohta lattialla
!FS_HissiX  = 15*16             ; hissin keskikohta, leveys kaksi laattaa
!FS_Yla     = 13*16             ; lattiat hissin päissä
!FS_Ala     = 20*16
!FS_Seisoo  = 21                ; seisovan Samuksen keskikohta lattiasta
!FS_Vara    = 4                 ; taso 3: painallus saa heittää näin monta ruutua
!FS_VaraY   = 3                 ; ja pommi näin monta pikseliä
!FS_Odotus  = 20                ; näin kauan räjähdyksen jälkeen painallusta odotetaan
!FS_Energia = 50

FS_Puku     = !TG_TekniikanMuisti+0      ; 0 ei pukua, 1 spark on varastossa, 2 spark on käytössä
FS_Kerrottu = !TG_TekniikanMuisti+2      ; 1 = samasta asiasta on jo kerrottu
FS_Rajahti  = !TG_TekniikanMuisti+4      ; PowerBombExplosionStatus edellisellä ruudulla
FS_Alas     = !TG_TekniikanMuisti+6      ; ruutuja alas-painalluksesta + 1, 0 = ei painettu
FS_Loppui   = !TG_TekniikanMuisti+8      ; ruutuja räjähdyksen lopusta + 1, 0 = ei odoteta painallusta
FS_Annettu  = !TG_TekniikanMuisti+10     ; 1 = ammukset on annettu latauksen jälkeen
FS_Alhaalla = !TG_TekniikanMuisti+12     ; 1 = Samus on hississä tai sen alapäässä
FS_Pommi    = !TG_TekniikanMuisti+14     ; SamusProjectile_PowerBombFlag edellisellä ruudulla
FS_Uusi     = !TG_TekniikanMuisti+16     ; ruutuja huoneen alkuun, kun puku meni hukkaan alhaalla

TG_flashsuit:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, FS_Ruutu, FS_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "THE PALE FLOOR STORES",!N_Rivi,"A SPARK IN YOU. STAND",!N_Rivi,"AND JUMP STRAIGHT UP",0
  .o2: db "CARRY THE STORED SPARK",!N_Rivi,"JUMP ONLY WHILE MOVING",!N_Rivi,"FIRE IT ON THE PALE FLOOR",0
  .o3: db "HOP AND BOMB THE LIFT",!N_Rivi,"HOLD L R ",!N_Ammu," AND PRESS ",!N_Alas,!N_Rivi,"JUST AS THE BLAST ENDS",0
  .o4: db "NOW IT MUST BE EXACT",!N_Rivi,"STORE A SPARK ON THE LIFT",!N_Rivi,"AND CARRY IT TO THE SHAFT",0

FS_Pylvas:  dw 0, 40*16, 41*16, 59*16            ; tästä oikealle laukaistu spark avaa pylvään
FS_Viereen: dw $FFFF, 55*16, 55*16, 73*16        ; kiinni olevan pylvään edessä

FS_Yritys:
    LDA.W #$0000
    STA.L FS_Puku
    STA.L FS_Kerrottu
    STA.L TGP_Auki
    RTL

FS_Ruutu:
    JSL TG_TasoX
    CPX.W #2*2
    BCC .annetaan
    JSR FS_Ammukset
    LDA.L FS_Alhaalla
    BNE .matkalla
    JSR FS_Lasku
    JSR FS_Hissi
    BRA +
  .matkalla:
    JSR FS_Matka
    BRA +
  .annetaan:
    JSR FS_Anna
+   JSR FS_Seuraa
    JSR FS_Vieressa
    LDA.W PowerBombExplosionStatus
    STA.L FS_Rajahti
    LDA.W SamusProjectile_PowerBombFlag
    STA.L FS_Pommi
    RTL

; Tasojen 3 ja 4 ammukset. Muilla tasoilla niitä ei ole, joten ne lisätään myös HUDiin. Uusi yritys on aina mahdollinen.
FS_Ammukset:
    LDA.L FS_Annettu
    BNE +
    INC
    STA.L FS_Annettu
    JSL BL_AnnaAmmukset
+   LDA.L FS_Alhaalla
    ORA.W SamusProjectile_PowerBombFlag
    ORA.W PowerBombExplosionStatus
    ORA.L FS_Loppui
    BNE .paluu
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$001B
    BEQ .paluu
    LDA.W #10
    STA.W Missiles
    STA.W SuperMissiles
    INC
    STA.W PowerBombs
    LDA.W #!FS_Energia
    STA.W Energy
  .paluu:
    RTS

; Spark varastoon: sama tila, johon keskeytynyt Crystal Flash jää.
FS_Varastoi:
    LDA.W #$0007
    STA.W SpecialSamusPaletteType
    STZ.W SpecialSamusPaletteFrame
    STZ.W CommonPaletteTimer
    LDA.W #$0001
    STA.W SpecialPaletteTimer
    STA.W CrystalFlash_PaletteTimer
    STA.L FS_Puku
    LDA.W #$0000
    STA.L FS_Kerrottu
    RTS

FS_Anna:
    LDA.L FS_Puku
    BNE .paluu
    LDA.W SamusXPosition
    SEC
    SBC.W #!FS_AlkuX
    CMP.W #!FS_AlkuL
    BCS .paluu
    LDA.W SamusYPosition
    CMP.W #!FS_AlkuY
    BNE .paluu
    JSR FS_Varastoi
    LDA.W #FS_T_Saatu
    JSL TG_Palaute
  .paluu:
    RTS

; Pommin korkeus kerrotaan heti, koska räjähdykseen on pitkä aika.
FS_Lasku:
    LDA.W SamusProjectile_PowerBombFlag
    BEQ .paluu
    LDA.L FS_Pommi
    BNE .paluu
    LDX.W #$0012
-   LDA.W SamusProjectile_Types,X
    AND.W #$0F00
    CMP.W #$0300
    BEQ .pommi
    DEX
    DEX
    CPX.W #$000A
    BCS -
  .paluu:
    RTS
  .pommi:
    LDA.W SamusProjectile_YPositions,X
    JSR FS_Korkeus
    TYA
    JSL TG_Palaute
    RTS

; A = pommin y. Palauttaa Y = teksti ja C = 1, jos korkeus kelpaa tällä tasolla.
FS_Korkeus:
    SEC
    SBC.W #!FS_Yla-!FS_Seisoo
    PHA
    JSL TG_TasoX
    PLA
    LDY.W #FS_T_Hyva
    CMP.W #$0000
    BEQ .kelpaa
    BMI .ylhaalla
    LDY.W #FS_T_Alhaalla
    CMP.W #!FS_VaraY+1
    BCS .eiKelpaa
    BRA .lahella
  .ylhaalla:
    LDY.W #FS_T_Ylhaalla
    CMP.W #-!FS_VaraY
    BCC .eiKelpaa
  .lahella:
    CPX.W #3*2
    BCS .eiKelpaa
    LDY.W #FS_T_Lahella
  .kelpaa:
    SEC
    RTS
  .eiKelpaa:
    CLC
    RTS

; Seisooko Samus hissillä? C = 1, jos seisoo. Räjähdyksen lopussa painettu alas on voinut jo aloittaa kyykyn.
FS_Hissilla:
    LDA.W SamusXPosition
    SEC
    SBC.W #!FS_HissiX-16
    CMP.W #32
    BCS .ei
    LDA.W SamusYDirection
    BNE .ei
    LDA.W SamusYPosition
    CMP.W #!FS_Yla-!FS_Seisoo-3
    BCC .ei
    SEC
    RTS
  .ei:
    CLC
    RTS

; Räjähdyksen loppu ja alas-painallus samalle ruudulle
FS_Hissi:
    LDA.L FS_Alas
    BEQ +
    CMP.W #$007F
    BCS +
    INC
    STA.L FS_Alas
+   LDA.B DP_Controller1New
    BIT.W #$0400
    BEQ +
    LDA.W #$0001
    STA.L FS_Alas
+   LDA.L FS_Loppui
    BEQ +
    INC
    STA.L FS_Loppui
    BRA .odottaa
+   LDA.L FS_Rajahti
    BEQ .odottaa
    LDA.W PowerBombExplosionStatus
    BNE .odottaa
    LDA.W #$0001
    STA.L FS_Loppui
  .odottaa:
    JSL TG_TasoX
    CPX.W #3*2
    BCC .helppo

    LDA.W ElevatorStatus                        ; taso 4: hissi on jo lähtenyt
    BNE .lahti
    LDA.L FS_Loppui
    CMP.W #!FS_Odotus
    BCS .syy
    JSR FS_Hissilla
    BCC .paluu
    LDA.W Pose
    CMP.W #$0009
    BCS .paluu
    LDA.W #$0001                                ; pelissä tämän asettaa hissin alla oleva oviblokki
    STA.W ElevatorProperties
  .paluu:
    RTS
  .lahti:
    LDA.W SpecialSamusPaletteType
    CMP.W #$0007
    BNE .turha
    LDA.W #$0000
    LDX.W #$0001
    JMP .onnistui
  .turha:
    JSR FS_Takaisin
    LDA.L FS_Loppui
    BNE .myohassa
    LDA.L FS_Rajahti
    BEQ .syytta
    LDA.W #FS_T_Aikaisin
    BRA .kerro
  .myohassa:
    DEC
    BEQ .syy                                    ; oikea ruutu, mutta flash ei alkanut
    LDX.W #$0001
    JSL TG_Ohi
    BRA .loppu
  .syytta:
    LDA.W #FS_T_Odota
    BRA .kerro
  .syy:
    JSR FS_Syy
  .kerro:
    JSL TG_VirheTeksti
  .loppu:
    LDA.W #$0000
    STA.L FS_Loppui
    STA.L FS_Alas
    RTS

  .helppo:                                      ; taso 3: hissi lähtee, kun painallus on tarpeeksi lähellä
    LDA.L FS_Loppui
    BEQ .paluu
    CMP.W #!FS_Odotus
    BCS .syy
    LDA.L FS_Alas
    BEQ .paluu
    LDA.L FS_Loppui
    SEC
    SBC.L FS_Alas
    CLC
    ADC.W #!FS_Vara                             ; 0 = ensimmäinen kelpaava ruutu
    CMP.W #2*!FS_Vara+1
    BCS .ohi
    PHA
    JSR FS_Ehdot
    BCS +
    PLA
    TYA
    BRA .kerro
+   LDA.W #$0007
    JSL Run_Samus_Command
    JSL Reset_Projectile_Data
    LDA.W #$0001
    STA.W ElevatorProperties
    STA.W ElevatorStatus
    PLA
    LDX.W #2*!FS_Vara+1
  .onnistui:
    JSL TG_Onnistui
    JSR FS_Varastoi
    LDA.W #$0001
    STA.L FS_Alhaalla
    LDA.W MaxEnergy                             ; lento loppuisi vajaalla energialla kesken
    STA.W Energy
    RTS
  .ohi:
    CMP.W #-30                                  ; kauan sitten painettu alas oli muuta kuin yritys
    BCC .alussa
    LDX.W #2*!FS_Vara+1
    JSL TG_Ohi
    BRA .loppu
  .alussa:
    CMP.W #!FS_Odotus
    BCC .ohiMyohassa
    LDA.W #$0000
    STA.L FS_Alas
    RTS
  .ohiMyohassa:
    LDX.W #2*!FS_Vara+1
    JSL TG_Ohi
    JMP .loppu

; Palauttaa A = teksti, joka kertoo, miksi flash ei alkanut.
FS_Syy:
    JSR FS_Ehdot
    TYA
    BCC +
    LDA.W #FS_T_Paina
+   RTS

; Muut ehdot kuin ajoitus. C = 1, jos ne täyttyvät, muuten Y = teksti.
FS_Ehdot:
    LDA.W SamusProjectile_PowerBombExplosionYPosition
    JSR FS_Korkeus
    BCC .paluu
    JSR FS_Hissilla
    LDY.W #FS_T_Hissilla
    BCC .paluu
    LDY.W #FS_T_Paikka
    LDA.W SamusXPosition
    CMP.W SamusProjectile_PowerBombExplosionXPosition
    BNE .puuttuu
    LDY.W #FS_T_Napit
    LDA.B DP_Controller1Input
    ORA.W #$0400
    PHA
    LDA.W ShotBinding
    ORA.W #$0430
    CMP $01,S
    BEQ +
    PLA
  .puuttuu:
    CLC
  .paluu:
    RTS
+   PLA
    SEC
    RTS

; Hissi ylös ja Samus sen päälle, kun matka alkoi turhaan.
FS_Takaisin:
    STZ.W ElevatorStatus
    STZ.W ElevatorProperties
    LDA.W #!FS_Yla+2
    STA.W Enemy_YPosition
    LDA.W #!FS_Yla-$18
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    LDA.W #$000B
    JSL Run_Samus_Command
    RTS

; Hissi pysähtyy alas. Pelissä sen pysäyttää seuraava huone.
FS_Matka:
    LDA.W ElevatorStatus
    BEQ .perilla
    LDA.W Enemy_YPosition
    CMP.W #!FS_Ala+2
    BCC .paluu
    LDA.W #!FS_Ala+2
    STA.W Enemy_YPosition
    LDA.W #!FS_Ala-$18
    STA.W SamusYPosition
    STA.W SamusPreviousYPosition
    STZ.W ElevatorStatus
    STZ.W ElevatorProperties
    LDA.W #$000B
    JSL Run_Samus_Command
    RTS
  .perilla:                                     ; ilman pukua alhaalta ei pääse mihinkään
    LDA.L FS_Puku
    ORA.L TG_Paluulla
    BNE .paluu
    LDA.W SamusYPosition
    CMP.W #!FS_Ala-(3*16)
    BCC .paluu
    LDA.L FS_Uusi
    INC
    STA.L FS_Uusi
    CMP.W #60
    BNE .paluu
    LDX.W #$0000
    JSL TG_Uudestaan
  .paluu:
    RTS

FS_Seuraa:
    LDA.L FS_Puku
    BEQ .paluu
    LDA.W Pose
    CMP.W #$00C7
    BCC .maassa
    CMP.W #$00CF
    BCS .maassa
    LDA.L FS_Puku
    DEC
    BNE .paluu
    LDA.W #$0002
    STA.L FS_Puku
    JSL TG_TasoX
    LDA.W SamusXPosition
    CMP.W FS_Pylvas,X
    BCC .aikaisin
    LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
  .paluu:
    RTS
  .aikaisin:
    LDA.W #FS_T_Kesken
    BRA .virhe
  .maassa:
    LDA.L FS_Puku
    DEC
    BNE .loppui                                 ; lento on lennetty
    LDA.W SpecialPaletteTimer
    BEQ .meni
    LDA.W SpecialSamusPaletteType
    CMP.W #$0007
    BEQ .paluu
  .meni:
    LDA.W #FS_T_Meni
  .virhe:
    JSL TG_VirheTeksti
    LDA.L FS_Puku
    DEC
    BNE .paluu
  .loppui:
    LDA.W #$0000
    STA.L FS_Puku
    RTS

; Kiinni olevan pylvään edessä: miksi se ei aukea
FS_Vieressa:
    LDA.L TGP_Auki
    ORA.L TG_Paluulla
    ORA.L FS_Kerrottu
    ORA.W SamusYDirection
    BNE .paluu
    JSL TG_TasoX
    LDA.W SamusXPosition
    CMP.W FS_Viereen,X
    BCC .paluu
    LDA.W #$0001
    STA.L FS_Kerrottu
    LDA.W #FS_T_Pylvas
    JSL TG_VirheTeksti
  .paluu:
    RTS

FS_T_Saatu:    db "A SPARK IS STORED",0
FS_T_Kesken:   db "THAT JUMP FIRED IT TOO SOON",0
FS_T_Meni:     db "THE STORED SPARK IS GONE",0
FS_T_Pylvas:   db "USE THE STORED SPARK",0
FS_T_Hyva:     db "THE BOMB HEIGHT IS RIGHT",0
FS_T_Lahella:  db "CLOSE ENOUGH ON THIS LEVEL",0
FS_T_Ylhaalla: db "THE BOMB IS TOO HIGH",0
FS_T_Alhaalla: db "THE BOMB IS TOO LOW",0
FS_T_Hissilla: db "STAND ON THE LIFT",0
FS_T_Paikka:   db "STAND WHERE THE BOMB WAS",0
FS_T_Napit:    db "HOLD ONLY THE FOUR BUTTONS",0
FS_T_Paina:    db "PRESS DOWN AS IT ENDS",0
FS_T_Aikaisin: db "YOU PRESSED DOWN TOO EARLY",0
FS_T_Odota:    db "BOMB THE LIFT FIRST",0
