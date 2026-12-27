; ---------------------------------------------------------------- extended edition
        .include "../build/music.64tass"
LOGO    = $1d                   ; character of the large title
LOGOW   = 35

setup   ldx #23                 ; characters for gold, mine and title
-       lda glyphs,x
        sta CHARS+GOLD*8,x
        dex
        bpl -
        stx song                ; no song yet
        rts

; A = song: starts it unless it is playing
tune    cmp song
        beq +
        sta song
        ldx #$ff                ; PAL or NTSC from the KERNAL
        jmp sidwave_init
+       rts

; ---------------------------------------------------------------- after newgame
dress   ldx #0                  ; on the title the serpents pass behind the text
        lda state
        bne +
        dex
+       stx $d01b
        tax
        beq _title
        ldx #ITEMS-1
-       jsr place
        dex
        bpl -
        ldx #7                  ; the opponent has a name
_name   lda names,x
        ldy cpu+1
        bne +
        lda row24+1,x
+       sta SCREEN+24*40+1,x
        dex
        bpl _name
        lda #1
        bne tune
_title  ldx #LOGOW*5-1          ; the large title
_l      txa
        ldy #3
-       cmp #LOGOW
        bcc +
        sbc #LOGOW
        iny
        bne -
+       sty u
        tay
        iny
        iny
        lda logo,x
        beq +
        stx cnt
        ldx u
        jsr line
        lda #LOGO
        sta (p1),y
        ldx cnt
+       dex
        cpx #$ff
        bne _l
        ldy #0                  ; texts
_t      ldx lines,y
        beq _done
        stx u
        iny
        lda lines,y
        sta cnt                 ; column
        iny
_c      lda lines,y
        iny
        cmp #$ff
        beq _t
        sty t
        ldx u
        pha
        jsr line
        pla
        ldy cnt
        inc cnt
        sta (p1),y
        lda #15
        sta (p2),y
        ldy t
        bne _c
_done   lda #0
        jsr tune
        jsr wander
        jmp choice

; the computer players of the title follow an invisible point
wander  jsr rnd
        and #$7f
        clc
        adc #20
        sta ix
        jsr rnd
        and #$3f
        clc
        adc #60
        sta iy
        rts

; ---------------------------------------------------------------- menu, Z set = start
menu    lda $dc00
        and $dc01
        and #$1f
        eor #$1f
        tax
        eor held
        stx held
        and held                ; only what is new
        tay
        and #$10
        bne _fire
        tya
        and #3
        beq _no
        ldx state
        bne _back
        ldx mode
        lsr
        bcs _up
        inx
        cpx #4
        bcc _set
        ldx #0
        beq _set
_up     dex
        bpl _set
        ldx #3
_set    stx mode
        jsr choice
_no     lda #1
        rts
_fire   lda #0
        rts
_back   ldy #1                  ; from the result to the title
        sty cpu
        sty cpu+1
        dey
        jsr newgame
        lda #1
        rts

choice  ldx #3                  ; the chosen line is yellow
_r      lda #12
        cpx mode
        bne +
        lda #7
+       sta t
        lda chlo,x
        sta p2
        lda chhi,x
        sta p2+1
        ldy #15
        lda t
-       sta (p2),y
        dey
        bpl -
        dex
        bpl _r
        rts

; ---------------------------------------------------------------- computer plays X
aim     ldy mode
        lda frame
        and pause,y
        cmp skips,y
        bcs +
        rts
+       lda think,x
        beq _new
        dec think,x
        lda px,x                ; target reached: decide at once
        cmp aimx,x
        bne _go
        lda py,x
        cmp aimy,x
        bne _go
_new    lda lazy,y
        sta think,x
        txa
        eor #1
        tay                     ; Y = other player
        cpx hunter
        beq _chase
        lda d0
        cmp #34
        bcs _gold
        lda px,y                ; flee to the far corner
        cmp #86
        lda #XMAX
        bcc +
        lda #XMIN
+       sta aimx,x
        lda py,y
        cmp #91
        lda #YMAX
        bcc _sety
        lda #YMIN
        bne _sety
