; Show how a match ended: the score and round of a game against the computer, or both scores of two people.
; A score that belongs in the hall of fame asks for initials. Each way to play has a table of its own.

wordRow         = 1
tableTop        = 6
tallyRow        = 14
entryRow        = 18
lastRow         = 23
resultWait      = 100                         ; Ticks before the joystick counts.

; Draw the result. In: scores, round, mode, chosenRival. Out: result state, career updated.
; Clobbers: A, X, Y.
drawResult      jsr clearTextScreens
                lda #resultWait
                sta waitTicks
                lda #0
                sta entering
                sta entryPlayer
                sta shine
                lda chosenRival
                sta rival
                ldx #3                        ; 0 player 1 won, 1 player 2, 2 a draw, 3 the end against the computer.
                lda mode
                beq _known
                dex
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
                ldx winner
                lda wordLow,x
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
                ldx #5
                stx frameLeft
                ldx #34
                stx frameRight
                ldx #tableTop
                lda #5
                ldy #greyColour
                jsr drawFrame
                lda #<continueTexts
                ldy #>continueTexts
                jsr printList
                lda mode
                beq +
                jmp resultForTwo
+               lda #<soloTexts
                ldy #>soloTexts
                jsr printList
                ldx #tableTop+2
                lda #27
                ldy #whiteColour
                jsr moveTo
                ldx #0
                jsr putScore
                ldx #tableTop+4
                lda #30
                ldy #whiteColour
                jsr moveTo
                lda round
                jsr putRating
                lda rival                     ; Remember the choice for the next start.
                cmp lastRival
                beq +
                sta lastRival
                inc unsaved
+               lda #1                        ; The person lost.
                sta winner
                jsr placeHeads
                lda #3
                sta winner
                jmp enterHall

; Both serpents watch from the sides. The loser closes its eyes. In: winner. Clobbers: A, X, Y.
placeHeads      lda playerColours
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
+               lda mode                      ; Below the wide letters of a lost game.
                bne +
                lda #108
                sta frontY
                sta frontY+1
+               rts

resultForTwo    jsr placeHeads
                ldx #1
_player         stx tablePlayer
                txa
                asl
                adc #tableTop+2
                tax
                ldy tablePlayer
                lda playerColours,y
                tay
                lda #8
                jsr moveTo
                ldy #0
                lda tablePlayer
                beq +
                ldy #playerTwoName-playerOneName
+               ldx #nameLength
-               lda playerOneName,y
                jsr putCharacter
                iny
                dex
                bne -
                lda #27
                sta screenColumn
                ldx tablePlayer
                jsr putScore
                dec tablePlayer
                ldx tablePlayer
                bpl _player
                ldx winner                    ; Count the matches of this evening.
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
                ldx #tallyRow
                lda #23
                ldy playerColours
                jsr moveTo
                lda wins
                jsr putDecimal
                inc screenColumn
                inc screenColumn
                inc screenColumn
                lda playerColours+1
                sta textColour
                lda wins+1
                jsr putDecimal

; Insert the score of entryPlayer into the hall of fame and ask for initials.
; In: mode, entryPlayer, scores, round. Out: entering set when it qualifies. Clobbers: A, X, Y.
enterHall       ldx entryPlayer
                lda scoreHundreds,x
                sta entryScore
                lda score,x
                sta entryScore+1
                ora entryScore
                beq _none                     ; Nothing is not a score.
                ldx #0
                lda mode
                beq +
                ldx #hallSize
+               stx entryTable
                ldy #hallEntries
_search         lda entryScore
                cmp hall+hallScore,x
                bne +
                lda entryScore+1
                cmp hall+hallScore+1,x
+               beq _lower                    ; Equal scores keep the older entry on top.
                bcs _found
_lower          txa
                clc
                adc #hallEntrySize
                tax
                dey
                bne _search
_none           lda mode
                beq +
                lda entryPlayer
                bne +
                inc entryPlayer
                bne enterHall
+               rts
_found          stx entryOffset
                lda entryTable
                clc
                adc #hallSize-hallEntrySize
                tax
_shift          cpx entryOffset
                beq _insert
                dex
                lda hall,x
                sta hall+hallEntrySize,x
                jmp _shift
_insert         ldy #0
-               lda lastInitials,y
                sta hall,x
                inx
                iny
                cpy #3
                bne -
                lda entryScore
                sta hall,x
                lda entryScore+1
                sta hall+1,x
                lda round
                sta hall+2,x
                lda #0
                sta entryLetter
                inc entering
                inc unsaved
                lda #<entryTexts
                ldy #>entryTexts
                jsr printList
                lda mode
                beq drawInitials
                ldx #entryRow-2               ; Say whose initials.
                lda #16
                ldy entryPlayer
                pha
                lda playerColours,y
                tay
                pla
                jsr moveTo
                ldy #0
                lda entryPlayer
                beq +
                ldy #playerTwoName-playerOneName
+               ldx #nameLength
-               lda playerOneName,y
                jsr putCharacter
                iny
                dex
                bne -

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
+               sta pressed
                jsr readKey
                ldx entering
                beq _leave
                cmp #0
                bne _typed
                lda pressed
                bne _enter
                rts
