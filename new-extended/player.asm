; Play three voices of a song made by art/music.py from the SIDSource scores in music/.
; A song is a list of bars per voice. Notes are read two ticks ahead, so that every attack gets a
; clean envelope. While an effect sounds on voice 3, the lead goes on silently behind it.

holdEvent       = 0
restEvent       = 1
noteEvent       = 2
glideEvent      = 3
restartTicks    = 2
slideTicks      = 3
noHit           = 255
lastSongNote    = $5f
firstDrumEvent  = $70
chordTone       = $7f
drumCutoff      = 250
firstPitch      = 12                          ; As FIRST_PITCH in art/music.py.
songPointer     = pixelPointer                ; Free between two ticks.

; A song starts with a header, the addresses of its bars and the three lists of bars.
songBufferSize  = 2688
songTicks       = 0                           ; Ticks of even and odd rows.
songFilter      = 2
songVoice       = 3                           ; Instrument of each voice.
songOrdersLow   = 6
songOrdersHigh  = 9
songBars        = songHeader+12

; Start a song. In: songData filled. Out: first notes read. Clobbers: A, X, Y.
startSong       ldx #playerStateEnd-playerState-1
                lda #0
-               sta playerState,x
                dex
                bpl -
                ldx #24
-               sta sidRegisters,x
                dex
                bpl -
                ldx #2
_voice          lda songHeader+songVoice,x
                sta voiceInstrument,x
                lda #1
                sta rowsLeft,x
                lda #$ff
                sta orderStep,x
                jsr readOrder
                jsr readEvent
                dex
                bpl _voice
                lda #1
                sta rowTick
                lda songHeader+songFilter
                sta sidRegisters+23
                lda #lowPass|15
                sta sidRegisters+24
                rts

; Advance the song by one tick. Clobbers: A, X, Y.
playSong        dec rowTick
                beq _row
                ldx rowTick                   ; One voice per tick reads what begins with the next row.
                cpx #5
                bcs _tables
                lda readVoice-1,x
                bmi +
                tax
                lda rowsLeft,x
                cmp #1
                bne +
                jsr readEvent
+               ldx rowTick                   ; Voice 2 closes one tick before its note, so that a short
                dex                           ; chord sounds all of its tones. The others close two ticks before.
                beq _close
                cpx #restartTicks-1
                bne _tables
                ldx #2
                jsr closeDue
                ldx #0
                .byte $2c                     ; BIT skips the next instruction.
_close          ldx #1
                jsr closeDue
                jmp _tables
_row            lda rowHalf
                eor #1
                sta rowHalf
                tax
                lda songHeader+songTicks,x
                sta rowTick
                ldx #2
-               dec rowsLeft,x
                bne +
                jsr startEvent
+               dex
                bpl -
_tables         ldx #2
_voice          jsr runVoice
                dex
                bpl _voice
                lda cutoff                    ; The bass opens when the heads come close.
                sec
                sbc cutoffFall
                bcc +
                cmp cutoffFloor
                bcs ++
+               lda cutoffFloor
+               sta cutoff
                clc
                adc musicOpen
                bcc +
                lda #$ff
+               sta sidRegisters+22
                rts

; Close a voice whose next note starts soon. In: X voice. Clobbers: A, Y.
closeDue        lda rowsLeft,x
                cmp #1
                bne +
                lda nextKind,x
                cmp #noteEvent
                bne +
                jmp silence
+               rts

; Read events up to the next note, rest or hold. In: X voice. Out: pending event. Clobbers: A, Y.
readEvent       lda barLow,x
                sta songPointer
                lda barHigh,x
                sta songPointer+1
                lda #noHit
                sta nextHit,x
                lda #noteEvent
                sta nextKind,x
_next           ldy barStep,x
                inc barStep,x
                lda (songPointer),y
                bmi _command
                cmp #lastSongNote+1
                bcs _short
                sta nextNote,x
_rows                     lda noteRows,x
                sta nextRows,x
                rts
_short          cmp #firstDrumEvent
                bcc _quiet
                sbc #firstDrumEvent
                sta nextHit,x
                lda #noteEvent
                sta nextKind,x
                lda #0
                sta nextNote,x                ; A drum alone plays no note behind it.
                jmp _rows
_quiet          sbc #lastSongNote             ; Carry clear: the first of both events gives zero.
                sta nextKind,x
                jmp _rows
_command        cmp #$a0
                bcs +
                and #31                       ; $80-$9f: length in rows.
                adc #1
                sta noteRows,x
                bne _next
