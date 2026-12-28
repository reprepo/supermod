; tila 896
; Kago: osuma ei tönäise Samusta, jos hänellä on kesken liike, jota ei voi keskeyttää: kääntyminen tai muodonmuutos.
; Osuma käynnistää viiden ruudun ajastimen (SamusKnockbackTimer), ja peli tutkii joka ruudulla, voiko tönäisy alkaa ($90:DDE9).
; Kesken olevan liikkeen aikana ei voi ($90:DEE2). Kun ajastin loppuu ennen liikettä, vain kestosuoja jää, ja Samus kulkee läpi.
;
; Mitattu pelissä: käännös ja muodonmuutos kestävät kuusi ruutua, joten osuman on tultava liikkeen toisella tai kolmannella ruudulla.
; Käännöksessä painalluksen ikkuna on siis kaksi ruutua, maassa ja ilmassa ja kaikista lähdöistä. Pallon avaus maassa: yksi ruutu.
; Pallo ilmassa: 3-5 ruutua, koska Samuksen osuma-alue kutistuu ja osuma viivästyy itsestään oikealle ruudulle.
; Kyykistyminen kestää vain kolme ruutua eikä riitä koskaan. Tasolla 2 pylväs aukeaa, vaikka ajoitus olisi !KG_Vara ruutua ohi.

!KG_Leveys   = 2
!KG_Vara     = 3
!KG_Vanha    = 24               ; näin kauan sitten alkanut liike ei enää liity osumaan
!KG_Myohaan  = 15               ; näin monta ruutua osuman jälkeen painettu liike on myöhästynyt
!KG_Poissa   = $0500            ; Enemy_properties: näkymätön, eikä siihen voi osua

KG_Tehty     = !TG_TekniikanMuisti+0     ; 2 sanaa: 1 = pesä ei tönäissyt Samusta
KG_Alusta    = !TG_TekniikanMuisti+4     ; ruutuja viimeisen liikkeen alusta, ensimmäinen = 1. 0 = ei liikettä
KG_Kesken    = !TG_TekniikanMuisti+6     ; 1 = liike on kesken
KG_EdAjastin = !TG_TekniikanMuisti+8     ; SamusKnockbackTimer edellisellä ruudulla
KG_Osuma     = !TG_TekniikanMuisti+10    ; 1 = osuman tulosta odotetaan
KG_Osuessa   = !TG_TekniikanMuisti+12    ; KG_Alusta osuman ruudulla
KG_Odottaa   = !TG_TekniikanMuisti+14    ; ruutuja, joiden ajan odotetaan myöhästynyttä painallusta
KG_Pesa      = !TG_TekniikanMuisti+16    ; osunut pesä, indeksinä
KG_Kerrottu  = !TG_TekniikanMuisti+18    ; 1 = kiinni olevasta pylväästä on jo kerrottu

TG_kago:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, KG_Ruutu, KG_Yritys)
    dw .o1, .o2, .o3
  .o1: db "TOUCH THE HIVE AND PRESS ",!N_Vasen,!N_Rivi,"AT THE SAME MOMENT,",!N_Rivi,"OR JUMP AND MORPH INTO IT.",0
  .o2: db "TURN BACK AS YOU TOUCH IT,",!N_Rivi,"THEN RUN THROUGH THE HIVE",!N_Rivi,"WHILE YOU FLASH.",0
  .o3: db "TWO HIVES, EXACT TIMING.",!N_Rivi,"MORPH AS YOU FALL ON THE",!N_Rivi,"SECOND: PRESS ",!N_Alas," TWICE.",0
KG_T_Kaanny:   db "TURN BACK AS YOU TOUCH IT",0
KG_T_Kyykky:   db "CROUCHING IS TOO SHORT",0
KG_T_Pylvas:   db "KAGO EVERY HIVE TO OPEN THIS",0
KG_T_Aikaisin: db "A BIT EARLY, BUT IT COUNTS",0
KG_T_Myohassa: db "A BIT LATE, BUT IT COUNTS",0

KG_Pylvaat: dw 0, 42*16-24, 74*16-24        ; pylvään eteen tulleen Samuksen x tasoittain, 0 = ei pylvästä

KG_Yritys:
    LDA.W #$0000
    LDX.W #18
-   STA.L KG_Tehty,X
    DEX
    DEX
    BPL -
    STA.L TGP_Auki
    RTL

KG_Ruutu:
    JSR KG_Liike
    LDA.L KG_EdAjastin
    TAX
    LDA.W SamusKnockbackTimer
    STA.L KG_EdAjastin
    BEQ +
    CPX.W #$0000
    BNE +
    JSR KG_Osui
+   LDA.L KG_Osuma
    BEQ +
    JSR KG_Tulos
    BRA ++
+   JSR KG_Myohassa
++  JMP KG_Pylvaalla

; Milloin viimeinen keskeytymätön liike alkoi: käännös maassa ($0E), hypyssä ($17) tai pudotessa ($18) tai muodonmuutos ($0F)
KG_Liike:
    LDA.L KG_Alusta
    BEQ +
    INC
    CMP.W #!KG_Vanha
    BCC +
    LDA.W #$0000
+   STA.L KG_Alusta
    LDA.W MovementType
    AND.W #$00FF
    LDX.W #$0001
    CMP.W #$000E
    BEQ +
    CMP.W #$000F
    BEQ +
    CMP.W #$0017
    BEQ +
    CMP.W #$0018
    BEQ +
    DEX
+   LDA.L KG_Kesken
    STA.B DP_Temp12
    TXA
    STA.L KG_Kesken
    BEQ .rts
    CMP.B DP_Temp12
    BEQ .rts
    STA.L KG_Alusta
  .rts:
    RTS

