; Apply queued points to the three displayed digits of each player.
; Manual decimal carrying allows the screen to hold the score.

; Apply at most one queued gain per player to the screen digits.
; In: pending points. Out: updated display and pending counters.
; Clobbers: A, X, Y.
applyQueuedPoints
                ldx #1
_applyPlayerScore
                lda scoreAddressLow,x
                sta screenPointer
                lda scoreAddressHigh,x
                sta screenPointer+1
                lda pendingPoints,x
                beq _nextPlayer
                dec pendingPoints,x
                ldy #scoreDigits-1
_carryScoreDigit
                lda (screenPointer),y
                cmp #"9"
                bne _incrementScoreDigit
                lda #"0"
                sta (screenPointer),y
                dey
                bpl _carryScoreDigit
                ; Saturate without a second pass on the normal scoring path.
                lda #"9"
-               iny
                sta (screenPointer),y
                cpy #scoreDigits-1
                bcc -
                bcs _nextPlayer
_incrementScoreDigit
                clc
                adc #1
                sta (screenPointer),y
_nextPlayer     dex
                bpl _applyPlayerScore
                rts
