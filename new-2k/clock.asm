; Credit the runner for a full second of running, across role changes.
updateClock     lda state
                bne +
                rts
+               lda chaser
                eor #1
                tax
                inc survivalFrames,x
                lda survivalFrames,x
                cmp #gameFramesPerSecond
                bne _countMatchSecond
                lda #0
                sta survivalFrames,x
                inc pendingPoints,x
_countMatchSecond
                dec framesToSecond
                bne _timerDone
                lda #gameFramesPerSecond
                sta framesToSecond
                dec statusTimeOnes
                lda statusTimeOnes
                cmp #"0"
                bcs +
                lda #"9"
                sta statusTimeOnes
                dec statusTimeTens
+               lda statusTimeTens
                ora statusTimeOnes
                cmp #"0"
                beq _finishMatch
                lda statusTimeOnes
                cmp #"0"
                bne _timerDone
                lda statusTimeTens
                cmp #"6"
                beq _nextLevel
                cmp #"3"
                bne _timerDone
_nextLevel      jmp nextLevel
_finishMatch
                lda #resultSettlementTicks    ; time is up: pay all open points
                sta savedIndex
-               jsr applyQueuedPoints
                dec savedIndex
                bne -
                inc state
                lda #$10
                sta sidRegisters+4
                sta sidRegisters+11
                lda #resultDelay
                sta restartDelay
                ldx #resultTextOffset
                jsr drawStatusLine
                ldx #0
_compareScoreDigit
                lda screenRam+scoreColumn,x
                cmp screenRam+bottomScoreRow*screenWidth+10,x
                bne _checkWinner
                inx
                cpx #scoreDigits
                bne _compareScoreDigit
                ldx #6                        ; a draw
_drawTieMessage
                lda drawText,x
                sta screenRam+statusRow*screenWidth+3,x
                lda #" "
                sta screenRam+statusRow*screenWidth+10,x
                dex
                bpl _drawTieMessage
                rts
_checkWinner    bcs _timerDone
                inc screenRam+statusRow*screenWidth+10
_timerDone      rts

; Copy one 40-cell line from the status text table.
; In: X text offset. Out: middle row and its colour RAM.
; Clobbers: A, X, Y.
drawStatusLine  ldy #0
_copyStatusCell
                lda statusText,x
                sta screenRam+statusRow*screenWidth,y
                inx
                iny
                cpy #screenWidth
                bne _copyStatusCell
                rts

; The chaser selects which set of interleaved labels to copy.
drawRoles       ldx #0
                lda chaser
                beq +
                ldx #12
+               ldy #0
-               lda roleText,x
                sta screenRam+roleColumn,y
                inx
                lda roleText,x
                sta screenRam+bottomScoreRow*screenWidth+roleColumn,y
                inx
                iny
                cpy #6
                bne -
                rts
roleText        .text "CRHUANSNEERRRCUHNANSEERR"
