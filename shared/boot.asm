; Loads at $0801 and unpacks the game to $2000. ZX02 decompressor (c) 2022 DMSC, MIT licence.
MOVED   = $7000
ZP      = $f7
offhi   = ZP
src     = ZP+1
dst     = ZP+3
bitr    = ZP+5
pntr    = ZP+6
        * = $0801
        .word +, 1991
        .null $9e, format("%d", begin)
+       .word 0
begin   sei
.if EXT                         ; first move the packed data clear of the game
PAGES   = (>(size - 1)) + 1
        ldx #PAGES
        ldy #0
_from   lda data,y
_to     sta MOVED,y
        iny
        bne _from
        inc _from+2
        inc _to+2
        dex
        bne _from
.endif
        ldy #8
-       ldx ini-1,y
        stx offhi-1,y
        dey
        bne -
        jsr lit
        jmp START
ini     .byte 0
        .word EXT ? MOVED : data, $2000
        .byte $80,$ff,0
lit     inx
        jsr elias
-       lda (src),y
        inc src
        bne +
        inc src+1
+       sta (dst),y
        inc dst
        bne +
        inc dst+1
+       dex
        bne -
        asl bitr
        bcs new
        inx
        jsr elias
copy    lda dst+1
        sbc offhi
        sta pntr+1
_c      ldy dst
        lda (pntr),y
        ldy #0
        sta (dst),y
        inc dst
        bne +
        inc dst+1
        inc pntr+1
+       dex
        bne _c
        asl bitr
        bcc lit
new     inx
        jsr elias
        beq exit
        dex
        txa
        lsr
        sta offhi
        lda (src),y
        inc src
        bne +
        inc src+1
+       ror
        eor #$ff
        sta pntr
        ldx #1
        jsr skip1
        inx
        bcc copy
get     asl bitr
        rol
        tax
elias   asl bitr
        bne skip1
        lda (src),y
        inc src
        bne +
        inc src+1
+       rol
        sta bitr
skip1   txa
        bcs get
exit    rts
data    .binary "../build/game.zx02"
size    = * - data
.if EXT
        .cerror size > $3000, "the packed data would reach the BASIC ROM"
.endif
