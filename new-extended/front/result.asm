; Show how a match ended: points by source, the rating against this rival, stars and new rivals.
; A rating makes matches against weak and strong rivals comparable:
;   ahead:  strength of the rival + 2 * (mine - theirs), at most 800 more
;   behind: strength of the rival * 2 * mine / (mine + theirs)
; An even match proves the rival's own strength, and every point ahead counts twice. So a player who
; learns to earn more is rewarded, not one who only avoids the rival. A defeat earns only the
; share of the strength that the points deserve, so losing to a strong rival on purpose is worthless.

wordRow         = 1
tableTop        = 5
ratingRow       = 13
newsRow         = 17
entryRow        = 20
lastRow         = 23
maximumLead     = 800
resultWait      = 100                         ; Ticks before the joystick counts.

; Draw the result. In: scores, sources, mode, rival. Out: result state, career updated.
; Clobbers: A, X, Y.
drawResult      jsr clearTextScreens
                lda #resultWait
                sta waitTicks
                lda rival                     ; A win changes the choice to the next rival.
                sta playedRival
                lda #0
                sta entering
                sta shine
                ldx #2                        ; 0 player 1 won, 1 the opponent, 2 a draw.
                lda scoreHundreds
                cmp scoreHundreds+1
                bne +
                lda score
                cmp score+1
+               beq _known
                ldx #0
                bcs _known
                inx
_known          stx winner
                lda resultSong,x
                pha
                lda resultLead,x
                tax
                pla
                jsr startMusic
                ldx winner                    ; A match of two people names the winner.
                lda mode
                beq +
                inx
                inx
                inx
+               lda wordLow,x
                pha
                ldy wordHigh,x
                lda wordColumn,x
                tax
                lda #wordRow
                sta bigRow
                lda #0
                sta bigTarget
                pla
                jsr drawBigText

        ; Both serpents watch from the sides. The loser closes its eyes.
                lda playerColours
                sta frontColour
                lda playerColours+1
                sta frontColour+1
                ldx #0
                ldy #8
                lda #headKind
                jsr placeSprite
                inx
                ldy #10
                lda #headKind
                jsr placeSprite
                lda winner
                cmp #2
                beq +
                eor #1
                tax
                lda #sleepKind
                sta frontKind,x

+               ldx #1
                stx frameLeft
                ldx #38
                stx frameRight
                ldx #tableTop
                lda #5
                ldy #greyColour
                jsr drawFrame
                lda #<tableTexts
                ldy #>tableTexts
                jsr printList
                ldx #0
_player         stx tablePlayer
                txa                           ; Rows with a gap between them.
                asl
                adc #tableTop+3
                tax
                lda #3
                ldy tablePlayer
                pha
                lda playerColours,y
                tay
                pla
                jsr moveTo
                ldx tablePlayer
                bne _opponent
                ldy #0
-               lda playerOneName,y
                jsr putCharacter
                iny
                cpy #nameLength
                bne -
                beq _sources
_opponent       lda mode
                beq +
                ldy #0
-               lda playerTwoName,y
                jsr putCharacter
                iny
                cpy #nameLength
                bne -
                beq _sources
+               lda rival
                jsr putRival
_sources        lda #13
                sta screenColumn
                lda tablePlayer               ; Pairs of run, gold, bite and tail points.
                sta tableIndex
_source         ldx tableIndex
                lda earnedHigh,x
                ldy earnedLow,x
                jsr putPoints
                inc screenColumn
                inc screenColumn
                inc tableIndex
                inc tableIndex
                lda tableIndex
                cmp #8
                bcc _source
                ldx tablePlayer
                lda scoreHundreds,x
                ldy score,x
                jsr putPoints
                ldx tablePlayer
                inx
                cpx #2
                bne _player
                lda #<continueTexts
                ldy #>continueTexts
                jsr printList
                lda mode
                bne drawTally
                jsr rateMatch
                jsr drawRating
                jsr awardStars
                jsr drawTip
                jmp enterHall

