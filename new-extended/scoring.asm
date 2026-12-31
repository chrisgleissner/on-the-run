; Award and take points, and keep a breakdown for the result screen.
; The size of an award follows the size of the event:
;   running             1, 2 or 4 a second  safe, near or very near the chaser
;   tail                1 per 2 segments  paid at the end of a level, or on a bite from victim to biter
;   gold                5, chaser 2       lies around for both
;   star                10                rare, short-lived and wanted by both
;   catch               15, victim -10    decides who earns from now on
; Everything counts twice on the last level, so a match stays open until the end.

runAward        = 0
lootAward       = 2                           ; Gold, star and tails.
huntAward       = 4                           ; Catches and bites.
lostAward       = 6

; Add points to the split decimal score and to the running total of their kind.
; In: A packed BCD points, X player, awardKind. Out: updated scores, at most 999.
; Clobbers: A, Y, decimal flag cleared.
addScore        jsr doubleLast
                ldy awardKind
                jsr showPoints
                jsr bookPoints
                lda awardPoints
                clc
                adc score,x
                sta score,x
                lda scoreHundreds,x
                adc #0
                cld
                cmp #$10
                bcc +
                lda #$99
                sta score,x
                lda #9
+               sta scoreHundreds,x
                rts

; Take points from a victim, but never more than it has.
; In: A packed BCD points, X player. Out: updated scores and loss notice.
; Clobbers: A, Y, decimal flag cleared.
loseScore       jsr doubleLast
                lda #lostAward
                sta awardKind
                lda scoreHundreds,x
                bne +
                lda score,x
                cmp awardPoints
                bcs +
                sta awardPoints
+               jsr bookPoints
                lda score,x
                sec
                sbc awardPoints
                sta score,x
                lda scoreHundreds,x
                sbc #0
                sta scoreHundreds,x
                cld
                lda awardPoints
                beq +                         ; Nothing left to lose.
                stx lossPlayer
                sta lossPoints
                lda #lossTicks
                sta lossTime
+               rts

; In: A points. Out: awardPoints, twice as many on the last level. Clobbers: A.
doubleLast      sta awardPoints
                lda levelIndex
                cmp #lastLevel
                bne +
                lda awardPoints
                sed
                clc
                adc awardPoints
                cld
                sta awardPoints
+               lda awardPoints
                rts

; Add the points to the total of their kind and leave the CPU in decimal mode.
; In: awardPoints, awardKind, X player. Clobbers: A, Y.
bookPoints      txa
                clc
                adc awardKind
                tay
                sed
                lda awardPoints
                clc
                adc earnedLow,y
                sta earnedLow,y
                lda earnedHigh,y
                adc #0
                sta earnedHigh,y
                rts

; Turn segments into points, one for two, rounded up. In: A segments. Out: A packed decimal points.
; Clobbers: Y.
segmentPoints   lsr
                adc #0
                ldy #255
                sec
-               iny
                sbc #10
                bcs -
                adc #10
                sta segmentOnes
                tya
                asl
                asl
                asl
                asl
                ora segmentOnes
                rts

; Pay the tails when a level ends and take them back to the starting length.
; In: target lengths. Out: scores, tailBonus for the banner, lengths reset.
; Clobbers: A, X, Y.
payTails        lda #lootAward
                sta awardKind
                ldx #1
_player         lda serpentLength,x
                sec
                sbc #initialLength
                bcs +
                lda #0
+               jsr segmentPoints
                sta tailBonus,x
                jsr addScore
                lda #initialLength
                sta serpentLength,x
                dex
                bpl _player
                inx                           ; The banner shows these points instead.
                stx popupTime
                rts

; Measure the axis-sum distance between the heads.
; In: head positions. Out: headGap. Clobbers: A, X.
measureGap      ldx #1
                lda playerX
                sta targetX
                lda playerY
                sta targetY
                jsr goalDistance
                sta headGap
                rts

; Pay the runner more for staying close to a chaser who is free to strike.
; In: headGap, headStart and freeze. Out: dareRate 1, 2 or 4.
; Clobbers: A, X, Y.
updateDare      ldy #1
                lda headStart
                bne _set
                ldx chaser
                lda ghostFreeze,x
                bne _set
                lda headGap
                cmp #dareRange
                bcs _set
                iny
                cmp #dareNearRange
                bcs _set
                iny
                iny
_set            sty dareRate
                rts

