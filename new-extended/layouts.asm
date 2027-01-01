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
        ; heart: 196 open tiles, 16 landmarks
        .word $000,$000,$070,$088,$108,$008,$010,$020,$180,$000,$000
        .byte 2,$2a,$12
        .text " HEART  "
        ; invader: 150 open tiles, 10 landmarks
        .word $000,$000,$020,$3e0,$3f0,$3f8,$3fa,$03a,$1a0,$008,$000
        .byte 9,$6e,$1b
        .text "INVADER "
        ; spider: 158 open tiles, 16 landmarks
        .word $000,$000,$38c,$3c8,$380,$39e,$380,$3c8,$08c,$000,$000
        .byte 11,$bc,$19
        .text " SPIDER "
        ; hourglas: 172 open tiles, 14 landmarks
        .word $000,$000,$3fc,$018,$010,$0c0,$010,$018,$3fc,$000,$000
        .byte 5,$98,$79
        .text "HOURGLAS"
        ; crown: 160 open tiles, 14 landmarks
        .word $000,$000,$242,$266,$2fe,$000,$3fc,$000,$36c,$000,$000
        .byte 10,$98,$72
        .text " CROWN  "
        ; smile: 188 open tiles, 16 landmarks
        .word $000,$000,$060,$060,$000,$202,$006,$00c,$3f0,$000,$000
        .byte 2,$97,$1b
        .text " SMILE  "
        ; forest: 146 open tiles, 14 landmarks
        .word $000,$000,$084,$1ce,$084,$230,$378,$330,$303,$397,$007
        .byte 8,$28,$79
        .text " FOREST "
        ; robot: 152 open tiles, 16 landmarks
        .word $000,$000,$3c0,$040,$34e,$002,$3f2,$3f0,$3f2,$060,$000
        .byte 4,$bc,$76
        .text " ROBOT  "
        ; spiral: 166 open tiles, 16 landmarks
        .word $000,$000,$1fc,$004,$3e4,$024,$320,$024,$1e4,$004,$000
        .byte 3,$6e,$14
        .text " SPIRAL "
        ; bridges: 160 open tiles, 16 landmarks
        .word $000,$000,$3ef,$000,$060,$37b,$060,$000,$3ef,$000,$000
        .byte 6,$98,$f6
        .text "BRIDGES "
        ; stairs: 166 open tiles, 12 landmarks
        .word $000,$000,$1c0,$070,$21c,$384,$070,$21c,$380,$070,$000
        .byte 0,$6e,$fb
        .text " STAIRS "
        ; beehive: 176 open tiles, 12 landmarks
        .word $000,$000,$0cc,$212,$212,$0c8,$120,$120,$04c,$00c,$000
        .byte 7,$97,$19
        .text "BEEHIVE "
        ; anchor: 168 open tiles, 18 landmarks
        .word $000,$000,$300,$300,$3e0,$200,$204,$20e,$20c,$3f8,$000
        .byte 0,$be,$16
        .text " ANCHOR "
        ; moth: 164 open tiles, 16 landmarks
        .word $000,$000,$09e,$132,$222,$232,$000,$21c,$304,$23c,$000
        .byte 7,$4a,$19
        .text "  MOTH  "
        ; dungeon: 160 open tiles, 12 landmarks
        .word $000,$000,$3bc,$0a4,$084,$0a0,$02e,$3a0,$00a,$3aa,$000
        .byte 1,$bc,$8b
        .text "DUNGEON "
        ; harbour: 156 open tiles, 16 landmarks
        .word $000,$000,$3aa,$02a,$32a,$200,$2fc,$000,$32a,$32a,$000
        .byte 13,$63,$16
        .text "HARBOUR "
        ; atoll: 174 open tiles, 16 landmarks
        .word $000,$000,$1f0,$00c,$0c4,$2c0,$0c4,$00c,$1f0,$000,$000
        .byte 13,$28,$76
        .text " ATOLL  "
        ; chips: 128 open tiles, 12 landmarks
        .word $000,$000,$1fc,$3fe,$1fc,$000,$1fc,$3fe,$1fc,$000,$000
        .byte 9,$63,$1b
        .text " CHIPS  "
        ; dragon: 144 open tiles, 14 landmarks
        .word $000,$000,$206,$31c,$3f8,$3e2,$38e,$312,$230,$066,$000
        .byte 10,$2a,$79
        .text " DRAGON "
        ; finale: 140 open tiles, 10 landmarks
        .word $000,$000,$332,$278,$0fc,$1fe,$0fc,$278,$332,$000,$000
        .byte 5,$4e,$72
        .text " FINALE "
arenaCount      = 40
