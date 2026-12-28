; Initialize the machine and dispatch the title demonstration or match.
; Multiplex the sprite halves before advancing the game.

; Initialize VIC, SID, the character set and the title demonstration.
; In: KERNAL startup state. Out: enters the main loop.
; Clobbers: A, X, Y.
start           sei
                jsr kernalClearScreen         ; clear; also fills the line table at $d9
                ldx #characterRomMapping
                stx cpuMemoryPort
                ldx #0
_copyCharacterRom
                lda characterRom,x
                sta characterRam,x
                lda characterRom+$100,x
                sta characterRam+$100,x
                lda characterRom+$200,x
                sta characterRam+$200,x

                inx
                bne _copyCharacterRom
                lda #kernalMapping
                sta cpuMemoryPort
                ; The solid wall glyph only needs eight bytes of character RAM.
                ldx #7
                lda #$ff
-               sta characterRam+8*wallGlyph,x
                dex
                bpl -
                jsr makeGridGlyphs
                inx
                stx videoPhase
                stx frame
                ldx #vicLastInitRegister
-               lda vicInitialValues,x
                sta vicSpriteX,x
                dex
                bpl -
                ldx #spriteCount-2
-               lda bodySpritePointers,x
                sta screenRam+spritePointerOffset+1,x
                dex
                bpl -
                ldx #sidLastInitRegister
-               lda sidInitialValues,x
                sta sidRegisters,x
                dex
                bpl -
                ldx #screenWidth-1
_initializeScoreRows
                lda topScoreText,x
                sta screenRam,x
                sta screenRam+bottomScoreRow*screenWidth,x
                lda #whiteColour
                sta colourRam+statusRow*screenWidth,x
                sta colourRam,x
                sta colourRam+bottomScoreRow*screenWidth,x
                dex
                bpl _initializeScoreRows
                inc screenRam+bottomScoreRow*screenWidth+8
                ldy #titleState               ; title, with a demonstration
                ldx #1
                stx computerControlled
                stx computerControlled+1
resetAndRun     jsr resetMatch

; Swap sprite halves at their raster thresholds and handle start input.
; In: video raster and screen state. Out: one complete game or title tick.
; Clobbers: A, X, Y.
main            lda #bottomHalfRaster
                ; After drawing the upper half, wait for the raster to wrap.
                ; A short result tick can finish while it is still past both splits.
_waitNextFrame  cmp vicRaster
                bcc _waitNextFrame
                ldx #halfSpriteBytes
                jsr showSpriteHalf            ; lower half
                ldx #0
                lda #topHalfRaster
                jsr showSpriteHalf            ; upper half
                ; Keep the same logical step and clock rate on 60 Hz machines.
                lda kernalVideoStandard
                bne gameFrame
                inc videoPhase
                lda videoPhase
                cmp #ntscPhaseCount
                bcc gameFrame
                lda #0
                sta videoPhase
                beq main
gameFrame       inc frame
                lda state
                cmp #matchState
                beq updateMatch
        ; title or result: fire starts a game
                lda restartDelay
                beq +
                dec restartDelay
                bne checkTitleDemo
+
                ldx #1
-               lda ciaJoystickTwo,x
                and #stickFire
                beq startMatch
                dex
                bpl -
checkTitleDemo  lda state
                bne main
                beq updateMatch               ; Z is set for the title demonstration.

; Start a match in the mode selected by the fire button's port.
; In: X joystick port index. Out: new match state.
; Clobbers: A, X, Y.
startMatch
                txa                           ; port 2: against the computer, port 1: two players
                eor #1
                sta computerControlled+1
                lsr computerControlled        ; Player 1 is human in either match mode.
                ldy #matchState
                jmp resetAndRun

; Advance players, tags, gold, scoring and sound for one tick.
; In: current demonstration or match state. Out: next game state and sprite buffers.
; Clobbers: A, X, Y.
updateMatch     ldx #1
-               jsr movePlayer
                dex
                bpl -
                jsr updateTag
                jsr checkItems
                jsr applyQueuedPoints
                jsr updateSound
                jsr updateClock        ; Match expiry releases the hum after its last update.
                jsr prepareHalves
                jmp main

; Render both views from the same completed step, including any tag or level change.
prepareHalves   ldx #1
-               jsr prepareSpriteHalf
                dex
                bpl -
                rts
