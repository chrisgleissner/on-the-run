; Keep unlocked rivals, stars and the hall of fame on the disk the game came from.
; The data stays in memory between matches, so the game also works without a drive.

fileNumber      = 2
commandNumber   = 15
kernalMapping   = $36
kernalStatus    = $ffb7
kernalSetFile   = $ffba
kernalSetName   = $ffbd
kernalOpen      = $ffc0
kernalClose     = $ffc3
kernalSetInput  = $ffc6
kernalSetOutput = $ffc9
kernalClear     = $ffcc
kernalRead      = $ffcf
kernalWrite     = $ffd2

; Fill the career with defaults. Clobbers: A, X.
resetCareer     ldx #careerSize-1
-               lda careerDefaults,x
                sta career,x
                dex
                cpx #255
                bne -
                rts

; Read the saved career once, if the game came from a drive.
; A drive that is still starting up can miss a command, so a second attempt follows a timeout.
; Saving stays off unless the drive either gave a file or reported that none exists. Otherwise a
; later save could replace a career that this read has missed.
; In: loadDevice. Out: career. Clobbers: A, X, Y.
loadCareer      lda loadDevice
                cmp #8
                bcc _off
                jsr readCareer
                bcc +
                jsr readCareer
                bcs _off
+               lda driveError
                beq _done
                jsr openKernal                ; No file. A save may have stopped just before its last step.
                ldy #renameNew-commands
                jsr sendCommand
                jsr closeKernal
                jmp readCareer
_off            lda #0
                sta loadDevice
_done           rts

; Out: carry set after a timeout or when the drive is not usable. Clobbers: A, X, Y.
readCareer      jsr openKernal
                lda #readNameEnd-readName
                ldx #<readName
                ldy #>readName
                jsr openFile
                bcs _absent
                jsr kernalStatus
                bmi _absent                   ; No drive answers under this number.
                ldx #fileNumber
                jsr kernalSetInput
                bcs _absent
                ldy #0
_byte           jsr startWatch
                jsr kernalRead
                sta careerBuffer,y
                iny
                jsr kernalStatus
                bne _read
                cpy #careerSize
                bne _byte
_read           sty careerLength
                jsr closeFile
                jsr readError                 ; Also stops the drive light from blinking.
                jsr closeKernal
                lda driveError
                beq +
                cmp #$62                      ; No such file: start a new career.
                clc
                beq _done
                sec
                rts
+               lda careerLength              ; Ignore a short or damaged file.
                cmp #careerSize
                bne _keep
                jsr checksum
                bne _keep
                lda careerBuffer+4            ; The first and only number used as an index.
                cmp #rivalCount
                bcs _keep
                ldx #careerSize-1
-               lda careerBuffer,x
                sta career,x
                dex
                cpx #255
                bne -
_keep           clc
_done           rts
_absent         jsr closeFile
                jsr closeKernal
                sec
                rts

; Check the buffer. Out: Z set if it holds a valid career. Clobbers: A, X.
checksum        ldx #3
-               lda careerBuffer,x
                cmp careerDefaults,x
                bne _done
                dex
                bpl -
                ldx #careerSize-2             ; Counting down keeps the carry of ROL for the next sum.
                lda #0
                clc
-               adc careerBuffer,x
                rol
                dex
                bpl -
                sta checkedSum
                cmp careerBuffer+careerSize-1
_done           rts

; Save the career if anything is unsaved, also from an earlier attempt that failed. In: unsaved. Clobbers: A, X, Y.
finishCareer    lda unsaved
                beq +
                lda loadDevice
                cmp #8
                bcs _save
+               rts
_save           lda #<savingTexts
                ldy #>savingTexts
                jsr printList
                jsr initialiseSound
                ldx #careerSize-1
-               lda career,x
                sta careerBuffer,x
                dex
                cpx #255
                bne -
                jsr checksum
                lda checkedSum
                sta careerBuffer+careerSize-1
                jsr writeCareer
                bcs +
                rts
+               lda #<failedTexts
                ldy #>failedTexts
                jsr printList
                ldx #100                      ; Leave the message up for two seconds.
-               lda #frameRaster
_wait           cmp vicRaster
                bne _wait
_past           cmp vicRaster
                beq _past
                dex
                bne -
                rts

; Write the buffer under a second name, then put it in the place of the old file. The old file stays
; until the new one is complete. Out: carry set on failure, unsaved cleared on success.
; Clobbers: A, X, Y.
writeCareer     jsr openKernal
                ldy #removeNew-commands
                jsr sendCommand
                lda #writeNameEnd-writeName
                ldx #<writeName
                ldy #>writeName
                jsr openFile
                bcs _failed
                ldx #fileNumber
                jsr kernalSetOutput
                bcs _failed
                ldy #0
-               jsr startWatch
                lda careerBuffer,y
                jsr kernalWrite
                iny
                cpy #careerSize
                bne -
                jsr closeFile
                jsr readError
                bne _failed
                ldy #removeOld-commands
                jsr sendCommand
                ldy #renameNew-commands
                jsr sendCommand
                jsr readError
                bne _failed
                sta unsaved
                jsr closeKernal
                clc
                rts
_failed         jsr closeFile
                jsr closeKernal
                sec
                rts

; Send a command to the drive. In: Y offset into commands, which end with a zero.
; Clobbers: A, X, Y.
sendCommand     tya
                pha
                jsr startWatch
                jsr openCommand
                ldx #commandNumber
                jsr kernalSetOutput
                pla
                tay
