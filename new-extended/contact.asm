; Resolve head tags before tail bites.
; Use pixel contact to decide whether to walk the runner’s trail ring.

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
                jsr bodyContact
                bcc _returnFromContact
                jmp findBite
_returnFromContact
                rts

; The turn ends once the heads have been apart and the lead is over.
swapRoles       lda headStart
                bne _disarm
                lda tagArmed
                beq _done
                ldx chaser
                jmp endTurn
_disarm         lda #0
                sta tagArmed
_done           rts

; Test the pixels of the head against the counts of the runner's stamps.
; In: chaser position. Out: carry set if the runner's body is touched. Clobbers: A, X, Y.
bodyContact     ldx runnerIndex
                lda runnerCounts,x
                sta runnerInk
                ldx chaser
                lda playerY,x
                sec
                sbc #headBiteFirstPairRow
                sta biteRow
                lda #0
                sta biteLine
_row            ldy biteRow
                cpy #firstCoverageRow
                bcc _nextRow
                cpy #firstCoverageRow+coverageRows
                bcs _nextRow
                lda coverageLow,y
                sta pixelPointer
                lda coverageHigh,y
                sta pixelPointer+1
                ldx chaser
                ldy biteLine
                lda headPairRight,y
                clc
                adc playerX,x
                lsr
                sta biteRightColumn
                lda #$ff
                bcs +
                lda #$0f                      ; The last byte counts with its even column only.
+               sta biteLastMask
                lda headPairLeft,y
                clc
                adc playerX,x
                lsr
                tay
                lda runnerInk
                bcc _byte
                and #$f0
_byte           and (pixelPointer),y
                cpy biteRightColumn
                beq _last
                tax
                bne _touch
                lda runnerInk
                iny
                bne _byte
_last           and biteLastMask
                bne _touch
_nextRow        inc biteRow
                inc biteLine
                lda biteLine
                cmp #headBitePairRows
                bne _row
                clc
                rts
_touch          sec
                rts
runnerCounts    .byte $33,$cc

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
                jsr cutRest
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
                lda cutCount                  ; Every segment is a breath for the chaser.
                asl
                adc sprintEnergy,x
                cmp #maxSprintEnergy
                bcc +
                lda #maxSprintEnergy
+               sta sprintEnergy,x
                inc biteCount
                ldy biteIndex
                lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                ldx runnerIndex
                lda playerColours,x
                ldx #6                        ; The sprite of the star, or that of the ghost.
                ldy starTime
                beq +
                dex
                ldy danger
                cpy #2
                bcs _sound                    ; Both are in use.
+               jsr startBurst
_sound          lda #biteEffect
                jmp startEffect

headPairLeft    .char headLefts
headPairRight   .byte headRights
; For each distance in rows: how far left of the head a segment can be and still touch it, and the range.
biteReach       .function part
result := []
                .for distance := -biteSearchRadiusY, distance <= biteSearchRadiusY, distance += 1
first := 99
last := -99
                .for line := 0, line < headBitePairRows, line += 1
                .if abs(line-headBiteFirstPairRow-distance) <= 1
first := first <? headLefts[line]-1
last := last >? headRights[line]+2
                .endif
                .endfor
result ..= [part ? (0 >? last-first+1) : (last < first ? 0 : -first)]
                .endfor
                .endf result
headLefts = [0,-2,-3,-3,-3,-3,-2,-1]
headRights = [0,2,3,3,3,3,2,1]
biteLeft        .char biteReach(0)
biteWidth       .byte biteReach(1)
