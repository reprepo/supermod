; tila 512
; Stop on a dime: kun Samus päästää suunnan ja painaa samalla kulmanappia (L tai R), hän pysähtyy lähes heti. Täydestä juoksusta
; liuku lyhenee 59 pikselistä 11:een.
;
; Liuku mitataan suunnan irrotuksesta pysähtymiseen. Tasoilla 2 ja 3 on pysähdyttävä vaaleille merkeille, järjestyksessä.

!SD_Liuku = 14                  ; pisin kelpaava liuku pikseleinä

SD_Kaynnissa = !TG_TekniikanMuisti+0     ; 1 = lähtöviiva on ylitetty
SD_Tila      = !TG_TekniikanMuisti+2     ; 0 = odottaa juoksua, 1 = juoksee, 2 = suunta on irti
SD_Vauhti    = !TG_TekniikanMuisti+4     ; juoksunapin lisävauhti irrotuksessa
SD_X0        = !TG_TekniikanMuisti+6     ; Samuksen x irrotuksessa
SD_EdX       = !TG_TekniikanMuisti+8
SD_Merkki    = !TG_TekniikanMuisti+10    ; seuraava merkki

TG_stopdime:
    %TG_Tekniikka(!Morph, 0, 0, 0, 0, SD_Ruutu, SD_Yritys)
    dw .o1, .o2, .o3
  .o1: db "RUN ",!N_Juoksu,". FIRST HOLD ",!N_TahtaaYlos,!N_Rivi,"THEN LET GO OF ",!N_Oikea,!N_Rivi,"TO STOP WITHOUT SLIDING",0
  .o2: db "RUN ",!N_Juoksu," AND STOP",!N_Rivi,"ON THE MARK",0
  .o3: db "STOP ON ALL THREE MARKS",!N_Rivi,"IN ORDER",0

; Merkit tasoittain: Samuksen x vähintään ja enintään
SD_Merkit:  dw .t2, .t2, .t3
  .t2: dw 592, 640, 0
  .t3: dw 320, 352, 560, 592, 800, 832, 0

SD_Yritys:
    LDA.W #$0000
    STA.L SD_Tila
    STA.L SD_Merkki
    STA.L TGP_Auki
    INC
    STA.L SD_Kaynnissa
  .paluu:
    RTL

SD_Ruutu:
    LDA.L SD_Kaynnissa
    BEQ SD_Yritys_paluu
    LDA.B DP_Controller1Input
    BIT.W #$0200
    BNE .alkuun
    BIT.W #$0100
    BEQ .irti
    LDA.W MovementType
    AND.W #$00FF
    CMP.W #$0001
    BNE .alkuun
    STA.L SD_Tila
    LDA.W SamusXExtraRunSpeed
    STA.L SD_Vauhti
    LDA.W SamusXPosition
    STA.L SD_X0
    RTL
  .irti:
    LDA.L SD_Tila
    BEQ .paluu
    CMP.W #$0002
    BEQ .liuku
    LDA.W #$0002
    STA.L SD_Tila
    BRA .muista
  .liuku:
    LDA.W SamusXPosition
    CMP.L SD_EdX
    BEQ .pysahtyi
  .muista:
    LDA.W SamusXPosition
    STA.L SD_EdX
    RTL
  .alkuun:
    LDA.W #$0000
    STA.L SD_Tila
  .paluu:
    RTL

  .pysahtyi:
    LDA.W #$0000
    STA.L SD_Tila
    LDA.W MovementType                          ; hypystä tai pallosta pysähtyminen ei ole tämä temppu
    AND.W #$00FF
    BEQ +
    CMP.W #$0005                                ; kyykky pysäyttää samoin, mutta se on eri temppu
    BNE .paluu
    LDA.L SD_Vauhti
    BEQ .paluu
    LDA.W #SD_T_Kyykky
    BRA .virhe
+   LDA.L SD_Vauhti
    BNE +
    LDA.W #SD_T_Hidas
    BRA .virhe
+   LDA.W SamusXPosition
    SEC
    SBC.L SD_X0
    CMP.W #!SD_Liuku+1
    BCC +
    LDA.W #SD_T_Liuku
  .virhe:
    JSL TG_VirheTeksti
    RTL
+   JSL TG_TasoX
    CPX.W #0*2
    BEQ .kelpaa
    LDA.W SD_Merkit,X
    CLC
    ADC.L SD_Merkki
    TAX
    LDA.W $0000,X
    BEQ .paluu                                  ; kaikki on jo tehty
    LDA.W SamusXPosition
    CMP.W $0000,X
    BCC .ohi
    CMP.W $0002,X
    BCS .ohi
    LDA.L SD_Merkki
    CLC
    ADC.W #$0004
    STA.L SD_Merkki
    LDA.W $0004,X
    BNE .kelpaa
    LDA.W #$0001
    STA.L TGP_Auki
  .kelpaa:
    JSL TG_Suoritus
    RTL
  .ohi:
    LDA.W #SD_T_Ohi
    BRA .virhe

SD_T_Hidas: db "RUN FASTER BEFORE YOU STOP",0
SD_T_Liuku: db "YOU SLID TOO FAR",0
SD_T_Kyykky: db "USE ",!N_TahtaaYlos," AND DO NOT CROUCH",0
SD_T_Ohi:   db "STOP ON THE NEXT MARK",0
