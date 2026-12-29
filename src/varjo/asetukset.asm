; Varjo-Samuksen säädettävät arvot. Jokaisella on kaksi arvoa: _N = NORMAL ja _H = HARD.
; Ajat ovat ruutuja (60 = sekunti) ja nopeudet 1/256 pikseliä ruudussa. Vahinko on ennen pukua: Gravity Suit jakaa sen neljällä.

!VS_Kunto_N         = 10000     ; Plasma vie 150 ja ladattuna 900, superohjus 300 ja ohjus 100
!VS_Kunto_H         = 16000
!VS_RaivoRaja       = 7000      ; vain HARD: tästä alkaen varjo ei enää palaa peilikuvaksi

!VS_AlkuAika        = 170       ; varjo peilaa pimeässä, ennen kuin taistelu alkaa
!VS_Valo            = 9
!VS_RaivoValo       = 3
!VS_RaivoPimeys     = 120

; Peilikuva. NORMALissa kuva laahaa perässä.
!VS_PeiliViive_N    = 14        ; enintään 31
!VS_PeiliAika_N     = 420       ; näin kauan varjo peilaa hyökkäysten välissä
!VS_PeiliAika_H     = 260
!VS_AmpumaVali_N    = 36        ; varjo vastaa pelaajan laukauksiin enintään näin usein
!VS_AmpumaVali_H    = 26
!VS_OmaLaukaus_N    = 150       ; ja ampuu itse, jos pelaaja ei ammu
!VS_OmaLaukaus_H    = 80

; Väistö, vain NORMAL: varjo hyppää lähestyvän laukauksen yli ja hyökkää laskeuduttuaan. HARDissa hyökkäyksiä on muutenkin enemmän.
!VS_VaistoAika      = 20        ; näin kauan peilikuvaa voi ampua rauhassa
!VS_VaistoMatka     = 120       ; laukaus on näin lähellä
!VS_VaistoVoima     = $0500

!VS_Varoitus_N      = 50        ; välähdys ennen hyökkäystä
!VS_Varoitus_H      = 32
!VS_Varoitus_R      = 22        ; raivossa
!VS_PaluuNopeus     = 5         ; pikseliä ruudussa kohti peilipaikkaa tai seinää
!VS_PaluuKeskella   = 36        ; jos Samus pysyy keskellä näin kauan, varjo hyökkää seinän vierestä
!VS_PaluuEnintaan   = 90        ; enimmäisaika paluulle, ettei jatkuva väistely lukitse paluutilaan

; Juoksu
!VS_Juoksu_N        = $0220
!VS_Juoksu_H        = $0320
!VS_JuoksuAmpuu_N   = 24
!VS_JuoksuAmpuu_H   = 20
!VS_JuoksuKerrat_N  = 2         ; huoneen päästä päähän
!VS_JuoksuKerrat_H  = 3

; Hypyt
!VS_HyppyVoima      = $0580
!VS_Painovoima      = $0028
!VS_HyppySivulle    = $0280     ; enintään
!VS_HyppyKerrat_N   = 3
!VS_HyppyKerrat_H   = 4
!VS_HyppyTauko_N    = 26
!VS_HyppyTauko_H    = 10

; Sarjatuli seisten ja kyykyssä vuorotellen
!VS_SarjaVali_N     = 34
!VS_SarjaVali_H     = 20
!VS_SarjaKerrat_N   = 4
!VS_SarjaKerrat_H   = 7

; Pallo ja pommit
!VS_Pallo_N         = $0180
!VS_Pallo_H         = $0280
!VS_PommiVali_N     = 24
!VS_PommiVali_H     = 13
!VS_PommiSytytys_N  = 60
!VS_PommiSytytys_H  = 42
!VS_RajahdysSade    = 22

; Syöksy, vain raivossa
!VS_SyoksyNopeus    = $0700
!VS_SyoksyKerrat    = 3

; Laukausten nopeus ja vahinko: säde, ohjus, superohjus, pommi
!VS_Nopeus_N        = $0280
!VS_Nopeus_H        = $0400
!VS_Vahinko_Sade    = 100
!VS_Vahinko_Ohjus   = 130
!VS_Vahinko_Super   = 220
!VS_Vahinko_Pommi   = 120
!VS_Vahinko_Kosketus = 140
!VS_HardKerroin     = 8         ; neljäsosina: 8 = kaksinkertainen
