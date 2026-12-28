; tila 896
; Speedkeep: sininen pallo osuu piikkiin, ja pallo avataan heti osuman jälkeen. Juoksunopeus ja sininen tila säilyvät.
;
; Mitattu pelissä: ikkuna on yksi ruutu, osumaa seuraava. Osuman ruudulla painettu avaus ei tee mitään, ja sitä ennen painettu avaa
; pallon niin aikaisin, että osuma tulee kyykkyyn ja vie vauhdin. Ruutua myöhemmin takaisku ehtii loppua, kun Samus vasta nousee.
; Tasolla 2 pylväs aukeaa myös, kun avaus on enintään !SK_Vara ruutua ohi, vaikka vauhti ei silloin säily.
; Avaus käy ylös- ja hyppynapilla, ja eteen on oltava pohjassa, kunnes Samus taas juoksee.

SK_EdAjastin = !TG_TekniikanMuisti+0     ; SamusKnockbackTimer edellisellä ruudulla
SK_Avaus     = !TG_TekniikanMuisti+2      ; ruutuja avauksen alusta, 0 = pallo ei aukea
SK_Tila      = !TG_TekniikanMuisti+4      ; 0 = odottaa osumaa, 1 = osui pallona, 2 = avattiin oikealla ruudulla
SK_Ruutuja   = !TG_TekniikanMuisti+6      ; ruutuja osumasta
SK_Kerrottu  = !TG_TekniikanMuisti+8      ; 1 = kiinni olevasta pylväästä on jo kerrottu
SK_Painettu  = !TG_TekniikanMuisti+10     ; 1 = avausta painettiin osuman ruudulla
SK_Neuvottu  = !TG_TekniikanMuisti+12     ; ruutuja, joiden ajan edellisen osuman neuvo pysyy

!SK_Vara = 3
!SK_NeuvonKesto = 120                       ; piikkeihin jäänyt Samus saa uuden osuman noin 60 ruudun välein

TG_speedkeep:
    %TG_Tekniikka(!Morph|!Speed, 0, 0, 0, 0, SK_Ruutu, SK_Yritys)
    dw .o1, .o2, .o3
  .o1: db "HIT THE SPIKES AS A BLUE",!N_Rivi,"BALL. HOLD ",!N_Oikea," AND PRESS ",!N_Ylos,!N_Rivi,"RIGHT AFTER THE HIT",0
  .o2: db "KEEP YOUR SPEED THROUGH",!N_Rivi,"THE HIT TO OPEN THE PILLAR",0
  .o3: db "BLUE BALL INTO THE TUNNEL",!N_Rivi,"UNMORPH AFTER THE HIT",!N_Rivi,"HOLD ",!N_Oikea," THROUGH THE BLOCKS",0
SK_T_Eteen:  db "HOLD FORWARD WHEN YOU STAND",0
SK_T_Avaa:   db "UNMORPH RIGHT AFTER THE HIT",0
SK_T_Sininen: db "BE BLUE WHEN YOU HIT",0
SK_T_Pylvas: db "KEEP YOUR SPEED TO OPEN THIS",0
SK_T_Aikaisin: db "A BIT EARLY BUT IT COUNTS",0
SK_T_Myohassa: db "A BIT LATE BUT IT COUNTS",0
SK_T_Pallona: db "HIT THE SPIKES AS A BALL",0

SK_Pylvaat: dw 0, 79*16-24, 78*16-24        ; pylvään eteen tulleen Samuksen x tasoittain, 0 = ei pylvästä
!SK_Seina = 66*16                           ; tason 3 lohkot: vauhdin on säilyttävä niihin asti

SK_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L SK_Kerrottu
    STA.L SK_Tila
    STA.L SK_Avaus
    STA.L SK_EdAjastin
    STA.L SK_Neuvottu
    RTL

SK_Ruutu:
    LDA.W SamusBoostTimer                       ; DP_Temp12 = 1, kun Samus on sininen
    AND.W #$FF00
    LDX.W #$0000
    CMP.W #$0400
    BNE +
    INX
+   STX.B DP_Temp12
    LDX.W #$0000                                ; DP_Temp14 = 1, kun pallo aukeaa
    LDA.W Pose
    CMP.W #$003D
    BEQ .aukeaa
    CMP.W #$003E
    BNE +
  .aukeaa:
    LDA.L SK_Avaus
    INC
    TAY
    INX
    BRA ++
+   LDY.W #$0000
++  STX.B DP_Temp14
    TYA
    STA.L SK_Avaus
    LDA.L SK_Neuvottu
    BEQ +
    DEC
    STA.L SK_Neuvottu
+
    LDA.L SK_EdAjastin
    TAY
    LDA.W SamusKnockbackTimer
    STA.L SK_EdAjastin
    BEQ .tila
    CPY.W #$0000
    BNE .tila
    JSR SK_Osui
    BRA .loppu
  .tila:
    LDA.L SK_Tila
    BEQ .loppu
    LDA.L SK_Ruutuja
    INC
    STA.L SK_Ruutuja
    LDA.L SK_Tila
    DEC
    BNE .avattu
    JSR SK_Odottaa
    BRA .loppu
  .avattu:
    JSR SK_Sailyiko
  .loppu:
    JSR SK_Pylvaalla
    RTL