KG_Osui:
    LDA.W #$0001
    STA.L KG_Osuma
    LDA.L KG_Alusta
    STA.L KG_Osuessa
    LDA.W #$0000
    STA.L KG_Odottaa
    LDX.W #$0000                                ; lähempi pesä. Toinen on kaukana tai sitä ei ole
    LDA.W Enemy_ID+$40
    BEQ +
    LDA.W Enemy_XPosition
    CLC
    ADC.W Enemy_XPosition+$40
    LSR
    CMP.W SamusXPosition
    BCS +
    INX
    INX
+   TXA
    STA.L KG_Pesa
    RTS

; Osuma tuli: tönäisy alkaa, tai ajastin loppuu ennen sitä
KG_Tulos:
    LDA.W KnockbackDirection
    BNE .tonaisi
    LDA.W SamusKnockbackTimer
    BNE .rts
    JSR KG_Kelpaa
    JSR .loppu
    LDX.W #!KG_Leveys
    LDA.W #!KG_Leveys+1
    SEC
    SBC.L KG_Osuessa
    JSL TG_Onnistui
  .rts:
    RTS
  .loppu:
    LDA.W #$0000
    STA.L KG_Osuma
    RTS

  .tonaisi:
    JSR .loppu
    LDA.L KG_Osuessa
    BNE +
    LDA.W #!KG_Myohaan                          ; ehkä hän painaa kohta tai painoi juuri nyt
    STA.L KG_Odottaa
    BRA KG_Myohassa
+   CMP.W #!KG_Leveys+2
    BCS +
    LDA.W #KG_T_Kyykky                          ; oikea hetki, mutta liike loppui kesken
    JSL TG_VirheTeksti
    RTS
+   LDA.W #!KG_Leveys+1
    SEC
    SBC.L KG_Osuessa

; Ajoitus meni ohi: A = ruutu ikkunan alusta. Tasolla 2 vähän ohi riittää.
KG_Ohi:
    PHA
    JSL TG_TasoX
    PLA
    CPX.W #1*2
    BNE .ohi
    CLC
    ADC.W #!KG_Vara
    CMP.W #2*!KG_Vara+!KG_Leveys
    BCS .palauta
    LDX.W #KG_T_Aikaisin
    CMP.W #!KG_Vara
    BCC +
    LDX.W #KG_T_Myohassa
+   JSR KG_Kelpaa
    TXA
    JSL TG_Palaute
    RTS
  .palauta:
    SEC
    SBC.W #!KG_Vara
  .ohi:
    LDX.W #!KG_Leveys
    JSL TG_Ohi
    RTS

; X säilyy
KG_Kelpaa:
    PHX
    LDA.L KG_Pesa
    TAX
    LDA.W #$0001
    STA.L KG_Tehty,X
    PLX
    RTS

; Tönäisyn jälkeen painettu suunta taakse tai alas on myöhästynyt yritys
KG_Myohassa:
    LDA.L KG_Odottaa
    BEQ .rts
    DEC
    STA.L KG_Odottaa
    BEQ .unohtui
    LDX.W #$0600                                ; vasen ja alas
    LDA.W PoseXDirection
    AND.W #$00FF
    CMP.W #$0004                                ; katsoo vasemmalle
    BNE +
    LDX.W #$0500
+   TXA
    AND.B DP_Controller1New
    BEQ .rts
    LDA.W #!KG_Leveys+!KG_Myohaan-1             ; osuman ruudulla !KG_Leveys
    SEC
    SBC.L KG_Odottaa
    TAX
    LDA.W #$0000
    STA.L KG_Odottaa
    TXA
    JMP KG_Ohi
  .unohtui:
    LDA.W #KG_T_Kaanny
    JSL TG_VirheTeksti
  .rts:
    RTS

; Pylväs aukeaa, kun jokainen pesä on ohitettu. Kiinni olevan edessä kerrotaan kerran, miten se aukeaa.
KG_Pylvaalla:
    LDA.L TG_Paluulla
    BEQ +
    LDA.W #!KG_Poissa                           ; maaliovelta pääsee takaisin ilman pesiä
    STA.W Enemy_properties
    STA.W Enemy_properties+$40
    RTL
+   JSL TG_TasoX
    LDA.W KG_Pylvaat,X
    BEQ .rtl
    TAY
    LDA.L KG_Tehty
    BEQ .kiinni
    LDA.W Enemy_ID+$40
    BEQ .auki
    LDA.L KG_Tehty+2
    BEQ .kiinni
  .auki:
    LDA.W #$0001
    STA.L TGP_Auki
  .rtl:
    RTL
  .kiinni:
    CPY.W SamusXPosition
    BCS .rtl
    LDA.L KG_Kerrottu
    BNE .rtl
    INC
    STA.L KG_Kerrottu
    LDA.W #KG_T_Pylvas
    JSL TG_VirheTeksti
    RTL

; Kago, johon laukaukset eivät tee mitään: pelin oma kuolee kymmenestä osumasta ja päästää ötököitä
pushpc
org !ROM_TG_A0_Alku+$80
EnemyHeaders_KestavaKago:
    dw $0800, Palette_Kago, 1600, 0, 16, 16
    db InitAI_Kago>>16, 0
    dw 0, 0, InitAI_Kago, 9, 0, MainAI_Kago
    dw Common_GrappleAI_CancelGrappleBeam, RTL_A8804C, Common_NormalEnemyFrozenAI, 0
    dw 4 : dd 0 : dw 0, 0 : dd 0
    dw Common_NormalEnemyTouchAI, RTL_A8AB82, 0
    dl Tiles_Kago : db 5
    dw EnemyDropChances_Kago, EnemyVulnerabilities_Kago, EnemyName_Kago
warnpc !ROM_TG_A0_Loppu+1
pullpc