_chase  lda px,y
        sta aimx,x
        lda py,y
_sety   sta aimy,x
        jmp _go
_gold   lda state               ; gold that is not next to the hunter
        beq _any
        lda px,y
        sta t
        ldy #4
-       lda ix,y
        sec
        sbc t
        bcs +
        eor #$ff
        adc #1
+       cmp #28
        bcs _take
        dey
        dey
        bpl -
_any    ldy #0
_take   lda ix,y
        sta aimx,x
        lda iy,y
        sta aimy,x
_go     ldy #$ff
        lda px,x
        cmp aimx,x
        beq +
        ldy #$fb
        bcs +
        ldy #$f7
+       sty joy
        lda py,x
        cmp aimy,x
        beq _sprint
        lda #$fe
        bcs +
        lda #$fd
+       and joy
        sta joy
_sprint lda mode                ; now and then, never on easy
        beq +
        lda frame
        and #$60
        cmp #$60
        bcc +
        lda joy
        and #$ef
        jmp go
+       lda joy
        jmp go

; ---------------------------------------------------------------- once a second
second  lda state
        bne _on
        jmp wander
_on
        lda hunger              ; faster with every second without a catch
        clc
        adc #4
        bcs _full
        sta hunger
_full   inc secs
        lda secs
        cmp #18
        bne +
        lda #0
        sta secs
        lda stage
        cmp #4
        beq +
        inc stage
        inc SCREEN+12*40+11
        lda #19
        sta wx
        lda #6
        sta wy
        lda #1
        sta wr
+       rts

finish  lda #2
        jmp tune

second2 lda cpu+1               ; the lower player has won
        bne +
        inc SCREEN+12*40+10
        rts
+       ldx #7
-       lda names,x
        sta SCREEN+12*40+3,x
        dex
        bpl -
        rts

; ---------------------------------------------------------------- grid of half X, moved against the player
weave   lda px,x
        and #7
        sta t
        lda stage
        asl
        asl
        asl
        sta u
        stx cnt
        ldy grids,x
_l      ldx cnt
        tya
        clc
        adc py,x
        and #7
        ora u
        tax
        lda patterns,x
        ldx t
        beq +
-       asl
        adc #0
        dex
        bne -
+       sta CHARS+GRID*8,y
        iny
        tya
        and #7
        bne _l
        ldx cnt
        rts

; ---------------------------------------------------------------- shock wave from player X
burst   lda px,x
        sta tx
        lda py,x
        sta ty
        jsr pos
        stx wy
        sty wx
        lda #1
        sta wr
        rts

ring    lda #7
        sta t
        lda frame               ; one half per frame
        and #1
        beq +
        lda #12
+       sta joy
        lda wx
        clc
        adc wr
        cmp #40
        bcc +
        lda #39
+       sta we                  ; right end
        lda wx
        sec
        sbc wr
        bcs +
        lda #0
+       sta wl                ; left end
        lda #11
        sta cnt
_r      lda cnt
        sec
        sbc wy
        bcs +
        eor #$ff
        adc #1
+       cmp wr
        beq _span
        bcs _next
        jsr _row                ; two single cells
        ldy we
        lda #1
        jsr tint
        jsr _row
        ldy wl
        lda #1
        jsr tint
        jmp _next
_span   jsr _row
        ldy we
        tya
        sec
        sbc wl
        clc
        adc #1
        jsr tint
_next   dec cnt
        bne _r
        inc wr
        lda wr
        cmp #30
        bcc +
        lda #0
        sta wr
+       rts
_row    lda cnt
        clc
        adc joy
        tax
        rts

; ---------------------------------------------------------------- every frame
effects lda wr
        beq +
        jsr ring
+       lda frame               ; gold glitters
        and #$1f
        lsr
        lsr
        tax
        lda glint,x
        ldx #1
-       sta CHARS+GOLD*8+3,x
        dex
        bpl -
        lda frame               ; mines pulse
        and #$10
        beq +
        lda #$18
