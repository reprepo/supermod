; tila 768
; Zebetite skip: vino shinespark ulkoneman alta seinän sisään (bank_94.asm $8D2B) ja kyykkyhyppy Zebetiten läpi.
;
; Kun Samus laukaisee vinon shinesparkin (nopeus >= 8 px/ruutu) seinää vasten ulkoneman alta (x = 811, y = 195),
; r8-laatan puolikorkea rinne (1:00) kohdistaa Samuksen kauempaan puoliskoon (x = 819, 8 px seinän sisällä).
; Pitämällä alas pohjassa törmäyksen lopussa Samus jää kyykkyyn (y = 154), josta lyhyt alas + hyppy (1-4 ruutua)
; ja sen jälkeen oikea + hyppy vievät suoraan Zebetiten läpi toiselle puolelle (x >= 840) ilman ohjuksia.

!ZS_SeinaMin = 816
!ZS_SeinaMax = 836
!ZS_OhiX     = 840
!ZS_JumiVihje = 30
!ZS_JumiUusi  = 90
!ZS_PaluuViive = 45

ZS_Sisalla   = !TG_TekniikanMuisti+0    ; 0 = ulkona, 1 = seinässä sparkin aikana, 2 = kyykkyvihje näytetty
ZS_Jumi      = !TG_TekniikanMuisti+2    ; ruutuja seinän sisällä ilman kyykkyä törmäyksen jälkeen
ZS_Ohitettu  = !TG_TekniikanMuisti+4    ; 1 = vapaa taso ohitettu
ZS_PaluuAika = !TG_TekniikanMuisti+6    ; ruutuja vapaan tason ohituksesta

TG_zebetiteskip:
    %TG_Tekniikka(!Morph|!HiJump|!Speed, 0, 0, 0, 0, ZS_Ruutu, ZS_Yritys)
    dw .o1, .o2, .o3, 0, 0
  .o1: db "CHARGE SPARK. GO UNDER",!N_Rivi,"THE LEDGE AND SPARK UP-R.",!N_Rivi,"HOLD DOWN. TAP ",!N_Hyppy,". JUMP R",0
  .o2: db "SKIP THE ZEBETITE WITH",!N_Rivi,"A DIAGONAL SHINESPARK",!N_Rivi,"AND REACH THE GOAL",0
  .o3: db "CARRY YOUR SHINECHARGE",!N_Rivi,"OVER THE SPIKES AND SKIP",!N_Rivi,"UNDER THE RINKA",0

ZS_Kyykky:   db "TAP ",!N_Hyppy," WITH DOWN. JUMP R",0
ZS_PidaAlas: db "HOLD DOWN AS SPARK ENDS",0
ZS_Ohitit:   db "ZEBETITE SKIPPED",0

ZS_Yritys:
    LDA.L SRAMMirror_Event
    AND.W #$FFC7
    STA.L SRAMMirror_Event
    LDA.W #$0003
    STA.W Zebetite_destroyedCounter
    LDA.W #$0000
    STA.L ZS_Sisalla
    STA.L ZS_Jumi
    STA.L ZS_Ohitettu
    STA.L ZS_PaluuAika
    RTL

ZS_Ruutu:
    LDA.L SRAMMirror_Event
    AND.W #$FFC7
    STA.L SRAMMirror_Event
    LDA.W TimeIsFrozenFlag
    BEQ +
    RTL
+   LDA.L TG_Paluulla
    ORA.L TG_Maalissa
    BEQ .aktiivinen
    LDA.W Enemy_properties
    ORA.W #$0200
    STA.W Enemy_properties
    LDA.W Enemy_properties+$40
    ORA.W #$0200
    STA.W Enemy_properties+$40
    LDA.L TG_Paluulla
    BEQ .aktiivinen
    RTL

  .aktiivinen:
    JSL TG_TasoX
    TXA
    BNE .seinatarkistus
    LDA.L ZS_Ohitettu
    BEQ .tarkistaOhi
    LDA.L ZS_PaluuAika
    INC
    STA.L ZS_PaluuAika
    CMP.W #!ZS_PaluuViive
    BCS +
    RTL
+   JSL TG_UusiYritys
    RTL

  .tarkistaOhi:
    LDA.W SamusXPosition
    CMP.W #!ZS_OhiX
    BCC .seinatarkistus
    LDA.W #$0001
    STA.L ZS_Ohitettu
    LDA.W #ZS_Ohitit
    JSL TG_Palaute
    JSL TG_Suoritus
    RTL

  .seinatarkistus:
    LDA.W SamusXPosition
    CMP.W #!ZS_SeinaMin
    BCC .ulkona
    CMP.W #!ZS_SeinaMax
    BCS .ulkona
    LDA.W Pose
    CMP.W #$00CD
    BNE .crashOhi
    LDA.W #$0001
    STA.L ZS_Sisalla
    LDA.W #$0000
    STA.L ZS_Jumi
    RTL

  .crashOhi:
    ; Ainoa läpäisevä kyykkyasento seinän sisällä on Pose=$0001, Y=156 (alas pidettynä törmäyksen lopusta).
    ; Jos pelaaja hyppää ilman alas-nappia (Pose=$0027, Y=154) tai myöhästyy (Y=160), hän jää jumiin -> uusi yritys.
    LDA.W SamusYPosition
    CMP.W #156
    BNE .jumi
    LDA.W Pose
    CMP.W #$0001
    BNE .jumi
    LDA.L TG_Napit
    BIT.W #$0400                                ; alas pohjassa
    BEQ .jumi
    LDA.W #$0000
    STA.L ZS_Jumi
    LDA.L ZS_Sisalla
    CMP.W #$0001
    BNE .paluu
    LDA.W #$0002
    STA.L ZS_Sisalla
    LDA.W #ZS_Kyykky
    JSL TG_Palaute
    RTL

  .jumi:
    LDA.L ZS_Jumi
    INC
    STA.L ZS_Jumi
    CMP.W #!ZS_JumiVihje
    BNE +
    LDA.W #ZS_PidaAlas
    JSL TG_VirheTeksti
    RTL
+   CMP.W #!ZS_JumiUusi
    BCC .paluu
    JSL TG_UusiYritys
    RTL

  .ulkona:
    LDA.W #$0000
    STA.L ZS_Sisalla
    STA.L ZS_Jumi
  .paluu:
    RTL
