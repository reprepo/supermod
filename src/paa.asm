; Boss rush -modi: juuritiedosto, jonka tyokalut/rakenna.py kokoaa puhtaan ROMin kopioon.
; Kaikki disassemblyn nimet (rutiinit ja RAM) ovat käytettävissä sellaisinaan, esim. JSL WaitForNMI tai LDA.W Energy.
; Structien kenttien piste on tässä alaviiva: Enemy.health -> Enemy_health.

lorom
math pri on

incsrc "alkup.asm"    ; disassemblyn nimet, generoitu rakennuskansioon
incsrc "muisti.asm"   ; modin RAM-muuttujat ja vapaan ROM-tilan jako

incsrc "varjo/asetukset.asm" ; Varjo-Samuksen säädöt, joita myös devmode lukee
incsrc "perusta.asm"  ; RAM-lohkon nollaus käynnistyksessä
incsrc "kulku.asm"    ; kierroksen kulku: pomot, ovet, kyvyt, kuolema
incsrc "valikko.asm"  ; valikko, kello, tulosten näyttö
incsrc "devmode.asm"  ; piilotettu lista yksittäisten pomojen kokeiluun
incsrc "varjo.asm"    ; Varjo-Samuksen piirto
incsrc "vali.asm"     ; pomojen välissä olevat huoneet: alustus, vihjeet ja tehosteet
incsrc "huoneet.asm"  ; uudet huoneet
incsrc "v2.asm"       ; vaikeutetut pomot
incsrc "hardpeli.asm" ; peruspelin HARD-lisäsäännöt
incsrc "tg.asm"       ; Training Grounds
