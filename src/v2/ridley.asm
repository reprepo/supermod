; Vaikeutettu Ridley. Alkuperäiset hyökkäykset säilyvät, ja niiden väliin tulee kaksi uutta (V2_RI_Valitse).
; - Huone on musta ja hiljainen, kunnes silmät syttyvät ja pomo karjaisee.
; - Tulisade: Ridley karjuu ja katoaa ylös pimeyteen, ja katonrajaan syttyy liekkejä. Aukko on turvapaikka, ja se vaihtuu joka aallossa.
; - Häntäloikka: Ridley pomppii hännällään huoneen päästä päähän. Korkean loikan ali pääsee.
; - Laava kuohuu välillä tasanteen yli. Maa tärisee ennen sitä.
; - Raivossa huone pimenee, ja osa sateen liekeistä ja loikkien jäljet jäävät palamaan lattialle. Ne voi ampua sammuksiin.

!RI_Kappale = 5
!RI_Karjunta = $0059                    ; pomon oma ääni, kirjasto 2
!RI_LiekinAani = $002B
!RI_LaavaAlhaalla = $01B8               ; tavallinen korkeus taistelussa, juuri tasanteen alla
!RI_LiekinLattia = $01A8                ; tasanteella palavan liekin korkeus
!RI_VasenSarake = $0048                 ; tasanteella on yhdeksän 16 pikselin saraketta
!RI_Sarakkeita = 9
!RI_AukonLeveys = 3
!RI_SadeX = $0080
!RI_HannanPituus = $0080                ; Ridleyn keskikohdasta riippuvan hännän kärkeen

V2_RI_Funktio    = !V2_PomonMuisti+$00  ; toiminto edellisellä ruudulla
V2_RI_Ajastin    = !V2_PomonMuisti+$02  ; tulisateen ruudut
V2_RI_Aaltoja    = !V2_PomonMuisti+$04  ; sateesta jäljellä
V2_RI_Sarake     = !V2_PomonMuisti+$06  ; seuraava liekki
V2_RI_Aukko      = !V2_PomonMuisti+$08  ; aukon ensimmäinen sarake
V2_RI_Vali       = !V2_PomonMuisti+$0A  ; ruutuja seuraavaan liekkiin
V2_RI_Loikkia    = !V2_PomonMuisti+$0C  ; häntäloikkia jäljellä, 0 = tavallinen pomppu
V2_RI_Suunta     = !V2_PomonMuisti+$0E  ; loikan suunta: 0 = oikealle
V2_RI_Laava      = !V2_PomonMuisti+$10  ; ruutuja laavan seuraavaan vaiheeseen
V2_RI_LaavaTila  = !V2_PomonMuisti+$12  ; 0 = alhaalla, 1 = varoittaa, nousee tai on ylhäällä, 2 = laskee
V2_RI_Piilossa   = !V2_PomonMuisti+$14  ; 1 = piirto on pois päältä, koska Ridley on sateen ajan kuvan yläpuolella

; === Kytkennät ===============================================================
org EnemyHeaders_Ridley+$12             ; initAI
    dw V2_RI_Init
org EnemyHeaders_Ridley+$18             ; mainAI
    dw V2_RI_Main
org EnemyHeaders_Ridley+$1C             ; hurtAI: ajetaan mainAI:n sijaan, kun osuma vilkuttaa pomoa
    dw V2_RI_Osuma
org Function_Ridley_DecideAction        ; JSR.W GetFightActionChoices
    JMP.W V2_RI_Valinta
org SetRidleyPogoSpeeds                 ; LDA.W RandomNumberSeed
    JMP.W V2_RI_PogonNopeus

; === Pomon omassa pankissa ===================================================
org !ROM_V2_RI_Oma_Alku

V2_RI_Init:
    JSL InitAI_Ridley
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_RI_Alusta
+   RTL

V2_RI_Main:
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_RI_Ruutu
+   JMP.W MainAI_Ridley

V2_RI_Osuma:
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_RI_Ruutu
+   JMP.W HurtAI_Ridley

V2_RI_Valinta:
    LDA.L BR_Vaikea
    BEQ .tavallinen
    JSL V2_RI_Valitse
    BCC .tavallinen
    JMP.W (Ridley_function)
  .tavallinen:
    JSR.W GetFightActionChoices
    JMP.W Function_Ridley_DecideAction+$03

