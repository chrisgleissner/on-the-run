; One successful cardinal step advances exactly two pixels and takes one sample.
; Diagonal input alternates its preferred axis, with the other as a fallback
; at a wall. Fire has no effect once the match begins.
; Nobody moves on two ticks in eight, which keeps the pace calm. One is even and
; one odd, so that diagonals still take both axes equally often.
movePlayer      lda frame
                and #7
                beq _rest
                cmp #5
                beq _rest
                lda headStart
                beq +
                cpx chaser
                bne +
_rest           rts
+               lda computerControlled,x
                beq +
                jmp chooseComputerStick
+               lda ciaJoystickTwo,x
applyStick      sta stick
                lda frame
                and #1
                asl
                tay
                lda #4
                sta savedIndex
_testDirection  lda directionBit,y
                bit stick
                bne _nextDirection
                lda playerX,x
                sta targetX
                lda playerY,x
                sta targetY
                cpy #2
                bcs _horizontal
                cmp directionLimit,y
                beq _nextDirection
                clc
                adc directionDelta,y
                sta targetY
                bne _testWall
_horizontal     lda targetX
                cmp directionLimit,y
                beq _nextDirection
                clc
                adc directionDelta,y
                sta targetX
_testWall       jsr insideWall
                bcs _nextDirection
                sty headDirection,x
                inc trailHead,x
                jsr pointToTrail
                ldy trailHead,x
                lda targetX
                sta playerX,x
                sta (trailXPointer),y
                lda targetY
                sta playerY,x
                sta (trailYPointer),y
                rts
_nextDirection  iny
                tya
                and #3
                tay
                dec savedIndex
                bne _testDirection
                rts

; Point to the page-aligned X and Y history buffers for player X.
pointToTrail    txa
                ora #trailPage
                sta trailXPointer+1
                ora #$02
                sta trailYPointer+1
                rts
