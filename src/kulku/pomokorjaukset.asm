; Yksittäisten pomojen muutokset boss rushissa.

org $AAC917                 ; Golden Torizo: LDA.B DP_Controller1Input : CMP.W #$C0C0 (A+B+X+Y antaa varusteet)
    JSL BR_GTHuijaus
    NOP

org $A9B282                 ; Mother Brain, pako alkaa: LDA.W #$0007 : JSL QueueMusicDataOrTrack_8FrameDelay
    JML BR_MBEiPakoa

org $A9B302                 ; Mother Brain, ovi räjähtää: LDA.W #$000F : JSL Run_Samus_Command
    JML BR_MBOviAukeaa

org $A9B33C                 ; Mother Brain, järistys jatkuu: LDA.W EarthquakeTimer : BNE : DEC : STA
    JSL BR_MBJaristys
    RTS

org $A2B98B                 ; Rinka tuhoutuu Mother Brainin huoneessa: LDY.W #EnemyProjectile_MiscDust : LDA.W #$0003
    JSL BR_RinkaPudotus
    NOP #2

org Random_Drop_Routine+$08 ; pudotuksen arvonta: LDA.L EnemyProjectileData_KilledEnemyIndex,X : AND.W #$7FFF : STA.W Temp_neverRead0E2A
    JSL BR_OnkoPomoKuollut  ; ohitettua arvoa peli ei lue mistään
    BCC +
    JMP.W Random_Drop_Routine_returnNothing
    NOP
+

org $82DB7B                 ; energia loppui, automaattiset varatankit: LDA.W ReserveEnergy
    JSR BR_VaratankitTauolla

org !ROM_Kulku_82_Alku
; Jos varatankit laukeavat, kun kuva himmenee taukoon tai kirkastuu siitä, alkuperäinen peli jättää kuvan himmeäksi tai mustaksi
; tai jumittuu. Boss rushissa tankeista siirtyy silloin yksi energia, ja ne laukeavat vasta tauon jälkeen seuraavasta osumasta.
; Palauttaa A = varatankkien energia.
BR_VaratankitTauolla:
    LDA.L BR_Tila
    BEQ .laukaise
    LDA.W GameState
    CMP.W #$000C
    BEQ .siirra
    CMP.W #$0012
    BNE .laukaise
  .siirra:
    LDA.W ReserveEnergy
    BEQ .laukaise
    DEC.W ReserveEnergy
    LDA.W #$0001
    STA.W Energy
    PLA                     ; paluuosoite
    JMP.W $DBB2             ; .tickGameTime
  .laukaise:
    LDA.W ReserveEnergy
    RTS

; Doorskip-harjoituksen testiovi: jos GameState 9 ei kumoutunut tauon kirkastumisessa (GameState 12), siirtymä keskeytetään
; ja tekniikan rutiini antaa ajoituspalautteen (TGP_Kiinni = 1).
TG_DoorskipSiirtyma:
    LDA.W #$0008
    STA.W GameState
    LDA.W #$0001
    STA.L TGP_Kiinni
    CLC
    RTS
warnpc !ROM_Kulku_82_Loppu+1

org RoomState_Crocomire_0+$18   ; Crocomiren huoneen alustus: dw RTS_8F91F6
    dw BR_CrocomirenAskelmat

org !ROM_Kulku_8F_Alku
; Crocomiren happoaltaista pääsee alkuperäisessä huoneessa pois vain Hi-Jumpilla tai seinähypyllä. Boss rushissa Hi-Jump voi
; puuttua, joten altaisiin lisätään huoneen omista kivilaatoista askelmat: mikään nousu ei ole yli kolmea laattaa. Rivin 12
; kielekkeet ovat aaltoilevan hapon pinnan tasalla. DB = $8F.
BR_CrocomirenAskelmat:
    LDA.L BR_Tila
    BEQ .paluu
    LDY.W #.loppu-.laatat-4
  .laatta:
    LDX.W .laatat,Y
    LDA.W .laatat+2,Y
    STA.L LevelData,X
    DEY
    DEY
    DEY
    DEY
    BPL .laatta
  .paluu:
    RTS

macro BR_Laatta(x, y, laatta)
    dw 2*((<y>*128)+<x>), <laatta>
