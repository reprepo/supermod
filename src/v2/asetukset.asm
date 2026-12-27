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
!V2_KR_Vahinko      = 20        ; tavallisena vatsa vie 20 ja kynsi 10. Varia Suit tulee vasta Kraidin jälkeen
; Tavallisena: kunto 1000. Kraid kasvaa täyteen kokoonsa, kun kuntoa on alle 7/8.
!V2_KR_Kunto        = 3000
!V2_KR_RaivoRaja    = 1200
!V2_KR_Valo         = 10
!V2_KR_RaivoValo    = 5
!V2_KR_PimeysAlku   = 30        ; ruutuja huoneeseen tulosta, kunnes huone sammuu nousun ajaksi

!V2_KR_KynnenVaroitus = 45      ; kynsi vilkkuu paikallaan ennen lähtöä
!V2_KR_KynnenNopeus = $01C0     ; tavallisena $0100
!V2_KR_KimmonTauko  = 26        ; kynsi jää seinään näin pitkäksi aikaa ja tähtää sitten Samukseen
!V2_KR_KynnenKimmot = 5         ; ja katoaa tällä kimmokkeella
!V2_KR_KynnenVali   = 150

!V2_KR_KarjunnanKivet = 4
!V2_KR_KiviVali     = 22        ; ruutuja kivien välissä
!V2_KR_AmmuksiaEnintaan = 4     ; kivi jää tulematta, jos ammuksia on näin monta. Useammasta peli hidastuu
!V2_KR_KivenVaroitus = 45       ; kivi tärisee katonrajassa ennen putoamista
!V2_KR_KivenPainovoima = $0018
!V2_KR_KivenNopein  = $0400
!V2_KR_KiviVahinko  = 10        ; ennen kerrointa
!V2_KR_SylkyVahinko = 6         ; Kraidin sylkemä kivi, tavallisena 2

!V2_KR_RaivonHiljaisuus = 170
!V2_KR_TomistysVali = 130
!V2_KR_TomistysKesto = 40
!V2_KR_TomistysKivia = 2
!V2_KR_TasanneKestaa = 40       ; ruutuja, jotka tasanteella voi seistä ennen varoitusta
!V2_KR_TasanteenVaroitus = 5    ; tasanne vilkkuu 12 ruutua x tämä ennen murenemista
!V2_KR_TasannePoissa = 240