_typed          cmp #deleteKey
                beq _back
                cmp #returnKey
                bcc _letter
                bne _none                     ; RUN/STOP does nothing here.
                jmp _confirm
_letter         pha                           ; A letter goes in and the mark moves on.
                lda entryOffset
                clc
                adc entryLetter
                tax
                pla
                sta hall,x
                lda entryLetter
                cmp #2
                beq _show
                inc entryLetter
_show           jmp drawInitials
_back           lda entryLetter
                beq _show
                dec entryLetter
                bpl _show
_leave          cmp #stopCode
                beq _menu
                lda pressed
                bne +
_none           rts
+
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
_confirm        lda #0                        ; Fire on the last letter confirms, or RETURN.
                sta entering
                lda #3
                sta entryLetter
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
                jsr drawInitials
                lda entryPlayer               ; The second person may have a place as well.
                bne +
                lda mode
                beq +
                inc entryPlayer
                jmp enterHall
+               rts
_draw           jmp drawInitials

; Find a newly pressed key. A joystick in port 1 pulls the same lines, so it goes first.
; In: pressed. Out: A character code, deleteKey, returnKey, stopCode or 0. Clobbers: X, Y.
readKey         lda ciaJoystickOne
                and #stickAll
                cmp #stickAll
                bne _none
                lda ciaJoystickOne            ; A device that pulls all lines is not a key.
                and #%11100000
                beq _none
                lda #$ff
                sta ciaPortADirection
                lda #%01111111
                sta keyColumn
                ldy #63
_column         lda keyColumn
                sta ciaJoystickTwo
                lda ciaJoystickOne
                ldx #7
_row            asl
                bcs +
                pha
                lda keyCodes,y
                bne _found                    ; Keys without a meaning do not hide others.
                pla
+               dey
                dex
                bpl _row
                sec
                ror keyColumn
                bcs _column
_none           lda #0
                beq _known
_found          tax
                pla
                txa
_known          tax
                lda #$ff
                sta ciaJoystickTwo
                lda #0
                sta ciaPortADirection
                txa
                cmp lastKey
                beq +
                sta lastKey
                rts
+               lda #0
                rts
deleteKey       = $80
returnKey       = $81
stopCode        = $82
keyColumn       .byte 0
lastKey         .byte 0
; Eight rows for every column of the matrix, from column 0 on.
keyCodes        .byte deleteKey,returnKey,0,0,0,0,0,0
                .text 0,"WA",0,"ZSE",0
                .text 0,"RD",0,"CFTX"
                .text 0,"YG",0,"BHUV"
                .text 0,"IJ",0,"MKON"
                .text 0,"PL",0,".",0,0,0
                .byte 0,0,0,0,0,0,0,0
                .text 0,0,0,0,0,0,"Q",stopCode

; Let a glint run over the big word. In: shine, winner. Clobbers: A, X, Y.
shineResult     inc shine
                ldx #3
_row            stx counter
                lda #whiteColour
                cpx #0
                beq +
                ldy winner
                lda wordShade,y
                cpy #2
                bcs +
                lda playerColours,y           ; Two people see the winner's own colour.
+               ldy bannerRowOffset,x
                ldx #35
-               sta colourRam+wordRow*screenColumns+2,y
                iny
                dex
                bpl -
                lda shine
                clc
                adc counter
                and #63
                cmp #34
                bcs _next
                ldx counter
                adc bannerRowOffset,x
                tay
                lda #whiteColour
                sta colourRam+wordRow*screenColumns+2,y
                sta colourRam+wordRow*screenColumns+3,y
_next           ldx counter
                dex
                bpl _row
                rts

winner          .byte 0
tablePlayer     .byte 0
waitTicks       .byte 0
entering        .byte 0
entryPlayer     .byte 0
entryTable      .byte 0
entryScore      .byte 0,0
entryOffset     .byte 0
entryLetter     .byte 0
resultSong      .byte 64,64,0,192             ; A song for the winner, a calm close otherwise.
resultLead      .byte songEvent,songEvent,0,answerEvent+11
wordShade       .byte 0,0,lightGreyColour,14
wordOver        .ptext "GAME OVER"
wordDraw        .ptext "DRAW"
wordOne         .ptext "P1 WINS"
wordTwo         .ptext "P2 WINS"
wordLow         .byte <wordOne,<wordTwo,<wordDraw,<wordOver
wordHigh        .byte >wordOne,>wordTwo,>wordDraw,>wordOver
wordColumn      .byte 6,6,12,2
soloTexts       .byte tableTop+2,8,yellowColour
                .text "SCORE",0
                .byte tableTop+4,8,lightGreyColour
                .text "ROUND",0
                .byte 255
tallyTexts      .byte tallyRow,10,lightGreyColour
                .text "MATCHES WON     -",0
                .byte 255
continueTexts   .byte lastRow,1,greyColour
                .text "     FIRE: PLAY    UP/DOWN: MENU      ",0
                .byte 255
entryTexts      .byte entryRow,8,yellowColour
                .text "HALL OF FAME! INITIALS",0
                .byte lastRow,1,greyColour
                .text "TYPE AND RETURN, OR JOYSTICK AND FIRE",0
                .byte 255