endmacro

  .laatat:
    %BR_Laatta(4, 12, $8102)        ; länsialtaan rako 1: kieleke oven puolella
    %BR_Laatta(11, 12, $8122)       ; rako 2: kieleke pylväässä
    %BR_Laatta(13, 14, $8101)       ; raot 3 ja 4 ovat kapeita, joten niissä nousee pohja
    %BR_Laatta(14, 14, $8100)
    %BR_Laatta(15, 14, $8101)
    %BR_Laatta(16, 14, $8100)
    %BR_Laatta(17, 14, $8101)
    %BR_Laatta(95, 12, $8121)       ; itäallas: kieleke sillan pään alla
    %BR_Laatta(96, 12, $8120)
    %BR_Laatta(97, 12, $8102)
  .loppu:
warnpc !ROM_Kulku_8F_Loppu+1

; Kuollut Draygon laskeutuu huoneen keskelle. Alkuperäinen peli laskee suunnan väärin, jos paikka on negatiivinen eli Draygon
; kuolee vasemman reunan ulkopuolella: se ajelehtii loputtomasti poispäin, eikä voittoa kirjata.
org Function_DraygonBody_DeathSequence_DriftToDeathSpot_noFoam      ; LDA.W Enemy_XPosition : LSR : LSR
    JSR.W BR_DraygoninX
    NOP #2
org Function_DraygonBody_DeathSequence_DriftToDeathSpot_noFoam+$11  ; LDA.W Enemy_YPosition : LSR : LSR
    JSR.W BR_DraygoninY
    NOP #2

org !ROM_Kulku_A5_Alku
; Palauttavat A = koordinaatti / 4. Boss rushissa reunan ulkopuoli lasketaan reunaksi.
BR_DraygoninX:
    LDA.W Enemy_XPosition
    BRA +
BR_DraygoninY:
    LDA.W Enemy_YPosition
+   BPL .jaa
    PHA
    LDA.L BR_Tila
    ORA.L BR_Vaikea
    CMP.W #$0001                ; C = boss rush tai HARD
    PLA
    BCC .jaa
    LDA.W #$0000
  .jaa:
    LSR
    LSR
    RTS
warnpc !ROM_Kulku_A5_Loppu+1

org $A9C592                 ; Mother Brainin sateenkaarisäde, energia loppuu: CLC : LDA.W #$0000
    JSL BR_SateenLoppu

org BR_OvetLoppu

; Z = huijausnäppäimet ovat pohjassa. Boss rushissa (1) aina ei: varusteet tulevat vain kierroksesta.
; Tavallisessa pelissä (0) ja Training Groundsissa (2) alkuperäinen GT Code toimii.
BR_GTHuijaus:
    LDA.L BR_Tila
    CMP.W #$0001
    BEQ .paluu
    LDA.B DP_Controller1Input
    CMP.W #$C0C0
  .paluu:
    RTL

; Kuoleman jälkeen alkaisi itsetuho: hälytys, tekstit ja kello. Boss rushissa siirrytään suoraan oven räjähdykseen.
BR_MBEiPakoa:
    LDA.L BR_Tila
    BNE .bossRush
    LDA.W #$0007
    JSL QueueMusicDataOrTrack_8FrameDelay
    JML $A9B289
  .bossRush:
    LDA.W #$0000
    STA.L MotherBrainBody_enableUnpauseHookFlag
    LDA.W #Function_MBBody_Phase3_DeathSequence_DoorExploding_StartTimer
    STA.W MotherBrainBody_function
    LDA.W #$0020
    STA.W MotherBrainBody_functionTimer
    JML $A9B2D0             ; RTS

; Voittolippu ja avautuva ovi, mutta ei pakokelloa eikä pakotapahtumaa.
BR_MBOviAukeaa:
    LDA.L BR_Tila
    BNE .bossRush
    LDA.W #$000F
    JSL Run_Samus_Command
    JML $A9B309
  .bossRush:
    LDA.W #$0002
    JSL SetBossBitsInAForCurrentArea
    JML $A9B31A

BR_MBJaristys:
    LDA.L BR_Tila
    BNE .paluu
    LDA.W EarthquakeTimer
    BNE .paluu
    DEC
    STA.W EarthquakeTimer
  .paluu:
    RTL