; --- Crocomire ---
!V2_CR_Vahinko      = 10
!V2_CR_Valo         = 10
!V2_CR_RaivoValo    = 6
!V2_CR_RynnakkoVali = 420       ; ruutuja kävelyä rynnäkköjen välissä
!V2_CR_RynnakkoRaivo = 300
!V2_CR_RynnakkoVaro = 42
!V2_CR_RynnakkoAika = 44
!V2_CR_RynnakkoRaja = $03C0     ; pomo ei rynnäköi, jos se on jo tätä lähempänä piikkiseinää
!V2_CR_SylkyPaino   = $0014     ; pomppiva sylky
!V2_CR_SylkyPomppu  = $0280
!V2_CR_SylkyPomput  = 4
!V2_CR_RaivoRaja    = $0540     ; pomon X: silta sortuu kohdassa $0640
!V2_CR_RaivonHiljaisuus = 100
!V2_CR_LattiaVali   = 260
!V2_CR_LuuKunto     = 8000      ; luuranko: ohjus 100, superohjus 300
!V2_CR_LuuRaivo     = 4000      ; tämän alla iskuja tulee kaksi peräkkäin
!V2_CR_Kavely       = $00A0     ; nopeudet: 256 = pikseli ruudussa
!V2_CR_Ryntays      = $02C0
!V2_CR_Iskunopeus   = $0600
!V2_CR_Peruutus     = $0100
!V2_CR_KavelyAika   = 30        ; väli ennen seuraavaa hyökkäystä
!V2_CR_IskuVaro     = 34        ; ennakkomerkit
!V2_CR_ToinenVaro   = 24
!V2_CR_RyntVaro     = 48
!V2_CR_RyntTorju    = 600       ; näin iso vahinko pysäyttää ryntäyksen
!V2_CR_Hiljaisuus   = 170       ; hajoamisesta pään heräämiseen
!V2_CR_Pudotuksia   = 6         ; tarvikkeita, kun luuranko hajoaa
!V2_CR_PaaKunto     = 5000
!V2_CR_PaaRaivo     = 2500      ; tämän alla kaksi laukausta peräkkäin
!V2_CR_PaaVieressa  = $0060
!V2_CR_PaaNopein    = $0220
!V2_CR_PaaKiihtyvyys = $0014
!V2_CR_LentoAika    = 72
!V2_CR_TahtaysAika  = 52        ; silmän välähdyksestä laukaukseen
!V2_CR_TahtaysToinen = 34
!V2_CR_TahtaysLukko = 22        ; suunta on lukossa näin monta ruutua ennen laukausta
!V2_CR_LaserAskelia = 2         ; neljän pikselin askelia ruudussa
!V2_CR_LaserPituus  = 20        ; askelina
!V2_CR_LaserVahinko = 40        ; ennen kerrointa
!V2_CR_SyoksyVaro   = 40
!V2_CR_SyoksyLukko  = 14        ; kohde on lukossa näin monta ruutua ennen lähtöä
!V2_CR_SyoksyNopeus = 4         ; bittisiirto: 4 = neljä pikseliä ruudussa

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
!V2_BO_Vahinko      = 4         ; Gravity Suitin kanssa osuma vie tavallisena 30, vartalo 32 ja sylky 24
!V2_BO_Kunto        = 3700      ; tavallisena 3000
!V2_BO_RaivoRaja    = 1600      ; raivo alkaa, kun pomo seuraavan kerran piiloutuu
!V2_BO_Valo         = 10
!V2_BO_RaivoValo    = 5
!V2_BO_PimeysAlku   = 60        ; ruutuja huoneeseen tulosta, kunnes huone sammuu
!V2_BO_Odotus       = 90        ; ruutuja pimeässä, kun pomo on piilossa
!V2_BO_ValeAlku     = 84        ; väärä pää näkyy, kun odotusta on jäljellä näin paljon ...
!V2_BO_ValeLoppu    = 42        ; ... ja katoaa tässä
!V2_BO_Kuplat       = 60        ; oikea reikä kuplii viimeiset ruudut
!V2_BO_RaivonHiljaisuus = 230   ; odotus ennen raivoa: pää näkyy monesta reiästä
!V2_BO_PilviVali    = 64        ; häntä jättää happopilven näin usein
!V2_BO_PilviAika    = 180
!V2_BO_PilviSyttyy  = 24        ; pilvi on vaaraton ensimmäiset ja viimeiset ruudut
!V2_BO_PilviVahinko = 40
!V2_BO_VirtaVali    = 420
!V2_BO_VirtaRaivo   = 260
!V2_BO_VirtaVaro    = 50        ; kuplat näyttävät suunnan ennen vetoa
!V2_BO_VirtaAika    = 150
!V2_BO_VirtaVoima   = $00C0     ; 256 = pikseli ruudussa. Juoksu ja kävely ovat nopeampia
!V2_BO_Uinti        = 3         ; raivossa: pikseliä ruudussa
!V2_BO_Kaannos      = 3         ; 256 = täysi kierros
!V2_BO_KiertoAika   = 100
!V2_BO_SyoksyVaro   = 44
!V2_BO_SyoksyLukko  = 20        ; suunta on lukossa näin monta ruutua ennen syöksyä
!V2_BO_SyoksyNopeus = 5
!V2_BO_SyoksyMatka  = $0040     ; syöksy lähtee, kun Samus on sivusuunnassa enintään näin kaukana ...
!V2_BO_OdotaAlle    = 200       ; ... ja jos niin ei käy näin monessa ruudussa, pomo sylkee
!V2_BO_Pokerrys     = 70        ; pomo on paikallaan, kun syöksy päättyy seinään tai lattiaan
!V2_BO_LahtoAika    = 20        ; pää on vaaraton, kun se lähtee pökerryksestä

