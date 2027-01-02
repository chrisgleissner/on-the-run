; Points, all times the round: ten for a piece of gold, fifty for the star, a hundred for a turn that is won.
; Scores are kept in tens, so four decimal digits reach 99,990.

goldPoints      = 1
starPoints      = 5

; Add points. In: A tens and Y thousands in packed decimal, X player. Out: score. Clobbers: A, Y.
addScore        sed
                clc
                adc score,x
                sta score,x
                tya
                adc scoreHundreds,x
                sta scoreHundreds,x
                cld
                bcc +
                lda #$99
                sta score,x
                sta scoreHundreds,x
+               rts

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
