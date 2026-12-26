; Vaikeutettujen pomojen säädettävät arvot. Kaikki tasapainotus tehdään tässä tiedostossa.
; Nopeudet ovat 1/256 pikseliä ruudussa, ajat ruutuja (60 = sekunti). Valo: 16 = tavallinen, 0 = musta.

; Vahinko on pomon tekemän vahingon kerroin neljäsosina: 4 = sama kuin tavallisessa boss rushissa, 24 = kuusinkertainen.
; Se koskee osumaa, ammuksia ja räjähdyksiä. Samuksella on koko kierrokseen 1499 energiaa.
; Jokainen pomo muokkaa vain omaa lohkoaan.

; --- Bomb Torizo ---
; Käyttäjän hyväksymä vaikeus: älä muuta.
!V2_BT_Vahinko      = 24        ; osuma ja pallo vievät tavallisena 8 ja ääniaalto 10
; Tavallisena: kunto 800, vatsa hajoaa alle 350:ssä ja pää alle 100:ssa. Ohjus vie 100.
!V2_BT_Kunto        = 2400
!V2_BT_RaivoRaja    = 1000      ; vatsa hajoaa ja raivovaihe alkaa
!V2_BT_PaaRaja      = 300       ; pää hajoaa: enää hyppyjä ja ryntäyksiä
!V2_BT_NopeusMaski  = $0001     ; liikkeet: $0001 = 1,5-kertaiset, $0003 = 1,25-kertaiset, $FFFF = lähes alkuperäiset
!V2_BT_AskeliaValissa = 2       ; askelia hyökkäysten välissä
!V2_BT_Valo         = 10        ; huoneen valo taistelussa
!V2_BT_RaivoValo    = 5         ; huoneen valo raivovaiheessa

!V2_BT_Miinoja      = 4         ; enintään lattialla. Ammuspaikkoja on yhteensä 18
!V2_BT_MiinaAika    = 420       ; miina räjähtää itsestään tämän jälkeen
!V2_BT_MiinaVilkku  = 60        ; ja vilkkuu sitä ennen näin kauan

!V2_BT_AaltoAlku    = $0100     ; paineaallon nopeus alussa
!V2_BT_AaltoKiihtyvyys = $000A
!V2_BT_AaltoNopein  = $02C0

!V2_BT_HypynNousu   = $0400     ; hyppy eteenpäin
!V2_BT_HypynPainovoima = $0028
!V2_BT_HypynNopein  = $0380     ; vaakanopeuden yläraja

!V2_BT_KaariPareja  = 2         ; ääniaaltopareja yhdessä hyökkäyksessä, tavallisena 4

!V2_BT_RyntaysVaroitus = 60     ; huone on pimeä ja pomo kyyryssä ennen ryntäystä. NopeusMaski lyhentää tätä: 60 -> 40 ruutua
!V2_BT_RyntaysNopeus = $0300
!V2_BT_LoikanEtaisyys = $0048   ; ryntäys päättyy loikkaan Samuksen yli, kun matkaa on näin vähän
!V2_BT_LoikanNousu  = $0480
!V2_BT_SeinaTauko   = 50        ; seinään törmännyt pomo seisoo paikallaan

!V2_BT_LohkojaKerralla = 4      ; lattian lohkoja (13) murenee enintään näin monta yhtä aikaa
!V2_BT_LohkojaRaivossa = 6
!V2_BT_LohkonVaroitus = 6       ; lohko tärisee ennen piikkejä 12 ruutua x tämä
!V2_BT_PiikkienAika = 150
!V2_BT_RaivonHiljaisuus = 170   ; musiikki vaikenee ja huone on musta raivovaiheen alussa

; --- Spore Spawn ---
!V2_SS_Vahinko      = 24        ; osuma vie tavallisena 12 ja itiö 4
; Tavallisena: kunto 960. Ohjus vie 100 ja ladattu laukaus 60, ja osuma tehoaa vain kuoren ollessa auki.
!V2_SS_Kunto        = 1800
!V2_SS_RaivoRaja    = 700
!V2_SS_Valo         = 9         ; huoneen valo taistelussa. Lattian piikit eivät himmene
!V2_SS_RaivoValo    = 4
!V2_SS_PimeysAlku   = 30        ; ruutuja huoneeseen tulosta, kunnes huone sammuu laskeutumisen ajaksi

