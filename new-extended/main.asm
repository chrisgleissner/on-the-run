; Initialize the C64, then run the video and game ticks.
; The match loop orders clock, movement, contact, gold and computer work.

; Initialize the machine, character set and game subsystems.
; In: none. Out: enters the frame loop.
; Clobbers: A, X, Y.
start           sei
                cld
                lda #gameRamMapping
                sta cpuMemoryPort
                lda #ciaDisableInterrupts
                sta ciaInterruptControl
                sta ciaNmiControl
                lda ciaInterruptControl
                lda ciaNmiControl
                ldx #0
                stx ciaPortADirection
                stx ciaPortBDirection
                stx vicInterruptEnable
                stx vicBorder
                stx vicBackground
                stx vicBackground+1           ; The mode changes pass through these colours.
                stx vicBackground+2
                stx vicBackground+3
                stx vicSpriteEnable
                stx vicSpriteDoubleHeight
                stx vicSpriteDoubleWidth
                stx vicSpritePriority
                stx vicSharedColourOne
                stx frame
                stx mode
                stx rival
                stx choice
                stx previousMenuStick
                stx demo
                stx paused
                ldx #variableAreaSize-1
                lda #0
-               sta variablesOne,x
                sta variablesTwo,x
                dex
                bpl -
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
                ldx lastDevice                ; The device the program came from.
                bne +
                ldx #8                        ; Emulators can start a program without one.
+               stx loadDevice
                jsr quietScreen               ; Read the career first: the drive needs the interrupts off.
                jsr startCareer
                jsr showTitle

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
                bne +
                jmp updateMatch
+
                jsr readMenuStick
                tax
                eor previousMenuStick
                stx previousMenuStick
                and previousMenuStick
                ldx state
                bne +
                jsr titleInput
                jmp _sound
+               jsr resultInput
_sound          lda state                     ; A new match runs its first full tick next.
                cmp #matchState
                beq _started
                jsr updateSound
_started        jmp videoDone

; Merge both joystick ports and convert to active-high input.
; In: CIA joystick inputs. Out: A stick mask. Clobbers: A.
readMenuStick
                lda ciaJoystickTwo
                and ciaJoystickOne
                eor #$ff
                and #stickAll
                rts

; Reset match state and prepare the first level.
; In: selected mode, demo flag. Out: first level banner and initialized match.
; Clobbers: A, X, Y.
startMatch      jsr darkenScreen
                jsr initialiseSound
                jsr clearTextScreens
                ldx #purpleColour             ; Every rival has a colour of its own.
                lda mode
                bne +
                ldy rival
                ldx rivalColour,y
+               stx playerColours+1
                stx figureColour+1
                lda #fieldSpriteMulticolourMask
                sta vicSpriteMulticolour
                ldx #spriteCount              ; The interface used the same sprites.
-               lda figureColour,x
                sta vicSpriteColour,x
                dex
                bpl -
                lda #0
                sta popupTime
                ldx #20                       ; Points cover the same lines again, the sparkle does not.
-               sta popupImage,x
                dex
                bpl -
                lda videoFrame                ; The moment of the key press varies the gold.
                eor randomSeed
                bne +
                lda #$a7
+               sta randomSeed
                ldx #0
                txa
-               sta chaser,x
                inx
                cpx #demo-chaser
                bne -
                ldx #7
-               sta earnedLow,x
                sta earnedHigh,x
                dex
                bpl -
                sta paused
                sta exhausted
                sta exhausted+1
                lda #1
                sta openingLevel
                sta state
                sta chaser
                lda mode
                bne +
                inc computerControlled+1
+               lda demo
                beq +
                inc computerControlled
                ldx demoLevel                 ; Show another layout in every demonstration.
                stx levelIndex
                stx nextLevel
                lda #<demoTicks
                sta demoTime
                lda #>demoTicks
                sta demoTime+1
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
                lda #levelEffect
                jsr startEffect
                jmp showText

; Advance one match tick, respecting the tag lead and level transitions.
; In: match state. Out: updated clock, movement, contact and computer controls.
; Clobbers: A, X, Y.
updateMatch     jsr readMenuStick
                tax
                eor previousMenuStick
                stx previousMenuStick
                and previousMenuStick
                ldx demo
                beq _play
                tax
                bne _leaveDemo                ; Any new input ends the demonstration.
                lda demoTime
                bne +
                dec demoTime+1
                bmi _leaveDemo
+               dec demoTime
                jmp _run
_leaveDemo      jsr endDemo
                jmp videoDone
_play           jsr updatePause
                lda state
                cmp #matchState
                bne _completeTick
                lda paused
                bne _completeTick
_run            lda catchTime
                beq +
                jsr catchFrame
                jmp _completeTick
+               lda levelPause                ; The clock waits for the banner.
                bne _checkLevelTransition
                jsr measureGap
                jsr updateMatchClock
                lda state
                cmp #matchState
                bne _completeTick
_checkLevelTransition
                lda levelPause
                beq +
                jsr levelFrame
                jmp _completeTick
+               lda revealColumn
                cmp #screenColumns/2
                bcs +
                jsr revealArena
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
                inc tagArmed                  ; A runner that never moved away can be caught again.
                jmp _collectGold
_moveChaser     ldx chaser
                jsr movePlayer
                jsr checkContact
_collectGold    jsr advanceGhost
                jsr updateStar
                jsr collectGold
                jsr updateComputers
                jsr gleamWalls
_completeTick

; Publish the completed match tick to the test harness.
; In: match state. Out: incremented frame completion counter.
; Clobbers: A, X, Y.
endFrame
                inc frameComplete
                jsr updateSound

; Finish the video tick, including display-only NTSC frames.
; In: current game state. Out: updated status.
; Clobbers: A, X, Y.
videoDone
                jsr updateStatus
                jmp main

; Watch RUN/STOP. It halts the match, and pressed again it leaves the match. Fire plays on.
; The keyboard shares its port with the joysticks, so read one column and restore it.
; In: A newly pressed joystick bits, previous keys. Out: paused flag, or the title. Clobbers: A, X, Y.
updatePause     tay
                lda #$ff
                sta ciaPortADirection
                lda #$7f                      ; Column of RUN/STOP.
                sta ciaJoystickTwo
                lda ciaJoystickOne
                ldx #$ff
                stx ciaJoystickTwo
                inx
                stx ciaPortADirection
                eor #$ff
                and #%11100000
                cmp #stopKey                  ; A device that pulls all lines is not the key.
                beq +
                lda #0
+               tax
                eor previousKeys
                stx previousKeys
                and previousKeys              ; Newly pressed only.
                beq _fire
                lda paused
                bne _quit
                inc paused
_done           rts
_fire           lda paused
                beq _done
                tya
                and #stickFire
                beq _done
                lda #0
                sta paused
                sta statusNames               ; Draw the whole lower row again.
                rts
_quit           lda #0
                sta paused
                jmp showTitle

stopKey         = $80
lastInitials    .text "YOU"
