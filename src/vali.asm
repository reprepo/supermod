; Välihuoneet pomojen välissä: huone n on n voitetun pomon jälkeen (BR_Pomo), 1-9. Kartat huoneet/vali_<n>.txt.
; Kartta kertoo myös jalustojen ja vihjeiden paikat: tyokalut/huoneet.py tekee niistä taulukot Vali_Tiedot_<n>.

org !ROM_Vali_9B_Alku
incsrc "vali/pohja.asm"         ; huoneen alustus, tiedot, valo ja ruudun kulku
incsrc "vali/nimet.asm"         ; valintajalustojen nimet
incsrc "vali/vihjeet.asm"       ; vihjeiden arvonta ja keräys
incsrc "vali/vilahdus.asm"      ; varjon vilahdukset
incsrc "vali/tehosteet.asm"     ; huoneiden omat tehosteet
warnpc !ROM_Vali_9B_Loppu+1

org !ROM_Vali_89_Alku
Vihje_Kuva:
    incbin "vihje.bin"
warnpc !ROM_Vali_89_Loppu+1

org !ROM_Vali_8C_Alku
Kynnet_Kuva:
    incbin "kynnet.bin"
warnpc !ROM_Vali_8C_Loppu+1
