; Plan routes incrementally with one working and one published distance page per player.
; Steering uses the last published route while a replacement is being built.

distancePageBase     = $c200
searchQueueBase  = $c600

; Discard both plans and clear their last stick input.
; In: none. Out: both computer routes invalidated.
; Clobbers: A.
resetComputerRoutes
                lda #0
                sta computerStick
                sta computerStick+1
                lda #255
                sta plannedChaser
                sta plannedChaser+1
                lda #0
                sta clearSearchPasses
                sta clearSearchPasses+1
                rts

; Update the computers in runner-first order when raster time permits.
; In: current roles and controls. Out: new computer stick masks.
; Clobbers: A, X, Y.
updateComputers
                ldx chaser
                txa
                eor #1
                tax
                jsr _plan
                ldx chaser
                lda headStart
                bne _done

; Plan for one player if it is computer-controlled and there is raster time.
; In: X player. Out: updated stick when eligible. Clobbers: A, X, Y.
_plan           lda computerControlled,x
                beq _done
                sta planMissed
        ; Keep the previous stick on a busy frame. Steering never borrows
        ; the time reserved for sound and the next video tick.
                lda vicRaster
                cmp #frameRaster
                bcs +
                cmp #computerWorkDeadlineNtsc
                bcc +
                ldy computerControlled        ; Two computers on NTSC need an earlier limit.
                beq _late
                ldy videoStandard
                beq _done
_late           cmp #computerWorkDeadline
                bcs _done
+               stx activePlayer
                lda #0
                sta planMissed
                jsr chooseComputerStick
                ldx activePlayer
                sta computerStick,x
_done           rts

; Choose a route and steer toward its current waypoint.
; In: X computer player, active player scratch set. Out: A active-high stick, X restored.
; Clobbers: A, Y.
chooseComputerStick
                txa
                eor #1
                tay
                sty opposingPlayer
                lda playerX,y
                sta targetX
                lda playerY,y
                sta targetY
                jsr positionToNode
                sta opponentNode
                lda targetX
                sec
                sbc playerX,x
                jsr absoluteDifference
                sta separation
                lda targetY
                sec
                sbc playerY,x
                jsr absoluteDifference
                clc
                adc separation
                sta separation
                lda playerX,x
                sta targetX
                lda playerY,x
                sta targetY
                jsr positionToNode
                sta playerNode
                jsr watchGhost
                lda chaser
                cmp plannedChaser,x
                beq _timer
                sta plannedChaser,x
                lda #255
                sta publishedGoal,x
                sta waypointNode,x
                lda #0
                sta reactionFrames,x
                sta queueReadIndex,x
                sta queueWriteIndex,x
                sta clearSearchPasses,x
                sta styleTime,x
_timer          lda styleTime,x
                beq _style
                dec styleTime,x
                jmp _reaction
_style          jsr nextRandom
                and #strategyJitterMask
                adc #strategyMinFrames
                sta styleTime,x
                ldy rival
                lda runPlans,y
                cpx chaser
                bne +
                lda chasePlans,y
+               sta planBits
                jsr nextRandom
                and #strategyMask             ; Shift the chosen pair of bits down.
                tay
                lda planBits
-               dey
                bmi +
                lsr
                lsr
                bpl -
+               and #strategyMask
                sta computerStyle,x
_reaction
                lda reactionFrames,x
                beq _choose
                dec reactionFrames,x
                jmp _spread
_choose         lda queueReadIndex,x
                cmp queueWriteIndex,x
                bne _spread
                cpx chaser
                bne _flee
                jsr chaseGoal
                jmp _plan
_flee           jsr fleeGoal
_plan           ldy rival
                pha
                cpx chaser
                bne +
                lda reaction,y
                bne ++
+               lda fleeDelay,y
+               sta reactionFrames,x
                pla
                cmp publishedGoal,x
                beq _spread
                sta searchGoal,x
                jsr startSearch
_spread         jsr searchSlice
                ldx activePlayer
                lda paceCount,x               ; Spread the pauses of a slower rival evenly.
                sec
                adc pace
                sta paceCount,x
                bcs +
                jmp _idle
+               cpx chaser
                bne _route
        ; Take clear diagonals when pursuing the head or when it is close
        ; enough to override a plan to intercept, wait or hunt the tail.
                lda separation
                cmp #directChaseRange
                bcc _checkDirectPath
                ldy opposingPlayer
                lda computerControlled,y
                bne _stylePursuit
                lda motionIdle,y
                cmp #stationaryTargetFrames
                bcs _checkDirectPath
_stylePursuit
                ldy rival
                lda rivalSkills,y
                and #directSkill
                bne _checkDirectPath
                lda computerStyle,x
                and #strategyMask
                bne _route
_checkDirectPath
                jsr clearPursuit
                bcc _route
_direct         lda #noRouteNode
                sta waypointNode,x
                ldy opposingPlayer
                lda playerX,y
                sta targetX
                lda playerY,y
                sta targetY
                jmp _steer
_route          lda publishedGoal,x
                cmp #noRouteNode
                bne +
                jmp _idle
