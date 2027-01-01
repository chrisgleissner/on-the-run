; Play the song of the round or the proximity hum, and the effects on top of it.
; With one SID an effect takes the lead's voice and the lead returns with its next note. If a second SID
; answers, effects sound there with all three voices and the song stays complete.

effectStepSize  = 6
effectPulse     = 8                           ; High byte of the pulse width of an effect.
chipPointer     = otherPointer                ; Free between two ticks.

; Silence every chip and forget the effect. In: chipTwo. Clobbers: A, X, Y.
initialiseSound lda #0
                sta padPhase
                sta effectWait
                sta effectPriority
                sta musicHeld
                sta musicOpen
                ldx #24
-               sta sidRegisters,x
                dex
                bpl -
                lda chipTwo+1
                beq _hum
                sta chipPointer+1
                lda chipTwo
                sta chipPointer
                ldy #23
                lda #0
-               sta (chipPointer),y
                dey
                bpl -
                ldy #24
                lda #15
                sta (chipPointer),y
_hum            ldx #24                       ; The hum starts with zero width, so it is silent.
-               lda sidInitialValues,x
                sta sidRegisters,x
                dex
                bpl -
                lda musicOn
                beq +
                lda #0
                sta sidRegisters+4
                sta sidRegisters+11
+               rts

; Load a song and play it from its start. In: X song. Clobbers: A, X, Y.
selectSong      lda songKey,x
                sta effectKey
                txa
                clc
                adc #firstSongBlock
                tay
                inc songLoading               ; The interrupt must not play a song in pieces.
                jsr unpackBlock
                lda musicOn
                beq +
                jsr startSong
+               dec songLoading
                rts

; Turn the music on or off. Without it a match has the hum and the other screens are silent.
; Clobbers: A, X, Y.
toggleMusic     lda musicOn
                eor #1
                sta musicOn
                jsr initialiseSound
                lda musicOn
                beq +
                jsr startSong
+               rts

; From A minor to the key of each song, so that effects fit.
songKey         .char 0,-5,3,-5,-7,2,-7,0

; Let the key M turn the music on and off. The row of M is also the fire line of port 1, so a second look
; without the key's column tells them apart. Names on the result use the letter, so the key rests there.
; In: state. Clobbers: A, X, Y.
readMusicKey    lda state
                cmp #resultState
                beq _done
                lda #$ff
                sta ciaPortADirection
                lda #$ef
                sta ciaJoystickTwo
                lda ciaJoystickOne
                ldx #$ff
                stx ciaJoystickTwo
                eor #$ff
                and ciaJoystickOne
                inx
                stx ciaPortADirection
                and #$10
                cmp previousMusicKey
                sta previousMusicKey
                beq _done
                cmp #0
                beq _done
                php
                sei
                jsr toggleMusic
                plp
                inc unsaved
                lda state
                bne _done                     ; The title shows the setting.
                jmp showMusicState
_done           rts

; Play one tick of sound from the raster interrupt of a match. So the beat stays exact, however long the
; game works on a tick. The interrupted code gets its pointers back. Clobbers: A, X, Y.
soundOfMatch    lda songLoading
                bne _quiet
                lda videoStandard
                bne +
                inc soundPhase                ; Five ticks in six frames of an NTSC machine.
                lda soundPhase
                cmp #ntscPhaseCount
                bcc +
                lda #0
                sta soundPhase
_quiet          rts
+
        .for byte in songPointer, songPointer+1, chipPointer, chipPointer+1, scratchByte, secondScratchByte
                lda byte
                pha
        .endfor
                jsr updateSound
        .for byte in secondScratchByte, scratchByte, chipPointer+1, chipPointer, songPointer+1, songPointer
                pla
                sta byte
        .endfor
                rts

; Advance effect, song and hum by one tick.
; In: state, headGap. Out: SID registers. Clobbers: A, X, Y.
updateSound     jsr continueEffect
                lda effectWait                ; Only the lead of a single SID has to step aside.
                ldx chipTwo+1
                beq +
                lda #0
+               sta effectHold
                lda state
                cmp #matchState
                beq _match
                lda musicOn
                beq _done
                jmp playSong
_match          lda paused
                ora catchTime                 ; Let the chant stand alone.
                beq _run
                lda musicOn
                bne holdMusic
                lda #255
                jmp updatePad
_run            lda musicOn
                bne _song
                lda headGap
                ldx levelPause
                beq +
                lda #255
+               jmp updatePad
_song           lda #0                        ; The bass opens as the heads come closer.
                sta musicHeld
                lda headGap
                eor #$ff
                sec
                adc #approachRange
                bcs +
                lda #0
+               ldx levelPause
                beq +
                lda #0
+               lsr
                cmp musicOpen
                beq _play
                bcc +
                inc musicOpen
                jmp playSong
+               dec musicOpen
_play           jmp playSong
_done           rts

; Let the notes of the song go for as long as it stands still. Clobbers: A.
holdMusic       lda musicHeld
                bne _done
                inc musicHeld
                lda voiceWave
                and #$fe
                sta sidRegisters+4
                lda voiceWave+1
                and #$fe
                sta sidRegisters+11
                lda effectHold
                bne _done
                lda voiceWave+2
                and #$fe
                sta sidRegisters+18
_done           rts

