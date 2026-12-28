; tila 512
; Arm pumping: jokainen kulmanapin (L tai R) painallus ja irrotus juoksun aikana siirtää Samusta yhden pikselin eteenpäin.
; Tasoilla 2 ja 3 este aukeaa vain, jos Samus ehtii vaalealle merkille ajoissa: pelkkä juoksu ei riitä.

!AP_Vali = 12                   ; vapaa taso: pisin väli painallusten vaihdoissa, ruutuja

AP_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty eikä merkillä ole vielä käyty
AP_Kello     = !TG_TekniikanMuisti+2     ; ruutuja lähtöviivasta
AP_Asento    = !TG_TekniikanMuisti+4     ; Pose edellisellä ruudulla, 0 = ei juossut
AP_Odotus    = !TG_TekniikanMuisti+6     ; ruutuja edellisestä vaihdosta

TG_armpump:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, AP_Ruutu, AP_Yritys)
    dw .o1, .o2, .o3
  .o1: db "RUN ",!N_Juoksu," AND TAP ",!N_TahtaaYlos," AGAIN",!N_Rivi,"AND AGAIN. EACH TAP",!N_Rivi,"MOVES YOU TWO PIXELS",0
  .o2: db "RUNNING IS TOO SLOW HERE",!N_Rivi,"TAP ",!N_TahtaaYlos," ALL THE WAY",0
  .o3: db "TAP ",!N_TahtaaYlos," AS FAST AS YOU CAN",0

AP_Merkit:  dw 0, 808, 1336       ; merkin x tasoittain
AP_Rajat:   dw 0, 154, 255        ; ruutuja lähtöviivasta merkille. Pelkkä juoksu alusta asti: 160 ja 271

AP_Yritys:
    LDA.W #$0000
    STA.L TGP_Auki
    STA.L AP_Kello
    STA.L AP_Asento
    INC
    STA.L AP_Kaynnissa
    RTL

AP_Ruutu:
    LDA.L AP_Kaynnissa
    BEQ .paluu
    LDA.L AP_Kello
    INC
    STA.L AP_Kello
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .vapaa
    LDA.W SamusXPosition
    CMP.W AP_Merkit,X
    BCC .paluu
    LDA.W #$0000
    STA.L AP_Kaynnissa
    LDA.L AP_Kello
    CMP.W AP_Rajat,X
    BEQ +
    BCS .hidas
+   LDA.W #$0001
    STA.L TGP_Auki
    JSL TG_Suoritus
  .paluu:
    RTL
  .hidas:
    LDA.W #AP_T_Hidas
  .virhe:
    JSL TG_VirheTeksti
    RTL

  .vapaa:
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0001
    BNE .eiJuokse
    LDA.L AP_Asento
    TAY
    LDA.W Pose
    STA.L AP_Asento
    CPY.W #$0000
    BEQ .aloita
    STY.B DP_Temp12
    CMP.B DP_Temp12
    BEQ .sama
    LDA.W #$0000
    STA.L AP_Odotus
    JSL TG_Suoritus
    RTL
  .sama:
    LDA.L AP_Odotus
    INC
    STA.L AP_Odotus
    CMP.W #!AP_Vali
    BNE .paluu
    LDA.L TG_Putki
    BEQ .paluu
    LDA.W #AP_T_Rytmi
    BRA .virhe
  .eiJuokse:
    LDA.W #$0000
    STA.L AP_Asento
  .aloita:
    LDA.W #$0000
    STA.L AP_Odotus
    RTL

AP_T_Hidas: db "TOO SLOW. TAP FASTER",0
AP_T_Rytmi: db "KEEP TAPPING",0