; Count and show the matches between two people. In: winner. Clobbers: A, X, Y.
drawTally       ldx winner
                cpx #2
                beq +
                sed
                lda wins,x
                clc
                adc #1
                sta wins,x
                cld
+               lda #<tallyTexts
                ldy #>tallyTexts
                jsr printList
                ldx #ratingRow+2
                lda #16
                ldy playerColours
                jsr moveTo
                lda wins
                jsr putDecimal
                lda #21
                sta screenColumn
                lda playerColours+1
                sta textColour
                lda wins+1
                jmp putDecimal

; After a defeat, name the skill in which the rival was furthest ahead.
; In: winner, points by source. Clobbers: A, X, Y, decimal flag cleared.
drawTip         lda winner
                beq _done
                lda #0
                sta deltaLow                  ; The largest shortfall so far.
                sta deltaHigh
                sta counter                   ; Its tip, one-based.
                ldx #0
_source         ldy #1                        ; Being behind means less income, or more losses.
                cpx #lostAward
                bcc +
                ldy #0
+               sty tablePlayer
                txa
                ora tablePlayer
                tay
                eor #1
                sta tableIndex
                sed
                sec
                lda earnedLow,y
                sty screenColumn
                ldy tableIndex
                sbc earnedLow,y
                sta valueLow
                ldy screenColumn
                lda earnedHigh,y
                ldy tableIndex
                sbc earnedHigh,y
                cld
                bcc _next
                sta valueHigh
                lda deltaLow
                cmp valueLow
                lda deltaHigh
                sbc valueHigh
                bcs _next
                lda valueLow
                sta deltaLow
                lda valueHigh
                sta deltaHigh
                txa
                lsr
                adc #1
                sta counter
_next           inx
                inx
                cpx #lostAward+2
                bne _source
                ldx counter
                beq _done
                lda tipLow-1,x
                ldy tipHigh-1,x
                jmp printList
_done           rts

; Compute the rating. In: scores, rival. Out: rating in packed decimal.
; Clobbers: A, X, Y, decimal flag cleared.
rateMatch       ldx #0
                jsr scoreToBinary
                sta valueLow
                sty valueHigh
                ldx #1
                jsr scoreToBinary             ; Sum in total, difference in value.
                sta otherLow
                sty otherHigh
                clc
                adc valueLow
                sta totalLow
                tya
                adc valueHigh
                sta totalHigh
                lda #0
                sta behind
                sta quotientLow
                sta quotientHigh
                lda valueLow
                sec
                sbc otherLow
                sta valueLow
                lda valueHigh
                sbc otherHigh
                sta valueHigh
                bcc _behind
                asl valueLow                  ; Two for every point ahead, at most 800.
                rol valueHigh
                lda valueLow
                cmp #<maximumLead
                lda valueHigh
                sbc #>maximumLead
                bcc +
                lda #<maximumLead
                sta valueLow
                lda #>maximumLead
                sta valueHigh
+               jmp _decimal
_behind         inc behind                    ; Negate the difference.
                lda #0
                sec
                sbc valueLow
                sta valueLow
                lda #0
                sbc valueHigh
                sta valueHigh
                lda totalLow
                ora totalHigh
                beq _apply
                ldx #10                       ; Ten binary places of difference / sum.
_bit            asl valueLow
                rol valueHigh
                lda valueLow
                sec
                sbc totalLow
                tay
                lda valueHigh
                sbc totalHigh
                bcc +
                sta valueHigh
                sty valueLow
+               rol quotientLow
                rol quotientHigh
                dex
                bne _bit
_apply          lda #0                        ; 800 / 1024 is 25 / 32.
                sta valueLow
                sta valueHigh
                ldx #25
-               lda valueLow
                clc
                adc quotientLow
                sta valueLow
                lda valueHigh
                adc quotientHigh
                sta valueHigh
                dex
                bne -
                ldx #5
-               lsr valueHigh
                ror valueLow
                dex
                bne -
                lda behind                    ; Behind: scale 800 to the strength, in eighths of 100.
                beq _decimal
                lda valueLow
                sta otherLow
                lda valueHigh
                sta otherHigh
                ldy rival
                lda rivalStrength,y
                cmp #$10                      ; Packed decimal to binary.
                bcc +
                sbc #6
                cmp #$1a
                bcc +
                sbc #6
