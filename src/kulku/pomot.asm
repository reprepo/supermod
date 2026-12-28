; Pomojen järjestys. Uusi pomo: yksi rivi jokaiseen taulukkoon ja oven otsikko.
; Taulukoiden indeksi on BR_Pomo * 2.

; Kulku: Huone_Aloitus -> 1. pomo -> Huone_Vali_1 -> 2. pomo -> ... -> Huone_Vali_9 -> viimeinen pomo -> Huone_Tulos.

; Esineiden bitit (CollectedItems)
!Varia      = $0001
!SpringBall = $0002
!Morph      = $0004
!Screw      = $0008
!Gravity    = $0020
!HiJump     = $0100
!SpaceJump  = $0200
!Bombs      = $1000
!Speed      = $2000
!Grapple    = $4000
!XRay       = $8000
; Säteiden bitit (CollectedBeams)
!Wave       = $0001
!Ice        = $0002
!Spazer     = $0004
!Plasma     = $0008
!Charge     = $1000

; Kyvyt kertyvät: jokainen rivi on edellinen ja uudet päälle.
!K1  = !Morph|!Bombs
!K3  = !K1|!HiJump
!K4  = !K3|!Varia|!Speed
!K5  = !K4|!Grapple
!K6  = !K5|!Gravity
!K8  = !K6|!SpaceJump|!SpringBall
!K9  = !K8|!Screw
!K10 = !K9|!XRay
!S3  = !Charge|!Spazer
!S4  = !S3|!Ice|!Wave
!S8  = !S4|!Plasma                      ; Plasma tulee Spazerin tilalle: BR_PaivitaKyvyt

; Aseet, jotka saadaan kesken kierroksen: monennelleko pomolle ne tulevat ensi kertaa (BR_Pomo), ja montako niitä on täynnä.
; Alkuperäisessä pelissä superohjukset ovat heti Spore Spawnin jälkeen ja power bombit Red Brinstarissa Kraidin jälkeen.
!BR_SuperohjuksetPomo = 2               ; Kraid
!BR_PowerBombitPomo   = 3               ; Crocomire
!BR_AseitaTaynna      = 50

org !ROM_Kulku_B8_Alku

;      Bomb Torizo, Spore Spawn, Kraid, Crocomire, Phantoon, Botwoon, Draygon, Golden Torizo, Ridley, Mother Brain
BR_PomoHuoneet:
    dw RoomHeader_BombTorizo, RoomHeader_SporeSpawn, RoomHeader_Kraid, RoomHeader_Crocomire, RoomHeader_Phantoon
    dw RoomHeader_Botwoon, RoomHeader_Draygon, RoomHeader_GoldenTorizo, RoomHeader_Ridley, RoomHeader_MotherBrain
BR_PomoHuoneetLoppu:
!BR_Pomoja = (BR_PomoHuoneetLoppu-BR_PomoHuoneet)/2

BR_PomoAlueet:      ; SRAMMirror_Bossin tavu
    dw 0, 1, 1, 2, 3, 4, 4, 2, 2, 5
BR_PomoBitit:       ; voittolippu tavussa
    dw 4, 2, 1, 2, 1, 2, 1, 4, 1, 2
BR_PomoOvet:        ; ovi välihuoneesta pomon huoneeseen
    dw Ovi_BombTorizo, Ovi_SporeSpawn, Ovi_Kraid, Ovi_Crocomire, Ovi_Phantoon
    dw Ovi_Botwoon, Ovi_Draygon, Ovi_GoldenTorizo, Ovi_Ridley, Ovi_MotherBrain
BR_PomoPaikatX:     ; Samuksen paikka huoneessa, 0 = peli laskee sen ovesta
    dw 0, $0040, 0, $0378, 0, 0, 0, 0, 0, $03D0
BR_PomoPaikatY:
    dw 0, $02CB, 0, $009B, 0, 0, 0, 0, 0, $008B
BR_PomoKyvyt:
    dw !K1, !K1, !K3, !K4, !K5, !K6, !K6, !K8, !K9, !K10
BR_PomoSateet:
    dw 0, !Charge, !S3, !S4, !S4, !S4, !S4, !S8, !S8, !S8

BR_KoodiAlku:

org !ROM_Kulku_83_Alku

; Ovien otsikot. $40 = alue vaihtuu, joten kartta tallennetaan ja ladataan.
; Suunta: 0 = oikealle, 4 = oikealle ja ovi sulkeutuu perässä, 5 = vasemmalle ja ovi sulkeutuu.
; Spore Spawnin ja Crocomiren oikea sisäänkäynti on pystysuora. Välihuoneesta tullaan sivulta, joten paikka on taulukossa.
macro BR_Ovi(huone, suunta, ovix, oviy, ruutux, ruutuy, koodi)
    dw <huone>
    db $40, <suunta>, <ovix>, <oviy>, <ruutux>, <ruutuy>
    dw $8000, <koodi>
endmacro

Ovi_Aloitukseen:            ; pelin lataus ottaa huoneen ovesta
    %BR_Ovi(Huone_Aloitus, 4, $01, $06, 0, 0, 0)
Ovi_BombTorizo:
    %BR_Ovi(RoomHeader_BombTorizo, 4, $01, $06, 0, 0, 0)
Ovi_SporeSpawn:
    %BR_Ovi(RoomHeader_SporeSpawn, 0, 0, 0, 0, 2, 0)
Ovi_Kraid:
    %BR_Ovi(RoomHeader_Kraid, 4, $01, $16, 0, 1, 0)
Ovi_Crocomire:
    %BR_Ovi(RoomHeader_Crocomire, 0, 0, 0, 3, 0, 0)
Ovi_Phantoon:
    %BR_Ovi(RoomHeader_Phantoon, 4, $01, $06, 0, 0, 0)
Ovi_Botwoon:
    %BR_Ovi(RoomHeader_Botwoon, 4, $01, $06, 0, 0, 0)
Ovi_Draygon:
    %BR_Ovi(RoomHeader_Draygon, 4, $01, $16, 0, 1, 0)
Ovi_GoldenTorizo:
    %BR_Ovi(RoomHeader_GoldenTorizo, 4, $01, $06, 0, 0, DoorASM_Scroll_0_Blue_1_2_3_Red)
Ovi_Ridley:
    %BR_Ovi(RoomHeader_Ridley, 4, $01, $16, 0, 1, 0)
Ovi_Varjo:                  ; käytävän salainen ovi. BR_OviKohde vie siitä Mother Brainiin, kunnes Varjo-Samuksen huone on valmis
    %BR_Ovi(RoomHeader_MotherBrain, 4, $01, $06, 0, 0, 0)
Ovi_MotherBrain:
    %BR_Ovi(RoomHeader_MotherBrain, 5, $3E, $06, 3, 0, 0)

warnpc !ROM_Kulku_83_Loppu+1
