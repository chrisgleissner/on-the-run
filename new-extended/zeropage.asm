; Map the game state and working pointers in zero page.
; Two-byte player arrays use index 0 or 1 unless the comment says otherwise.

        .virtual $02
state                   .byte ?  ; Current screen state, enum 0 title, 1 match, 2 result.
mode                    .byte ?  ; Selected mode, enum 0 solo or 1 two players.
rival                   .byte ?  ; Computer player met in a solo match, index 0..7.
choice                  .byte ?  ; Highlighted line of the menu, index 0..3.
previousMenuStick       .byte ?  ; Previous merged joystick input, five-bit active-high mask.
frame                   .byte ?  ; Logical game tick counter, frames modulo 256.
randomSeed              .byte ?  ; Pseudo-random generator state, 1..255.
; Cleared for every match.
chaser                  .byte ?  ; Player who is chasing, index 0..1.
playerX                 .fill 2  ; Head X per player, two-pixel units 4..156.
playerY                 .fill 2  ; Head Y per player, two-pixel units 8..92.
trailHead               .fill 2  ; Newest trail sample per player, combined ring index 0..255.
trailTail               .fill 2  ; Oldest live sample per player, combined ring index 0..255.
visibleLength           .fill 2  ; Stamped length per player, 0..maximumLength stamps.
serpentLength           .fill 2  ; Target length per player, minimumLength..maximumLength stamps.
trailDistance           .fill 2  ; Distance since last sample per player, 0..5 half-steps.
breathDebt              .fill 2  ; Accumulated extra breath cost per player, 0..55 debt units.
cutCount                .byte ?  ; Detached stamps remaining to erase, 0..maximumLength stamps.
cutPlayer               .byte ?  ; Owner of the detached stamps, player index 0..1.
cutTail                 .byte ?  ; Next detached stamp to erase, combined ring index 0..255.
biteCount               .byte ?  ; Body bites in the match, count modulo 256.
goldCount               .byte ?  ; Gold pickups in the match, count modulo 256.
computerControlled      .fill 2  ; Computer controls enabled per player, flag 0 or 1.
sprintEnergy            .fill 2  ; Remaining sprint reserve per player, 0..maxSprintEnergy units.
movementFraction        .fill 2  ; Substep progress per player, 0..255 parts of a movement step.
tagArmed                .byte ?  ; Set after the heads separate.
headStart               .byte ?  ; Runner head start remaining, 0..turnLead logical ticks.
framesToSecond          .byte ?  ; Match clock divider, 1..gameFramesPerSecond ticks until a second.
levelElapsed          .byte ?  ; Elapsed time of the turn, 0..turnLimit seconds.
score                   .fill 2  ; Tens and hundreds of the score per player, packed BCD 00..99.
scoreHundreds           .fill 2  ; Thousands of the score per player, packed BCD 00..99.
turn                    .byte ?  ; Turn of the round, 0 or 1. Player 1 chases first.
lives                   .byte ?  ; Lives left against the computer, 0..3.
goldPositionX           .fill 3  ; Gold X per slot and the star's, two-pixel units 0..159, 0 marks absent.
goldPositionY           .fill 3  ; Gold Y per slot and the star's, two-pixel units 0..99.
turnLimit               .byte ?  ; Seconds of this turn.
starTime                .byte ?  ; Star lifetime left, 0..starLifetime units of two ticks.
starSearch              .byte ?  ; Tiles left to rate for the next star, 0..starSearchTries.
danger                  .byte ?  ; How dangerous the ghost is, 0..4. It appears from 2 on.
levelPause              .byte ?  ; Level banner remaining, 0..pauseFrames ticks.
openingLevel            .byte ?  ; Initial field build in progress, flag 0 or 1.
clearIndex              .byte ?  ; Next group of clear pages, index 0..clearPageEnd-clearPageTable.
paintLine               .byte ?  ; Next wall row to paint, character row 0..23.
roundIndex              .byte ?  ; Round counted from 0.
plannedChaser           .fill 2  ; Chaser at last plan per player, index 0..1 or 255 for no plan.
computerStyle           .fill 2  ; Current strategy per player, index 0..3.
styleTime               .fill 2  ; Strategy countdown per player, 0..164 ticks.
travelDirection         .fill 2  ; Last movement request per player, nonzero four-bit mask.
computerStick           .fill 2  ; Computer joystick request per player, five-bit active-high mask.
motionIdle              .fill 2  ; Ticks without a movement request per player, saturated at 255.
searchGoal              .fill 2  ; Working route destination per player, node 0..219.
publishedGoal           .fill 2  ; Published route destination per player, node 0..219 or 255.
searchBank              .fill 2  ; Working distance bank per player, index 0..1.
queueReadIndex          .fill 2  ; Next search queue read per player, byte index 0..220.
queueWriteIndex         .fill 2  ; Next search queue write per player, byte index 0..220.
reactionFrames          .fill 2  ; Reaction delay per player, 0..90 ticks.
waypointNode            .fill 2  ; Current waypoint per player, node 0..219 or 255.
publishedPage           .fill 2  ; Published distance page per player, CPU page number 0..255.
clearSearchPasses       .fill 2  ; Remaining distance-page clear passes per player, count 0..2.
; Scratch.
leadActive              .byte ?  ; The chaser waits, flag 0 or 1 for the status row.
demo                    .byte ?  ; Demonstration match, flag 0 or 1.
paused                  .byte ?  ; Match halted by RUN/STOP, flag 0 or 1.
headGap                 .byte ?  ; Axis-sum distance between the heads, two-pixel units, saturated at 255.
activePlayer            .byte ?  ; Player being planned, index 0..1.
videoPhase              .byte ?  ; NTSC tick divider, video-frame phase 0..5.
videoFrame              .byte ?  ; Video ticks since startup, frames modulo 256.
videoStandard           .byte ?  ; KERNAL standard flag, 0 NTSC or 1 PAL.
frameComplete           .byte ?  ; Completed match ticks, frames modulo 256.
previousX               .byte ?  ; Head X before movement, two-pixel units 4..156.
previousY               .byte ?  ; Head Y before movement, two-pixel units 8..92.
pixelPointer            .word ?  ; Current owner's coverage row, 16-bit CPU address.
otherPointer            .word ?  ; Other owner's coverage row, 16-bit CPU address.
bitmapPointer           .word ?  ; Paired raster line in the playfield bitmap, 16-bit CPU address.
moveAxis                .byte ?  ; Preferred movement axis, vertical 0 or horizontal 1.
stick                   .byte ?  ; Current joystick request, five-bit active-high mask.
targetX                 .byte ?  ; Proposed or target X, two-pixel units in one byte.
targetY                 .byte ?  ; Proposed or target Y, two-pixel units in one byte.
headDeltaX              .byte ?  ; Signed head-to-head X delta, two-pixel units modulo 256.
headDeltaY              .byte ?  ; Signed head-to-head Y delta, pixels modulo 256.
outlineEdge             .byte ?  ; Sprite silhouette edge biased by 128, pixel-pair offset 0..255.
screenRow               .byte ?  ; Current screen or gold row, character index 0..24.
screenColumn            .byte ?  ; Current screen or gold column, character index 0..39.
scratchByte             .byte ?  ; Temporary distance, glyph count or row width, byte 0..255.
secondScratchByte       .byte ?  ; Temporary text index, mask or energy threshold, byte 0..255.
spriteXHighBits         .byte ?  ; Packed high bits of six sprite X positions, mask 0..63.
screenPointer           .word ?  ; Screen row or published AI distances, 16-bit CPU address.
colourPointer           .word ?  ; Colour row or working AI distances, 16-bit CPU address.
sourcePointer           .word ?  ; Text source or AI queue, 16-bit CPU address.
; look.asm, in the scratch area of BASIC. Two bits per pixel, four pixels in a byte.
lookIndex               .byte ?  ; Row in the buffers.
lookCount               .byte ?  ; Rows left.
lookSeen                .byte ?  ; All counts read so far, to find the other serpent.
lookOwn                 .byte ?  ; Masks of one player's counts: both pixels, the even and the odd one.
evenOwn                 .byte ?
oddOwn                  .byte ?
shapeIn                 .fill 3  ; The body in three rows.
leftOf                  .fill 3  ; Their neighbours from the bytes on both sides.
rightOf                 .fill 3
leftShape               .byte ?
acrossShape             .byte ?
openShape = leftShape              ; It takes the place once the other is done.
        .cerror * > $90, "the KERNAL needs the rest"
        .endvirtual


