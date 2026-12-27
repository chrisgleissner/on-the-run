; ON THE RUN
; Two serpents, two halves of the screen, one hunt. (c) 1991-2026 C. Gleissner
; 64tass.
        .cpu "6502"
        .enc "caps"             ; screen codes
        .cdef " ?",$20
        .cdef "@Z",0

GRID    = $1e                   ; two characters, one for each half
GOLD    = $5a       ; diamond
MINE    = $56       ; cross
SCREEN  = $0400
CHARS   = $0800
XMIN    = 12                    ; positions: x in steps of 2 pixels
XMAX    = 160
YMIN    = 58
YMAX    = 125
GAP     = 5                     ; steps between two body parts
SPRINT  = 63

        * = $02
frame   .fill 1
state   .fill 1                 ; 0 title, 1 game, 2 result
hunter  .fill 1                 ; 0 or 1
px      .fill 2
py      .fill 2
hidx    .fill 2                 ; newest entry of the path
hd      .fill 2                 ; direction of the head
acc     .fill 2
en      .fill 2                 ; sprint energy
cpu     .fill 2
pend    .fill 2                 ; points still to be added
loss    .fill 2                 ; points still to be taken
speed   .fill 1
heat    .fill 1
grace   .fill 1
tick    .fill 1
d0      .fill 1                 ; distance between the heads
pfrac   .fill 1
ITEMS   = 2           ; even: gold, odd: mine
ix      .fill ITEMS
iy      .fill ITEMS
tx      .fill 1
ty      .fill 1
joy     .fill 1
t       .fill 1
u       .fill 1
msb     .fill 1
wrow    .fill 1
seed    .fill 1
wait    .fill 1
cnt     .fill 1
bt      .fill 1
bf      .fill 1
sf      .fill 1
sd      .fill 1
sl      .fill 1
p1      .fill 2
p2      .fill 2
hx      .fill 2
hy      .fill 2
buf     .fill 40                ; per half: 16 positions, msb, pointer, 2 colours

        * = $2000
sprites .binary "../build/sprites-2k.bin"

start   sei
        jsr $e544               ; clear; also fills the line table at $d9
        ldx #$33
        stx $01
        ldx #0
-       lda $d000,x
        sta CHARS,x
        lda $d100,x
        sta CHARS+$100,x
        lda $d200,x
        sta CHARS+$200,x
        lda $d400,x             ; reversed characters for the bars
        sta CHARS+$400,x
        lda $d500,x
        sta CHARS+$500,x
        inx
        bne -
        lda #$37
        sta $01
        ldx #$2e
-       lda vic,x
        sta $d000,x
        dex
        bpl -
        ldx #6                  ; body pointers
-       lda bodies,x
        sta SCREEN+$3f9,x
        dex
        bpl -
        ldx #$18
-       lda sid,x
        sta $d400,x
        dex
        bpl -
        ldx #39
-       lda row0,x
        sta SCREEN,x
        lda row24,x
        sta SCREEN+24*40,x
        lda #1
        sta $d800,x
        sta $d800+24*40,x
        dex
        bpl -
        ldy #0                  ; title, with a demonstration
        ldx #1
        stx cpu
        stx cpu+1
        jsr newgame

; ---------------------------------------------------------------- main loop
main    ldx #20
        lda #147
        jsr zone                ; lower half
        ldx #0
        lda #243
        jsr zone                ; upper half
        inc frame
        lda state
        cmp #1
        beq play
        ; title or result: fire starts a game
        lda wait
        beq +
        dec wait
        bne ready
+
        ldx #1
-       lda $dc00,x
        and #$10
        beq begin
        dex
        bpl -
ready   lda state
        bne main
        beq play
begin
        txa                     ; port 2: against the computer, port 1: two players
        eor #1
        sta cpu+1
        ldx #0
        stx cpu
        ldy #1
        jsr newgame
        jmp main