+               cmp #$b0
                bcs +
                and #15
                sta voiceInstrument,x
                bpl _next
+               cmp #$c0
                bcs +
                and #15
                sta voiceChord,x
                bpl _next
+               cmp #$d0
                bcs +
                and #15
                sta nextHit,x
                bpl _next
+               cmp #$ff
                beq +
                and #1                        ; A glide or a tie.
                clc
                adc #glideEvent
                sta nextKind,x
                bne _next
+               jsr readOrder                 ; End of the bar.
                jmp readEvent

; Enter the next bar of a voice. In: X voice. Out: bar pointer, transposition. Clobbers: A, Y.
readOrder       lda songHeader+songOrdersLow,x
                sta songPointer
                lda songHeader+songOrdersHigh,x
                sta songPointer+1
_order          inc orderStep,x
                ldy orderStep,x
                lda (songPointer),y
                cmp #$c0
                bcc _bar
                cmp #$ff
                beq _loop
                sbc #$c0-firstPitch-1         ; Carry clear: a new pitch for the bars.
                sta voiceKey,x
                jmp _order
_loop           iny
                lda (songPointer),y
                tay
                dey
                tya
                sta orderStep,x
                jmp _order
_bar            asl                           ; Two bytes per bar address, up to 250 bars.
                tay
                lda #<songBars
                sta songPointer
                lda #>songBars
                adc #0
                sta songPointer+1
                lda (songPointer),y
                sta barLow,x
                iny
                lda (songPointer),y
                sta barHigh,x
                lda #0
                sta barStep,x
                lda songHeader+songVoice,x
                sta voiceInstrument,x
                lda #1
                sta noteRows,x
                rts

; Close the gate and empty the envelope before an attack. In: X voice. Clobbers: A, Y.
silence         ldy voiceRegister,x
                lda voiceWave,x
                and #$fe
                sta voiceWave,x
                lda #0
                sta voiceGate,x
                cpx #2
                bne +
                lda effectHold
                bne _done
+               lda #0
                sta sidRegisters+5,y
                sta sidRegisters+6,y
                lda voiceWave,x
                sta sidRegisters+4,y
_done           rts

; Carry out the pending event. In: X voice. Clobbers: A, Y.
startEvent      lda nextRows,x
                sta rowsLeft,x
                ldy nextKind,x
                beq _done                     ; Hold.
                dey
                bne +
                lda #$fe                      ; Rest: let the note go.
                sta voiceGate,x
_done           rts
+               dey
                beq _attack
                dey
                beq +
                lda #1                        ; Tie: the new pitch at once, without an attack.
                .byte $2c                     ; BIT skips the next instruction.
+               lda #slideTicks               ; Glide from the sounding pitch.
                sta slideLeft,x
                lda nextNote,x
                clc
                adc voiceKey,x
                sta voiceNote,x
                rts
_attack         lda nextNote,x
                beq +
                clc
                adc voiceKey,x
                sta voiceNote,x
+               lda #$ff
                sta voiceGate,x
                lda #0
                sta slideLeft,x
                sta chordStep,x
                sta vibratoStep,x
                ldy voiceInstrument,x
                lda instrumentVibrato,y
                sta vibratoWait,x
                lda instrumentPulse,y
                sta pulseWidth,x
                lda instrumentPulseSpeed,y
                sta pulseSpeed,x
                lda instrumentWaves,y
                sta waveStep,x
                lda instrumentAttack,y
                sta voiceAttack,x
                lda instrumentSustain,y
                sta voiceSustain,x
                cpx #0
                bne _hit
                lda instrumentCutoff,y        ; Voice 1 owns the filter.
                sta cutoff
                lda instrumentFall,y
                sta cutoffFall
                lda instrumentFloor,y
                sta cutoffFloor
_hit            ldy nextHit,x
                bmi _ready
                lda waveStep,x                ; The note follows the drum's attack.
                sta waveAfter,x
                lda drumWaves,y
                sta waveStep,x
                cpx #0
                bne +
                lda #drumCutoff
                sta cutoff
+               lda nextNote,x
                bne _ready
                sta waveAfter,x               ; A drum alone keeps its last step.
                lda drumAttack,y
                sta voiceAttack,x
                lda #$01
                sta voiceSustain,x
_ready          cpx #2
                bne +
                lda effectHold                ; The next lead note ends the silence after an effect.
                bne _out
