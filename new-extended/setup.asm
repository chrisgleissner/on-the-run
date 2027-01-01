; Run once: set up the machine and the game. This code starts out where the bitmap will be.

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
                inx
-               sta variablesThree,x          ; The loader has left parts of itself here.
                sta variablesEnd-256,x
                inx
                bne -
                .cerror variablesEnd-variablesThree < 256 || variablesEnd-variablesThree > 512, "the third area is not cleared"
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
                ldx #2*pitchCount-1           ; The frequencies fill a gap below the vectors.
-               lda pitchSource,x
                sta pitchLow,x
                dex
                cpx #$ff
                bne -
                ldx #0                        ; The steps of gold and ghost fill the rest of that gap.
-               .for quarter := 0, quarter < 4, quarter += 1
                lda stepSource+256*quarter,x
                sta otherSteps+256*quarter,x
                .endfor
                inx
                bne -
                ldx #jingleTablesSize-1       ; Parts of the jingles lie in free memory of the system.
-               lda jingleTablesSource,x
                sta jingleTables,x
                dex
                bpl -
                ldx #jingleLowSize-1
-               lda jingleLowSource,x
                sta jingleLow,x
                dex
                bpl -
                jsr findSecondChip
                lda videoStandard
                bne +
                jsr tuneForNtsc
+               inc musicOn
                ldx lastDevice                ; The device the program came from.
                bne +
                ldx #8                        ; Emulators can start a program without one.
+               stx loadDevice
                jmp enterTitle

; Set sprite locations, IRQ vectors and bitmap screen colours.
; In: startup machine state. Out: raster split configured.
; Clobbers: A, X, Y.
setupVideo
                ldx #0
-               lda spriteGraphics,x
                sta fieldSprites,x
                lda spriteGraphics+$100,x
                sta fieldSprites+$100,x
                lda spriteGraphics+$200,x
                sta fieldSprites+$200,x
                lda spriteGraphics+$300,x
                sta fieldSprites+$300,x
                lda spriteGraphics+$400,x
                sta fieldSpritesHigh,x
                inx
                bne -
                lda #0                        ; The notice and the bursts start blank.
                ldx #0
-               sta popupImage,x
                dex
                bne -
                ldx #spriteCount-1
_configureSpriteSlot
                lda figureColour,x
                sta vicSpriteColour,x
                dex
                bpl _configureSpriteSlot
                lda #fieldSpriteMulticolourMask
                sta vicSpriteMulticolour
                lda #whiteColour
                sta vicSharedColourTwo
                lda #<hardwareRasterIrq
                sta hardwareIrqLow
                lda #>hardwareRasterIrq
                sta hardwareIrqHigh
                lda #<kernalRasterIrq
                sta kernalIrqLow
                lda #>kernalRasterIrq
                sta kernalIrqHigh
                lda #0
                sta videoPhase
                sta videoFrame
                lda kernalVideoStandard
                sta videoStandard
                lda #fieldTop
                sta vicRaster
                lda #vicRasterInterrupt
                sta vicInterruptStatus
                sta vicInterruptEnable
                lda #<ignoreNmi               ; RESTORE must not reach the BASIC warm start.
                sta nmiLow
                sta kernalNmiLow
                lda #>ignoreNmi
                sta nmiHigh
                sta kernalNmiHigh
                rts

; Cache map centre coordinates and legal edge directions.
; In: map dimensions. Out: three lookup tables.
; Clobbers: A, X, Y.
setupNavigation
                ldx #0
                lda #8
                sta nodeCentreY
_row            ldy #0
                lda #4
                sta nodeCentreX
_col            lda nodeCentreX
                sta nodeX,x
                clc
                adc #8
                sta nodeCentreX
        ; No grid point may lie above the highest row a head can reach.
                lda nodeCentreY
                cmp #fieldMinY
                bcs +
                lda #fieldMinY
+               sta nodeY,x
                lda #0
                cpx #mapWidth
                bcc +
                ora #1
+               cpx #mapWidth*(mapHeight-1)
                bcs +
                ora #2
+               cpy #0
                beq +
                ora #4
+               cpy #mapWidth-1
                beq +
                ora #8
