; Jatkuva vino bomb jump: jokainen pommi räjähtää, kun pallo on vielä ilmassa, ja työntää sitä uudestaan vinosti.
;
; Pommi räjähtää 52 ruutua laskemisesta. Työnnön suunta on pommista pallon puolelle, ja se jatkaa pallon senhetkistä vauhtia.
; Rytmi toistuu kahden työnnön välein (mitattu pelissä):
; 1. Työnnön hetkellä pommi. Pallo ohjataan takaisin, ja se putoaa 52 ruudun päästä tämän pommin viereen: heikko työntö. Nousun
;    huipulla toinen pommi: ikkuna on !CB_Leveys ruutua, ja se alkaa !CB_Alku ruutua työnnöstä.
; 2. Heikko työntö vie saman tien toisen pommin luo, joka räjähtää 24–28 ruudun päästä ja nostaa kunnolla. Siihen asti ohjataan eteen.
; Joka toinen työntö siis nostaa, ja kaksi työntöä vie noin 42 pikseliä ylös ja eteen.
;
; Huoneen muoto ei estä muita reittejä tasanteelle, joten portti maalin edessä aukeaa vasta, kun pallo laskeutuu tasanteelle ja on
; saanut ilmassa tarpeeksi vinoja työntöjä. Maasta lähtevää ja suoraan ylös vievää työntöä ei lasketa.

!CB_Korkeus = 32                         ; näin paljon alun yläpuolella ollaan jo tasanteella
!CB_Alku    = 23                         ; toisen pommin ikkuna ruutuina työnnöstä
!CB_Leveys  = 8
!CB_VaakaAlku   = 26                     ; sama, kun lennetään mahdollisimman pitkälle (sidebomb)
!CB_VaakaLeveys = 4
!CB_Toiseksi = 10                        ; tätä myöhemmin laskettu pommi on kierroksen toinen
!CB_Ensimmaiseen = 5                     ; ensimmäinen pommi näin monen ruudun sisällä työnnöstä: muuten pallo ehtii maahan ennen räjähdystä
!CB_Etuajassa = 20                       ; enintään näin paljon ennen työntöä laskettu pommi oli tarkoitettu ensimmäiseksi

CB_Tyontoja = !TG_TekniikanMuisti+0      ; vinoja työntöjä tämän lennon aikana
CB_EdSuunta = !TG_TekniikanMuisti+2      ; BombJumpDirection edellisellä ruudulla
CB_Ilmassa  = !TG_TekniikanMuisti+4      ; 1 = pallo oli ilmassa edellisellä ruudulla
CB_Kierros  = !TG_TekniikanMuisti+6      ; TG_Ruudut kierroksen aloittaneella työnnöllä, 0 = ketjua ei ole
CB_Toinen   = !TG_TekniikanMuisti+8      ; toisen pommin ruutu siitä, 0 = ei vielä
CB_EdAjat   = !TG_TekniikanMuisti+10     ; pommien laskurit edellisellä ruudulla, 5 pommia
CB_Eka      = !TG_TekniikanMuisti+20     ; TG_Ruudut viimeisimmällä pommilla, joka ei ole kierroksen toinen
CB_Vaadittu = !TG_TekniikanMuisti+22     ; työntöjä ilmassa ennen kuin portti aukeaa
CB_Ylhaalta = !TG_TekniikanMuisti+28     ; 1 = tämä lento lähti tasanteelta, jonka ketju vasta avaisi
CB_Vaaka    = !TG_TekniikanMuisti+26     ; 1 = sidebomb: toisen pommin ikkuna on kapeampi
CB_Pohja    = !TG_TekniikanMuisti+24     ; ketjun lähtölattia näin monta pikseliä huoneen alun yläpuolella. Vain loppuball

TG_cwbj:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, CB_Ruutu, CB_Yritys)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "BOMB RIGHT AFTER 1ST PUSH",!N_Rivi,"HOLD ",!N_Vasen,", BOMB AT THE PEAK",!N_Rivi,"2ND PUSH: ",!N_Oikea," UNTIL THE 3RD",0
  .o3: db "FOUR PUSHES IN THE AIR",!N_Rivi,"AFTER THE FIRST ONE",!N_Rivi,"OPEN THE GATE",0
  .o4: db "FOUR PUSHES IN THE AIR",!N_Rivi,"THE LAVA IS DEADLY",0
  .o5: db "SIX PUSHES IN THE AIR",!N_Rivi,"THEN ROLL THROUGH THE GAP",0