play    ldx #1
-       jsr player
        jsr build
        dex
        bpl -
        jsr hunt
        jsr items
        jsr paint
        jsr clock
        jsr points
        jsr sound
        jmp main

; ---------------------------------------------------------------- new game
newgame sty state
        ldx #hy-hunter          ; clear all game variables except cpu
-       lda #0
        cpx #cpu-hunter
        beq +
        cpx #cpu-hunter+1
        beq +
        sta hunter,x
+       dex
        bpl -
        lda #$a4
        sta speed
        lda #50
        sta tick
        ldx #0                  ; status line: title or game
        tya
        beq +
        ldx #40
+       jsr msg
        ; fill both halves with the grid
        ldx #23
-       ldy #39
        jsr line
        lda #GRID
        cpx #12
        beq _n
        bcc +
        lda #GRID+1
+
-       sta (p1),y
        dey
        bpl -
_n      dex
        bne --
        ldx #2
        lda #"0"
-       sta SCREEN+10,x
        sta SCREEN+24*40+10,x
        dex
        bpl -
        inc hunter
        lda #90
        sta grace
        ldx #1
-       lda startx,x
        sta px,x
        lda #92
        sta py,x
        lda #3
        sta hd,x
        ldy #0                  ; lay out the body behind the head
        jsr path
-       tya
        clc
        adc px,x
        sta (hx),y
        lda py,x
        sta (hy),y
        iny
        bne -
        jsr place
        dex
        bpl --
        rts

; ---------------------------------------------------------------- one half on the screen
; >= and not =: with 8 sprites on it, line 147 leaves too few cycles to be seen for sure
zone
        cmp $d012
        beq _go
        bcs zone
_go
        ldy #0
-       lda buf,x
        sta $d000,y
        inx
        iny
        cpy #17
        bne -
        lda buf,x
        sta SCREEN+$3f8
        lda buf+1,x
        sta $d025
        lda buf+2,x
        sta $d026
        rts

; ---------------------------------------------------------------- player X
player  lda grace               ; after a catch the new hunter has to wait
        beq +
        cpx hunter
        beq pout
+       lda cpu,x
        bne ai
        lda $dc00,x
go      sta joy
        and #$10
        bne _rest
        lda en,x
        beq _norm
        dec en,x
        jsr step
        jmp _norm
_rest   lda frame
        lsr
        bcs _norm
        lda en,x
        cmp #SPRINT
        bcs _norm
        inc en,x
_norm
        lda acc,x
        clc
        adc speed
        sta acc,x
        bcs step
pout    rts

step    lda joy
        sta u
        ldy #0
_l      lsr u
        bcs _n
        sty hd,x
        txa
        pha
        cpy #2
        bcs +
        inx                     ; up and down change py
        inx
+       lda px,x
        cmp limit,y
        beq +
        clc
        adc delta,y
        sta px,x
+       pla
        tax
_n      iny
        cpy #4
        bne _l
        lda joy
        and #$0f
        cmp #$0f
        beq +
        inc hidx,x
        jsr path
        ldy hidx,x
        lda px,x
        sta (hx),y
        lda py,x
        sta (hy),y
+       rts

path    txa
        ora #$c0
        sta hx+1
        ora #$02
        sta hy+1
        rts

; the computer: hunts, runs to the far corner, or collects gold
ai      lda frame
        and #3
        beq pout
        cpx hunter
        beq _chase
        ldy #0
        lda d0
        cmp #34
        bcs _gold
        txa
        eor #1
        tay
        lda px,y
        cmp #86
        lda #XMAX
        bcc +
        lda #XMIN
+       sta tx
        lda py,y
        cmp #91
        lda #YMAX
        bcc +
        lda #YMIN
+       bne _ty
_gold   lda ix
        sta tx
        lda iy
        bne _ty
_chase  txa
        eor #1
        tay
        lda px,y
        sta tx
        lda py,y
