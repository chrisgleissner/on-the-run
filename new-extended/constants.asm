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
; Frames spent building and announcing each level.
pauseFrames    = 50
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
; Maximum points awarded for one bite.
bitePointLimit = 8
; Fixed logical game ticks per second, including on NTSC.
gameFramesPerSecond = 50
; Match ends after this many logical seconds.
matchSeconds = 90
; Runner-only movement at the start of a match, in ticks.
openingHeadStart = gameFramesPerSecond
tagHeadStart = 175
; Sprint advances on overflow of the eight-bit movement accumulator.
sprintSpeed = 104 + 104
breathDebtUnit = maximumLength - initialLength
; Score paid per gold piece in packed decimal.
goldPoints = 5
; Distance travelled before appending a new stamp, in half-step units.
trailSampleDistance = 6
; Number of queued route nodes expanded per game tick.
searchNodesPerTick = 7
; Seconds of elapsed play at which each later layout becomes due.
secondLevelTime = 18
thirdLevelTime = 36
fourthLevelTime = 54
fifthLevelTime = 72

; Collection radius per axis, in two-pixel units.
goldContactRadius = 3
; Minimum Manhattan distances from a head and from the other piece.
goldHeadClearance = 29
goldPieceClearance = 58
; Odd stride cycles through every candidate in the 32-site table.
goldCandidateStride = 13

; Budget deadlines are raster lines before the next video tick.
computerWorkDeadline = 96
statusRefreshDeadline = 135
; Level construction paints at most this many character rows per tick.
wallRowsPerTick = 3
; Minimum lead time and height of one stamp in physical raster lines.
stampLeadRasterLines = 24
stampHeightRasterLines = 6
; Cooldown for a stationary target to override an indirect chase plan.
stationaryTargetFrames = 10

; Distances below are in summed horizontal and vertical logical units.
directChaseRange = 22              ; Prefer the head over a plan at short range.
directPathMaxRange = 56            ; Bound the work of the direct-path wall check.
arrivalChaseRange = 30             ; Continue toward the head after reaching its tile.
localEscapeRange = 12              ; Break from the planned route when about to be tagged.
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
headWallTop = 4                    ; Head extent above its centre in two-pixel units.
headWallBottom = 3                 ; Head extent below its centre in two-pixel units.
wallMapTop = 4                     ; First wall-map row starts below the status line.

; Game and control values.
titleState = 0
matchState = 1
resultState = 2
twoPlayerMode = 3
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
sprintBarGlyph = $1c
whiteColour = 1
purpleColour = 4
greenColour = 5
yellowColour = 7
lightRedColour = 10
greyColour = 12
lightGreyColour = 15
spritePointerOffset = $3f8
frameRaster = 249
ntscPhaseCount = 6
vicTextControlY = $1b
vicTextControlX = $08
vicBitmapControlY = $3b
vicBitmapControlX = $18
vicBankBits = $03
vicTextBank = $03
vicFieldBank = $01
vicRasterInterrupt = $01
fieldVicMemory = $18
spriteCount = 5
figureMask = (1 << spriteCount) - 1
cpuMemoryPort = $01
characterRom = $d000
characterRomMapping = $33
gameRamMapping = $35
ciaDisableInterrupts = $7f

statusScreen  = $0400
characterRam   = $3800
bannerScreen = $0c00
colourRam  = $d800
sidRegisters = $d400
statusVicMemory = (statusScreen >> 6) | (characterRam >> 10)
bannerVicMemory = (bannerScreen >> 6) | (characterRam >> 10)
solidGlyph    = $a0
; The bitmap and trail rings have their own VIC-bank ranges. The coverage
; planes use the remaining RAM, leaving the loader and interrupt vectors intact.
coverageBlocks = [$0800,$1000,$6100,$8900,$c800,$e000]
coverageLimits = [$0c00,$2000,$8000,$a000,$d000,$ff00]
.weak
benchmark = 0
.endweak
.cerror maximumLength > trailMask + 1, "trail must fit its ring"

; Packed sprite art and screen coordinates.
spriteBytes = 64
spriteHeight = 21
fieldSpriteImageCount = 3
spriteOriginX = 12
spriteOriginY = 41
stampRasterOrigin = 49
fieldColourNibbles = (greenColour << 4) | purpleColour
fieldSpriteMulticolourMask = $1b
fieldLastRow = 23
levelDigitColumn = 29
levelDigitWidth = 3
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
ciaVicBank = $dd00
ciaVicBankDirection = $dd02
ciaNmiControl = $dd0d
hardwareIrqLow = $fffe
hardwareIrqHigh = $ffff
kernalIrqLow = $0314
kernalIrqHigh = $0315
kernalVideoStandard = $02a6