+               tay
                dey
-               lda valueLow
                clc
                adc otherLow
                sta valueLow
                lda valueHigh
                adc otherHigh
                sta valueHigh
                dey
                bne -
                ldx #3
-               lsr valueHigh
                ror valueLow
                dex
                bne -
_decimal        ldx #0
                sed                           ; Convert at most 2000 to decimal by counting down.
                stx deltaLow
                stx deltaHigh
                ldy valueHigh
                ldx valueLow
_count          txa
                bne +
                tya
                beq _counted
                dey
+               dex
                lda deltaLow
                clc
                adc #1
                sta deltaLow
                bcc _count
                lda deltaHigh
                adc #0
                sta deltaHigh
                jmp _count
_counted        ldx rival
                lda behind
                bne _below
                lda deltaLow
                sta rating+1
                lda rivalStrength,x
                clc
                adc deltaHigh
                sta rating
                cld
                rts
_below          lda #0
                sec
                sbc deltaLow
                sta rating+1
                lda rivalStrength,x
                sbc deltaHigh
                sta rating
                cld
                bcs +
                lda #0
                sta rating
                sta rating+1
+               rts

; Convert a score. In: X player. Out: A low, Y high byte. Clobbers: A, Y.
scoreToBinary   lda score,x
                lsr
                lsr
                lsr
                lsr
                sta counter
                asl
                asl
                adc counter
                asl
                sta counter
                lda score,x
                and #15
                clc
                adc counter
                ldy scoreHundreds,x
                sty counter
                ldy #0
-               dec counter
                bmi _done
                clc
                adc #100
                bcc -
                iny
                bne -
_done           rts

; Show the rating and the title it earns. In: rating. Clobbers: A, X, Y.
drawRating      ldx #ratingRow
                lda #8
                ldy #lightGreyColour
                jsr moveTo
                ldy #0
-               lda ratingText,y
                jsr putCharacter
                iny
                cpy #7
                bne -
                ldx #ratingRow
                lda #16
                ldy #whiteColour
                jsr moveTo
                lda rating
                jsr putRating
                lda rating+1
                jsr putDecimal
                ldx #0                        ; Find the highest title reached.
-               lda rating
                cmp titleRating,x
                bcs +
                inx
                bne -
+               txa
                asl
                asl
                asl
                tay
                lda #yellowColour
                sta textColour
                lda #23
                sta screenColumn
                ldx #8
-               lda titleNames,y
                jsr putCharacter
                iny
                dex
                bne -
                rts

; Give one star for a win, two for half as many points again and three for twice as many.
; The first win opens the next rival. In: scores as binary, winner. Clobbers: A, X, Y.
awardStars      lda winner
                beq +
                rts
+               ldx #0
                jsr scoreToBinary
                sta valueLow
                sty valueHigh
                ldx #1
                jsr scoreToBinary
                sta otherLow
                sty otherHigh
                ldx #1
                asl valueLow                  ; 2 * mine against 3 and then 4 * theirs.
                rol valueHigh
                asl
                sta totalLow
                tya
                rol
                sta totalHigh
_more           lda totalLow
                clc
                adc otherLow
                sta totalLow
                lda totalHigh
                adc otherHigh
                sta totalHigh
                lda valueLow
                cmp totalLow
                lda valueHigh
                sbc totalHigh
                bcc _stars
                inx
                cpx #3
                bne _more
_stars          stx earnedStars
                ldx #ratingRow+2
                lda #18
                ldy #yellowColour
                jsr moveTo
                lda earnedStars
                jsr putStars
                ldx rival
                lda earnedStars
                cmp careerStars,x
                bcc _unlock
                beq _unlock
                sta careerStars,x
                inc unsaved
_unlock         cpx unlocked
                bne _done
                cpx #rivalCount-1
                beq _champion
                inc unlocked
                inc rival                     ; The next match meets the new rival.
                lda #<unlockTexts
                ldy #>unlockTexts
                jsr printList
                lda rival
                jsr putRival
