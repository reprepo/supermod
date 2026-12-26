; Pomojen järjestys. Uusi pomo: yksi rivi jokaiseen taulukkoon ja oven otsikko.
; Taulukoiden indeksi on BR_Pomo * 2.

; Väliaikainen halli vaiheisiin 2-3: Maridian länsitunneli (yksi ruutu, ei vihollisia). Kierros myös alkaa siitä.
!BR_Halli        = RoomHeader_WestTunnel
!BR_HalliSamusX  = $0028    ; paikka vasemman oven sisäpuolella
!BR_HalliSamusY  = $008B

; Esineiden bitit (CollectedItems)
!Varia     = $0001
!Morph     = $0004
!HiJump    = $0100
!Bombs     = $1000
!Speed     = $2000
!Grapple   = $4000
; Säteiden bitit (CollectedBeams)
!Wave      = $0001
!Ice       = $0002
!Spazer    = $0004
!Charge    = $1000

; Kyvyt kertyvät: jokainen rivi on edellinen ja uudet päälle.
!Kyvyt_Kraid    = !Morph|!Bombs|!HiJump
!Sateet_Kraid   = !Charge|!Spazer
!Kyvyt_Phantoon = !Kyvyt_Kraid|!Varia|!Speed|!Grapple
!Sateet_Phantoon = !Sateet_Kraid|!Ice|!Wave

org !ROM_Kulku_B8_Alku

BR_PomoHuoneet:
    dw RoomHeader_Kraid, RoomHeader_Phantoon
BR_PomoHuoneetLoppu:
!BR_Pomoja = (BR_PomoHuoneetLoppu-BR_PomoHuoneet)/2

BR_PomoAlueet:      ; SRAMMirror_Bossin tavu
    dw $0001, $0003
BR_PomoBitit:       ; voittolippu tavussa
    dw $0001, $0001
BR_PomoOvet:        ; ovi hallista pomon huoneeseen
    dw Ovi_Kraid, Ovi_Phantoon
BR_PomoKyvyt:
    dw !Kyvyt_Kraid, !Kyvyt_Phantoon
BR_PomoSateet:
    dw !Sateet_Kraid, !Sateet_Phantoon

BR_KoodiAlku:

org !ROM_Kulku_83_Alku

; Ovien otsikot. $40 = alue vaihtuu, joten kartta tallennetaan ja ladataan.
; Suunta 4 = oikealle ja ovi sulkeutuu perässä.
macro BR_Ovi(huone, suunta, ovix, oviy, ruutux, ruutuy)
    dw <huone>
    db $40, <suunta>, <ovix>, <oviy>, <ruutux>, <ruutuy>
    dw $8000, $0000
endmacro

Ovi_Halliin:
    %BR_Ovi(!BR_Halli, 4, $01, $06, 0, 0)
Ovi_Kraid:
    %BR_Ovi(RoomHeader_Kraid, 4, $01, $16, 0, 1)
Ovi_Phantoon:
    %BR_Ovi(RoomHeader_Phantoon, 4, $01, $06, 0, 0)

warnpc !ROM_Kulku_83_Loppu+1
