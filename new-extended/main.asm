; Initialize the C64, then run the video and game ticks.
; The match loop orders clock, movement, contact, gold and computer work.

; Read the career and show the title for the first time. In: a machine set up by setup.asm. Clobbers: A, X, Y.
enterTitle      jsr quietScreen               ; Read the career first: the drive needs the interrupts off.
                jsr startCareer
                sei                           ; The title's interrupt needs code that is unpacked now. showText allows it.
                jsr showTitle

; Wait for the frame raster and run the PAL-rate game on either video standard.
; In: video timing state. Out: game step or display-only tick.
; Clobbers: A, X, Y.
; A tick that ends a little late starts the next one before the beam reaches the field, and no frame is lost.
main            lda #frameRaster
-               ldy framesPassed
                beq +
                ldx vicRaster                 ; The lines from 256 on count from zero as well.
                cpx #latestStart
                bcc _start
+               cmp vicRaster
                bne -
_start
                inc videoFrame
                jsr updateSprites
                ldx #0
                ldy framesPassed
                stx framesPassed
                lda videoStandard
                bne gameFrame
                cpy #2                        ; A tick that took two frames has used up the spare one.
                bne +
                inc videoPhase
+               inc videoPhase
                lda videoPhase
                cmp #ntscPhaseCount
                bcc gameFrame
                sbc #ntscPhaseCount
                sta videoPhase
                cpy #2
                beq gameFrame
                lda state
                cmp #matchState
                bne +
                lda planMissed                ; The spare frame makes up for a plan that found no time.
                beq +
                jsr updateComputers
+               jmp videoDone

; Dispatch a game tick to a match or the title and result input.
; In: game state. Out: one logical tick.
; Clobbers: A, X, Y.
gameFrame
                inc frame
                jsr readMusicKey
                lda state
                cmp #matchState
                bne +
                jmp updateMatch               ; The raster interrupt plays the sound of a match.
+               jsr updateSound
                jsr readMenuStick
                tax
                eor previousMenuStick
                stx previousMenuStick
                and previousMenuStick
                ldx state
                bne +
                jsr titleInput
                jmp videoDone
+               jsr resultInput
                jmp videoDone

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
                sta catchTime
                sta paused
                sta exhausted
                sta exhausted+1
                lda #1
                sta openingLevel
                sta state
                lda mode                      ; Player 1 chases first.
                bne +
                inc computerControlled+1
+               lda demo
                beq +
                inc computerControlled
                lda #<demoTicks
                sta demoTime
                lda #>demoTicks
                sta demoTime+1
+               jsr firstRound
                lda #openingHeadStart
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
                jmp showText

; Advance one match tick, respecting the tag lead and level transitions.
; In: match state. Out: updated clock, movement, contact and computer controls.
; Clobbers: A, X, Y.
updateMatch     jsr readMenuStick
                tax
                eor previousMenuStick
                stx previousMenuStick
                and previousMenuStick
                sta newStick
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
                bne _idle
                lda paused
                beq _run
_idle           jmp _completeTick
_run            lda catchTime
                beq +
                jsr catchFrame
                jmp _completeTick
+               lda levelPause                ; The clock waits for the banner.
                bne _checkLevelTransition
                jsr measureGap
                lda revealColumn
                cmp #screenColumns/2
                bcc _checkLevelTransition
                jsr updateMatchClock
                lda catchTime
                bne _completeTick
_checkLevelTransition
                lda levelPause
                beq +
                jsr levelFrame
                jmp _completeTick
+               lda revealColumn
                cmp #screenColumns/2
                bcs _moveSerpents
                jsr revealArena
                jsr relightSerpents
                jmp _completeTick
_moveSerpents   lda frame                     ; The serpents take turns, for at a crossing this is long work.
                and #1
                beq +
                jsr eraseCut                  ; A cut tail loses its stamps faster than any head can follow.
+               lda frame
                and #1
                tax
                jsr shrinkTail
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
                inc tagArmed                  ; A runner that never moved away can be caught again.
                jmp _collectGold
_moveChaser     ldx chaser
                jsr movePlayer
                jsr checkContact
_collectGold    jsr advanceGhost
                jsr updateStar
                jsr collectGold
                lda frame                     ; Every fourth tick the drawing comes before the plans of the computers.
                and #3
                bne +
                jsr paintSerpents
+               jsr updateComputers
                lda #decorationDeadline       ; After heavy drawing the light on the walls waits for a tick.
                jsr timeLeft
                bcs _completeTick
                jsr gleamWalls
_completeTick   jsr paintSerpents

; Publish the completed match tick to the test harness.
; In: match state. Out: incremented frame completion counter.
; Clobbers: A, X, Y.
endFrame
                inc frameComplete

; Finish the video tick, including display-only NTSC frames.
; In: current game state. Out: updated status.
; Clobbers: A, X, Y.
videoDone
                lda #decorationDeadline
                jsr timeLeft
                bcs +                         ; The status can wait as well.
                jsr updateStatus
+               jmp main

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