; Start an effect unless a more important one is still sounding.
; In: A effect index. Out: the next tick strikes its first note. Clobbers: A, Y; X preserved.
startEffect     tay
                php
                sei                           ; The sound of a match plays in an interrupt.
                lda effectWait
                beq +
                cpy effectPriority            ; The table lists the effects by importance.
                bcc _kept
+               sty effectPriority
                lda effectLow,y
                sta effectPointer
                lda effectHigh,y
                sta effectPointer+1
                lda #1
                sta effectWait
_kept           plp
                rts

; Count down the current step, bend its pitch or strike the next one.
; In: effect state. Out: updated voices. Clobbers: A, X, Y.
continueEffect  lda effectWait
                beq _none
                lda chipTwo
                sta chipPointer
                lda chipTwo+1
                sta chipPointer+1
                ldx #0                        ; Three voices of the second chip, or the third of the first.
                tay
                bne +
                sta chipPointer
                lda #>sidRegisters
                sta chipPointer+1
                ldx #2
+               dec effectWait
                beq _strike
_bend           ldy effectSlide
                beq _none
_bendVoice      ldy #0
                tya
                bit effectSlide
                bpl +
                lda #$ff
+               sta scratchByte               ; The slide counts in sixteenths of the high byte.
                lda effectSlide
                asl
                rol scratchByte
                asl
                rol scratchByte
                asl
                rol scratchByte
                asl
                rol scratchByte
                clc
                adc effectFrequencyLow,x
                sta effectFrequencyLow,x
                ldy voiceRegister,x
                sta (chipPointer),y
                lda scratchByte
                adc effectFrequencyHigh,x
                sta effectFrequencyHigh,x
                iny
                sta (chipPointer),y
                inx
                cpx #3
                bne _bendVoice
_none           rts
_strike         lda effectPointer
                sta songPointer
                lda effectPointer+1
                sta songPointer+1
                ldy #0
                lda (songPointer),y
                bne +
                jmp _end
+               sta effectWait
                ldy #3
                lda (songPointer),y
                sta effectSlide
_voice          ldy #2
                lda (songPointer),y
                bmi _raw                      ; Noise does not follow the key.
                clc
                adc effectKey
                ldy effectPriority
                cpx #2
                beq _main
                clc
                cpx #0
                bne +
                adc effectLayerOne,y
                jmp _main
+               adc effectLayerTwo,y
_main           tay
                lda pitchLow,y
                sta effectFrequencyLow,x
                lda pitchHigh,y
                jmp _set
_raw            asl
                sta effectFrequencyLow,x
_set            sta effectFrequencyHigh,x
                ldy #4
                lda (songPointer),y
                sta scratchByte               ; Attack and decay.
                iny
                lda (songPointer),y
                sta secondScratchByte         ; Sustain and release.
                ldy #1
                lda (songPointer),y
                pha
                ldy voiceRegister,x
                lda effectFrequencyLow,x
                sta (chipPointer),y
                iny
                lda effectFrequencyHigh,x
                sta (chipPointer),y
                iny
                iny
                lda #effectPulse
                sta (chipPointer),y
                iny
                lda #8                        ; The test bit restarts the wave.
                sta (chipPointer),y
                iny
                lda scratchByte
                sta (chipPointer),y
                iny
                lda secondScratchByte
                sta (chipPointer),y
                dey
                dey
                pla
                sta (chipPointer),y
                inx
                cpx #3
                bne _voice
                lda effectPointer
                clc
                adc #effectStepSize
                sta effectPointer
                bcc +
                inc effectPointer+1
+               rts
_end            ldy voiceRegister,x           ; Close the gates.
                iny
                iny
                iny
                iny
                lda #$10
                sta (chipPointer),y
                inx
                cpx #3
                bne _end
                rts

; The hum of a match without music: two detuned voices whose pulses widen as the heads approach. The
; master volume and both gates stay steady, because every jump would click on a 6581. The width moves
; by one unit per tick, so teleports and turns do not make a step either.
; In: A distance between the heads. Clobbers: A, X.
updatePad       eor #$ff
                sec
                adc #approachRange
                bcs +
                lda #0
+               sta padLevel
                lda padPhase
                cmp padLevel
                beq _width
                bcc _louder
                dec padPhase
                jmp _width
_louder         inc padPhase
_width          lda padPhase
                asl
                asl
                asl                           ; Width 0..800 of 4096.
                sta sidRegisters+2
                eor #$ff
                sta sidRegisters+9
                lda padPhase
                lsr
                lsr
                lsr
                lsr
                lsr
                sta sidRegisters+3
                eor #$0f
                sta sidRegisters+10
                lda chaser                    ; A little higher while player 2 chases.
                clc
                adc #>lowFrequency
                sta sidRegisters+1
                sta sidRegisters+8
                rts

approachRange   = 100
triangle        = $10
lowPass         = $10
humCutoff       = 14
lowFrequency    = $03a9                       ; A1
otherFrequency  = $03ad                       ; A little sharp, so that both drift.

sidInitialValues
                .byte <lowFrequency,>lowFrequency,0,0,$41,$a9,$11
                .byte <otherFrequency,>otherFrequency,$ff,$0f,$41,$a9,$11
                .fill 7,0
                .byte 0,humCutoff,$03,lowPass|15
