; Place and collect the two gold pieces and update scores.
; Placement checks walls, both heads and the other piece.

; Test both players against both pieces of gold.
; In: head and gold coordinates. Out: score, trail growth and new gold on contact.
; Clobbers: A, X, Y.
collectGold     ldy #1
_piece          ldx #1
_player         lda playerX,x
                sec
                sbc goldPositionX,y
                clc
                adc #goldContactRadius
                cmp #2*goldContactRadius+1
                bcs _next
                lda playerY,x
                sec
                sbc goldPositionY,y
                clc
                adc #goldContactRadius
                cmp #2*goldContactRadius+1
                bcs _next
                sty goldSlot
                lda #goldPoints
                jsr addScore
                lda #goldGrowth
                jsr growSerpent
                inc goldCount
                jsr newGold
                jsr playGoldSound
                ldy goldSlot
                jmp _nextPiece
_next           dex
                bpl _player
_nextPiece
                dey
                bpl _piece
                rts

; Add points to the split decimal score.
; In: A packed BCD points, X player. Out: updated score.
; Clobbers: A, decimal flag cleared.
addScore        sed
                clc
                adc score,x
                sta score,x
                lda scoreHundreds,x
                adc #0
                sta scoreHundreds,x
                cld
                rts

; Choose two separated gold positions at the start of a level.
; In: wall map and head positions. Out: two gold positions.
; Clobbers: A, X, Y.
placeGold
                lda #0
                sta goldPositionX+1
                sta goldSlot
                jsr newGold
                inc goldSlot

; Walk the candidate list from a random start. Its permutation visits every
; site, so closely grouped players cannot trap the random generator.

; Search candidate sites in a permuted order starting at a random index.
; In: gold slot and occupied positions. Out: replacement gold position.
; Clobbers: A, X, Y.
newGold         jsr nextRandom
                and #31
                sta goldCandidate
_try            ldy goldCandidate
                lda goldColumn,y
                sta screenColumn
                asl
                asl
                adc #2
                sta goldX
                lda goldRow,y
                sta screenRow
                asl
                asl
                adc #2
                sta goldY
                jsr goldPositionFits
                bcc _advance
                ldx #1
_distance
                lda goldX
                sec
                sbc playerX,x
                jsr absoluteDifference
                sta scratchByte
                lda goldY
                sec
                sbc playerY,x
                jsr absoluteDifference
                clc
                adc scratchByte
                cmp #goldHeadClearance
                bcc _advance
                dex
                bpl _distance
                lda goldSlot
                eor #1
                tay
                lda goldPositionX,y
                beq _place
                lda goldX
                sec
                sbc goldPositionX,y
                jsr absoluteDifference
                sta scratchByte
                lda goldY
                sec
                sbc goldPositionY,y
                jsr absoluteDifference
                clc
                adc scratchByte
                cmp #goldPieceClearance
                bcs _place
_advance
                lda goldCandidate
                clc
                adc #goldCandidateStride
                and #31
                sta goldCandidate
                jmp _try
_place          ldy goldSlot
                lda goldX
                sta goldPositionX,y
                lda goldY
                sta goldPositionY,y
                rts

goldColumn .byte 3,8,13,18,23,28,33,36, 3,8,13,18,23,28,33,36
           .byte 3,8,13,18,23,28,33,36, 3,8,13,18,23,28,33,36
goldRow    .byte 3,3,3,3,3,3,3,3, 8,8,8,8,8,8,8,8
           .byte 15,15,15,15,15,15,15,15, 21,21,21,21,21,21,21,21
goldCandidate .byte 0
goldSlot .byte 0
goldX .byte 0
goldY .byte 0
