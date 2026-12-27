; Kraid quick kill: osuma suuhun oikealla hetkellä jättää suun auki, ja Kraid kuolee ennen kuin nousee täyteen korkeuteen.
; KOEHUONE: vain se, mitä huoneen kokeilu tarvitsee.

!KQ_Odotus = 60                         ; ruutuja ennen nousua, pelissä 300. Pelin oma esittely käyttää samaa arvoa

KQ_Kaatui = !TG_TekniikanMuisti         ; 1 = kuolema on käsitelty

TG_kraidquick:
    %TG_Tekniikka(!Morph, $1000, 10, 10, 0, KQ_Ruutu, 0)
    dw .o1, .o2, .o2, .o2, .o2
  .o1: db "SHOOT KRAID IN THE HEAD",!N_Rivi,"THEN INTO THE OPEN MOUTH",0
  .o2: db "KILL KRAID",!N_Rivi,"BEFORE HE RISES",0

KQ_Ruutu:
    LDA.L KQ_Kaatui
    BNE .kamera
    LDA.L TG_Paluulla
    BNE .paluu
    LDA.W Kraid_function
    CMP.W #Function_Kraid_RestrictSamusXPositionToFirstScreen
    BNE +
    LDA.W Kraid_functionTimer
    CMP.W #!KQ_Odotus
    BCC .paluu
    LDA.W #!KQ_Odotus
    STA.W Kraid_functionTimer
    RTL
+   JSL TG_TasoX
    CPX.W #$0000
    BEQ .paluu
    LDA.W Enemy_health
    BEQ .kaatui
    LDA.W Kraid_function
    CMP.W #Function_Kraid_KraidGetsBig_BreakCeilingIntoPlatforms
    BNE .paluu
    LDX.W #$0000
    JSL TG_Uudestaan
    RTL
  .kaatui:
    LDA.W #$0001
    STA.L KQ_Kaatui
    JSL TG_MaaliSaavutettu
    RTL

  .kamera:                                      ; peli vapauttaa kameran vasta kasvaessa, joten oikea ovi jäisi kuvan ulkopuolelle
    LDA.W Kraid_function
    CMP.W #Function_Kraid_FadeInRegularBG_SetToDead_KraidWasAlive
    BNE .paluu
    LDA.W #$0202
    STA.L Scrolls
    LDA.W #$0101
    STA.L Scrolls+2
  .paluu:
    RTL