CB_Vasemmalta: db "START AGAIN FROM THE LEFT",0
CB_Lisaa:  db "MORE PUSHES IN THE AIR",0
CB_Huippu: db "ANOTHER BOMB AT THE PEAK",0
CB_Aikaisin: db "1ST BOMB TOO EARLY",0
CB_Myohaan: db "1ST BOMB TOO LATE",0
CB_Puuttuu: db "BOMB RIGHT AFTER THE PUSH",0
CB_Ohjaus: db "STEER BACK, THEN FORWARD",0

; Työntöjä ilmassa ennen kuin portti aukeaa, tasoittain. 0 = ei porttia
CB_Vaaditut: dw 0, 2, 4, 4, 6, 2           ; viimeinen: loppuball, osan 4 ensimmäinen tasanne

CB_Yritys:
    LDA.W #$0000
    STA.L CB_Tyontoja
    STA.L CB_EdSuunta
    STA.L CB_Ilmassa
    STA.L CB_Kierros
    STA.L CB_Eka
    STA.L CB_Pohja
    STA.L CB_Ylhaalta
    STA.L TGP_Auki
    JSL TG_TasoX
    LDA.W CB_Vaaditut,X
    STA.L CB_Vaadittu
    RTL

CB_Ruutu:
    JSR CB_Pommit
    LDA.L CB_EdSuunta
    TAY
    LDA.W BombJumpDirection
    AND.W #$00FF
    STA.L CB_EdSuunta
    BEQ .lento
    CPY.W #$0000
    BNE .lento
    CMP.W #$0002                                ; uusi työntö. 2 = suoraan ylös
    BEQ .lento
    LDA.L CB_Ilmassa
    BEQ .kierros
    LDA.L CB_Tyontoja
    INC
    STA.L CB_Tyontoja
    AND.W #$0001
    BNE .heikko
    JSR CB_Ikkuna
    CMP.W #$8000
    BCC +
    LDA.W #$0000
+   CPX.W #!CB_VaakaLeveys                      ; työntö tuli, joten ajoitus oli hyvä, vaikka se olisi mitatun ikkunan reunan yli
    BNE +
    CMP.W #!CB_VaakaLeveys
    BCC ++
    LDA.W #!CB_VaakaLeveys-1
+   CMP.W #!CB_Leveys
    BCC ++
    LDA.W #!CB_Leveys-1
++  JSL TG_Onnistui
  .kierros:
    LDA.L TG_Ruudut
    INC                                         ; seuraava ruutu on ruutu 0, sillä ensimmäisen pommin ehtii laskea
    STA.L CB_Kierros
    LDA.W #$0000
    STA.L CB_Toinen
    BRA .lento
  .heikko:
    JSL TG_Suoritus

  .lento:
    LDA.W SamusYDirection
    BEQ .maassa
    LDA.L CB_Ilmassa
    BNE +
    INC
    STA.L CB_Ilmassa
    JSR CB_Tasanteella
    LDA.W #$0000
    ROL
    STA.L CB_Ylhaalta
+   RTL

  .maassa:
    LDA.L CB_Ilmassa
    BEQ .paluu
    LDA.W #$0000
    STA.L CB_Ilmassa
    LDA.L TG_Kesken
    BEQ .poikki
    JSR CB_Tasanteella
    BCC .alhaalla
    LDA.L CB_Ylhaalta                           ; tasanteelle voi myös hypätä: vain alempaa lähtenyt ketju kelpaa
    BNE .vaara
    LDA.L CB_Tyontoja                           ; tasanteella: portti jää auki, vaikka pallo pomppisi siinä uudestaan
    CMP.L CB_Vaadittu
    BCC .vajaa
    LDA.W #$0001
    STA.L TGP_Auki
    BRA .nollaa
  .vaara:
    LDY.W #CB_Vasemmalta
    BRA +
  .vajaa:
    LDY.W #CB_Lisaa
