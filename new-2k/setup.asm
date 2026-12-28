; Start the title or a match with a clean field and scoreboard.
resetMatch      sty state
                ldx #trailYPointer+1-chaser
                lda #0
-               sta chaser,x
                dex
                bpl -
                lda #gameFramesPerSecond
                sta framesToSecond
                tya
                beq +
                lda #matchTextOffset
+               tax
                jsr drawStatusLine
                ldx #bottomScoreRow-1
_fillFieldRow   ldy #screenWidth-1
                jsr pointToScreenRow
                lda #gridGlyph
                cpx #statusRow
                beq _nextGridRow
                bcc _fillCell
                lda #gridGlyph+1
_fillCell       sta (screenPointer),y
                pha
                lda #darkGreyColour
                sta (colourPointer),y
                pla
                dey
                bpl _fillCell
_nextGridRow    dex
                bne _fillFieldRow
                ldx #scoreDigits-1
                lda #"0"
-               sta screenRam+scoreColumn,x
                sta screenRam+bottomScoreRow*screenWidth+scoreColumn,x
                dex
                bpl -
                inc chaser
                jsr drawRoles
                jsr paintWall
                jsr resetPlayers
                jsr prepareHalves
                jmp relocateGold

; A level starts with both serpents clear of the new island. Seed the visible
; part of each ring behind its head so all three body samples start spread out.
resetPlayers    lda #0
                sta escapeTicks
                lda #openingHeadStart
                sta headStart
                ldx #1
_initializePlayer
                lda spawnX,x
                sta playerX,x
                lda spawnY,x
                sta playerY,x
                lda #2
                sta headDirection,x
                lda #0
                sta trailHead,x
                jsr pointToTrail
                ldy #0
-               tya
                eor #$ff
                sec
                adc playerX,x
                sta (trailXPointer),y
                lda playerY,x
                sta (trailYPointer),y
                dey
                cpy #255-bodySpriteCount*bodySampleGap
                bne -
                dex
                bpl _initializePlayer
                rts
