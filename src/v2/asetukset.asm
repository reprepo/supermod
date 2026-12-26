; Vaikeutettujen pomojen säädettävät arvot. Kaikki tasapainotus tehdään tässä tiedostossa.
; Nopeudet ovat 1/256 pikseliä ruudussa, ajat ruutuja (60 = sekunti). Valo: 16 = tavallinen, 0 = musta.

; Pomon tekemän vahingon kerroin: osuma, ammukset ja räjähdykset. 1 = sama kuin tavallisessa boss rushissa.
; Samuksella on koko kierrokseen 1499 energiaa. Bomb Torizon osuma ja pallo vievät tavallisena 8 ja ääniaalto 10.
; Järjestys: Bomb Torizo, Spore Spawn, Kraid, Crocomire, Phantoon, Botwoon, Draygon, Golden Torizo, Ridley, Mother Brain
macro V2_Vahinkokertoimet()
    dw 6, 1, 1, 1, 1, 1, 1, 1, 1, 1
endmacro

; --- Bomb Torizo ---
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