; Osuman ruutu. Vauhtinsa menettänyt Samus osuu samoihin piikkeihin uudestaan: silloin ensimmäisen osuman neuvo on se oikea.
SK_Osui:
    LDA.W #$0000
    STA.L SK_Tila
    STA.L SK_Ruutuja
    LDA.L SK_Neuvottu
    TAY
    LDA.W #!SK_NeuvonKesto
    STA.L SK_Neuvottu
    LDA.W #SK_T_Sininen
    LDX.B DP_Temp12
    BNE +
    CPY.W #$0000
    BEQ .teksti
    RTS
+
    LDX.B DP_Temp14
    BNE .aikaisin
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0004
    BEQ .pallo
    CMP.W #$0008
    BEQ .pallo
    LDA.W #SK_T_Pallona
  .teksti:
    JSL TG_VirheTeksti
    RTS
  .pallo:
    LDA.W #$0001
    STA.L SK_Tila
    LDA.W JumpBinding
    ORA.W #$0800                                ; ylös
    AND.B DP_Controller1New
    STA.L SK_Painettu
    RTS
  .aikaisin:
    LDA.L SK_Avaus                              ; 1 = avaus alkoi osuman ruudulla
    EOR.W #$FFFF
; Avaus oli A ruutua ohi, negatiivinen = liian aikaisin
SK_Ohi:
    PHA
    JSL TG_TasoX
    PLA
    CPX.W #1*2
    BNE .ohi
    CLC
    ADC.W #!SK_Vara
    CMP.W #2*!SK_Vara+1
    BCS .palauta
    LDX.W #SK_T_Aikaisin
    CMP.W #!SK_Vara
    BCC +
    LDX.W #SK_T_Myohassa
+   LDA.W #$0001
    STA.L TGP_Auki
    TXA
    JSL TG_Palaute
    RTS
  .palauta:
    SEC
    SBC.W #!SK_Vara
  .ohi:
    LDX.W #$0001
    JSL TG_Ohi
    RTS

; Osui pallona: avaus kelpaa vain heti seuraavalla ruudulla
SK_Odottaa:
    LDA.B DP_Temp14
    BEQ .pallona
    LDA.L SK_Ruutuja
    CMP.W #$0001
    BNE .myohassa
    INC
    STA.L SK_Tila
    RTS
  .myohassa:
    DEC
    BRA .ohi
  .pallona:
    LDA.W KnockbackDirection
    BNE .rts
    LDA.L SK_Ruutuja
    CMP.W #$0003
    BCC .rts                                    ; takaisku ei ole vielä alkanut
    LDA.L SK_Painettu
    BEQ .eiAvausta
    LDA.W #$FFFF                                ; painallus osui osuman ruudulle eikä tehnyt mitään
  .ohi:
    JSR SK_Ohi
    BRA .loppu
  .eiAvausta:
    LDA.W #SK_T_Avaa
    JSL TG_VirheTeksti
  .loppu:
    LDA.W #$0000
    STA.L SK_Tila
  .rts:
    RTS

; Avattiin oikealla ruudulla: kun takaisku loppuu, Samuksen on oltava yhä sininen
SK_Sailyiko:
    LDA.B DP_Temp12
    BEQ .hukkui
    LDA.W KnockbackDirection
    BNE .rts
    LDA.L SK_Ruutuja
    CMP.W #$000C
    BCC .rts
    LDA.W #$0000
    STA.L SK_Tila
    INC
    STA.L TGP_Auki
    TAX
    DEC
    JSL TG_Onnistui
    RTS
  .hukkui:
    LDA.W #$0000
    STA.L SK_Tila
    LDA.W #SK_T_Eteen
    JSL TG_VirheTeksti
  .rts:
    RTS

; Kiinni olevan pylvään edessä kerrotaan kerran, miten se aukeaa. Tason 3 pylväs sulkeutuu, jos vauhti loppuu ennen lohkoja.
SK_Pylvaalla:
    LDA.L TG_Paluulla
    BNE .rts
    JSL TG_TasoX
    LDA.L TGP_Auki
    BEQ .kiinni
    CPX.W #2*2
    BNE .rts
    LDA.B DP_Temp12
    BNE .rts
    LDA.W SamusXPosition
    CMP.W #!SK_Seina
    BCS .rts
    LDA.W #$0000
    STA.L TGP_Auki
    LDA.W #SK_T_Eteen
    BRA .teksti
  .kiinni:
    LDA.W SK_Pylvaat,X
    BEQ .rts
    CMP.W SamusXPosition
    BCS .rts
    LDA.L SK_Kerrottu
    BNE .rts
    INC
    STA.L SK_Kerrottu
    LDA.W #SK_T_Pylvas
  .teksti:
    JSL TG_VirheTeksti
  .rts:
    RTS