; The game's own font uses half of its 2 KiB, so four tables follow it.
        .virtual $3c00
nodeX                   .fill 256 ; Centre X per map tile.
nodeY                   .fill 256 ; Centre Y per map tile.
nodeExitMask            .fill 256 ; Directions that stay on the map per tile.
trailY                  .fill 256 ; Trail Y per combined ring index.
        .endvirtual
; The cassette buffer keeps what outlives a match. The saved file has the same layout.
hallEntries     = 8
hallEntrySize   = 6
hallScore       = 3                           ; Thousands and tens in packed decimal.
hallRound       = 5
hallSize        = hallEntries*hallEntrySize
careerSize      = 6+2*hallSize
        .virtual $0340
career                  .fill 4   ; Mark and version of the file.
lastRival               .byte ?   ; The first rival of the next match, index 0..7.
hall                    .fill 2*hallSize ; Initials, score and round. The table for two people comes second.
careerSum               .byte ?
        .endvirtual
        .virtual $c000
trailX                  .fill 256 ; Trail X per combined ring index.
wallMap                 .fill 256 ; One byte per map tile, 1 marks a wall.
        .endvirtual

; The route finder reuses the screen and text scratch after movement and contact.
publishedDistances = screenPointer
workingDistances = colourPointer
searchQueue = sourcePointer
distanceScratch = scratchByte
queueNext = moveAxis
queueEnd = outlineEdge
openWays = headDeltaX
nodeDistance = headDeltaY
