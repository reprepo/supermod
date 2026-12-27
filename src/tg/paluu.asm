; Harjoittelun listalta takaisin OPTION MODE -ruutuun.
;
; Harjoitus on muuttanut pelin muistia, eikä mitään siitä saa jäädä boss rushiin tai tavalliseen peliin. Siksi peli käynnistyy
; pimeässä uudestaan ja kulkee pelin omilla rutiineilla saman reitin kuin pelaaja: tallennuspaikat, valinta ja OPTION MODE.
; Vain pelaajan asetukset siirretään yli, koska niitä ei ehkä ole vielä tallennettu.

!TG_Paluu1        = $4754
!TG_Paluu2        = $B8AB       ; !TG_Paluu1 käänteisenä

org $828981                                     ; pelin tilojen taulukko, tila 0: käynnistyksen alku
    dw TG_Kaynnistys

org TG_82Loppu
TG_Kaynnistys:
    JSR GameState_0_ResetStart
    JSL TG_PaluuRuutu
    RTS
warnpc !ROM_TG_82_Loppu+1

org TG_VarusteetLoppu

TG_MuistaPaluu:
    LDX.W #10*2
-   LDA.W UpBinding,X
    STA.L TG_PaluuAsetukset,X
    DEX
    DEX
    BPL -
    LDA.W AltText
    STA.L TG_PaluuTekstit
    LDA.W Moonwalk
    STA.L TG_PaluuTekstit+2
    LDA.W IconCancel
    STA.L TG_PaluuPeruutus
    LDA.W #$0000
    STA.L TG_PaluuVaihe
    LDA.W #!TG_Paluu1
    STA.L TG_PaluuTunniste
    LDA.W #!TG_Paluu2
    STA.L TG_PaluuTunniste+2
    RTL

; Joka ruudulla käynnistyksen jälkeen, kunnes OPTION MODE alkaa. Ilman tunnistetta tavallinen käynnistys jatkuu.
TG_PaluuRuutu:
    LDA.L TG_PaluuTunniste
    CMP.W #!TG_Paluu1
    BNE .paluu
    LDA.L TG_PaluuTunniste+2
    CMP.W #!TG_Paluu2
    BNE .paluu
    STZ.W GameState
    LDA.L TG_PaluuVaihe
    BNE .jatkuu
    INC
    STA.L TG_PaluuVaihe
    STA.W DisableSounds                         ; valikon äänet eivät kuulu
    LDA.W #$FF03                                ; sama musiikki ja raita kuin alkuruudusta tultaessa
    JSL QueueMusicDataOrTrack_8FrameDelay
    LDA.W #$0006
    JSL QueueMusicDataOrTrack_8FrameDelay
    STZ.W PauseMenu_MenuIndex
    JSR .pimeaksi
    RTL
  .pimeaksi:                                    ; kuva kirkastuu vasta OPTION MODE -ruudussa
    SEP #$20
    LDA.B #$80
    STA.B DP_Brightness
    REP #$20
    RTS
  .paluu:
    RTL
  .jatkuu:
    LDA.W PauseMenu_MenuIndex
    CMP.W #$0003                                ; tallennuspaikat näkyisivät nyt: valitaan heti viimeksi valittu
    BNE +
    INC.W PauseMenu_MenuIndex
    LDA.W #$0080
    STA.B DP_Controller1New
+   CMP.W #$001F
    BNE +
    INC.W PauseMenu_MenuIndex
+   JSR .pimeaksi
    JSL FileSelectMenu
    JSR .pimeaksi
    LDA.W GameState
    BEQ .paluu
    LDX.W #10*2
-   LDA.L TG_PaluuAsetukset,X
    STA.W UpBinding,X
    DEX
    DEX
    BPL -
    LDA.L TG_PaluuTekstit
    STA.W AltText
    LDA.L TG_PaluuTekstit+2
    STA.W Moonwalk
    LDA.L TG_PaluuPeruutus
    STA.W IconCancel
    LDA.W #$0000
    STA.L TG_PaluuTunniste
    STA.L TG_PaluuTunniste+2
    STZ.W DisableSounds
    RTL

TG_PaluunLoppu:
