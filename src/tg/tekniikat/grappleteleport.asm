; tila 640
; Grapple Teleport: kun Samus vie aktiivisen Grapple-heilunnan (GrappleBeam_Function = $C79D) kynnyksen yli pitäen
; ampumisnappia (X) pohjassa, huonesiirtymän koordinaattisiirtymä (GrappleBeam_EndXPosition) siirtää ankkuripisteen uuteen
; paikkaan ja pelin oma SetSamusAnimationFrameAndPositionDuringGrappleSwinging ($9BC80F) teleportoi Samuksen kiinteän seinän läpi!

!GTL_KynnysX = 17*16+8          ; heilahduskynnys seinän edessä (x = 280)
!GTL_SeinaX  = 19*16            ; umpinaisen seinän sarake (x = 304)
!GTL_LapiX   = 20*16+4          ; seinän oikea puoli (x = 324)
!GTL_Siirto  = 7*16             ; ankkuripisteen siirtymä kynnyksellä (sarake 18 -> sarake 25 = 112 px)

GTL_Ohi      = !TG_TekniikanMuisti+0    ; 1 = teleportti tehty tällä yrityksellä
GTL_Siirretty = !TG_TekniikanMuisti+2   ; 1 = ankkuri siirretty kynnyksellä

TG_grappleteleport:
    %TG_Tekniikka(!Grapple|!HiJump, 0, 0, 0, 0, GTL_Ruutu, GTL_Yritys)
    dw .o1, .o2
  .o1: db "GRAPPLE BLOCK AND SWING TO",!N_Rivi,"THE WALL HOLDING ",!N_Ammu," TO",!N_Rivi,"TELEPORT THROUGH THE WALL",0
  .o2: db "SWING INTO WALL HOLDING ",!N_Ammu,!N_Rivi,"TO GRAPPLE TELEPORT OVER",!N_Rivi,"THE WALL TO THE GOAL",0

GTL_Yritys:
    LDA.W #$0000
    STA.L GTL_Ohi
    STA.L GTL_Siirretty
    LDA.W #$0004                                ; Grapple valittuna HUDissa
    STA.W SelectedHUDItem
    RTL

GTL_Ruutu:
    LDA.L TG_Paluulla
    BNE .loppu
    ; Tarkistetaan läpäisy seinän oikealle puolelle
    LDA.W SamusXPosition
    CMP.W #!GTL_LapiX
    BCC .vasemmalla
    LDA.L GTL_Ohi
    BNE .loppu
    LDA.W #$0001
    STA.L GTL_Ohi
    JSL TG_Suoritus
    LDA.W #GTL_T_Onnistui
    JSL TG_Palaute
    RTL

  .vasemmalla:
    ; Kun palataan riittävän kauas vasemmalle, voi yrittää uudelleen
    CMP.W #!GTL_KynnysX-32
    BCS +
    LDA.W #$0000
    STA.L GTL_Ohi
    STA.L GTL_Siirretty
+   ; Kynnys: jos Samus heiluu seinän edessä (x >= 280) Grapple kiinni ($C79D) ja X pohjassa, siirretään ankkuri
    ; (kuten ovisiirtymässä, joka ei nollaa Grapplea) -> pelin oma bank_9B ($9BC80F) teleportoi Samuksen seinän läpi!
    LDA.L GTL_Siirretty
    BNE .loppu
    LDA.W SamusXPosition
    CMP.W #!GTL_KynnysX
    BCC .loppu
    LDA.W GrappleBeam_Function
    CMP.W #GrappleBeamFunction_Connected_Swinging
    BNE .eiKiinni
    LDA.B DP_Controller1Input
    BIT.W ShotBinding
    BEQ .eiKiinni
    LDA.W GrappleBeam_EndXPosition
    CLC
    ADC.W #!GTL_Siirto
    STA.W GrappleBeam_EndXPosition
    LDA.W #$0001
    STA.L GTL_Siirretty
    RTL
  .eiKiinni:
    ; Jos Samus kävelee kiinni seinään (x >= 294) ilman Grapple-heiluntaa, annetaan neuvo
    LDA.W SamusXPosition
    CMP.W #!GTL_SeinaX-10
    BCC .loppu
    LDA.W #GTL_T_Neuvo
    JSL TG_VirheTeksti
  .loppu:
    RTL

GTL_T_Neuvo:    db "SWING INTO WALL WITH ",!N_Ammu,0
GTL_T_Onnistui: db "GRAPPLE TELEPORT",0
