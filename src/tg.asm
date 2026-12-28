; Training Grounds: harjoittelutila tekniikoille. Ohje uuden tekniikan ja huoneen tekemiseen: src/tg/LUEMINUT.md.
; TG_Tila on 1 vain huoneen aikana, ja jokainen koukku tarkistaa sen. Tavallinen peli ja boss rush eivät muutu.

incsrc "tg/pohja.asm"         ; huoneen lataus, lähtöviiva, maali, kuolema ja ovi
incsrc "tg/haamu.asm"         ; aiempi suoritus juoksee vieressä
incsrc "tg/malli.asm"         ; napit, hidastus ja mallisuoritus
incsrc "tg/naytto.asm"        ; HUDin napit, tekstit, kello ja ajoituspalkki
incsrc "tg/ennatykset.asm"    ; tallennus
incsrc "tg/lista.asm"         ; valikon rivi ja lista
incsrc "tg/varusteet.asm"     ; omien varusteiden sivu
incsrc "tg/paluu.asm"         ; harjoittelusta OPTION MODE -ruutuun
incsrc "tg/vesi.asm"          ; vesi huoneissa, joissa on asetus vesi
incsrc "tg/sekoitus.asm"      ; kymmenen arvottua huonetta yhdellä kellolla
incsrc "tg/plmt.asm"          ; ovi ja este, joita tekniikat ohjaavat
TG_KoodiLoppu:
warnpc !ROM_TG_B8_Loppu+1

org !ROM_TG_EF_Alku
incsrc "tg/tyyli.asm"         ; koulun värit ja laatat
incsrc "tg/sateet.asm"        ; suojat Spazerin ja Plasman yhtäaikaiselle käytölle
incsrc "tg/motherbrain.asm"   ; seisova Mother Brain omassa huoneessaan
TG_EFLoppu:
warnpc !ROM_TG_EF_Loppu+1
incsrc "tg_huoneet.asm"       ; tyokalut/tg.py: kentät, otsikot, taulukot ja tekniikoiden tiedostot
