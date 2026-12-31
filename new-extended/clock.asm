; Advance the clock of a turn. When it runs out, the runner has escaped.
; In: levelElapsed, turnLimit, chaser. Out: updated clock, or the turn decided. Clobbers: A, X, Y.
updateMatchClock
                lda headStart                 ; The clock waits for the chaser.
                bne _done
                dec framesToSecond
                bne _done
                lda #gameFramesPerSecond
                sta framesToSecond
                inc levelElapsed
                lda turnLimit
                sec
                sbc levelElapsed
                beq _over
                cmp #warningSeconds+1
                bcs _done
                lda #clockEffect
                jmp startEffect
_over           lda chaser
                eor #1
                tax
                jmp endTurn
_done           rts
