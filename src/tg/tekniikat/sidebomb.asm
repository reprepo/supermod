; Horizontal bomb jump: kolme pommia, joista kaksi jälkimmäistä työntää palloa ilmassa, joten se lentää kaksi kertaa vinoa pommihyppyä
; pidemmälle.
;
; Mitattu pelissä: yksi vino työntö kantaa 100 pikseliä ja kolme 194-209, kun lasketaan lähtökorkeudelle. Jos kolmas työntö jää
; tulematta, matka on alle 125. Rytmi on sama kuin jatkuvassa vinossa bomb jumpissa, joten pommit, palkki, neuvot ja portti
; tulevat sen rutiinista (cwbj.asm). Kolmannen pommin ikkuna on kuitenkin kapeampi: pallo ohittaa sen 4-5 pikseliä ruudussa, ja työntö
; osuu vain 1-8 pikselin päähän. Täällä maalitasanne on lähdön tasolla, joten vain lähtötasanteelta alkanut ketju kelpaa: raon yli
; voi myös hypätä juosten.

!HBJ_Lattia = 11*16                       ; tasanteiden lattia
!HBJ_Nousu  = -48                         ; cwbj vaatii tasanteen 32 pikseliä lähtöä ylemmäs, ja pallo on 14 pikseliä seisovaa alempana
!HBJ_Kuopasta = 99                        ; niin monta työntöä, ettei portti aukea

HBJ_Kuopassa = !TG_TekniikanMuisti+32     ; 1 = Samus kävi kuopan pohjalla tai maalitasanteella eikä ole vielä palannut lähtötasanteelle

TG_sidebomb:
    %TG_Tekniikka(!Morph|!Bombs, 0, 0, 0, 0, HBJ_Ruutu, HBJ_Yritys)
    dw .o1, .o1, .o3, .o4, .o5
  .o1: db "BOMB RIGHT AFTER 1ST PUSH",!N_Rivi,"HOLD ",!N_Vasen," THEN BOMB AT PEAK",!N_Rivi,"2ND PUSH: ",!N_Oikea," TO THE END",0
  .o3: db "THREE PUSHES CARRY YOU",!N_Rivi,"TWICE AS FAR AS ONE",!N_Rivi,"START NEAR THE EDGE",0
  .o4: db "BOMB CLOSE TO THE EDGE",!N_Rivi,"THE LAVA IS DEADLY",0
  .o5: db "A WIDER GAP",!N_Rivi,"BOMB AT THE VERY EDGE",0

; Maalitasanteen vasen reuna ja työnnöt ilmassa, jotka avaavat portin
HBJ_Mitat:
    dw 20*16, 0
    dw 20*16, 2
    dw 21*16, 2
    dw 21*16, 2
    dw 22*16, 2

HBJ_Yritys:
    %TG_Kutsu(CB_Yritys)
    LDA.W #$0000
    STA.L HBJ_Kuopassa
    RTL

HBJ_Ruutu:
    JSL TG_TasoX
    TXA
    ASL
    TAX
    LDY.W #$0000
    LDA.W SamusXPosition
    CMP.W HBJ_Mitat,X
    BCC +
    LDY.W #!HBJ_Nousu
+   TYA
    STA.L CB_Pohja
    LDA.W #$0001
    STA.L CB_Vaaka
    LDA.W SamusYDirection
    BNE .vaaditaan
    LDA.W SamusYPosition
    CMP.W #!HBJ_Lattia
    LDA.W #$0001
    BCS .kuopassa                               ; seisova Samuskin on pohjalla lattian rajan alapuolella
    LDA.W SamusXPosition
    CMP.W HBJ_Mitat,X
    BCS .vaaditaan
    LDA.W #$0000
  .kuopassa:
    STA.L HBJ_Kuopassa
  .vaaditaan:
    LDA.L HBJ_Kuopassa
    BEQ +
    LDA.W #!HBJ_Kuopasta
    BRA .talteen
+   LDA.W HBJ_Mitat+2,X
  .talteen:
    STA.L CB_Vaadittu
    %TG_Kutsu(CB_Ruutu)
    LDA.W SamusYDirection                       ; vasta laskeutumisen jälkeen: juuri päättynyt ketju on jo arvioitu
    BNE +
    LDA.L CB_Pohja                              ; nollasta poikkeava vain maalitasanteen puolella
    BEQ +
    LDA.W #$0001
    STA.L HBJ_Kuopassa
+   RTL
