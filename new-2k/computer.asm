; Build active-low joystick directions for a computer player.
; The runner chooses a corner or the gold. The chaser approaches the runner.

; Steer the computer toward the runner, gold or a distant corner.
; In: X computer player. Out: movement applied as if it were a joystick.
; Clobbers: A, Y.
chooseComputerStick
                cpx chaser
                beq _targetRunner
                lda escapeTicks
                beq _chooseEscape
                dec escapeTicks
                bne _headForCorner
_chooseEscape   lda headDistance
                cmp #fleeDistance
                bcs _targetGold
                ; Commit to an escape route so the runner does not turn back
                ; toward gold as soon as the chaser falls a few steps behind.
                lda #escapeCommitment
                sta escapeTicks
                ldy chaser
                lda playerX,y
                cmp #escapeSplitX
                lda #0
                rol
                sta scratchByte
                lda playerY,y
                cmp #escapeSplitY
                lda scratchByte
                rol
                tay
                lda farCorner,y
                sta escapeCorner
_headForCorner  lda escapeCorner
                and #3
                tay
                lda cornerX,y
                cmp playerX,x
                bne _useCorner
                lda cornerY,y
                cmp playerY,x
                bne _useCorner
                ; Keep moving clockwise if the runner gets to its corner.
                inc escapeCorner
                jmp _headForCorner
_useCorner      lda cornerX,y
                sta targetX
                lda cornerY,y
                bne _setTargetY
_targetGold     lda goldX
                sta targetX
                lda goldY
                bne _setTargetY
_targetRunner   txa
                eor #1
                tay
                lda playerX,y
                sta targetX
                lda playerY,y
_setTargetY     sta targetY
                ; Crossing the island's row requires a waypoint at one end.
                ; Choose by the current half of the island so the choice
                ; stays stable as the head walks out toward that end.
                cmp #wallTop
                bcc _targetAbove
                cmp #wallBottom
                bcc _readDirections
                lda playerY,x
                cmp #wallBottom
                bcs _readDirections
                bcc _detour
_targetAbove    lda playerY,x
                cmp #wallTop
                bcc _readDirections
_detour         lda wallLeft
                clc
                adc #wallWidth/2
                cmp playerX,x
                bcc _rightEnd
                lda wallLeft
                sec
                sbc #1
                bne +
_rightEnd       lda wallRight
+               sta targetX
_readDirections lda #stickReleased
                ldy playerX,x
                cpy targetX
                beq +
                lda #stickPressLeft
                bcs +
                lda #stickPressRight
+               ldy playerY,x
                cpy targetY
                beq _applyDirection
                bcc _down
                and #stickPressUp
                bne _applyDirection
_down           and #stickPressDown
_applyDirection jmp applyStick

; Clockwise from top left. The far corner is opposite the chaser's quadrant.
cornerX         .byte fieldMinX,fieldMaxX,fieldMaxX,fieldMinX
cornerY         .byte fieldMinY,fieldMinY,fieldMaxY,fieldMaxY
farCorner       .byte 2,1,3,0
