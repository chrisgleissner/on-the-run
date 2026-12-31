; Play "Tides", a calm piece in D minor, on the title and result screens.
; Voice 1 sings, voice 2 rolls broken chords in eighths and voice 3 holds the bass.
; 32 bars of eight eighths make one round, so an eight-bit step counts the whole piece.

musicEighth     = 20                          ; Ticks per eighth, 75 beats per minute.
arpAttackDecay  = $19
arpSustainRelease = $28

; Set the voices and start at an eighth. In: A step, X lead event.
; Out: tune ready. Clobbers: A, X.
startMusic      sta musicStep
                stx leadEvent
                lda #1
                sta musicWait
                sta leadWait
                ldx #24
-               lda musicRegisters,x
                sta sidRegisters,x
                dex
                bpl -
                lda #0
                sta effectWait
                sta effectHold
                rts

updateMusic     inc musicPulse                ; A slow pulse sweep keeps the chords moving.
                lda musicPulse
                bpl +
                eor #$ff
+               asl
                sta sidRegisters+9
                lda #0
                rol
                adc #5
                sta sidRegisters+10
                dec musicWait
                beq _step
                lda musicWait
                cmp #6
                bne _done
                lda #pulse
                sta sidRegisters+11           ; Let each broken chord note breathe.
_done           rts
_step           lda #musicEighth
                sta musicWait
                lda musicStep
                lsr
                lsr
                lsr
                lsr
                tax
                lda chordOrder,x
                sta musicChord
                lda musicStep
                and #15
                bne _arp
                ldx musicChord
                ldy bassNotes,x
                lda noteLow,y
                sta sidRegisters+14
                lda noteHigh,y
                sta sidRegisters+15
                lda #triangle
                sta sidRegisters+18
                lda #triangle|gate
                sta sidRegisters+18
_arp            lda musicChord                ; Five notes per chord.
                asl
                asl
                adc musicChord
                sta musicChord
                lda musicStep
                and #7
                tax
                lda arpOrder,x
                clc
                adc musicChord
                tax
                ldy chordNotes,x
                lda noteLow,y
                sta sidRegisters+7
                lda noteHigh,y
                sta sidRegisters+8
                lda #pulse
                sta sidRegisters+11
                lda #pulse|gate
                sta sidRegisters+11
                inc musicStep
                dec leadWait
                bne _done
                ldx leadEvent
                lda leadTime,x
                sta leadWait
                ldy leadNote,x
                lda #triangle
                sta sidRegisters+4
                cpy #rest
                beq +
                lda noteLow,y
                sta sidRegisters
                lda noteHigh,y
                sta sidRegisters+1
                lda #triangle|gate
                sta sidRegisters+4
+               inx
                cpx #leadTime-leadNote
                bne +
                ldx #0
+               stx leadEvent
                rts

firstNote       = 31                          ; MIDI number of G1.
lastNote        = 84
sidPitch        .function midi
                .endf int(440.0 * 2.0**((midi-69)/12.0) * 16777216.0 / 985248.0 + 0.5)
noteLow         .for midi := firstNote, midi <= lastNote, midi += 1
                .byte <sidPitch(midi)
                .endfor
noteHigh        .for midi := firstNote, midi <= lastNote, midi += 1
                .byte >sidPitch(midi)
                .endfor
rest            = 255

chordOrder      .byte 0,1,2,3, 0,1,2,3, 4,0,1,5, 4,0,1,5
arpOrder        .byte 0,1,2,3,4,3,2,1
bassNotes       .byte 38-firstNote,34-firstNote,41-firstNote,36-firstNote,31-firstNote,33-firstNote
chordNotes      .byte 50-firstNote,57-firstNote,62-firstNote,64-firstNote,65-firstNote ; D minor
                .byte 46-firstNote,53-firstNote,57-firstNote,62-firstNote,65-firstNote ; B flat
                .byte 53-firstNote,57-firstNote,60-firstNote,64-firstNote,67-firstNote ; F
                .byte 48-firstNote,55-firstNote,60-firstNote,62-firstNote,64-firstNote ; C
                .byte 43-firstNote,50-firstNote,57-firstNote,58-firstNote,62-firstNote ; G minor
                .byte 45-firstNote,52-firstNote,57-firstNote,62-firstNote,64-firstNote ; A

; Lead notes and their lengths in eighths: high bells, song, answer and bells again.
leadNote        .byte rest,81-firstNote,rest,76-firstNote,rest,77-firstNote,rest,74-firstNote
                .byte rest,81-firstNote,rest,76-firstNote,rest,77-firstNote,rest,74-firstNote
songEvent       = * - leadNote
                .byte 69-firstNote,67-firstNote,65-firstNote,65-firstNote,62-firstNote,64-firstNote
                .byte 67-firstNote,69-firstNote,72-firstNote,64-firstNote,rest
answerEvent     = * - leadNote
                .byte 74-firstNote,72-firstNote,70-firstNote,69-firstNote,65-firstNote,67-firstNote
                .byte 69-firstNote,65-firstNote,62-firstNote,64-firstNote,rest
                .byte rest,81-firstNote,rest,76-firstNote,rest,77-firstNote,rest,74-firstNote
                .byte rest,81-firstNote,rest,76-firstNote,rest,77-firstNote,rest,74-firstNote
leadTime        .byte 3,5,1,7,3,5,2,6, 3,5,1,7,3,5,2,6
                .byte 12,2,2,12,2,2,12,2,2,14,2
                .byte 12,2,2,12,2,2,12,2,2,14,2
                .byte 3,5,1,7,3,5,2,6, 3,5,1,7,3,5,2,6
                .cerror * - leadTime != leadTime - leadNote, "lead notes and lengths differ"

; Voices 1 and 3 are triangles. Only the chords pass the low-pass filter.
musicRegisters  .byte 0,0,0,0,0,$98,$9b
                .byte 0,0,0,6,0,arpAttackDecay,arpSustainRelease
                .byte 0,0,0,0,0,$69,$a9
                .byte 0,70,$02,lowPass|15
musicStep       .byte 0
musicWait       .byte 1
musicChord      .byte 0
musicPulse      .byte 0
leadEvent       .byte 0
leadWait        .byte 1