; --- Draygon ---
!V2_DR_Vahinko      = 7         ; osuma ja hännänisku vievät tavallisena 40 ja tykki 32, kun Gravity Suit on päällä
; Tavallisena: kunto 6000. Vain ohjukset, ladattu säde ja Grapple rikotussa tykissä tehoavat.
!V2_DR_Kunto        = 7000
!V2_DR_RaivoRaja    = 2600
!V2_DR_Valo         = 9
!V2_DR_RaivoValo    = 4
!V2_DR_PimeysAlku   = 60        ; ruutuja huoneeseen tulosta, kunnes huone sammuu
!V2_DR_PimeysKesto  = 240       ; ruutuja mustaa. Loppu alkutanssista näkyy raivon himmeässä valossa

!V2_DR_SyoksyKiihtyvyys = $0030 ; kaarisyöksyn nopeus vähintään. Tavallisena $0018, ja jokainen osuma lisää 8
!V2_DR_LimaNopeus   = $8000     ; limahyökkäyksen vaakanopeus: 1 + tämä/65536 pikseliä, tavallisena 1

!V2_DR_SyoksyAikaisin = 2       ; syöksy suoraan alas voi tulla näin monennella hyökkäyksellä edellisestä
!V2_DR_SyoksyVarma  = 4         ; ja tulee viimeistään tällä
!V2_DR_SyoksyVaroitus = 80      ; huone on pimeä ja kuplat näyttävät paikan ennen syöksyä
!V2_DR_RaivoVaroitus = 60
!V2_DR_SyoksyLukko  = 28        ; paikka seuraa Samusta, kunnes syöksyyn on näin monta ruutua
!V2_DR_PutoamisAlku = $0300
!V2_DR_PutoamisKiihtyvyys = $0028
!V2_DR_PutoamisNopein = $0900
!V2_DR_PohjallaAika = 26        ; Draygon jää pohjalle ammuttavaksi. Pitkä aika tekisi syöksystä pelaajalle edun
!V2_DR_Nousu        = 8         ; pikseliä ruudussa
!V2_DR_RoiskeNopeus = 2         ; tömähdys roiskauttaa neljä limaa

!V2_DR_AmmuksiaEnintaan = 6     ; limaa ja sadetta ei tule lisää, kun ammuksia on näin monta. Useammasta peli hidastuu
!V2_DR_LattiaLimoja = 3         ; enintään lattialla
!V2_DR_LimanAika    = 480

!V2_DR_SadeVali     = 260       ; raivossa: sateiden väli
!V2_DR_Pisaroita    = 6
!V2_DR_PisaraVali   = 16
!V2_DR_PisaraOdottaa = 30       ; pisara roikkuu katossa ennen putoamista
!V2_DR_PisaraNopeus = 2
!V2_DR_RaivonHiljaisuus = 150

!V2_DR_TuliVali     = 170       ; vasen ja yksi oikea tykki ampuvat yhtä aikaa
!V2_DR_RaivoTuliVali = 120
!V2_DR_TuliTomahdys = 32        ; syöksyn tömähdyksestä ristituleen
!V2_DR_TuliVaroitus = 28        ; tykkien suut pöllyävät näin monta ruutua ennen laukausta
!V2_DR_TuliValossa  = 45        ; tykit ovat hiljaa pimeässä ja vielä vähintään tämän ajan sen jälkeen
!V2_DR_KorjausAika  = 900       ; rikottu tykki korjautuu
!V2_DR_KorjausVaroitus = 90