V2_RI_PogonNopeus:
    LDA.W RandomNumberSeed
    JSR.W SetRidleyPogoSpeeds+$03
    LDA.L BR_Vaikea
    BEQ +
    JSL V2_RI_Loikka
+   RTS

; Arvo muuttujalle Ridley_function: Ridley on kuvan yläpuolella sateen ajan.
V2_RI_F_Sade:
    LDA.L V2_RI_Ajastin
    BNE +
    JSR.W SetNeutralRidleyTail
    LDA.W #InstList_Ridley_FacingLeft_OpeningRoar   ; valitsee itse puolen
    JSR.W SetRidleyInstList
+   LDA.L V2_RI_Aaltoja
    BEQ .palaa
    LDA.W #!RI_SadeX
    STA.B DP_Temp12
    LDA.W #!V2_RI_SadeKorkeus
    STA.B DP_Temp14
    LDX.W #$0000
    LDY.W #$000B
    JSR.W RidleyAcceleration
    JSL V2_RI_Sade
    RTS
  .palaa:                               ; tasaista vauhtia: kiihtyvä pomo ehtisi osua heti, kun se tulee näkyviin
    STZ.W Ridley_XVelocity
    LDY.W #$0000
    LDA.L V2_RI_Vali                    ; viimeiset liekit putoavat ensin
    CMP.W #!V2_RI_PaluuAika
    BCS +
    LDA.W Enemy_YPosition
    BMI ++
    CMP.W #!V2_RI_PaluuKorkeus
    BCS +
++  LDY.W #!V2_RI_PaluuNopeus
+   STY.W Ridley_YVelocity
    JSL V2_RI_Sade
    RTS
warnpc !ROM_V2_RI_Oma_Loppu+1

; === Yhteinen koodipankki ====================================================
org !ROM_V2_RI_85_Alku

V2_RI_Alusta:
    JSL V2_NollaaPomo
    LDA.W #!V2_RI_Kunto
    STA.W Enemy_health
    LDA.W #!V2_RI_LaavaAlku
    STA.L V2_RI_Laava
    LDX.W #$001A                        ; peli häivyttää taustan esiin vasta karjunnassa: laske himmennys valmiista väreistä
-   LDA.L FadeInRidleyRoomBackground_paletteE,X
    STA.L TargetPalettes_BGP7+2,X
    DEX
    DEX
    BPL -
    LDA.W #!V2_RI_Valo
    LDY.W #!V2_RI_RaivoValo
    JSL V2_ValoAlusta
    LDX.W #$001C
    LDA.W #$0000
-   STA.L TargetPalettes_BGP7+2,X
    DEX
    DEX
    BPL -
    RTL

; Joka ruudulla ennen pomon omaa toimintoa.
V2_RI_Ruutu:
    JSL V2_ValoRuutu
    JSR V2_RI_Piilota
    LDA.L V2_Vaihe
    BEQ .esittely
    CMP.W #$0003
    BEQ .paluu
    LDA.W Enemy_health
    BNE .elossa
    LDA.L V2_RI_LaavaTila
    BEQ +
    JSR V2_RI_LaskeLaava
+   JSL V2_PomoKuoli
  .paluu:
    RTL

  .esittely:
    LDA.W Ridley_function
    CMP.W #Function_Ridley_WaitToRoar
    BEQ .musiikkiAlkoi
    CMP.W #Function_Ridley_TransitionToFlying
    BEQ .alkaa
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_RI_PimeysAlku
    BNE .paluu
    LDA.W #$7FFF
    JSL V2_ValoPois
    LDA.W #$7FFF
    LDY.W #!RI_Kappale
    JSL V2_Hiljenna
    RTL
  .musiikkiAlkoi:                       ; peli jonotti kappaleen itse
    LDA.W #$0000
    STA.L V2_Hiljaisuus
    RTL
  .alkaa:
    LDA.W #$0000
    STA.L V2_Askeleet
    INC
    STA.L V2_Vaihe
    JSL V2_ValoPaalle
    RTL

  .elossa:
    LDA.L Ridley_fightMode              ; 1 = taistelu, 2 = väistää power bombia
    CMP.W #$0001
    BNE .paluu
    JSR V2_RI_LaavaRuutu
    LDA.L V2_Vaihe
    CMP.W #$0001
    BNE .vaihtuiko
    LDA.W Enemy_health
    CMP.W #!V2_RI_RaivoRaja
    BCS .vaihtuiko
    LDA.L Ridley_holdingSamus
    BNE .vaihtuiko
    LDA.W #!V2_RI_RaivonHiljaisuus
    LDY.W #!RI_Kappale
    JSL V2_AloitaRaivo
    LDA.L V2_RI_LaavaTila
    BEQ +
    JSR V2_RI_LaskeLaava