+               ldy voiceRegister,x
                lda voiceAttack,x
                sta sidRegisters+5,y
                lda voiceSustain,x
                sta sidRegisters+6,y
                lda #0
                sta leadMuted
_out            rts

; Step the tables of a voice and write its registers. In: X voice. Clobbers: A, Y.
runVoice        ldy waveStep,x
-               lda waveTable,y
                bne +
                lda noteTable,y               ; Jump, or go on behind a drum.
                bne _jump
                lda waveAfter,x
                bne _note
                dey                           ; A drum alone holds its last step.
                tya
                bne _jump
_note           cpx #0                        ; The bass opens its filter as without a drum.
                bne _jump
                ldy voiceInstrument
                lda instrumentCutoff,y
                sta cutoff
                lda waveAfter
_jump           sta waveStep,x
                tay
                jmp -
+               and voiceGate,x
                sta voiceWave,x
                lda noteTable,y
                inc waveStep,x
                cmp #chordTone
                beq _chord
                cmp #$80
                bcs _fixed
                adc voiceNote,x
                sbc #63                       ; Carry clear: relative notes are stored with 64 added.
                jmp _pitch
_chord          ldy voiceChord,x
                lda chordStart,y
                clc
                adc chordStep,x
                tay
                inc chordStep,x
                lda chordTones+1,y
                bpl +
                lda #0
                sta chordStep,x
+               lda chordTones,y
                and #$7f
                clc
                adc voiceNote,x
                jmp _pitch
_fixed          and #$7f
_pitch          tay
                lda slideLeft,x
                beq _plain
                dec slideLeft,x
                beq _plain
                lda pitchLow,y                ; Half of the way in every tick.
                sec
                sbc frequencyLow,x
                sta songPointer
                lda pitchHigh,y
                sbc frequencyHigh,x
                cmp #$80
                ror
                ror songPointer
                tay
                lda songPointer
                clc
                adc frequencyLow,x
                sta frequencyLow,x
                tya
                adc frequencyHigh,x
                sta frequencyHigh,x
                jmp _pulse
_plain          lda pitchLow,y
                sta frequencyLow,x
                lda pitchHigh,y
                sta frequencyHigh,x
                lda vibratoWait,x
                beq _pulse                    ; Zero: no vibrato.
                dec vibratoWait,x
                bne _pulse
                inc vibratoWait,x
                inc vibratoStep,x
                lda vibratoStep,x
                cmp #8                        ; The first swing has half the depth, up to 13 cents.
                and #7
                tay
                lda frequencyHigh,x
                bcc +
                asl
                bpl +
                lda #127
+               sta songPointer
                lda vibratoShape,y
                beq _pulse
                bmi _down
                lsr
                lda songPointer
                bcs +
                asl
+               clc
                adc frequencyLow,x
                sta frequencyLow,x
                bcc _pulse
                inc frequencyHigh,x
                bne _pulse
_down           lsr
                bcs +
                asl songPointer
+               lda frequencyLow,x
                sec
                sbc songPointer
                sta frequencyLow,x
                bcs _pulse
                dec frequencyHigh,x
_pulse          lda pulseWidth,x              ; Width in sixteenths of a step, swinging between $18 and $80.
                clc
                adc pulseSpeed,x
                sta pulseWidth,x
                cmp #$80
                bcs _turn
                cmp #$18
                bcs _write
_turn           lda #0
                sec
                sbc pulseSpeed,x
                sta pulseSpeed,x
_write          cpx #2
                bne +
                lda effectHold
                bne _quiet
                lda leadMuted
                beq +
                lda voiceGate,x               ; After an effect a held note sounds again.
                bpl _quiet
                lsr
                bcc _quiet
                lda #0
                sta leadMuted
                lda voiceAttack,x
                sta sidRegisters+19
                lda voiceSustain,x
                sta sidRegisters+20
+               ldy voiceRegister,x
                lda frequencyLow,x
                sta sidRegisters,y
                lda frequencyHigh,x
                sta sidRegisters+1,y
                lda pulseWidth,x
                asl
                asl
                asl
                asl
                sta sidRegisters+2,y
                lda pulseWidth,x
                lsr
                lsr
                lsr
                lsr
                sta sidRegisters+3,y
                lda voiceWave,x
                sta sidRegisters+4,y
                rts
_quiet          lda #1
                sta leadMuted
                rts

voiceRegister   .byte 0,7,14
readVoice       .byte 1,2,0,$ff               ; Voice that reads, by ticks left before the row.
vibratoShape    .byte 0,1,2,1,0,$ff,$fe,$ff