; --- Golden Torizo ---
; Tavallisena: kunto 13500. Ladattu plasma vie 900, superohjus 600 ja ladattu Spazer 300. Gravity Suit jakaa vahingon neljällä.
!V2_GT_Vahinko      = 8         ; tavallisena osuma vie 160, pallo 80, ääniaalto 120 ja muna 100. Tavallinenkin Golden Torizo lyö kovaa
!V2_GT_Kunto        = 16000
!V2_GT_RaivoRaja    = 8000
!V2_GT_Valo         = 10
!V2_GT_RaivoValo    = 5
!V2_GT_RaivonHiljaisuus = 170
!V2_GT_AmmuksiaEnintaan = 5     ; palloja ei tule lisää, kun ammuksia on näin monta. Yli kuudesta peli hidastuu
!V2_GT_NopeusMaski  = $0001     ; liikkeet: $0001 = 1,5-kertaiset, $0003 = 1,25-kertaiset
!V2_GT_RaivoNopeusMaski = $0001
!V2_GT_AskeliaValissa = 2       ; askelia hyökkäysten välissä
!V2_GT_RaivoAskelia = 1
!V2_GT_SateidenMatka = $0070    ; silmäsäteet vain, kun Samus on näin lähellä

!V2_GT_HypynNousu   = $0540
!V2_GT_HypynPainovoima = $0028
!V2_GT_HypynNopein  = $0400
!V2_GT_LohkojaKerralla = 8      ; lattian lohkoja (28) rikki yhtä aikaa. Varoitus ja piikkien kesto ovat samat kuin Bomb Torizolla
!V2_GT_AaltoVahinko = 80        ; liike on sama kuin Bomb Torizolla

!V2_GT_NappausVali  = 240       ; ruutuja nappauksesta, ennen kuin seuraava ohjus napataan
!V2_GT_Ohjuksia     = 2         ; enintään ilmassa, kun pomo ottaa uuden itse
!V2_GT_OhjusVahinko = 200       ; räjähdys
!V2_GT_OhjuksenVaroitus = 60    ; huone on pimeänä, kun pomo nostaa oman ohjuksen
!V2_GT_OhjuksenAika = 240       ; hakeutuva ohjus räjähtää tämän jälkeen
!V2_GT_OhjuksenSytytys = 12     ; ja kun Samus on näin lähellä
!V2_GT_OhjuksenKaannos = $0018
!V2_GT_OhjuksenNopein = $0280

; --- Ridley ---
!V2_RI_Vahinko      = 6         ; osuma vie tavallisena 40, häntä 30 ja tulipallo 15, kun Gravity Suit on päällä
; Tavallisena: kunto 18000. Superohjus vie 600 ja ladattu plasma 900. Alle 9000:ssa alkuperäinenkin Ridley nopeutuu.
!V2_RI_Kunto        = 20000
!V2_RI_RaivoRaja    = 9000
!V2_RI_Valo         = 9
!V2_RI_RaivoValo    = 4
!V2_RI_PimeysAlku   = 30        ; ruutuja huoneeseen tulosta, kunnes huone sammuu
!V2_RI_RaivonHiljaisuus = 170

!V2_RI_UusiAikaisin = 1         ; sade tai loikka voi tulla näin monennella valinnalla edellisestä
!V2_RI_UusiVarma    = 2         ; ja tulee viimeistään tällä
!V2_RI_SyoksynVaroitus = 28     ; karjunta ja pimeys, kun pomo lähtee ylös syöksyä varten

!V2_RI_Loikkia      = 6         ; häntäloikkia yhdessä hyökkäyksessä
!V2_RI_RaivoLoikkia = 8
!V2_RI_LoikanVaroitus = 44
!V2_RI_LoikanNopeus = $0120     ; vie yhdessä loikassa noin 56 pikseliä: kolme laskeutumispaikkaa
!V2_RI_LoikanNousu  = $0520     ; hännän ali mahtuu juoksemaan
!V2_RI_LoikanHidastuvuus = $0030
!V2_RI_LoikanVasen  = $0068     ; loikka kääntyy näiden ulkopuolella
!V2_RI_LoikanOikea  = $00A8