+   JSR V2_RI_AloitaSade
  .vaihtuiko:
    LDA.W Ridley_function
    CMP.L V2_RI_Funktio
    BEQ .valmis
    STA.L V2_RI_Funktio
    CMP.W #Function_Ridley_Swoop_MoveToPosition
    BEQ .syoksy
    CMP.W #Function_Ridley_Pogo_WaitAtPosition
    BNE .valmis
    LDA.L V2_RI_Loikkia
    BEQ .valmis
    LDA.W #!V2_RI_LoikanVaroitus
    STA.W Ridley_functionTimer
    BRA .varoita
  .syoksy:                              ; pomo katoaa ylös ja syöksyy sieltä
    LDA.W #!V2_RI_SyoksynVaroitus
  .varoita:
    JSR V2_RI_Pimenna
  .valmis:
    RTL

; Kuvan ulkopuolella olevan Ridleyn piirto hidastaisi peliä, kun ruudulla on sateen liekit.
V2_RI_Piilota:
    LDA.L V2_RI_Piilossa
    BEQ +
    LDA.W #$0000
    STA.L V2_RI_Piilossa
    LDA.W Enemy_properties
    AND.W #$FEFF
    STA.W Enemy_properties
+   LDA.W Ridley_function
    CMP.W #V2_RI_F_Sade
    BNE .paluu
    LDA.W Enemy_YPosition
    CLC
    ADC.W #!RI_HannanPituus
    BMI .piiloon
    CMP.W Layer1YPosition
    BCS .paluu
  .piiloon:
    LDA.W #$0001
    STA.L V2_RI_Piilossa
    LDA.W Enemy_properties
    ORA.W #$0100
    STA.W Enemy_properties
  .paluu:
    RTS

; Karjunta ja pimeys A ruuduksi. Pidempi pimeys jatkuu.
V2_RI_Pimenna:
    CMP.L V2_Pimea
    BCC +
    JSL V2_ValoPois
+   LDA.W #!RI_Karjunta
    JSL QueueSound_Lib2_Max6
    RTS

; --- Hyökkäyksen valinta -----------------------------------------------------
; Palauttaa C = 1, jos vuorossa on uusi hyökkäys. Kuoleva pomo käyttää vain pelin omia: ne vievät kuolinkohtaukseen.
V2_RI_Valitse:
    LDA.W #$0000
    STA.L V2_RI_Loikkia
    LDA.W Enemy_health
    BEQ .pelinOma
    LDA.L V2_RI_LaavaTila               ; laava on jo tarpeeksi väistettävää
    BNE .pelinOma
    LDA.L V2_Askeleet
    INC
    STA.L V2_Askeleet
    CMP.W #!V2_RI_UusiVarma
    BCS .uusi
    CMP.W #!V2_RI_UusiAikaisin
    BCC .pelinOma
    JSL GenerateRandomNumber
    AND.W #$0010
    BNE .uusi
  .pelinOma:
    CLC
    RTL
  .uusi:
    LDA.W SamusYPosition                ; Samus on korkealla: pomppu loppuisi heti, eikä sade olisi vaaraksi. Kumpikin odottaa
    CMP.W #$0160
    BMI .pelinOma
    LDA.L V2_Hyokkays                   ; vuorotellen sade ja loikka
    BEQ .sade
    LDA.W #$0000
    STA.L V2_Hyokkays
    STA.L V2_Askeleet
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ +
    LDA.W #!V2_RI_Loikkia
    BRA ++
+   LDA.W #!V2_RI_RaivoLoikkia
++  STA.L V2_RI_Loikkia
    LDA.W #$0000
    STA.L V2_RI_Suunta
    LDA.W Enemy_XPosition
    CMP.W #!RI_SadeX
    BCC +
    LDA.W #$0001
    STA.L V2_RI_Suunta
