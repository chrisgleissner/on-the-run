; Move a serpent at one of four speeds and ease it round wall corners.
; Speeds are Euclidean: a diagonal covers the same ground as a straight line.

; Read the controls of one player and move by zero, one or two steps.
; In: X player. Out: new position, trail and sprint energy.
; Clobbers: A, Y.
movePlayer      lda ghostFreeze,x
                beq +
                rts
+               lda computerControlled,x
                beq _human
                lda computerStick,x
                jmp _input
_human          lda mode                      ; A single player may use either port.
                bne _own
                jsr readMenuStick
                jmp _input
_own            lda ciaJoystickTwo,x
                eor #$ff
_input          and #stickAll
                sta stick
                and #stickFire
                bne +
                sta exhausted,x               ; Releasing FIRE allows the next sprint.
+               lda stick
                and #stickDirections
                bne _travel
                lda motionIdle,x
                cmp #255
                beq +
                inc motionIdle,x
+               lda #idleRechargeMask
                jmp recharge

_travel         sta travelDirection,x
                lda #0
                sta motionIdle,x
                ldy #0
                lda stick
                and #stickVertical
                beq _straight
                lda stick
                and #stickHorizontal
                beq _straight
                lda slideFlag,x               ; Along a wall, use the straight speed.
                bne _straight
                iny
_straight       lda stick
                and #stickFire
                beq _walk
                lda exhausted,x
                bne _walk
                lda sprintEnergy,x
                beq _tired
                jsr spendBreath
                iny
                iny
                bne _advance
_tired          inc exhausted,x
_walk           lda #movingRechargeMask
                jsr recharge
_advance        lda movementFraction,x
                clc
                adc speedLow,y
                sta movementFraction,x
                lda speedHigh,y
                adc #0
                sta stepCount
                beq _done                     ; A tick without a step keeps the flag of the last one.
                lda #0
                sta slideFlag,x
_step           lda stepCount
                beq _done
                dec stepCount
                jsr stepOnce
                jmp _step
_done           rts

; Take one unit on each requested axis, or slide toward an opening beside a corner.
; In: X player and stick. Out: position, trail and slide flag.
; Clobbers: A, Y.
stepOnce        lda playerX,x
                sta previousX
                lda playerY,x
                sta previousY
                lda #0
                sta stepsMade
                lda #1
                sta moveAxis
                jsr tryAxis
                bcc +
                lda targetX
                sta playerX,x
                inc stepsMade
+               dec moveAxis
                jsr tryAxis
                bcc +
                lda targetY
                sta playerY,x
                inc stepsMade
+               lda stepsMade
                bne _moved
                jsr easeRoundCorner
_moved          cmp #1
                bne +
                sta slideFlag,x
+               lda playerX,x                 ; The way of this step, for the drawing between two units.
                sec
                sbc previousX
                sta headStepX,x
                lda playerY,x
                sec
                sbc previousY
                sta headStepY,x
                beq +
                lda headStepX,x
                eor #1
                and #1
+               sta stampUpright
                jmp advanceTrail

; Head for the nearest opening when a wall blocks a single requested direction.
; A one-tile passage leaves no vertical slack, so this replaces pixel-exact steering.
; In: X player, stick. Out: A one if the head moved sideways, else zero.
; Clobbers: A, Y.
easeRoundCorner lda stick
                and #stickHorizontal
                beq _vertical
                lda stick
                and #stickVertical
                bne _none                     ; Both axes are blocked: a real corner.
                lda #1
                bne +
_vertical       lda #0
+               sta moveAxis
                ldy #0
_try            sty cornerIndex
                jsr tryAxis.target
                ldy cornerIndex
                lda moveAxis
                beq _offsetX
                lda targetY
                clc
                adc cornerOffset,y
                sta targetY
                bne _test
_offsetX        lda targetX
                clc
                adc cornerOffset,y
                sta targetX
_test           jsr positionFits
                bcs _open
                ldy cornerIndex
                iny
                cpy #cornerOffsetEnd-cornerOffset
                bne _try
_none           lda #0
                rts
_open           lda playerX,x
                sta targetX
                lda playerY,x
                sta targetY
                lda cornerIndex               ; Even entries lead down or right.
                lsr
                lda #1
                bcc +
                lda #255
+               ldy moveAxis
                beq _nudgeX
                clc
                adc targetY
                sta targetY
                bne _commit
_nudgeX         clc
                adc targetX
                sta targetX
_commit         jsr positionFits
                bcc _none
                lda targetX
                sta playerX,x
                lda targetY
                sta playerY,x
                lda #1
                rts

cornerOffset    .char 1,-1,2,-2,3,-3,4,-4
cornerOffsetEnd

; Propose and test one step on the current axis.
; In: X player, stick and axis. Out: target coordinates, carry set if the step fits.
; Clobbers: A, Y.
tryAxis         .block
                jsr target
                bcc _rts
                jmp positionFits
_rts            rts
target          lda playerX,x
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
                bne _no
                inc targetY
                sec
                rts
_up             dec targetY
                sec
                rts
_horizontal     lda stick
                and #stickHorizontal
                cmp #stickLeft
                beq _left
                cmp #stickRight
                bne _no
                inc targetX
                sec
                rts
_left           dec targetX
                sec
                rts
_no             clc
                rts
                .bend

; Spend one unit per tick at length eight and two at length sixty-four.
; Fractional breath debt carries over rests and changes in length.
; In: X player with energy. Out: less energy; Y preserved.
; Clobbers: A.
spendBreath     dec sprintEnergy,x
                sty savedSpeed
                ldy serpentLength,x
                lda breathCost,y
                ldy savedSpeed
                clc
                adc breathDebt,x
                sta breathDebt,x
                cmp #breathDebtUnit
                bcc _done
                sbc #breathDebtUnit
                sta breathDebt,x
                lda sprintEnergy,x
                beq _done
                dec sprintEnergy,x
_done           rts

; Regain one unit of breath whenever the masked tick counter is zero.
; In: A mask, X player. Out: at most one more unit; Y preserved.
; Clobbers: A.
recharge        and frame
                bne _done
                lda sprintEnergy,x
                cmp #maxSprintEnergy
                bcs _done
                inc sprintEnergy,x
_done           rts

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

; Walk straight, walk diagonally, sprint straight, sprint diagonally: units per tick and axis.
speedLow        .byte <walkSpeed,<walkDiagonalSpeed,<sprintSpeed,<sprintDiagonalSpeed
speedHigh       .byte >walkSpeed,>walkDiagonalSpeed,>sprintSpeed,>sprintDiagonalSpeed
