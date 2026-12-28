; Map the game state and working pointers in zero page.
; Two-byte player arrays use index 0 or 1 unless the comment says otherwise.

        .virtual $02
state                   .byte ?  ; Current screen state, enum 0 title, 1 match, 2 result.
mode                    .byte ?  ; Selected mode, enum 0 easy through 3 two players.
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
diagonalPhase           .fill 2  ; Diagonal phase per player, frames modulo 256, low two bits used.
tagNotice               .byte ?  ; TAG remains visible through the runner's lead.
tagArmed                .byte ?  ; Set after the heads separate.
headStart               .byte ?  ; Runner head start remaining, 0..tagHeadStart logical ticks.
framesToSecond          .byte ?  ; Match clock divider, 1..gameFramesPerSecond ticks until a second.
elapsedSeconds          .byte ?  ; Elapsed match time, 0..matchSeconds seconds.
score                   .fill 2  ; Low two score digits per player, packed BCD 00..99.
scoreHundreds           .fill 2  ; Score hundreds per player, packed BCD 00..99.
survivalFrames          .fill 2  ; Survival time toward next point per player, 0..49 ticks.
goldPositionX           .fill 2  ; Gold X per slot, two-pixel units 0..159, 0 marks absent.
goldPositionY           .fill 2  ; Gold Y per slot, two-pixel units 0..99.
levelIndex              .byte ?  ; Active layout index, 0..4.
levelPause              .byte ?  ; Level banner remaining, 0..pauseFrames ticks.
openingLevel            .byte ?  ; Initial field build in progress, flag 0 or 1.
clearIndex              .byte ?  ; Next group of clear pages, index 0..clearPageEnd-clearPageTable.
paintLine               .byte ?  ; Next wall row to paint, character row 0..23.
nextLevel               .byte ?  ; Pending layout index, 0..4.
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
spriteXHighBits         .byte ?  ; Packed high bits of five sprite X positions, mask 0..31.
screenPointer           .word ?  ; Screen row or published AI distances, 16-bit CPU address.
colourPointer           .word ?  ; Colour row or working AI distances, 16-bit CPU address.
sourcePointer           .word ?  ; Text source or AI queue, 16-bit CPU address.
        .endvirtual


; The route finder reuses the screen and text scratch after movement and contact.
publishedDistances = screenPointer
workingDistances = colourPointer
searchQueue = sourcePointer
distanceScratch = scratchByte