+   LDA.W #Function_Ridley_Action_Pogo_FlyToPosition
    STA.W Ridley_function
    SEC
    RTL
  .sade:
    LDA.W #$0001
    STA.L V2_Hyokkays
    JSR V2_RI_AloitaSade
    SEC
    RTL

; --- Häntäloikka -------------------------------------------------------------
; Kutsutaan pompun alussa ja aina, kun häntä osuu lattiaan.
V2_RI_Loikka:
    LDA.L V2_RI_Loikkia
    BEQ .paluu
    DEC
    STA.L V2_RI_Loikkia
    BNE +
    STZ.W Ridley_functionTimer          ; viimeinen: pomppu loppuu
    RTL
+   LDA.W #$0100
    STA.W Ridley_functionTimer
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDA.W Ridley_function
    CMP.W #Function_Ridley_Pogo_Descending
    BNE +
    JSR V2_RI_Lattialiekki
+   LDA.W Enemy_XPosition
    CMP.W #!V2_RI_LoikanVasen
    BCC .oikealle
    CMP.W #!V2_RI_LoikanOikea
    BCS .vasemmalle
    LDA.L V2_RI_Suunta
    BNE .vasemmalle
  .oikealle:
    LDA.W #$0000
    STA.L V2_RI_Suunta
    LDA.W #!V2_RI_LoikanNopeus
    BRA +
  .vasemmalle:
    LDA.W #$0001
    STA.L V2_RI_Suunta
    LDA.W #-!V2_RI_LoikanNopeus
+   STA.W Ridley_XVelocity
    LDA.W Ridley_function
    CMP.W #Function_Ridley_Pogo_Descending
    BEQ +
    STZ.W Ridley_YVelocity              ; ensimmäinen alkaa ilmasta: suoraan alas
    RTL
+   LDA.W #-!V2_RI_LoikanNousu
    STA.W Ridley_YVelocity
    LDA.W #!V2_RI_LoikanHidastuvuus
    STA.L Ridley_pogoUpwardsYAcceleration
  .paluu:
    RTL

; --- Tulisade ----------------------------------------------------------------
V2_RI_AloitaSade:
    LDA.W #V2_RI_F_Sade
    STA.W Ridley_function
    LDA.W #$0000
    STA.L V2_Askeleet
    STA.L V2_RI_Ajastin
    STA.L V2_RI_Sarake
    STA.L V2_RI_Loikkia
    LDA.W #!V2_RI_SateenVaroitus
    STA.L V2_RI_Vali
    LDA.L V2_Vaihe
    CMP.W #$0002
    BEQ +
    LDA.W #!V2_RI_Aaltoja
    BRA ++
+   LDA.W #!V2_RI_RaivoAaltoja
++  STA.L V2_RI_Aaltoja
    JSR V2_RI_UusiAukko
    LDA.W #!V2_RI_SateenVaroitus
    JMP V2_RI_Pimenna

; Aukko siirtyy 2-5 saraketta.
V2_RI_UusiAukko:
    JSL GenerateRandomNumber
    AND.W #$0003
    INC
    INC
    CLC
    ADC.L V2_RI_Aukko
    CMP.W #!RI_Sarakkeita-!RI_AukonLeveys+1
    BCC +
    SBC.W #!RI_Sarakkeita-!RI_AukonLeveys+1
+   STA.L V2_RI_Aukko
    RTS

; Joka ruudulla sateen aikana.
V2_RI_Sade:
    LDA.L V2_RI_Ajastin
    INC
    STA.L V2_RI_Ajastin
    LDA.W Enemy_health
    BNE .elossa
  .keskeyta:
    JMP .loppu
  .elossa:
    LDA.L V2_RI_Ajastin                 ; Samus nousi Ridleyn luo: sade keskeytyy ja Ridley hyökkää
    CMP.W #!V2_RI_SateenNousu
    BCC +
    LDA.L V2_RI_Aaltoja
    BEQ +
    LDA.W Enemy_YPosition
    BMI +
    CLC
    ADC.W #$0030
    CMP.W Layer1YPosition
    BCS .keskeyta
