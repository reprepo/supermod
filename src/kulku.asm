; Kierroksen kulku: pomot, ovet, kyvyt ja kuolema.
; Kaikki koukut tarkistavat ensin BR_Tilan, joten tavallinen peli toimii kuten ennen.

incsrc "kulku/pomot.asm"      ; pomojen järjestys, kyvyt ja ovien otsikot
incsrc "kulku/aloitus.asm"    ; kierroksen aloitus, kuolema ja tallennuksen esto
incsrc "kulku/ovet.asm"       ; ovien kohteet, Samuksen paikka ja voiton tunnistus
incsrc "kulku/pomokorjaukset.asm"  ; yksittäisten pomojen muutokset
incsrc "kulku/valinta.asm"
incsrc "kulku/viesti.asm"          ; viesti uusista kyvyistä