-               lda commands,y
                beq +
                jsr kernalWrite
                iny
                bne -
+               jsr kernalClear
                lda #commandNumber
                jmp kernalClose

; Map the KERNAL ROM, prepare its channels and remember where to return after a timeout.
; Call this first in a routine that reports failure with the carry. Clobbers: A, X.
openKernal      tsx                           ; The caller's return address lies above this one.
                inx
                inx
                stx watchStack
                lda #kernalMapping
                sta cpuMemoryPort
                lda #<abandon
                sta kernalNmiLow
                lda #>abandon
                sta kernalNmiHigh
                lda #0
                sta vicInterruptEnable        ; The effects of the title would stall the serial bus.
                sta vicSpriteEnable           ; Sprites slow the CPU down in the middle of a bit.
                sta $90
                sta $9d                       ; No messages.
                lda #255
                sta $91                       ; STOP is not pressed.

; Allow the next step five seconds. The KERNAL itself would wait forever for a drive that has lost
; track. Timer B of CIA 2 counts underflows of timer A and raises an NMI. Clobbers: A.
startWatch      lda #$ff
                sta ciaTimerA
                sta ciaTimerA+1
                lda #75
                sta ciaTimerB
                lda #0
                sta ciaTimerB+1
                lda #$82
                sta ciaNmiControl
                lda #%00010001
                sta ciaTimerAControl
                lda #%01010001
                sta ciaTimerBControl
                rts

closeKernal     jsr kernalClear
stopWatch       lda #ciaDisableInterrupts
                sta ciaNmiControl
                lda ciaNmiControl
                lda #0
                sta ciaTimerAControl
                sta ciaTimerBControl
                lda #<ignoreNmi
                sta kernalNmiLow
                lda #>ignoreNmi
                sta kernalNmiHigh
                lda #vicRasterInterrupt
                sta vicInterruptStatus
                sta vicInterruptEnable
                lda #gameRamMapping
                sta cpuMemoryPort
                rts

; Give up on the drive: free the bus, forget open files and return from the interrupted routine
; with the carry set. RESTORE ends here too, so it cancels a slow drive.
abandon         ldx watchStack
                txs
                lda ciaVicBank
                and #%11000111
                sta ciaVicBank
                lda #0
                sta $98
                sta $99
                lda #3
                sta $9a
                jsr stopWatch
                cli
                sec
                rts

; Open a data file. In: A length, X/Y name. Out: carry set on failure. Clobbers: A, X, Y.
openFile        jsr kernalSetName
                lda #fileNumber
                tay
                ldx loadDevice
                jsr kernalSetFile
                jmp kernalOpen
closeFile       jsr kernalClear
                lda #fileNumber
                jmp kernalClose
openCommand     lda #0
                jsr kernalSetName
                lda #commandNumber
                tay
                ldx loadDevice
                jsr kernalSetFile
                jmp kernalOpen

; Read the drive's message. Out: Z set if it reports no error. Clobbers: A, X, Y.
readError       jsr openCommand
                ldx #commandNumber
                jsr kernalSetInput
                jsr kernalRead                ; Two digits, kept as packed decimal.
                asl
                asl
                asl
                asl
                sta driveError
                jsr kernalRead
                and #15
                ora driveError
                sta driveError
-               jsr kernalStatus
                bne +
                jsr kernalRead
                cmp #13
                bne -
+               jsr kernalClear
                lda #commandNumber
                jsr kernalClose
                lda driveError
                rts

driveError      .byte 0
careerLength    .byte 0
watchStack      .byte 0
checkedSum      .byte 0
        .enc "none"                   ; Lower case gives the unshifted characters of the drive.
readName        .text "otr scores,s,r"
readNameEnd
writeName       .text "otr new,s,w"
writeNameEnd
commands
removeNew       .text "s:otr new",13,0
removeOld       .text "s:otr scores",13,0
renameNew       .text "r:otr scores=otr new",13,0
        .enc "caps"
savingTexts     .byte lastRow,6,whiteColour
                .text "    SAVING YOUR RESULT     ",0
                .byte 255
failedTexts     .byte lastRow,6,lightRedColour
                .text "THE DISK COULD NOT BE SAVED",0
                .byte 255
careerBuffer    .fill careerSize,0

; The first hall of fame. Points and rivals agree with the ratings.
famous          .macro
                .text \1
                .byte \2,\3,\4,\5,\6,\7,\8
                .endmacro
careerDefaults  .byte $4f,$54,$52,1           ; Mark and version of the file.
                .byte 0                       ; Highest unlocked rival.
                .fill rivalCount,0            ; Stars per rival.
                .famous "ACE",$16,$00,6,2,$00,2,$50
                .famous "SID",$14,$50,4,2,$55,2,$30
                .famous "VIC",$13,$00,3,2,$60,2,$10
                .famous "CIA",$11,$50,2,2,$70,1,$95
                .famous "PLA",$10,$00,1,2,$80,1,$80
                .famous "ROM",$08,$50,1,2,$50,2,$25
                .famous "RAM",$07,$00,0,2,$60,2,$10
                .famous "BUS",$05,$50,0,2,$20,2,$60
                .byte 0
                .cerror * - careerDefaults != careerSize, "the defaults do not fill the career"