+   LDA.L V2_RI_Vali
    DEC
    STA.L V2_RI_Vali
    BNE .paluu
    LDA.L V2_RI_Aaltoja
    BEQ .loppu
    LDA.W #!V2_RI_LiekkiVali
    STA.L V2_RI_Vali
  .etsi:
    LDA.L V2_RI_Sarake
    CMP.W #!RI_Sarakkeita
    BCS .aaltoTaynna
    INC
    STA.L V2_RI_Sarake
    DEC
    SEC
    SBC.L V2_RI_Aukko                   ; aukon vasemmalla puolella tulos on iso
    CMP.W #!RI_AukonLeveys
    BCC .etsi
    LDA.L V2_RI_Sarake
    DEC
    ASL #4
    CLC
    ADC.W #!RI_VasenSarake
    STA.W EnemyProjectile_InitParam1
    LDA.W Layer1YPosition
    CLC
    ADC.W #$0030                        ; HUDin alle
    LDY.W #EnemyProjectile_V2Liekki
    JSR V2_RI_UusiLiekki
  .paluu:
    RTL
  .aaltoTaynna:
    LDA.W #$0000
    STA.L V2_RI_Sarake
    JSR V2_RI_UusiAukko
    LDA.W #!V2_RI_AaltoVali
    STA.L V2_RI_Vali
    LDA.L V2_RI_Aaltoja
    DEC
    STA.L V2_RI_Aaltoja
    BNE .paluu
    LDA.W #!V2_RI_PaluuAika+!V2_RI_PaluuOdotus ; viimeinen aalto: Ridley laskeutuu näkyviin
    STA.L V2_RI_Vali
    RTL
  .loppu:
    LDA.W #Function_Ridley_DecideAction
    STA.W Ridley_function
    RTL

; Loikan jälki jää palamaan.
V2_RI_Lattialiekki:
    LDA.W Enemy_XPosition
    STA.W EnemyProjectile_InitParam1
    LDA.W #!RI_LiekinLattia
    LDY.W #EnemyProjectile_V2Palo
; A = korkeus, Y = ammus, InitParam1 = X. Liekki jää tulematta, jos ammuksia on jo liikaa.
V2_RI_UusiLiekki:
    PHA
    LDX.W #$0022
    STZ.B DP_Temp12
-   LDA.W EnemyProjectile_ID,X
    BEQ +
    INC.B DP_Temp12
+   DEX
    DEX
    BPL -
    LDA.B DP_Temp12
    CMP.W #!V2_RI_AmmuksiaEnintaan
    PLA
    BCS +
    JSL SpawnEnemyProjectileY_ParameterA_RoomGraphics
+   RTS

; --- Laava -------------------------------------------------------------------
V2_RI_LaavaRuutu:
    LDA.L V2_RI_Laava
    DEC
    BEQ .vaihe
    STA.L V2_RI_Laava
    RTS
  .vaihe:
    LDA.L V2_RI_LaavaTila
    BEQ .nousuun
    DEC
    BEQ V2_RI_LaskeLaava
    LDA.W #$0000                        ; alhaalla taas
    STA.L V2_RI_LaavaTila
    LDY.W #!V2_RI_LaavaVali
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE +
    LDY.W #!V2_RI_RaivoLaavaVali
+   TYA
    STA.L V2_RI_Laava
    RTS
  .nousuun:                             ; odottaa, että sade ja loikka ovat ohi
    LDA.W Ridley_function
    CMP.W #V2_RI_F_Sade
    BEQ .paluu
    LDA.L V2_RI_Loikkia
    BNE .paluu
    LDA.L Ridley_holdingSamus
    BNE .paluu
    LDA.W #$0001
    STA.L V2_RI_LaavaTila
    LDA.W #!V2_RI_LaavaVaroitus+!V2_RI_LaavaKesto
    STA.L V2_RI_Laava
    LDA.W #!V2_RI_LaavaYlhaalla
    STA.W FX_TargetYPosition
    LDA.W #-!V2_RI_LaavanNopeus
    STA.W FX_YSubVelocity
    LDA.W #!V2_RI_LaavaVaroitus         ; peli tärisyttää ja jyristää tämän ajan
    STA.W FX_Timer
  .paluu:
    RTS

V2_RI_LaskeLaava:
    LDA.W #$0002
    STA.L V2_RI_LaavaTila
    LDA.W #$0060
    STA.L V2_RI_Laava
    LDA.W #!RI_LaavaAlhaalla
    STA.W FX_TargetYPosition
    LDA.W #!V2_RI_LaavanNopeus
    STA.W FX_YSubVelocity
    LDA.W #$0001
    STA.W FX_Timer
    RTS
