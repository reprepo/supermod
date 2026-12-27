; Gravity jump: hyppy alkaa Gravity-puvun nopeudella, ja puku otetaan tauolla pois, jolloin nousu jatkuu veden painovoimalla.
;
; Peli antaa hypyn alkunopeuden puvun mukaan ($90:98BC) mutta laskee painovoiman joka ruudulla varusteista ($90:9C5B): puvun kanssa
; $1C00 ja ilman pukua vedessä $0800. Peli kulkee vielä kuvan himmetessä Startin painamisesta, ja jokainen ruutu ennen taukoa syö
; nousua. Siksi hyppyä painetaan vasta Startin jälkeen, mahdollisimman lähellä pimeää. Hyppynapin on oltava pohjassa, kun kuva
; palaa: muuten nousu loppuu heti.

!GJ_Himmennys = 31              ; ruutuja Startista tauolle
!GJ_Myohaan = 15

GJ_EdTila   = !TG_TekniikanMuisti+0     ; GameState edellisellä ruudulla
GJ_Start    = !TG_TekniikanMuisti+2     ; TG_Ruudut, jolla kuva alkoi himmetä
GJ_Hyppy    = !TG_TekniikanMuisti+4     ; TG_Ruudut, jolla hyppyä viimeksi painettiin maassa
GJ_Pois     = !TG_TekniikanMuisti+6     ; 1 = puku oli pois edellisellä ruudulla
GJ_EdSuunta = !TG_TekniikanMuisti+10    ; SamusYDirection edellisellä ruudulla, 0 = maassa
GJ_Odottaa  = !TG_TekniikanMuisti+8     ; ruutuja tauon lopusta + 1, kun hyppy jäi tekemättä. 0 = ei odoteta

TG_gravityjump:
    %TG_Tekniikka(!Gravity, 0, 0, 0, 0, GJ_Ruutu, GJ_Yritys)
    dw .o1, .o2, .o3, .o4, .o5
  .o1: db "PAUSE, THEN HOLD ",!N_Hyppy," AS IT",!N_Rivi,"FADES. TAKE GRAVITY OFF",!N_Rivi,"HOLD ",!N_Hyppy," AS IT RETURNS",0
  .o2: db "PAUSE, THEN HOLD ",!N_Hyppy," AS IT",!N_Rivi,"FADES. TAKE GRAVITY OFF",!N_Rivi,"HOLD ",!N_Hyppy," AS IT RETURNS",0
  .o3: db "THE LATER YOU JUMP IN THE",!N_Rivi,"FADE THE HIGHER YOU GO",0
  .o4: db "JUMP LATE IN THE FADE",!N_Rivi,"MIND THE SPIKES",0
  .o5: db "WALL JUMP UP, THEN",!N_Rivi,"GRAVITY JUMP OVER THE LAVA",0
GJ_Paalla:  db "TAKE THE GRAVITY SUIT OFF",0
GJ_Irti:    db "HOLD JUMP AS IT RETURNS",0
; Viimeiset ruudut ennen taukoa, joilla aloitettu hyppy yltää tason kielekkeelle (9, 10, 13, 18 ja 20 laattaa).
GJ_Leveydet: dw 30, 28, 20, 10, 7

; Lähtöviiva antoi varusteet uudestaan. Jos puku on otettu pois kesken hypyn, se jää pois.
GJ_Yritys:
    LDA.L GJ_Pois
    BEQ +
    LDA.W EquippedItems
    AND.W #~!Gravity
    STA.W EquippedItems
+   RTL

GJ_Ruutu:
    JSR .tunnista
    LDX.W #$0000
    LDA.W EquippedItems
    BIT.W #!Gravity
    BNE +
    INX
+   TXA
    STA.L GJ_Pois
    LDA.W SamusYDirection
    STA.L GJ_EdSuunta
    RTL

  .tunnista:
    LDA.L GJ_EdTila
    TAY
    LDA.W GameState
    STA.L GJ_EdTila
    CMP.W #$0012
    BNE +
    CPY.W #$0012
    BNE .palasi
+   CMP.W #$000C
    BNE +
    CPY.W #$000C
    BEQ +
    LDA.L TG_Ruudut                             ; Startia painettiin
    STA.L GJ_Start
+   LDA.L GJ_EdSuunta                           ; painalluksen ruudulla Samus on jo ilmassa
    BNE .ilmassa
    LDA.B DP_Controller1New
    AND.W JumpBinding
    BEQ +
    LDA.L TG_Ruudut
    STA.L GJ_Hyppy
    LDA.L GJ_Odottaa
    BEQ .paluu                                  ; 1 = tauon jälkeinen ensimmäinen ruutu: hyppäsi vasta silloin
    STA.B DP_Temp12
    JSR .leveys
    TXA
    CLC
    ADC.B DP_Temp12
    JSL TG_Ohi
    BRA .ilmassa
+   LDA.L GJ_Odottaa
    BEQ +
    INC
    STA.L GJ_Odottaa
    CMP.W #!GJ_Myohaan
    BCC .paluu
+   LDA.W GameState
    CMP.W #$0008
    BNE .ilmassa
    LDA.L GJ_Pois                               ; seisoo taas: puku takaisin seuraavaa yritystä varten
    BEQ .ilmassa
    LDA.W CollectedItems
    AND.W #!Gravity
    BEQ .ilmassa
    ORA.W EquippedItems
    STA.W EquippedItems
    JSL LoadSamusSuitPalette
  .ilmassa:
    LDA.W #$0000
    STA.L GJ_Odottaa
  .paluu:
    RTS

; Kuva palasi tauolta juuri nyt.
  .palasi:
    LDA.W #$0000
    STA.L GJ_Odottaa
    LDA.W EquippedItems
    BIT.W #!Gravity
    BEQ .pukuPois
    LDA.W SamusYDirection
    BEQ .paluu                                  ; tavallinen tauko
    LDA.W #GJ_Paalla
    BRA .virhe
  .pukuPois:
    LDA.W SamusYDirection
    BNE +
    INC
    STA.L GJ_Odottaa                            ; seisoo yhä: hyppy ei ehtinyt ennen taukoa
    RTS
+   LDA.B DP_Controller1Input
    AND.W JumpBinding
    BNE +
    LDA.W #GJ_Irti
  .virhe:
    JSL TG_VirheTeksti
    RTS
+   JSR .leveys                                 ; X = leveys. Kohta = hypyn ruutu Startista - (himmennys - leveys)
    STX.B DP_Temp12
    LDA.L GJ_Hyppy
    SEC
    SBC.L GJ_Start
    SEC
    SBC.W #!GJ_Himmennys
    CLC
    ADC.B DP_Temp12
    BPL +
    JSL TG_Ohi
    RTS
+   CMP.B DP_Temp12
    BCC +
    LDA.B DP_Temp12
    DEC
+   JSL TG_Onnistui
    RTS

  .leveys:                                      ; X = tason ikkuna
    JSL TG_TasoX
    LDA.W GJ_Leveydet,X
    TAX
    RTS
