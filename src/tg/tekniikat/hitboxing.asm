; tila 960
; Hitboxing: Plasman osuma tekee vihollisesta 16 ruuduksi koskemattoman (Enemy_invincibilityTimer, $A0:A855), eikä peli silloin
; tutki myöskään sen kosketusta Samukseen ($A0:9026). Samus juoksee sen läpi, jos hän ehtii pois ennen kuin aika loppuu.
; Muut säteet eivät tee vihollisesta koskematonta, joten lataus ei auta ilman Plasmaa. Kestosuoja ja voltti ladattuna eivät kelpaa.
;
; Mitattu pelissä kahdeksasta eri lähdöstä: laukaisun ikkuna on juosten 19-20 ruutua ja kävellen 8. Peräkkäiset viholliset kaventavat
; sitä, koska Plasma läpäisee molemmat samalla laukauksella: 40 pikselin pari 10-12 ruutua, 52 pikselin 8-9 ja 64 pikselin 5-7.
; Hakkaamalla pääsisi läpi aina, joten ylitys kelpaa vain, kun viimeistä laukausta ennen on ollut !HB_Vali ruutua taukoa.

!HB_Enintaan = 6*2              ; vihollisia huoneessa, indeksinä
!HB_Vali     = 40
!HB_Suoja    = 16               ; Plasman osuman tekemä koskemattomuus ruutuina
!HB_Leveys   = 12               ; palkin leveys, kun ylitys ei onnistunut: juosten sopivia osuman ruutuja
!HB_Unohtuu  = 40               ; näin vanha osuma ei enää liity kosketukseen
!HB_Myohaan  = 15               ; näin monta ruutua kosketuksen jälkeen painettu laukaisu on myöhästynyt
!HB_Kestava  = 1000
!HB_Poissa   = $0500            ; Enemy_properties: näkymätön, eikä siihen voi osua

HB_Tila      = !TG_TekniikanMuisti+0     ; 6 sanaa: 0 = ei kosketa, 1 = koskee koskematonta, 2 = on koskenut paljasta
HB_Ohitettu  = !TG_TekniikanMuisti+12    ; 6 sanaa: 1 = Samus on tullut puhtaasti läpi oikealle
HB_Osuma     = !TG_TekniikanMuisti+24    ; 6 sanaa: !HB_Unohtuu Plasman osumasta ja siitä alaspäin
HB_Alussa    = !TG_TekniikanMuisti+36    ; 6 sanaa: suojaa jäljellä, kun kosketus alkoi. Bitti 15 = Samus tuli oikealta
HB_Laukaus   = !TG_TekniikanMuisti+48    ; ruutuja viimeisestä laukauksesta
HB_Tauko     = !TG_TekniikanMuisti+50    ; ja sitä edeltänyt tauko
HB_EdViive   = !TG_TekniikanMuisti+52    ; SamusProjectile_CooldownTimer edellisellä ruudulla
HB_Odottaa   = !TG_TekniikanMuisti+54    ; ruutuja, joiden ajan odotetaan myöhästynyttä laukaisua
HB_Kerrottu  = !TG_TekniikanMuisti+56    ; 1 = kiinni olevasta pylväästä on jo kerrottu
HB_Jaljella  = !TG_TekniikanMuisti+58    ; ohittamattomia vihollisia

TG_hitboxing:
    %TG_Tekniikka(0, !Plasma, 0, 0, 0, HB_Ruutu, HB_Yritys)
    dw .o1, .o2, .o3, .o4
  .o1: db "RUN AT THE ENEMY AND SHOOT",!N_Rivi,"JUST BEFORE YOU TOUCH IT",!N_Rivi,"RUN ",!N_Juoksu,"   SHOOT ",!N_Ammu,0
  .o2: db "A HIT LETS YOU RUN THROUGH",!N_Rivi,"FOR A MOMENT",!N_Rivi,"SHOOT ONCE  KEEP RUNNING",0
  .o3: db "THREE ENEMIES",!N_Rivi,"ONE SHOT FOR EACH",0
  .o4: db "ONE SHOT FOR EACH PAIR",!N_Rivi,"SHOOT CLOSE AND TAKE NO",!N_Rivi,"DAMAGE OR START OVER",0
HB_T_Ammu:   db "SHOOT JUST BEFORE YOU TOUCH",0
HB_T_Yksi:   db "SHOOT ONLY ONCE",0
HB_T_Pylvas: db "ONE SHOT EACH AND NO DAMAGE",0

HB_Pylvaat: dw 0, 42*16-24, 74*16-24, 90*16-24      ; pylvään eteen tulleen Samuksen x tasoittain, 0 = ei pylvästä

HB_Yritys:
    LDA.W #$0000
    LDX.W #58
