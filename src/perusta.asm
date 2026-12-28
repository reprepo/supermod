; Nollaa modin RAM-lohkon käynnistyksessä ja soft resetissä.

org CommonBootSection_clearBank7E+$1C   ; $8084AF: PHK : PLB : SEP #$30 pankin $7E nollauksen jälkeen
    JSL BR_NollaaRAM

org !ROM_Perusta_B8_Alku

BR_NollaaRAM:
    ; A/X/Y 16-bittiset
    LDA.W #$0000
    LDX.W #!BR_RAM_Koko-2
  .silmukka:
    STA.L !BR_RAM_Alku,X
    DEX
    DEX
    BPL .silmukka
    JSL Varjo_NollaaVahingot            ; varjon muistista vain laskurit: muut alustaa Varjo_Alusta
    PEA.W $8080                         ; korvatut käskyt: DB = $80, A/X/Y 8-bittiset
    PLB
    PLB
    SEP #$30
    RTL

warnpc !ROM_Perusta_B8_Loppu+1