; Zebetiitit ja Mother Brainin lasi hajoavat vain ohjuksilla, eikä huoneessa ole muuta ohjusten lähdettä. Ilman tätä kierros
; jäisi jumiin, jos ohjukset ovat loppu. Rinkat pudottavat niitä vain ensimmäisessä vaiheessa ja vain, kun ohjuksia on vähän.
; X = Rinka, $12/$14 = paikka.
!BR_OhjuksiaVahan = 20
BR_RinkaPudotus:
    LDA.L BR_Tila
    ORA.L BR_Vaikea                         ; myös tavallisen pelin HARD-pomoilla
    BEQ .poly
    LDA.L MotherBrainBody_form
    BNE .poly
    LDA.W Missiles
    CMP.W #!BR_OhjuksiaVahan
    BCS .poly
    PHX
    PEI.B (DP_Temp12)
    PEI.B (DP_Temp14)
    LDA.W #EnemyHeaders_PirateGreyWall      ; pudottaa enimmäkseen ohjuksia, joskus energiaa
    JSL Spawn_Enemy_Drops
    PLA
    STA.B DP_Temp14
    PLA
    STA.B DP_Temp12
    PLX
  .poly:
    LDY.W #EnemyProjectile_MiscDust
    LDA.W #$0003
    RTL

; Säde vie noin 300 energiaa, eikä sitä voi väistää. Energia ei täyty kierroksen aikana, joten säde jättää boss rushissa yhden
; energian. Automaattiset varatankit saavat silti laueta kuten alkuperäisessä. Palauttaa A = energia säteen jälkeen, C = 0.
BR_SateenLoppu:
    LDA.L BR_Tila
    ORA.L BR_Vaikea         ; myös tavallisen pelin HARD-pomoilla
    BEQ .nolla
    LDA.W ReserveTankMode
    BIT.W #$0001
    BEQ .yksi
    LDA.W ReserveEnergy
    BNE .nolla
  .yksi:
    LDA.W #$0001
    CLC
    RTL
  .nolla:
    LDA.W #$0000
    CLC
    RTL

; Kuollut pomo ei pudota mitään, eivät myöskään sen jälkeen hajoavat ammukset ja apurit. Taistelun aikana kaikki putoaa kuten
; alkuperäisessä. Pomo on kuollut viimeisestä osumasta alkaen, vaikka voitto kirjataan vasta kuolinkohtauksen jälkeen.
; Palauttaa C = 1, kun mitään ei saa pudota. X säilyy.
!BR_MBKolmasVaihe = 4
BR_OnkoPomoKuollut:
    LDA.L BR_Tila
    BEQ .elossa
    PHX
    JSL BR_OnkoPomoKesken
    PLX
    BCC .kuollut            ; voitto on jo kirjattu
    LDA.W RoomPointer
    CMP.W #RoomHeader_Crocomire
    BEQ .crocomire
    CMP.W #RoomHeader_MotherBrain
    BEQ .motherBrain
    CMP.W #RoomHeader_GoldenTorizo
    BNE +
    LDA.L BR_Vaikea         ; vaikeutettuna toinen Torizo voi olla vielä elossa (src/v2/golden_torizo.asm)
    BNE .vaihe
+   LDA.W Enemy_health
    BEQ .kuollut
  .elossa:
    CLC
    RTL
  .crocomire:               ; sillä ei ole kuntoa. Vaikeutettuna taistelu jatkuu sulamisen jälkeen (src/v2/crocomire.asm)
    LDA.L BR_Vaikea
    BEQ +
  .vaihe:
    LDA.L V2_Vaihe
    CMP.W #$0003
    BEQ .kuollut
    BRA .elossa
+
    LDA.W Crocomire_deathSequenceIndex
    BEQ .elossa
  .kuollut:
    SEC
    RTL
  .motherBrain:             ; pään kunto käy nollassa myös vaiheiden välissä
    LDA.L MotherBrainBody_form
    CMP.W #!BR_MBKolmasVaihe
    BNE .elossa
    LDA.W Enemy_health+$40
    BEQ .kuollut
    BRA .elossa

BR_PomokorjauksetLoppu:
warnpc !ROM_Kulku_B8_Loppu+1
