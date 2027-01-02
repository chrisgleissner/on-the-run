; Keep game rules together, followed by display layout, RAM and hardware definitions.
; Logical coordinates measure two pixels per unit on both axes.

; Left limit for a serpent head, in two-pixel units.
fieldMinX    = 4
; Right limit for a serpent head, in two-pixel units.
fieldMaxX    = 156
; Top limit leaves the status row and the split's blank bitmap row clear.
fieldMinY    = 9
; Bottom limit keeps the halo's last sprite line above the energy row.
fieldMaxY    = 90
; Maximum sprint energy before breath costs.
maxSprintEnergy = 48
; Later levels also show what each tail paid.
; Low seven bits select a slot within one trail ring.
trailMask = 127
; Starting target length in stamps.
initialLength = 8
; Stamps protected from a bite at the head.
minimumLength = 2
; Maximum target length in stamps.
maximumLength = 64
; Stamps gained for collecting one piece of gold.
goldGrowth = 4
; Fixed logical game ticks per second, including on NTSC.
gameFramesPerSecond = 50
; Runner-only movement at the start of the second turn, in ticks.
turnLead = 100
; The heads look tense while they are this close.
nearRange = 32
; Runner-only movement at the start of a match, in ticks.
openingHeadStart = gameFramesPerSecond
; Speeds in 1/256 unit per tick and axis. Diagonals are the straight speed over the root of two.
walkSpeed = 192
walkDiagonalSpeed = 136
sprintSpeed = 304
sprintDiagonalSpeed = 215
; Breath returns when the tick counter is zero under these masks.
idleRechargeMask = 3
movingRechargeMask = 7
breathDebtUnit = maximumLength - initialLength
starSlot = 2
starLifetime = 225                 ; Units of two ticks.
starSecond = 6                      ; Second of a turn at which the search for a fair tile starts.
pauseFrames = 250                    ; The screen before a round. Fire ends it earlier.
skippedFrames = 12
demoPauseFrames = 75                ; The same screen in the demonstration.
starWarning = 60                   ; Blinks for the last units.
starSearchTries = 48
warningSeconds = 5
; Distance travelled before appending a new stamp, in half-step units.
trailSampleDistance = 6

; Collection radius per axis, in two-pixel units.
goldContactRadius = 3
; Minimum Manhattan distances from a head and from the other piece.
goldHeadClearance = 29
goldPieceClearance = 58
; A stride without a common factor visits every tile of the map.
tileCount = 220
tileStride = 87
goldRelaxTries = 24                ; Then the other piece may be close.
goldDesperateTries = 60            ; Then any open tile will do.

; Budget deadlines are raster lines before the next video tick.
computerWorkDeadline = 98           ; No new goal is chosen after this line.
searchDeadline = 145                ; A search stops here and goes on in the next tick.
steeringDeadline = 170              ; After this line the last stick is kept.
statusRefreshDeadline = 170
decorationDeadline = 205            ; After this line neither the walls nor the status are drawn.
; Level construction paints at most this many character rows per tick.
wallRowsPerTick = 1
; Cooldown for a stationary target to override an indirect chase plan.
stationaryTargetFrames = 10

; Distances below are in summed horizontal and vertical logical units.
directChaseRange = 22              ; Prefer the head over a plan at short range.
directPathMaxRange = 56            ; Bound the work of the direct-path wall check.
arrivalChaseRange = 30             ; Continue toward the head after reaching its tile.
cautiousEscapeRange = 16           ; Prefer an escape landmark over gold when close.
goldSafetyMargin = 15              ; Gold should be this much nearer to the runner.
riskyGoldRange = 40                ; Risk-taking runners consider gold within this range.
doubleBackRange = 63               ; Only double back while the chaser is within this range.
doubleBackMinDistance = 14         ; The runner's tail must be far enough away to be useful.
tailPursuitMinLength = 8           ; Prefer gold or the head when the runner has a short tail.
tailPursuitMargin = 8              ; Tail must beat a head pursuit by this margin on hard.
longRunnerSafetyBase = 31          ; Add one quarter of length to get the danger range.
exposedLandmarkPenalty = 9         ; Penalize landmarks aligned with the chaser.
interceptSteps = 2                 ; Look ahead this many navigation nodes.
minimumComputerSprint = 5          ; Save the remaining sprint reserve below this threshold.
riskSprintRange = 15               ; Risk-taking runners sprint only within this range.
strategyMinFrames = 100            ; Minimum ticks before changing a computer strategy.
strategyJitterMask = 63            ; Random extra ticks before changing strategy.
strategyMask = 3                   ; Four available strategies.

; Collision bounds derived from the head sprites and trail stamp.
headTagRadiusX = 6                 ; Broad phase X radius in multicolour pixel pairs.
headTagRadiusY = 14                ; Broad phase Y radius in raster lines.
headFirstOpaqueLine = 3
headOpaqueLineEnd = 18
headBiteFirstPairRow = 4           ; Pair rows above the centre in the bite outline.
headBitePairRows = 8
biteSearchRadiusY = 5              ; Body stamp and head overlap radius in pair rows.
headWallRadiusX = 3                ; Horizontal wall clearance in two-pixel units.
headWallTop = 3                    ; Head extent above its centre in two-pixel units.
headWallBottom = 3                 ; Head extent below its centre in two-pixel units.
wallMapTop = 4                     ; First wall-map row starts below the status line.