!V2_RI_SadeKorkeus  = $0070     ; Ridley on sateen ajan niin korkealla, etteivät laukaukset tasanteelta yllä siihen
!V2_RI_SateenNousu  = 90        ; tämän jälkeen Ridley on ylhäällä. Jos se silti näkyy, Samus on noussut perässä ja sade keskeytyy
!V2_RI_PaluuKorkeus = $0118     ; ja laskeutuu tähän näkyviin ennen seuraavaa hyökkäystä
!V2_RI_PaluuNopeus  = $0240
!V2_RI_PaluuAika    = 115
!V2_RI_PaluuOdotus  = 45        ; viimeisen aallon liekit ehtivät pudota ennen paluuta: yhtä aikaa ne hidastaisivat peliä
!V2_RI_SateenVaroitus = 50
!V2_RI_Aaltoja      = 2
!V2_RI_RaivoAaltoja = 3
!V2_RI_AaltoVali    = 80        ; tauko aallon viimeisestä liekistä seuraavaan aaltoon
!V2_RI_LiekkiVali   = 4
!V2_RI_LiekinVaroitus = 44      ; liekki roikkuu katonrajassa ennen putoamista
!V2_RI_LiekinPainovoima = $0018
!V2_RI_LiekinNopein = $0400
!V2_RI_LiekinVahinko = 60       ; ennen kerrointa ja suitin jakoa, sama kuin Ridleyn tulipallolla
!V2_RI_PalonAika    = 200       ; raivossa: lattialla palava liekki
!V2_RI_AmmuksiaEnintaan = 7     ; liekki jää tulematta, jos ammuksia on näin monta

!V2_RI_LaavaAlku    = 1000      ; ruutuja taistelun alusta ensimmäiseen nousuun
!V2_RI_LaavaVali    = 1100
!V2_RI_RaivoLaavaVali = 800
!V2_RI_LaavaVaroitus = 80       ; maa tärisee ennen nousua
!V2_RI_LaavaKesto   = 170       ; nousun alusta laskun alkuun
!V2_RI_LaavaYlhaalla = $01A2    ; tasanteen pinta on $1B0
!V2_RI_LaavanNopeus = $0060

; --- Mother Brain ---
!V2_MB_Vahinko      = 5
!V2_MB_Kunto        = 20000     ; toinen vaihe. Alkuperäisessä 18000
!V2_MB_RaivoRaja    = 9000
!V2_MB_Valo         = 8
!V2_MB_RaivoValo    = 3
!V2_MB_RaivonHiljaisuus = 150
!V2_MB_OsumaVilkku  = $000C     ; lasin osuma sammuttaa huoneen, kun pää on vilkkunut korkeintaan ruudun
!V2_MB_OsumaPimeys  = 10
!V2_MB_ViuhkaPimeys = 48        ; huone on pimeänä, kunnes ensimmäiset renkaat lähtevät
!V2_MB_ViuhkaVali   = 40        ; ensimmäisestä viuhkasta toiseen
!V2_MB_ViuhkaKulma  = $000C     ; puolet renkaiden välistä, 256 = täysi ympyrä
!V2_MB_ViuhkaYlin   = $0058     ; ylöspäin lähteviä renkaita ei ammuta
!V2_MB_ViuhkaEnintaan = 240
!V2_MB_SadeVaroitus = 50        ; pisteviiva näkyy ennen sädettä
!V2_MB_SadeKesto    = 60
!V2_MB_SadeTauko    = 20
!V2_MB_SadeKeski    = $00A4     ; tästä vasemmalla olevaa Samusta säde uhkaa vasemmalta
!V2_MB_SadeVasenAlku   = $0050
!V2_MB_SadeVasenLoppu  = $00A0  ; tästä oikealle on turvassa
!V2_MB_SadeOikeaAlku   = $0150  ; seinän takana: säde osuu ensin seinään ja laskeutuu lattialle
!V2_MB_SadeOikeaLoppu  = $00C0
!V2_MB_SadeSeina    = $00EE
!V2_MB_SateenVahinko = 240
!V2_MB_LattiaAlku   = 500
!V2_MB_LattiaVali   = 700
!V2_MB_RaivoLattiaVali = 480
!V2_MB_LattiaVaroitus = 9       ; hehkun välähdyksiä, 8 ruutua kukin
!V2_MB_LattiaKesto  = 14        ; happo on näkyvissä 10 ruutua x tämä
!V2_MB_ToinenAukko  = 5         ; raivossa toinen aukko on näin monen lohkon päässä
!V2_MB_HaponVahinko = 2         ; energiaa ruudussa ennen puvun jakoa