_done           rts
_champion       lda #<championTexts
                ldy #>championTexts
                jmp printList

; Insert the result into the hall of fame and ask for initials.
; In: rating, scores. Out: entering set when it qualifies. Clobbers: A, X, Y.
enterHall       ldx #0
_search         lda rating
                cmp hall+hallRating,x
                bne +
                lda rating+1
                cmp hall+hallRating+1,x
+               beq _lower                    ; Equal ratings keep the older entry on top.
                bcs _found
_lower          txa
                clc
                adc #hallEntrySize
                tax
                cpx #hallEntries*hallEntrySize
                bne _search
                rts
_found          stx entryOffset
                ldx #(hallEntries-1)*hallEntrySize
_shift          cpx entryOffset
                beq _insert
                dex
                lda hall,x
                sta hall+hallEntrySize,x
                jmp _shift
_insert         lda lastInitials
                sta hall,x
                lda lastInitials+1
                sta hall+1,x
                lda lastInitials+2
                sta hall+2,x
                lda rating
                sta hall+hallRating,x
                lda rating+1
                sta hall+hallRating+1,x
                lda playedRival
                sta hall+hallRival,x
                lda scoreHundreds
                sta hall+hallMine,x
                lda score
                sta hall+hallMine+1,x
                lda scoreHundreds+1
                sta hall+hallTheirs,x
                lda score+1
                sta hall+hallTheirs+1,x
                lda #0
                sta entryLetter
                inc entering
                inc unsaved
                lda #<entryTexts
                ldy #>entryTexts
                jsr printList

; Draw the initials with a mark under the current one. In: entry state. Clobbers: A, X, Y.
drawInitials    ldx #entryRow
                lda #31
                ldy #whiteColour
                jsr moveTo
                ldx entryOffset
                jsr putInitials
                ldx #entryRow+1
                lda #31
                ldy #yellowColour
                jsr moveTo
                ldx #0
-               lda #spaceGlyph
                cpx entryLetter
                bne +
                lda #lineGlyph
+               jsr putCharacter
                inx
                cpx #3
                bne -
                rts

; Handle the joystick on the result. In: A new presses. Out: new match, title or changed initials.
; Clobbers: A, X, Y.
resultInput     pha
                jsr shineResult
                pla
                ldx waitTicks
                beq +
                dec waitTicks
                rts
+               tay
                bne +
                rts
+               sta pressed
                lda entering
                bne _enter
                lda pressed
                and #stickFire
                beq _menu
                jsr finishCareer
                jmp startMatch
_menu           jsr finishCareer
                jmp showTitle
_enter          lda entryOffset
                clc
                adc entryLetter
                tax
                lda pressed
                lsr
                bcc +
                inc hall,x
+               lsr
                bcc +
                dec hall,x
+               lda hall,x                    ; 1 to 26 and the full stop.
                bne +
                lda #"."
+               cmp #"."-1
                bne +
                lda #"Z"
+               cmp #"Z"+1
                bne +
                lda #"."
+               cmp #"."+1
                bne +
                lda #"A"
+               sta hall,x
                lda pressed
                and #stickLeft
                beq +
                lda entryLetter
                beq +
                dec entryLetter
+               lda pressed
                and #stickRight | stickFire
                beq _draw
                inc entryLetter
                lda entryLetter
                cmp #3
                bcc _draw
                dec entryLetter
                lda pressed
                and #stickFire
                beq _draw
                dec entering                  ; Fire on the last letter confirms.
                inc entryLetter
                ldx entryOffset
                ldy #0
-               lda hall,x
                sta lastInitials,y
                inx
                iny
                cpy #3
                bne -
                lda #<continueTexts
                ldy #>continueTexts
                jsr printList
_draw           jmp drawInitials

; Let a glint run over the big word. In: shine, winner. Clobbers: A, X, Y.
shineResult     inc shine
                ldx #3
_row            stx counter
                lda bannerRowOffset,x
                tay
                ldx winner
                lda wordShade,x
                ldy mode
                beq +
                lda playerColours,x           ; Two people see the winner's own colour.