-   STA.L HB_Tila,X
    DEX
    DEX
    BPL -
    STA.L TGP_Auki
    LDA.W #!HB_Unohtuu
    STA.L HB_Laukaus
    STA.L HB_Tauko
    RTL

HB_Ruutu:
    JSR HB_Laukaukset
    LDA.W #$0000
    STA.L HB_Jaljella
    LDX.W #!HB_Enintaan-2
  .vihollinen:
    TXA                                         ; Y = vihollisen paikka taulukossa
    ASL #5
    TAY
    LDA.W Enemy_ID,Y
    BEQ .seuraava
    LDA.L TG_Paluulla
    BEQ +
    LDA.W #!HB_Poissa                           ; maaliovelta pääsee takaisin osumatta
    STA.W Enemy_properties,Y
    BRA .seuraava
+   LDA.W #!HB_Kestava
    STA.W Enemy_health,Y
    PHX
    JSR HB_Vihollinen
    PLX
    LDA.L HB_Ohitettu,X
    BNE .seuraava
    INC
    STA.L HB_Jaljella
  .seuraava:
    DEX
    DEX
    BPL .vihollinen
    JMP HB_Pylvaalla

; Laukausten välit, ja myöhästynyt laukaisu
HB_Laukaukset:
    LDA.L HB_Laukaus
    INC
    BMI +
    STA.L HB_Laukaus
+   LDA.L HB_EdViive
    TAX
    LDA.W SamusProjectile_CooldownTimer
    STA.L HB_EdViive
    STX.B DP_Temp12
    CMP.B DP_Temp12
    BEQ +
    BCC +
    LDA.L HB_Laukaus
    STA.L HB_Tauko
    LDA.W #$0000
    STA.L HB_Laukaus
+   LDA.L HB_Odottaa
    BEQ .rts
    DEC
    STA.L HB_Odottaa
    BEQ .unohtui
    LDA.B DP_Controller1New
    AND.W ShotBinding
    BEQ .rts
    LDA.W #!HB_Leveys+!HB_Myohaan
    SEC
    SBC.L HB_Odottaa
    JMP HB_Ohi
  .unohtui:
    LDA.W #HB_T_Ammu
    JSL TG_VirheTeksti
  .rts:
    RTS

; Laukaus osui A:n mukaan ikkunan ohi
HB_Ohi:
    LDX.W #!HB_Leveys
    JSL TG_Ohi
    LDA.W #$0000
    STA.L HB_Odottaa
    RTS

; X = vihollisen indeksi sanoina, Y = sen paikka pelin taulukossa. DP_Temp14 = suojaa jäljellä, DP_Temp16 = Samuksen x vihollisesta.
HB_Vihollinen:
    LDA.L HB_Osuma,X
    BEQ +
    DEC
+   PHA
    LDA.W Enemy_invincibilityTimer,Y
    STA.B DP_Temp14
    CMP.W #!HB_Suoja
    PLA
    BCC +
    LDA.W #!HB_Unohtuu
+   STA.L HB_Osuma,X
    LDA.W SamusXPosition
    SEC
    SBC.W Enemy_XPosition,Y
    STA.B DP_Temp16
    BPL +
    EOR.W #$FFFF
    INC
+   SEC                                         ; samat rajat kuin pelin osumassa ($A0:A0CD)
    SBC.W SamusXRadius
    BCC +
    CMP.W Enemy_XHitboxRadius,Y
    BCS .irti
+   LDA.W SamusYPosition
    SEC
    SBC.W Enemy_YPosition,Y
    BPL +
    EOR.W #$FFFF
    INC
+   SEC
    SBC.W SamusYRadius
    BCC .koskee
    CMP.W Enemy_YHitboxRadius,Y
    BCS .irti

  .koskee:
    LDA.L HB_Tila,X
    BNE +
    LDA.B DP_Temp16                             ; kosketus alkoi
    EOR.W #$FFFF
    AND.W #$8000
    ORA.B DP_Temp14
    STA.L HB_Alussa,X
    LDA.W #$0001
    STA.L HB_Tila,X
+   CMP.W #$0002
    BEQ .rts
    LDA.B DP_Temp14
    BNE .rts
    INC
    INC
    STA.L HB_Tila,X
    BRA HB_Paljas
  .rts:
    RTS

  .irti:
    LDA.L HB_Tila,X
    BEQ .rts
    STA.B DP_Temp18
    LDA.W #$0000
    STA.L HB_Tila,X
    LDA.B DP_Temp16
    BPL .oikealla
    LDA.W #$0000                                ; takaisin vasemmalle: ohitus ei ole enää voimassa
    STA.L HB_Ohitettu,X
    PHX
    JSL TG_TasoX
    TXA
    PLX
    CMP.W #$0000
    BNE .rts                                    ; vapaalla tasolla kelpaavat molemmat suunnat
  .oikealla:
    LDA.B DP_Temp18
    DEC
    BNE .rts
    LDA.B DP_Temp16                             ; kääntyi takaisin samalle puolelle
    EOR.L HB_Alussa,X
    BMI .rts
    LDA.L HB_Tauko
    CMP.W #!HB_Vali
    BCS +
    LDA.W #HB_T_Yksi
    JSL TG_VirheTeksti
    RTS