; Game and control values.
titleState = 0
matchState = 1
resultState = 2
demoTicks = 1600                   ; Length of the title's demonstration match.
stickUp = 1
stickDown = 2
stickLeft = 4
stickRight = 8
stickVertical = stickUp | stickDown
stickHorizontal = stickLeft | stickRight
stickDirections = stickVertical | stickHorizontal
stickFire = 16
stickAll = stickDirections | stickFire

; Character screen and C64 palette.
screenColumns = 40
screenRows = 25
noticeRow = 24
spaceGlyph = 32
starFullGlyph = 64
starEmptyGlyph = 65
heartGlyph = 66
crownGlyph = 67
arrowRightGlyph = 70
dotGlyph = 71
lineGlyph = 72
frameTopLeftGlyph = 73
frameBottomLeftGlyph = 75
frameLeftGlyph = 77
frameRightGlyph = 78
clockGlyph = 79
barGlyph = 112
quadrantGlyph = 96
whiteColour = 1
purpleColour = 4
greenColour = 5
yellowColour = 7
lightRedColour = 10
greyColour = 12
lightGreyColour = 15
spritePointerOffset = $3f8
latestStart = 20                    ; From here on a late tick would move the sprites while the beam shows them.
frameRaster = 249
ntscPhaseCount = 6
vicTextControlY = $1b
vicTextControlX = $08
vicBlackControlY = $7b
vicBlackTextControlY = $5b
vicBitmapControlY = $3b
vicBitmapControlX = $18
vicBankBits = $03
vicTextBank = $03
vicFieldBank = $01
vicRasterInterrupt = $01
fieldVicMemory = $18
spriteCount = 7
figureMask = (1 << spriteCount) - 1
cpuMemoryPort = $01
gameRamMapping = $35
ciaDisableInterrupts = $7f

statusScreen  = $0400
characterRam   = $3800
bannerScreen = statusScreen          ; Rows 1 to 23, which the bitmap covers during a match.
colourRam  = $d800
sidRegisters = $d400
statusVicMemory = (statusScreen >> 6) | (characterRam >> 10)
bannerVicMemory = (bannerScreen >> 6) | (characterRam >> 10)
; The bitmap and trail rings have their own VIC-bank ranges. The coverage
; planes use the remaining RAM, leaving the loader and interrupt vectors intact.
coverageBlocks = [$e000]
; Blocks of the store in the order of build.sh. The first six songs belong to the rounds.
pictureBlock = 0
arenaBlock = 1
frontBlock = 2
firstSongBlock = 3
levelSongs = 6
titleSong = 6
resultSong = 7
blockCount = firstSongBlock+8
frontBase = $e000                  ; The code of the title and the result, where a match counts its stamps.
careerBase = $8a00                 ; The code that calls the KERNAL cannot lie below its ROM.
coverageLimits = [$fb00]
.cerror maximumLength > trailMask + 1, "trail must fit its ring"

; Packed sprite art and screen coordinates.
spriteBytes = 64
spriteHeight = 21
spriteImageCount = 20
spriteBankSplit = 16               ; Images below this lie at $8000, the others at $8800.
spriteOriginX = 12
spriteOriginY = 41
fieldSpriteMulticolourMask = $1b
fieldLastRow = 23
clearPagesPerTick = 4
clearPagePlaceholder = $ff00
noRouteNode = 255
unvisitedDistance = 255
headOutlineEmpty = 127
signedByteBias = 128
firstPlayerInkMask = $55
secondPlayerInkMask = $aa
pairInByteMask = 3
pairByteStartMask = $fc
pairsPerByte = 4

; Hardware addresses.
vicSpriteX = $d000
vicSpriteY = $d001
vicSpriteXHigh = $d010
vicControlY = $d011
vicRaster = $d012
vicSpriteEnable = $d015
vicControlX = $d016
vicSpriteDoubleHeight = $d017
vicMemory = $d018
vicInterruptStatus = $d019
vicInterruptEnable = $d01a
vicSpritePriority = $d01b
vicSpriteMulticolour = $d01c
vicSpriteDoubleWidth = $d01d
vicBorder = $d020
vicBackground = $d021
vicSharedColourOne = $d025
vicSharedColourTwo = $d026
vicSpriteColour = $d027
ciaJoystickTwo = $dc00
ciaJoystickOne = $dc01
ciaPortADirection = $dc02
ciaPortBDirection = $dc03
ciaInterruptControl = $dc0d
ciaOneTimerA = $dc04
ciaOneTimerAControl = $dc0e
ciaVicBank = $dd00
ciaVicBankDirection = $dd02
ciaTimerA = $dd04
ciaTimerB = $dd06
ciaNmiControl = $dd0d
ciaTimerAControl = $dd0e
ciaTimerBControl = $dd0f
lastDevice = $ba
hardwareIrqLow = $fffe
hardwareIrqHigh = $ffff
kernalIrqLow = $0314
kernalIrqHigh = $0315
kernalVideoStandard = $02a6
kernalNmiLow = $0318
kernalNmiHigh = $0319
nmiLow = $fffa
nmiHigh = $fffb
