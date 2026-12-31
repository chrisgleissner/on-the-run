; Printed by art/layouts.py, which also checks every layout. A record holds eleven rows (bit 0 is the
; left edge), the wall pattern of four cells, the dark and the light shade, and the name.
allLayouts
        ; brackets: riveted blocks, 202 open tiles, 18 landmarks
        .word $000,$000,$018,$008,$100,$100,$100,$008,$018,$000,$000
        .byte $ff,$fc,$ff,$fc,$cf,$cc,$ff,$fc,$ff,$fc,$ff,$fc,$ff,$fc,$ff,$fc
        .byte $ff,$fc,$ff,$fc,$ff,$fc,$ff,$fc,$cf,$cc,$ff,$fc,$ff,$fc,$00,$00
        .byte 11,12
        .text "BRACKETS"
        ; gates: bricks, 184 open tiles, 18 landmarks
        .word $000,$000,$33c,$000,$060,$300,$060,$000,$33c,$000,$000
        .byte $ff,$fc,$ff,$fc,$ff,$fc,$00,$00,$fc,$ff,$fc,$ff,$fc,$ff,$00,$00
        .byte $ff,$fc,$ff,$fc,$ff,$fc,$00,$00,$fc,$ff,$fc,$ff,$fc,$ff,$00,$00
        .byte 6,14
        .text " GATES  "
        ; rooms: planks, 174 open tiles, 18 landmarks
        .word $000,$000,$39c,$004,$264,$200,$264,$004,$39c,$000,$000
        .byte $ff,$ff,$ff,$ff,$fc,$3f,$ff,$ff,$00,$00,$ff,$ff,$ff,$ff,$ff,$ff
        .byte $ff,$ff,$00,$00,$ff,$ff,$ff,$ff,$c3,$ff,$ff,$ff,$ff,$ff,$00,$00
        .byte 9,8
        .text " ROOMS  "
        ; columns: fluted stone, 186 open tiles, 18 landmarks
        .word $000,$000,$08c,$08c,$080,$230,$080,$08c,$08c,$000,$000
        .byte $ff,$ff,$ff,$ff,$00,$00,$f3,$cf,$f3,$cf,$f3,$cf,$f3,$cf,$f3,$cf
        .byte $f3,$cf,$f3,$cf,$f3,$cf,$f3,$cf,$f3,$cf,$00,$00,$ff,$ff,$ff,$ff
        .byte 11,15
        .text "COLUMNS "
        ; maze: hollow plates, 170 open tiles, 14 landmarks
        .word $000,$000,$2dc,$004,$2b0,$094,$2b0,$004,$2dc,$000,$000
        .byte $3f,$fc,$ff,$ff,$f3,$cf,$ff,$ff,$ff,$ff,$fc,$3f,$f0,$0f,$f0,$0f
        .byte $f0,$0f,$f0,$0f,$fc,$3f,$ff,$ff,$ff,$ff,$f3,$cf,$ff,$ff,$3f,$fc
        .byte 2,10
        .text "  MAZE  "
        ; islands: pebbles, 200 open tiles, 18 landmarks
        .word $000,$000,$008,$080,$022,$208,$022,$080,$008,$000,$000
        .byte $0f,$f0,$3f,$fc,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$3f,$fc,$0f,$f0
        .byte $0f,$f0,$3f,$fc,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$3f,$fc,$0f,$f0
        .byte 6,3
        .text "ISLANDS "
        ; castle: ashlar with slits, 170 open tiles, 12 landmarks
        .word $000,$000,$154,$1fc,$004,$3c4,$004,$1fc,$000,$000,$000
        .byte $ff,$ff,$ff,$ff,$fc,$3f,$fc,$3f,$fc,$3f,$fc,$3f,$ff,$ff,$00,$00
        .byte $ff,$3f,$ff,$3f,$ff,$3f,$00,$00,$cf,$ff,$cf,$ff,$cf,$ff,$00,$00
        .byte 12,15
        .text " CASTLE "
        ; tunnels: pipes, 152 open tiles, 16 landmarks
        .word $000,$000,$1fe,$000,$3f7,$000,$1fe,$000,$3f7,$000,$000
        .byte $00,$00,$ff,$ff,$ff,$ff,$00,$00,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff
        .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$00,$00,$ff,$ff,$ff,$ff,$00,$00
        .byte 9,10
        .text "TUNNELS "
        ; skull: bones, 172 open tiles, 16 landmarks
        .word $000,$000,$3f0,$018,$0c8,$0c8,$208,$018,$2a0,$2a0,$000
        .byte $f0,$0f,$fc,$3f,$ff,$ff,$3f,$fc,$0f,$f0,$0f,$f0,$0f,$f0,$0f,$f0
        .byte $0f,$f0,$0f,$f0,$0f,$f0,$0f,$f0,$3f,$fc,$ff,$ff,$fc,$3f,$f0,$0f
        .byte 8,1
        .text " SKULL  "
        ; arrows: chevrons, 192 open tiles, 18 landmarks
        .word $000,$000,$042,$084,$108,$210,$108,$084,$042,$000,$000
        .byte $c0,$03,$f0,$0f,$fc,$3f,$ff,$ff,$3f,$fc,$0f,$f0,$c3,$c3,$f0,$0f
        .byte $fc,$3f,$ff,$ff,$3f,$fc,$0f,$f0,$c3,$c3,$f0,$0f,$fc,$3f,$ff,$ff
        .byte 2,8
        .text " ARROWS "
        ; city: lit windows, 136 open tiles, 14 landmarks
        .word $000,$000,$3b6,$3b6,$000,$3b6,$3b6,$000,$3b6,$3b6,$000
        .byte $ff,$ff,$c3,$c3,$c3,$c3,$ff,$ff,$ff,$ff,$c3,$c3,$c3,$c3,$ff,$ff
        .byte $ff,$ff,$c3,$c3,$c3,$c3,$ff,$ff,$ff,$ff,$c3,$c3,$c3,$c3,$ff,$ff
        .byte 6,15
        .text "  CITY  "
        ; diamond: facets, 190 open tiles, 12 landmarks
        .word $000,$000,$180,$060,$018,$304,$018,$060,$180,$000,$000
        .byte $03,$c0,$0f,$f0,$3f,$3c,$3c,$fc,$ff,$ff,$f3,$ff,$cf,$ff,$ff,$ff
        .byte $ff,$ff,$ff,$f3,$ff,$cf,$ff,$ff,$3f,$3c,$3c,$fc,$0f,$f0,$03,$c0
        .byte 14,1
        .text "DIAMOND "
        ; zigzag: waves, 172 open tiles, 16 landmarks
        .word $000,$000,$03e,$1c0,$000,$1f0,$00e,$000,$03e,$1c0,$000
        .byte $f0,$0f,$3c,$3c,$0f,$f0,$c3,$c3,$f0,$0f,$3c,$3c,$0f,$f0,$c3,$c3
        .byte $f0,$0f,$3c,$3c,$0f,$f0,$c3,$c3,$f0,$0f,$3c,$3c,$0f,$f0,$c3,$c3
        .byte 11,3
        .text " ZIGZAG "
        ; temple: greek key, 164 open tiles, 14 landmarks
        .word $000,$000,$200,$3c0,$3f8,$000,$2a8,$2a8,$000,$3fc,$000
        .byte $ff,$ff,$c0,$03,$cf,$f3,$cc,$33,$cc,$f3,$cc,$03,$cf,$ff,$00,$00
        .byte $ff,$ff,$c0,$03,$cf,$f3,$cc,$33,$cc,$f3,$cc,$03,$cf,$ff,$00,$00
        .byte 9,15
        .text " TEMPLE "
        ; pillars: studs, 180 open tiles, 18 landmarks
        .word $000,$000,$2aa,$000,$2aa,$000,$2aa,$000,$2aa,$000,$000
        .byte $00,$00,$3f,$fc,$30,$0c,$33,$cc,$33,$cc,$30,$0c,$3f,$fc,$00,$00
        .byte $00,$00,$3f,$fc,$30,$0c,$33,$cc,$33,$cc,$30,$0c,$3f,$fc,$00,$00
        .byte 2,12
        .text "PILLARS "
        ; cross: woven bands, 188 open tiles, 16 landmarks
        .word $000,$000,$200,$200,$208,$3fc,$208,$200,$200,$000,$000
        .byte $fc,$fc,$fc,$fc,$fc,$fc,$00,$00,$cf,$cf,$cf,$cf,$cf,$cf,$00,$00
        .byte $fc,$fc,$fc,$fc,$fc,$fc,$00,$00,$cf,$cf,$cf,$cf,$cf,$cf,$00,$00
        .byte 4,14
        .text " CROSS  "
        ; lanes: hedge, 184 open tiles, 14 landmarks
        .word $000,$000,$124,$124,$124,$000,$124,$124,$124,$000,$000
        .byte $cf,$3f,$3f,$f3,$fc,$ff,$f3,$f3,$ff,$fc,$3c,$ff,$ff,$cf,$cf,$ff
        .byte $fc,$f3,$3f,$ff,$f3,$cf,$ff,$fc,$cf,$cf,$fc,$ff,$3f,$f3,$f3,$cf
        .byte 11,8
        .text " LANES  "
        ; sands: dunes, 158 open tiles, 12 landmarks
        .word $000,$000,$1fc,$0f8,$070,$020,$070,$0f8,$1fc,$000,$000
        .byte $cc,$cc,$ff,$ff,$33,$33,$ff,$ff,$ff,$ff,$c0,$ff,$0c,$00,$ff,$cf
        .byte $ff,$ff,$ff,$ff,$f0,$3f,$03,$00,$ff,$f3,$ff,$ff,$33,$33,$cc,$cc
        .byte 9,12
        .text " SANDS  "
        ; vault: steel mesh, 160 open tiles, 14 landmarks
        .word $000,$000,$3ce,$002,$272,$010,$310,$272,$002,$3ce,$000
        .byte $c0,$03,$30,$0c,$0c,$30,$03,$c0,$03,$c0,$0c,$30,$30,$0c,$c0,$03
        .byte $c0,$03,$30,$0c,$0c,$30,$03,$c0,$03,$c0,$0c,$30,$30,$0c,$c0,$03
        .byte 6,12
        .text " VAULT  "
        ; wings: feathers, 164 open tiles, 14 landmarks
        .word $000,$000,$07e,$27c,$278,$270,$060,$240,$200,$204,$000
        .byte $fc,$00,$ff,$c0,$ff,$fc,$00,$00,$ff,$00,$ff,$f0,$ff,$ff,$00,$00
        .byte $fc,$00,$ff,$c0,$ff,$fc,$00,$00,$ff,$00,$ff,$f0,$ff,$ff,$00,$00
        .byte 2,15
        .text " WINGS  "
layoutCount     = 20
