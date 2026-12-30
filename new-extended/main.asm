; Initialize the C64, then run the video and game ticks.
; The match loop orders clock, movement, contact, gold and computer work.

; Initialize the machine, character set and game subsystems.
; In: none. Out: enters the frame loop.
; Clobbers: A, X, Y.
start           sei
                cld
                ldx #characterRomMapping
                stx cpuMemoryPort
                ldx #0
_copyCharacterRom
                lda characterRom,x
                sta characterRam,x
                lda characterRom+$100,x
                sta characterRam+$100,x
                lda characterRom+$500,x
                sta characterRam+$500,x
                inx
                bne _copyCharacterRom
                lda #gameRamMapping
                sta cpuMemoryPort
                lda #ciaDisableInterrupts
                sta ciaInterruptControl
                sta ciaNmiControl
                lda ciaInterruptControl
                lda ciaNmiControl
                stx ciaPortADirection
                stx ciaPortBDirection
                stx vicInterruptEnable
                stx vicBorder
                stx vicBackground
                stx vicSpriteEnable
                stx vicSpriteDoubleHeight
                stx vicSpriteDoubleWidth
                stx vicSpritePriority
                stx vicSharedColourOne
                stx frame
                stx mode
                stx previousMenuStick
                lda #$a7
                sta randomSeed
                lda #vicTextControlY
                sta vicControlY
                lda #vicTextControlX
                sta vicControlX
                lda ciaVicBankDirection
                ora #vicBankBits
                sta ciaVicBankDirection
                lda ciaVicBank
                ora #vicTextBank
                sta ciaVicBank
                jsr setupVideo
                jsr setupNavigation
                jsr initialiseSound
                ldx #7
-               lda sprintGlyph,x
                sta characterRam+8*sprintBarGlyph,x
                dex
                bpl -
                jsr showTitle
                cli

; Wait for the frame raster and run the PAL-rate game on either video standard.
; In: video timing state. Out: game step or display-only tick.
; Clobbers: A, X, Y.
main            lda #frameRaster
-               cmp vicRaster
                bne -
                inc videoFrame
                jsr updateSprites
                lda videoStandard
                bne gameFrame
                inc videoPhase
                lda videoPhase
                cmp #ntscPhaseCount
                bcc gameFrame
                lda #0
                sta videoPhase
                jmp videoDone

; Dispatch a game tick to a match or the title and result input.
; In: game state. Out: one logical tick.
; Clobbers: A, X, Y.
gameFrame
                inc frame
                lda state
                cmp #matchState
                beq updateMatch
                jsr updateMenu
                jsr updateSound
                jmp videoDone

; Reset match state and prepare the first level.
; In: selected mode. Out: first level banner and initialized match.
; Clobbers: A, X, Y.
startMatch      ldx #0
                txa
-               sta chaser,x
                inx
                cpx #activePlayer-chaser
                bne -
                lda #1
                sta openingLevel
                sta state
                sta chaser
                lda mode
                cmp #twoPlayerMode
                beq +
                inc computerControlled+1
+               lda #openingHeadStart
                sta framesToSecond
                ; The opening head start and initial clock divider share one load.
                sta headStart
                inc tagArmed
                ldx #1
_initializePlayers
                lda #maxSprintEnergy
                sta sprintEnergy,x
                lda #initialLength
                sta serpentLength,x
                dex
                bpl _initializePlayers
                jsr prepareLevel
                jsr levelBanner
        .if benchmark
                jsr beginObservation
        .endif
                jmp videoDone

; Advance one match tick, respecting the tag lead and level transitions.
; In: match state. Out: updated clock, movement, contact and computer controls.
; Clobbers: A, X, Y.
updateMatch     jsr readMenuStick
                sta previousMenuStick
                lda openingLevel
                bne _checkLevelTransition
                jsr updateMatchClock
                lda state
                cmp #matchState
                bne _completeTick
_checkLevelTransition
                lda levelPause
                beq +
                jsr levelFrame
                jmp _completeTick
+               lda nextLevel
                cmp levelIndex
                beq _moveSerpents
                jsr startLevel
                jmp _completeTick
_moveSerpents   jsr eraseCut
                ldx chaser
                txa
                eor #1
                tax
                jsr movePlayer
                lda headStart
                beq _moveChaser
                jsr checkContact
                dec headStart
                bne _collectGold
                lda #0
                sta tagNotice
                jmp _collectGold
_moveChaser     ldx chaser
                jsr movePlayer
                jsr checkContact
_collectGold    jsr advanceGhost
                jsr collectGold
                jsr updateComputers
_completeTick

; Publish the completed match tick to the optional observer and test harness.
; In: match state. Out: incremented frame completion counter.
; Clobbers: A, X, Y with observer.
endFrame
        .if benchmark
                jsr observeFrame
        .endif
                inc frameComplete
                jsr updateSound

; Finish the video tick, including display-only NTSC frames.
; In: current game state. Out: updated status.
; Clobbers: A, X, Y.
videoDone
                jsr updateStatus
videoComplete
                jmp main
