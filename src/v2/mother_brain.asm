; Vaikeutettu Mother Brain. Uudet hyökkäykset puuttuvat vielä.

; Ennen vauvametroidia pomo ampuu, kunnes Samuksen energia on vähissä, ja arvioi joka ruudulla osuman vahingon samalla
; rutiinilla kuin oikeat osumat. V2:ssa vain ruudun ensimmäinen osuma sattuu, joten arvio ei saa viedä sen paikkaa.
org Function_MBBody_Phase2_FinishSamusOff_GetSamusToLowEnergy+$03   ; JSL.L Suit_Damage_Division
    JSL V2_MB_ArvioiVahinko
org Function_MBBody_Phase2_FinishSamusOff_GetSamusToLowEnergy+$1F
    JSL V2_MB_ArvioiVahinko

org !ROM_V2_MB_85_Alku

V2_MB_ArvioiVahinko:
    JSL Suit_Damage_Division
    PHA
    LDA.L BR_Vaikea
    BEQ +
    LDA.W NMI_FrameCounter
    DEC
    STA.L V2_OsumaRuutu
+   PLA
    RTL
warnpc !ROM_V2_MB_85_Loppu+1
