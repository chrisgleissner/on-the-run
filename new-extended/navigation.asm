; Build lookup tables for the fixed wall-map grid.
; Each node stores its centre coordinates and its available directions.

nodeX = $8100
nodeY = $8200
nodeExitMask = $8300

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

nodeCentreX .byte 0
nodeCentreY .byte 0