+               lda waypointNode,x
                cmp #noRouteNode
                beq _pick
                tay
                lda nodeX,y                   ; A sprint covers two units per tick, so near is enough.
                clc
                sbc playerX,x
                cmp #1
                bcc +
                cmp #254
                bcc _centre
+               lda nodeY,y
                clc
                sbc playerY,x
                cmp #1
                bcc _pick
                cmp #254
                bcc _centre
_pick           cpx chaser
                beq _path
                lda headStart
                bne _evade
                lda separation
                ldy rival
                cmp escapeNear,y
                bcs _path
_evade          jsr escapeStep
                jmp _waypoint
_path           ldy playerNode
                lda (publishedDistances),y
                beq _destination
                sta bestDistance
                lda #noRouteNode
                sta candidateNode
                lda #3
                sta directionIndex
_scanRouteNeighbours
                ldy playerNode
                jsr getNeighbour
                bcc _nextRouteDirection
                lda (publishedDistances),y
                cmp bestDistance
                bcs _nextRouteDirection
                sta bestDistance
                sty candidateNode
_nextRouteDirection
                dec directionIndex
                bpl _scanRouteNeighbours
_waypoint
                lda candidateNode
                cmp #noRouteNode
                beq _idle
                sta waypointNode,x
                tay
_centre         lda nodeX,y
                sta targetX
                lda nodeY,y
                sta targetY
                jmp _steer
_destination
                ldy #0
                jsr goldAtDestination
                bcs _steer
                ldy #1
                jsr goldAtDestination
                bcs _steer
                ldy #starSlot
                jsr goldAtDestination
                bcs _steer
                cpx chaser
                bne _idle
                lda separation
                cmp #arrivalChaseRange
                bcs _idle
                jmp _direct
_steer          jsr steering
                ldy rival
                lda separation
                cmp sprintNear,y
                bcs _returnStick
                cpx chaser
                beq _chaseSprint
                lda computerStyle,x
                cmp #3
                bne _chaseSprint
                lda separation
                cmp #riskSprintRange
                bcs _returnStick
_chaseSprint
                lda sprintEnergy,x
                cmp #minimumComputerSprint
                bcc _returnStick
                lda stick
                ora #stickFire
                rts
_returnStick    lda stick
                rts
_idle           lda #0
                rts

; The bounding rectangle includes the head's opaque pixels. A clear
; rectangle makes direct diagonal steering safe even near tile corners.

; Test the rectangular corridor from one head to the other.
; In: X player and cached opponent and separation. Out: carry set if unobstructed.
; Clobbers: A, Y.
clearPursuit
                lda separation
                cmp #directPathMaxRange
                bcs _blocked
                ldy opposingPlayer
                lda playerX,x
                cmp playerX,y
                bcc +
                lda playerX,y
+               sec
                sbc #headWallRadiusX
                lsr
                lsr
                lsr
                sta sightLeft
                lda playerX,x
                cmp playerX,y
                bcs +
                lda playerX,y
+               clc
                adc #headWallRadiusX
                lsr
                lsr
                lsr
                sec
                sbc sightLeft
                sta sightWidth
                lda playerY,x
                cmp playerY,y
                bcs +
                lda playerY,y
+               sec
                sbc #wallMapTop-headWallBottom
                lsr
                lsr
                lsr
                sta sightBottom
                lda playerY,x
                cmp playerY,y
                bcc +
                lda playerY,y
+               sec
                sbc #wallMapTop+headWallTop
                lsr
                lsr
                lsr
                sta sightRow
_row            ldy sightRow
                lda mapRow,y
                clc
                adc sightLeft
                tay
                lda sightWidth
                sta distanceScratch
-               lda wallMap,y
                bne _blocked
                iny
                dec distanceScratch
                bpl -
                inc sightRow
                lda sightBottom
                cmp sightRow
                bcs _row
_clear          sec
                rts
_blocked        clc
                rts

; Near a tag, take the available step that opens the largest gap now.

; Rate the neighbouring tiles by distance from the chaser.
; In: X runner and cached opponent position. Out: best neighbour or 255 in candidate node.
; Clobbers: A, Y.
escapeStep
                lda #noRouteNode
                sta candidateNode
                lda #0
                sta bestDistance
                lda #3
                sta directionIndex
_step           ldy playerNode
                jsr getNeighbour
                bcc _next
                lda wallMap,y
                bne _next
                lda nodeX,y
                sec
                sbc threatX
                jsr absoluteDifference
                sta distanceScratch
                lda nodeY,y
                sec
                sbc threatY
                jsr absoluteDifference
                clc
                adc distanceScratch
                cmp bestDistance
                bcc _next
                sta bestDistance
                sty candidateNode
_next           dec directionIndex
                bpl _step
                rts

; Convert the target position to active-high direction bits.
; In: X player and target coordinates. Out: stick mask in scratch.
; Clobbers: A.
steering
                lda #0
                sta stick
                lda targetX
                cmp playerX,x
                beq _vertical
                lda #stickRight
                bcs +
                lda #stickLeft
