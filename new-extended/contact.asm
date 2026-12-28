; Resolve head tags before tail bites.
; Use visible pixel contact to decide whether to walk the runner’s trail ring.

; Check head silhouettes first, then attempt a body bite.
; In: both heads and current chaser. Out: role swap or queued tail cut on contact.
; Clobbers: A, X, Y.
checkContact    ldx chaser
                txa
                eor #1
                tay
                sty runnerIndex
                lda playerX,y
                sec
                sbc playerX,x
                sta headDeltaX
                clc
                adc #headTagRadiusX
                cmp #2*headTagRadiusX+1
                bcs _checkBody
                lda playerY,y
                sec
                sbc playerY,x
                asl
                sta headDeltaY
                clc
                adc #headTagRadiusY
                cmp #2*headTagRadiusY+1
                bcs _checkBody
                ldx #headFirstOpaqueLine
_compareOutlines
                txa
                sec
                sbc headDeltaY
                cmp #spriteHeight
                bcs _nextSpriteLine
                tay
                lda headOutlineLeft,y
                cmp #headOutlineEmpty
                beq _nextSpriteLine
                clc
                adc headDeltaX
                eor #signedByteBias           ; Bias signed edges for unsigned comparison.
                sta outlineEdge
                lda headOutlineRight,x
                eor #signedByteBias           ; Bias signed edges for unsigned comparison.
                cmp outlineEdge
                bcc _nextSpriteLine
                lda headOutlineRight,y
                clc
                adc headDeltaX
                eor #signedByteBias           ; Bias signed edges for unsigned comparison.
                sta outlineEdge
                lda headOutlineLeft,x
                eor #signedByteBias           ; Bias signed edges for unsigned comparison.
                cmp outlineEdge
                bcc swapRoles
                beq swapRoles
_nextSpriteLine
                inx
                cpx #headOpaqueLineEnd
                bne _compareOutlines
_checkBody      lda #1
                sta tagArmed
                lda headStart
                bne _returnFromContact
                lda cutCount
                bne _returnFromContact
                jsr bitmapContact
                bcc _returnFromContact
                jmp findBite
_returnFromContact
                rts

; Contact must end during the lead before another tag can count.
swapRoles       lda headStart
                bne _disarm
                lda tagArmed
                beq _done
                lda runnerIndex
                sta chaser
                lda #tagHeadStart
                sta headStart
                lda #1
                sta tagNotice
                jsr startTagSound
_disarm         lda #0
                sta tagArmed
_done           rts

; Scan only occupied head pairs. The two lines of a bitmap pair row are
; identical, so the outline of either sprite line can make contact.

; Test occupied head pixel pairs against the runner's bitmap ink.
; In: chaser position and bitmap. Out: carry set if runner ink is touched.
; Clobbers: A, X, Y.
bitmapContact
                ldx chaser
                lda #firstPlayerInkMask
                cpx #1
                beq +
                lda #secondPlayerInkMask
+               sta runnerInk
                lda playerY,x
                sec
                sbc #headBiteFirstPairRow
                sta biteRow
                lda #0
                sta biteLine
_row            ldy biteRow
                lda bitmapLow,y
                sta bitmapPointer
                lda bitmapHigh,y
                sta bitmapPointer+1
                ldx chaser
                ldy biteLine
                lda headPairLeft,y
                clc
                adc playerX,x
                sta biteColumn
                lda headPairRight,y
                clc
                adc playerX,x
                sta biteRightColumn
                and #pairInByteMask
                tay
                lda rightPairs,y
                and runnerInk
                sta biteLastMask
                lda biteColumn
                and #pairInByteMask
                tay
                lda leftPairs,y
                and runnerInk
                sta biteMask
                lda biteRightColumn
                and #pairByteStartMask
                sta biteRightColumn
                lda biteColumn
                and #pairByteStartMask
                sta biteColumn