+   LDA.L TGP_Auki
    BNE .nollaa
    TYA
    JSL TG_VirheTeksti
    BRA .nollaa
  .alhaalla:
    LDA.L TG_Paluulla
    BNE .poikki
    LDA.W #$0000                                ; portti ei jää auki niin, että tasanteelle voisi sitten vain hypätä
    STA.L TGP_Auki
  .poikki:
    JSR CB_Neuvo
  .nollaa:
    LDA.W #$0000
    STA.L CB_Tyontoja
    STA.L CB_Kierros
  .paluu:
    RTL

; Palauttaa C = 1, kun Samus on ketjun lähtölattian yläpuolella olevan tasanteen korkeudella.
CB_Tasanteella:
    LDA.L TG_HuoneTiedot
    TAX
    LDA.L !TG_TiedotPankki+!TGT_AlkuY,X
    SEC
    SBC.W SamusYPosition
    SEC
    SBC.L CB_Pohja
    BMI +
    CMP.W #!CB_Korkeus
    RTS
+   CLC
    RTS

; Pallo putosi maahan, ja ketju katkesi. Syy näkyy kierroksen pommeista: jompikumpi puuttui tai oli väärään aikaan tai ohjaus vei ohi
CB_Neuvo:
    LDA.L CB_Kierros
    BEQ .paluu
    LDA.L CB_Tyontoja
    AND.W #$0001
    BNE .toinen                                 ; heikko työntö tuli, joten ensimmäinen pommi oli hyvä
    LDA.L CB_Eka
    SEC
    SBC.L CB_Kierros
    CMP.W #!CB_Ensimmaiseen
    BCC .toinen
    TAX
    LDA.W #CB_Myohaan
    CPX.W #$8000
    BCC +
    LDA.W #CB_Aikaisin
    CPX.W #-!CB_Etuajassa
    BCS +
    LDA.L CB_Toinen
    CMP.W #$0001
    LDA.W #CB_Myohaan                           ; niin myöhään, että pommi laskettiin toiseksi
    BCS +
    LDA.L CB_Tyontoja                           ; työnnön jälkeen ei tullut pommia lainkaan
    BNE .lopetti
    LDA.W #CB_Puuttuu
    BRA +
  .lopetti:                                     ; ketju onnistui jo ja päättyi siihen: ei neuvoa
    JSL TG_Virhe
    RTS
  .toinen:
    LDA.L CB_Toinen
    BEQ .puuttui
    JSR CB_Ikkuna
    STX.B DP_Temp18
    CMP.B DP_Temp18
    BCC .ohjaus
    JSL TG_Ohi
  .paluu:
    RTS
  .ohjaus:
    LDA.W #CB_Ohjaus
    BRA +
  .puuttui:
    LDA.W #CB_Huippu
+   JSL TG_VirheTeksti
    RTS

; A = toisen pommin ruutu ikkunan alusta, X = ikkunan leveys
CB_Ikkuna:
    LDX.W #!CB_Leveys
    LDA.L CB_Vaaka
    BNE .vaaka
    LDA.L CB_Toinen
    SEC
    SBC.W #!CB_Alku
    RTS
  .vaaka:
    LDX.W #!CB_VaakaLeveys
    LDA.L CB_Toinen
    SEC
    SBC.W #!CB_VaakaAlku
    RTS

; Kierroksen pommien ruudut talteen
CB_Pommit:
    LDX.W #$0008
  .seuraava:
    LDA.L CB_EdAjat,X
    TAY
    LDA.W SamusProjectile_BombTimers,X
    STA.L CB_EdAjat,X
    BEQ +
    CPY.W #$0000
    BNE +
    LDA.L CB_Kierros
    BEQ .eka
    LDA.L CB_Tyontoja
    AND.W #$0001
    BNE .eka
    LDA.L TG_Ruudut
    SEC
    SBC.L CB_Kierros
    CMP.W #!CB_Toiseksi
    BCC .kierroksella
    STA.L CB_Toinen
    BRA +
  .kierroksella:
    LDA.L CB_Eka                                ; hyvään aikaan laskettu jää voimaan, vaikka perään tulee toinen
    SEC
    SBC.L CB_Kierros
    CMP.W #!CB_Ensimmaiseen
    BCC +
  .eka:
    LDA.L TG_Ruudut
    STA.L CB_Eka
+   DEX
    DEX
    BPL .seuraava
    RTS