_ty     sta ty
        ldy #$ff
        lda px,x
        cmp tx
        beq +
        ldy #$fb
        bcs +
        ldy #$f7
+       sty joy
        lda py,x
        cmp ty
        beq _go
        lda #$fe
        bcs +
        lda #$fd
+       and joy
        sta joy
_go     lda frame               ; sprints now and then
        and #$60
        cmp #$60
        lda joy
        bcc +
        and #$ef
+       jmp go

; ---------------------------------------------------------------- sprite data of half X
build   jsr path
        lda hidx,x
        sec
        sbc #7*GAP
        sta t
        stx u
        lda #8
        sta cnt
        ldy ends,x
_l      sty joy
        ldy t
        lda (hx),y
        pha
        lda (hy),y
        clc
        adc offs,x
        ldy joy
        sta buf-1,y
        pla
        asl
        sta buf-2,y
        rol msb
        lda t
        clc
        adc #GAP
        sta t
        dey
        dey
        dec cnt
        bne _l
        lda msb                 ; Y is now the start of the half
        sta buf+16,y
        lda hd,x
        ora #$80
        sta buf+17,y
        cpx hunter
        beq +
        inx
        inx
+       lda col1,x
        sta buf+18,y
        lda col2,x
        sta buf+19,y
        ldx u
        ; the grid moves against the player
        lda px,x
        and #7
        tay
        lda #1
-       dey
        bmi +
        asl
        bne -
+       sta t
        ldy grids,x
-       tya
        clc
        adc py,x
        and #7
        beq +
        lda t
        bne _s
+       lda #$ff
_s      sta CHARS+GRID*8,y
        iny
        tya
        and #7
        bne -
        rts

; ---------------------------------------------------------------- distance of player X to tx, ty
dst     lda px,x
        sec
        sbc tx
        bcs +
        eor #$ff
        adc #1
+       sta t
        lda py,x
        sec
        sbc ty
        bcs +
        eor #$ff
        adc #1
+       lsr
        clc
        adc t
        rts

; ---------------------------------------------------------------- the hunt
hunt    lda grace
        beq +
        dec grace
+       lda hunter
        eor #1
        tax
        lda px,x
        sta tx
        lda py,x
        sta ty
        jsr path                ; middle of the prey's body
        lda hidx,x
        sec
        sbc #4*GAP
        tay
        ldx hunter
        jsr dst
        sta d0
        lda (hx),y
        sta tx
        lda (hy),y
        sta ty
        jsr dst
        clc
        adc #6
        cmp d0
        bcc +
        lda d0
+       cmp #16
        bcs _far
        ldy grace
        bne _far
        eor #15
        sta t
        asl
        adc #8
        adc pfrac
        sta pfrac
        bcc +
        inc pend,x
+       lda t
        lsr
        lsr
        sec
        adc heat
        sta heat
        bcc _out
        lda #10                 ; caught: change of roles
        jsr reward
        txa
        eor #1
        sta hunter
        tax
        lda #5
        sta loss,x
        lda #60
        sta grace
        lda #0
        sta heat
        ldy #$ff
        lda #22
        bne sfx
_far    lda heat
        beq _out
        lda frame
        lsr
        bcc _out
        dec heat
_out    rts

reward  clc
        adc pend,x
        sta pend,x
        rts

sfx     sta sf
        sty sd
        lda #12
        sta sl
        rts

; ---------------------------------------------------------------- gold and mines
items
        ldy #ITEMS-1
_i      lda ix,y
        sta tx
        lda iy,y
        sta ty
        ldx #1
_p      jsr dst
        cmp #8
        bcs _n
        tya
        pha
        beq _gold
        lda #5
        sta loss,x
        ldy #$ff
        lda #14
        bne +
_gold   lda #5
        jsr reward
        ldy #1
        lda #10
+       jsr sfx
        pla
        tax
        jmp place
_n      dex
        bpl _p
        dey
        bpl _i
