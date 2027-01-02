; Rounds, turns and lives. Every round is a new arena and has two turns: each side chases once.
; Whoever chases must make the catch before the clock runs out, whoever runs must last that long.
; The winner of a turn gets a hundred points times the round. Against the computer a lost turn costs one of
; three lives, and the game goes on until none is left. Two people play ten rounds.

startLives      = 3
roundsForTwo    = 10
roundsPerRival  = 2

; Prepare the first round. In: mode, rival, demo. Clobbers: A, X, Y.
firstRound      lda #startLives
                sta lives
                lda rival
                sta chosenRival               ; The menu keeps the choice while the rivals change.
                ldx #0
                lda mode
                bne +
                lda rival                     ; A stronger rival means a later first round.
                asl
                tax
+               stx roundIndex
                lda #0
                sta fieldShake
                ldy mode
                beq _climb
                jsr nextRandom                ; Two people start anywhere.
                and #31
                bpl _start
_climb          ldy demo
                beq _tour
                lda #0                        ; The rival of a demonstration decides about its arena.
                beq _start
_tour           lda tour                      ; A climb goes on where the last one stopped, so that all arenas get their turn.
                sec
                sbc roundIndex
                bcs _start
                adc #arenaCount
_start          sta arenaStart
                lda #0
                sta round
                sed
-               lda round
                clc
                adc #1
                sta round
                dex
                bpl -
                cld

; Set everything that depends on the round. In: roundIndex, mode. Out: rival, danger, arena, turnLimit.
; Clobbers: A, X, Y.
setupRound      lda roundIndex
                lsr
                tax
                cpx #rivalCount
                bcc +
                ldx #rivalCount-1
+               lda mode
                bne +
                stx rival
+               cpx #4
                bcc +
                ldx #4
+               stx danger
                lda roundIndex
                clc
                adc arenaStart
-               cmp #arenaCount
                bcc +
                sbc #arenaCount
                bcs -
+               sta arena
                ldy mode
                bne +
                ldy demo
                bne +
                adc #1                        ; The carry is clear.
                sta tour
+               lda #0
                sta turn
                sta statusNames

; Start the clock of a turn. In: turn, mode, roundIndex. Clobbers: A, X.
startClock      lda #0
                sta levelElapsed
                lda #gameFramesPerSecond
                sta framesToSecond
                lda #secondsForTwo
                ldx mode
                bne _set
                ldx roundIndex
                cpx #lastStep
                bcc +
                ldx #lastStep
+               lda turn
                bne _hunted
                lda fleePace,x                ; The person chases: less and less time.
                sta pace
                lda chaseSeconds,x
                bne _set
_hunted         lda huntPace,x                ; The rival chases: longer and longer.
                sta pace
                lda escapeSeconds,x
_set            sta turnLimit
                rts
secondsForTwo   = 20
lastStep        = 23                          ; From round 24 on it stays as hard as it can be.
; Seconds of both turns, and how many ticks of 256 the rival walks in them. The rival of a round is
; always the same, so these numbers also level out the differences between the rivals.
chaseSeconds    .byte 30,29,28,27,25,24,23,22,21,20,20,19
                .byte 18,18,17,16,16,15,14,14,14,13,12,12
escapeSeconds   .byte 10,10,11,11,11,11,12,12,12,12,13,13
                .byte 13,13,14,14,14,14,15,15,15,15,16,16
fleePace        .byte 133,134,135,138,150,155,190,198,212,216,224,228
                .byte 237,241,246,250,251,251,252,252,253,254,254,255
huntPace        .byte 130,130,132,133,137,140,158,160,160,161,177,181
                .byte 207,211,228,232,236,239,242,245,248,250,252,255

; Let the body of a caught serpent fall to pieces from its tail on. It starts the next turn short.
; An earlier bite has to be gone first, for the tail has moved on since then: catchFrame erases the rest of it
; and comes back here.
; In: X serpent. Out: detached segments queued, or burstWaits set. Clobbers: A, Y; X preserved.
burstSerpent    stx burstOwner
                lda cutCount
                sta burstWaits
                bne _done
                lda visibleLength,x
                sec
                sbc #minimumLength
                beq _done
                bcc _done
                sta cutCount
                sta scratchByte
                stx cutPlayer
                jsr cutRest
                lda trailTail,x
                sta cutTail
                lda trailTail,x
                clc
                adc scratchByte
                and #trailMask
                ora trailOwner,x
                sta trailTail,x
                lda #minimumLength
                sta visibleLength,x
                lda #initialLength
                sta serpentLength,x
_done           rts

; Decide a turn. In: X winner. Out: roles swapped, points and lives booked, celebration started.
; Clobbers: A, X, Y.
endTurn         stx turnWinner
                lda chaser
                sta turnChaser
                eor #1
                sta chaser
                txa
                cmp turnChaser
                bne +
                eor #1                        ; Caught: the body bursts.
                tax
                jsr burstSerpent
                jsr startCatchBurst
                ldx turnWinner
+               lda #0
                sta tagArmed
                sta headStart
                lda #celebrationTicks+1
                sta catchTime
                lda round                     ; Points count in tens: ten for each round.
                asl
                asl
                asl
                asl
                sta awardPoints
                lda round
                lsr
                lsr
                lsr
                lsr
                tay
                lda awardPoints
                jsr addScore
                lda mode
                ora demo
                bne +
                lda turnWinner
                beq +
                dec lives
+               ldx turnWinner
                cpx turnChaser
                bne +
                lda #tagEffect                ; The blow, then the song of whoever made the catch.
                jsr startEffect
                jmp _jingle
+               ldx #slowJingle
                lda turnWinner
                beq +
                lda mode
                beq _jingle
+               dex
_jingle         txa
                ora #$c0
                sta jinglePlays
                lda #jingleBar                ; The song returns after one bar, unless the round is over.
                ldy turn
                bne +
                ldy lives
                bne _play
                ldy mode
                bne _play
+               asl
_play           sta jingleTime
                rts

; Go on after the celebration. In: turn, lives, mode. Out: next turn, next round or the result.
; Clobbers: A, X, Y.
nextTurn        lda #0
                sta statusNames               ; The notice covered the lower row.
                lda mode
                ora demo
                bne +
                lda lives
                bne +
                jmp showResult
+               lda turn
                bne _nextRound
                inc turn
                lda #turnLead
                sta headStart
                jmp startClock
_nextRound      lda mode
                beq +
                lda roundIndex
                cmp #roundsForTwo-1
                bne +
                jmp showResult
+               inc roundIndex
                sed
                lda round
                clc
                adc #1
                cld
                bcc +
                lda #$99
+               sta round
                jsr setupRound
                lda #openingHeadStart
                sta headStart
                jsr prepareLevel
                jmp levelBanner
