; Choose long-range objectives for each computer role.
; The steering code can override these goals at short range.

; Choose the head, an intercept, gold or the runner's tail.
; In: X chaser and cached opponent state. Out: A target node.
; Clobbers: A, Y.
chaseGoal       ldy rival
                lda starChase,y
                jsr starGoal
                bcc +
                rts
+               ldy opposingPlayer
                lda computerControlled,y
                bne +
                lda motionIdle,y
                cmp #stationaryTargetFrames
                bcs _head
+               lda computerStyle,x
                beq _head
                cmp #1
                beq _intercept
                cmp #2
                beq _gold
                ldy opposingPlayer
                lda visibleLength,y
                cmp #tailPursuitMinLength
                bcc _head
                lda trailTail,y
                tay
                lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                ldy rival
                lda rivalSkills,y
                and #thriftySkill
                beq _tail
                jsr goalDistance
                clc
                adc #tailPursuitMargin
                cmp separation
                bcs _head
_tail           jmp positionToNode
_intercept
                ldy opposingPlayer
                lda travelDirection,y
                and #stickDirections
                beq _head
                sta stick
                lda opponentNode
                sta prediction
                lda #interceptSteps
                sta predictionSteps
_predict
                ldy stick
                lda directionForStick,y
                sta directionIndex
                ldy prediction
                jsr getNeighbour
                bcc _predicted
                lda wallMap,y
                bne _predicted
                sty prediction
                dec predictionSteps
                bne _predict
_predicted
                lda prediction
                rts
_gold           ldy opposingPlayer
                jsr chooseGold
                jmp positionToNode
_head           lda opponentNode
                rts

; Evaluate both landmarks from the specified player's position.

; Choose the nearer of the two gold sites from a given player.
; In: X current computer, Y player used for distances. Out: target coordinates; X restored.
; Clobbers: A.
chooseGold
                stx goalOwner
                tya
                tax
                lda goldPositionX
                sta targetX
                lda goldPositionY
                sta targetY
                jsr goalDistance
                sta firstGoldDistance
                lda goldPositionX+1
                sta targetX
                lda goldPositionY+1
                sta targetY
                jsr goalDistance
                cmp firstGoldDistance
                bcc _chosen
                lda goldPositionX
                sta targetX
                lda goldPositionY
                sta targetY
_chosen         ldx goalOwner
                rts

; Measure axis-sum distance to the target.
; In: X player and target coordinates. Out: A distance.
; Clobbers: A.
goalDistance
                lda targetX
                sec
                sbc playerX,x
                jsr absoluteDifference
                sta distanceScratch
                lda targetY
                sec
                sbc playerY,x
                jsr absoluteDifference
                clc
                adc distanceScratch
                rts

; A long runner values the safe route more, especially on medium and hard.

; Pick gold, a double-back route or a safer landmark.
; In: X runner and cached opponent and separation. Out: A target node, or noRouteNode to search for one.
; Clobbers: A, Y.
fleeGoal
                lda separation
                cmp #cautiousEscapeRange
                bcs +
                jmp _escape
+
                ldy rival
                lda starRun,y
                jsr starGoal
                bcc +
                rts
+
                lda computerStyle,x
                cmp #1
                beq _escape
                cmp #2
                beq _double
                lda computerStyle,x
                cmp #3
                beq _riskGold
                ldy rival
                lda rivalSkills,y
                and #guardSkill
                beq _chooseGold
                lda serpentLength,x
                lsr
                lsr
                clc
                adc #longRunnerSafetyBase
                cmp separation
                bcs _escape
_chooseGold
                txa
                tay
                jsr chooseGold
                jsr goalDistance
                sta bestDistance
                stx goalOwner
                ldx opposingPlayer
                jsr goalDistance
                ldx goalOwner
                sec
                sbc bestDistance
                bcc _escape
                cmp #goldSafetyMargin
                bcc _escape
                jmp positionToNode
_riskGold
                txa
                tay
                jsr chooseGold
                jsr goalDistance
                cmp #riskyGoldRange
                bcs _escape
                jmp positionToNode
_double         lda separation
                cmp #doubleBackRange
                bcs _escape
                lda trailTail,x
                tay
                lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                jsr goalDistance
                cmp #doubleBackMinDistance
                bcc _escape
                cmp separation
                bcs _escape
                jmp positionToNode
_escape         jsr looksAhead
                bcc +
                lda #noRouteNode
                rts
+               lda #0
                sta bestDistance
                sta candidate
                lda playerNode
                sta chosenEscapeNode
_loop           ldy candidate
                lda escapeNodes,y
                tay
                lda wallMap,y
                bne _next
                cpy playerNode
                beq _next
                lda nodeX,y
                sec
                sbc threatX
                jsr absoluteDifference
                sta targetX
                lda nodeY,y
                sec
                sbc threatY
                jsr absoluteDifference
                clc
                adc targetX
                sta targetX
                lda nodeX,y
                sec
                sbc playerX,x
                jsr absoluteDifference
                sta targetY
                lda nodeY,y
                sec
                sbc playerY,x
                jsr absoluteDifference
                clc
                adc targetY
                lsr
                sta targetY
                lda targetX
                sec
                sbc targetY
                bcc _next
                pha
                lda computerStyle,x
                cmp #1
                bne _restoreEscapeRating
        ; A shared row or column leaves fewer walls to hide behind.
                lda nodeX,y
                eor threatX
                and #$e0
                beq _exposed
                lda nodeY,y
                eor threatY
                and #$f0
                bne _restoreEscapeRating
_exposed
                pla
                sec
                sbc #exposedLandmarkPenalty
                bcc _next
                jmp _compare
_restoreEscapeRating
                pla
_compare
                cmp bestDistance
                bcc _next
                sta bestDistance
                sty chosenEscapeNode
_next           inc candidate
                lda candidate
                cmp #escapeEnd-escapeNodes
                beq +
                jmp _loop
+               lda chosenEscapeNode
                rts

; Tell whether a runner searches for its way out at present. Strong rivals do so as long as they follow
; plan 1, so the plans of a rival also set how often it is careless.
; In: X runner. Out: carry set if it does. Clobbers: A, Y.
looksAhead      ldy rival
                lda rivalSkills,y
                and #farsightSkill
                beq +
                lda computerStyle,x
                lsr
                beq _done                     ; Plan 1 leaves its bit in the carry.
+               clc
_done           rts

; Go for the star when it can be reached in time.
; In: A signed allowance added to the opponent's distance or zero to ignore the star, X player.
; Out: carry set and A target node if worthwhile. Clobbers: A, Y.
starGoal        sta starAllowance
                tay
                beq _no
                lda goldPositionX+starSlot
                beq _no
                sta targetX
                lda goldPositionY+starSlot
                sta targetY
                jsr goalDistance
                sta bestDistance
                stx goalOwner
                ldx opposingPlayer
                jsr goalDistance
                ldx goalOwner
                clc
                adc starAllowance
                bit starAllowance
                bmi +
                bcs _yes                      ; Beyond 255: certainly nearer.
                bcc _compare
+               bcc _no                       ; The margin exceeds the opponent's distance.
_compare        cmp bestDistance
                bcc _no
_yes            jsr positionToNode
                sec
                rts
_no             clc
                rts