_none   rts

place   lda ix,x
        beq +
        lda #GRID
        jsr put
+       jsr rnd
        and #31
        asl
        asl
        adc #24
        sta ix,x
        jsr rnd
        and #$38
        clc
        adc #68
        sta iy,x
        lda chr,x
put     sta t                   ; character for item X in both halves
        stx cnt
        lda ix,x
        sta tx
        lda iy,x
        sta ty
        lda icol,x
        sta u
        jsr pos
        jsr _one
        lda t
        cmp #GRID
        bne +
        inc t
+       txa
        clc
        adc #12
        tax
        jsr _one
        ldx cnt
        rts
_one    jsr line
        lda t
        sta (p1),y
        lda u
        sta (p2),y
        rts

rnd     lda $dc04
        eor $d012
        adc seed
        sta seed
        rts

pos     lda ty                  ; tx, ty to row X, column Y
        sec
        sbc #44
        lsr
        lsr
        lsr
        tax
        lda tx
        sec
        sbc #8
        lsr
        lsr
        tay
        rts

line    lda $ecf0,x             ; address of row X
        sta p1
        sta p2
        lda $d9,x
        and #3
        ora #4
        sta p1+1
        and #3
        ora #$d8
        sta p2+1
        rts

; ---------------------------------------------------------------- colours of the grid
paint   ldx wrow                ; one row per frame: the glow leaves a trail
        inx
        cpx #12
        bcc +
        ldx #1
+       stx wrow
        ldy #0
        jsr _row
        lda wrow
        clc
        adc #12
        tax
        iny
        jsr _row
        ldx #1                  ; in half X, the other player glows
_z      stx cnt
        txa
        eor #1
        tay
        lda px,y
        sta tx
        lda py,y
        sta ty
        lda glowc,x
        cpx hunter
        bne +
        lda glowc+2
+       sta t
        jsr pos
        lda cnt
        beq +
        txa
        clc
        adc #12
        tax
+       dex
        lda #3
        sta joy
-       tya
        pha
        iny
        lda #3
        jsr tint
        pla
        tay
        inx
        dec joy
        bne -
        ldx cnt
        dex
        bpl _z
        rts
_row    lda gridc
        cpy hunter
        beq +
        lda gridc+1
+       sta t
        tya
        pha
        ldy #39
        lda #40
        jsr tint
        pla
        tay
        rts

tint    sta u                   ; row X, from column Y to the left, A characters, colour t
        jsr line
-       lda (p1),y
        and #$fe
        cmp #GRID
        bne +
        lda t
        sta (p2),y
+       dey
        dec u
        bne -
        rts

; ---------------------------------------------------------------- bars and time
clock   lda state
        beq _b
        lda heat
        lsr
        lsr
        lsr
        lsr
        sta t
        ldy #15
-       lda #11
        cpy t
        bcs +
        lda #10
+       sta $d800+12*40+22,y
        dey
        bpl -
_b      ldx #1
_e      lda en,x
        lsr
        lsr
        lsr
        sta t
        lda barlo,x
        sta p2
        lda barhi,x
        sta p2+1
        ldy #7
-       lda #11
        cpy t
        bcs +
        lda #13
+       sta (p2),y
        dey
        bpl -
        dex
        bpl _e
        dec tick
        bne _out
        lda #50
        sta tick
        lda state               ; the title has no clock
        beq _out
        inc speed
        lda hunter
        eor #1
        tax
        inc pend,x              ; a second survived
        ldx #SCREEN+12*40-$0500 ; time
        dec $0500+7,x
        lda $0500+7,x
        cmp #"0"
        bcs +
        lda #"9"
        sta $0500+7,x
        dec $0500+6,x
+       lda $0500+6,x
        ora $0500+7,x
        cmp #"0"
        bne _out
        lda #30                 ; time is up: pay all open points
        sta cnt
