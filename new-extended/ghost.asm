; The ghost joins the hunt from the fifth round on. It drifts straight through walls towards the
; runner, so no corner stays safe, but it is slower than a walking serpent. Whoever it touches
; freezes for a second and loses half a full breath. That can be the runner in front of the chaser,
; or a chaser the runner has led into it. Then the ghost fades and withdraws for a while.

ghostSpeed      .byte 0,0,72,86,100           ; Per axis, in 1/256 unit per tick, for each step of danger.
ghostRestTicks  = 200
ghostStartTicks = 100

resetGhost      lda #0
                sta ghostFraction
                sta ghostStep
                sta ghostStep+1
                sta ghostFreeze
                sta ghostFreeze+1
                lda #ghostStartTicks
                sta ghostRest
                lda #80                       ; It waits in the middle of the field.
                sta ghostX
                sta ghostHomeX
                lda #50
                sta ghostY
                sta ghostHomeY
                rts

; Count down after movement so a new hit blocks the next 50 game ticks.
; In: level, roles, positions. Out: ghost position, freeze timers, breath. Clobbers: A, X, Y.
advanceGhost    ldx #1
_thaw           lda ghostFreeze,x
                beq +
                dec ghostFreeze,x
+               dex
                bpl _thaw
                ldx danger
                cpx #2
                bcc _rest
                lda headStart
                bne _rest                     ; Never penalise a chaser that has to wait.
                lda ghostHomeX
                sta targetX
                lda ghostHomeY
                sta targetY
                lda ghostRest
                beq _hunt
                dec ghostRest
                jmp _move
_rest           rts
_hunt           lda chaser
                eor #1
                tay
                lda playerX,y
                sta targetX
                lda playerY,y
                sta targetY
_move           ldy #1                        ; The way of the next step, for the drawing between two units.
_way            lda targetX,y
                sec
                sbc ghostX,y
                beq +
                lda #1
                bcs +
                lda #255
+               sta ghostStep,y
                dey
                bpl _way
                lda ghostFraction
                clc
                adc ghostSpeed,x
                sta ghostFraction
                bcc _touch
                ldx #1
_axis           lda ghostX,x
                cmp targetX,x
                beq +
                inc ghostX,x
                bcc +
                dec ghostX,x
                dec ghostX,x
+               dex
                bpl _axis
_touch          lda ghostRest
                bne _done
                ldx #1
_player         jsr ghostGap
                cmp #7
                bcs _next
                lda #freezeEffect
                jsr startEffect
                lda #gameFramesPerSecond
                sta ghostFreeze,x
                lda sprintEnergy,x
                sec
                sbc #maxSprintEnergy/2
                bcs +
                lda #0
+               sta sprintEnergy,x
                lda #ghostRestTicks
                sta ghostRest
                lda #160                      ; Withdraw to the other side of the field.
                sec
                sbc playerX,x
                sta ghostHomeX
                lda #108
                sec
                sbc playerY,x
                sta ghostHomeY
_next           dex
                bpl _player
_done           rts

; In: X player. Out: A distance to the ghost along both axes. Clobbers: distanceScratch.
ghostGap        lda ghostY
                sec
                sbc playerY,x
                jsr absoluteDifference
                sta distanceScratch
                lda ghostX
                sec
                sbc playerX,x
                jsr absoluteDifference
                clc
                adc distanceScratch
                rts

; Let a running rival flee from the ghost while that is the nearer danger. Weak rivals ignore it.
; In: X rival, separation from the chaser. Out: threat position, node and separation.
; Clobbers: A, Y.
watchGhost      ldy opposingPlayer
                lda playerX,y
                sta threatX
                lda playerY,y
                sta threatY
                cpx chaser
                beq _done
                lda danger
                cmp #2
                bcc _done
                lda ghostRest
                bne _done
                jsr ghostGap
                cmp separation
                bcs _done
                ldy rival
                cmp rivalFear,y
                bcs _done
                sta separation
                lda ghostX
                sta targetX
                sta threatX
                lda ghostY
                sta targetY
                sta threatY
                jsr positionToNode
                sta opponentNode
_done           rts

rivalFear       .byte 0,0,16,24,24,28,36,40