+       sta CHARS+MINE*8
        sta CHARS+MINE*8+7
        lda state
        beq _title
        lda frame               ; names of the roles
        and #1
        tax
        tay
        lda barlo,x
        sec
        sbc #16
        sta p1
        sta p2
        lda barhi,x
        sta p2+1
        and #3
        ora #4
        sta p1+1
        cpy hunter
        php
        ldx #5
        plp
        beq +
        ldx #11
+       ldy #5
-       lda roles,x
        sta (p1),y
        lda rolec,x
        sta (p2),y
        dex
        dey
        bpl -
        ldx #1                  ; a breath of air when a sprint begins
-       lda en,x
        cmp was,x
        sta was,x
        bcs +
        lda frame
        and #15
        bne +
        lda #sidwave_fx_sprint
        jsr sfx
+       dex
        bpl -
        lda bt                  ; heartbeat when the hunter is close
        beq +
        dec bt
        rts
+       lda d0
        cmp #44
        bcs +
        lsr
        adc #12
        sta bt
        lda #sidwave_fx_beat
        jmp sfx
+       rts
_title  lda frame               ; colours run through the large title, one row per frame
        ldx #3
-       cmp #5
        bcc +
        sbc #5
        bcs -
+       adc #3
        tax
        jsr line
        lda frame
        lsr
        lsr
        sta u
        ldy #37
-       lda (p1),y
        cmp #LOGO
        bne +
        tya
        lsr
        adc u
        and #15
        tax
        lda shine,x
        sta (p2),y
+       dey
        bpl -
        rts

; ---------------------------------------------------------------- data
heads   .byte $ff,$ff,$ff,$ff,$ff,7,6,$ff,$ff,5,4,$ff,$ff,$ff,$ff,$ff
glyphs  .byte $10,$38,$7c,$fe,$fe,$7c,$38,$10
        .byte $18,$5a,$3c,$ff,$ff,$3c,$5a,$18
        .byte $fe,$fe,$fe,$fe,$fe,$fe,$fe,$00
glint   .byte $fe,$fe,$fe,$fe,$ce,$e6,$f2,$fe
patterns .byte $ff,$01,$01,$01,$01,$01,$01,$01
        .byte $00,$00,$18,$3c,$3c,$18,$00,$00
        .byte $ff,$01,$01,$01,$ff,$10,$10,$10
        .byte $81,$42,$24,$18,$18,$24,$42,$81
        .byte $18,$3c,$66,$c3,$81,$00,$00,$00
pause   .byte 7,3,15,15         ; the easier, the more often it hesitates:
skips   .byte 3,1,1,1           ; easy 3 of 8 frames, medium 1 of 4, hard 1 of 16
lazy    .byte 44,20,8,8         ; frames between decisions
huntc   .byte 9,2,9,2,8
preyc   .byte 6,6,11,6,14
chhi    .byte $da,$da,$da,$db
chlo    .byte <($d800+16*40+13),<($d800+17*40+13),<($d800+18*40+13),<($d800+19*40+13)
shine   .byte 6,6,14,14,3,3,1,1,3,3,14,14,6,6,4,4
roles   .text "HUNTERPREY  "
rolec   .byte 10,10,10,10,10,10,14,14,14,14,14,14
names   .text "COMPUTER"
lines   .byte 14,8
        .text "1991-2026  C. GLEISSNER"
        .byte $ff,16,13
        .text "1 PLAYER, EASY"
        .byte $ff,17,13
        .text "1 PLAYER, MEDIUM"
        .byte $ff,18,13
        .text "1 PLAYER, HARD"
        .byte $ff,19,13
        .text "2 PLAYERS"
        .byte $ff,21,3
        .text "HUNTER: STAY ON YOUR PREY, CATCH IT"
        .byte $ff,22,3
        .text "PREY:   RUN, AND GRAB THE GOLD     "
        .byte $ff,23,3
        .text "FIRE:   SPRINT    MINES HURT       "
        .byte $ff,0
        .include "logo.asm"
        .cerror * > $4000, "code runs into the music"
        * = $4000
        .binary "../build/music.bin"