-       jsr points
        dec cnt
        bne -
        ldy state
        iny
        sty state
        lda #100
        sta wait
        ldx #80
        jsr msg
        ldx #0
-       lda SCREEN+10,x
        cmp SCREEN+24*40+10,x
        bne +
        inx
        cpx #3
        bne -
        ldx #6                  ; a draw
-       lda draw,x
        sta SCREEN+12*40+3,x
        lda #" "
        sta SCREEN+12*40+10,x
        dex
        bpl -
        rts
+       bcs _out
        inc SCREEN+12*40+10
_out    rts

msg     ldy #0
-       lda texts,x
        sta SCREEN+12*40,y
        lda #1
        sta $d800+12*40,y
        inx
        iny
        cpy #40
        bne -
        rts

; ---------------------------------------------------------------- score
points  ldx #1
_p      lda scorelo,x
        sta p1
        lda scorehi,x
        sta p1+1
        ldy #2
        lda pend,x
        beq _less
        dec pend,x
-       lda (p1),y
        cmp #"9"
        bne +
        lda #"0"
        sta (p1),y
        dey
        bpl -
+       clc
        adc #1
        bne _set
_less   lda loss,x
        beq _n
        dec loss,x
        dey
        dey
        lda (p1),y
        iny
        ora (p1),y
        iny
        ora (p1),y
        cmp #"0"
        beq _n
-       lda (p1),y
        cmp #"0"
        bne +
        lda #"9"
        sta (p1),y
        dey
        bpl -
+       sec
        sbc #1
_set    sta (p1),y
_n      dex
        bpl _p
        rts

; ---------------------------------------------------------------- sound: a low heartbeat and soft effects
sound   lda bf
        cmp #5
        bcc +
        dec bf
        sta $d401
+       lda bt
        beq _beat
        dec bt
        bne _fx
_beat   lda d0
        lsr
        lsr
        adc #12
        sta bt
        lda #13
        sta bf
        lda #$10
        sta $d404
        lda #$11
        sta $d404
_fx     ldx #$40
        lda sl
        beq +
        dec sl
        inx
        lda sf
        clc
        adc sd
        sta sf
        sta $d408
+       stx $d40b
        rts

; ---------------------------------------------------------------- data
vic     .fill 17,0
        .byte $1b,0,0,0,$ff,8,0,$12,0,0,0,$ff,0,0,0,0,0,0,0,0,0,0,0
        .fill 7,0
sid     .byte 0,0,0,0,$10,$09,0
        .byte 0,0,0,8,$40,$0a,0
        .byte 0,0,0,0,0,0,0
        .byte 0,$38,$03,$1f
BODY    = $84
bodies  .byte BODY,BODY,BODY,BODY,BODY+1,BODY+1,BODY+2
limit   .byte YMIN,YMAX,XMIN,XMAX
delta   .byte $ff,1,$ff,1
startx  .byte 60,110
offs    .byte 0,96
ends    .byte 16,36
grids   .byte 0,8
col1    .byte 2,2,14,14
col2    .byte 10,10,3,3
gridc   .byte 9,6
glowc   .byte 2,2,14
chr     .byte GOLD,MINE
icol    .byte 7,5
scorelo .byte <(SCREEN+10),<(SCREEN+970)
scorehi .byte >(SCREEN+10),>(SCREEN+970)
barlo   .byte $1e,$de
barhi   .byte $d8,$db
texts   .text " ON THE RUN 1991-2026   JOY2:1P JOY1:2P "
        .text " TIME 90      CAUGHT  "
        .fill 16,$a0
        .fill 2,$20
        .text "   PLAYER 1 WINS    -    PRESS FIRE     "
draw    .text "  DRAW "
row0    .text " PLAYER 1 000        SPRINT   "
        .fill 8,$a0
        .fill 2,$20
row24   .text " PLAYER 2 000        SPRINT   "
        .fill 8,$a0
        .fill 2,$20
end