warnpc !ROM_V2_RI_85_Loppu+1

; === Ammukset ================================================================
org !ROM_V2_RI_86_Alku

; Sateen liekki: roikkuu katonrajassa ja putoaa sitten.
EnemyProjectile_V2Liekki:
    dw V2_RI_LiekkiAlku, V2_RI_LiekkiRoikkuu, InstList_EnemyProjectile_RidleysFireball_1
    db 6, 6
    dw $D000+!V2_RI_LiekinVahinko, 0, InstList_EnemyProjectile_Afterburn_Final

; Lattialla palava liekki.
EnemyProjectile_V2Palo:
    dw V2_RI_LiekkiAlku, V2_RI_LiekkiPalaa, V2_RI_Palo
    db 6, 6
    dw $D000+!V2_RI_LiekinVahinko, 0, InstList_EnemyProjectile_Afterburn_Final

V2_RI_Palo:
    dw $0004, EnemyProjSpritemaps_RidleysFireball_MBBombExplosion_0
    dw $0004, EnemyProjSpritemaps_RidleysFireball_MBBombExplosion_1
    dw $0004, EnemyProjSpritemaps_RidleysFireball_MBBombExplosion_2
    dw $0004, EnemyProjSpritemaps_RidleysFireball_MBBombExplosion_1
    dw Instruction_EnemyProjectile_GotoY, V2_RI_Palo

V2_RI_LiekkiAlku:
    LDA.W EnemyProjectile_InitParam0
    STA.W EnemyProjectile_YPositions,Y
    LDA.W EnemyProjectile_InitParam1
    STA.W EnemyProjectile_XPositions,Y
    LDA.W #$0A00
    STA.W EnemyProjectile_GraphicsIndices,Y
    LDA.W #!V2_RI_PalonAika
    STA.W EnemyProjectile_Var0,Y
    LDA.W #$0000
    STA.W EnemyProjectile_YVelocity,Y
    RTS

V2_RI_LiekkiRoikkuu:
    INC.W EnemyProjectile_YVelocity,X
    LDA.W EnemyProjectile_YVelocity,X
    CMP.W #!V2_RI_LiekinVaroitus
    BCC +
    LDA.W #$0100
    STA.W EnemyProjectile_YVelocity,X
    LDA.W #V2_RI_LiekkiPutoaa
    STA.W EnemyProjectile_PreInstructions,X
+   RTS

V2_RI_LiekkiPutoaa:
    LDA.W EnemyProjectile_YVelocity,X
    CLC
    ADC.W #!V2_RI_LiekinPainovoima
    CMP.W #!V2_RI_LiekinNopein
    BCC +
    LDA.W #!V2_RI_LiekinNopein
+   STA.W EnemyProjectile_YVelocity,X
    JSR.W Move_EnemyProjectile_Vertically
    BCC .paluu
    LDA.W #!RI_LiekinAani
    JSL QueueSound_Lib2_Max6
    LDA.L V2_Vaihe
    CMP.W #$0002
    BNE V2_RI_LiekkiSammuu
    TXA                                 ; raivossa joka toinen ammuspaikka jää palamaan
    AND.W #$0002
    BEQ V2_RI_LiekkiSammuu
    LDA.W #!RI_LiekinLattia
    STA.W EnemyProjectile_YPositions,X
    LDA.W #V2_RI_Palo
    STA.W EnemyProjectile_InstListPointers,X
    LDA.W #$0001
    STA.W EnemyProjectile_InstructionTimers,X
    LDA.W #V2_RI_LiekkiPalaa
    STA.W EnemyProjectile_PreInstructions,X
  .paluu:
    RTS

V2_RI_LiekkiPalaa:
    LDA.L V2_Vaihe
    CMP.W #$0003                        ; Ridley kuoli
    BEQ V2_RI_LiekkiSammuu
    DEC.W EnemyProjectile_Var0,X
    BEQ V2_RI_LiekkiSammuu
    RTS

V2_RI_LiekkiSammuu:
    LDA.W #InstList_EnemyProjectile_Afterburn_Final
    STA.W EnemyProjectile_InstListPointers,X
    LDA.W #$0001
    STA.W EnemyProjectile_InstructionTimers,X
    RTS
warnpc !ROM_V2_RI_86_Loppu+1
