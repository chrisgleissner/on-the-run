; Compare head positions only. Trail samples are used solely for drawing.
; Twice as much weight on X accounts for its two-pixel units.
distanceToTarget
                lda playerX,x
                sec
                sbc targetX
                bcs +
        ; Borrow cleared carry, so this adds exactly one after inversion.
                eor #$ff
                adc #1
+               sta scratchByte
                lda playerY,x
                sec
                sbc targetY
                bcs +
        ; Borrow cleared carry, so this adds exactly one after inversion.
                eor #$ff
                adc #1
+               tay                         ; Unscaled vertical offset for head contact.
                lsr
                clc
                adc scratchByte
                rts

; Update separation for the computer every tick, including during the lead.
updateTag       ldx #0
                lda playerX+1
                sta targetX
                lda playerY+1
                sta targetY
                jsr distanceToTarget
                sta headDistance
                cpy #headContactRows
                bcs _separated
                lda scratchByte
                cmp headContactLimits,y
                bcc _touching
_separated
                lda #1
                sta tagArmed
_touching       lda headStart
                beq _checkContact
                bcs _countLead
                ; Contact during the lead must end before a fresh tag can count.
                lda #0
                sta tagArmed
_countLead      dec headStart
                bne tagDone
                ldy #0
                beq drawTag
_checkContact   bcs tagDone
                lda tagArmed
                beq tagDone
                lda #0
                sta tagArmed
                sta escapeTicks
                lda frame
                sta lastTagFrame
                lda chaser
                eor #1
                sta chaser
                lda #tagHeadStart
                sta headStart
                lda #$1c
                ldy #$1a
                jsr strike
                jsr drawRoles
                ldy #3
drawTag         lda state
                beq tagDone
                ldx #2
-               lda tagText,y
                sta screenRam+statusRow*screenWidth+tagColumn,x
                iny
                dex
                bpl -
tagDone         rts
tagText         .text "   GAT"

