; Training Groundsin omat HUD-laatat: napit, ajoituspalkki ja huutomerkki. Ne ovat pelin käyttämättömien BG3-laattojen paikalla.
;
; Väri 1 on kuvio ja 3 musta tausta. Paletti: painettu 7 (oranssi), muut napit 5 (himmeä), palkki 1 (harmaa), oikea hetki 4 (vihreä),
; merkki 0. Alas ja vasemmalle osoittavat nuolet ovat samat laatat peilattuina ($8000 ja $4000).
; Merkin laatassa on omat värit: 1 valkoinen, 2 palkin vihreä ja 3 palkin harmaa. Muuten merkki peittäisi puolet laatasta mustalla.
; Painamattomien nappien tausta on läpinäkyvä (HUDin musta), painettujen musta, jotta niitä voi käyttää myös ohjeteksteissä.

org Tiles_Standard_BG3+($58*$10)            ; A painettuna
    db $FF,$C3,$FF,$99,$FF,$24,$FF,$3C,$FF,$24,$FF,$A5,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($59*$10)            ; B painettuna
    db $FF,$C3,$FF,$B9,$FF,$24,$FF,$38,$FF,$24,$FF,$B9,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($5A*$10)            ; X painettuna
    db $FF,$C3,$FF,$A5,$FF,$24,$FF,$18,$FF,$24,$FF,$A5,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($5B*$10)            ; Y painettuna
    db $FF,$C3,$FF,$A5,$FF,$24,$FF,$18,$FF,$10,$FF,$91,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($5C*$10)            ; L painettuna
    db $FF,$C3,$FF,$A1,$FF,$20,$FF,$20,$FF,$20,$FF,$BD,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($5D*$10)            ; R painettuna
    db $FF,$C3,$FF,$B9,$FF,$24,$FF,$38,$FF,$28,$FF,$A5,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($60*$10)            ; nuoli ylös, painettuna
    db $FF,$E7,$FF,$C3,$FF,$81,$FF,$00,$FF,$C3,$FF,$C3,$FF,$C3,$FF,$FF
org Tiles_Standard_BG3+($61*$10)            ; nuoli oikealle, painettuna
    db $FF,$F7,$FF,$F3,$FF,$81,$FF,$80,$FF,$80,$FF,$81,$FF,$F3,$FF,$F7
org Tiles_Standard_BG3+($62*$10)            ; nuoli ylös
    db $18,$00,$24,$00,$42,$00,$E7,$00,$24,$00,$24,$00,$3C,$00,$00,$00
org Tiles_Standard_BG3+($63*$10)            ; nuoli oikealle
    db $08,$00,$0C,$00,$72,$00,$41,$00,$41,$00,$72,$00,$0C,$00,$08,$00
org Tiles_Standard_BG3+($64*$10)            ; Select, painettuna
    db $FF,$FF,$FF,$FF,$FF,$C1,$FF,$81,$FF,$83,$FF,$FF,$FF,$FF,$FF,$FF
org Tiles_Standard_BG3+($65*$10)            ; Select
    db $00,$00,$00,$00,$3E,$00,$42,$00,$7C,$00,$00,$00,$00,$00,$00,$00
org Tiles_Standard_BG3+($66*$10)            ; ajoituspalkki
    db $FF,$FF,$FF,$00,$00,$FF,$01,$FF,$01,$FF,$00,$FF,$00,$FF,$FF,$FF
org Tiles_Standard_BG3+($67*$10)            ; palkin merkki vihreällä, parillinen ruutu. Pariton on sama peilattuna
    db $60,$9F,$F0,$0F,$F0,$0F,$F0,$0F,$F0,$0F,$F0,$0F,$F0,$0F,$60,$9F
org Tiles_Standard_BG3+($68*$10)            ; palkin merkki harmaalla
    db $FF,$9F,$FF,$0F,$FF,$0F,$FF,$0F,$FF,$0F,$FF,$0F,$FF,$0F,$FF,$9F
org Tiles_Standard_BG3+($69*$10)            ; huutomerkki
    db $FF,$FF,$FF,$E7,$FF,$E7,$FF,$E7,$FF,$E7,$FF,$FF,$FF,$E7,$FF,$FF
org Tiles_Standard_BG3+($6A*$10)            ; A
    db $00,$00,$18,$00,$24,$00,$3C,$00,$24,$00,$24,$00,$00,$00,$00,$00
org Tiles_Standard_BG3+($6B*$10)            ; B
    db $00,$00,$38,$00,$24,$00,$38,$00,$24,$00,$38,$00,$00,$00,$00,$00
org Tiles_Standard_BG3+($6C*$10)            ; X
    db $00,$00,$24,$00,$24,$00,$18,$00,$24,$00,$24,$00,$00,$00,$00,$00
org Tiles_Standard_BG3+($73*$10)            ; Y
    db $00,$00,$24,$00,$24,$00,$18,$00,$10,$00,$10,$00,$00,$00,$00,$00
org Tiles_Standard_BG3+($74*$10)            ; L
    db $00,$00,$20,$00,$20,$00,$20,$00,$20,$00,$3C,$00,$00,$00,$00,$00
org Tiles_Standard_BG3+($75*$10)            ; R
    db $00,$00,$38,$00,$24,$00,$38,$00,$28,$00,$24,$00,$00,$00,$00,$00
