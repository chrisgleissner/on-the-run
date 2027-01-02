; Place and collect the two gold pieces and the star.
; Placement checks walls, both heads and the other piece.

; Test both players against the star and both pieces of gold.
; In: head and gold coordinates. Out: score, trail growth and new gold on contact.
; Clobbers: A, X, Y.
collectGold     ldy #starSlot
_piece          lda goldPositionX,y
                beq _nextPiece
                cpy #starSlot                 ; A star in flight cannot be caught.
                bne +
                lda starFlight
                bne _nextPiece
+               ldx #1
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
                cpy #starSlot
                beq _star
                lda #goldPoints
                jsr collectPoints
                lda #goldGrowth
                jsr growSerpent
                inc goldCount
                lda #yellowColour
                jsr burstPiece
                jsr newGold
                lda #goldEffect
                jsr startEffect
                jmp _collected
_star           lda #starPoints
                jsr collectPoints
                lda #maxSprintEnergy
                sta sprintEnergy,x
                lda #whiteColour
                jsr burstPiece
                lda #0
                sta goldPositionX+starSlot
                sta starTime
                sta exhausted,x
                lda #starEffect
                jsr startEffect
_collected      ldy goldSlot
                jmp _nextPiece
_next           dex
                bpl _player
_nextPiece
                dey
                bpl _piece
                rts

; Burst a piece at its place. In: A colour, goldSlot. X preserved. Clobbers: A, Y.
burstPiece      ldy goldSlot
                pha
                lda goldPositionX,y
                sta targetX
                lda goldPositionY,y
                sta targetY
                stx savedOwner
                ldx pieceSprite,y
                pla
                jsr startBurst
                ldx savedOwner
                rts
pieceSprite     .byte 3,4,6

; Add points for a find and show them. They grow with the round like the points for a turn, up to round 19,
; so that they always fit the two digits of tens. In: A tens in round 1, X player. Clobbers: A, Y; X preserved.
collectPoints   tay
                lda round
                cmp #$20
                bcc +
                lda #$19
+               sta awardPoints
                lda #0
                sed
                clc
-               adc awardPoints
                dey
                bne -
                cld
                pha
                jsr addScore                  ; Y is 0: no thousands.
                pla
                jmp showPoints

; Choose two separated gold positions at the start of a level.
; In: wall map and head positions. Out: two gold positions.
; Clobbers: A, X, Y.
placeGold
                lda #0
                sta goldPositionX+1
                sta goldSlot
                jsr newGold
                inc goldSlot

; Walk the open tiles from a random start. The clearance rules relax after a number of
; failures, so closely grouped players cannot trap the search.
; In: gold slot and occupied positions. Out: replacement gold position.
; Clobbers: A, X, Y.
newGold         jsr randomTile
                lda #0
                sta goldTries
_try            jsr nextTile
                inc goldTries
                lda wallMap,y
                bne _try
                lda goldTries
                cmp #goldDesperateTries
                bcs _place
                lda nodeX,y
                sta targetX
                lda nodeY,y
                sta targetY
                ldx #1
_distance       jsr goalDistance
                cmp #goldHeadClearance
                bcc _try
                dex
                bpl _distance
                lda goldTries
                cmp #goldRelaxTries
                bcs _place
                lda goldSlot
                eor #1
                tay
                lda goldPositionX,y
                beq _place
                lda #goldPieceClearance
                jsr clearOfPiece
                bcc _try
_place          ldx goldSlot
                ldy goldTile
                lda nodeX,y
                sta goldPositionX,x
                lda nodeY,y
                sta goldPositionY,x
                rts

; Compare the distance from the target to a gold piece with a limit.
; In: A limit, Y slot, target coordinates. Out: carry set if at least as far.
; Clobbers: A.
clearOfPiece    sta pieceLimit
                lda targetX
                sec
                sbc goldPositionX,y
                jsr absoluteDifference
                sta distanceScratch
                lda targetY
                sec
                sbc goldPositionY,y
                jsr absoluteDifference
                clc
                adc distanceScratch
                cmp pieceLimit
                rts

; Pick a random tile, then step through all of them.
; In: tile. Out: Y and goldTile hold the next one.
; Clobbers: A, Y.
randomTile      jsr nextRandom
                cmp #tileCount
                bcc +
                sbc #tileCount
+               sta goldTile
                rts
nextTile        lda goldTile
                clc
                adc #tileStride
                bcs +
                cmp #tileCount
                bcc _store
+               sbc #tileCount
_store          sta goldTile
                tay
                rts

; Offer a star once per turn on the tile that both heads can reach about equally soon.
; One tile is rated per tick, so the search costs no noticeable raster time.
; In: match clock and heads. Out: star position and remaining time.
; Clobbers: A, X, Y.
updateStar      lda starTime
                beq _absent
                lda starFlight
                beq +
                dec starFlight
+               lda frame
                lsr
                bcs _done
                dec starTime
                bne _done
                lda #0
                sta goldPositionX+starSlot
_done           rts
_absent         lda starSearch
                bne _rate
                lda framesToSecond
                cmp #gameFramesPerSecond
                bne _done
                lda levelElapsed
                cmp #starSecond
                bne _done
                lda #starSearchTries
                sta starSearch
                lda #255
                sta starRating
                jmp randomTile
_rate           jsr nextTile
                lda wallMap,y
                bne _rated
                lda nodeX,y
                sta targetX
                lda nodeY,y
                sta targetY
                ldy #1
_piece          lda #goldHeadClearance
                jsr clearOfPiece
                bcc _rated
                dey
                bpl _piece
                ldx #1
                jsr goalDistance
                cmp #goldHeadClearance
                bcc _rated
                sta pieceLimit
                dex
                jsr goalDistance
                cmp #goldHeadClearance
                bcc _rated
                sbc pieceLimit
                jsr absoluteDifference
                cmp starRating
                bcs _rated
                sta starRating
                lda goldTile
                sta starTile
_rated          dec starSearch
                bne _done
                lda starRating
                cmp #255
                beq _done
                ldy starTile
                lda nodeX,y
                sta goldPositionX+starSlot
                lda nodeY,y
                sta goldPositionY+starSlot
                lda #starLifetime
                sta starTime
                lda #flightTicks
                sta starFlight
                lda #starAppearsEffect
                jmp startEffect