+               sta stick
_vertical
                lda targetY
                cmp playerY,x
                beq _done
                lda #stickDown
                bcs +
                lda #stickUp
+               ora stick
                sta stick
_done           rts

; Check whether one gold piece lies in the current tile.
; In: Y gold slot and cached player tile. Out: carry and target coordinates.
; Clobbers: A, Y.
goldAtDestination
                lda goldPositionX,y
                sta targetX
                lda goldPositionY,y
                sta targetY
                jsr positionToNode
                cmp playerNode
                beq +
                clc
                rts
+               sec
                rts

; Convert logical position to a wall-map node, clamping the bottom row.
; In: target coordinates. Out: A node index.
; Clobbers: A, Y.
positionToNode  lda targetY
                sec
                sbc #wallMapTop
                lsr
                lsr
                lsr
                cmp #mapHeight
                bcc +
                lda #mapHeight-1
+               tay
                lda targetX
                lsr
                lsr
                lsr
                clc
                adc mapRow,y
                rts

; Take the magnitude of the preceding eight-bit subtraction.
; In: A difference, carry set if no borrow. Out: A unsigned magnitude.
; Clobbers: A.
absoluteDifference
                bcs +
                eor #255
                clc
                adc #1
+               rts

; Schedule a search in the other distance page.
; In: X player, search goal already set. Out: working page and queue initialized.
; Clobbers: A.
startSearch
                lda searchBank,x
                eor #1
                sta searchBank,x
                lda #2
                sta clearSearchPasses,x
                lda #0
                sta queueReadIndex,x
                lda #1
                sta queueWriteIndex,x
                rts

; Clear half of the working distance page and seed it on the second pass.
; In: X player and working pointers. Out: initialized search page and queue.
; Clobbers: A, Y.
clearSearch
                ldy #0
                dec clearSearchPasses,x
                beq +
                ldy #128
+               lda #255
_clearDistanceEntry
                sta (workingDistances),y
                iny
                tya
                and #127
                bne _continueClear
                lda clearSearchPasses,x
                bne _done
                ldy #0
                jmp _first
_continueClear  lda #255
                bne _clearDistanceEntry
_first
                lda searchGoal,x
                sta (searchQueue),y
                tay
                lda #0
                sta (workingDistances),y
                sta queueReadIndex,x
                lda #1
                sta queueWriteIndex,x
_done           rts

; Expand up to seven queued nodes, publishing the page when complete.
; In: X player and current search state. Out: progress or published route.
; Clobbers: A, Y.
searchSlice
                jsr pointToSearchPages
                lda clearSearchPasses,x
                beq +
                jmp clearSearch
+               lda #searchNodesPerTick
                sta searchBudget
_node           lda queueReadIndex,x
                cmp queueWriteIndex,x
                beq _publish
                tay
                lda (searchQueue),y
                sta candidateNode
                tay
                lda (workingDistances),y
                clc
                adc #1
                sta bestDistance
                lda #3
                sta directionIndex
_neighbor
                ldy candidateNode
                jsr getNeighbour
                bcc _next
                lda wallMap,y
                bne _next
                lda (workingDistances),y
                cmp #unvisitedDistance
                bne _next
                lda bestDistance
                sta (workingDistances),y
                tya
                ldy queueWriteIndex,x
                sta (searchQueue),y
                inc queueWriteIndex,x
_next           dec directionIndex
                bpl _neighbor
                inc queueReadIndex,x
                dec searchBudget
                bne _node
                lda queueReadIndex,x
                cmp queueWriteIndex,x
                beq _publish
                rts
_publish
                lda searchGoal,x
                sta publishedGoal,x
                lda workingDistances+1
                sta publishedDistances+1
                sta publishedPage,x
                rts

; Resolve one neighbour without wrapping off the map.
; In: Y origin node and direction index. Out: Y neighbour when carry set.
; Clobbers: A, Y.
getNeighbour
                sty originNode
                lda nodeExitMask,y
                ldy directionIndex
                and directionBit,y
                beq _edge
                lda neighbourOffset,y
                clc
                adc originNode
                tay
                sec
                rts
_edge           clc
                rts

; Set pointers to the published distances, working distances and queue.
; In: X player. Out: three page-aligned pointers.
; Clobbers: A.
pointToSearchPages
                lda #0
                sta publishedDistances
                sta workingDistances
                sta searchQueue
                txa
                asl
                ora searchBank,x
                clc
                adc #>distancePageBase
                sta workingDistances+1
                lda publishedPage,x
                sta publishedDistances+1
                txa
                ora #>searchQueueBase
                sta searchQueue+1
                rts

directSkill     = 1
guardSkill      = 2
thriftySkill    = 4
directionBit  .byte 1,2,4,8
neighbourOffset .byte 256-mapWidth,mapWidth,255,1
escapeNodes .byte 0,10,19,64,70,75,100,119,144,149,155,200,209,219
escapeEnd
directionForStick .byte 0,0,1,0,2,2,2,2,3,3,3,3,0,0,1,0
