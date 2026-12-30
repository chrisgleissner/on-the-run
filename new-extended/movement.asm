; Walk with the 2K rest ticks and alternating axes. FIRE uses the
; extended sprint cadence while the player has breath.
movePlayer      lda ghostFreeze,x
                beq +
                rts
+               lda computerControlled,x
                beq _human
                lda computerStick,x
                jmp _input
_human          lda ciaJoystickTwo,x
                eor #$ff
_input          and #stickAll
                sta stick
                and #stickDirections
                beq _recharge
                sta travelDirection,x
                lda #0
                sta motionIdle,x
                lda stick
                and #stickFire
                beq _recharge
                lda sprintEnergy,x
                beq _walk
        ; One unit per tick at length eight, two at length sixty-four.
        ; Keep fractional breath debt across rests and changes in length.
                dec sprintEnergy,x
                ldy serpentLength,x
                lda breathCost,y
                clc
                adc breathDebt,x
                sta breathDebt,x
                cmp #breathDebtUnit
                bcc _sprint
                sbc #breathDebtUnit
                sta breathDebt,x
                lda sprintEnergy,x
                beq _sprint
                dec sprintEnergy,x
_sprint         lda stick
                and #stickVertical
                beq _sprintStep
                lda stick
                and #stickHorizontal
                beq _sprintStep
        ; Skip every fourth diagonal tick, taking both axes on overflow.
                inc diagonalPhase,x
                lda diagonalPhase,x
                and #stickVertical
                bne _sprintStep
                rts
_sprintStep     lda movementFraction,x
                clc
                adc #sprintSpeed
                sta movementFraction,x
                bcs +
                rts
+               lda playerX,x
                sta previousX
                lda playerY,x
                sta previousY
                lda #1
                sta moveAxis
                jsr _tryAxis
                bcc +
                lda targetX
                sta playerX,x
+               dec moveAxis
                jsr _tryAxis
                bcc +
                lda targetY
                sta playerY,x
+               jmp advanceTrail
_recharge       lda stick
                and #stickDirections
                beq +
                lda frame
                and #4
                bne _walk
+               lda frame
                and #stickVertical
                bne _checkIdle
                lda sprintEnergy,x
                cmp #maxSprintEnergy
                beq _checkIdle
                inc sprintEnergy,x
_checkIdle      lda stick
                and #stickDirections
                beq _idle
_walk
                lda frame
                and #7
                beq _done
                cmp #5
                beq _done
                and #1
                sta moveAxis
                jsr _tryAxis
                bcs _commit
                lda moveAxis
                eor #1
                sta moveAxis
                jsr _tryAxis
                bcc _done
_commit         lda playerX,x
                sta previousX
                lda playerY,x
                sta previousY
                lda targetX
                sta playerX,x
                lda targetY
                sta playerY,x
                jmp advanceTrail
_idle           lda motionIdle,x
                cmp #255
                beq _done
                inc motionIdle,x
_done           rts

_tryAxis        lda playerX,x
                sta targetX
                lda playerY,x
                sta targetY
                lda moveAxis
                bne _horizontal
                lda stick
                and #stickVertical
                cmp #stickUp
                beq _up
                cmp #stickDown
                bne _blocked
                inc targetY
                bne positionFits
_up             dec targetY
                jmp positionFits
_horizontal     lda stick
                and #stickHorizontal
                cmp #stickLeft
                beq _left
                cmp #stickRight
                bne _blocked
                inc targetX
                bne positionFits
_left           dec targetX
                jmp positionFits
_blocked        clc
                rts

; Check the proposed head against the field bounds and wall map.
; In: target coordinates, X player. Out: carry set if clear.
; Clobbers: A, Y.
positionFits    lda targetX
                cmp #fieldMinX
                bcc _outsideField
                cmp #fieldMaxX+1
                bcs _outsideField
                lda targetY
                cmp #fieldMinY
                bcc _outsideField
                cmp #fieldMaxY+1
                bcs _outsideField
                jmp headClearsWalls
_outsideField   clc
                rts