!V2_SS_Nopeus       = 2         ; heilahduksen nopeus. Tavallisena 1, ja 2 vasta kunnon laskettua alle 400
!V2_SS_RaivoNopeus  = 3
!V2_SS_Kiire        = 2         ; kuori kiinni: käskyn ajastin kuluu näin paljon ylimääräistä ruudussa
!V2_SS_SuuntaVali   = 70        ; suunta vaihtuu aikaisintaan näin monen ruudun päästä
!V2_SS_SuuntaArpa   = $007F     ; ja sen lisäksi arvottu määrä: 0-127
!V2_SS_Tauko        = 20        ; pomo tärisee paikallaan ennen suunnanvaihtoa

!V2_SS_PiikkiNopeus = $01C0     ; viuhkan piikki
!V2_SS_PiikkiVahinko = 8        ; ennen kerrointa
!V2_SS_ToinenViuhka = 45        ; raivossa toinen viuhka näin monta ruutua ensimmäisen jälkeen

!V2_SS_ItioKiihtyvyys = $0009   ; raivossa itiöt hakeutuvat Samukseen
!V2_SS_ItioNopein   = $0140
!V2_SS_ItioAika     = 360

!V2_SS_LattianVaroitus = 6      ; lattiasta työntyvät nuput näkyvät 12 ruutua x tämä ennen piikkejä
!V2_SS_LattiaPiikit = 160
!V2_SS_RaivonHiljaisuus = 150

; --- Kraid ---
!V2_KR_Vahinko      = 4

; --- Crocomire ---
!V2_CR_Vahinko      = 4

; --- Phantoon ---
!V2_PH_Vahinko      = 7         ; osuma ja liekki vievät tavallisena 40, Varialla 20
; Tavallisena: kunto 2500. Ohjus vie 100, ja 300 vahinkoa päättää kierroksen kuten alkuperäisessä.
!V2_PH_Kunto        = 3400
!V2_PH_RaivoRaja    = 1400
!V2_PH_Valo         = 10        ; huoneen valo taistelussa. Pomo ei himmene
!V2_PH_RaivoValo    = 5
!V2_PH_PimeysAlku   = 30        ; ruutuja huoneeseen tulosta, kunnes huone sammuu esittelyn ajaksi

!V2_PH_LiikeMaski   = $0001     ; ylimääräinen liikeaskel: $0001 = joka toinen ruutu, $0003 = joka neljäs
!V2_PH_SyoksyMaski  = $0003
!V2_PH_SyoksyAika   = 270       ; syöksyn enimmäiskesto, tavallisena 360

!V2_PH_PiiloAika    = 130       ; ruutuja pimeässä, kun liekkikehä kiristyy
!V2_PH_RengasSade   = $60       ; kehän säde alussa
!V2_PH_RengasPienin = $0C
!V2_PH_RengasOdotus = 40        ; kehä vilkkuu vaarattomana ennen kiristymistä
!V2_PH_RengasNopeus = $0140     ; säde pienenee, 1/256 pikseliä ruudussa
!V2_PH_RengasRaivo  = $01A0

!V2_PH_ViereenPiilo = 50        ; ruutuja pimeässä ennen silmää
!V2_PH_SilmaAika    = 40        ; vain silmä näkyy, sitten pomo ilmestyy
!V2_PH_Vieressa     = $0048     ; etäisyys Samuksesta

!V2_PH_RaivonHiljaisuus = 170
!V2_PH_RaivoAaltoja = 5         ; aaltoja raivon alussa, tavallisena 8
!V2_PH_RaivoVali    = 76        ; ja niiden väli, tavallisena 128
!V2_PH_AaltoVali    = 150       ; sen jälkeen aaltoja tulee koko ajan tällä välillä
!V2_PH_AaltoVaroitus = 26       ; huone on pimeä ennen aaltoa

; --- Botwoon ---
!V2_BO_Vahinko      = 4

; --- Draygon ---
!V2_DR_Vahinko      = 4

; --- Golden Torizo ---
!V2_GT_Vahinko      = 4

; --- Ridley ---
!V2_RI_Vahinko      = 4

; --- Mother Brain ---
!V2_MB_Vahinko      = 4