_testBitmapCell
                cmp biteRightColumn
                bne _selectBitmapByte
                lda biteMask
                and biteLastMask
                sta biteMask
                lda biteColumn
_selectBitmapByte
                asl
                tay
                bcc _readBitmapByte
                inc bitmapPointer+1
                lda (bitmapPointer),y
                dec bitmapPointer+1
                jmp _colour
_readBitmapByte
                lda (bitmapPointer),y
_colour         tax
                lda bodyPairs,x
                and biteMask
                bne _touch
                lda runnerInk
                sta biteMask
                lda biteColumn
                cmp biteRightColumn
                beq _nextRow
                clc
                adc #pairsPerByte
                sta biteColumn
                jmp _testBitmapCell
_nextRow
                inc biteRow
                inc biteLine
                lda biteLine
                cmp #headBitePairRows
                beq +
                jmp _row
+               clc
                rts
_touch          sec
                rts

; Only a confirmed pixel touch needs a ring walk. Test newest first, so
; overlapping turns are cut at the segment nearest the runner's head.

; Find the newest overlapping eligible segment and transfer the severed tail.
; In: runner index and confirmed bitmap touch. Out: updated lengths, points and erase queue.
; Clobbers: A, X, Y.
findBite
                ldx runnerIndex
                lda visibleLength,x
                cmp #minimumLength+1
                bcc _returnFromContact
                ldy trailHead,x
                lda #0
                sta biteAge
_segment
                sty biteIndex
                lda biteAge
                cmp #minimumLength
                bcc _older
                lda trailY,y
                ldx chaser
                sec
                sbc playerY,x
                clc
                adc #biteSearchRadiusY
                cmp #2*biteSearchRadiusY+1
                bcs _older
                tax
                lda trailX,y
                ldy chaser
                sec
                sbc playerX,y
                clc
                adc biteLeft,x
                cmp biteWidth,x
                ldx runnerIndex
                ldy biteIndex
                bcc _cut
_older          ldx runnerIndex
                dey
                tya
                and #trailMask
                ora trailOwner,x
                tay
                inc biteAge
                lda biteAge
                cmp visibleLength,x
                bcc _segment
_returnFromContact
                rts
_cut            ldx runnerIndex
                lda trailTail,x
                sta cutTail
                stx cutPlayer
                jsr nextTrailIndex
                sty trailTail,x
                lda visibleLength,x
                sec
                sbc biteAge
                sta cutCount
                lda biteAge
                sta visibleLength,x
                lda serpentLength,x
                sec
                sbc cutCount
                sta serpentLength,x
                ldx chaser
                lda cutCount
                jsr growSerpent
        ; Keep a long cut from dominating a 90-second score, while
        ; transferring every severed segment.
                lda cutCount
                cmp #bitePointLimit+1
                bcc +
                lda #bitePointLimit
+               sta lastBiteAward
                jsr addScore
                inc biteCount
                rts

headPairLeft .char 0,-2,-3,-3,-3,-3,-2,-1
headPairRight .byte 0,2,3,3,3,3,2,1
biteLeft .char 0,2,3,4,4,4,4,3,2,1,-1
biteWidth .byte 2,6,8,10,10,10,10,8,6,4,0
leftPairs  .byte $ff,$3f,$0f,$03
rightPairs .byte $c0,$f0,$fc,$ff
; A wall has both bits set, so remove equal-bit pairs before masking by owner.
bodyPairs .for pattern := 0, pattern < 256, pattern += 1
        .byte pattern & (pattern ^ (((pattern & $55) << 1) | ((pattern & $aa) >> 1)))
        .endfor
runnerIndex   .byte 0
biteAge  .byte 0
biteRow  .byte 0
biteLine .byte 0
biteColumn .byte 0
biteRightColumn .byte 0
biteMask .byte 0
biteLastMask .byte 0
runnerInk .byte 0
biteIndex .byte 0
lastBiteAward .byte 0