+   LDA.W #$0001
    STA.L HB_Ohitettu,X
    LDA.L HB_Alussa,X                           ; leveys = jäljellä oleva suoja + ruudut osumasta kosketukseen + 1
    AND.W #$7FFF
    EOR.W #$FFFF
    CLC
    ADC.W #!HB_Suoja+2
    CLC
    ADC.B DP_Temp14
    TAX
    LDA.B DP_Temp14
    JSL TG_Onnistui
    RTS

; Samus koskee vihollista, jolla ei ole suojaa
HB_Paljas:
    LDA.L TGP_Auki
    BNE .rts
    PHX
    JSL TG_TasoX
    CPX.W #3*2
    BNE +
    LDA.W #$0000                                ; tasolla 4 kaikki alusta
    LDX.W #!HB_Enintaan-2
-   STA.L HB_Ohitettu,X
    DEX
    DEX
    BPL -
+   PLX
    LDA.W SamusInvincibilityTimer                ; kestosuojan aikana: osumasta on jo kerrottu
    BNE .rts
    LDA.L HB_Osuma,X
    BNE .aikaisin
    LDA.L HB_Laukaus
    CMP.W #!HB_Myohaan
    BCC .myohassa
    LDA.W #!HB_Myohaan                          ; ehkä hän painaa kohta
    STA.L HB_Odottaa
  .rts:
    RTS
  .myohassa:
    LDA.W #!HB_Leveys
    BRA .ohi

  .aikaisin:
    STA.B DP_Temp12
    LDA.L HB_Alussa,X                           ; ruutuja, jotka suojaa olisi vielä tarvittu: 5 pikseliä ruudussa
    ASL
    LDA.B DP_Temp16
    BCC +
    EOR.W #$FFFF                                ; juoksee vasemmalle
    INC
+   EOR.W #$FFFF
    SEC
    ADC.W Enemy_XHitboxRadius,Y
    CLC
    ADC.W SamusXRadius
    LDX.W #$FFFF
    SEC
-   INX
    SBC.W #5
    BCS -
    TXA                                         ; suojaa jäljellä - tarvittu. Suoja loppui, joten tulos on negatiivinen
    EOR.W #$FFFF
    CLC
    ADC.B DP_Temp12
    SEC
    SBC.W #!HB_Unohtuu-!HB_Suoja
    BMI .ohi
    LDA.W #$FFFF
  .ohi:
    JMP HB_Ohi

; Pylväs aukeaa, kun kaikki on ohitettu. Kiinni olevan edessä kerrotaan kerran, miten se aukeaa.
HB_Pylvaalla:
    LDA.L TG_Paluulla
    BNE .rtl
    JSL TG_TasoX
    LDA.W HB_Pylvaat,X
    BEQ .rtl
    TAY
    LDA.L HB_Jaljella
    BNE .kiinni
    INC
    STA.L TGP_Auki
  .rtl:
    RTL
  .kiinni:
    LDA.W #$0000
    STA.L TGP_Auki
    CPY.W SamusXPosition
    BCS .rtl
    LDA.L HB_Kerrottu
    BNE .rtl
    INC
    STA.L HB_Kerrottu
    LDA.W #HB_T_Pylvas
    JSL TG_VirheTeksti
    RTL

; Ripper, johon säteet tehoavat. Rutiini pitää sen kunnon täynnä
pushpc
org !ROM_TG_A0_Alku+$40
EnemyHeaders_PlasmaRipper:
    dw $0400, Palette_Ripper, !HB_Kestava, 5, 8, 4
    db InitAI_Ripper>>16, 0
    dw $003E, 0, InitAI_Ripper, 1, 0, MainAI_Ripper
    dw Common_GrappleAI_CancelGrappleBeam, RTL_A2804C, Common_NormalEnemyFrozenAI, 0
    dw 0 : dd 0 : dw 0, InstList_Ripper_MovingRight : dd 0
    dw Common_NormalEnemyTouchAI, Common_NormalEnemyShotAI, SpritemapPointers_Ripper
    dl Tiles_Ripper : db 5
    dw EnemyDropChances_Ripper, EnemyVulnerabilities_Default, EnemyName_Ripper
warnpc !ROM_TG_A0_Loppu+1
pullpc
