; Printed by art/layouts.py, which also checks every layout. A record holds eleven rows (bit 0 is the
; left edge), the theme, dark and middle colour, light and floor colour, and the name.
arenaSize       = 33
allArenas
        ; brackets: 202 open tiles, 18 landmarks
        .word $000,$000,$018,$008,$100,$100,$100,$008,$018,$000,$000
        .byte 0,$bc,$fb
        .text "BRACKETS"
        ; gates: 184 open tiles, 18 landmarks
        .word $000,$000,$33c,$000,$060,$300,$060,$000,$33c,$000,$000
        .byte 1,$6e,$36
        .text " GATES  "
        ; rooms: 174 open tiles, 18 landmarks
        .word $000,$000,$39c,$004,$264,$200,$264,$004,$39c,$000,$000
        .byte 6,$98,$79
        .text " ROOMS  "
        ; columns: 186 open tiles, 18 landmarks
        .word $000,$000,$08c,$08c,$080,$230,$080,$08c,$08c,$000,$000
        .byte 7,$bf,$1b
        .text "COLUMNS "
        ; maze: 170 open tiles, 14 landmarks
        .word $000,$000,$2dc,$004,$2b0,$094,$2b0,$004,$2dc,$000,$000
        .byte 9,$2a,$72
        .text "  MAZE  "
        ; islands: 200 open tiles, 18 landmarks
        .word $000,$000,$008,$080,$022,$208,$022,$080,$008,$000,$000
        .byte 2,$6e,$16
        .text "ISLANDS "
        ; castle: 170 open tiles, 12 landmarks
        .word $000,$000,$154,$1fc,$004,$3c4,$004,$1fc,$000,$000,$000
        .byte 1,$98,$7b
        .text " CASTLE "
        ; tunnels: 152 open tiles, 16 landmarks
        .word $000,$000,$1fe,$000,$3f7,$000,$1fe,$000,$3f7,$000,$000
        .byte 4,$9a,$19
        .text "TUNNELS "
        ; skull: 172 open tiles, 16 landmarks
        .word $000,$000,$3f0,$018,$0c8,$0c8,$208,$018,$2a0,$2a0,$000
        .byte 3,$4e,$36
        .text " SKULL  "
        ; arrows: 192 open tiles, 18 landmarks
        .word $000,$000,$042,$084,$108,$210,$108,$084,$042,$000,$000
        .byte 10,$28,$72
        .text " ARROWS "
        ; city: 136 open tiles, 14 landmarks
        .word $000,$000,$3b6,$3b6,$000,$3b6,$3b6,$000,$3b6,$3b6,$000
        .byte 12,$6b,$7b
        .text "  CITY  "
        ; diamond: 190 open tiles, 12 landmarks
        .word $000,$000,$180,$060,$018,$304,$018,$060,$180,$000,$000
        .byte 5,$6e,$1b
        .text "DIAMOND "
        ; zigzag: 172 open tiles, 16 landmarks
        .word $000,$000,$03e,$1c0,$000,$1f0,$00e,$000,$03e,$1c0,$000
        .byte 13,$6e,$36
        .text " ZIGZAG "
        ; temple: 164 open tiles, 14 landmarks
        .word $000,$000,$200,$3c0,$3f8,$000,$2a8,$2a8,$000,$3fc,$000
        .byte 0,$98,$f9
        .text " TEMPLE "
        ; pillars: 180 open tiles, 18 landmarks
        .word $000,$000,$2aa,$000,$2aa,$000,$2aa,$000,$2aa,$000,$000
        .byte 2,$2a,$12
        .text "PILLARS "
        ; cross: 188 open tiles, 16 landmarks
        .word $000,$000,$200,$200,$208,$3fc,$208,$200,$200,$000,$000
        .byte 3,$28,$79
        .text " CROSS  "
        ; lanes: 184 open tiles, 14 landmarks
        .word $000,$000,$124,$124,$124,$000,$124,$124,$124,$000,$000
        .byte 8,$98,$7b
        .text " LANES  "
        ; sands: 158 open tiles, 12 landmarks
        .word $000,$000,$1fc,$0f8,$070,$020,$070,$0f8,$1fc,$000,$000
        .byte 7,$98,$79
        .text " SANDS  "
        ; vault: 160 open tiles, 14 landmarks
        .word $000,$000,$3ce,$002,$272,$010,$310,$272,$002,$3ce,$000
        .byte 11,$bc,$3b
        .text " VAULT  "
        ; wings: 164 open tiles, 14 landmarks
        .word $000,$000,$07e,$27c,$278,$270,$060,$240,$200,$204,$000
        .byte 5,$2a,$f2
        .text " WINGS  "
arenaCount      = 20