+               ldx counter
                ldy bannerRowOffset,x
                cpx #0
                bne +
                lda #whiteColour
+               ldx #27
-               sta colourRam+wordRow*screenColumns+6,y
                iny
                dex
                bpl -
                lda shine
                clc
                adc counter
                and #63
                cmp #26
                bcs _next
                ldx counter
                adc bannerRowOffset,x
                tay
                lda #whiteColour
                sta colourRam+wordRow*screenColumns+6,y
                sta colourRam+wordRow*screenColumns+7,y
_next           ldx counter
                dex
                bpl _row
                rts

winner          .byte 0
playedRival     .byte 0
rating          .byte 0,0
behind          .byte 0
valueLow        .byte 0
valueHigh       .byte 0
otherLow        .byte 0
otherHigh       .byte 0
totalLow        .byte 0
totalHigh       .byte 0
quotientLow     .byte 0
quotientHigh    .byte 0
deltaLow        .byte 0
deltaHigh       .byte 0
earnedStars     .byte 0
tablePlayer     .byte 0
tableIndex      .byte 0
waitTicks       .byte 0
entering        .byte 0
entryOffset     .byte 0
entryLetter     .byte 0
resultSong      .byte 64,192,0                ; The song for player 1, a calm close for the opponent.
resultLead      .byte songEvent,answerEvent+11,0
wordShade       .byte yellowColour,14,lightGreyColour
wordVictory     .ptext "VICTORY"
wordDefeat      .ptext "DEFEAT"
wordDraw        .ptext "DRAW"
wordOne         .ptext "P1 WINS"
wordTwo         .ptext "P2 WINS"
wordLow         .byte <wordVictory,<wordDefeat,<wordDraw,<wordOne,<wordTwo,<wordDraw
wordHigh        .byte >wordVictory,>wordDefeat,>wordDraw,>wordOne,>wordTwo,>wordDraw
wordColumn      .byte 6,8,12,6,6,12
ratingText      .text "RATING "
; Lowest rating of each title in packed decimal hundreds.
titleRating     .byte $24,$20,$17,$14,$11,$08,$05,$00
titleNames      .text "LEGEND  ","MASTER  ","CHAMPION","HUNTER  ","SPRINTER","CRAWLER ","ROOKIE  ","EGG     "
tableTexts      .byte tableTop+1,12,lightGreyColour
                .text " RUN GOLD HUNT LOST  SUM",0
                .byte 255
tallyTexts      .byte ratingRow,14,lightGreyColour
                .text "MATCHES WON",0
                .byte ratingRow+2,19,greyColour
                .text "-",0
                .byte 255
continueTexts   .byte lastRow,6,greyColour
                .text "FIRE: PLAY    UP/DOWN: MENU",0
                .byte 255
tipLow          .byte <runTip,<goldTip,<huntTip,<lostTip
tipHigh         .byte >runTip,>goldTip,>huntTip,>lostTip
runTip          .byte newsRow,3,lightGreyColour
                .text "TIP: RUN CLOSE BY FOR X2 AND X4",0
                .byte 255
goldTip         .byte newsRow,3,lightGreyColour
                .text "TIP: TAKE GOLD ON YOUR WAY PAST",0
                .byte 255
huntTip         .byte newsRow,3,lightGreyColour
                .text "TIP: SPRINT ONLY WHEN YOU ARE NEAR",0
                .byte 255
lostTip         .byte newsRow,3,lightGreyColour
                .text "TIP: SAVE BREATH FOR YOUR ESCAPE",0
                .byte 255
unlockTexts     .byte newsRow,8,whiteColour
                .text "NEW RIVAL AWAITS: ",0
                .byte 255
championTexts   .byte newsRow,7,yellowColour
                .text "ALL RIVALS BEATEN. BRAVO!",0
                .byte 255
entryTexts      .byte entryRow,8,yellowColour
                .text "HALL OF FAME! INITIALS",0
                .byte lastRow,6,greyColour
                .text "UP/DOWN: LETTER  FIRE: NEXT",0
                .byte 255
