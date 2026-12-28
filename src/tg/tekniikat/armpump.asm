; tila 512
; Arm pumping: jokainen kulmanapin (L tai R) painallus ja irrotus juoksun aikana siirtää Samusta yhden pikselin eteenpäin.
; Tasoilla 2 ja 3 este aukeaa vain, jos Samus ehtii vaalealta merkiltä toiselle ajoissa: pelkkä juoksu ei riitä. Ensimmäinen merkki
; on niin kaukana, että vauhti on siinä täysi, olipa lähtöpaikka mikä tahansa.

!AP_Vali = 12                   ; vapaa taso: pisin väli painallusten vaihdoissa, ruutuja

!AP_Alku = 328                  ; ensimmäisen merkin x: kello käynnistyy

AP_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty eikä toisella merkillä ole vielä käyty
AP_Kello     = !TG_TekniikanMuisti+2     ; ruutuja ensimmäisestä merkistä
AP_Asento    = !TG_TekniikanMuisti+4     ; Pose edellisellä ruudulla, 0 = ei juossut
AP_Odotus    = !TG_TekniikanMuisti+6     ; ruutuja edellisestä vaihdosta

TG_armpump:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, AP_Ruutu, AP_Yritys)
    dw .o1, .o2, .o3
  .o1: db "RUN ",!N_Juoksu," AND TAP ",!N_TahtaaAlas," AND ",!N_TahtaaYlos,!N_Rivi,"IN TURN. EACH TAP",!N_Rivi,"MOVES YOU FORWARD",0
  .o2: db "RUNNING IS TOO SLOW HERE",!N_Rivi,"TAP ",!N_TahtaaAlas," AND ",!N_TahtaaYlos," ALL THE WAY",!N_Rivi,"FROM MARK TO MARK",0
  .o3: db "TAP AS FAST AS YOU CAN",!N_Rivi,"FROM MARK TO MARK",0

AP_Merkit:  dw 0, 1064, 1336      ; toisen merkin x tasoittain
AP_Rajat:   dw 0, 152, 203        ; ruutuja merkiltä toiselle. Pelkkä juoksu: 156 ja 213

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
    JSL TG_TasoX
    CPX.W #0*2
    BEQ .vapaa
    LDA.W SamusXPosition
    CMP.W #!AP_Alku
    BCS +
    LDA.W #$0000                                ; takaisin merkin taakse: uusi yritys
    STA.L AP_Kello
    RTL
+   LDA.L AP_Kello
    INC
    STA.L AP_Kello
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
    LDA.B DP_Controller1Input
    BIT.W #$0300                                ; vasen tai oikea: loppuliuku ei katkaise putkea
    BEQ .eiJuokse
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

AP_T_Hidas: db "TAP FASTER TO BE IN TIME",0
AP_T_Rytmi: db "KEEP TAPPING",0
