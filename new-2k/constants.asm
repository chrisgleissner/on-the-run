; Keep game rules together, followed by screen layout and hardware definitions.
; The game uses two multiplexed views of one coordinate field.

; X uses two-pixel units and Y uses raster lines.
fieldMinX = 12
fieldMaxX = 160
fieldMinY = 58
fieldMaxY = 124
; A step is two pixels on either axis. Three samples make a short fixed trail.
bodySampleGap = 6
gameFramesPerSecond = 50
ntscPhaseCount = 6
levelSeconds = 90
openingHeadStart = 50
tagHeadStart = 175
resultDelay = 175
goldPoints = 5
goldContactDistance = 7
fleeDistance = 36
escapeCommitment = 115
escapeSplitX = 86
escapeSplitY = 91
goldXRandomMask = 31
goldMinX = 24
resultSettlementTicks = goldPoints+1

; Two horizontal islands leave a central passage and two outer routes.
wallRow = 6
wallCells = 6
wallSpacing = 64                  ; 16 character columns between starts.
wallTop = 80
wallBottom = 106
wallWidth = 4*wallCells+10
wallGlyph = $a0
roleColumn = 15
levelColumn = 25
tagColumn = 32

; Interface and display geometry.
titleState = 0
matchState = 1
screenWidth = 40
statusRow = 12
statusAddress = screenRam+statusRow*screenWidth
bottomScoreRow = 24
scoreColumn = 10
statusTimeTens = statusAddress+6
statusTimeOnes = statusAddress+7
titleTextOffset = 0
matchTextOffset = screenWidth
resultTextOffset = 2 * screenWidth
scoreDigits = 3
bodyPositionBytes = 2*(bodySpriteCount+1)
spritePositionBytes = 2*spriteCount
halfSpriteBytes = spritePositionBytes+5
bodySpriteCount = 3
spriteCount = bodySpriteCount+2       ; Head, body and opponent marker.
bottomHalfRaster = 147
topHalfRaster = 243
spritePointerOffset = $3f8
cpuMemoryPort = $01
characterRom = $d000
characterRomMapping = $33
kernalMapping = $37
sidRegisters = $d400
colourRam = $d800
whiteColour = 1
redColour = 2
cyanColour = 3
blueColour = 6
yellowColour = 7
darkGreyColour = 11
lightRedColour = 10
lightGreenColour = 13
lightBlueColour = 14
stickFire = $10
stickReleased = $ff
trailPage = $c0

; Active-low joystick input is inverted one direction at a time.
stickUp = 1
stickDown = 2
stickLeft = 4
stickRight = 8
stickPressUp = stickReleased ^ stickUp
stickPressDown = stickReleased ^ stickDown
stickPressLeft = stickReleased ^ stickLeft
stickPressRight = stickReleased ^ stickRight
screenOriginX = 8
screenOriginY = 44
newGameY = 114
vicLastInitRegister = $2e
sidLastInitRegister = $18
kernalVideoStandard = $02a6

; SID control bits.
pulseWaveform = $40
sidGate = 1
triangleWaveform = $10

; Character and screen memory.
gridGlyph    = $1e                   ; two characters, one for each half
goldGlyph    = $5a       ; diamond
screenRam  = $0400
characterRam   = $0800

; Hardware and KERNAL addresses.
vicSpriteX = $d000
vicRaster = $d012
vicSharedColourOne = $d025
vicSharedColourTwo = $d026
vicMarkerColour = $d02b
ciaJoystickTwo = $dc00
ciaTimerALow = $dc04
kernalClearScreen = $e544
kernalRowLow = $ecf0
kernalRowHigh = $d9