+               sta nodeExitMask,x
                inx
                iny
                cpy #mapWidth
                bne _col
                lda nodeCentreY
                clc
                adc #8
                sta nodeCentreY
                cpx #mapWidth*mapHeight
                bne _row
                rts

; Look for a second SID between $d420 and $d7e0. A plain C64 shows its only SID there again, which the
; test tells apart. Addresses from $de00 on belong to cartridges and are never touched.
; In: silent SID. Out: chipTwo, or zero in its high byte. Clobbers: A, X, Y.
findSecondChip  lda #$20
                sta chipPointer
                lda #>sidRegisters
                sta chipPointer+1
_candidate      lda #0
                sta sidRegisters+14           ; Hold the third wave of the first chip at zero.
                sta sidRegisters+15
                lda #$28                      ; Without a wave the last value would stay readable.
                sta sidRegisters+18
                ldy #15
                lda #$ff                      ; Let the candidate's third wave run.
                sta (chipPointer),y
                ldy #18
                lda #$08
                sta (chipPointer),y
                lda #$20
                sta (chipPointer),y
                ldx #0
                stx scratchByte
                ldy #$1b
                lda (chipPointer),y
                sta secondScratchByte
                dex                           ; 255 readings, so that the count cannot wrap to zero.
_listen         lda sidRegisters+$1b
                bne _next                     ; The first chip answered: the same one.
                lda (chipPointer),y
                cmp secondScratchByte
                beq +
                inc scratchByte
+               sta secondScratchByte
                dex
                bne _listen
                lda scratchByte
                cmp #100                      ; A running wave differs in nearly every reading.
                bcs _found
_next           lda chipPointer
                clc
                adc #$20
                sta chipPointer
                bcc _candidate
                inc chipPointer+1
                lda chipPointer+1
                cmp #$d8
                bne _candidate
                lda #0
                sta chipPointer+1
_found          lda chipPointer
                sta chipTwo
                lda chipPointer+1
                sta chipTwo+1
                rts

; Tune the pitches for the faster clock of an NTSC machine: 1-1/32-1/256-1/512 of the value.
; Call once. Clobbers: A, X.
tuneForNtsc     ldx #pitchCount-1
_note           lda pitchLow,x
                sta scratchByte
                lda pitchHigh,x
                sta secondScratchByte
                lsr                           ; 1/512, and the next one as its double.
                clc
                adc pitchHigh,x
                sta padLevel
                ldy #5
-               lsr secondScratchByte
                ror scratchByte
                dey
                bne -
                lda scratchByte
                clc
                adc padLevel
                sta scratchByte
                bcc +
                inc secondScratchByte
+               lda pitchLow,x
                sec
                sbc scratchByte
                sta pitchLow,x
                lda pitchHigh,x
                sbc secondScratchByte
                sta pitchHigh,x
                dex
                bpl _note
                rts

; Frequencies from C0 on for a PAL machine.
pitchCount      = 95
pitchLow        = coverageLimits[-1]          ; Behind the stamp counts.
pitchHigh       = pitchLow+pitchCount
                .cerror pitchHigh+pitchCount > nmiLow, "the pitches reach the vectors"
otherSteps      = pitchLow+$c0
stepSource      .binary "../build/steps.bin",starSteps*spriteBytes
                .cerror * - stepSource != 1024 || otherSteps+1024 > nmiLow, "the steps do not fit the gap"
pitchOf         .sfunction n, int(440.0*2.0**((n-57)/12.0)*16777216.0/985248.0+0.5)
pitchSource     .byte <pitchOf(range(pitchCount))
                .byte >pitchOf(range(pitchCount))

; Parts of the jingles: one behind the hall of fame in the cassette buffer, one below the stack, which the
; game fills by less than a third.
jingleTablesSource
                .logical careerSum+1
jingleTables
                .include "../build/jingle-tables.asm"
jingleTablesSize = *-jingleTables
                .cerror * > $0400, "the jingles overlap the screen"
                .here
jingleLowSource
                .logical $0100
jingleLow
                .include "../build/jingle-bars.asm"
jingleLowSize   = *-jingleLow
                .cerror * > $0160, "the jingles leave the stack too little room"
                .here
